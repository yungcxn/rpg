//! scene pass vertex shader: one quad for the map, one per sprite

const std = @import("std");
const spv = std.spirv;
const layout = @import("layout.zig");
const anim = @import("anim.zig");
const push = @import("push.zig");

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
pub const status_shift = 4;
const tint_out = @extern(*addrspace(.output) u32, .{
    .name = "tint",
    .decoration = .{ .location = 4 },
});

export fn main() callconv(.spirv_vertex) void {
    const inst = spv.instance_index;
    const vid = spv.vertex_index;
    const cx: f32 = @floatFromInt(@intFromBool(vid == 1 or vid == 4 or vid == 5));
    const cy: f32 = @floatFromInt(@intFromBool(vid == 2 or vid == 3 or vid == 5));
    const vw = push.pc.view[0];
    const vh = push.pc.view[1];

    var pos: @Vector(2, f32) = .{ cx * vw, cy * vh };
    var uv = pos;
    var org: u32 = 0;
    var quad: u32 = @bitCast(layout.Quad{ .is_map = true });
    var on: f32 = 1.0;
    var origin: @Vector(2, f32) = .{ 0, 0 };
    var tint: u32 = 0;

    if (inst > 0) {
        const s = sprites.items[inst - 1];
        const w = layout.get(layout.Size, "w", s.size);
        const h = layout.get(layout.Size, "h", s.size);
        const w_px: f32 = @floatFromInt(w * layout.tile_px);
        const h_px: f32 = @floatFromInt(h * layout.tile_px);
        const phase: u32 = @intFromFloat(@abs(s.x + s.y) / layout.tile_px);
        org = anim.origin(s.cell, w, h, push.pc.time, phase);
        const screen = layout.get(layout.Size, "screen", s.size) != 0;
        const unlit = screen or layout.get(layout.Size, "unlit", s.size) != 0;
        const x0 = if (screen) s.x else s.x - push.pc.cam[0];
        const y0 = if (screen) s.y else s.y - push.pc.cam[1];
        uv = .{ cx * w_px, cy * h_px };
        pos = .{ x0 + uv[0], y0 + uv[1] };
        quad = layout.put(layout.Quad, "w_tiles", w) |
            layout.put(layout.Quad, "h_tiles", h) |
            layout.put(layout.Quad, "flip", layout.get(layout.Cell, "flip", s.cell)) |
            layout.put(layout.Quad, "unlit", @intFromBool(unlit)) |
            layout.put(layout.Quad, "glow", layout.get(layout.Cell, "glow", s.cell)) |
            layout.put(layout.Quad, "sway", layout.get(layout.Cell, "sway", s.cell)) |
            layout.put(layout.Quad, "flat", layout.get(layout.Size, "flat", s.size)) |
            layout.put(layout.Quad, "feet_up", layout.get(layout.Size, "feet_up", s.size)) |
            layout.put(layout.Quad, "menu", layout.get(layout.Size, "menu", s.size));
        origin = .{ s.x, s.y };
        tint = layout.get(
            layout.Size,
            "tint",
            s.size,
        ) | layout.get(layout.Cell, "tint", s.cell) << status_shift;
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
