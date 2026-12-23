//! breath made visible: puffs, the gasp, the pull into the sleeve, the gust, the ram's waves

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const breath = @import("cyborg_drawn").breath;
const moved = @import("cyborg_drawn").punch_drawn.gale;
const Scratch = @import("cyborg_drawn").Scratch;
const kit = @import("../kit.zig");

const Color = kit.Color;
const float = kit.float;
const ground = kit.ground;

pub const air = [_]Color{ .navy, .blue, .sky, .snow };

pub const accent = moved.accent;

pub const wisp = breath.wisp;

pub fn gasp(c: Canvas, _: kit.Cast, from: [2]f64, age: usize, count: usize) !void {
    var scratch = whole(c);
    moved.gasp(c, &scratch, from, age, count, ground);
}

fn whole(c: Canvas) Scratch {
    var scratch: Scratch = undefined;
    scratch.begin(.{ 0, 0 }, .{ c.w, c.h });
    return scratch;
}

/// the air driven out of its back: a level's own debris rides on it
pub const Gust = struct { far: f64, tall: f64, level: usize, life: usize = 16 };

pub fn gust(c: Canvas, _: kit.Cast, from: [2]f64, age: usize, how: Gust) !void {
    var scratch = whole(c);
    moved.gust(c, &scratch, from, age, .{
        .far = how.far,
        .tall = how.tall,
        .level = how.level,
        .life = how.life,
        .floor = ground,
    });
}

pub const Motes = struct { aim: f64, fan: f64 = 50, n: usize = 6, speed: f64 = 5 };

pub fn motes(c: Canvas, at: [2]f64, age: usize, level: usize, how: Motes) void {
    moved.motes(c, at, age, level, .{
        .aim = how.aim,
        .fan = how.fan,
        .n = how.n,
        .speed = how.speed,
        .floor = ground,
    });
}

pub const Stream = struct {
    t: usize,
    // 0 it starts, 1 the last of it is in
    u: f64,
    n: usize,
    arch: f64,
};

/// breath pulled out of a mouth into the palm: threads that swell, run and wind about each other
pub fn stream(c: Canvas, cast: kit.Cast, from: [2]f64, to: [2]f64, how: Stream) !void {
    const layer = try kit.fresh(cast);
    const time = float(how.t);
    const via = [2]f64{ from[0] * 0.6 + to[0] * 0.4, @min(from[1], to[1]) - how.arch };
    // it reaches him in three frames, and at the end its tail runs in
    const front = @min(1, how.u * 5 + 0.3);
    const tail = @max(0, how.u - 0.7) * 3.2;
    for (0..how.n) |k| {
        const turn = float(k) * std.math.tau / float(how.n);
        const wound: f64 = if (how.n == 1) 1 else 3.6;
        var d = tail;
        while (d <= front) : (d += 0.01) {
            const p = wind(from, via, to, d, wound, time, turn);
            const wide = 3 - 1.6 * d;
            kit.bar(layer, .{ p[0], p[1] + 1 }, p, wide, wide, &.{ .snow, .sky });
        }
        // the swells of it run down into the palm and thin out there
        for (0..4) |n| {
            const run = @mod(time * 0.085 + float(n) * 0.25 + float(k) * 0.12, 1);
            if (run < tail or run > front) continue;
            const p = wind(from, via, to, run, wound, time, turn);
            const r = 1.1 + 2.7 * @sin(std.math.pi * @min(1, 0.25 + run * 0.75));
            layer.disc(p[0], p[1] + 1, r, .sky, 1);
            layer.disc(p[0] - 0.7, p[1] - 0.4, r * 0.75, .snow, 1);
            const curl = kit.polar(p, time * 40 + 90 * float(n), r * 0.5);
            layer.put(curl[0], curl[1], .blue);
            layer.put(curl[0] + 1, curl[1], .blue);
        }
    }
    kit.lay(c, layer, .navy, ground + 2);
    // the air round the palm is drawn in with it
    for (0..5) |n| {
        const aim = -64 + 32 * float(n);
        const near = 11 - 1.5 * @mod(time + float(n) * 2.3, 6);
        const a = kit.polar(to, aim, near + 1);
        const b = kit.polar(to, aim, near + 4);
        c.line(a[0], a[1], b[0], b[1], &.{ .snow, .sky });
    }
}

fn wind(
    from: [2]f64,
    via: [2]f64,
    to: [2]f64,
    d: f64,
    wide: f64,
    time: f64,
    turn: f64,
) [2]f64 {
    const p = kit.bend(from, via, to, d);
    return .{ p[0], p[1] + wide * @sin(std.math.pi * d) * @sin(d * 6 - time * 0.55 + turn) };
}

pub fn splash(
    c: Canvas,
    _: kit.Cast,
    at: [2]f64,
    age: usize,
    size: f64,
    ramp: []const Color,
) !void {
    var scratch = whole(c);
    moved.splash(c, &scratch, at, age, size, ramp, ground);
}

/// the grass pressed flat under the way of the air
pub fn furrow(c: Canvas, x: f64, age: usize, long: f64, wide: f64) void {
    if (age > 28) return;
    const run = long * ease.out(.cubic, @min(1, float(age + 1) / 8));
    const worn = @max(0, float(age) / 28 - 0.45) * 1.9;
    var d: f64 = 0;
    while (d < run) : (d += 1) {
        const column: usize = @intFromFloat(d);
        for ([_]f64{ -1, 1 }) |side| {
            if (kit.noise(column / 3, 7) < worn) continue;
            const y = ground + 1 + side * (1 + d / long * wide);
            c.put(x + d, y, if (column % 7 < 4) .rust else .wine);
            if (column % 5 == 0) c.put(x + d + 1, y + side, .lime);
        }
    }
}
