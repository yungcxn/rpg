// the simulation: fixed 60 ticks per second, deterministic, no window or gpu involved.
const std = @import("std");
const art = @import("art.zig");
const world_mod = @import("world.zig");
const Player = @import("Player.zig");
const input = @import("input.zig");
const lighting = @import("lighting.zig");
const dialogue = @import("dialogue.zig");

const Game = @This();

pub const ticks_per_second = 60;
// how far in front of the feet the player reaches to talk
const reach = 12;

// an open dialogue: `page` of `pages` is on screen, the world waits
pub const Talk = struct {
    pages: []const []const u8,
    page: u8 = 0,

    pub fn text(t: Talk) []const u8 {
        return t.pages[t.page];
    }
};

world: *const world_mod.World,
tick: u32 = 0,
// ticks since midnight of the current day
day_tick: u32 = lighting.start_hour * lighting.ticks_per_hour,
player: Player,
prev: input.Actions = .empty,
talk: ?Talk = null,

pub fn init(world: *const world_mod.World) Game {
    return .{ .world = world, .player = .init(world.spawn) };
}

pub fn step(self: *Game, actions: input.Actions) void {
    const interact = actions.contains(.interact) and !self.prev.contains(.interact);
    var in: Player.Input = .{
        .x = axis(actions, .left, .right),
        .y = axis(actions, .up, .down),
        .run = actions.contains(.run),
        .roll = actions.contains(.roll) and !self.prev.contains(.roll),
    };
    self.prev = actions;
    if (self.talk) |*t| {
        in = .{};
        if (interact) {
            t.page += 1;
            if (t.page == t.pages.len) self.talk = null;
        }
    } else if (interact and self.can_talk()) {
        self.talk = .{ .pages = &dialogue.princess };
        in = .{};
    }
    self.player.update(in, self.world);
    self.tick += 1;
    self.day_tick = (self.day_tick + 1) % lighting.ticks_per_day;
}

// the princess stands in front of the player's feet, within reach
pub fn can_talk(self: *const Game) bool {
    const f = self.player.feet();
    const dir: [2]f32 = switch (self.player.dir) {
        .down => .{ 0, 1 },
        .up => .{ 0, -1 },
        .right => .{ 1, 0 },
        .left => .{ -1, 0 },
    };
    const x = f[0] + f[2] / 2 + dir[0] * reach;
    const y = f[1] + f[3] / 2 + dir[1] * reach;
    const pr = self.world.princess;
    const feet_top = pr[1] + art.tile_px;
    return x >= pr[0] and x < pr[0] + art.tile_px and y >= feet_top and y < feet_top + art.tile_px;
}

fn axis(a: input.Actions, neg: input.Action, pos: input.Action) i2 {
    return @as(i2, @intFromBool(a.contains(pos))) - @intFromBool(a.contains(neg));
}

pub fn hour(self: *const Game) f32 {
    return lighting.hour_of(self.day_tick);
}

pub fn set_hour(self: *Game, h: f32) void {
    const ticks = @mod(h, 24) * lighting.ticks_per_hour;
    self.day_tick = @intFromFloat(ticks);
}

pub fn teleport(self: *Game, tx: i32, ty: i32) void {
    self.player.pos = .{ @floatFromInt(tx * art.tile_px), @floatFromInt(ty * art.tile_px) };
}

test "roll needs a fresh press" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    var roll: input.Actions = .empty;
    roll.insert(.roll);
    g.step(roll);
    try t.expectEqual(Player.Mode.roll, g.player.mode);
    for (0..Player.roll_ticks + 5) |_| g.step(roll);
    try t.expectEqual(Player.Mode.idle, g.player.mode);
}

fn press(a: input.Action) input.Actions {
    var acts: input.Actions = .empty;
    acts.insert(a);
    return acts;
}

test "talk to the princess: E opens, pages on, closes; the player waits meanwhile" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.step(press(.interact));
    try t.expect(g.talk == null);
    g.step(.empty);
    // stand left of her feet tile, facing right
    const pr = g.world.princess;
    g.player.pos = .{ pr[0] - 13, pr[1] };
    g.player.dir = .right;
    try t.expect(g.can_talk());
    g.step(press(.interact));
    try t.expectEqual(@as(u8, 0), g.talk.?.page);
    // holding E does not skip pages, walking does nothing
    g.step(press(.interact));
    const before = g.player.pos;
    g.step(press(.left));
    try t.expectEqual(before, g.player.pos);
    for (1..dialogue.princess.len) |page| {
        g.step(press(.interact));
        try t.expectEqual(@as(u8, @intCast(page)), g.talk.?.page);
        g.step(.empty);
    }
    g.step(press(.interact));
    try t.expect(g.talk == null);
    // facing away: nobody to talk to
    g.player.dir = .left;
    try t.expect(!g.can_talk());
}

test "same input, same result" {
    var a = Game.init(&world_mod.overworld);
    var b = Game.init(&world_mod.overworld);
    var acts: input.Actions = .empty;
    for (0..300) |i| {
        acts = .empty;
        if (i % 7 < 4) acts.insert(.right);
        if (i % 11 < 3) acts.insert(.up);
        if (i % 50 == 0) acts.insert(.roll);
        if (i % 3 == 0) acts.insert(.run);
        a.step(acts);
        b.step(acts);
    }
    try std.testing.expectEqual(a.player.pos, b.player.pos);
    try std.testing.expectEqual(a.tick, b.tick);
}
