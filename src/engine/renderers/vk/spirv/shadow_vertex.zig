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

    const up: f32 = @floatFromInt(L.get(L.Size, "feet_up", s.size));
    const feet = [2]f32{ s.x + w_px / 2.0, s.y + h_px - up };
    const flat = L.get(L.Size, "flat", s.size) != 0;
    const lift = sun.cast_lift(h_px - up - uv[1], flat);
    var at = sun.thrown(feet, uv[0] - w_px / 2.0, lift, pc.sun_shadow);

    // a terrain block covers its footprint swept along the shadow up to its top
    const block = L.get(L.Size, "block", s.size) != 0;
    var block_uv: @Vector(2, f32) = .{ 0, 0 };
    if (block) {
        const bw: f32 = @floatFromInt(L.get(L.Block, "w", s.cell));
        const bh: f32 = @floatFromInt(L.get(L.Block, "h", s.cell));
        const top: f32 = @floatFromInt(L.get(L.Block, "top", s.cell));
        const sx = top * pc.sun_shadow[0];
        const sy = top * pc.sun_shadow[1];
        const x0 = s.x + @min(sx, 0.0);
        const y0 = s.y + @min(sy, 0.0);
        const x1 = s.x + bw + @max(sx, 0.0);
        const y1 = s.y + bh + @max(sy, 0.0);
        at = .{ x0 + cx * (x1 - x0), y0 + cy * (y1 - y0) };
        block_uv = .{ at[0], at[1] };
    }
    const o = L.shadow_origin(pc.cam);
    const x = at[0] - o[0];
    const y = at[1] - o[1];

    const screen = L.get(L.Size, "screen", s.size) != 0;
    const present = block or L.get(L.Cell, "present", s.cell) != 0;
    const on: f32 = if (screen or !present or pc.sun == 0) 0.0 else 1.0;
    spv.position_out.* = .{
        on * (x / L.shadow_w * 2.0 - 1.0),
        on * (y / L.shadow_h * 2.0 - 1.0),
        0.0,
        1.0,
    };
    uv_out.* = if (block) block_uv else uv;
    origin_out.* = .{ s.x, s.y };
    feet_out.* = feet[1];
    org_out.* = if (block) s.cell else anim.origin(s.cell, w, h, pc.time, phase);
    quad_out.* = L.put(L.Quad, "w_px", w * L.tile_px) |
        L.put(L.Quad, "h_px", h * L.tile_px) |
        L.put(L.Quad, "flip", L.get(L.Cell, "flip", s.cell)) |
        L.put(L.Quad, "sway", L.get(L.Cell, "sway", s.cell)) |
        L.put(L.Quad, "flat", L.get(L.Size, "flat", s.size)) |
        L.put(L.Quad, "feet_up", L.get(L.Size, "feet_up", s.size)) |
        L.put(L.Quad, "menu", L.get(L.Size, "menu", s.size)) |
        L.put(L.Quad, "block", @intFromBool(block));
}
