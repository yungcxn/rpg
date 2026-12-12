//! scene pass vertex shader: one quad for the map, one per sprite

const std = @import("std");
const spv = std.spirv;
const L = @import("layout.zig");
const anim = @import("anim.zig");
const push = @import("push.zig");

const sprites = @extern(*addrspace(.uniform) L.Sprites, .{
    .name = "sprites",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = L.binding_sprites } },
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
    var quad: u32 = @bitCast(L.Quad{ .is_map = true });
    var on: f32 = 1.0;
    var origin: @Vector(2, f32) = .{ 0, 0 };
    var tint: u32 = 0;

    if (inst > 0) {
        const s = sprites.items[inst - 1];
        const w = L.get(L.Size, "w", s.size);
        const h = L.get(L.Size, "h", s.size);
        const w_px: f32 = @floatFromInt(w * L.tile_px);
        const h_px: f32 = @floatFromInt(h * L.tile_px);
        const phase: u32 = @intFromFloat(@abs(s.x + s.y) / L.tile_px);
        org = anim.origin(s.cell, w, h, push.pc.time, phase);
        const screen = L.get(L.Size, "screen", s.size) != 0;
        const unlit = screen or L.get(L.Size, "unlit", s.size) != 0;
        const x0 = if (screen) s.x else s.x - push.pc.cam[0];
        const y0 = if (screen) s.y else s.y - push.pc.cam[1];
        uv = .{ cx * w_px, cy * h_px };
        pos = .{ x0 + uv[0], y0 + uv[1] };
        quad = L.put(L.Quad, "w_tiles", w) |
            L.put(L.Quad, "h_tiles", h) |
            L.put(L.Quad, "flip", L.get(L.Cell, "flip", s.cell)) |
            L.put(L.Quad, "unlit", @intFromBool(unlit)) |
            L.put(L.Quad, "glow", L.get(L.Cell, "glow", s.cell)) |
            L.put(L.Quad, "sway", L.get(L.Cell, "sway", s.cell)) |
            L.put(L.Quad, "flat", L.get(L.Size, "flat", s.size)) |
            L.put(L.Quad, "feet_up", L.get(L.Size, "feet_up", s.size)) |
            L.put(L.Quad, "menu", L.get(L.Size, "menu", s.size));
        origin = .{ s.x, s.y };
        tint = L.get(L.Size, "tint", s.size) | L.get(L.Cell, "tint", s.cell) << status_shift;
        const block = L.get(L.Size, "block", s.size) != 0;
        on = if (block) 0.0 else @floatFromInt(L.get(L.Cell, "present", s.cell));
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
