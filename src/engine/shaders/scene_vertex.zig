//! scene pass vertex shader: one quad for the map, one per sprite

const std = @import("std");
const spv = std.spirv;
const layout = @import("engine:shaders/layout.zig");
const anim = @import("engine:shaders/anim.zig");
const push = @import("engine:shaders/push.zig");
const sprite = @import("engine:shaders/sprite.zig");

const sprites = @extern(*addrspace(.uniform) layout.Sprites, .{
    .name = "sprites",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_sprites } },
});

const uv_out = @extern(*addrspace(.output) @Vector(2, f32), .{
    .name = "uv",
    .decoration = .{ .location = 0 },
});
const org_out = @extern(*addrspace(.output) u32, .{
    .name = "org",
    .decoration = .{ .location = 1 },
});
const quad_out = @extern(*addrspace(.output) u32, .{
    .name = "quad",
    .decoration = .{ .location = 2 },
});
// world position of the quad's top left art pixel corner (0 for the map), exact per quad
const origin_out = @extern(*addrspace(.output) @Vector(2, f32), .{
    .name = "origin",
    .decoration = .{ .location = 3 },
});
// the tint varying: the solid tint in its low 4 bits, the status tint (Cell.tint) above them
const tint_out = @extern(*addrspace(.output) u32, .{
    .name = "tint",
    .decoration = .{ .location = 4 },
});

export fn main() callconv(.spirv_vertex) void {
    const inst = spv.instance_index;
    const at_corner = sprite.corner(spv.vertex_index);
    const vw = push.pc.view[0];
    const vh = push.pc.view[1];

    var pos: @Vector(2, f32) = at_corner * @Vector(2, f32){ vw, vh };
    var uv = pos;
    var org: u32 = 0;
    var quad: u32 = @bitCast(layout.Quad{ .is_map = true });
    var on: f32 = 1.0;
    var origin: @Vector(2, f32) = .{ 0, 0 };
    var tint: u32 = 0;

    if (inst > 0) {
        const s = sprites.items[inst - 1];
        const shape = sprite.shape(s);
        org = anim.origin(s.cell, shape.w, shape.h, push.pc.time, shape.phase);
        const screen = layout.get(layout.Size, "screen", s.size) != 0;
        const unlit = screen or layout.get(layout.Size, "unlit", s.size) != 0;
        const x0 = if (screen) s.x else s.x - push.pc.cam[0];
        const y0 = if (screen) s.y else s.y - push.pc.cam[1];
        uv = at_corner * shape.px;
        pos = .{ x0 + uv[0], y0 + uv[1] };
        quad = sprite.quad_of(s, shape.w, shape.h) |
            layout.put(layout.Quad, "unlit", @intFromBool(unlit)) |
            layout.put(layout.Quad, "glow", layout.get(layout.Cell, "glow", s.cell));
        origin = .{ s.x, s.y };
        tint = layout.get(
            layout.Size,
            "tint",
            s.size,
        ) | layout.get(layout.Cell, "tint", s.cell) << layout.status_shift;
        const block = layout.get(layout.Size, "block", s.size) != 0;
        on = if (block) 0.0 else @floatFromInt(layout.get(layout.Cell, "present", s.cell));
    }

    spv.position_out.* = .{
        on * (pos[0] / vw * 2.0 - 1.0),
        on * (pos[1] / vh * 2.0 - 1.0),
        0.0,
        1.0,
    };
    uv_out.* = uv;
    origin_out.* = origin;
    org_out.* = org;
    quad_out.* = quad;
    tint_out.* = tint;
}
