//! light pass fragment shader: sky, sun, point lights and shadows per art pixel

const std = @import("std");
const spv = std.spirv;
const layout = @import("engine:shader/layout.zig");
const fetch = @import("engine:shader/fetch.zig");
const gbuf = @import("engine:shader/gbuf.zig");
const normals = @import("engine:shader/normals.zig");
const sun = @import("engine:shader/sun.zig");
const push = @import("engine:shader/push.zig");
const dither = @import("engine:shader/dither.zig");
const ease = @import("engine:ease.zig");

const surface = @extern(*addrspace(.constant) fetch.Image(f32), .{
    .name = "surface",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_gbuf } },
});
const shadow_map = @extern(*addrspace(.constant) fetch.Image(f32), .{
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
// light band edges on the ground get a 2x2 ordered dither of this size
const band_dither = 0.05;
const lit_extra_min = 0.02;
// warm lights (red over blue: lantern, glows) turn the colors they light toward their warm
// counterparts, dithered 4x4: up to half the pixels where a warm light is at full strength,
// fewer toward its edge, so the base and the warm color blend
const warm_max = 0.5;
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

// is a taller surface between this art pixel and the light, within shadow_len art pixels
fn shadowed(from: @Vector(2, f32), dx: f32, dy: f32, dist: f32, own_height: u32) bool {
    const steps: u32 = @intFromFloat(@min(dist, shadow_len));
    const ux = dx / dist;
    const uy = dy / dist;
    const right = push.pc.viewport_x + push.pc.view[0] * push.pc.scale;
    const bottom = push.pc.viewport_y + push.pc.view[1] * push.pc.scale;
    var s: u32 = 1;
    // FIXME perf: the march has a dynamic bound (min(dist, 12)) and early returns, so each of up to
    //   12 gbuf fetches waits on the one before: up to 12 texture latencies in a row per light per
    //   pixel, each an 8 B texel scale px from the last
    //   fix: after the art resolution change the gbuf is small and in l2: measure again first; if
    //   the march still shows, fold the 12 steps with an inline for, clamp the coordinates, keep
    //   two flags (done = done or holder or out or taller; hit = hit or (k <= steps and not done
    //   before and taller)): same result, independent fetches
    //   gain: guess; the march is ~0.55 ms at worst today (1.0-1.1 vs 0.87 ms shadows off)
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
        const t = fetch.texel(f32, surface, .{ @intFromFloat(sx), @intFromFloat(sy) });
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
    // FIXME perf: the center texel is fetched in the search loop, again here and again as the
    //   second loop's first tap (0 * r), each under its own bounds branch
    //   fix: keep the center tap's result from the first loop and reuse it; the second loop takes
    //   only the 8 outer taps (penumbra 19 -> 17 fetches, others 10 -> 9)
    //   gain: tiny (l1 hits); simpler code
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
    const t = fetch.texel(f32, shadow_map, .{ @intFromFloat(tx), @intFromFloat(ty) });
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

// value noise 0..1
fn noise(x: f32, y: f32) f32 {
    const ix = @floor(x);
    const iy = @floor(y);
    const fx = ease.smoothstep(x - ix);
    const fy = ease.smoothstep(y - iy);
    const a = hash(ix, iy);
    const b = hash(ix + 1.0, iy);
    const c = hash(ix, iy + 1.0);
    const d = hash(ix + 1.0, iy + 1.0);
    return a + (b - a) * fx + ((c + (d - c) * fx) - (a + (b - a) * fx)) * fy;
}

// 1 under open sky, 0 under a cloud, stepped per art pixel
fn cloud_open(p: @Vector(2, f32)) f32 {
    if (layout.get(layout.Flags, "no_clouds", push.pc.flags) != 0) return 1.0;
    const t = @as(f32, @floatFromInt(push.pc.time)) / layout.ticks_per_second;
    const x = (p[0] - cloud_drift[0] * t) / cloud_cell;
    const y = (p[1] - cloud_drift[1] * t) / cloud_cell;
    const n = noise(x, y) * 0.65 + noise(x * 2.3 + 17.0, y * 2.3 + 5.0) * 0.35;
    return if (n > cloud_cover) 0.0 else 1.0;
}

fn sun_light(p: @Vector(2, f32), n: [3]f32, lift: f32, ground: bool) f32 {
    if (push.pc.sun == 0) return 0.0;
    if (cloud_open(p) == 0) return 0.0;
    var open = if (layout.get(layout.Flags, "no_shadows", push.pc.flags) == 0) sun_open(
        p,
        lift,
    ) else 1.0;
    // the ground's penumbra stipples (4x4 ordered), standing sprites take the fraction
    if (ground) open = if (open > bayer4_at(p)) 1.0 else 0.0;
    if (open == 0) return 0.0;
    const lambert = sun.facing(n, push.pc.sun_shadow);
    const facing = if (layout.get(layout.Flags, "no_normals", push.pc.flags) != 0)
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
    // FIXME perf: two wastes in this loop: the level only grows (every term luma * fall * facing *
    //   shade >= 0, facing >= 0.35, shade >= 0.3), so once it reaches ramp_keep_at + 1.5 *
    //   band_dither = 0.825 the steps are 0 whatever follows, and emissive pixels are steps 0
    //   anyway, yet every later light runs its sqrt, lambert and 12 step march (by day sky plus sun
    //   luma is ~1.1 in sunlight, so every lamp, glow and shot light marches for nothing); and
    //   every pixel loops over all lights (~11 ops each) though a pixel sits inside ~1 of 32 (radii
    //   12-72 art px)
    //   fix: when level >= saturated or the pixel is emissive add only the warm term and continue;
    //   skip the march when level + luma * fall * facing * shadow_keep already saturates (exact,
    //   same output); then, only if the per pass stamp still shows the loop after the art
    //   resolution change: a cpu built u32 light mask per 16x16 art px tile (28x16 tiles, 1.8 KB, 4
    //   masks a 16 B element in the lights ubo), the loop tests `mask >> i & 1` (no @ctz in spirv;
    //   a warp is inside one tile, the branch is uniform)
    //   gain: the saturation skip removes most marches by day; the mask up to ~0.3 ms at 32 lights
    //   at 1440p before art resolution, likely noise after it: measure stress 0 32 shadows off,
    //   lights vs none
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
        // FIXME perf: lambert = (n0 * dx / len + n1 * dy / len + n2 * lz) / lz with lz = up / len
        //   is algebraically (n0 * dx + n1 * dy + n2 * up) / up: one sqrt and four divisions per
        //   light per pixel for nothing
        //   fix: the second form; len and lz go
        //   gain: small; simpler code; float rounding near a ramp threshold may flip a rare golden
        //   pixel
        const len = @sqrt(dx * dx + dy * dy + up * up);
        const lz = up / len;
        const lambert = (n[0] * dx / len + n[1] * dy / len + n[2] * lz) / lz;
        const facing = if (layout.get(layout.Flags, "no_normals", push.pc.flags) != 0)
            1.0
        else
            std.math.clamp(lambert, facing_min, facing_max);
        const dist = @sqrt(dx * dx + dy * dy);
        const casts = layout.get(layout.Flags, "no_shadows", push.pc.flags) == 0 and dist > 1.0;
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
    const v = dither.bayer4(x, y);
    return (@as(f32, @floatFromInt(v)) + 0.5) / 16.0;
}

fn tinted(tint: u32, index: u32) u32 {
    return lights.remaps.tints[tint].get(index);
}

fn warm_of(index: u32) u32 {
    return lights.remaps.warm.get(index);
}

// radius (share of the half view) that stays clearest, haze share there and at the edges
const fog_clear = 0.15;
const fog_near = 0.08;
const fog_far = 0.55;
const haze_index = 15;

// fog: dithered haze pixels in the haze color (the lightest one, at the light level of the
// pixel), few around the player and more toward the edges of the view, so the far view fades
fn fogged(index: u32, steps: i32, p: @Vector(2, f32), fc: @Vector(4, f32)) u32 {
    const level: f32 = @floatFromInt(layout.get(layout.Flags, "fog", push.pc.flags));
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

// -1.5..1.5 in quarters by art pixel parity, so band edges stipple on the ground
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

// FIXME perf: ramp walks |steps| palette words in a row per pixel (push constant reads indexed per
//   pixel, lanes read different entries; at night 2-3 deep, fogged repeats them), shaded() adds two
//   palette reads and two luma_of; the steps > 0 branch is dead (ramp_steps never returns more than
//   0)
//   fix: the cpu builds per frame down step remaps (1-3 steps for the ground, the shade_keep_ratio
//   rule for standing sprites) in Remap form in the lights ubo beside warm; ramp and shaded become
//   one lookup each; delete the dead branch
//   gain: small (~0.01-0.03 ms at 1440p at night, nothing at noon); less after art resolution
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
    const g = fetch.texel(f32, surface, px);

    var color = push.pc.palette[layout.get(layout.Flags, "clear", push.pc.flags)];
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
            const band_shift = if (ground and lit_extra) bayer2(p) * band_dither else 0.0;
            const steps = ramp_steps(level + band_shift);
            var lit = shaded(index, steps, ground);
            if (light.warm * warm_max > bayer4_at(p)) lit = warm_of(lit);
            lit = fogged(lit, steps, p, fc);
            color = push.pc.palette[lit];
        }
    }
    if (layout.get(layout.Flags, "impact", push.pc.flags) != 0) {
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
