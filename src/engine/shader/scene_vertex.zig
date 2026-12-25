//! scene pass vertex shader: one quad for the map, one per world sprite, into the art image

const std = @import("std");
const spv = std.spirv;
const layout = @import("engine:shader/layout.zig");
const push = @import("engine:shader/push.zig");
const sprite = @import("engine:shader/sprite.zig");
const water = @import("engine:shader/water.zig");

// the tint varying: the solid tint in its low 4 bits, the status tint (Cell.tint) above them, then
// a still cell's mix and whether it turns into shade by it
const tint_out = @extern(*addrspace(.output) u32, .{
    .name = "tint",
    .decoration = .{ .location = 4 },
});

export fn main() callconv(.spirv_vertex) void {
    const inst = spv.instance_index;
    const at_corner = sprite.corner(spv.vertex_index);
    const art: @Vector(2, f32) = push.pc.view + @as(@Vector(2, f32), @splat(1));

    var pos: @Vector(2, f32) = at_corner * art;
    var uv = pos;
    var org: u32 = 0;
    var quad: u32 = @bitCast(layout.Quad{ .is_map = true });
    var on: f32 = 1.0;
    var origin: @Vector(2, f32) = .{ 0, 0 };
    var tint: u32 = 0;

    if (inst > 0) {
        const s = sprite.buffer.items[inst - 1];
        const shape = sprite.shape(s);
        org = sprite.world_origin(s, shape.w, shape.h, shape.phase);
        origin = sprite.at(s);
        uv = at_corner * shape.drawn;
        pos = origin - layout.art_origin(push.pc.cam) + uv;
        quad = sprite.quad_of(s, shape.w, shape.h) |
            layout.put(layout.Quad, "unlit", layout.get(layout.Size, "unlit", s.size)) |
            layout.put(layout.Quad, "glow", layout.get(layout.Cell, "glow", s.cell));
        tint = layout.get(
            layout.Size,
            "tint",
            s.size,
        ) | layout.get(layout.Cell, "tint", s.cell) << layout.status_shift;
        if (layout.get(layout.Cell, "frames_minus1", s.cell) == 0) {
            tint |= layout.get(layout.Cell, "ticks", s.cell) << layout.mix_shift |
                layout.get(layout.Cell, "shimmer", s.cell) << layout.fades_shift;
        }
        // the land's own flat pieces lie under the water, whatever else is flat floats on it
        if (layout.get(layout.Size, "flat", s.size) != 0) {
            const on_ground = layout.get(layout.Size, "feet_up", s.size) == 0;
            const is_land = layout.get(layout.Size, "second_page", s.size) != 0;
            quad |= layout.put(layout.Quad, "sinks", @intFromBool(is_land and on_ground));
            const feet_x = layout.get_int(layout.Size, "feet_x", s.size);
            const in_shade = is_land and feet_x == layout.shade_drawn;
            tint |= @as(u32, @intFromBool(in_shade)) << layout.shade_drawn_shift;
        } else quad |= layout.put(layout.Quad, "dip", water.dip_of(s, shape));
        // screen sprites are the ui pass's (ui_vertex.zig)
        const skipped = layout.get(layout.Size, "block", s.size) != 0 or
            layout.get(layout.Size, "screen", s.size) != 0;
        on = if (skipped) 0.0 else @floatFromInt(layout.get(layout.Cell, "present", s.cell));
    }

    spv.position_out.* = .{
        on * (pos[0] / art[0] * 2.0 - 1.0),
        on * (pos[1] / art[1] * 2.0 - 1.0),
        0.0,
        1.0,
    };
    sprite.uv_out.* = uv;
    sprite.origin_out.* = origin;
    sprite.org_out.* = org;
    sprite.quad_out.* = quad;
    tint_out.* = tint;
}
