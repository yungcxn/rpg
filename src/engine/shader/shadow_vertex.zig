//! shadow pass vertex shader: each sprite's silhouette thrown onto the ground by the sun

const std = @import("std");
const spv = std.spirv;
const layout = @import("engine:shader/layout.zig");
const sun = @import("engine:shader/sun.zig");
const push = @import("engine:shader/push.zig");
const sprite = @import("engine:shader/sprite.zig");
const water = @import("engine:shader/water.zig");

const feet_out = @extern(*addrspace(.output) f32, .{
    .name = "feet",
    .decoration = .{ .location = 4 },
});

// what a thinned sprite's shade leaves out with it (sprite.zig look_of)
const look_out = @extern(*addrspace(.output) u32, .{
    .name = "look",
    .decoration = .{ .location = 5 },
});

export fn main() callconv(.spirv_vertex) void {
    const s = sprite.given();
    const at_corner = sprite.corner(spv.vertex_index);
    const cx = at_corner[0];
    const cy = at_corner[1];
    const shape = sprite.shape(s);
    const w_px = shape.px[0];
    const h_px = shape.px[1];
    const uv = at_corner * shape.drawn;
    const origin = sprite.at(s);

    const up = layout.get_float(layout.Size, "feet_up", s.size);
    const right = layout.get_float(layout.Size, "feet_x", s.size);
    const feet = [2]f32{ origin[0] + w_px / 2.0 + right, origin[1] + h_px - up };
    const flat = layout.get(layout.Size, "flat", s.size) != 0;
    const block = layout.get(layout.Size, "block", s.size) != 0;
    // what stands in the water throws its shadow on it from the waterline on
    const dip = if (flat or block) 0 else water.dip_of(s, shape);
    const dip_px: f32 = @floatFromInt(dip);
    const lift = sun.cast_lift(h_px - up - uv[1] - dip_px, flat);
    const foot = [2]f32{ feet[0], feet[1] - dip_px };
    var at = sun.thrown(foot, uv[0] - w_px / 2.0 - right, lift, push.pc.sun_shadow);

    // a terrain block covers its footprint swept along the shadow up to its top
    var block_uv: @Vector(2, f32) = .{ 0, 0 };
    if (block) {
        const bw: f32 = @floatFromInt(layout.get(layout.Block, "w", s.cell));
        const bh: f32 = @floatFromInt(layout.get(layout.Block, "h", s.cell));
        const top: f32 = @floatFromInt(layout.get(layout.Block, "top", s.cell));
        const sx = top * push.pc.sun_shadow[0];
        const sy = top * push.pc.sun_shadow[1];
        const x0 = origin[0] + @min(sx, 0.0);
        const y0 = origin[1] + @min(sy, 0.0);
        const x1 = origin[0] + bw + @max(sx, 0.0);
        const y1 = origin[1] + bh + @max(sy, 0.0);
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
    // the land's flat pieces (second page) are ground: a river's picture or a deck throws none
    const land = flat and layout.get(layout.Size, "second_page", s.size) != 0;
    const on: f32 = if (unlit or tinted or land or !present or push.pc.sun == 0) 0.0 else 1.0;
    spv.position_out.* = .{
        on * (x / layout.shadow_w * 2.0 - 1.0),
        on * (y / layout.shadow_h * 2.0 - 1.0),
        0.0,
        1.0,
    };
    sprite.uv_out.* = if (block) block_uv else uv;
    sprite.origin_out.* = origin;
    feet_out.* = feet[1];
    look_out.* = if (block) 0 else sprite.look_of(s.cell);
    sprite.org_out.* = if (block)
        s.cell
    else
        sprite.world_origin(s, shape.w, shape.h, shape.phase);
    sprite.quad_out.* = sprite.quad_of(s, shape.w, shape.h) |
        layout.put(layout.Quad, "block", @intFromBool(block)) |
        layout.put(layout.Quad, "dip", dip);
}
