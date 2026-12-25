//! a crow of the gallows oak: it sits on its twig, goes up at a blow, comes back by itself

/// px in the world, the last one over the ground
at: [3]f32 = .{ 0, 0, 0 },
/// ticks it is up already, 0: it sits, the tree's own picture has it
up: u16 = 0,
// ticks it stays up at least
stays: u16 = 0,
left: bool = false,

const std = @import("std");
const trig = @import("engine:trig.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");

const Crow = @This();
const Fx = wolf_pack.Of(.treefx);
pub const count = 3;
/// ticks a blow keeps them up, each later one longer, and after which it is home at the latest
const stays_ticks = 52;
const stays_more = 10;
const home_by = 130;
// px a tick at most
const speed = 2.1;

pub fn scare(self: *Crow, nth: usize, seat: [3]f32) void {
    if (self.up == 0) {
        self.at = seat;
        self.up = 1;
    }
    self.stays = self.up + stays_ticks + stays_more * @as(u16, @intCast(nth));
}

/// `seat` its twig as it is now, `him` the ground it circles over
pub fn step(self: *Crow, nth: usize, seat: [3]f32, him: [2]f32) void {
    if (self.up == 0) return;
    self.up += 1;
    const own: f64 = @floatFromInt(nth);
    const turn = 0.6 + own * 2.1 + @as(f64, @floatFromInt(self.up)) * 0.08;
    const homing = self.up >= self.stays;
    const round = [3]f32{
        him[0] + @as(f32, @floatCast(trig.cos(turn) * (30 + 6 * own))),
        him[1],
        @floatCast(50 + 9 * trig.sin(turn * 1.4 + own) + own * 3),
    };
    const goal = if (homing) seat else round;
    const late: f32 = @floatFromInt(self.up -| self.stays);
    const pull: f32 = if (homing) @min(0.25, 0.05 + late * 0.008) else 0.05;
    const way = (@as(@Vector(3, f32), goal) - @as(@Vector(3, f32), self.at)) *
        @as(@Vector(3, f32), @splat(pull));
    const long = @sqrt(@reduce(.Add, way * way));
    const share = if (long > speed) speed / long else 1;
    self.at = @as(@Vector(3, f32), self.at) + way * @as(@Vector(3, f32), @splat(share));
    if (self.up < 12) self.at[2] += 0.4;
    self.left = way[0] < 0;
    const off = @as(@Vector(3, f32), seat) - @as(@Vector(3, f32), self.at);
    const near = @reduce(.And, @abs(off) < @as(@Vector(3, f32), @splat(2)));
    if (homing and (near or late > home_by)) self.up = 0;
}

/// its tree is gone: up and away till nobody sees it
pub fn flies_off(self: *Crow, nth: usize) void {
    if (self.up == 0) return;
    self.up += 1;
    const side: f32 = if (nth == 1) 1 else -1;
    const own: f32 = @floatFromInt(nth);
    self.at[0] += side * (1.5 + 0.3 * own);
    self.at[2] += 1.1 + 0.2 * own;
    self.left = side < 0;
    if (self.at[2] > out_of_sight) self.up = 0;
}
// px up
const out_of_sight = 190;

pub fn frame(self: *const Crow, nth: usize) *const wolf_pack.Frame {
    const beats = [_]Fx.Move{ .crow_up, .crow_mid, .crow_down, .crow_mid };
    const quick: u4 = if (self.up < 20) 1 else 2;
    const move = beats[((self.up >> quick) + nth) & 3];
    return &wolf_pack.frames[Fx.strip(move, 3, .right).first];
}

test "a crow whose tree is gone flies out of sight and is down again for the next" {
    const t = std.testing;
    var crow: Crow = .{};
    crow.flies_off(0);
    try t.expectEqual(0, crow.up);
    crow.scare(0, .{ 100, 200, 30 });
    for (0..60) |_| crow.flies_off(0);
    try t.expect(crow.up > 0 and @abs(crow.at[0] - 100) > 60);
    for (0..160) |_| crow.flies_off(0);
    try t.expectEqual(0, crow.up);
}

test "a scared crow circles over him and is back on its twig in the end" {
    const t = std.testing;
    var crow: Crow = .{};
    const seat = [3]f32{ 100, 200, 30 };
    crow.scare(1, seat);
    for (0..40) |_| crow.step(1, seat, .{ 130, 200 });
    try t.expect(crow.up > 0 and crow.at[2] > 35);
    for (0..260) |_| crow.step(1, seat, .{ 130, 200 });
    try t.expectEqual(0, crow.up);
}
