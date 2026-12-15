//! frames and timings the actors share
const art_props = @import("../art/props.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const EntitiesMobsHerd = @import("../entities/mobs/Herd.zig");
const entities_objects = @import("../entities/objects.zig");
pub const walk_ticks = 8;
pub const shiver_ticks = 3;
pub const call_blink_ticks = EntitiesMobsHerd.call_ticks / 4;

const feet_dirs = [_]EngineSheetStrip.Dir{ .down, .up, .right };

fn feet_count(
    comptime lone: []const EngineSheetStrip,
    comptime sets: []const EngineSheetStrip.Strips,
) usize {
    var count: usize = 0;
    for (lone) |strip| count += strip.frames;
    for (sets) |strips| for (feet_dirs) |dir| {
        count += strips.get(dir).frames;
    };
    return count;
}

// every cell the strips show on feet (left mirrors right), for the sprite's top ink row
pub fn feet_cells(
    comptime lone: []const EngineSheetStrip,
    comptime sets: []const EngineSheetStrip.Strips,
) [feet_count(lone, sets)]u32 {
    @setEvalBranchQuota(100_000);
    var out: [feet_count(lone, sets)]u32 = undefined;
    var count: usize = 0;
    for (lone) |strip| for (0..strip.frames) |frame| {
        out[count] = strip.cell(frame);
        count += 1;
    };
    for (sets) |strips| for (feet_dirs) |dir| for (0..strips.get(dir).frames) |frame| {
        out[count] = strips.get(dir).cell(frame);
        count += 1;
    };
    return out;
}

pub fn mirrored(anim: EngineSheetStrip, dir: EngineSheetStrip.Dir) EngineSheetStrip {
    var out = anim;
    out.flip = dir == .left;
    return out;
}

pub fn death_frame(ticks: u16, timer: u16, frames: u32) u32 {
    if (ticks == 0) return frames - 1;
    return @min(frames - 1, @as(u32, ticks - timer) * frames / ticks);
}

pub fn object_cell(object: entities_objects.Object) u32 {
    return switch (object) {
        .pot => art_props.objects.pot,
        .rock => art_props.objects.rock,
        .bush => art_props.objects.bush,
    };
}
