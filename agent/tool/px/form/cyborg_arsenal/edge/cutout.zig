//! the impact shapes: straight spikes out of one point, a foe in two tones, its plates

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");
const HitReel = @import("HitReel.zig");

const float = kit.float;

pub const ramps = [3][4]kit.Color{
    .{ .snow, .sky, .blue, .navy },
    .{ .snow, .pink, .red, .wine },
    .{ .snow, .lime, .navy, .ink },
};

pub const Spikes = struct {
    n: usize = 8,
    long: f64,
    // the longest two lie along this
    aim: f64,
    wide: f64 = 3,
    // hollow up to here, a share of each spike
    from: f64 = 0,
    seed: usize = 0,
    // on the grass: 0.5
    flat: f64 = 1,
    short: f64 = 0.42,
    // px below the foot line it may reach: what stands up ends on the grass, edge and all
    sinks: f64 = -1,
};

pub fn spikes(c: Canvas, at: [2]f64, s: Spikes, color: kit.Color) void {
    const reach = s.long + 2;
    var y = @floor(at[1] - reach * s.flat);
    while (y <= @min(kit.ground + s.sinks, at[1] + reach * s.flat)) : (y += 1) {
        var x = @floor(at[0] - reach);
        while (x <= at[0] + reach) : (x += 1) {
            if (!inside(.{ x - at[0], (y - at[1]) / s.flat }, s)) continue;
            c.put(x, y, color);
        }
    }
}

fn inside(p: [2]f64, s: Spikes) bool {
    if (s.from == 0 and std.math.hypot(p[0], p[1]) < s.wide * 1.3) return true;
    for (0..s.n) |k| {
        const main = k == 0 or k == s.n / 2;
        const wander = if (main) 0 else (form_fx.noise(k * 5 + s.seed, 3) - 0.5) * 130 / float(s.n);
        const unit = kit.polar(.{ 0, 0 }, s.aim + float(k) * 360 / float(s.n) + wander, 1);
        const longer: f64 = if (k == 0) 1 else 0.8;
        const share = if (main) longer else s.short + 0.34 * form_fx.noise(k * 3 + s.seed, 8);
        const long = s.long * share;
        const along = p[0] * unit[0] + p[1] * unit[1];
        const across = @abs(p[1] * unit[0] - p[0] * unit[1]);
        if (along < long * s.from or along > long) continue;
        const rest = 1 - along / long;
        const lead = @min(1, (along - long * s.from) / 3 + 0.35);
        if (across <= s.wide * rest * (if (s.from > 0) lead else 1) + 0.25) return true;
    }
    return false;
}

/// ink round the spikes, then the spikes
pub fn stamp(c: Canvas, at: [2]f64, s: Spikes, color: kit.Color, edge: kit.Color) void {
    var wide = s;
    wide.wide += 1.3;
    wide.long += 2;
    wide.sinks += 1;
    spikes(c, at, wide, edge);
    spikes(c, at, s, color);
}

/// the foe printed: its lines in one tone, its body in the other
pub fn print(c: Canvas, layer: Canvas, body: kit.Color, lines: kit.Color) void {
    for (layer.px, 0..) |index, i| {
        if (index == 0) continue;
        const line = index == @backingInt(kit.Color.ink) or index == @backingInt(kit.Color.snow);
        c.set(i % layer.w, i / layer.w, if (line) lines else body);
    }
}

pub const plates = [_]kit.Color{ .orange, .rust, .blue, .navy };

pub fn plate(c: Canvas, x: f64, y: f64, turn: usize, big: bool, tone: kit.Color) void {
    const shapes = [4][]const [2]f64{
        &.{ .{ -1, 0 }, .{ 0, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 1, -1 } },
        &.{ .{ 0, -1 }, .{ 0, 0 }, .{ 0, 1 }, .{ 1, 0 } },
        &.{ .{ -1, 0 }, .{ 0, 0 }, .{ 1, 0 }, .{ -1, -1 } },
        &.{ .{ 0, -1 }, .{ 0, 0 }, .{ 1, 0 }, .{ 1, 1 } },
    };
    const cells = shapes[turn % 4];
    const shown = if (big) cells else cells[0..2];
    if (big) for (shown) |cell| for ([4][2]f64{
        .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 },
    }) |side| c.put(x + cell[0] + side[0], y + cell[1] + side[1], .ink);
    for (shown) |cell| c.put(x + cell[0], y + cell[1], tone);
    if (big) c.put(x, y - @as(f64, if (turn % 2 == 0) 1 else 0), .peach);
}

pub const Scatter = struct {
    n: usize,
    aim: f64,
    fan: f64 = 50,
    speed: f64 = 3,
    rest: f64 = 14,
};

/// bits of the shell off a blow: they fly, hop once, lie and shrink
pub fn scatter(c: Canvas, at: [2]f64, age: usize, seed: usize, how: Scatter) void {
    const fall = 0.8;
    for (0..how.n) |k| {
        const side = float(k) / float(@max(1, how.n - 1)) * 2 - 1;
        const aim = how.aim + how.fan * side + 20 * (form_fx.noise(k + seed, 2) - 0.5);
        const push = kit.polar(.{ 0, 0 }, aim, how.speed * (0.6 + 0.7 * form_fx.noise(k, seed)));
        const up = 1.4 - push[1];
        const land = (up + @sqrt(@max(0, up * up + 2 * fall * (kit.ground - at[1])))) / fall;
        const now = float(age);
        const lain = now - land;
        if (lain > how.rest) continue;
        const x = at[0] + push[0] * (@min(now, land) + @min(4, @max(0, lain)) * 0.4);
        const air = if (lain < 0)
            at[1] - up * now + fall * now * now / 2
        else
            kit.ground - @max(0, 1.4 * lain - 0.35 * lain * lain);
        const turn = if (lain < 4) age / 2 + k else k;
        const big = k % 3 != 2 and lain < how.rest * 0.6;
        plate(c, x, @min(air, kit.ground), turn, big, plates[(k + seed) % plates.len]);
    }
}

pub fn age_of(bite: HitReel.Bite, t: usize) ?usize {
    return kit.since(t, bite.at);
}

/// what lies there goes to pieces: chunks drop out of it from the top, frame by frame
pub fn crumble(layer: Canvas, gone: usize) void {
    const part = float(gone + 1) / 7;
    for (0..layer.h) |y| for (0..layer.w) |x| {
        const high = std.math.clamp((kit.ground - float(y)) / 12, 0, 1);
        const cell = form_fx.noise(x / 3 + 11, (y + x / 3) / 3);
        if (cell * 0.75 + 0.25 * (1 - high) < part) layer.px[y * layer.w + x] = 0;
    };
}

pub const crumbles = 6;
