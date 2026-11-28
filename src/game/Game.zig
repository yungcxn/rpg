// the simulation: fixed 60 ticks per second, deterministic, no window or gpu involved.
const std = @import("std");
const art = @import("art.zig");
const world_mod = @import("world.zig");
const Player = @import("Player.zig");
const input = @import("input.zig");
const lighting = @import("lighting.zig");
const dialogue = @import("dialogue.zig");
const items = @import("items.zig");
const sfx = @import("sfx.zig");

const Game = @This();

pub const ticks_per_second = 60;
// how far in front of the feet the player reaches to talk
const reach = 12;

// letters of a page appear one every this many ticks
const reveal_ticks = 2;

// an open dialogue: `page` of the speech is on screen and types itself out, the world waits
pub const Talk = struct {
    speech: *const dialogue.Speech,
    page: u8 = 0,
    // ticks since the page opened
    ticks: u16 = 0,

    fn full_text(t: Talk) []const u8 {
        return t.speech.pages[t.page];
    }

    // the part typed out so far
    pub fn text(t: Talk) []const u8 {
        const all = t.full_text();
        return all[0..@min(all.len, t.ticks / reveal_ticks)];
    }

    pub fn done(t: Talk) bool {
        return t.text().len == t.full_text().len;
    }

    pub fn last_page(t: Talk) bool {
        return t.page + 1 == t.speech.pages.len;
    }

    // E: finish typing, else turn the page, else close (returns false when closed)
    fn press(t: *Talk) bool {
        if (!t.done()) {
            t.ticks = @intCast(t.full_text().len * reveal_ticks);
            return true;
        }
        if (t.last_page()) return false;
        t.page += 1;
        t.ticks = 0;
        return true;
    }
};

world: *const world_mod.World,
tick: u32 = 0,
// ticks since midnight of the current day
day_tick: u32 = lighting.start_hour * lighting.ticks_per_hour,
player: Player,
prev: input.Actions = .empty,
talk: ?Talk = null,
inventory: items.Inventory = .{},
// world pickups already taken, by index into `world.pickup_item`
taken: std.StaticBitSet(world_mod.max_pickups) = .empty,
// the bag is open: the world waits
bag_open: bool = false,
// sounds the last tick set off (the loop plays them, tests check them)
sounds: sfx.Set = .empty,
// drawing only: how far the clock is from the last tick to the next (0..1); the loop sets
// it, so moving things are drawn between ticks on displays faster than 60 hz
draw_t: f32 = 1,

pub fn init(world: *const world_mod.World) Game {
    return .{ .world = world, .player = .init(world.spawn) };
}

pub fn step(self: *Game, actions: input.Actions) void {
    const interact = actions.contains(.interact) and !self.prev.contains(.interact);
    const cycle = actions.contains(.item) and !self.prev.contains(.item);
    const bag = actions.contains(.bag) and !self.prev.contains(.bag);
    var in: Player.Input = .{
        .x = axis(actions, .left, .right),
        .y = axis(actions, .up, .down),
        .run = actions.contains(.run),
        .roll = actions.contains(.roll) and !self.prev.contains(.roll),
    };
    self.prev = actions;
    self.sounds = .empty;
    if (cycle and self.talk == null) {
        self.inventory.cycle_held();
        self.sounds.insert(.switch_item);
    }
    if (self.talk) |*t| {
        in = .{};
        const typed = t.text().len;
        t.ticks +|= 1;
        const now = t.text();
        // a blip every second letter typed, none for spaces
        if (now.len > typed and now.len % 2 == 1 and now[now.len - 1] != ' ') {
            self.sounds.insert(.talk);
        }
        if (interact) {
            const page = t.page;
            if (!t.press()) self.talk = null;
            if (self.talk == null or self.talk.?.page != page) self.sounds.insert(.page);
        }
    } else if (bag or self.bag_open) {
        in = .{};
        if (bag) {
            self.bag_open = !self.bag_open;
            self.sounds.insert(if (self.bag_open) .bag_open else .bag_close);
        }
    } else if (interact) {
        if (self.pickup_in_reach()) |i| {
            if (self.inventory.add(self.world.pickup_item[i], 1)) {
                self.taken.set(i);
                self.sounds.insert(.pickup);
            }
            in = .{};
        } else if (self.can_talk()) {
            self.talk = .{ .speech = &dialogue.princess };
            self.sounds.insert(.page);
            in = .{};
        }
    }
    const was_rolling = self.player.mode == .roll;
    const frame = self.player.frame();
    self.player.update(in, self.world);
    if (self.player.mode == .roll and !was_rolling) self.sounds.insert(.roll);
    // footfalls on the two contact frames of the walk and run cycle
    const moving = self.player.mode == .walk or self.player.mode == .run;
    const now = self.player.frame();
    if (moving and now != frame and (now == 1 or now == 4)) self.sounds.insert(.step);
    self.tick += 1;
    self.day_tick = (self.day_tick + 1) % lighting.ticks_per_day;
}

// middle of the feet, and the point `reach` px ahead of it
fn feet_and_reach(self: *const Game) [2][2]f32 {
    const f = self.player.feet();
    const dir: [2]f32 = switch (self.player.dir) {
        .down => .{ 0, 1 },
        .up => .{ 0, -1 },
        .right => .{ 1, 0 },
        .left => .{ -1, 0 },
    };
    const mid = [2]f32{ f[0] + f[2] / 2, f[1] + f[3] / 2 };
    return .{ mid, .{ mid[0] + dir[0] * reach, mid[1] + dir[1] * reach } };
}

fn in_tile(p: [2]f32, top_left: [2]f32) bool {
    return p[0] >= top_left[0] and p[0] < top_left[0] + art.tile_px and
        p[1] >= top_left[1] and p[1] < top_left[1] + art.tile_px;
}

// the princess stands in front of the player's feet, within reach
pub fn can_talk(self: *const Game) bool {
    const pr = self.world.princess;
    return in_tile(self.feet_and_reach()[1], .{ pr[0], pr[1] + art.tile_px });
}

// an item lying under the player's feet or just in front, not taken yet
pub fn pickup_in_reach(self: *const Game) ?usize {
    const at = self.feet_and_reach();
    for (self.world.pickup_pos, 0..) |p, i| {
        if (self.taken.isSet(i)) continue;
        if (in_tile(at[0], p) or in_tile(at[1], p)) return i;
    }
    return null;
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
    self.player.place(.{ @floatFromInt(tx * art.tile_px), @floatFromInt(ty * art.tile_px) });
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

test "talk to the princess: E opens, finishes the typing, pages on, closes" {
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
    // the page types itself out; holding E does nothing, walking does nothing
    for (0..4) |_| g.step(press(.interact));
    try t.expect(!g.talk.?.done() and g.talk.?.text().len > 0);
    const before = g.player.pos;
    g.step(press(.left));
    try t.expectEqual(before, g.player.pos);
    // a press finishes the typing, the next one turns the page
    for (1..dialogue.princess.pages.len) |page| {
        g.step(press(.interact));
        try t.expect(g.talk.?.done());
        g.step(.empty);
        g.step(press(.interact));
        try t.expectEqual(@as(u8, @intCast(page)), g.talk.?.page);
        g.step(.empty);
    }
    // the last page: finish, then close
    g.step(press(.interact));
    g.step(.empty);
    g.step(press(.interact));
    try t.expect(g.talk == null);
    // facing away: nobody to talk to
    g.player.dir = .left;
    try t.expect(!g.can_talk());
}

test "pick up the lantern: E takes it into the hand, Q puts it away and back" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const i = std.mem.indexOfScalar(items.Item, g.world.pickup_item, .lantern).?;
    g.player.place(.{ g.world.pickup_pos[i][0] - 2, g.world.pickup_pos[i][1] - 16 });
    try t.expectEqual(@as(?usize, i), g.pickup_in_reach());
    g.step(press(.interact));
    try t.expect(g.taken.isSet(i) and g.inventory.held == .lantern);
    try t.expectEqual(@as(?usize, null), g.pickup_in_reach());
    g.step(press(.item));
    try t.expectEqual(@as(?items.Item, null), g.inventory.held);
    g.step(.empty);
    g.step(press(.item));
    try t.expectEqual(@as(?items.Item, .lantern), g.inventory.held);
}

test "the bag opens and closes with I, the world waits meanwhile" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.step(press(.bag));
    try t.expect(g.bag_open);
    const before = g.player.pos;
    var walk = press(.right);
    walk.insert(.bag);
    for (0..5) |_| g.step(walk);
    try t.expectEqual(before, g.player.pos);
    g.step(.empty);
    g.step(press(.bag));
    try t.expect(!g.bag_open);
}

test "sounds: steps while walking, roll, pickup, bag, item switch" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    var heard: sfx.Set = .empty;
    for (0..60) |_| {
        g.step(press(.right));
        heard = heard.unionWith(g.sounds);
    }
    try t.expect(heard.contains(.step) and !heard.contains(.roll));
    g.step(press(.roll));
    try t.expect(g.sounds.contains(.roll));
    g.step(.empty);
    g.step(press(.bag));
    try t.expect(g.sounds.contains(.bag_open));
    g.step(.empty);
    g.step(press(.bag));
    try t.expect(g.sounds.contains(.bag_close));
    _ = g.inventory.add(.lantern, 1);
    g.step(press(.item));
    try t.expect(g.sounds.contains(.switch_item));
    const i = std.mem.indexOfScalar(items.Item, g.world.pickup_item, .apple).?;
    g.player.place(.{ g.world.pickup_pos[i][0] - 2, g.world.pickup_pos[i][1] - 16 });
    g.step(press(.interact));
    try t.expect(g.sounds.contains(.pickup));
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
