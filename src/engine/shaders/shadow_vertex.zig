//! shadow pass vertex shader: each sprite's silhouette thrown onto the ground by the sun

const std = @import("std");
const spv = std.spirv;
const layout = @import("engine:shaders/layout.zig");
const anim = @import("engine:shaders/anim.zig");
const sun = @import("engine:shaders/sun.zig");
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
const origin_out = @extern(*addrspace(.output) @Vector(2, f32), .{
    .name = "origin",
    .decoration = .{ .location = 3 },
});
const feet_out = @extern(*addrspace(.output) f32, .{
    .name = "feet",
    .decoration = .{ .location = 4 },
});

export fn main() callconv(.spirv_vertex) void {
    const s = sprites.items[spv.instance_index - 1];
    const at_corner = sprite.corner(spv.vertex_index);
    const cx = at_corner[0];
    const cy = at_corner[1];
    const shape = sprite.shape(s);
    const w_px = shape.px[0];
    const h_px = shape.px[1];
    const uv = at_corner * shape.px;

    const up = layout.get_signed(layout.Size, "feet_up", s.size);
    const right = layout.get_signed(layout.Size, "feet_x", s.size);
    const feet = [2]f32{ s.x + w_px / 2.0 + right, s.y + h_px - up };
    const flat = layout.get(layout.Size, "flat", s.size) != 0;
    const lift = sun.cast_lift(h_px - up - uv[1], flat);
    var at = sun.thrown(feet, uv[0] - w_px / 2.0 - right, lift, push.pc.sun_shadow);

    // a terrain block covers its footprint swept along the shadow up to its top
    const block = layout.get(layout.Size, "block", s.size) != 0;
    var block_uv: @Vector(2, f32) = .{ 0, 0 };
    if (block) {
        const bw: f32 = @floatFromInt(layout.get(layout.Block, "w", s.cell));
        const bh: f32 = @floatFromInt(layout.get(layout.Block, "h", s.cell));
        const top: f32 = @floatFromInt(layout.get(layout.Block, "top", s.cell));
        const sx = top * push.pc.sun_shadow[0];
        const sy = top * push.pc.sun_shadow[1];
        const x0 = s.x + @min(sx, 0.0);
        const y0 = s.y + @min(sy, 0.0);
        const x1 = s.x + bw + @max(sx, 0.0);
        const y1 = s.y + bh + @max(sy, 0.0);
        at = .{ x0 + cx * (x1 - x0), y0 + cy * (y1 - y0) };
        block_uv = .{ at[0], at[1] };
    }
    const o = layout.shadow_origin(push.pc.cam);
    const x = at[0] - o[0];
    const y = at[1] - o[1];

    const unlit = layout.get(
        layout.Size,
        "screen",
        s.size,
    ) != 0 or layout.get(layout.Size, "unlit", s.size) != 0;
    const present = block or layout.get(layout.Cell, "present", s.cell) != 0;
    const tinted = layout.get(layout.Size, "tint", s.size) != 0;
    const on: f32 = if (unlit or tinted or !present or push.pc.sun == 0) 0.0 else 1.0;
    spv.position_out.* = .{
        on * (x / layout.shadow_w * 2.0 - 1.0),
        on * (y / layout.shadow_h * 2.0 - 1.0),
        0.0,
        1.0,
    };
    uv_out.* = if (block) block_uv else uv;
    origin_out.* = .{ s.x, s.y };
    feet_out.* = feet[1];
    org_out.* = if (block)
        s.cell
    else
        anim.origin(s.cell, shape.w, shape.h, push.pc.time, shape.phase);
    quad_out.* = sprite.quad_of(s, shape.w, shape.h) |
        layout.put(layout.Quad, "block", @intFromBool(block));
}
