//! what the esoteric strips share: a crab anywhere, layers to cut up, brush strokes, chips, dust

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");

const float = form_fx.float;
const Cast = cyborg_ideas.Cast;
const Color = palette.Color;

pub const width: f64 = cyborg_ideas.width;
pub const height: f64 = Canvas.height;

pub fn index_of(color: Color) u8 {
    return @backingInt(color);
}

/// 0 to 1 over the frames `from` to `to`, held outside
pub fn part(t: usize, from: usize, to: usize) f64 {
    return @min(1, float(t -| from) / float(to - from));
}

pub fn mix(a: f64, b: f64, u: f64) f64 {
    return a + (b - a) * u;
}

pub fn mix_at(a: [2]f64, b: [2]f64, u: f64) [2]f64 {
    return .{ mix(a[0], b[0], u), mix(a[1], b[1], u) };
}

/// an empty canvas to draw a thing on before it is cut, bent or laid over
pub fn layer(cast: Cast) !Canvas {
    const c = try cast.env.canvas(9);
    @memset(c.px, index_of(.clear));
    return c;
}

pub fn lay(c: Canvas, over: Canvas) void {
    for (c.px, over.px) |*below, index| {
        if (index != index_of(.clear)) below.* = index;
    }
}

/// true where a sheet has come apart: whole cells of `size` px go one by one as `gone` runs to 1
pub fn torn(x: f64, y: f64, size: f64, gone: f64) bool {
    if (gone <= 0) return false;
    const column: usize = @intFromFloat(@floor((x + 300 + @floor(y / size)) / size));
    const row: usize = @intFromFloat(@floor((y + 300) / size));
    return form_fx.noise(column, row) < gone;
}

/// a color on the grass only: nobody standing on it is painted
pub fn turf(c: Canvas, x: f64, y: f64, color: Color) void {
    const index = c.index_at(x, y) orelse return;
    if (index == index_of(.green) or index == index_of(.lime) or index == index_of(.navy)) {
        c.put(x, y, color);
    }
}

pub const Crab = struct {
    y: f64 = form_fx.ground,
    walks: bool = false,
    hurt: ?usize = null,
    solid: ?Color = null,
    keep: f64 = 1,
    shaded: bool = true,
    flip: bool = true,
};

pub fn crab(c: Canvas, cast: Cast, t: usize, x: f64, how: Crab) !void {
    if (how.shaded) form_fx.shade(c, x, how.y + 1, 7);
    const rig = pick: {
        if (how.hurt != null) break :pick cast.crab_hurt;
        if (how.walks) break :pick cast.crab_walk;
        break :pick cast.crab_idle;
    };
    const count = rig.frames.len;
    const frame = pick: {
        if (how.hurt) |hurt| break :pick hurt;
        if (how.walks) break :pick (t / 3) % count;
        break :pick (t / 6) % 2;
    };
    try rig.put(cast.env.arena, c, frame, x, how.y, .{
        .flip = how.flip,
        .recolor = how.solid,
        .keep = how.keep,
    });
}

pub fn bend(a: [2]f64, b: [2]f64, over: [2]f64, u: f64) [2]f64 {
    const v = 1 - u;
    return .{
        v * v * a[0] + 2 * u * v * over[0] + u * u * b[0],
        v * v * a[1] + 2 * u * v * over[1] + u * u * b[1],
    };
}

pub const Chips = struct {
    count: usize = 8,
    // the middle of the fan in degrees, 0 to the right, -90 up
    way: f64 = -90,
    fan: f64 = 120,
    speed: f64 = 2.6,
    fall: f64 = 0.16,
    life: usize = 22,
    size: f64 = 3,
    floor: f64 = form_fx.ground + 3,
    seed: usize = 1,
    colors: []const Color = &.{ .snow, .sand, .orange, .rust },
};

/// torn pieces: thrown fast, slowed by the air, turning, dying down the colors, lying at the end
pub fn chips(c: Canvas, age: usize, x: f64, y: f64, how: Chips) void {
    for (0..how.count) |k| {
        const own = form_fx.noise(k + 3, how.seed);
        const other = form_fx.noise(how.seed + 5, k * 3 + 1);
        const life = float(how.life) * (0.55 + 0.45 * own);
        const old = float(age) / life;
        if (old >= 1) continue;
        const spread = (float(k) + 0.5) / float(how.count) - 0.5 + (own - 0.5) * 0.16;
        const a = std.math.degreesToRadians(how.way + how.fan * spread);
        const flown = (1 - std.math.pow(f64, 0.86, float(age))) / 0.14;
        const far = how.speed * (0.45 + 0.8 * other) * flown;
        const px = x + @cos(a) * far;
        const py = @min(how.floor, y + @sin(a) * far + how.fall * float(age * age) * 0.5);
        const rests = py >= how.floor;
        const turn = if (rests) 0 else a + float(age) * (0.3 + own * 0.5);
        const long = @max(1, how.size * (0.5 + 0.7 * other) * (1 - old * 0.6));
        const step: usize = @intFromFloat(old * float(how.colors.len));
        const shown = how.colors[@min(how.colors.len - 1, step)];
        const dx = @cos(turn);
        const dy = @sin(turn);
        const tip = [2]f64{ px + dx * long * 0.5, py + dy * long * 0.5 };
        const tail = [2]f64{ px - dx * long * 0.5, py - dy * long * 0.5 };
        c.line(tail[0], tail[1], tip[0], tip[1], &.{shown});
        if (long > 2) c.put(px - dy, py + dx, how.colors[@min(how.colors.len - 1, 1 + k % 2)]);
    }
}

/// dust pushed off a spot to both sides: lit above, dark below, holed at the end
pub fn dust(c: Canvas, age: usize, x: f64, y: f64, size: f64, colors: [3]Color) void {
    if (age > 20) return;
    const old = float(age) / 20;
    const out = 1 - std.math.pow(f64, 0.8, float(age + 1));
    for (0..6) |k| {
        const side: f64 = if (k % 2 == 0) 1 else -1;
        const rank = float(k / 2);
        const px = x + side * out * size * (3.2 - rank * 0.9);
        const py = y - rank * size * 0.35 * out - old * 2 * rank;
        const r = size * (0.62 - rank * 0.12) * (1 - old * 0.55);
        if (r < 0.7) continue;
        const keep = if (old < 0.6) 1 else 1.9 - old * 1.6;
        form_fx.ragged(c, px, py, r, 0.5, colors[2], k + age / 4, keep);
        form_fx.ragged(c, px, py - 0.8, r - 0.6, 0.4, colors[1], k + age / 4, keep);
        if (old < 0.55) c.disc(px - 0.5, py - 1.2, r * 0.45, colors[0], 1);
    }
}

/// grass laid flat away from a line through `x`: short blades leaning outward
pub fn pressed(c: Canvas, x: f64, y: f64, reach: f64, strength: f64, seed: usize) void {
    const count: usize = @intFromFloat(reach * 1.3);
    for (0..count) |k| {
        const u = form_fx.noise(k, seed) * 2 - 1;
        const v = form_fx.noise(seed + 9, k) * 2 - 1;
        if (u * u + v * v > 1 or form_fx.noise(k, k + seed) > strength) continue;
        const px = @round(x + u * reach);
        const py = @round(y + v * reach * 0.32);
        const lean: f64 = if (u > 0) 1 else -1;
        turf(c, px, py, .navy);
        turf(c, px + lean, py, .lime);
        turf(c, px + lean * 2, py - 1, .lime);
    }
}
