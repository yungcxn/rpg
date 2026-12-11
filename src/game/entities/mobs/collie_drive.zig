//! a curved run (the collie's drive): it sets off toward the player's way out and turns back

const vec = @import("engine").vec;
const Vec2 = @import("engine").vec.Vec2;

pub fn turn(v: Vec2, angle: f32) Vec2 {
    const c = @cos(angle);
    const s = @sin(angle);
    return .{ v[0] * c - v[1] * s, v[0] * s + v[1] * c };
}

pub fn side(aim: Vec2, drift: Vec2, i: usize) f32 {
    const cross = aim[0] * drift[1] - aim[1] * drift[0];
    if (@abs(cross) > vec.min_len) return if (cross > 0) 1 else -1;
    return if (i % 2 == 0) 1 else -1;
}

pub fn per_tick(curve: f32, active: u16) f32 {
    return 2 * curve / @as(f32, @floatFromInt(active));
}

// headings mirror around the locked aim, so the run ends on the aim's line
pub fn start(r: anytype, i: usize, curve: f32, active: u16) void {
    const s = side(r.aim[i], r.drift, i);
    const step_by = per_tick(curve, active);
    r.bend[i] = -s * step_by;
    r.aim[i] = turn(r.aim[i], s * (curve + step_by / 2));
}

pub fn step(r: anytype, i: usize) void {
    r.aim[i] = turn(r.aim[i], r.bend[i]);
    r.face[i] = r.aim[i];
}
