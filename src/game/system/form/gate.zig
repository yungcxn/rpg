//! what every gate only one form gets through asks: is a mob in the way

const layout = @import("engine:shader/layout.zig");
const fixed = @import("engine:fixed.zig");
const Scene = @import("../Scene.zig");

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
