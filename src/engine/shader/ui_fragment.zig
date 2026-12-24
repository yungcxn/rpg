//! ui pass fragment shader: a screen sprite's art pixels in their palette colors, unlit

const layout = @import("engine:shader/layout.zig");
const sprite = @import("engine:shader/sprite.zig");
const lights = @import("engine:shader/lights.zig");
const color = @import("engine:shader/color.zig");

const tint_in = @extern(*addrspace(.input) u32, .{
    .name = "tint",
    .decoration = .{ .flat = 4 },
});
const out_color = @extern(*addrspace(.output) @Vector(4, f32), .{
    .name = "out_color",
    .decoration = .{ .location = 0 },
});

export fn main() callconv(.{ .spirv_fragment = .{} }) void {
    const quad = sprite.quad_in.*;
    const p = sprite.uv_in.*;
    const x: i32 = @intFromFloat(@floor(p[0]));
    const y: i32 = @intFromFloat(@floor(p[1]));
    const at = sprite.sheet_pos(x, y, sprite.org_in.*, quad, sprite.origin_in.*);
    var index: u32 = 0;
    if (at != sprite.outside) index = if (layout.get(layout.Quad, "menu", quad) != 0)
        sprite.menu_index(at & 0xffff, at >> 16)
    else
        sprite.sheet_index(at & 0xffff, at >> 16);
    if (index == 0) {
        out_color.* = @splat(0);
        return;
    }
    const solid = tint_in.* & 15;
    if (solid != 0) index = solid;
    out_color.* = color.out(lights.tinted(tint_in.* >> layout.status_shift & 7, index));
}
