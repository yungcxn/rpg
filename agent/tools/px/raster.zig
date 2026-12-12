//! the software rasterizer of the art tools: materials, shots and renders

// FIXME: a facade of 17 aliases (render.zig re-exports Problem and Check once more): callers
// import raster/shot.zig, render.zig, materials.zig by what they need, the hub goes
const materials = @import("raster/materials.zig");
const Shot = @import("raster/Shot.zig");
const render = @import("raster/render.zig");
const structure = @import("raster/structure.zig");

test {
    _ = materials;
    _ = Shot;
    _ = render;
    _ = @import("raster/structure.zig");
    _ = @import("raster/botany.zig");
}
