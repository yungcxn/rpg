//! frames and timings the actors share
const prop = @import("../art/prop.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Herd = @import("../entity/mob/Herd.zig");
const entity_object = @import("../entity/object.zig");
pub const walk_ticks = 8;
pub const shiver_ticks = 3;
pub const call_blink_ticks = Herd.call_ticks / 4;

const feet_dirs = [_]SheetStrip.Dir{ .down, .up, .right };

fn feet_count(
    comptime lone: []const SheetStrip,
    comptime sets: []const SheetStrip.Strips,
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
    comptime lone: []const SheetStrip,
    comptime sets: []const SheetStrip.Strips,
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

pub fn object_cell(object: entity_object.Id) u32 {
    return switch (object) {
        .pot => prop.objects.pot,
        .rock => prop.objects.rock,
        .bush => prop.objects.bush,
        // never carried, drawn by its mob's file (view/mob/gargoyle.zig)
        .statue => unreachable,
    };
}
