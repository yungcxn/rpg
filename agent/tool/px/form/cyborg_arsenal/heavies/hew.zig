//! the heavies' stage: a body that leans, jumps and turns, a crab that tumbles, red light, debris

const std = @import("std");
const palette = @import("palette");
const art = @import("art");
const Canvas = @import("../../Canvas.zig");
const Rig = @import("../../Rig.zig");
const form_fx = @import("../../fx.zig");
const form_saber = @import("../../saber.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const ease = @import("engine:ease.zig");

pub const float = form_fx.float;
pub const noise = form_fx.noise;
pub const ground = form_fx.ground;
pub const frames = cyborg_ideas.frames;
pub const since = cyborg_ideas.since;
pub const Cast = cyborg_ideas.Cast;
pub const Color = palette.Color;
pub const rad = std.math.pi / 180.0;
pub const tau = std.math.tau;

/// white heart to dark edge
pub const red_light = [_]Color{ .snow, .pink, .red, .wine };
pub const white_light = [_]Color{ .snow, .snow, .sand, .orange };

/// a pose held while travel, height, lean and slant ease to this beat's values
pub const Beat = struct {
    move: []const u8 = "idle",
    frame: u8 = 0,
    hold: u8,
    go: f64 = 0,
    out: ?ease.Curve = null,
    lift: f64 = 0,
    // px the head is ahead of the feet
    lean: f64 = 0,
    face: f64 = 1,
};

pub const Pose = struct {
    move: []const u8,
    frame: u8,
    x: f64,
    lift: f64,
    lean: f64,
    face: f64,
    key: usize,
    age: usize,
};

const settle = 4;

pub fn plan(start: f64, beats: []const Beat) [frames]Pose {
    var out: [frames]Pose = undefined;
    var x = start;
    var lift: f64 = 0;
    var lean: f64 = 0;
    var t: usize = 0;
    for (beats, 0..) |beat, index| {
        for (0..beat.hold) |age| {
            if (t >= frames) return out;
            const done = float(age + 1) / float(beat.hold);
            const went = if (beat.out) |curve| ease.out(curve, done) else done;
            const soon = ease.out(.cubic, @min(1, float(age + 1) / settle));
            out[t] = .{
                .move = beat.move,
                .frame = beat.frame,
                .x = @round(x + beat.go * went),
                .lift = @round(lift + (beat.lift - lift) * went),
                .lean = lean + (beat.lean - lean) * soon,
                .face = beat.face,
                .key = index,
                .age = age,
            };
            t += 1;
        }
        x += beat.go;
        lift = beat.lift;
        lean = beat.lean;
    }
    while (t < frames) : (t += 1) {
        out[t] = out[t - 1];
        out[t].age += 1;
        if (cyborg_ideas.is(out[t].move, "idle")) out[t].frame = @intCast((t / 12) % 2);
    }
    return out;
}

pub fn start_of(beats: []const Beat, index: usize) usize {
    var t: usize = 0;
    for (beats[0..index]) |beat| t += beat.hold;
    return t;
}

pub fn rest(comptime count: usize) [count]Beat {
    var out: [count]Beat = undefined;
    for (&out, 0..) |*beat, i| beat.* = .{ .frame = i % 2, .hold = 12 };
    return out;
}

/// back on his feet, facing us right again after a move that ended the other way
pub fn turned_rest(comptime count: usize) [count + 1]Beat {
    return [_]Beat{.{ .move = "hv_front", .frame = 4, .hold = 4 }} ++ rest(count);
}

pub fn walked(comptime steps: usize, comptime go: f64, comptime near: f64) [steps]Beat {
    var out: [steps]Beat = undefined;
    for (&out, 0..) |*beat, i| beat.* = .{
        .move = "walk",
        .frame = i % 6,
        .hold = 4,
        .go = go,
        .lift = if (i + 1 < steps) near else 0,
    };
    return out;
}

const height = 21.0;

// rows from the feet up to the lowest px of a frame: the feet stand on the grass in every pose
fn sunk(rig: Rig, frame: usize) f64 {
    const rows = rig.frames[frame];
    var j = rows.len;
    while (j > 0) {
        j -= 1;
        for (rows[j]) |index| if (index != 0 and index != art.Grid.hole) {
            return float(j) - rig.spec.ground + 1;
        };
    }
    return 0;
}

fn placed(pose: Pose, dx: f64, up: f64) [2]f64 {
    const slant = @round(pose.lean * @max(0, up) / height);
    return .{ pose.x + pose.face * (dx + slant), ground - pose.lift - up };
}

pub fn body(c: Canvas, cast: Cast, pose: Pose, solid: ?Color) void {
    form_fx.shade(c, pose.x, ground + 1, @max(3, 7 - pose.lift * 0.15));
    figure(c, cast, pose, solid, 1);
}

pub fn figure(c: Canvas, cast: Cast, pose: Pose, solid: ?Color, keep: f64) void {
    const rig = cast.rig(pose.move);
    const down = sunk(rig, pose.frame);
    for (rig.frames[pose.frame], 0..) |row, j| for (row, 0..) |index, i| {
        if (index == 0 or index == art.Grid.hole) continue;
        const up = rig.spec.ground + down - 1 - float(j);
        const at = placed(pose, float(i) - rig.spec.center, up);
        if (keep < 1 and !Canvas.keep_at(at[0], at[1], keep)) continue;
        const ink = index == @backingInt(Color.ink);
        if (solid != null and !(ink and keep >= 1)) {
            c.put(at[0], at[1], solid.?);
        } else c.put_raw(at[0], at[1], index);
    };
}

pub fn hand(cast: Cast, pose: Pose, name: []const u8) [2]f64 {
    const rig = cast.rig(pose.move);
    const m = rig.mark(name, pose.frame, 0, 0);
    const at = placed(pose, m.x, sunk(rig, pose.frame) - 1 - m.y);
    return .{ @round(at[0]), @round(at[1]) };
}

/// afterimages in the light's colours
pub fn echoes(c: Canvas, cast: Cast, poses: []const Pose, t: usize, from: usize, gap: usize) void {
    const colors = [_]Color{ .pink, .red, .wine };
    var back: usize = 3;
    while (back > 0) : (back -= 1) {
        const then = t -| back * gap;
        if (then < from) continue;
        const pose = poses[then];
        if (@abs(pose.x - poses[t].x) + @abs(pose.lift - poses[t].lift) < 3) continue;
        figure(c, cast, pose, colors[back - 1], 0.75 - 0.17 * float(back));
    }
}

/// an angle of a man facing right, turned with him
pub fn faced(pose: Pose, deg: f64) f64 {
    return if (pose.face > 0) deg else 180 - deg;
}

pub const over_shoulder = form_saber.idle_angle[0];
pub const red_saber = form_saber.levels[1];

pub fn blade(c: Canvas, cast: Cast, at: [2]f64, deg: f64, len: f64) !void {
    if (len < 1) return;
    try form_saber.beam(cast.env, c, red_saber, at, deg, @intFromFloat(@round(len)));
}

pub fn point(at: [2]f64, deg: f64, far: f64) [2]f64 {
    return .{ at[0] + @cos(deg * rad) * far, at[1] + @sin(deg * rad) * far };
}

pub const Crab = struct {
    x: f64,
    lift: f64 = 0,
    turn: f64 = 0,
    hurt: ?usize = null,
    solid: ?Color = null,
    walks: bool = false,
    face: f64 = -1,
    // the px it slips apart along a line through (cut_x, cut_y) from its middle
    slip: f64 = 0,
    cut_deg: f64 = 0,
    squash: f64 = 1,
};

pub const crab_middle = 7.0;

pub fn crab(c: Canvas, cast: Cast, t: usize, k: Crab) void {
    form_fx.shade(c, k.x, ground + 1, @max(3, 7 - k.lift * 0.12));
    const walking = if (k.walks) cast.crab_walk else cast.crab_idle;
    const rig = if (k.hurt != null) cast.crab_hurt else walking;
    const count = rig.frames.len;
    const rows = rig.frames[if (k.hurt) |h| @min(h, count - 1) else (t / 4) % count];
    const cy = @round(ground - k.lift - crab_middle);
    const cos = @cos(k.turn);
    const sin = @sin(k.turn);
    const nx = -@sin(k.cut_deg * rad);
    const ny = @cos(k.cut_deg * rad);
    var dy: f64 = -24;
    while (dy <= 24) : (dy += 1) {
        var dx: f64 = -26;
        while (dx <= 26) : (dx += 1) {
            const side: f64 = if (dx * nx + dy * ny > 0) 1 else -1;
            const gx = dx - side * k.slip * @cos(k.cut_deg * rad);
            const gy = dy - side * k.slip * @sin(k.cut_deg * rad);
            const u = (gx * cos + gy * sin) * k.face;
            const v = (-gx * sin + gy * cos) / k.squash;
            const col = @round(u + rig.spec.center);
            const row = @round(v + rig.spec.ground - crab_middle);
            if (col < 0 or row < 0 or col >= float(rows[0].len) or row >= float(rows.len)) continue;
            const index = rows[@intFromFloat(row)][@intFromFloat(col)];
            if (index == 0 or index == art.Grid.hole) continue;
            if (k.solid != null and index != @backingInt(Color.ink)) {
                c.put(@round(k.x) + dx, cy + dy, k.solid.?);
            } else c.put_raw(@round(k.x) + dx, cy + dy, index);
        }
    }
}

/// a sheet drawn apart, then laid on the canvas with an edge round its whole outline
pub fn sheet(cast: Cast, c: Canvas) !Canvas {
    const px = try cast.env.arena.alloc(u8, c.w * c.h);
    @memset(px, 0);
    return .{ .w = c.w, .h = c.h, .px = px };
}

pub fn lay(c: Canvas, top: Canvas, edge: ?Color) void {
    for (0..c.h) |y| for (0..c.w) |x| {
        const index = top.px[y * c.w + x];
        if (index != 0) {
            c.px[y * c.w + x] = index;
            continue;
        }
        const color = edge orelse continue;
        const near = (x > 0 and top.px[y * c.w + x - 1] != 0) or
            (x + 1 < c.w and top.px[y * c.w + x + 1] != 0) or
            (y > 0 and top.px[(y - 1) * c.w + x] != 0) or
            (y + 1 < c.h and top.px[(y + 1) * c.w + x] != 0);
        if (near) c.set(x, y, color);
    };
}

/// a cut's crescent: from its thin tail `a0` to the head `a1`, eaten from the tail in teeth
pub const Crescent = struct {
    x: f64,
    y: f64,
    rx: f64,
    ry: f64,
    a0: f64,
    a1: f64,
    // of the radius, at the widest
    thick: f64,
    ramp: []const Color = &red_light,
    eat: f64 = 0,
    // colour steps lost
    cool: f64 = 0,
    seed: usize = 0,
    // the whole ellipse turned, degrees
    tilt: f64 = 0,
    floor: f64 = ground + 4,
};

pub fn crescent(c: Canvas, s: Crescent) void {
    const reach = @max(s.rx, s.ry) + 1;
    const span = s.a1 - s.a0;
    var y = @floor(s.y - reach);
    while (y <= s.y + reach) : (y += 1) {
        if (y > s.floor) break;
        var x = @floor(s.x - reach);
        while (x <= s.x + reach) : (x += 1) {
            const gx = x - s.x;
            const gy = y - s.y;
            const ex = (gx * @cos(s.tilt * rad) + gy * @sin(s.tilt * rad)) / s.rx;
            const ey = (gy * @cos(s.tilt * rad) - gx * @sin(s.tilt * rad)) / s.ry;
            const far = std.math.hypot(ex, ey);
            if (far > 1 or far < 1 - s.thick) continue;
            const deg = std.math.atan2(ey, ex) / rad;
            const turned = @mod((deg - s.a0) * std.math.sign(span), 360);
            const u = turned / @abs(span);
            if (u > 1) continue;
            const belly = std.math.pow(f64, @min(1, u / 0.72), 0.9);
            const past = @max(0, u - 0.72) / 0.28;
            const nose = @sqrt(@max(0, 1 - past * past));
            const wide = s.thick * belly * nose;
            const depth = (1 - far) / @max(0.001, wide);
            if (depth > 1) continue;
            const lane: usize = @intFromFloat(depth * 5);
            const tooth = (noise(lane, s.seed + 5) - 0.3) * 0.34;
            if (s.eat > 0 and u < s.eat + tooth) continue;
            const strand = depth > 0.5 and depth < 0.62 and u > 0.25 and
                noise(@intFromFloat(u * 9), s.seed) > 0.35;
            const steps = float(s.ramp.len);
            const step = depth * depth * 0.6 + depth * 0.4 + (1 - u) * 0.3 + s.cool;
            const at: usize = @intFromFloat(@min(steps - 1, @max(0, step * steps)));
            c.put(x, y, if (strand and at > 0) s.ramp[at - 1] else s.ramp[at]);
        }
    }
}

/// light drawn along points, `wide` at each, the white heart in the middle
pub fn stroke(c: Canvas, points: []const [3]f64, ramp: []const Color) void {
    const steps = float(ramp.len);
    var layer = ramp.len;
    while (layer > 0) {
        layer -= 1;
        for (points) |p| {
            const r = p[2] * float(layer + 1) / steps;
            if (r < 0.35) continue;
            if (r < 0.9) c.put(p[0], p[1], ramp[layer]) else c.disc(p[0], p[1], r, ramp[layer], 1);
        }
    }
}

pub const Bit = enum { spark, clod, grass, chip };

/// drawn pieces thrown on arcs: each turns, cools and dies on its own time
pub const Spray = struct {
    x: f64,
    y: f64,
    age: usize,
    count: usize,
    // degrees, the middle and the half fan
    deg: f64,
    fan: f64,
    speed: f64,
    fall: f64 = 0.16,
    life: f64 = 16,
    bit: Bit = .spark,
    ramp: []const Color = &.{ .snow, .sand, .pink, .red, .wine },
    seed: usize = 0,
    floor: f64 = ground + 3,
};

pub fn spray(c: Canvas, s: Spray) void {
    for (0..s.count) |k| {
        const roll = noise(k * 3 + 1, s.seed + 11);
        const life = s.life * (0.5 + 0.7 * noise(k, s.seed + 3));
        const age = float(s.age);
        if (age >= life) continue;
        const a = (s.deg + (noise(k + 7, s.seed) * 2 - 1) * s.fan) * rad;
        const v = s.speed * (0.35 + 0.85 * roll);
        const drag = (1 - std.math.pow(f64, 0.93, age)) / 0.07;
        var x = s.x + @cos(a) * v * drag;
        var y = s.y + @sin(a) * v * drag + s.fall * age * age / 2;
        const vx = @cos(a) * v * std.math.pow(f64, 0.93, age);
        var vy = @sin(a) * v * std.math.pow(f64, 0.93, age) + s.fall * age;
        const floor = s.floor - noise(k, s.seed + 9) * 5;
        if (y > floor) {
            if (s.bit == .spark) {
                y = floor - @abs(@sin((y - floor) * 0.3)) * 2;
                vy = -vy * 0.3;
            } else {
                y = floor;
                vy = 0;
                x -= vx * 0.5;
            }
        }
        const old = age / life;
        bit(c, s, k, x, y, .{ vx, vy }, old);
    }
}

fn bit(c: Canvas, s: Spray, k: usize, x: f64, y: f64, v: [2]f64, old: f64) void {
    const speed = @max(0.01, std.math.hypot(v[0], v[1]));
    switch (s.bit) {
        .spark => {
            const last = s.ramp.len - 1;
            const at: usize = @intFromFloat(@min(float(last), old * float(s.ramp.len)));
            const long = @max(1, @min(6, speed * 1.8) * (1 - old * 0.6));
            const tail = [2]f64{ x - v[0] / speed * long, y - v[1] / speed * long };
            c.line(tail[0], tail[1], x, y, &.{s.ramp[@min(last, at + 1)]});
            const near = [2]f64{ x + (tail[0] - x) * 0.4, y + (tail[1] - y) * 0.4 };
            c.line(near[0], near[1], x, y, &.{s.ramp[at]});
        },
        .grass => {
            const a = float(k) * 1.7 + old * 9 * (if (k % 2 == 0) @as(f64, 1) else -1);
            const long: f64 = if (old > 0.75) 1 else 2;
            const dx = @cos(a) * long;
            const dy = @sin(a) * long * 0.7;
            c.line(x - dx, y - dy + 1, x + dx, y + dy + 1, &.{.navy});
            c.line(x - dx, y - dy, x + dx, y + dy, &.{if (k % 3 == 0) .sand else .lime});
        },
        .clod, .chip => {
            const earth = s.bit == .clod;
            const big = old < 0.55 and k % 3 != 2;
            const light: Color = if (earth) .rust else .pink;
            const dark: Color = if (earth) .wine else .red;
            const turned = @as(usize, @intFromFloat(old * 12)) + k;
            c.put(x, y, light);
            c.put(x + 1, y + 1, .ink);
            if (turned % 2 == 0) {
                c.put(x + 1, y, dark);
                if (big) c.put(x - 1, y, light);
            } else {
                c.put(x, y + 1, dark);
                if (big) c.put(x, y - 1, light);
            }
            if (big) c.put(x + 1, y - 1, dark);
        },
    }
}

/// dust that rolls out, climbs and tears; `way` -1 and 1 to one side, 0 to both
pub fn dust(c: Canvas, x: f64, age: usize, way: f64, size: f64, seed: usize) void {
    const life = 20.0;
    const old = float(age) / life;
    if (old >= 1) return;
    const out = ease.out(.cubic, old);
    for ([2]Color{ .rust, .sand }, 0..) |color, layer| for (0..5) |k| {
        const roll = noise(k, seed);
        const side = pick: {
            if (way != 0) break :pick way;
            if (k % 2 == 0) break :pick @as(f64, 1);
            break :pick -1;
        };
        const px = x + side * (3 + out * size * 4 * (0.3 + roll));
        const r = size * (0.5 + 0.5 * roll) * (1 - old * old) - float(layer) * 0.9;
        const py = ground + 2 - r - out * size * 1.3 * noise(k + 9, seed);
        if (r < 0.6) continue;
        const dx = float(layer) * 0.4;
        const dy = float(layer) * 0.7;
        form_fx.ragged(c, px - dx, py - dy, r, 0.7, color, k + age / 3, 1.25 - old);
    };
}

/// the grass lit round a light on it
pub fn glow(c: Canvas, x: f64, r: f64, hot: f64) void {
    if (r < 1) return;
    for (0..c.h) |row| for (0..c.w) |col| {
        const far = std.math.hypot(float(col) - x, (float(row) - ground) * 2.4) / r;
        if (far > 1) continue;
        const index = c.px[row * c.w + col];
        if (index != @backingInt(Color.green) and index != @backingInt(Color.lime)) continue;
        const keep = (1 - far) * hot;
        if (Canvas.keep_at(float(col), float(row), keep - 0.55)) {
            c.set(col, row, .sand);
        } else if (Canvas.keep_at(float(col), float(row), keep * 1.3)) c.set(col, row, .lime);
    };
}

/// the blow's splinters: spikes of unequal length out of one point, then loose and thin
pub fn splinters(c: Canvas, at: [2]f64, age: usize, deg: f64, size: f64, seed: usize) void {
    if (age > 8) return;
    const spikes = 6;
    for (0..spikes) |k| {
        const long = size * (0.45 + 0.75 * noise(k, seed));
        const a = (deg + (float(k) - 2.5) * 34 + (noise(k, seed + 1) - 0.5) * 20) * rad;
        const loose = float(age -| 1);
        const from = if (age < 2) 0 else long * (0.35 + 0.1 * loose);
        const to = long + loose * 1.6;
        const fat = @max(0.3, 2.4 - float(age) * 0.32);
        const color: []const Color = switch (age) {
            0, 1 => &.{ .snow, .snow },
            2, 3 => &.{ .snow, .pink },
            4, 5 => &.{ .pink, .red },
            else => &.{ .red, .wine },
        };
        var d = from;
        while (d <= to) : (d += 0.5) {
            const u = (d - from) / @max(1, to - from);
            const r = fat * (if (age < 2) 1 - u else 1 - @abs(u * 2 - 1));
            const px = at[0] + @cos(a) * d;
            const py = at[1] + @sin(a) * d;
            if (r > 0.9) c.disc(px, py, r, color[1], 1);
            c.put(px, py, color[0]);
        }
    }
    if (age < 2) c.disc(at[0], at[1], size * 0.3, .snow, 1);
}

/// 0 before `from`, 1 after `from + long`
pub fn part(t: usize, from: usize, long: usize) f64 {
    return @min(1, float(t -| from) / float(long));
}

pub fn eased(curve: ease.Curve, t: usize, from: usize, long: usize) f64 {
    return ease.out(curve, part(t, from, long));
}
