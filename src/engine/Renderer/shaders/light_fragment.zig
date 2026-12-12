//! light pass fragment shader: sky, sun, point lights and shadows per art pixel

const std = @import("std");
const spv = std.spirv;
const layout = @import("layout.zig");
const fetch = @import("fetch.zig");
const gbuf = @import("gbuf.zig");
const normals = @import("normals.zig");
const sun = @import("sun.zig");
const push = @import("push.zig");

const surface = @extern(*addrspace(.constant) fetch.ImageF, .{
    .name = "surface",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_gbuf } },
});
const shadow_map = @extern(*addrspace(.constant) fetch.ImageF, .{
    .name = "shadow_map",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_shadow_map } },
});
const lights = @extern(*addrspace(.uniform) layout.Lights, .{
    .name = "lights",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_lights } },
});
const out_color = @extern(*addrspace(.output) @Vector(4, f32), .{
    .name = "out_color",
    .decoration = .{ .location = 0 },
});

// how much a normal may brighten or darken a light (flat surfaces get exactly 1)
const facing_min = 0.35;
const facing_max = 1.6;
// shadow rays: art pixels marched toward a light, light left in shadow; rays stop at the
// box of whoever carries the light (a 1x2 tile sprite around it), so it casts no shadow
const shadow_len = 12;
const shadow_keep = 0.3;
const holder_half: @Vector(2, f32) = .{ 8.0, 17.0 };
const sun_facing_min = 0.2;
// clouds: noise cells in art px, drift in art px per second, cover above the threshold
const cloud_cell = 96.0;
const cloud_drift: @Vector(2, f32) = .{ 7.0, 2.5 };
const cloud_cover = 0.66;
const ticks_per_second = 60.0;
// light band edges on the ground get a 2x2 ordered dither of this size
const band_dither = 0.05;
const lit_extra_min = 0.02;
// warm lights (red over blue: lantern, glows) turn the colors they light toward their warm
// counterparts, dithered 4x4: up to half the pixels where a warm light is at full strength,
// fewer toward its edge, so the base and the warm color blend
const warm_max = 0.5;
// 4x4 bayer thresholds 0..15, 4 bits each, rows 0-1 and 2-3
const bayer4 = [2]u32{ 0x6E4C_A280, 0x5D7F_91B3 };
// impact frames: pixels brighter than this show in snow, the rest in ink (palette indices)
const impact_split = 0.32;
const impact_light = 15;
const impact_dark = 1;
// light level (luma, capped at 1: light only matters against darkness) to ramp steps
const ramp_keep_at = 0.75;
const ramp_down1_at = 0.45;
const ramp_down2_at = 0.22;
// on standing sprites the first shade step (a cloud, a tree shadow) keeps a color whose darker
// neighbour has under this share of its luma: green dropped to navy, trees under a cloud went
// navy; the ground keeps the full step, so green tufts on lime still read in the shade
const shade_keep_ratio = 0.5;

fn height_of(texel: @Vector(4, f32)) u32 {
    return gbuf.get("height", gbuf.bits_of(texel));
}

// FIXME: perf, measure first: up to shadow_len gbuf fetches per light per screen pixel (32
// lights: 384), redone for each of the scale^2 screen pixels of one art pixel (36 at 1080p).
// Time the light pass (gpu_ms) at 1440p with many lights; if it shows, cull lights per screen
// tile or march once per art pixel
// is a taller surface between this art pixel and the light, within shadow_len art pixels
fn shadowed(from: @Vector(2, f32), dx: f32, dy: f32, dist: f32, own_height: u32) bool {
    const steps: u32 = @intFromFloat(@min(dist, shadow_len));
    const ux = dx / dist;
    const uy = dy / dist;
    const right = push.pc.viewport_x + push.pc.view[0] * push.pc.scale;
    const bottom = push.pc.viewport_y + push.pc.view[1] * push.pc.scale;
    var s: u32 = 1;
    while (s <= steps) : (s += 1) {
        const k: f32 = @floatFromInt(s);
        const wx = from[0] + ux * k;
        const wy = from[1] + uy * k;
        const in_holder = @abs(wx - (from[0] + dx)) < holder_half[0] and
            @abs(wy - (from[1] + dy)) < holder_half[1];
        if (in_holder) return false;
        const sx = push.pc.viewport_x + (wx - push.pc.cam[0]) * push.pc.scale;
        const sy = push.pc.viewport_y + (wy - push.pc.cam[1]) * push.pc.scale;
        if (sx < push.pc.viewport_x or sy < push.pc.viewport_y or sx >= right or sy >=
            bottom) return false;
        const t = fetch.texel_f(surface, .{ @intFromFloat(sx), @intFromFloat(sy) });
        if (height_of(t) > own_height) return true;
    }
    return false;
}

// the art pixel at world center `p`, `lift` px above its feet: its ground point moved along
// the shadow by its height is where a sun ray through it reaches the ground; taps around
// that point give how much sun it gets (0..1). a search at the widest penumbra finds the
// nearest caster point, whose distance sets how far the taps spread (`sun.penumbra`)
fn sun_open(p: @Vector(2, f32), lift: f32) f32 {
    const g = sun.looked_up(.{ p[0], p[1] }, lift, push.pc.sun_shadow);
    const feet = p[1] - 0.5 + lift;
    var blocked: f32 = 0;
    var nearest: f32 = layout.max_lift;
    inline for (sun_taps) |t| {
        const s = sun_tap(g[0] + t[0] * sun.max_soft, g[1] + t[1] * sun.max_soft, lift, feet);
        blocked += s[0];
        if (s[0] > 0) nearest = @min(nearest, s[1]);
    }
    if (blocked == 0) return 1.0;
    if (blocked == sun_taps.len) return 0.0;
    const r = sun.penumbra(nearest, lift, push.pc.sun_shadow);
    if (r < 0.5) return 1.0 - sun_tap(g[0], g[1], lift, feet)[0];
    blocked = 0;
    inline for (sun_taps) |t| blocked += sun_tap(g[0] + t[0] * r, g[1] + t[1] * r, lift, feet)[0];
    return 1.0 - blocked / sun_taps.len;
}

// the center, the axes at the full radius, the diagonals at half of it
const sun_taps = [9][2]f32{
    .{ 0, 0 },       .{ 1, 0 },        .{ -1, 0 },       .{ 0, 1 },         .{ 0, -1 },
    .{ 0.35, 0.35 }, .{ -0.35, 0.35 }, .{ 0.35, -0.35 }, .{ -0.35, -0.35 },
};

// one shadow map texel at ground point x, y: 1 when it shades the receiver, and the height
// of its nearest caster point
fn sun_tap(x: f32, y: f32, lift: f32, feet: f32) @Vector(2, f32) {
    const o = layout.shadow_origin(push.pc.cam);
    const tx = @floor(x - o[0]);
    const ty = @floor(y - o[1]);
    if (tx < 0 or ty < 0 or tx >= layout.shadow_w or ty >= layout.shadow_h) return .{ 0, 0 };
    const t = fetch.texel_f(shadow_map, .{ @intFromFloat(tx), @intFromFloat(ty) });
    const hit: f32 = if (sun.shadowed(t[0], lift, feet)) 1.0 else 0.0;
    return .{ hit, sun.near_height(t[1]) };
}

// 0..1 per lattice point; integer mixing, a sin hash loses precision on gpus
fn hash(x: f32, y: f32) f32 {
    const ix: u32 = @bitCast(@as(i32, @intFromFloat(x)));
    const iy: u32 = @bitCast(@as(i32, @intFromFloat(y)));
    var h = ix *% 0x8da6b343 ^ iy *% 0xd8163841;
    h = (h ^ h >> 13) *% 0x5bd1e995;
    h ^= h >> 15;
    return @as(f32, @floatFromInt(h & 0xffff)) / 65535.0;
}

fn smooth(t: f32) f32 {
    return t * t * (3.0 - 2.0 * t);
}

// value noise 0..1
fn noise(x: f32, y: f32) f32 {
    const ix = @floor(x);
    const iy = @floor(y);
    const fx = smooth(x - ix);
    const fy = smooth(y - iy);
    const a = hash(ix, iy);
    const b = hash(ix + 1.0, iy);
    const c = hash(ix, iy + 1.0);
    const d = hash(ix + 1.0, iy + 1.0);
    return a + (b - a) * fx + ((c + (d - c) * fx) - (a + (b - a) * fx)) * fy;
}

// 1 under open sky, 0 under a cloud, stepped per art pixel
fn cloud_open(p: @Vector(2, f32)) f32 {
    if (push.pc.flags & layout.flag_no_clouds != 0) return 1.0;
    const t = @as(f32, @floatFromInt(push.pc.time)) / ticks_per_second;
    const x = (p[0] - cloud_drift[0] * t) / cloud_cell;
    const y = (p[1] - cloud_drift[1] * t) / cloud_cell;
    const n = noise(x, y) * 0.65 + noise(x * 2.3 + 17.0, y * 2.3 + 5.0) * 0.35;
    return if (n > cloud_cover) 0.0 else 1.0;
}

fn sun_light(p: @Vector(2, f32), n: [3]f32, lift: f32, ground: bool) f32 {
    if (push.pc.sun == 0) return 0.0;
    if (cloud_open(p) == 0) return 0.0;
    var open = if (push.pc.flags & layout.flag_no_shadows == 0) sun_open(p, lift) else 1.0;
    // the ground's penumbra stipples (4x4 ordered), standing sprites take the fraction
    if (ground) open = if (open > bayer4_at(p)) 1.0 else 0.0;
    if (open == 0) return 0.0;
    const lambert = sun.facing(n, push.pc.sun_shadow);
    const facing = if (push.pc.flags & layout.flag_no_normals != 0)
        1.0
    else
        std.math.clamp(lambert, sun_facing_min, 1.0);
    return push.pc.sun * (facing * open);
}

// the light level (luma) at the art pixel, and the warm point lights' strength 0..1 (no
// shadows: a soft bounce). a light falls off by the distance between ground points (the
// pixel's feet, the light's base)
fn light_at(p: @Vector(2, f32), normal: u32, height: u32, lift: f32, ground: bool) Lit {
    const n = normals.vector(normal);
    var level = push.pc.ambient + sun_light(p, n, lift, ground);
    var warm: f32 = 0;
    var i: u32 = 0;
    while (i < push.pc.light_count) : (i += 1) {
        const l = lights.items[i];
        const radius = fixed(layout.get(layout.Shape, "radius", l.shape), layout.radius_unit);
        const dx = l.x - p[0];
        const feet_dy = l.y - (p[1] + lift);
        const d2 = dx * dx + feet_dy * feet_dy;
        const r2 = radius * radius;
        if (d2 >= r2) continue;
        const fall = (1.0 - d2 / r2) * (1.0 - d2 / r2);
        if (layout.get(layout.Shape, "warm", l.shape) != 0) warm += fall * l.luma;
        // toward the light itself on screen: its base lifted by its height
        const above = fixed(layout.get(layout.Shape, "height", l.shape), layout.height_unit);
        const dy = l.y - above - p[1];
        const up = @max(above - lift, 1.0);
        const len = @sqrt(dx * dx + dy * dy + up * up);
        const lz = up / len;
        const lambert = (n[0] * dx / len + n[1] * dy / len + n[2] * lz) / lz;
        const facing = if (push.pc.flags & layout.flag_no_normals != 0)
            1.0
        else
            std.math.clamp(lambert, facing_min, facing_max);
        const dist = @sqrt(dx * dx + dy * dy);
        const casts = push.pc.flags & layout.flag_no_shadows == 0 and dist > 1.0;
        const shade: f32 = if (casts and shadowed(p, dx, dy, dist, height)) shadow_keep else 1.0;
        level += l.luma * (fall * facing * shade);
    }
    return .{ .level = level, .warm = std.math.clamp(warm, 0.0, 1.0) };
}

const Lit = struct { level: f32, warm: f32 };

fn fixed(v: u32, unit: f32) f32 {
    return @as(f32, @floatFromInt(v)) / unit;
}

// 0..1 ordered dither threshold of the art pixel at p
fn bayer4_at(p: @Vector(2, f32)) f32 {
    const x: u32 = @intFromFloat(@mod(@floor(p[0]), 4.0));
    const y: u32 = @intFromFloat(@mod(@floor(p[1]), 4.0));
    const i = (y & 1) * 4 + x;
    const v = bayer4[y >> 1] >> @intCast(i * 4) & 15;
    return (@as(f32, @floatFromInt(v)) + 0.5) / 16.0;
}

// FIXME: tinted and warm_of each unpack a Remap by hand (lo/hi word, 4 bit shift), the inverse
// of layout.Remap.of: a Remap.get(index) beside it serves both
fn tinted(tint: u32, index: u32) u32 {
    const map = lights.remaps.tints[tint];
    const c = if (index < 8) map.lo else map.hi;
    return c >> @intCast(index % 8 * 4) & 15;
}

fn warm_of(index: u32) u32 {
    const w = if (index < 8) lights.remaps.warm.lo else lights.remaps.warm.hi;
    return w >> @intCast(index % 8 * 4) & 15;
}

// FIXME: the bayer2 comment below sits above fogged, and fogged's constants below the fn:
// each comment and constant beside its fn
// -1.5..1.5 in quarters by art pixel parity, so band edges stipple on the ground
// fog: dithered haze pixels in the haze color (the lightest one, at the light level of the
// pixel), few around the player and more toward the edges of the view, so the far view fades
fn fogged(index: u32, steps: i32, p: @Vector(2, f32), fc: @Vector(4, f32)) u32 {
    const level: f32 = @floatFromInt(push.pc.flags >> layout.fog_shift & layout.fog_levels);
    if (level == 0) return index;
    const fog = level / layout.fog_levels;
    const half = push.pc.view * @as(@Vector(2, f32), @splat(push.pc.scale * 0.5));
    const dx = (fc[0] - push.pc.viewport_x - half[0]) / half[0];
    const dy = (fc[1] - push.pc.viewport_y - half[1]) / half[1];
    const far = std.math.clamp((@sqrt(dx * dx + dy * dy) - fog_clear) / (1 - fog_clear), 0, 1);
    const haze = fog * (fog_near + (fog_far - fog_near) * far);
    if (bayer4_at(p) >= haze) return index;
    return ramp(haze_index, steps);
}
// radius (share of the half view) that stays clearest, haze share there and at the edges
const fog_clear = 0.15;
const fog_near = 0.08;
const fog_far = 0.55;
const haze_index = 15;

fn bayer2(p: @Vector(2, f32)) f32 {
    const x = @mod(@floor(p[0]), 2.0);
    const y = @mod(@floor(p[1]), 2.0);
    return @abs(x - y) * 2.0 + y - 1.5;
}

fn ramp_steps(level: f32) i32 {
    if (level >= ramp_keep_at) return 0;
    if (level >= ramp_down1_at) return -1;
    if (level >= ramp_down2_at) return -2;
    return -3;
}

fn shaded(index: u32, steps: i32, ground: bool) u32 {
    const lit = ramp(index, steps);
    if (ground or steps != -1) return lit;
    const dark = layout.luma_of(push.pc.palette[lit]) < layout.luma_of(
        push.pc.palette[index],
    ) * shade_keep_ratio;
    return if (dark) index else lit;
}

fn ramp(index: u32, steps: i32) u32 {
    var i = index;
    const count: u32 = @abs(steps);
    var k: u32 = 0;
    while (k < count) : (k += 1) {
        const r = push.pc.palette[i] >> layout.ramp_shift;
        i = if (steps > 0) r >> 4 & 15 else r & 15;
    }
    return i;
}

export fn main() callconv(.{ .spirv_fragment = .{} }) void {
    const fc = spv.frag_coord;
    const px: @Vector(2, i32) = .{ @intFromFloat(fc[0]), @intFromFloat(fc[1]) };
    const g = fetch.texel_f(surface, px);

    var color = push.pc.palette[push.pc.flags >> layout.clear_shift & 15];
    const bits = gbuf.bits_of(g);
    const drawn = gbuf.get("index", bits);
    const index = tinted(gbuf.tint_of(g), drawn);
    if (index != 0) {
        if (gbuf.get("lit", bits) == 0) {
            color = push.pc.palette[index];
        } else {
            const normal = gbuf.get("normal", bits);
            const lift = gbuf.lift_of(g);
            const p = gbuf.center_of(g, gbuf.world_at(fc[0], fc[1]));
            const ground = gbuf.get("ground", bits) != 0;
            const light = light_at(p, normal, gbuf.get("height", bits), lift, ground);
            var level = light.level;
            if (gbuf.get("emissive", bits) != 0) level = @max(level, 1.0);
            // stipple only light band edges: where a light or the sun adds to the sky; plain
            // night sky light near a ramp step stippled the whole ground
            const lit_extra = level - push.pc.ambient > lit_extra_min;
            const dither = if (ground and lit_extra) bayer2(p) * band_dither else 0.0;
            const steps = ramp_steps(level + dither);
            var lit = shaded(index, steps, ground);
            if (light.warm * warm_max > bayer4_at(p)) lit = warm_of(lit);
            lit = fogged(lit, steps, p, fc);
            color = push.pc.palette[lit];
        }
    }
    if (push.pc.flags & layout.flag_impact != 0) {
        const bright = layout.luma_of(color) > impact_split;
        color = push.pc.palette[if (bright) impact_light else impact_dark];
    }
    out_color.* = .{
        @as(f32, @floatFromInt(color >> 16 & 255)) / 255.0,
        @as(f32, @floatFromInt(color >> 8 & 255)) / 255.0,
        @as(f32, @floatFromInt(color & 255)) / 255.0,
        1.0,
    };
}
