//! what the tools' strips share: a layer with a drawn edge, the bodies off the ground, debris

const std = @import("std");
const palette = @import("palette");
const art = @import("art");
const ease = @import("engine:ease.zig");
const Canvas = @import("../Canvas.zig");
const form_fx = @import("../fx.zig");
const Rig = @import("../Rig.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");

pub const Color = palette.Color;
pub const Cast = cyborg_ideas.Cast;
pub const Pose = cyborg_ideas.Pose;
pub const Key = cyborg_ideas.Key;
pub const float = form_fx.float;
pub const noise = form_fx.noise;
pub const ground = form_fx.ground;
pub const since = cyborg_ideas.since;
pub const tau = std.math.tau;

pub const hot = [_]Color{ .snow, .sand, .orange, .rust, .wine };
pub const soil = [_]Color{ .orange, .rust, .wine };
pub const dust = [_]Color{ .peach, .sand, .rust };

/// drawn apart, then laid on the frame with an edge round its shape
pub fn fresh(cast: Cast) !Canvas {
    const layer = try cast.env.canvas(9);
    @memset(layer.px, 0);
    return layer;
}

pub fn lay(c: Canvas, layer: Canvas, edge: Color, floor: f64) void {
    for (0..c.h) |y| {
        if (float(y) > floor) break;
        for (0..c.w) |x| {
            const i = y * c.w + x;
            if (layer.px[i] != 0) {
                c.px[i] = layer.px[i];
                continue;
            }
            const near = (x > 0 and layer.px[i - 1] != 0) or
                (x + 1 < c.w and layer.px[i + 1] != 0) or
                (y > 0 and layer.px[i - c.w] != 0) or
                (y + 1 < c.h and layer.px[i + c.w] != 0);
            if (near) c.set(x, y, edge);
        }
    }
    @memset(layer.px, 0);
}

/// the layer torn open: cells of about 3 px go, more with `torn` 0 to 1
pub fn tear(layer: Canvas, torn: f64, seed: usize) void {
    for (0..layer.h) |y| for (0..layer.w) |x| {
        const cell = noise((x + y / 2) / 3 + seed * 7, (y + x / 3) / 2 + seed);
        if (cell < torn) layer.px[y * layer.w + x] = 0;
    };
}

pub const Stand = struct {
    lift: f64 = 0,
    flip: bool = false,
    // head down
    over: bool = false,
    floor: f64 = 63,
    solid: ?Color = null,
};

/// his body anywhere: in the air, turned round, half in the earth
pub fn figure(c: Canvas, cast: Cast, pose: Pose, how: Stand) void {
    const half = @max(3, 7 - how.lift * 0.12);
    form_fx.shade(c, pose.x, ground + 1, half);
    const rig = cast.rig(pose.move);
    const rows = rig.frames[pose.frame];
    const left = @round(pose.x - rig.spec.center);
    const top = @round(ground - how.lift - rig.spec.ground);
    for (rows, 0..) |row, j| for (row, 0..) |index, i| {
        if (index == 0 or index == art.Grid.hole) continue;
        const down = if (how.over) @as(f64, 46 + 27) - float(j) else float(j);
        const across = if (how.flip) 48 - float(i) else float(i);
        const y = top + down;
        if (y > how.floor) continue;
        const ink = index == @backingInt(Color.ink);
        if (how.solid != null and !ink) {
            c.put(left + across, y, how.solid.?);
        } else c.put_raw(left + across, y, index);
    };
}

pub fn hand_of(cast: Cast, pose: Pose, how: Stand) [2]f64 {
    const m = cast.mark("fist", pose);
    const x = if (how.flip) 2 * pose.x - m[0] else m[0];
    const y = if (how.over) ground - (m[1] - (ground - 19)) else m[1];
    return .{ x, y - how.lift };
}

pub const Mob = struct {
    lift: f64 = 0,
    hurt: ?usize = null,
    flash: bool = false,
    flip: bool = true,
    walk: ?usize = null,
    floor_shade: bool = true,
};

pub fn crab(c: Canvas, cast: Cast, t: usize, x: f64, mob: Mob) !void {
    if (mob.floor_shade) form_fx.shade(c, x, ground + 1, @max(3, 7 - mob.lift * 0.12));
    const rig = pick: {
        if (mob.hurt != null) break :pick cast.crab_hurt;
        if (mob.walk != null) break :pick cast.crab_walk;
        break :pick cast.crab_idle;
    };
    const frame = mob.hurt orelse if (mob.walk) |w| w % rig.frames.len else (t / 6) % 2;
    try rig.put(cast.env.arena, c, @min(frame, rig.frames.len - 1), x, ground - mob.lift, .{
        .flip = mob.flip,
        .recolor = if (mob.flash) .snow else null,
    });
}

/// thrown up: the height after `age` frames
pub fn toss(age: f64, up: f64, fall: f64) f64 {
    return @max(0, up * age - fall * age * age / 2);
}

pub fn mix(a: [2]f64, b: [2]f64, u: f64) [2]f64 {
    return .{ a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u };
}

pub fn bend(a: [2]f64, b: [2]f64, d: [2]f64, u: f64) [2]f64 {
    return mix(mix(a, b, u), mix(b, d, u), u);
}

pub fn polar(at: [2]f64, degrees: f64, far: f64) [2]f64 {
    const a = std.math.degreesToRadians(degrees);
    return .{ at[0] + @cos(a) * far, at[1] + @sin(a) * far };
}

/// a bar from a to b, `w0` wide at a and `w1` at b, light on its upper side
pub fn bar(c: Canvas, a: [2]f64, b: [2]f64, w0: f64, w1: f64, colors: []const Color) void {
    const long = @max(1, std.math.hypot(b[0] - a[0], b[1] - a[1]));
    const nx = -(b[1] - a[1]) / long;
    const ny = (b[0] - a[0]) / long;
    const side: f64 = if (ny < 0 or (ny == 0 and nx < 0)) -1 else 1;
    var d: f64 = 0;
    while (d <= long) : (d += 0.5) {
        const p = mix(a, b, d / long);
        const w = w0 + (w1 - w0) * d / long;
        var e: f64 = 0;
        while (e < @max(1, w)) : (e += 0.5) {
            const lane: usize = @intFromFloat(e / @max(1, w) * float(colors.len));
            const off = (e - (w - 1) / 2) * side;
            c.put(p[0] + nx * off, p[1] + ny * off, colors[@min(lane, colors.len - 1)]);
        }
    }
}

/// a rope bent over `via`, light running along it
pub fn rope(
    c: Canvas,
    a: [2]f64,
    via: [2]f64,
    b: [2]f64,
    t: usize,
    dark: Color,
    light: Color,
) void {
    const long = std.math.hypot(b[0] - a[0], b[1] - a[1]) +
        std.math.hypot(via[0] - (a[0] + b[0]) / 2, via[1] - (a[1] + b[1]) / 2);
    var d: f64 = 0;
    while (d <= long * 1.4) : (d += 0.5) {
        const p = bend(a, via, b, d / (long * 1.4));
        const link = @mod(@as(i64, @intFromFloat(d)) - @as(i64, @intCast(t * 2)), 7);
        c.put(p[0], p[1], if (link < 2) light else dark);
    }
}

/// earth, chips: shapes of 2 to 4 px that fly, turn, lie a while and shrink
pub const Clods = struct {
    n: usize,
    up: f64 = 3,
    out: f64 = 1.6,
    lean: f64 = 0,
    colors: []const Color = &soil,
    grass: bool = false,
    rest: f64 = 12,
};

pub fn clods(c: Canvas, at: [2]f64, age: usize, seed: usize, how: Clods) void {
    for (0..how.n) |k| {
        const r = noise(k * 3 + seed, 5);
        const up = how.up * (0.45 + 0.75 * noise(k * 5 + seed, 9));
        const out = how.lean + how.out * (float(k) / float(@max(1, how.n - 1)) * 2 - 1) +
            (r - 0.5) * how.out * 0.6;
        const fall = 0.32;
        const land = (up + @sqrt(up * up + 2 * fall * @max(0, ground - at[1]))) / fall;
        const live = @min(float(age), land);
        const lain = float(age) - land;
        if (lain > how.rest) continue;
        const x = at[0] + out * live;
        const y = @min(ground, at[1] - up * live + fall * live * live / 2);
        const big = r > 0.45 and lain < how.rest * 0.5;
        const turned = (age / 3 + k) % 2 == 0;
        const tone = how.colors[(k + @as(usize, if (lain > 0) 1 else 0)) % how.colors.len];
        if (big) {
            c.put(x + 1, y + 1, .ink);
            c.put(if (turned) x else x - 1, y + 1, .ink);
            c.put(x + 1, y, if (turned) .ink else tone);
            c.put(x, y - 1, tone);
        }
        c.put(x, y, tone);
        c.put(x - 1, y, tone);
        if (how.grass and k % 3 == 0) {
            c.put(x - 1, y - 1, .lime);
            c.put(x, y - @as(f64, if (big) 2 else 1), .lime);
        }
    }
}

pub const Sparks = struct {
    n: usize,
    aim: f64,
    fan: f64 = 40,
    speed: f64 = 5,
    life: f64 = 9,
    colors: []const Color = hot[0..4],
};

/// streaks that slow down, sink and cool
pub fn sparks(c: Canvas, at: [2]f64, age: usize, seed: usize, how: Sparks) void {
    for (0..how.n) |k| {
        const life = how.life * (0.5 + 0.6 * noise(k + seed, 3));
        const now = float(age);
        if (now >= life) continue;
        const aim = how.aim + (noise(k + seed * 3, 7) - 0.5) * 2 * how.fan;
        const speed = how.speed * (0.4 + 0.8 * noise(k * 7 + seed, 11));
        const head = spark_at(at, aim, speed, now + 1);
        const tail = spark_at(at, aim, speed, @max(0, now - 0.2));
        const step: usize = @intFromFloat(now / life * float(how.colors.len));
        c.line(tail[0], @min(tail[1], ground), head[0], @min(head[1], ground), &.{
            how.colors[@min(step, how.colors.len - 1)],
        });
        if (now < life * 0.4) c.put(head[0], @min(head[1], ground), how.colors[0]);
    }
}

fn spark_at(from: [2]f64, aim: f64, speed: f64, age: f64) [2]f64 {
    const p = polar(from, aim, speed * 5 * (1 - std.math.pow(f64, 0.8, age)));
    return .{ p[0], p[1] + 0.14 * age * age };
}

/// a ball of dust that holds, gets a hole, falls apart: light above, dark below
pub fn puff(c: Canvas, x: f64, y: f64, r0: f64, age: usize, life: f64, seed: usize) void {
    const u = float(age) / life;
    if (u >= 1) return;
    const r = r0 * (0.6 + 0.6 * ease.out(.cubic, @min(1, u * 2)));
    const cy = y - u * 4;
    var dy = -r;
    while (dy <= r) : (dy += 1) {
        var dx = -r;
        while (dx <= r) : (dx += 1) {
            const a = std.math.atan2(dy, dx);
            const bump = noise(@intFromFloat((a + 4) * 1.6), seed) * 0.8;
            const d = std.math.hypot(dx, dy);
            if (d > r - bump + 0.4 or cy + dy > ground + 1) continue;
            const cell_x: usize = @intFromFloat((dx + 40) / 2);
            const cell_y: usize = @intFromFloat((dy + 40) / 2);
            if (noise(cell_x * 5 + seed, cell_y * 3 + seed) < (u - 0.4) * 1.7) continue;
            const shade = (dx + dy * 1.6) / r;
            const low: Color = if (shade < 0.7) dust[1] else dust[2];
            c.put(x + dx, cy + dy, if (shade < -0.5) dust[0] else low);
        }
    }
}

/// a blow: a few spikes of unequal length, solid, then leaves that drift off
pub fn burst(
    c: Canvas,
    at: [2]f64,
    age: usize,
    seed: usize,
    size: f64,
    colors: []const Color,
) void {
    if (age > 7) return;
    const now = float(age);
    const rays = 7;
    for (0..rays) |k| {
        const long = size * (if (k % 3 == 0) @as(f64, 1) else 0.42 + 0.3 * noise(k + seed, 2));
        const aim = float(k) * 360 / rays + 40 * noise(k * 3 + seed, 4);
        const from = if (age < 2) 0 else long * (0.35 + 0.1 * now);
        const to = long * (0.8 + 0.1 * now);
        const wide = size * 0.34 * (1 - now / 6.5);
        const first = polar(at, aim, from);
        const last = polar(at, aim, @max(from, to));
        const tone = colors[@min(colors.len - 1, age / 2 + 1)];
        bar(c, first, last, @max(0.8, wide + 1.4), 0.6, &.{tone});
        if (age < 4) bar(c, first, mix(first, last, 0.75), wide, 0.5, &.{colors[0]});
    }
}

/// the grass round a light, one step up
pub fn glow(c: Canvas, x: f64, r: f64, near: Color) void {
    if (r < 1) return;
    for (0..c.h) |row| for (0..c.w) |col| {
        const d = std.math.hypot(float(col) - x, (float(row) - ground) * 2.6) / r;
        if (d > 1) continue;
        const index = c.px[row * c.w + col];
        if (index != @backingInt(Color.green) and index != @backingInt(Color.lime)) continue;
        if (d < 0.4 and Canvas.keep_at(float(col), float(row), 0.5 - d * 0.6)) {
            c.set(col, row, near);
        } else if (Canvas.keep_at(float(col), float(row), 1.3 * (1 - d))) c.set(col, row, .lime);
    };
}

/// short lines out of a joint that clicks home
pub fn click(c: Canvas, at: [2]f64, age: usize, color: Color) void {
    if (age > 2) return;
    for (0..4) |k| {
        const aim = 45 + 90 * float(k);
        const a = polar(at, aim, 2 + float(age) * 1.6);
        const b = polar(at, aim, 3.4 + float(age) * 1.6);
        c.line(a[0], a[1], b[0], b[1], &.{color});
    }
}

const banger_spec: Rig.Spec = .{
    .frame_w = 64,
    .center = 32,
    .ground = 30,
    .mark_dx = 0,
    .mark_dy = 0,
};

pub const Heavy = struct { flash: bool = false, hurt: ?usize = null, walks: bool = false };

/// a heavy mob, the banger: light blows shove it a little, nothing lifts or holds it
pub fn banger(c: Canvas, cast: Cast, t: usize, x: f64, how: Heavy) !void {
    const name = if (how.hurt != null) "banger_hurt" else "banger_walk";
    const rig = try cast.env.rig(name, banger_spec);
    form_fx.shade(c, x, ground + 1, 9);
    const frame = how.hurt orelse if (how.walks) t / 6 else 0;
    try rig.put(cast.env.arena, c, frame % rig.frames.len, x, ground, .{
        .flip = true,
        .recolor = if (how.flash) .snow else null,
    });
}
