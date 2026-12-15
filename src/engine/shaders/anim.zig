//! sheet pixel origin of a cell's current animation frame, shared by both shaders

// shared by both shaders; returns an int because the backend mis-stores returned arrays
const layout = @import("engine:shaders/layout.zig");

pub fn origin(cell: u32, w_tiles: u32, h_tiles: u32, time: u32, phase: u32) u32 {
    const C = layout.Cell;
    const frames = layout.get(C, "frames_minus1", cell) + 1;
    const ticks = @max(layout.get(C, "ticks", cell), 1);
    const f = (time / ticks + phase) % frames;
    const axis_y = layout.get(C, "axis_y", cell) != 0;
    const tx = layout.get(C, "tx", cell) + if (axis_y) 0 else f * w_tiles;
    const ty = layout.get(C, "ty", cell) + if (axis_y) f * h_tiles else 0;
    return tx * layout.tile_px | (ty * layout.tile_px) << 16;
}
