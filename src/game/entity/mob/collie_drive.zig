//! a curved run (the collie's drive): it sets off toward the player's way out and turns back
const fixed = @import("engine:fixed.zig");
const Mobs = @import("../Mobs.zig");

// FIXME wpx: the same as fixed.turn_of; fix: callers (start, test_collie, debug.zig) use it
/// the turn by `angle` radians: its cos and sin times `one` (engine/fixed.zig rotate)
pub fn turn(angle: f32) @Vector(2, i32) {
    const way = @Vector(2, f32){ @cos(angle), @sin(angle) };
    return @intFromFloat(@round(way * @as(@Vector(2, f32), @splat(fixed.one))));
}

pub fn side(aim: @Vector(2, i32), drift: @Vector(2, i32), i: usize) i32 {
    const cross = @as(i64, aim[0]) * drift[1] - @as(i64, aim[1]) * drift[0];
    if (cross != 0) return if (cross > 0) 1 else -1;
    return if (i % 2 == 0) 1 else -1;
}

pub fn per_tick(curve: f32, active: u16) f32 {
    return 2 * curve / @as(f32, @floatFromInt(active));
}

// headings mirror around the locked aim, so the run ends on the aim's line; each turn is
// rounded back to `one` long
pub fn start(mobs: *Mobs, i: usize, curve: f32, active: u16) void {
    const turn_side: f32 = @floatFromInt(side(mobs.aim[i], mobs.target_drift, i));
    const step_by = per_tick(curve, active);
    mobs.bend[i] = turn(-turn_side * step_by);
    const out = turn(turn_side * (curve + step_by / 2));
    mobs.aim[i] = fixed.unit(fixed.rotate(mobs.aim[i], out));
}

pub fn step(mobs: *Mobs, i: usize) void {
    mobs.aim[i] = fixed.unit(fixed.rotate(mobs.aim[i], mobs.bend[i]));
    mobs.face[i] = mobs.aim[i];
}
