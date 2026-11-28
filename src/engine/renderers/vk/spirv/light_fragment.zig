// light pass, once per screen pixel: ambient plus point lights shaped by the art pixel's
// normal, short stepped shadows through the height buffer, emissive pixels. palette lock
// moves each color along its ramp, freeblend multiplies. light is evaluated at the center of
// the art pixel under the screen pixel, so it steps with the art.
const std = @import("std");
const spv = std.spirv;
const L = @import("layout.zig");
const fetch = @import("fetch.zig");
const gbuf = @import("gbuf.zig");
const normals = @import("normals.zig");
const pc = @import("push.zig").pc;

const albedo = @extern(*addrspace(.constant) fetch.ImageF, .{
    .name = "albedo",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = L.binding_albedo } },
});
const surface = @extern(*addrspace(.constant) fetch.ImageF, .{
    .name = "surface",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = L.binding_gbuf } },
});
const lights = @extern(*addrspace(.uniform) L.Lights, .{
    .name = "lights",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = L.binding_lights } },
});
const out_color = @extern(*addrspace(.output) @Vector(4, f32), .{
    .name = "out_color",
    .decoration = .{ .location = 0 },
});

const Rgb = @Vector(3, f32);

// lights hang this many art pixels above the ground
const light_height = 24.0;
// how much a normal may brighten or darken a light (flat surfaces get exactly 1)
const facing_min = 0.35;
const facing_max = 1.6;
// shadow rays: art pixels marched toward a light, light left in shadow
const shadow_len = 12;
const shadow_keep = 0.3;
// light level (luma, capped at 1: light only matters against darkness) to ramp steps
const ramp_keep_at = 0.75;
const ramp_down1_at = 0.45;
const ramp_down2_at = 0.22;

fn rgb_of(c: u32) Rgb {
    return .{
        @as(f32, @floatFromInt(c >> 16 & 255)) / 255.0,
        @as(f32, @floatFromInt(c >> 8 & 255)) / 255.0,
        @as(f32, @floatFromInt(c & 255)) / 255.0,
    };
}

fn luma(c: Rgb) f32 {
    return c[0] * 0.3 + c[1] * 0.59 + c[2] * 0.11;
}

fn height_of(texel: @Vector(4, f32)) u32 {
    return gbuf.get("height", gbuf.bits_of(texel));
}

// is a taller surface between this art pixel and the light, within shadow_len art pixels
fn shadowed(from: @Vector(2, f32), dx: f32, dy: f32, dist: f32, own_height: u32) bool {
    const steps: u32 = @intFromFloat(@min(dist, shadow_len));
    const ux = dx / dist;
    const uy = dy / dist;
    const right = pc.viewport_x + pc.view[0] * pc.scale;
    const bottom = pc.view[1] * pc.scale;
    var s: u32 = 1;
    while (s <= steps) : (s += 1) {
        const k: f32 = @floatFromInt(s);
        const sx = pc.viewport_x + (from[0] + ux * k - pc.cam[0]) * pc.scale;
        const sy = (from[1] + uy * k - pc.cam[1]) * pc.scale;
        if (sx < pc.viewport_x or sy < 0 or sx >= right or sy >= bottom) return false;
        const t = fetch.texel_f(surface, .{ @intFromFloat(sx), @intFromFloat(sy) });
        if (t[3] > 0.5 and height_of(t) > own_height) return true;
    }
    return false;
}

fn light_at(p: @Vector(2, f32), normal: u32, height: u32) Rgb {
    var sum: Rgb = .{ pc.ambient[0], pc.ambient[1], pc.ambient[2] };
    const n = normals.vector(normal);
    var i: u32 = 0;
    while (i < pc.light_count) : (i += 1) {
        const l = lights.items[i];
        const dx = l.x - p[0];
        const dy = l.y - p[1];
        const d2 = dx * dx + dy * dy;
        const r2 = l.radius * l.radius;
        if (d2 < r2) {
            const falloff = (1.0 - d2 / r2) * (1.0 - d2 / r2);
            const len = @sqrt(d2 + light_height * light_height);
            const lz = light_height / len;
            const lambert = (n[0] * dx / len + n[1] * dy / len + n[2] * lz) / lz;
            const facing = if (pc.flags & L.flag_no_normals != 0)
                1.0
            else
                std.math.clamp(lambert, facing_min, facing_max);
            const dist = @sqrt(d2);
            const casts = pc.flags & L.flag_no_shadows == 0 and dist > 1.0;
            const shade: f32 = if (casts and shadowed(p, dx, dy, dist, height))
                shadow_keep
            else
                1.0;
            sum += rgb_of(l.color) * @as(Rgb, @splat(falloff * facing * shade));
        }
    }
    return sum;
}

fn ramp_steps(level: f32) i32 {
    if (level >= ramp_keep_at) return 0;
    if (level >= ramp_down1_at) return -1;
    if (level >= ramp_down2_at) return -2;
    return -3;
}

fn ramp(index: u32, steps: i32) u32 {
    var i = index;
    const count: u32 = @abs(steps);
    var k: u32 = 0;
    while (k < count) : (k += 1) {
        const r = pc.palette[i] >> L.ramp_shift;
        i = if (steps > 0) r >> 4 & 15 else r & 15;
    }
    return i;
}

export fn main() callconv(.{ .spirv_fragment = .{} }) void {
    const fc = spv.frag_coord;
    const px: @Vector(2, i32) = .{ @intFromFloat(fc[0]), @intFromFloat(fc[1]) };
    const base = fetch.texel_f(albedo, px);
    const g = fetch.texel_f(surface, px);
    const lock = pc.flags & L.flag_palette_lock != 0;

    var rgb: Rgb = .{ base[0], base[1], base[2] };
    if (g[3] > 0.5) {
        const bits = gbuf.bits_of(g);
        const index = gbuf.get("index", bits);
        if (gbuf.get("lit", bits) == 0) {
            if (lock) rgb = rgb_of(pc.palette[index]);
        } else {
            const normal = gbuf.get("normal", bits);
            var light = light_at(gbuf.world_of(g), normal, gbuf.get("height", bits));
            if (gbuf.get("emissive", bits) != 0) light = @max(light, @as(Rgb, @splat(1.0)));
            if (lock) {
                rgb = rgb_of(pc.palette[ramp(index, ramp_steps(luma(light)))]);
            } else {
                rgb *= @min(light, @as(Rgb, @splat(1.0)));
            }
        }
    }
    out_color.* = .{ rgb[0], rgb[1], rgb[2], 1.0 };
}
