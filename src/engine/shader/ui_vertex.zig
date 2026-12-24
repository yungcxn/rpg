//! ui pass vertex shader: one quad per screen sprite, on whole art px of the view, over the world

const std = @import("std");
const spv = std.spirv;
const layout = @import("engine:shader/layout.zig");
const anim = @import("engine:shader/anim.zig");
const push = @import("engine:shader/push.zig");
const sprite = @import("engine:shader/sprite.zig");

const tint_out = @extern(*addrspace(.output) u32, .{
    .name = "tint",
    .decoration = .{ .location = 4 },
});

export fn main() callconv(.spirv_vertex) void {
    const s = sprite.buffer.items[spv.instance_index - 1];
    const at_corner = sprite.corner(spv.vertex_index);
    const shape = sprite.shape(s);
    const origin = sprite.at(s);
    const uv = at_corner * shape.px;
    const pos = origin + uv;
    const screen = layout.get(layout.Size, "screen", s.size) != 0;
    const present = layout.get(layout.Cell, "present", s.cell) != 0;
    const on: f32 = if (screen and present) 1.0 else 0.0;

    spv.position_out.* = .{
        on * (pos[0] / push.pc.view[0] * 2.0 - 1.0),
        on * (pos[1] / push.pc.view[1] * 2.0 - 1.0),
        0.0,
        1.0,
    };
    sprite.uv_out.* = uv;
    sprite.origin_out.* = origin;
    sprite.org_out.* = anim.origin(s.cell, shape.w, shape.h, push.pc.time, shape.phase);
    sprite.quad_out.* = sprite.quad_of(s, shape.w, shape.h) |
        layout.put(layout.Quad, "menu", layout.get(layout.Size, "second_page", s.size));
    tint_out.* = layout.get(
        layout.Size,
        "tint",
        s.size,
    ) | layout.get(layout.Cell, "tint", s.cell) << layout.status_shift;
}
