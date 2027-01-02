//! Plumb's stone and all that hangs on it, px for px as the picked scenes draw them

// each rule puts its px round its own middle, y down, the last one put on a px wins; numbers and
// letters: agent/workfiles/art/alien/plumb.py, held against them by test_plumb_pen.zig
const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../base/number.zig");

const Color = palette.Color;
const soft = number.soft_noise_at;
const half_even = number.half_even;
const neighbours = [4][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };
const degree = std.math.pi / 180.0;

/// px from the stone's middle to its end
pub const radius = [3]f64{ 7, 9, 12 };
/// slivers it holds at most
pub const most_slivers = [3]u8{ 3, 4, 5 };

// --- the stone

const half = 36;
const wide = 2 * half + 1;
const Grid = [wide][wide]Color;

/// `angle` in degrees, 90: it hangs down; `gap` how far its shells stand open; `squash` over 1:
/// wider than high; `lights`: it takes something in
pub const Stone = struct {
    angle: f64,
    clock: u32,
    gap: f64,
    squash: f64 = 1,
    lights: bool = false,
};

pub fn stone(pen: anytype, level: u2, now: Stone) void {
    // filled as far as `reach`, nothing of it past that
    var grid: Grid = undefined;
    const most: i32 = @intFromFloat(radius[level - 1] + 9 +
        half_even(@max(0, now.gap - 6) * 1.3));
    const reach = @min(most, half - 1);
    switch (level) {
        0 => unreachable,
        1, 2 => turned(&grid, level == 1, reach, now),
        3 => mass(&grid, reach, now),
    }
    var y = -reach - 1;
    while (y <= reach + 1) : (y += 1) {
        var x = -reach - 1;
        while (x <= reach + 1) : (x += 1) {
            var own = filled(&grid, reach, x, y);
            if (own == .clear) {
                var lined = false;
                for (neighbours) |by| {
                    lined = lined or is_lined(filled(&grid, reach, x + by[0], y + by[1]));
                }
                if (!lined) continue;
                own = .ink;
            }
            pen.put(float(x), float(y), if (now.lights) lit_up(own) else own);
        }
    }
}

fn filled(grid: *const Grid, reach: i32, x: i32, y: i32) Color {
    if (@max(@abs(x), @abs(y)) > reach) return .clear;
    return grid[@intCast(y + half)][@intCast(x + half)];
}

// what is black itself needs no line round it
fn is_lined(color: Color) bool {
    return color != .clear and color != .ink;
}

fn lit_up(color: Color) Color {
    return switch (color) {
        .wine => .rust,
        .rust => .sand,
        .ink => .ink,
        .navy => .sky,
        .purple => .pink,
        .pink => .peach,
        .clear, .red, .green, .orange, .lime, .sand, .blue, .sky, .peach, .snow => .snow,
    };
}

// the two that turn with the way they hang: `u` along, `v` across
fn turned(grid: *Grid, is_bob: bool, reach: i32, now: Stone) void {
    const along = trig.cos(now.angle * degree);
    const across = trig.sin(now.angle * degree);
    const lit: f64 = if (across * 0.6 - along * 0.8 > 0) 1 else -1;
    var y = -reach;
    while (y <= reach) : (y += 1) {
        var x = -reach;
        while (x <= reach) : (x += 1) {
            const px = float(x) / now.squash;
            const py = float(y) * now.squash;
            const u = px * along + py * across;
            const v = -px * across + py * along;
            const own = if (is_bob) bob(u, v, lit) else split(u, v, lit, now.gap);
            grid[@intCast(y + half)][@intCast(x + half)] = own;
        }
    }
}

fn half_width(comptime outline: []const [2]f64, along: f64) ?f64 {
    if (along < outline[0][0]) return null;
    inline for (outline[0 .. outline.len - 1], outline[1..]) |from, to| {
        if (along <= to[0]) {
            const share = (along - from[0]) / @max(0.01, to[0] - from[0]);
            return from[1] + (to[1] - from[1]) * share;
        }
    }
    return null;
}

fn bob(u: f64, v: f64, lit: f64) Color {
    const out = half_width(&.{
        .{ -7, 1.4 },   .{ -5.2, 1.4 }, .{ -5, 2.6 }, .{ -3.6, 2.6 }, .{ -3.4, 4.2 },
        .{ -1.5, 4.9 }, .{ 0.5, 4.5 },  .{ 4, 2.3 },  .{ 7.2, 0.4 },
    }, u) orelse return .clear;
    if (@abs(v) > out + 0.2) return .clear;
    const side = v / @max(0.6, out) * lit;
    if (u > 4.2) {
        if (side > 0.1) return .snow;
        return if (side > -0.5) .sky else .navy;
    }
    if (u > -3.6 and u < -2.7) return if (side < 0.3) .wine else .rust;
    if (u > 1.4 and u < 2.2) return if (side > 0) .rust else .wine;
    if (side > 0.3 and side < 0.75 and u > -2.4 and u < -0.4) return .snow;
    if (side > -0.05) return .sand;
    return if (side > -0.62) .rust else .wine;
}

fn split(u: f64, v: f64, lit: f64, gap: f64) Color {
    const teeth = u + 11 - 7.4 * @floor((u + 11) / 7.4);
    const seam = (if (teeth < 3.7) teeth else 7.4 - teeth) * 0.8 - 1.5;
    const side: f64 = if (v > seam) 1 else -1;
    const open = gap * (1.5 - @abs(u) * 0.07);
    const off = @abs(v - seam);
    const along = u + side * gap * 0.7;
    if (along >= 11.4) return .clear;
    const plain = half_width(&.{
        .{ -10.4, 2.2 }, .{ -6.4, 5.6 }, .{ -1.2, 7 }, .{ 4.6, 5 }, .{ 11.4, 0.8 },
    }, along) orelse return .clear;
    const out = plain + open / 2;
    if (@abs(v) > out) return .clear;
    if (off < open / 2) return if (off < open / 2 - 0.9) .snow else .sky;
    if (off < open / 2 + 0.7) return .ink;
    const from_edge = out - @abs(v);
    if (v / out * lit > 0) {
        if (from_edge < 1.1 and along > -6.4 and along < -1) return .sand;
        return if (from_edge < 2.2 or along < -6.4) .rust else .wine;
    }
    if (from_edge < 1.2 and along > -1) return .navy;
    return if (along < -4) .wine else .ink;
}

const Polar = struct { far: f32, angle: f32, light: f32 };
// how far each px is, its angle in degrees, whether it looks up to the light
const polar: [wide][wide]Polar = blk: {
    @setEvalBranchQuota(40_000_000);
    var out: [wide][wide]Polar = undefined;
    for (&out, 0..) |*row, y| for (row, 0..) |*px, x| {
        px.* = polar_of(float(x) - half, float(y) - half);
    };
    break :blk out;
};

fn polar_of(x: f64, y: f64) Polar {
    const far = @sqrt(x * x + y * y);
    return .{
        .far = @floatCast(far),
        .angle = @floatCast(trig.atan2(y, x) / degree),
        .light = @floatCast(-(x * 0.62 + y * 0.78) / @max(1, far)),
    };
}

const Shell = struct { from: f64, wide: f64, near: f64, far: f64 };
const shells = [4]Shell{
    .{ .from = 5, .wide = 38, .near = 9.4, .far = 13 },
    .{ .from = 100, .wide = 30, .near = 9.6, .far = 12.6 },
    .{ .from = 178, .wide = 26, .near = 9.2, .far = 13.4 },
    .{ .from = 262, .wide = 34, .near = 9.6, .far = 12.4 },
};

fn mass(grid: *Grid, reach: i32, now: Stone) void {
    const out = (now.gap - 1.6) * 1.2;
    const spun = of_round(float(now.clock) * 2.2);
    const from: usize = @intCast(half - reach);
    for (from..wide - from) |row| for (from..wide - from) |column| {
        const own = if (now.squash == 1) polar[row][column] else polar_of(
            (float(column) - half) / now.squash,
            (float(row) - half) * now.squash,
        );
        grid[row][column] = mass_px(own, out, spun, float(now.clock));
    };
}

fn of_round(angle: f64) f64 {
    return angle - 360 * @floor(angle / 360);
}

fn mass_px(own: Polar, out: f64, spun: f64, clock: f64) Color {
    const far: f64 = own.far;
    const light: f64 = own.light;
    if (far >= 9.2 + out - 0.01 and far <= 13.4 + out) for (&shells, 0..) |*shell, nth| {
        if (far < shell.near + out) continue;
        const off = @abs(of_round(own.angle - shell.from - spun + 180) - 180);
        if (off >= shell.wide) continue;
        const edge = shell.wide - 12 * number.noise(round(far), @intCast(nth), 3);
        const share = off / shell.wide;
        if (off >= edge or far > shell.far + out - 1.8 * share * share * share) continue;
        const up = (far - shell.near - out) / (shell.far - shell.near);
        if (up < 0.22) return if (light < 0.2) .peach else .pink;
        if (light > 0.8 and up > 0.55) return .snow;
        if (light > 0.45 and up > 0.35) return .sky;
        return if (light > -0.25) .blue else .navy;
    };
    if (far >= 7.8) return .clear;
    if (far > 6 and light < -0.35 + 0.1 * trig.sin(clock * 0.13)) {
        return if (far > 6.9) .peach else .pink;
    }
    if (far > 5.2 and light < -0.5) return .purple;
    return if (far > 5 and far < 6.2 and light > 0.75) .navy else .ink;
}

/// each weight is a black sliver on its way round, `far` px off; an empty place is one not taken
pub fn slivers(pen: anytype, level: u2, clock: u32, count: u8, most: u8, far: f64) void {
    const edge: Color = ([_]Color{ .sand, .snow, .peach })[level - 1];
    const long = 10 / far;
    for (0..count) |nth| {
        const first = float(clock) * 0.075 + float(nth) * std.math.tau / float(@max(3, most));
        for (0..22) |step| {
            const share = float(step) / 21;
            const angle = first - share * long;
            const thick = 3.3 * trig.sin(@min(1, share * 1.5 + 0.1) * std.math.pi * 0.5) *
                (1 - @max(0, share - 0.55) * 1.7);
            const rows: i32 = round(thick * 2);
            const x = trig.cos(angle);
            const y = trig.sin(angle);
            var v: i32 = 0;
            while (v <= rows) : (v += 1) {
                const off = far - thick / 2 + float(v) / 2;
                const shines = v >= rows - 1 and share > 0.12 and share < 0.4;
                pen.put(half_even(x * off), half_even(y * off), if (shines) edge else .ink);
            }
        }
    }
}

/// px from the stone's middle the slivers go round at
pub fn sliver_far(level: u2, gap: f64) f64 {
    const off: f64 = if (level < 3) 4 else 5.5;
    return radius[level - 1] + off + @max(0, gap - 5) * 0.9;
}

const chips = [3][]const struct { i32, i32, Color }{
    &.{
        .{ 0, 0, .sky },  .{ 1, 0, .blue }, .{ 2, 0, .blue }, .{ 1, 1, .navy }, .{ 2, 1, .navy },
        .{ 3, 1, .navy },
    },
    &.{ .{ 0, 0, .sky }, .{ 0, 1, .blue }, .{ 1, 1, .navy }, .{ 0, 2, .navy } },
    &.{ .{ 0, 0, .rust }, .{ 1, 0, .wine }, .{ 1, 1, .wine } },
};
pub const Moon = struct { at: [2]f64, before: bool };

/// crumb `nth` of the three that go round the third stone as it holds nothing
pub fn moon_at(nth: usize, clock: u32) Moon {
    const ways = [3][2]f64{ .{ 17, 0.05 }, .{ 19, -0.035 }, .{ 16, 0.07 } };
    const far, const pace = ways[nth];
    const angle = float(clock) * pace + float(nth) * 2.2;
    const down = trig.sin(angle);
    return .{ .at = .{ trig.cos(angle) * far, -down * far * 0.45 }, .before = down <= 0 };
}

pub fn chip(pen: anytype, nth: usize) void {
    for (chips[nth]) |px| for (neighbours) |by| {
        pen.put(float(px[0] + by[0]), float(px[1] + by[1]), .ink);
    };
    for (chips[nth]) |px| pen.put(float(px[0]), float(px[1]), px[2]);
}

/// what runs from his hand at 0, 0 to the stone at `to`, `sag` px slack
pub fn cord(pen: anytype, level: u2, to: [2]f64, sag: f64, clock: u32) void {
    const long = trig.hypot(to[0], to[1]);
    const steps: u32 = @max(1, @as(u32, @intCast(round(long))));
    const slack = sag * 4 * @min(1, long / 14);
    const passes: [2]bool = .{ true, false };
    for (passes) |under| for (0..steps + 1) |nth| {
        const share = float(nth) / float(steps);
        const x = half_even(to[0] * share);
        const y = half_even(to[1] * share + slack * share * (1 - share));
        switch (level) {
            0 => unreachable,
            1, 2 => if (under) {
                for (neighbours) |by| pen.put(x + float(by[0]), y + float(by[1]), .ink);
            } else pen.put(x, y, strand(level, nth, clock)),
            3 => if (nth % 5 < 3) {
                if (under) continue;
                for ([_]f64{ 0, 1 }) |a| for ([_]f64{ 0, 1 }) |b| pen.put(x + a, y + b, .ink);
                pen.put(x, y, .navy);
            } else if (under) pen.put(x, y, .pink),
        }
    };
}

fn strand(level: u2, nth: usize, clock: u32) Color {
    if (level == 1) return if (nth % 3 != 0) .rust else .wine;
    const at = @mod(@as(i32, @intCast(nth)) - @as(i32, @intCast(clock / 2 % 7)), 7);
    return if (at < 5) .snow else .sky;
}

// --- what flies

/// a smooth way through places, a point every half px
fn Way(comptime most: usize) type {
    return struct {
        points: [most][2]f64,
        count: usize,

        fn of(way: *@This(), places: []const [2]f64) void {
            way.count = 0;
            const last = places.len - 1;
            for (0..last) |nth| {
                const a = places[nth -| 1];
                const b = places[nth];
                const c = places[nth + 1];
                const d = places[@min(last, nth + 2)];
                const far = trig.hypot(b[0] - c[0], b[1] - c[1]);
                const steps: usize = @intFromFloat(@max(2, half_even(far * 2)));
                for (0..steps) |step| {
                    const t = float(step) / float(steps);
                    way.add(.{ bent(a[0], b[0], c[0], d[0], t), bent(a[1], b[1], c[1], d[1], t) });
                }
            }
            way.add(places[last]);
        }

        fn add(way: *@This(), point: [2]f64) void {
            if (way.count == most) return;
            way.points[way.count] = point;
            way.count += 1;
        }
    };
}

fn bent(a: f64, b: f64, c: f64, d: f64, t: f64) f64 {
    return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t +
        (3 * b - a - 3 * c + d) * t * t * t);
}

const most_way = 420;

/// the air behind the stone: `places` its last ones round where it is now, oldest first
pub fn smear(pen: anytype, level: u2, places: []const [2]f64) void {
    if (places.len < 2) return;
    const first = places[0];
    const last = places[places.len - 1];
    if (trig.hypot(last[0] - first[0], last[1] - first[1]) < 4) return;
    var way: Way(most_way) = undefined;
    way.of(places);
    const points = way.points[0..way.count];
    const broad = ([_]f64{ 3.8, 6, 8.6 })[level - 1];
    // the line round its near end lies under all of it
    for ([_]bool{ true, false }) |under| for (points, 0..) |point, nth| {
        const share = float(nth + 1) / float(points.len);
        if (under and share <= 0.62) continue;
        const a = points[nth -| 1];
        const b = points[@min(points.len - 1, nth + 1)];
        const gone = trig.hypot(a[0] - b[0], a[1] - b[1]);
        const long = if (gone == 0) 1 else gone;
        const aside = [2]f64{ -(b[1] - a[1]) / long, (b[0] - a[0]) / long };
        const out = broad * share * number.power(0.15, share);
        var off = -out;
        while (off <= out) : (off += 0.5) {
            const x = half_even(point[0] + aside[0] * off);
            const y = half_even(point[1] + aside[1] * off);
            const edge = @abs(off) / out;
            if (y > 3) continue;
            if (soft(float(nth) * 0.3, off * 1.7 + 40.85, 4) > 0.22 + share * 0.85) continue;
            if (edge > 0.55 and soft(x, y, 4) > 0.2 + share * 0.8) continue;
            const own = smeared(level, edge, share);
            if (!under) {
                pen.put(x, y, own);
            } else if (own != .ink) {
                for (neighbours) |by| pen.put(x + float(by[0]), y + float(by[1]), .ink);
            }
        }
    };
}

fn smeared(level: u2, edge: f64, share: f64) Color {
    switch (level) {
        0 => unreachable,
        1 => {
            if (edge < 0.35 and share > 0.5) return .snow;
            return if (edge < 0.7) .sand else .rust;
        },
        2 => {
            if (edge < 0.2) return .snow;
            if (edge < 0.34) return .sky;
            return if (edge < 0.7 and share > 0.45) .rust else .wine;
        },
        3 => {
            if (edge > 0.82) return .pink;
            if (edge > 0.5 and edge < 0.6 and share > 0.5) return .peach;
            return if (share > 0.35) .ink else .purple;
        },
    }
}

/// the torn air behind a foe that falls by `goes` px a frame, its body `high` px round its middle,
/// `up` px over the ground at 0, 0
pub fn wake(pen: anytype, level: u2, goes: [2]f64, high: f64, up: f64, clock: u32, seed: f64) void {
    const speed = trig.hypot(goes[0], goes[1]);
    if (speed < 2.4) return;
    const long = @min(27, speed * 4.2);
    const way = [2]f64{ goes[0] / speed, goes[1] / speed };
    const lifted = half_even(up);
    for (0..@intFromFloat(half_even(long * 2))) |nth| {
        const back = float(nth) / 2;
        const share = float(nth) / long / 2;
        const out = high * 0.72 * number.power(0.7, 1 - share);
        var off = -out;
        while (off <= out) : (off += 0.5) {
            const x = half_even(-way[0] * back - way[1] * off);
            const y = half_even(-way[1] * back + way[0] * off);
            if (y > up + 2) continue;
            const grain = soft(off * 1.9 + 30.95, float(nth) * 0.22 - float(clock) * 0.8 +
                seed, 6);
            if (grain < 0.22 + share * 0.62) continue;
            pen.put(x, y - lifted, torn(level, @abs(off) / @max(0.1, out), share));
        }
    }
}

fn torn(level: u2, edge: f64, share: f64) Color {
    switch (level) {
        0 => unreachable,
        1 => {
            if (edge < 0.3 and share < 0.4) return .snow;
            return if (share < 0.55) .sand else .rust;
        },
        2 => return if (edge < 0.45 and share < 0.5) .snow else .sky,
        3 => {
            if (edge < 0.62 and share < 0.7) return .ink;
            return if (share < 0.6 or edge < 0.5) .purple else .pink;
        },
    }
}

/// ticks a foe's shadow takes into the stone, two a frame, and the one its sliver is there at
pub const steal_frames = 13;
pub const stolen_at = 10;

/// frame `frame` of it: from the foe's feet at 0, 0 up into the stone at `to`
pub fn steal(pen: anytype, level: u2, to: [2]f64, frame: u32) void {
    const now = float(frame);
    const until = @min(1, (now + 1) / 8);
    const from = number.power(1.3, @max(0, (now - 4) / 9));
    const side: f64 = if (to[0] >= 0) 1 else -1;
    const up = -to[1];
    var way: Way(most_way) = undefined;
    way.of(&.{
        .{ -side * 7, 0 }, .{ -side, -1 }, .{ to[0] * 0.45, -@min(3, up * 0.2) }, to,
    });
    const count = float(way.count);
    const first: usize = @intFromFloat(half_even(from * count));
    const last: usize = @min(way.count, @as(usize, @intFromFloat(half_even(until * count))));
    const rim = ([_]Color{ .rust, .sky, .pink })[level - 1];
    for (first..@max(first, last)) |nth| {
        const x, const y = way.points[nth];
        const gone = float(nth) / count;
        const share = (gone - from) / @max(0.05, until - from);
        const body = @min(1, share * 0.85 + 0.12);
        const out = 4.4 * number.power(0.6, trig.sin(body * std.math.pi)) * (1 - 0.4 * gone);
        const flat: f64 = if (y > -2) 0.45 else 1;
        var off: f64 = -4;
        while (off <= 4) : (off += 1) {
            if (@abs(off) > out) continue;
            const grain = soft(half_even(x) + off, half_even(y) + now, 5);
            if (grain <= 0.3 * (1 - share)) continue;
            const edge = @abs(off);
            const core: Color = if (edge < out * 0.45) .ink else .navy;
            const own = if (edge < @max(out * 0.45, out - 1)) core else rim;
            pen.put(half_even(x), half_even(y + off * flat), own);
        }
    }
}

// --- where down is

/// the air that runs into the stone as he draws them in, `far` px wide, `grown` 0 to 1.2
pub fn spiral(pen: anytype, level: u2, far: f64, grown: f64, clock: u32) void {
    const broad = ([_]f64{ 0.9, 1.5, 3 })[level - 1];
    const tones = ([_][2]Color{
        .{ .sand, .rust },
        .{ .snow, .sky },
        .{ .ink, .purple },
    })[level - 1];
    for (0..4 + 2 * @as(usize, level)) |nth| {
        const turned_in = float(clock) * 0.04 + float(nth) * 0.618;
        const share = turned_in - @floor(turned_in);
        const inner = far * (1.3 - 0.8 * share);
        const first = float(nth) * 2.4 + share * 3.4;
        const steps = half_even(26 * grown * trig.sin(share * std.math.pi));
        if (steps <= 0) continue;
        for (0..@intFromFloat(steps)) |step| {
            const along = float(step) / @max(1, steps - 1);
            const out = inner + float(step) * 0.32;
            const angle = first - float(step) / inner;
            const swell = @max(0, trig.sin(@min(1, along) * std.math.pi));
            const thick = broad * number.power(0.7, swell);
            const x = trig.cos(angle);
            const y = trig.sin(angle) * 0.85;
            for (0..@intCast(round(thick * 2) + 1)) |v| {
                const off = out + float(v) / 2 - thick / 2;
                const tone = if (float(v) < thick * 1.2) tones[0] else tones[1];
                const own = if (level == 3 and v == 0) .pink else tone;
                pen.put(half_even(x * off), half_even(y * off), own);
            }
        }
    }
}

/// the grass under it bows to it, the flatter the more it holds (`load` 0 to 1); `across` its
/// place in the world, px
pub fn grass(pen: anytype, level: u2, across: f64, load: f64, clock: u32) void {
    const blades: u32 = ([_]u32{ 5, 9, 16 })[level - 1] + @as(u32, @intCast(round(load * 8)));
    const far = ([_]f64{ 10, 15, 23 })[level - 1] * (1 + 0.3 * load);
    var place: u32 = 0;
    for (0..blades) |nth| {
        const angle = float(nth) * 2.399 + half_even(across / 40);
        const off = far * (0.45 + 0.55 * float(place) / float(blades));
        place += 7;
        while (place >= blades) place -= blades;
        const way = [2]f64{ trig.cos(angle), trig.sin(angle) };
        const long = 2 + float(level) * 0.9 + 2 * load +
            trig.sin(float(clock) * 0.1 + float(nth));
        var step: f64 = 0;
        while (step < half_even(long)) : (step += 1) {
            const x = half_even(way[0] * off - way[0] * step);
            const y = half_even(way[1] * off * 0.38 - way[1] * step * 0.5);
            pen.put(x, y, if (step > 0 or level < 3) .green else .navy);
        }
    }
}

const seeds = @import("plumb_seeds.zig").seeds;
/// px of meadow they fill, one beside the other they cover all of it
pub const field = [2]f64{ 168, 68 };

/// the grass says where down is: short strokes toward `to` within `far`, 0: along the way `to`;
/// `share` 0 to 1 how much of them is there
pub fn strokes(pen: anytype, level: u2, share: f64, clock: f64, to: [2]f64, far: f64) void {
    const tip = ([_]Color{ .sand, .snow, .purple })[level - 1];
    for (seeds, 0..) |seed, nth| {
        const begun = clock * seed[3] + seed[2];
        const at = begun - @floor(begun);
        var way = to;
        if (far > 0) {
            const over = [2]f64{ to[0] - seed[0], (to[1] - seed[1]) * 2.2 };
            const off = trig.hypot(over[0], over[1]);
            if (off > far or off < 12) continue;
            way = .{ over[0] / off, over[1] / off * 0.5 };
        }
        const gone = (at - 0.5) * 13 * seed[3];
        const x = seed[0] + way[0] * gone;
        const y = seed[1] + way[1] * gone;
        const long = 7 * trig.sin(at * std.math.pi) * share * seed[3];
        const shines = nth % 4 == 0 and long > 4;
        var step: f64 = 0;
        while (step < half_even(long)) : (step += 1) {
            const own: Color = if (step == 0 and shines) tip else .green;
            pen.put(half_even(x - way[0] * step), half_even(y - way[1] * step), own);
        }
    }
}

// --- what holds him together

/// a splinter of him `long` px, `broad` at its root, pointing at `angle`; `part` of a px its
/// middle lies past 0, 0
pub fn needle(pen: anytype, angle: f64, long: f64, broad: f64, part: [2]f64) void {
    const along = trig.cos(angle * degree);
    const down = -trig.sin(angle * degree);
    const lit = along - down * 0.6 > 0;
    const side: [2]f64 = if (lit) .{ -down, along } else .{ down, -along };
    const reach: i32 = @as(i32, @intFromFloat(@ceil(long / 2))) + 3;
    for ([_]bool{ true, false }) |under| {
        var j = -reach;
        while (j <= reach) : (j += 1) {
            var i = -reach;
            while (i <= reach) : (i += 1) {
                const dx = float(i) - part[0];
                const dy = float(j) - part[1];
                const own = needle_px(.{
                    dx * along + dy * down + long / 2,
                    dx * side[0] + dy * side[1],
                }, long, broad) orelse continue;
                if (!under) {
                    pen.put(float(i), float(j), own);
                } else for (neighbours) |by| {
                    pen.put(float(i + by[0]), float(j + by[1]), .ink);
                }
            }
        }
    }
}

fn needle_px(at: [2]f64, long: f64, broad: f64) ?Color {
    const along, const off = at;
    const share = @max(0, along / long);
    const edge = off + broad * 0.34 * share;
    const out = broad / 2 * (1 - share);
    const start = (off + broad / 2) * 0.75 - 0.3;
    if (along < start or along > long or @abs(edge) > @max(out + 0.1, 0.52)) return null;
    if (along < start + 1 and @abs(edge) < out * 0.5) return .wine;
    if (along < start + 0.9) return .rust;
    if (edge < -out * 0.3 or share > 0.84) return .snow;
    return if (edge > out * 0.38) .rust else .sand;
}

/// one arc of grit across a splinter, its half behind or before it
pub fn ring(pen: anytype, angle: f64, long: f64, spun: f64, way: f64, front: bool) void {
    const along = trig.cos(angle * degree);
    const down = -trig.sin(angle * degree);
    const far = 4.6 + long * 0.16;
    var step: f64 = 0;
    while (step < 200) : (step += 5) {
        const at = (spun - step * way) * degree;
        const deep = trig.sin(at);
        if ((deep > 0) != front) continue;
        const across = far * trig.cos(at);
        const off = far * 0.4 * deep;
        const near: Color = if (step < 40) .peach else .pink;
        const far_end: Color = if (front or step < 90) .purple else .wine;
        const own = if (front and step < 110) near else far_end;
        const x = half_even(along * off - down * across);
        pen.put(x, half_even(down * off + along * across), own);
    }
}

/// the violet light between two of his pieces
pub fn glow(pen: anytype, a: [2]f64, b: [2]f64, out: i32, clock: u32) void {
    const steps: usize = @intFromFloat(half_even(@max(1, trig.hypot(a[0] - b[0], a[1] - b[1])) *
        2));
    const long = @max(1, trig.hypot(a[0] - b[0], a[1] - b[1])) * 2;
    const now = float(clock);
    for (0..steps + 1) |nth| {
        const share = float(nth) / long;
        const x = a[0] + (b[0] - a[0]) * share;
        const y = a[1] + (b[1] - a[1]) * share;
        const sways = trig.sin(y + now * 0.3) * 0.6;
        var off = -out;
        while (off <= out) : (off += 1) {
            const edge = @abs(float(off));
            const grain = soft(x * 1.3 + float(off) * 2 + now * 0.37, y * 1.9 - now * 0.23, 6);
            if (grain < 0.34 + 0.13 * edge) continue;
            const core: Color = if (edge < 1) .peach else .pink;
            const own = if (edge < 2) core else .purple;
            pen.put(half_even(x + float(off) + sways), half_even(y), own);
        }
    }
}

/// the thread in the gap of a stretched arm
pub fn tie(pen: anytype, a: [2]f64, b: [2]f64, clock: u32) void {
    const steps: u32 = @intFromFloat(@max(1, half_even(trig.hypot(b[0] - a[0], b[1] - a[1]))));
    for (0..steps + 1) |nth| {
        const share = float(nth) / float(steps);
        const sways = trig.sin(float(nth) * 1.7 + float(clock) * 0.5) * 0.8;
        const own: Color = if ((nth + clock / 2) % 3 == 2) .pink else .peach;
        pen.put(
            half_even(a[0] + (b[0] - a[0]) * share),
            half_even(a[1] + (b[1] - a[1]) * share + sways),
            own,
        );
    }
}

/// what is seen of a splinter too fast for the eye: its last places round where it is now
pub fn streak(pen: anytype, places: *const [4][2]f64, seed: u32) void {
    var way: Way(most_way) = undefined;
    way.of(places);
    if (way.count <= 3) return;
    for (way.points[0 .. way.count - 3], 0..) |point, nth| {
        const share = float(nth) / float(way.count);
        const out = 0.3 + 1.5 * share;
        for ([_]f64{ -1, 0, 1 }) |side| {
            const x = half_even(point[0]);
            const y = half_even(point[1] + side * out);
            if (soft(x, y, seed) >= share * 1.7) continue;
            const metal: Color = if (share > 0.72 and side < 1) .sand else .rust;
            const own = if (share > 0.4) metal else .purple;
            pen.put(x, y, own);
        }
    }
}

fn round(value: f64) i32 {
    return @intFromFloat(half_even(value));
}

fn float(whole: anytype) f64 {
    return @floatFromInt(whole);
}
