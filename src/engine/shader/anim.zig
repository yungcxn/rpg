//! sheet pixel origin of a cell's current animation frame, shared by both shaders

const layout = @import("engine:shader/layout.zig");

// x | y << 16 in one int: the backend mis-stores returned arrays
pub fn origin(cell: u32, w_tiles: u32, h_tiles: u32, time: u32, phase: u32) u32 {
    const C = layout.Cell;
    const frames = layout.get(C, "frames_minus1", cell) + 1;
    const ticks = @max(layout.get(C, "ticks", cell), 1);
    // FIXME perf: a u32 division and modulo by runtime values per map screen pixel (the overlay
    //   cell and often the ground cell; ~15-20 instructions each on a gpu), though most tiles are
    //   static (frames_minus1 = 0)
    //   fix: cell_texel (scene_fragment.zig) skips anim.origin when frames_minus1 is 0 (uniform per
    //   16x16 tile)
    //   gain: small (~0.01 ms at boost clocks, more at low clocks); /9-64 after art resolution
    const f = (time / ticks + phase) % frames;
    const axis_y = layout.get(C, "axis_y", cell) != 0;
    const tx = layout.get(C, "tx", cell) + if (axis_y) 0 else f * w_tiles;
    const ty = layout.get(C, "ty", cell) + if (axis_y) f * h_tiles else 0;
    return tx * layout.tile_px | (ty * layout.tile_px) << 16;
}
