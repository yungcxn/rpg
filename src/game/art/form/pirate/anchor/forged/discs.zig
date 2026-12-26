//! the anchor as a body in space, once a level: every stroke of it as discs, worked out at comptime

const std = @import("std");
const palette = @import("palette");
const Color = palette.Color;

pub const Disc = struct {
    /// px along the shank from the ring, out along the arms, across both
    at: [3]f64,
    radius: f64,
    tones: [4]Color,
    // the way its stroke runs, its light comes from that; or `light` as it stands on the screen
    way: [3]f64 = @splat(0),
    light: ?[2]f64 = null,
    // what of it lies nearer covers the rest: by this place, and how much more than that
    nearer: [3]f64,
    lead: f64,
    // how much of its height counts in that
    tall: f64 = 0,
    // the wooden beam: it lies across, but upright where the arms lie flat
    beam: bool = false,
};

const Measures = struct { long: f64, arm: f64, stock: f64 };
/// px of the shank, of an arm, of the stock to each side, by level - 1
pub const measures = [3]Measures{
    .{ .long = 20, .arm = 9, .stock = 7 },
    .{ .long = 25, .arm = 13, .stock = 10 },
    .{ .long = 31, .arm = 14.5, .stock = 9 },
};

pub const of = [3][]const Disc{ &built(1), &built(2), &built(3) };
pub const most = @max(of[0].len, of[1].len, of[2].len);

const irons = [3][4]Color{
    .{ .orange, .rust, .rust, .wine },
    .{ .sky, .green, .green, .navy },
    .{ .blue, .navy, .ink, .ink },
};
const rings = [3][4]Color{
    .{ .sand, .blue, .blue, .navy },
    .{ .sky, .sky, .green, .navy },
    .{ .snow, .sky, .blue, .navy },
};
const flukes = [3][4]Color{
    .{ .sky, .blue, .rust, .wine },
    .{ .sky, .sky, .green, .navy },
    .{ .snow, .sky, .blue, .navy },
};
const wood: [4]Color = .{ .sand, .orange, .orange, .rust };
const bands: [4]Color = .{ .sky, .blue, .navy, .navy };
const horn: [4]Color = .{ .sky, .blue, .navy, .ink };
const old_stock: [4]Color = .{ .sand, .blue, .blue, .navy };
const hemp: [4]Color = .{ .sand, .sand, .orange, .rust };

fn built(comptime level: u2) [count(level)]Disc {
    comptime {
        var parts: Parts = .{ .level = level };
        parts.make();
        return parts.list[0..count(level)].*;
    }
}

fn count(comptime level: u2) usize {
    comptime {
        @setEvalBranchQuota(1_000_000);
        var parts: Parts = .{ .level = level };
        parts.make();
        return parts.n;
    }
}

const Stroke = struct {
    tones: [4]Color,
    lead: f64 = 0,
    beam: bool = false,
};

const Parts = struct {
    level: u2,
    list: [512]Disc = undefined,
    n: usize = 0,

    fn make(parts: *Parts) void {
        const m = measures[parts.level - 1];
        const iron = irons[parts.level - 1];
        parts.stroke(m.long * 2 + 1, shank, .{ m.long / 2, 0 }, switch (parts.level) {
            1 => .{ 1.1, 1.6 },
            2 => .{ 1.4, 2.2 },
            else => .{ 1.7, 2.7 },
        }, .{ .tones = iron });
        const round = ([3]f64{ 2.3, 2.6, 3.2 })[parts.level - 1];
        parts.stroke(15, ring, .{ round, 0 }, switch (parts.level) {
            1, 2 => .{ 0.55, 0.55 },
            else => .{ 0.8, 0.8 },
        }, .{ .tones = rings[parts.level - 1] });
        switch (parts.level) {
            1 => {
                parts.stock(29, .{ 4.5, m.stock }, 1.5, 0.6, .{ .tones = old_stock });
                for (0..5) |j| parts.stroke(
                    2,
                    knot,
                    .{ num(j) * 0.5, 0 },
                    .{ 0.8, 0.8 },
                    .{ .tones = hemp },
                );
            },
            2 => {
                parts.stock(
                    41,
                    .{ 5, m.stock },
                    2.1,
                    1.1,
                    .{ .tones = wood, .lead = -9, .beam = true },
                );
                for ([2]f64{ -0.7, 0.7 }) |at| parts.stroke(3, band, .{ at, m.stock }, .{ 2, 2 }, .{
                    .tones = bands,
                    .lead = -8.9,
                    .beam = true,
                });
            },
            else => {
                for ([2]f64{ -1, 1 }) |side|
                    parts.stroke(
                        17,
                        horns,
                        .{ side * m.stock * 1.05, 0 },
                        .{ 2.9, 0.5 },
                        .{ .tones = horn },
                    );
                for (0..26) |i| {
                    const k = num(i) / 25;
                    const turn = k * std.math.tau * 2.2;
                    const at: [3]f64 = .{ 16 + 9 * k, 2.2 * @cos(turn), 2.2 * @sin(turn) };
                    parts.add(.{
                        .at = at,
                        .radius = 1,
                        .tones = if (i % 5 != 0) horn else rings[2],
                        .nearer = at,
                        .lead = 0.2,
                        .tall = 0.05,
                    });
                }
            },
        }
        for ([2]f64{ -1, 1 }) |side| parts.arm(side, m);
    }

    fn arm(parts: *Parts, side: f64, m: Measures) void {
        const last = parts.level - 1;
        const bow: Bow = .{ .level = parts.level, .side = side, .m = m };
        const from = parts.n;
        const width = ([3][2]f64{ .{ 1.5, 0.4 }, .{ 2.2, 0.5 }, .{ 2.6, 0.3 } })[last];
        for (0..25) |i| parts.add(.{
            .at = bow.at(bow.far() * num(i) / 24, 0),
            .radius = width[0] - width[1] * num(i) / 24,
            .tones = irons[last],
            .nearer = undefined,
            .lead = 0,
            .tall = 0.05,
        });
        parts.run(from);
        const tones = flukes[last];
        switch (parts.level) {
            // a barbed palm: broad at its foot, a point at its end
            2 => for (0..15) |i| {
                const k = num(i) / 14;
                const middle = bow.at(50 + 46 * k, 0.6 + 2.6 * k);
                const wide = 5.6 * std.math.pow(f64, 1 - k, 0.8) + 0.3;
                for (0..9) |j| {
                    const v = num(j) / 8;
                    const at = bow.at(50 + 46 * k - 10 * v * (1 - k), 0.6 + 2.6 * k - wide * v);
                    parts.fluke(at, at, 0.8 + 0.5 * (1 - k), .{ -0.5 * side, -1 }, tones);
                }
                for ([2]f64{ -1, 1 }) |over| {
                    const at: [3]f64 = .{ middle[0], middle[1], middle[2] + wide * 0.5 * over };
                    parts.fluke(at, middle, 1, .{ 0, -1 }, tones);
                }
            },
            // blades: long, bent like a scythe, white along the edge
            3 => for (0..26) |i| {
                const k = num(i) / 25;
                const swell = @sin(@min(1, 0.22 + k * 0.9) * std.math.pi);
                const wide = 3.6 * std.math.pow(f64, @max(0, swell), 0.7) * (1 - k * 0.35);
                const middle = bow.at(44 + 84 * k, 0.6 - 2.2 * k + k * k * 5);
                for ([5]f64{ -1, -0.5, 0, 0.5, 1 }) |over| {
                    const at: [3]f64 = .{ middle[0], middle[1], middle[2] + wide * over * 0.5 };
                    parts.fluke(at, middle, 0.7 + 1.5 * (1 - k), .{ -0.3 * side, -1 }, tones);
                }
            },
            else => for (0..9) |i| {
                const k = num(i) / 8;
                const swell = @sin(@min(1, 0.25 + k * 0.9) * std.math.pi);
                const wide = 3.4 * std.math.pow(f64, @max(0, swell), 0.8);
                const middle = bow.at(46 + 42 * k, -1.6);
                for (0..9) |j| {
                    const over = (num(j) - 4) / 4;
                    const at: [3]f64 = .{ middle[0], middle[1], middle[2] + wide * over };
                    parts.fluke(at, middle, 0.9 + 0.9 * (1 - k), .{ 0, -1 }, tones);
                }
            },
        }
    }

    const Bow = struct {
        level: u2,
        side: f64,
        m: Measures,

        // how many degrees of its round an arm has
        fn far(bow: Bow) f64 {
            return ([3]f64{ 76, 78, 74 })[bow.level - 1];
        }

        fn at(bow: Bow, degrees: f64, more: f64) [3]f64 {
            const turn = std.math.degreesToRadians(degrees);
            // the first level's one arm is bent open
            const bent = bow.level == 1 and bow.side > 0;
            const past = if (bent) @max(0, degrees / bow.far() - 0.45) else 0;
            const r = bow.m.arm + more + bow.m.arm * 0.5 * std.math.pow(f64, past, 1.3);
            return .{
                bow.m.long - bow.m.arm + r * @cos(turn) + 3.6 * past,
                bow.side * r * @sin(turn),
                0,
            };
        }
    };

    fn shank(k: f64, how: [2]f64) [3]f64 {
        return .{ k * how[0] * 2, 0, 0 };
    }

    fn ring(k: f64, how: [2]f64) [3]f64 {
        return .{
            how[0] * (@cos(k * std.math.tau) - 1), how[0] * @sin(k * std.math.tau), 0,
        };
    }

    // the rope's, round its stock
    fn knot(k: f64, how: [2]f64) [3]f64 {
        return .{ 6 + how[0], how[0] - 1, 1.2 - 2.4 * k };
    }

    fn band(k: f64, how: [2]f64) [3]f64 {
        return .{ 5, 0, how[1] * (how[0] + (k * 2 - 1) * 0.04) };
    }

    fn across(k: f64, how: [2]f64) [3]f64 {
        return .{ how[0], 0, how[1] * (k * 2 - 1) };
    }

    fn horns(k: f64, how: [2]f64) [3]f64 {
        return .{ 4 + 5.5 * k * k, 0, how[0] * k };
    }

    fn stock(parts: *Parts, n: usize, how: [2]f64, thick: f64, thinner: f64, s: Stroke) void {
        const from = parts.n;
        parts.stroke(n, across, how, .{ 0, 0 }, s);
        for (parts.list[from..parts.n], 0..) |*disc, i|
            disc.radius = thick - @abs(num(i) / num(n - 1) - 0.5) * thinner;
    }

    fn stroke(
        parts: *Parts,
        n: usize,
        place: fn (f64, [2]f64) [3]f64,
        how: [2]f64,
        radii: [2]f64,
        s: Stroke,
    ) void {
        const from = parts.n;
        for (0..n) |i| {
            const k = num(i) / num(n - 1);
            parts.add(.{
                .at = place(k, how),
                .radius = radii[0] + (radii[1] - radii[0]) * k,
                .tones = s.tones,
                .nearer = undefined,
                .lead = s.lead,
                .tall = 0.05,
                .beam = s.beam,
            });
        }
        parts.run(from);
    }

    // all since `from` are one stroke
    fn run(parts: *Parts, from: usize) void {
        const own = parts.list[from..parts.n];
        for (own, 0..) |*disc, i| {
            const next = own[@min(i + 1, own.len - 1)].at;
            const last = own[i -| 1].at;
            disc.way = .{ next[0] - last[0], next[1] - last[1], next[2] - last[2] };
            disc.nearer = disc.at;
        }
    }

    fn fluke(
        parts: *Parts,
        at: [3]f64,
        middle: [3]f64,
        r: f64,
        light: [2]f64,
        tones: [4]Color,
    ) void {
        parts.add(.{
            .at = at,
            .radius = r,
            .tones = tones,
            .light = light,
            .nearer = middle,
            .lead = 0.3,
        });
    }

    fn add(parts: *Parts, disc: Disc) void {
        parts.list[parts.n] = disc;
        parts.n += 1;
    }
};

fn num(n: anytype) f64 {
    return @floatFromInt(n);
}
