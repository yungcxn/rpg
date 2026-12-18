//! sheet pixel origin of a cell's current animation frame, shared by both shaders

const layout = @import("engine:shader/layout.zig");

// x | y << 16 in one int: the backend mis-stores returned arrays
pub fn origin(cell: u32, w_tiles: u32, h_tiles: u32, time: u32, phase: u32) u32 {
    const C = layout.Cell;
    const frames = layout.get(C, "frames_minus1", cell) + 1;
    const ticks = @max(layout.get(C, "ticks", cell), 1);
    // most cells are still: no division per pixel for them (uniform per tile)
    var f: u32 = 0;
    if (frames > 1) f = (time / ticks + phase) % frames;
    const axis_y = layout.get(C, "axis_y", cell) != 0;
    const tx = layout.get(C, "tx", cell) + if (axis_y) 0 else f * w_tiles;
    const ty = layout.get(C, "ty", cell) + if (axis_y) f * h_tiles else 0;
    return tx * layout.tile_px | (ty * layout.tile_px) << 16;
}
