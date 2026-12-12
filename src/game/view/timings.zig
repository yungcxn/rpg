//! frames and timings the actors share
const overworld = @import("../world/overworld.zig");
const Mobs = @import("../entities/Mobs.zig");
const art_props = @import("../art/props.zig");
const engine = @import("engine");
const Herd = @import("../entities/mobs/Herd.zig");
const objects = @import("../entities/objects.zig");
pub const walk_ticks = 8;
pub const shiver_ticks = 3;
pub const call_blink_ticks = Herd.call_ticks / 4;

const feet_dirs = [_]engine.Strip.Dir{ .down, .up, .right };

fn feet_count(
    comptime lone: []const engine.Strip,
    comptime sets: []const engine.Strip.Strips,
) usize {
    var n: usize = 0;
    for (lone) |s| n += s.frames;
    for (sets) |m| for (feet_dirs) |d| {
        n += m.get(d).frames;
    };
    return n;
}

// every cell the strips show on feet (left mirrors right), for the sprite's top ink row
pub fn feet_cells(
    comptime lone: []const engine.Strip,
    comptime sets: []const engine.Strip.Strips,
) [feet_count(lone, sets)]u32 {
    @setEvalBranchQuota(100_000);
    var out: [feet_count(lone, sets)]u32 = undefined;
    var n: usize = 0;
    for (lone) |s| for (0..s.frames) |f| {
        out[n] = s.cell(f);
        n += 1;
    };
    for (sets) |m| for (feet_dirs) |d| for (0..m.get(d).frames) |f| {
        out[n] = m.get(d).cell(f);
        n += 1;
    };
    return out;
}

pub fn mirrored(anim: engine.Strip, dir: engine.Strip.Dir) engine.Strip {
    var out = anim;
    out.flip = dir == .left;
    return out;
}

pub fn death_frame(ticks: u16, timer: u16, frames: u32) u32 {
    if (ticks == 0) return frames - 1;
    return @min(frames - 1, @as(u32, ticks - timer) * frames / ticks);
}

pub fn object_cell(k: objects.Object) u32 {
    return switch (k) {
        .pot => art_props.objects.pot,
        .rock => art_props.objects.rock,
        .bush => art_props.objects.bush,
    };
}
