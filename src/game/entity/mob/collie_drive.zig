//! a curved run (the collie's drive): it sets off toward the player's way out and turns back
const engine_vecmath = @import("engine:vecmath.zig");
const Mobs = @import("../Mobs.zig");

pub fn turn(v: @Vector(2, f32), angle: f32) @Vector(2, f32) {
    const c = @cos(angle);
    const s = @sin(angle);
    return .{ v[0] * c - v[1] * s, v[0] * s + v[1] * c };
}

pub fn side(aim: @Vector(2, f32), drift: @Vector(2, f32), i: usize) f32 {
    const cross = aim[0] * drift[1] - aim[1] * drift[0];
    if (@abs(cross) > engine_vecmath.min_len) return if (cross > 0) 1 else -1;
    return if (i % 2 == 0) 1 else -1;
}

pub fn per_tick(curve: f32, active: u16) f32 {
    return 2 * curve / @as(f32, @floatFromInt(active));
}

// headings mirror around the locked aim, so the run ends on the aim's line
pub fn start(mobs: *Mobs, i: usize, curve: f32, active: u16) void {
    const turn_side = side(mobs.aim[i], mobs.target_drift, i);
    const step_by = per_tick(curve, active);
    mobs.bend[i] = -turn_side * step_by;
    mobs.aim[i] = turn(mobs.aim[i], turn_side * (curve + step_by / 2));
}

pub fn step(mobs: *Mobs, i: usize) void {
    mobs.aim[i] = turn(mobs.aim[i], mobs.bend[i]);
    mobs.face[i] = mobs.aim[i];
}
