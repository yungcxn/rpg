//! light pass fragment shader: sky, sun, point lights and shadows, one fragment per art pixel

const std = @import("std");
const spv = std.spirv;
const layout = @import("engine:shader/layout.zig");
const fetch = @import("engine:shader/fetch.zig");
const gbuf = @import("engine:shader/gbuf.zig");
const normals = @import("engine:shader/normals.zig");
const sun = @import("engine:shader/sun.zig");
const push = @import("engine:shader/push.zig");
const dither = @import("engine:shader/dither.zig");
const lights = @import("engine:shader/lights.zig");
const color = @import("engine:shader/color.zig");
const ease = @import("engine:ease.zig");

const surface = @extern(*addrspace(.constant) fetch.Image(u32), .{
    .name = "surface",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_gbuf } },
});
const shadow_map = @extern(*addrspace(.constant) fetch.Image(f32), .{
    .name = "shadow_map",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_shadow_map } },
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
// a light that raises the ground: the most of it whole in the middle, a flat round as shadows are
const raised_most = 1.3;
const raised_flat = 2.0;
// light level (luma, capped at 1: light only matters against darkness) to ramp steps
const ramp_keep_at = 0.75;
const ramp_down1_at = 0.45;
const ramp_down2_at = 0.22;
const deepest = 3;
// on standing sprites the first shade step (a cloud, a tree shadow) keeps a color whose darker
// neighbour has under this share of its luma: green dropped to navy, trees under a cloud went
// navy; the ground keeps the full step, so green tufts on lime still read in the shade
const shade_keep_ratio = 0.5;

fn height_of(word: u32) u32 {
    return gbuf.get("height", gbuf.bits_of(word));
}

// is a taller surface between this art pixel and the light, within shadow_len art pixels: the
// first of a step past the ray, the holder's box, the view's edge or a taller texel decides;
// every step is fetched (clamped into the view), so the fetches do not wait on each other
fn shadowed(from: @Vector(2, f32), dx: f32, dy: f32, dist: f32, own_height: u32) bool {
    const steps = @min(dist, shadow_len);
    const ux = dx / dist;
    const uy = dy / dist;
    const origin = layout.art_origin(push.pc.cam);
    const right = push.pc.view[0] + 1;
    const bottom = push.pc.view[1] + 1;
    var done: u32 = 0;
    var hit: u32 = 0;
    inline for (1..shadow_len + 1) |s| {
        const k: f32 = s;
        const wx = from[0] + ux * k;
        const wy = from[1] + uy * k;
        const in_holder = @abs(wx - (from[0] + dx)) < holder_half[0] and
            @abs(wy - (from[1] + dy)) < holder_half[1];
        const ax = @floor(wx) - origin[0];
        const ay = @floor(wy) - origin[1];
        const out = ax < 0 or ay < 0 or ax >= right or ay >= bottom;
        const cx = std.math.clamp(ax, 0, right - 1);
        const cy = std.math.clamp(ay, 0, bottom - 1);
        const t = fetch.texel(u32, surface, .{ @intFromFloat(cx), @intFromFloat(cy) })[0];
        const taller = @intFromBool(height_of(t) > own_height);
        const stop = @intFromBool(k > steps or in_holder or out);
        hit |= ~done & ~stop & taller;
        done |= stop | taller;
    }
    return hit != 0;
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

// how far a shaft's round foot reaches down, and px up to where its patch on the ground begins
const shaft_foot = 7.0;
const shaft_ground = 42.0;

// is the art pixel in a shaft of light (`layout.shaft_lean`): a slanted band of the screen over
// the ground and what stands behind it, never over what stands before its foot
fn in_shaft(p: @Vector(2, f32), lift: f32, ground: bool) bool {
    var i: u32 = 0;
    while (i < push.pc.light_count) : (i += 1) {
        const l = lights.buffer.items[i];
        if (layout.get(layout.Shape, "radius", l.shape) != 0) continue;
        const half = fixed(layout.get(layout.Shape, "height", l.shape), layout.height_unit);
        const up = l.y - p[1];
        const aside = (p[0] - l.x + layout.shaft_lean * up) / half;
        // the patch on the ground is round at both ends, its upper one lies behind the trunk
        const past = @min(up, 0) + @max(if (ground) up - shaft_ground else 0, 0);
        const round = past / shaft_foot;
        if (aside * aside + round * round < 1 and p[1] + lift <= l.y + shaft_foot) return true;
    }
    return false;
}

// the light level (luma) at the art pixel, and the warm point lights' strength 0..1 (no
// shadows: a soft bounce). a light falls off by the distance between ground points (the
// pixel's feet, the light's base). `sunlit`: what the sun gives it
fn light_at(p: @Vector(2, f32), normal: u32, height: u32, lift: f32, sunlit: f32) Lit {
    const n = normals.vector(normal);
    var level = push.pc.ambient + sunlit;
    var warm: f32 = 0;
    var raised: f32 = 0;
    var i: u32 = 0;
    while (i < push.pc.light_count) : (i += 1) {
        const l = lights.buffer.items[i];
        const radius = fixed(layout.get(layout.Shape, "radius", l.shape), layout.radius_unit);
        const dx = l.x - p[0];
        const feet_dy = l.y - (p[1] + lift);
        const d2 = dx * dx + feet_dy * feet_dy;
        const r2 = radius * radius;
        if (d2 >= r2) continue;
        if (layout.get(layout.Shape, "raises", l.shape) != 0) {
            const across = d2 + feet_dy * feet_dy * (raised_flat * raised_flat - 1.0);
            raised = @max(raised, raised_most * (1.0 - @sqrt(across / r2)));
        }
        // it only lifts the ground: no shade of it to look for
        if (l.luma == 0) continue;
        const fall = (1.0 - d2 / r2) * (1.0 - d2 / r2);
        if (layout.get(layout.Shape, "warm", l.shape) != 0) warm += fall * l.luma;
        // toward the light itself on screen: its base lifted by its height
        const above = fixed(layout.get(layout.Shape, "height", l.shape), layout.height_unit);
        const dy = l.y - above - p[1];
        const up = @max(above - lift, 1.0);
        const lambert = (n[0] * dx + n[1] * dy + n[2] * up) / up;
        const facing = if (layout.get(layout.Flags, "no_normals", push.pc.flags) != 0)
            1.0
        else
            std.math.clamp(lambert, facing_min, facing_max);
        const dist = @sqrt(dx * dx + dy * dy);
        const casts = layout.get(layout.Flags, "no_shadows", push.pc.flags) == 0 and dist > 1.0;
        const shade: f32 = if (casts and shadowed(p, dx, dy, dist, height)) shadow_keep else 1.0;
        level += l.luma * (fall * facing * shade);
    }
    return .{ .level = level, .warm = std.math.clamp(warm, 0.0, 1.0), .raised = raised };
}

const Lit = struct { level: f32, warm: f32, raised: f32 };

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

// radius (share of the half view) that stays clearest, haze share there and at the edges
const fog_clear = 0.15;
const fog_near = 0.08;
const fog_far = 0.55;
const haze_index = 15;

// fog: dithered haze pixels in the haze color (the lightest one, at the light level of the
// pixel), few around the player and more toward the edges of the view, so the far view fades
fn fogged(index: u32, steps: i32, p: @Vector(2, f32)) u32 {
    const level: f32 = @floatFromInt(layout.get(layout.Flags, "fog", push.pc.flags));
    if (level == 0) return index;
    const fog = level / layout.fog_levels;
    const half = push.pc.view * @as(@Vector(2, f32), @splat(0.5));
    const dx = (p[0] - push.pc.cam[0] - half[0]) / half[0];
    const dy = (p[1] - push.pc.cam[1] - half[1]) / half[1];
    const far = std.math.clamp((@sqrt(dx * dx + dy * dy) - fog_clear) / (1 - fog_clear), 0, 1);
    const haze = fog * (fog_near + (fog_far - fog_near) * far);
    if (bayer4_at(p) >= haze) return index;
    return ramp(haze_index, steps);
}

// a veil's cover at its ring's edge, what the depth past it adds, the depth it is at its
// thickest; how far the ring breathes
const veil_near = 0.3;
const veil_deeper = 0.5;
const veil_depth = 0.9;
const veil_breath = 0.05;

// the screen focus: the lit world dithered dark outside a breathing ring (layout.Veil)
fn veiled(index: u32, p: @Vector(2, f32)) u32 {
    const veil = &lights.buffer.veil;
    if (veil.keep == 0) return index;
    const dx = (p[0] - veil.x) / veil.pad;
    const dy = (p[1] - veil.y) / (veil.pad * layout.veil_squash);
    const far = @sqrt(dx * dx + dy * dy);
    if (far < 1 - veil_breath) return index;
    // sin and cos of five times the angle round the ring, by their polynomials
    const c = dx / far;
    const s = dy / far;
    const sin5 = s * (5 + s * s * (16 * s * s - 20));
    const cos5 = c * (5 + c * c * (16 * c * c - 20));
    const edge = far + veil_breath * (sin5 * veil.wave_cos + cos5 * veil.wave_sin);
    if (edge < 1) return index;
    const depth = std.math.clamp((edge - 1) / veil_depth, 0, 1);
    const cover = @min(veil.most, veil.keep * (veil_near + veil_deeper * depth));
    if (bayer4_at(p) >= cover) return index;
    const blends = depth < veil.blend_to and bayer4_at(p + @Vector(2, f32){ 2, 1 }) < 0.5;
    return if (depth < veil.near_to or blends) veil.near else veil.far;
}

// how far down the field counts against across, px of the torn edge's cells and how far it tears,
// ticks it drifts a px in, and how much further out the ring of one step ends
const gloom_squash = 1.7;
const gloom_cell: @Vector(2, f32) = .{ 6.7, 3.75 };
const gloom_torn = 0.34;
const gloom_drift = 6.0;
const gloom_ring = 0.5;

// `index`, by now `steps` down, under the gloom: nothing goes further down than the ramp does
fn gloomed(index: u32, steps: i32, p: @Vector(2, f32)) u32 {
    const gloom = &lights.buffer.gloom;
    if (gloom.steps == 0) return index;
    const dx = (p[0] - gloom.x) / gloom.reach;
    const dy = (p[1] - gloom.y) * gloom_squash / gloom.reach;
    const drift = @as(f32, @floatFromInt(push.pc.time)) / gloom_drift;
    const torn = noise((p[0] + drift) / gloom_cell[0], p[1] / gloom_cell[1]) - 0.5;
    const far = @sqrt(dx * dx + dy * dy) + torn * gloom_torn;
    if (far < 1) return index;
    const down: f32 = if (far < 1 + gloom_ring) 1 else @floatFromInt(gloom.steps);
    const left: f32 = @floatFromInt(deepest + steps);
    return ramp(index, -@as(i32, @intFromFloat(@min(down, left))));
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
    return -deepest;
}

fn shaded(index: u32, steps: i32, ground: bool) u32 {
    const lit = ramp(index, steps);
    if (ground or steps != -1) return lit;
    const dark = layout.luma_of(push.pc.palette[lit]) < layout.luma_of(
        push.pc.palette[index],
    ) * shade_keep_ratio;
    return if (dark) index else lit;
}

fn brighter(index: u32) u32 {
    return push.pc.palette[index] >> layout.ramp_shift >> 4;
}

// `steps` down the palette ramp (ramp_steps never returns more than 0)
fn ramp(index: u32, steps: i32) u32 {
    var i = index;
    const count: u32 = @abs(steps);
    var k: u32 = 0;
    while (k < count) : (k += 1) {
        const r = push.pc.palette[i] >> layout.ramp_shift;
        i = r & 15;
    }
    return i;
}

export fn main() callconv(.{ .spirv_fragment = .{} }) void {
    const fc = spv.frag_coord;
    const px: @Vector(2, i32) = .{ @intFromFloat(fc[0]), @intFromFloat(fc[1]) };
    const g = fetch.texel(u32, surface, px)[0];

    var out = layout.get(layout.Flags, "clear", push.pc.flags);
    const bits = gbuf.bits_of(g);
    const index = gbuf.get("index", bits);
    if (index != 0) {
        out = index;
        if (gbuf.get("lit", bits) != 0) {
            const normal = gbuf.get("normal", bits);
            const lift = gbuf.lift_of(g);
            const p = layout.art_origin(push.pc.cam) + @Vector(2, f32){ fc[0], fc[1] };
            const ground = gbuf.get("ground", bits) != 0;
            const in_shade = gbuf.get("shade", bits) != 0;
            const facing = normals.vector(normal);
            const is_drawn_so = gbuf.get("shade_drawn", bits) != 0;
            const open = if (is_drawn_so) push.pc.sun else sun_light(p, facing, lift, ground);
            const sunlit = if (in_shade) 0.0 else open;
            const light = light_at(p, normal, gbuf.get("height", bits), lift, sunlit);
            var level = light.level;
            if (gbuf.get("emissive", bits) != 0) level = @max(level, 1.0);
            // stipple only light band edges: where a light or the sun adds to the sky; plain
            // night sky light near a ramp step stippled the whole ground
            const lit_extra = level - push.pc.ambient > lit_extra_min;
            const band_shift = if (ground and lit_extra) bayer2(p) * band_dither else 0.0;
            const steps = ramp_steps(level + band_shift);
            out = shaded(index, steps, ground or in_shade);
            if (!in_shade and in_shaft(p, lift, ground) and cloud_open(p) != 0) {
                out = push.pc.palette[index] >> layout.ramp_shift + 4 & 15;
            }
            if (ground and light.raised > bayer4_at(p)) {
                // out of the dark first, only a color that stands whole goes past itself
                out = if (steps < 0) ramp(index, steps + 1) else brighter(index);
            }
            if (light.warm * warm_max > bayer4_at(p)) out = lights.warm_of(out);
            if (gbuf.get("emissive", bits) == 0) out = gloomed(out, steps, p);
            out = veiled(fogged(out, steps, p), p);
        }
    }
    out_color.* = color.out(out);
}
