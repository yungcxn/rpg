// shadow pass: each sprite (instance i = sprite i - 1) as its silhouette thrown onto the
// ground by the sun. a sprite pixel at column offset u from the sprite's middle and h px
// above its feet lands at feet + u * across + h * shadow: the sprite turned to face the sun
// (`across` is perpendicular to the shadow), so the shadow is as wide as the sprite from any
// sun direction. the map is affine in the sprite's pixels, so the quad's corners carry it
// and uv still runs over the sprite. screen sprites and night cast nothing.
const std = @import("std");
const spv = std.spirv;
const L = @import("layout.zig");
const anim = @import("anim.zig");
const pc = @import("push.zig").pc;
const sun = @import("sun.zig");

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
    const vid = spv.vertex_index;
    const cx: f32 = @floatFromInt(@intFromBool(vid == 1 or vid == 4 or vid == 5));
    const cy: f32 = @floatFromInt(@intFromBool(vid == 2 or vid == 3 or vid == 5));
    const w = L.get(L.Size, "w", s.size);
    const h = L.get(L.Size, "h", s.size);
    const w_px: f32 = @floatFromInt(w * L.tile_px);
    const h_px: f32 = @floatFromInt(h * L.tile_px);
    const phase: u32 = @intFromFloat(@abs(s.x + s.y) / L.tile_px);
    const uv: @Vector(2, f32) = .{ cx * w_px, cy * h_px };

    const feet = [2]f32{ s.x + w_px / 2.0, s.y + h_px };
    const flat = L.get(L.Size, "flat", s.size) != 0;
    const lift = sun.cast_lift(h_px - uv[1], flat);
    const at = sun.thrown(feet, uv[0] - w_px / 2.0, lift, pc.sun_shadow);
    const o = L.shadow_origin(pc.cam);
    const x = at[0] - o[0];
    const y = at[1] - o[1];

    const screen = L.get(L.Size, "screen", s.size) != 0;
    const present = L.get(L.Cell, "present", s.cell) != 0;
    const on: f32 = if (screen or !present or pc.sun == 0) 0.0 else 1.0;
    spv.position_out.* = .{
        on * (x / L.shadow_w * 2.0 - 1.0),
        on * (y / L.shadow_h * 2.0 - 1.0),
        0.0,
        1.0,
    };
    uv_out.* = uv;
    origin_out.* = .{ s.x, s.y };
    feet_out.* = feet[1];
    org_out.* = anim.origin(s.cell, w, h, pc.time, phase);
    quad_out.* = L.put(L.Quad, "w_px", w * L.tile_px) |
        L.put(L.Quad, "h_px", h * L.tile_px) |
        L.put(L.Quad, "flip", L.get(L.Cell, "flip", s.cell)) |
        L.put(L.Quad, "sway", L.get(L.Cell, "sway", s.cell)) |
        L.put(L.Quad, "flat", L.get(L.Size, "flat", s.size));
}
