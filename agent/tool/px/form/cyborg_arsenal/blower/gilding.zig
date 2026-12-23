//! what a level adds to the glass: a gold thread and gold curls, then ruby and cut stones

const std = @import("std");
const kit = @import("../kit.zig");
const glass = @import("glass.zig");

const Color = kit.Color;
const float = kit.float;
const ground = kit.ground;
const Scene = glass.Scene;

/// the threads drawn into the glass: dark while it runs, bright once it is set
pub fn threads(level: usize, heat: f64) []const Color {
    const all: []const Color = if (heat > 0.55) &.{ .rust, .wine } else &.{ .sand, .red };
    return all[0 .. @min(level, 3) - 1];
}

/// the leaves of a burst and their edge
pub const Leaves = struct { colors: []const Color, edge: Color };

pub fn leaves(level: usize, heat: f64) Leaves {
    const runs = heat > 0.55;
    return switch (level) {
        1 => if (runs)
            .{ .colors = &glass.melt, .edge = .red }
        else
            .{ .colors = &glass.cool, .edge = .navy },
        2 => if (runs)
            .{ .colors = &.{ .snow, .sand, .sand, .sand, .orange }, .edge = .rust }
        else
            .{ .colors = &.{ .snow, .sand, .orange, .rust }, .edge = .navy },
        else => if (runs)
            .{ .colors = &.{ .snow, .sand, .red, .red }, .edge = .wine }
        else
            .{ .colors = &.{ .snow, .pink, .red, .red }, .edge = .wine },
    };
}

pub const Spray = struct {
    n: usize = 6,
    aim: f64 = -100,
    fan: f64 = 70,
    speed: f64 = 5,
    ruby: bool = false,
};

/// off a blow: drops at level 1, curls of thread at 2, a few cut stones at 3
pub fn spray(s: Scene, at: [2]f64, age: usize, seed: usize, how: Spray) void {
    switch (s.level) {
        1 => kit.sparks(s.c, at, age, seed, .{
            .n = how.n * 2,
            .aim = how.aim,
            .fan = how.fan,
            .speed = how.speed,
        }),
        2 => curls(s, at, age, seed, how),
        else => stones(s, at, age, seed, how),
    }
}

fn thrown(at: [2]f64, aim: f64, speed: f64, age: f64) [2]f64 {
    return kit.polar(at, aim, speed * 6 * (1 - std.math.pow(f64, 0.84, age)));
}

// a pulled thread rolled up like a shaving: it opens as it swings down
fn curls(s: Scene, at: [2]f64, age: usize, seed: usize, how: Spray) void {
    const now = float(age);
    for (0..how.n) |k| {
        const life = 20 + 12 * kit.noise(k + seed, 3);
        if (now >= life) continue;
        const part = (float(k) + 0.5) / float(how.n) * 2 - 1;
        const aim = how.aim + part * how.fan + 16 * (kit.noise(k + seed, 8) - 0.5);
        const p = thrown(at, aim, how.speed * (0.6 + 0.6 * kit.noise(k * 3 + seed, 5)), now + 1);
        const swing = now * 0.32 + float(k) * 1.7;
        const x = p[0] + 2.4 * @sin(swing) * @min(1, now / 8);
        const y = p[1] + 0.022 * now * now;
        if (y > ground) continue;
        // it curls up before it can lie on his hair
        const clear = @max(@abs(x - s.pose.x) - 9, ground - 25 - y) / 6;
        if (clear <= 0.2) continue;
        const left = @min(1, (life - now) / 6, clear);
        const open = 1.7 + 1.5 * @min(1, now / 14);
        const span = (5.4 - 2.2 * @min(1, now / 14)) * left;
        const turn = @sin(swing) * 0.8 + float(k) * 2.1;
        var a: f64 = 0;
        while (a < span) : (a += 0.2) {
            const r = open * (0.55 + 0.45 * a / 5.4);
            const tone: Color = if (a < span * 0.4) .orange else .sand;
            s.layer.put(@round(x + @cos(a + turn) * r), @round(y + @sin(a + turn) * r), tone);
        }
    }
    lay_behind(s, .rust, .him);
}

// out of the burst, up and away, turning end over end: down it breaks into a glint
const stone_fall = 0.85;
const stone_lasts = 15;

// a third as many as the other levels throw
fn stones(s: Scene, at: [2]f64, age: usize, seed: usize, how: Spray) void {
    if (age >= stone_lasts) return;
    const now = float(age);
    const n = (how.n + 1) / 3;
    for (0..n) |k| {
        const roll = kit.noise(k * 5 + seed, 6);
        const part = (float(k) + 0.5) / float(n) * 2 - 1;
        const aim = how.aim + part * how.fan * 0.7 + 14 * (roll - 0.5);
        const out = kit.polar(.{ 0, 0 }, aim, how.speed * (0.85 + 0.25 * roll));
        const x = at[0] + out[0] * now * 0.8;
        const y = at[1] + out[1] * now + stone_fall * now * now / 2;
        if (y > ground) {
            s.layer.put(x, ground, .snow);
            s.layer.put(x + 1, ground, .pink);
            continue;
        }
        const way: f64 = if (k % 2 == 0) 1 else -1;
        const big = (k + seed) % 2 == 0;
        const gold = !how.ruby and (k + seed / 2) % 3 == 2;
        stone(s, .{ x, y }, way * (0.5 + 0.44 * now) + float(k), if (big) 4 else 2.7, gold);
    }
    lay_behind(s, .wine, .all);
}

// cut like a jewel: a flat table, a girdle, a long point; its left side in the light
fn stone(s: Scene, at: [2]f64, turn: f64, size: f64, gold: bool) void {
    const bright: Color = if (gold) .sand else .pink;
    const dark: Color = if (gold) .orange else .red;
    const mid = [2]f64{ @round(at[0]), @round(at[1]) };
    var dy = -@ceil(size) - 1;
    while (dy <= size + 1) : (dy += 1) {
        var dx = -@ceil(size) - 1;
        while (dx <= size + 1) : (dx += 1) {
            const across = (dx * @cos(turn) + dy * @sin(turn)) / size;
            const down = (dy * @cos(turn) - dx * @sin(turn)) / size;
            if (down < -0.62 or down > 1) continue;
            const half = if (down < -0.2) 0.86 + (down + 0.2) * 0.8 else 0.86 * (1 - down) / 1.2;
            if (@abs(across) > half) continue;
            const table = down < -0.2;
            const lit: Color = if (table) .snow else bright;
            s.layer.put(mid[0] + dx, mid[1] + dy, if (across < 0.1) lit else dark);
        }
    }
}

pub const Behind = enum { him, all };

// the layer laid behind him, or behind all that stands on the grass
pub fn lay_behind(s: Scene, edge: Color, what: Behind) void {
    const layer = s.layer;
    for (0..s.c.h) |y| for (0..s.c.w) |x| {
        const i = y * s.c.w + x;
        const own = layer.px[i];
        const near = x > 0 and layer.px[i - 1] != 0 or
            x + 1 < s.c.w and layer.px[i + 1] != 0 or
            y > 0 and layer.px[i - s.c.w] != 0 or
            y + 1 < s.c.h and layer.px[i + s.c.w] != 0;
        if (own == 0 and !near) continue;
        const under = s.c.px[i];
        const grass = under == @backingInt(Color.green) or under == @backingInt(Color.lime);
        const hidden = switch (what) {
            .him => s.covers(x, y),
            .all => !grass,
        };
        if (hidden) continue;
        s.c.px[i] = if (own != 0) own else @backingInt(edge);
    };
    @memset(layer.px, 0);
}
