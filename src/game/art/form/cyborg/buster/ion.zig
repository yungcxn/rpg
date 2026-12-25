//! the light in his fist: teeth torn off it, arcs that climb his arm, the plates standing off

const std = @import("std");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const load_light = @import("load_light.zig");
const flotsam = @import("flotsam.zig");

const float = cyborg_ink.float;
const noise = cyborg_ink.noise;
const tau = std.math.tau;
const glow = &flotsam.violet;

/// behind his body: teeth of light torn off the fist
pub fn ion_back(pen: anytype, at: [2]f64, t: usize, power: f64) void {
    if (power <= 0) return;
    for (0..9) |k| {
        const a = float(k) * tau / 9 + float(t / 2) * 0.7;
        const long = 3 + power * (1 + 4.5 * noise(k, t / 2));
        const x = at[0] + trig.cos(a) * 1.5;
        const y = at[1] + trig.sin(a) * 1.5;
        const tip = [2]f64{ x + trig.cos(a) * long, y + trig.sin(a) * long };
        cyborg_ink.line(pen, x, y, tip[0], tip[1], glow[2..4]);
        cyborg_ink.ray(pen, x, y, a, long * 0.7, glow[0..3]);
    }
}

const knuckles = [_][]const u8{
    ".kkkkkk.", "kieWWWWk", "kpiiiiek", "kieWWWWk",
    "kpiiiiek", "kpieeWWk", ".kkkkkk.",
};

/// over his body: arcs climb from the shoulder to the knuckles, the plates stand off the arm
pub fn ion_front(pen: anytype, root: [2]f64, at: [2]f64, t: usize, power: f64) void {
    if (power <= 0) return;
    const angle = trig.atan2(at[1] - root[1], at[0] - root[0]);
    const across = [2]f64{ -trig.sin(angle), trig.cos(angle) };
    for (0..2) |k| {
        if (power < 0.3) break;
        const u = cyborg_ink.wrap(float(t) * 0.13 + float(k) * 0.5, 1);
        const on = cyborg_ink.mix(root, at, u);
        const w = 5 + u * 2;
        flotsam.bolt(pen, .{ on[0] - across[0] * w, on[1] - across[1] * w }, .{
            on[0] + across[0] * w, on[1] + across[1] * w,
        }, t + k * 9, 2, glow[0..2]);
    }
    if (power > 0.6) flotsam.stamp(pen, &knuckles, at);
    const steel = cyborg_ink.in_light(pen, &.{});
    const off = 3 + power * 2.4;
    const mid = cyborg_ink.mix(root, at, 0.55);
    for ([2]f64{ -1, 1 }) |side| {
        const x = mid[0] + across[0] * off * side;
        const y = mid[1] + across[1] * off * side;
        flotsam.sliver(steel, .{ x, y }, angle + 0.3 * side, 5, &.{ .ink, .sand, .ink });
    }
}

/// how his own px near the fist turn, null: not at all
pub fn tint(at: [2]f64, power: f64) ?load_light.Tint {
    if (power <= 0) return null;
    return .{
        .ramp = &.{ .purple, .pink, .peach, .snow },
        .x = at[0],
        .y = at[1],
        .radius = 2 + power * 2.2,
    };
}
