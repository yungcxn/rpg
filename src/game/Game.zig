// the simulation: fixed 60 ticks per second, deterministic, no window or gpu involved.
const std = @import("std");
const art = @import("art.zig");
const world_mod = @import("world.zig");
const Player = @import("Player.zig");
const input = @import("input.zig");
const lighting = @import("lighting.zig");

const Game = @This();

pub const ticks_per_second = 60;
const max_dust = 8;
const dust_frame_ticks = 5;
pub const dust_life = art.dust.frames * dust_frame_ticks;

pub const Dust = struct {
    x: f32,
    y: f32,
    age: u32 = dust_life,

    pub fn alive(d: Dust) bool {
        return d.age < dust_life;
    }
};

world: *const world_mod.World,
tick: u32 = 0,
// ticks since midnight of the current day
day_tick: u32 = lighting.start_hour * lighting.ticks_per_hour,
player: Player,
prev: input.Actions = .empty,
dust: [max_dust]Dust = @splat(.{ .x = 0, .y = 0 }),
next_dust: usize = 0,

pub fn init(world: *const world_mod.World) Game {
    return .{ .world = world, .player = .init(world.spawn) };
}

pub fn step(self: *Game, actions: input.Actions) void {
    const in: Player.Input = .{
        .x = axis(actions, .left, .right),
        .y = axis(actions, .up, .down),
        .run = actions.contains(.run),
        .roll = actions.contains(.roll) and !self.prev.contains(.roll),
    };
    self.prev = actions;
    for (&self.dust) |*d| if (d.alive()) {
        d.age += 1;
    };
    if (self.player.update(in, self.world)) self.spawn_dust();
    self.tick += 1;
    self.day_tick = (self.day_tick + 1) % lighting.ticks_per_day;
}

fn axis(a: input.Actions, neg: input.Action, pos: input.Action) i2 {
    return @as(i2, @intFromBool(a.contains(pos))) - @intFromBool(a.contains(neg));
}

fn spawn_dust(self: *Game) void {
    const p = self.player.sprite();
    self.dust[self.next_dust] = .{ .x = p.x, .y = p.y + art.tile_px, .age = 0 };
    self.next_dust = (self.next_dust + 1) % max_dust;
}

pub fn dust_sprite(d: Dust) art.Sprite {
    return art.sprite(d.x, d.y, art.strip_cell(art.dust, d.age / dust_frame_ticks), 1, 1);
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

test "roll needs a fresh press and leaves dust" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    var roll: input.Actions = .empty;
    roll.insert(.roll);
    g.step(roll);
    try t.expectEqual(Player.Mode.roll, g.player.mode);
    try t.expect(g.dust[0].alive());
    for (0..Player.roll_ticks + 5) |_| g.step(roll);
    try t.expectEqual(Player.Mode.idle, g.player.mode);
    try t.expect(!g.dust[1].alive());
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
