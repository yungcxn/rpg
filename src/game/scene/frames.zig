//! frames and timings the actors share

const art = @import("../art.zig");
const world_mod = @import("../world.zig");
const robots_mod = @import("../robots.zig");
const Dir = art.Dir;
pub const walk_ticks = 8;
pub const shiver_ticks = 3;
pub const call_blink_ticks = robots_mod.call_ticks / 4;

const feet_dirs = [_]Dir{ .down, .up, .right };

fn feet_count(comptime lone: []const art.Strip, comptime sets: []const art.Strips) usize {
    var n: usize = 0;
    for (lone) |s| n += s.frames;
    for (sets) |m| for (feet_dirs) |d| {
        n += m.get(d).frames;
    };
    return n;
}

// every cell the strips show on feet (left mirrors right), for the sprite's top ink row
pub fn feet_cells(
    comptime lone: []const art.Strip,
    comptime sets: []const art.Strips,
) [feet_count(lone, sets)]u32 {
    @setEvalBranchQuota(100_000);
    var out: [feet_count(lone, sets)]u32 = undefined;
    var n: usize = 0;
    for (lone) |s| for (0..s.frames) |f| {
        out[n] = art.strip_cell(s, f);
        n += 1;
    };
    for (sets) |m| for (feet_dirs) |d| for (0..m.get(d).frames) |f| {
        out[n] = art.strip_cell(m.get(d), f);
        n += 1;
    };
    return out;
}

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
