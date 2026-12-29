//! the last candelabra's wheel of flames off its trunk: it rolls out as far as its chain goes, back

/// px of the world as seen where it stands on its rim
at: [2]f64,
from: [2]f64,
/// 1 or -1 to a side, or down and up the view
way: [2]f64,
/// px it goes
far: f64,
gone: f64 = 0,
/// how far it has turned, how wide it is seen
turned: f64 = 0,
wide: f64 = 0.3,
ticks: u16 = 0,
/// whom it met on its way out, on its way home
met: [2]Mobs.Set = @splat(.empty),

const std = @import("std");
const trig = @import("engine:trig.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const fight_form_zombie_candelabra = @import("../../../fight/form/zombie/candelabra.zig");

const Hoop = @This();
pub const radius = 15;
const all_ticks = fight_form_zombie_candelabra.wheel_ticks;

pub fn starts(at: [2]f64, way: [2]f64, far: f64) Hoop {
    const lies = [2]f64{ at[0], at[1] + 2 };
    return .{ .at = lies, .from = lies, .way = way, .far = far };
}

pub fn comes_back(self: *const Hoop) bool {
    return self.ticks > all_ticks / 2;
}

/// false: it is on its trunk again
pub fn step(self: *Hoop) bool {
    self.ticks += 1;
    if (self.ticks >= all_ticks) return false;
    const share = @as(f64, @floatFromInt(self.ticks)) / (all_ticks / 2);
    // it leaves fast and slows, then comes home faster and faster
    const left = @abs(1 - share);
    const out = 1 - left * left * left;
    const was = self.gone;
    self.gone = self.far * out;
    const sideways = self.way[0] != 0;
    const forward: f64 = if (sideways) self.way[0] else 1;
    self.turned += (self.gone - was) / radius * forward;
    // down the view a px is two of the ground
    self.at = .{
        self.from[0] + self.way[0] * self.gone,
        self.from[1] + self.way[1] * self.gone * 0.5,
    };
    const frame = @as(f64, @floatFromInt(self.ticks)) / 2;
    const opens = @max(0, @min(1, @min(frame * 0.25, (all_ticks / 2 - 1 - frame) * 0.25)));
    // toward and away from us it stays half open: on its edge it is a column of fire
    self.wide = if (sideways) @min(1, 0.3 + opens) else @max(0.6, 1 - opens);
    return true;
}

/// a place of its rim, px of the world as seen; `share` of a turn
pub fn rim(self: *const Hoop, share: f64, out: f64) [2]f64 {
    const angle = share * std.math.tau + self.turned;
    return .{
        self.at[0] + out * self.wide * trig.cos(angle),
        self.at[1] - out - 1 + out * trig.sin(angle),
    };
}

/// px of the ground it strikes at: along its way and aside of it
pub fn meets(self: *const Hoop, ground: [2]f32) bool {
    const reach: [2]f64 = if (self.way[0] != 0) .{ 15, 10 } else .{ 11, 10 };
    return @abs(ground[0] - self.at[0]) < reach[0] and @abs(ground[1] - self.at[1]) < reach[1];
}

test "hoop: it goes as far as its chain, turns back and is home where it left" {
    const t = std.testing;
    var wheel = starts(.{ 50, 60 }, .{ -1, 0 }, 30);
    var least: f64 = 50;
    while (wheel.step()) {
        least = @min(least, wheel.at[0]);
        try t.expect(wheel.wide >= 0.3 and wheel.wide <= 1);
        const top = wheel.rim(0.75, radius);
        try t.expect(top[1] < wheel.at[1] + 1);
    }
    try t.expectApproxEqAbs(20, least, 0.2);
    try t.expectApproxEqAbs(50, wheel.at[0], 4);
}
