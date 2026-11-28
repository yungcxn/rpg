// sharp bilinear: every art pixel is a flat block, only the last screen pixel at its border
// blends with the neighbor. keeps pixels even at fractional scales and positions.
const std = @import("std");
const L = @import("layout.zig");
const anim = @import("anim.zig");
const fetch = @import("fetch.zig");
const light = @import("light.zig");

const sheet = @extern(*addrspace(.constant) fetch.Image, .{
    .name = "sheet",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = L.binding_sheet } },
});
const map = @extern(*addrspace(.constant) fetch.Image, .{
    .name = "map",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = L.binding_map } },
});
const pc = @import("push.zig").pc;

const uv_in = @extern(*addrspace(.input) @Vector(2, f32), .{
    .name = "uv",
    .decoration = .{ .location = 0 },
});
const org_in = @extern(*addrspace(.input) u32, .{
    .name = "org",
    .decoration = .{ .flat = 1 },
});
const quad_in = @extern(*addrspace(.input) u32, .{
    .name = "quad",
    .decoration = .{ .flat = 2 },
});
const world_in = @extern(*addrspace(.input) @Vector(2, f32), .{
    .name = "world",
    .decoration = .{ .location = 3 },
});
const out_color = @extern(*addrspace(.output) @Vector(4, f32), .{
    .name = "out_color",
    .decoration = .{ .location = 0 },
});

const Rgba = @Vector(4, f32);
const clear: Rgba = .{ 0, 0, 0, 0 };

fn palette_index(sheet_x: u32, sheet_y: u32) u32 {
    const t = fetch.texel(sheet, .{ @bitCast(sheet_x >> 3), @bitCast(sheet_y) })[0];
    return t >> @intCast((sheet_x & 7) * 4) & 15;
}

// premultiplied color of a palette index, index 0 is clear
fn color(i: u32) Rgba {
    if (i == 0) return clear;
    const c = pc.palette[i];
    return .{
        @as(f32, @floatFromInt(c >> 16 & 255)) / 255.0,
        @as(f32, @floatFromInt(c >> 8 & 255)) / 255.0,
        @as(f32, @floatFromInt(c & 255)) / 255.0,
        1.0,
    };
}

fn sprite_texel(x: i32, y: i32, org: u32, quad: u32) Rgba {
    const w: i32 = @bitCast(L.get(L.Quad, "w_px", quad));
    const h: i32 = @bitCast(L.get(L.Quad, "h_px", quad));
    if (x < 0 or y < 0 or x >= w or y >= h) return clear;
    const sx = if (L.get(L.Quad, "flip", quad) != 0) w - 1 - x else x;
    const lx: u32 = @bitCast(sx);
    const ly: u32 = @bitCast(y);
    return color(palette_index((org & 0xffff) + lx, (org >> 16) + ly));
}

fn cell_index(cell: u32, tx: u32, ty: u32, lx: u32, ly: u32) u32 {
    if (L.get(L.Cell, "present", cell) == 0) return 0;
    const o = anim.origin(cell, 1, 1, pc.time, tx + ty);
    return palette_index((o & 0xffff) + lx, (o >> 16) + ly);
}

// overlay over ground at a world pixel
fn map_texel(x: i32, y: i32) Rgba {
    const w: i32 = @bitCast(pc.map_size[0] * L.tile_px);
    const h: i32 = @bitCast(pc.map_size[1] * L.tile_px);
    if (x < 0 or y < 0 or x >= w or y >= h) return clear;
    const ux: u32 = @bitCast(x);
    const uy: u32 = @bitCast(y);
    const tx = ux / L.tile_px;
    const ty = uy / L.tile_px;
    const lx = ux % L.tile_px;
    const ly = uy % L.tile_px;
    const cells = fetch.texel(map, .{ @bitCast(tx), @bitCast(ty) });
    const over = cell_index(cells[1], tx, ty, lx, ly);
    if (over != 0) return color(over);
    return color(cell_index(cells[0], tx, ty, lx, ly));
}

fn texel(x: i32, y: i32, is_map: bool, org: u32, quad: u32) Rgba {
    return if (is_map) map_texel(x, y) else sprite_texel(x, y, org, quad);
}

// does the map tile under a world point shimmer (ground or overlay cell flag)
fn map_shimmers(p: @Vector(2, f32)) bool {
    const x: i32 = @intFromFloat(@floor(p[0] / L.tile_px));
    const y: i32 = @intFromFloat(@floor(p[1] / L.tile_px));
    const mw: i32 = @bitCast(pc.map_size[0]);
    const mh: i32 = @bitCast(pc.map_size[1]);
    if (x < 0 or y < 0 or x >= mw or y >= mh) return false;
    const cells = fetch.texel(map, .{ x, y });
    const over = cells[1];
    const top = if (L.get(L.Cell, "present", over) != 0) over else cells[0];
    return L.get(L.Cell, "shimmer", top) != 0;
}

const shimmer_color = 15;
const ticks_per_second = 60.0;

// lighting, water glints and the optional palette snap on a premultiplied color
fn shade(c: Rgba, quad: u32) Rgba {
    if (c[3] <= 0.0) return c;
    var rgb: @Vector(3, f32) = .{ c[0], c[1], c[2] };
    rgb /= @as(@Vector(3, f32), @splat(c[3]));
    if (L.get(L.Quad, "screen", quad) == 0) {
        const w = world_in.*;
        if (L.get(L.Quad, "is_map", quad) != 0 and map_shimmers(w)) {
            const seconds = @as(f32, @floatFromInt(pc.time)) / ticks_per_second;
            const glint: @Vector(3, f32) = @splat(light.shimmer(w, seconds));
            rgb += (light.unpack(pc.palette[shimmer_color]) - rgb) * glint;
        }
        rgb *= light.at(w);
    }
    var alpha = c[3];
    if (pc.flags & L.flag_palette_lock != 0) {
        rgb = light.snap(rgb);
        // partial alpha would blend off the palette after this shader, so edges go binary
        alpha = if (alpha >= 0.5) 1.0 else 0.0;
    }
    rgb *= @as(@Vector(3, f32), @splat(alpha));
    return .{ rgb[0], rgb[1], rgb[2], alpha };
}

// moves the blend into one screen pixel around the texel border
fn sharpen(f: f32) f32 {
    return std.math.clamp((f - 0.5) * pc.scale + 0.5, 0.0, 1.0);
}

export fn main() callconv(.{ .spirv_fragment = .{} }) void {
    const quad = quad_in.*;
    const org = org_in.*;
    const is_map = L.get(L.Quad, "is_map", quad) != 0;
    var p = uv_in.*;
    if (is_map) p += @Vector(2, f32){ pc.cam[0], pc.cam[1] };

    const tx = p[0] - 0.5;
    const ty = p[1] - 0.5;
    const fx0 = @floor(tx);
    const fy0 = @floor(ty);
    const fx = sharpen(tx - fx0);
    const fy = sharpen(ty - fy0);
    const x: i32 = @intFromFloat(fx0);
    const y: i32 = @intFromFloat(fy0);

    const c00 = texel(x, y, is_map, org, quad);
    const c10 = texel(x + 1, y, is_map, org, quad);
    const c01 = texel(x, y + 1, is_map, org, quad);
    const c11 = texel(x + 1, y + 1, is_map, org, quad);
    const top = c00 + (c10 - c00) * @as(Rgba, @splat(fx));
    const bottom = c01 + (c11 - c01) * @as(Rgba, @splat(fx));
    out_color.* = shade(top + (bottom - top) * @as(Rgba, @splat(fy)), quad);
}
