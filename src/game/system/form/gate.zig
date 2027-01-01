//! what every gate only one form gets through asks: how far is he from it, is a mob in the way

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const fixed = @import("engine:fixed.zig");
const Scene = @import("../Scene.zig");

/// px of ground between his `feet` and the gate's `box`, below 0 he stands in it
pub fn gap_to(box: [4]i32, feet: [4]i32) i32 {
    var gap: i32 = std.math.minInt(i32);
    for (0..2) |axis| {
        const before = box[axis] - feet[axis] - feet[axis + 2];
        const behind = feet[axis] - box[axis] - box[axis + 2];
        gap = @max(gap, before, behind);
    }
    return gap;
}

/// a gate never shuts on a mob: one stands in or at `box`, px
pub fn crowded(scene: Scene, box: [4]i32) bool {
    const half = layout.tile_px / 2;
    for (0..scene.mobs.n) |i| if (scene.mobs.alive(i)) {
        const at = fixed.px(scene.mobs.feet(i));
        const x = at[0] - box[0];
        const y = at[1] - box[1];
        if (x > -half and x < box[2] + half and y > -half and y < box[3] + half) return true;
    };
    return false;
}
