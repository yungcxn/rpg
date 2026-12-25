//! a lump of earth out of the roots, or a splinter of wood: it turns in the air, once it is down

/// px in the world, the last one over the ground, and px a tick
at: [3]f32 = .{ 0, 0, 0 },
way: [3]f32 = .{ 0, 0, 0 },
kind: Kind = .rock,
/// which of its three sizes
size: u2 = 0,
level: u2 = 1,
flip: bool = false,
age: u16 = 0,
live: bool = false,

const wolf_pack = @import("../../../art/form/wolf/pack.zig");

const Lump = @This();
const Fx = wolf_pack.Of(.treefx);
pub const Kind = enum { rock, chip };
const falls = 0.075;

/// a throw `ticks` long that comes down `far` px from `at`
pub fn thrown(at: [3]f32, far: [2]f32, ticks: f32) Lump {
    return .{
        .at = at,
        .way = .{ far[0] / ticks, far[1] / ticks, falls * ticks / 2 - at[2] / ticks },
        .live = true,
    };
}

/// true on the tick it comes down
pub fn step(self: *Lump) bool {
    if (!self.live) return false;
    self.age += 1;
    for (self.at[0..2], self.way[0..2]) |*at, way| at.* += way;
    self.at[2] += self.way[2];
    self.way[2] -= falls;
    if (self.at[2] > 0) return false;
    self.live = false;
    return true;
}

pub fn frame(self: *const Lump) *const wolf_pack.Frame {
    const strip = Fx.strip(switch (self.kind) {
        .rock => ([_]Fx.Move{ .rock0, .rock1, .rock2, .rock2 })[self.size],
        .chip => ([_]Fx.Move{ .chip0, .chip1, .chip2, .chip2 })[self.size],
    }, self.level, .right);
    var tick: u32 = self.age;
    const whole = wolf_pack.ticks_of(strip);
    // a flight goes round its few pictures twice at most
    while (tick >= whole) tick -= whole;
    return &wolf_pack.frames[strip.first + wolf_pack.frame_at(strip, tick)];
}

test "a lump comes down where it was thrown to" {
    const t = @import("std").testing;
    var lump = Lump.thrown(.{ 10, 20, 8 }, .{ 40, -5 }, 34);
    var ticks: usize = 1;
    while (!lump.step()) ticks += 1;
    try t.expect(ticks >= 32 and ticks <= 37);
    try t.expectApproxEqAbs(50, lump.at[0], 3);
    try t.expectApproxEqAbs(15, lump.at[1], 1);
}
