//! sheet pixel origin of a cell's current animation frame, shared by both shaders

// shared by both shaders; returns an int because the backend mis-stores returned arrays.
const L = @import("layout.zig");

pub fn origin(cell: u32, w_tiles: u32, h_tiles: u32, time: u32, phase: u32) u32 {
    const C = L.Cell;
    const frames = L.get(C, "frames_minus1", cell) + 1;
    const ticks = @max(L.get(C, "ticks", cell), 1);
    const f = (time / ticks + phase) % frames;
    const axis_y = L.get(C, "axis_y", cell) != 0;
    const tx = L.get(C, "tx", cell) + if (axis_y) 0 else f * w_tiles;
    const ty = L.get(C, "ty", cell) + if (axis_y) f * h_tiles else 0;
    return tx * L.tile_px | (ty * L.tile_px) << 16;
}
