//! the software rasterizer of the art tools: materials, shots and renders

// FIXME: a facade of 17 aliases (render.zig re-exports Problem and Check once more): callers
// import raster/shot.zig, render.zig, materials.zig by what they need, the hub goes
const material_lib = @import("raster/materials.zig");
const shot = @import("raster/shot.zig");
const render_lib = @import("raster/render.zig");

pub const ss = render_lib.ss;
pub const ink = material_lib.ink;
pub const snow = material_lib.snow;
pub const Material = material_lib.Material;
pub const materials = material_lib.materials;
pub const material_index = material_lib.material_index;
pub const Vertex = shot.Vertex;
pub const Tri = shot.Tri;
pub const Mark = shot.Mark;
pub const Shot = shot.Shot;
pub const parse = shot.parse;
pub const Texture = render_lib.Texture;
pub const Options = render_lib.Options;
pub const Relief = render_lib.Relief;
pub const Problem = render_lib.Problem;
pub const Check = render_lib.Check;
pub const Part = shot.Part;
pub const print_problems = @import("raster/structure.zig").print;
pub const render = render_lib.render;

test {
    _ = material_lib;
    _ = shot;
    _ = render_lib;
    _ = @import("raster/structure.zig");
    _ = @import("raster/botany.zig");
}
