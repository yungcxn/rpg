//! the loose wheel's parts: the wheel from every side, its cable, its bite, its marks

const std = @import("std");
const art = @import("art");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");
const cyborg_drawn = @import("cyborg_drawn");
const wheel_rim = cyborg_drawn.wheel_rim;
const sawn = cyborg_drawn.sawn;
const tether = cyborg_drawn.tether;

pub const Color = kit.Color;
pub const float = kit.float;
pub const noise = kit.noise;
pub const ground = kit.ground;
/// the hub's height when the rim stands on the ground
pub const low = ground - wheel_rim.radius + 1;
pub const Look = wheel_rim.Look;
pub const flat = wheel_rim.flat;
pub const accents = wheel_rim.accents;
pub const wheel = wheel_rim.turning;
pub const Cut = sawn.Cut;
pub const fork = tether.fork;
pub const ribbon = tether.ribbon;
pub const ribbon_of = tether.ribbon_of;

/// a strip's layer as the game's drawing takes one
pub const Layer = struct {
    c: Canvas,

    pub fn put(layer: Layer, x: f64, y: f64, color: Color) void {
        layer.c.put(x, y, color);
    }

    pub fn lay(layer: Layer, c: Canvas, tone: Color, floor: f64) void {
        kit.lay(c, layer.c, tone, floor);
    }
};

pub fn edge(c: Canvas, layer: Canvas) void {
    kit.lay(c, layer, .ink, 63);
}

pub fn cable(c: Canvas, a: [2]f64, b: [2]f64, sag: f64, t: usize) void {
    tether.hung(c, a, b, sag, t, ground);
}

pub fn grind(c: Canvas, at: [2]f64, t: usize, power: f64, aim: f64, level: usize) void {
    sawn.grind(c, at, t, .{ .power = power, .aim = aim, .level = level, .floor = ground });
}

/// the grass round the hot wheel, one step up, brass coloured right under it
pub fn glow(c: Canvas, x: f64, floor: f64, r: f64) void {
    for (0..c.h) |row| for (0..c.w) |col| {
        const d = std.math.hypot(float(col) - x, (float(row) - floor) * 2.6) / r;
        if (d > 1) continue;
        const index = c.px[row * c.w + col];
        if (index != @backingInt(Color.green) and index != @backingInt(Color.lime)) continue;
        if (d < 0.4 and Canvas.keep_at(float(col), float(row), 0.5 - d * 0.6)) {
            c.set(col, row, .sand);
        } else if (Canvas.keep_at(float(col), float(row), 1.3 * (1 - d))) c.set(col, row, .lime);
    };
}

pub fn dust(c: Canvas, x: f64, floor: f64, age: usize, seed: usize, n: usize, lean: f64) void {
    const how: cyborg_drawn.flecks.Dust = .{ .n = n, .lean = lean, .floor = ground };
    cyborg_drawn.flecks.dust(c, .{ x, floor }, age, seed, how);
}

/// steam off a hot wound: a short curl that climbs, leans and thins out
pub fn wisp(c: Canvas, at: [2]f64, age: usize, seed: usize) void {
    const now = float(age);
    const long = @min(5, 1 + now * 0.7);
    var k: f64 = 0;
    while (k < long) : (k += 0.5) {
        const high = now * 1.3 + k;
        const x = at[0] + @sin(high * 0.45 + float(seed)) * (1 + high * 0.09);
        if (age > 9 and noise(@intFromFloat(k), seed) < (now - 9) / 7) continue;
        c.put(x, at[1] - high, if (age < 9) .snow else .sky);
        if (age < 11) c.put(x + 1, at[1] - high, .sky);
    }
}

pub const Stand = struct {
    lift: f64 = 0,
    flip: bool = false,
    depth: f64 = 0,
    far: bool = false,
};

/// his body, `depth` px nearer to the watcher (or behind, below zero)
pub fn figure(c: Canvas, cast: kit.Cast, pose: kit.Pose, how: Stand) void {
    form_fx.shade(c, pose.x, ground + 1 + how.depth, @max(3, 7 - how.lift * 0.12));
    copy(c, cast, pose, how, null);
}

/// an afterimage: his outline in one colour, half of the body dithered into it
pub fn ghost(c: Canvas, cast: kit.Cast, pose: kit.Pose, how: Stand, color: Color) void {
    copy(c, cast, pose, how, color);
}

fn copy(c: Canvas, cast: kit.Cast, pose: kit.Pose, how: Stand, color: ?Color) void {
    const rig = cast.rig(pose.move);
    const rows = rig.frames[pose.frame];
    const left = @round(pose.x - rig.spec.center);
    const top = @round(ground + how.depth - how.lift - rig.spec.ground);
    for (rows, 0..) |row, j| for (row, 0..) |index, i| {
        if (empty(index)) continue;
        const x = left + if (how.flip) 48 - float(i) else float(i);
        const y = top + float(j);
        if (color) |tone| {
            const rim = i == 0 or j == 0 or i + 1 == row.len or j + 1 == rows.len or
                empty(row[i - 1]) or empty(row[i + 1]) or
                empty(rows[j - 1][i]) or empty(rows[j + 1][i]);
            if (rim or Canvas.keep_at(x, y, 0.3)) c.put(x, y, tone);
        } else c.put_raw(x, y, index);
    };
}

fn empty(index: u8) bool {
    return index == 0 or index == art.Grid.hole;
}

pub fn hand_of(cast: kit.Cast, pose: kit.Pose, how: Stand) [2]f64 {
    const hand = kit.hand_of(cast, pose, .{ .flip = how.flip, .lift = how.lift });
    return .{ hand[0], hand[1] + how.depth };
}
