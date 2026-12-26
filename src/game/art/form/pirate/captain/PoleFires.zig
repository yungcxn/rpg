//! the fire of each power on his pole's points: gold a ball struck, red his ship, blue an arm

const palette = @import("palette");
const Color = palette.Color;

pub const Power = enum(u2) { ball, ship, arm };

/// each power's fire, from its heart out
pub const colors = [3][4]Color{
    .{ .snow, .sand, .sand, .orange },
    .{ .sand, .orange, .red, .red },
    .{ .snow, .sky, .sky, .blue },
};

/// a fire that is no power's: a match, a flame in the grass
pub const plain = [4]Color{ .snow, .sand, .orange, .red };

/// how high each burns now, and what it goes to: 0 out, 1 lit
high: [3]f64 = @splat(0),
goals: [3]f64 = @splat(0),

const PoleFires = @This();

/// a blow of `power` landed: it leaps up, then it stays lit
pub fn strike(fires: *PoleFires, power: Power) void {
    const own = @backingInt(power);
    fires.goals[own] = 1;
    fires.high[own] = @max(fires.high[own], 1.35);
}

/// a blow with nothing lit by it yet: 1.4 a stab or swing, 1.5 the butt, 1.8 a salvo leaves her
pub fn leap(fires: *PoleFires, power: Power, high: f64) void {
    fires.high[@backingInt(power)] = high;
}

/// a strip frame
pub fn step(fires: *PoleFires) void {
    for (&fires.high, fires.goals) |*high, goal| high.* += (goal - high.*) * 0.22;
}

test "fires: a strike throws it up, it settles at lit, a used one goes out" {
    const t = @import("std").testing;
    var fires: PoleFires = .{};
    fires.strike(.arm);
    try t.expectEqual([3]f64{ 0, 0, 1.35 }, fires.high);
    for (0..40) |_| fires.step();
    try t.expectApproxEqAbs(1, fires.high[2], 1e-3);
    fires.goals[2] = 0;
    fires.leap(.ship, 1.8);
    for (0..40) |_| fires.step();
    try t.expectApproxEqAbs(0, fires.high[1], 1e-3);
    try t.expectApproxEqAbs(0, fires.high[2], 1e-3);
}
