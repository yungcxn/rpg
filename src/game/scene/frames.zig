//! frames and timings the actors share

const art = @import("../art.zig");
const world_mod = @import("../world.zig");
const robots_mod = @import("../robots.zig");
const Dir = art.Dir;
pub const walk_ticks = 8;
pub const shiver_ticks = 3;
pub const call_blink_ticks = robots_mod.call_ticks / 4;

pub fn mirrored(anim: art.Strip, dir: Dir) art.Strip {
    var out = anim;
    out.flip = dir == .left;
    return out;
}

pub fn death_frame(ticks: u16, timer: u16, frames: u32) u32 {
    if (ticks == 0) return frames - 1;
    return @min(frames - 1, @as(u32, ticks - timer) * frames / ticks);
}

pub fn facing(v: [2]f32) Dir {
    if (@abs(v[0]) > @abs(v[1])) return if (v[0] > 0) .right else .left;
    return if (v[1] > 0) .down else .up;
}

pub fn object_cell(k: world_mod.Object) u32 {
    return switch (k) {
        .pot => art.objects.pot,
        .rock => art.objects.rock,
        .bush => art.objects.bush,
    };
}
