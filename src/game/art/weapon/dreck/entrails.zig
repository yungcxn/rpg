//! the px of what was hauled out: a slack band of guts with wet light, or cables with bare ends

// ported from agent/workfiles/art/weapons/dreck.py paint, Innards.draw
const std = @import("std");
const trig = @import("engine:trig.zig");
const quick = @import("engine:quick.zig");
const Color = @import("palette").Color;
const Cutout = @import("../Cutout.zig");
const grain = @import("../../base/grain.zig");
const Filth = @import("Filth.zig");
const Innards = @import("Innards.zig");

/// how it is seen this frame
pub const Seen = struct {
    /// world px the canvas is centred on
    middle: [2]f64,
    /// over his shoulder and down to the hook: x, y on the screen
    lead: []const [2]f64 = &.{},
    /// it hangs between two hands that both pull
    taut: bool = false,
    trembles: bool = false,
    on_sand: bool = false,
};

const path_most = 2 * (80 + 8);
const Path = struct {
    // x and y from the canvas' middle, px of it up to there
    points: [path_most][3]f64 = undefined,
    n: usize = 0,

    fn add(path: *Path, next: [2]f64) void {
        const last: ?[3]f64 = if (path.n > 0) path.points[path.n - 1] else null;
        const before = if (last) |p| p[2] + trig.hypot(next[0] - p[0], next[1] - p[1]) else 0;
        path.points[path.n] = .{ next[0], next[1], before };
        path.n += 1;
    }

    fn long(path: *const Path) f64 {
        return @max(1, path.points[path.n - 1][2]);
    }

    /// the point `share` of it along
    fn at(path: *const Path, share: f64) [2]f64 {
        const along = share * path.long();
        for (path.points[0 .. path.n - 1], path.points[1..path.n]) |a, b| {
            if (b[2] < along) continue;
            const on = (along - a[2]) / @max(0.01, b[2] - a[2]);
            return .{ a[0] + (b[0] - a[0]) * on, a[1] + (b[1] - a[1]) * on };
        }
        return path.points[path.n - 1][0..2].*;
    }
};

/// how far along its strand each drawn px lies, a thousand a strand; stale where nothing is drawn
const Along = [2 * Cutout.middle][2 * Cutout.middle]f32;
const apart = 1000;

const Strand = struct { dark: Color, light: Color };
const insulation = [3][]const Strand{
    &.{ .{ .dark = .blue, .light = .sky }, .{ .dark = .orange, .light = .sand } },
    &.{
        .{ .dark = .navy, .light = .blue },
        .{ .dark = .blue, .light = .sky },
        .{ .dark = .orange, .light = .sand },
    },
    &.{
        .{ .dark = .navy, .light = .blue },
        .{ .dark = .red, .light = .orange },
        .{ .dark = .blue, .light = .sky },
        .{ .dark = .orange, .light = .sand },
    },
};

/// its px on a begun canvas; the bare ends of cables that spark now go to `ends`
pub fn draw(out: *Cutout, rope: *const Innards, seen: Seen, ends: *Ends) void {
    var along: Along = undefined;
    const gone = rope.gone();
    const fallen: f64 = @floatFromInt(rope.fallen orelse 0);
    const seed: i64 = 1 + 2 * (@as(i64, rope.level) + 1);
    for (0..rope.strands()) |i| {
        var path: Path = undefined;
        path.n = 0;
        laid(&path, rope, seen, i, seed);
        const long = path.long();
        const burnt = gone * 1.5 - @as(f64, @floatFromInt(i)) * 0.08;
        switch (rope.kind) {
            .guts => guts(out, &along, &path, rope, seen, fallen, gone, seed),
            .cables => {
                const own = insulation[rope.level][i];
                const from: f32 = @floatFromInt(i * apart);
                cable(out, &along, &path, own, from, if (gone > 0) burnt * long else 0);
                if (gone > 0) crumbles(out, &along, rope, from, burnt, long);
                if (gone > 0 and burnt > 0 and burnt < 1) ends.add(path.at(burnt), 0.75);
                if (rope.loose and fallen < 8 and rope.age % 3 == i % 3) {
                    ends.add(path.at(1), 0.7);
                }
                if (fallen >= 14 and fallen < 20 and i < 2) {
                    ends.add(path.at(@floatFromInt(1 - i)), 0.8);
                }
            },
        }
        if (rope.kind == .guts and rope.fallen == null and rope.level > 0) {
            if (rope.loose) continue;
            hangs(out, &path, rope, seed);
        }
    }
}

/// where sparks stand this frame, px from the canvas' middle
pub const Ends = struct {
    at: [8]struct { at: [2]f64, size: f64 } = undefined,
    n: usize = 0,

    fn add(ends: *Ends, at: [2]f64, size: f64) void {
        if (ends.n == ends.at.len) return;
        ends.at[ends.n] = .{ .at = at, .size = size };
        ends.n += 1;
    }
};

// a strand as a smooth line on the screen: two steps from node to node
fn laid(path: *Path, rope: *const Innards, seen: Seen, i: usize, seed: i64) void {
    const nodes = rope.strand(i);
    const beside: f64 = @floatFromInt(i);
    const last: f64 = @floatFromInt(nodes.len - 1);
    const on_hook = rope.fallen == null;
    // it dries up: its folds draw together
    const draws_in = if (rope.kind == .guts) 0.16 * rope.gone() else 0;
    const slack = looseness(rope, seen);
    const phase: f64 = @floatFromInt(@mod(seed, 16));

    var raw: [88][2]f64 = undefined;
    var n: usize = 0;
    if (on_hook) for (seen.lead) |at| {
        raw[n] = .{ at[0] - seen.middle[0], at[1] - seen.middle[1] + beside * 0.8 - 0.6 };
        n += 1;
    };
    for (nodes, 0..) |node, j| {
        const nth: f64 = @floatFromInt(j);
        const shakes = if (seen.trembles) blk: {
            const age: f64 = @floatFromInt(rope.age);
            break :blk 0.5 * trig.sin(age * 2.3 + nth);
        } else 0;
        const ripple = slack * trig.sin(nth * 0.9 + beside * 2 + phase) *
            @min(1, @min(nth / 4, (last - nth) / 4));
        const x = node.at[0] + (rope.rests_at[0] - node.at[0]) * draws_in;
        raw[n] = .{
            x + shakes - seen.middle[0],
            node.at[1] - node.at[2] + ripple - seen.middle[1],
        };
        n += 1;
    }
    for (0..n - 1) |k| {
        const b = raw[k];
        const c = raw[k + 1];
        const a = raw[k -| 1];
        const d = raw[@min(n - 1, k + 2)];
        path.add(b);
        // half way on the curve through all four
        path.add(.{
            (9 * (b[0] + c[0]) - a[0] - d[0]) / 16,
            (9 * (b[1] + c[1]) - a[1] - d[1]) / 16,
        });
    }
    path.add(raw[n - 1]);
}

fn looseness(rope: *const Innards, seen: Seen) f64 {
    if (seen.taut or rope.fallen != null) return 0;
    if (rope.loose) return 1.5;
    const first = rope.strand(0);
    const far = Innards.distance(first[0].at, first[first.len - 1].at);
    return std.math.clamp((rope.out / @max(1, far) - 1) * 9, 0, 2.6);
}

const per_px = 1.7;
const Spot = struct { x: f64, y: f64, along: f64 };

// every step of a path, `per_px` of them a px
fn walk(path: *const Path, context: anytype) void {
    for (path.points[0 .. path.n - 1], path.points[1..path.n]) |a, b| {
        const steps = @max(1, @ceil((b[2] - a[2]) * per_px));
        var step: f64 = 0;
        while (step < steps) : (step += 1) {
            const on = step / steps;
            context.at(.{
                .x = a[0] + (b[0] - a[0]) * on,
                .y = a[1] + (b[1] - a[1]) * on,
                .along = a[2] + (b[2] - a[2]) * on,
            });
        }
    }
}

// a px laid over what its strand drew close by; ink goes round it, never over the strand itself
const Brush = struct {
    out: *Cutout,
    along: *Along,

    fn dab(brush: Brush, spot: Spot, radius: f64, own: f32, tone: anytype) void {
        const near = @max(0.75, radius);
        const reach: i32 = @intFromFloat(@ceil(radius + 1.3));
        const x: i32 = @intFromFloat(@round(spot.x));
        const y: i32 = @intFromFloat(@round(spot.y));
        const middle = Cutout.middle;
        const rim: i32 = middle - 1 - reach;
        if (x <= -rim or x >= rim or y <= -rim or y >= rim) return;
        const over = @max(0.8, radius);
        const close: f32 = @floatCast(5 + 2 * radius);
        var row = y - reach;
        while (row <= y + reach) : (row += 1) {
            var column = x - reach;
            while (column <= x + reach) : (column += 1) {
                const across = @as(f64, @floatFromInt(column)) - spot.x;
                const down = @as(f64, @floatFromInt(row)) - spot.y;
                const squared = across * across + down * down;
                const is_line = squared > near * near;
                if (squared > (near + 1.02) * (near + 1.02)) continue;
                const at = [2]i32{ column, row };
                const place = &brush.along[@intCast(row + middle)][@intCast(column + middle)];
                if (is_line) {
                    const drawn = brush.out.get(at) != .clear;
                    if (drawn and @abs(place.* - own) <= close) continue;
                }
                brush.out.set(at, if (is_line) .ink else tone.color(across / over, down / over));
                place.* = own;
            }
        }
    }
};

const gut_wide = [3]f64{ 1.3, 1.4, 1.55 };
const veins = [3]Color{ .wine, .red, .purple };

const Guts = struct {
    brush: Brush,
    rope: *const Innards,
    on_sand: bool,
    seed: i64,
    long: f64,
    // where the last gulp runs, null: none
    gulp: ?f64,
    gone: f64,

    fn at(own: Guts, spot: Spot) void {
        const s = spot.along;
        // from both its ends it dries up
        const inward = 1 - @abs(s - own.long / 2) / (own.long / 2);
        const dry = if (own.gone > 0) std.math.clamp(own.gone * 1.76 - inward * 0.75, 0, 1) else 0;
        if (dry >= 1) return;
        const phase: f64 = @floatFromInt(@mod(own.seed, 16));
        const count = s / 8.5 + 0.35 * trig.sin(s * 0.21 + phase);
        const nth = @floor(count);
        const in = count - nth;
        const knob: i32 = @intFromFloat(nth);
        const bulge = quick.pow_wide(@max(1e-6, trig.sin(in * std.math.pi)), 0.7);
        const swell = if (own.gulp) |gulp| @max(0, 1 - @abs(s - gulp) / 6) else 0;
        const radius = gut_wide[own.rope.level] *
            (0.72 + 0.46 * bulge + (grain.at(knob, 3, own.seed) - 0.5) * 0.3) *
            @min(1, @min(0.35 + s / 5, 0.5 + (own.long - s) / 4)) *
            (1 + 0.5 * swell) * (1 - 0.6 * dry);
        own.brush.dab(spot, radius, @floatCast(s), Tone{
            .dry = dry,
            .in = in,
            .wet = in > 0.16 and in < 0.74 and dry < 0.2,
            .veined = grain.at(knob, 8, own.seed) > 0.62,
            .level = own.rope.level,
            .on_sand = own.on_sand,
        });
    }

    const Tone = struct {
        dry: f64,
        in: f64,
        wet: bool,
        veined: bool,
        level: u2,
        on_sand: bool,

        fn color(tone: Tone, across: f64, down: f64) Color {
            const light = -(across * 0.3 + down);
            if (tone.dry > 0.2) return if (tone.dry > 0.55) .ink else .wine;
            if (light > 0.3 and tone.wet) return tone.shine();
            if (light < -0.42) return .wine;
            const vein = tone.veined and light < 0.1 and tone.in > 0.55;
            return if (vein) veins[tone.level] else .rust;
        }

        fn shine(tone: Tone) Color {
            if (tone.on_sand) return if (tone.in > 0.26 and tone.in < 0.56) .snow else .rust;
            return if (tone.level > 0 and tone.in > 0.3 and tone.in < 0.5) .snow else .peach;
        }
    };
};

fn guts(
    out: *Cutout,
    along: *Along,
    path: *const Path,
    rope: *const Innards,
    seen: Seen,
    fallen: f64,
    gone: f64,
    seed: i64,
) void {
    const long = path.long();
    const beat = fallen - 14;
    walk(path, Guts{
        .brush = .{ .out = out, .along = along },
        .rope = rope,
        .on_sand = seen.on_sand,
        .seed = seed,
        .long = long,
        .gulp = if (beat >= 0 and beat <= 9) beat / 9 * long else null,
        .gone = gone,
    });
}

const Cable = struct {
    brush: Brush,
    own: Strand,
    from: f32,
    long: f64,
    // px of it the spark has run down
    burnt: f64,

    const half_wide = 0.8;

    fn at(cable_own: Cable, spot: Spot) void {
        const s = spot.along;
        const to_end = @min(s, cable_own.long - s);
        const ring: i32 = @intFromFloat(s);
        cable_own.brush.dab(spot, half_wide, cable_own.from + @as(f32, @floatCast(s)), Tone{
            .own = cable_own.own,
            .charred = s < cable_own.burnt,
            .to_end = to_end,
            .lit = @rem(ring, 9) < 6,
        });
    }

    const Tone = struct {
        own: Strand,
        charred: bool,
        to_end: f64,
        lit: bool,

        fn color(tone: Tone, _: f64, down: f64) Color {
            if (tone.charred) return .ink;
            if (tone.to_end < 3.2) return if (tone.to_end < 1.2) .snow else .orange;
            return if (down < 0.2 and tone.lit) tone.own.light else tone.own.dark;
        }
    };
};

fn cable(
    out: *Cutout,
    along: *Along,
    path: *const Path,
    own: Strand,
    from: f32,
    burnt: f64,
) void {
    walk(path, Cable{
        .brush = .{ .out = out, .along = along },
        .own = own,
        .from = from,
        .long = path.long(),
        .burnt = burnt,
    });
}

// behind the running spark it is char, and the char falls to crumbs
fn crumbles(
    out: *Cutout,
    along: *const Along,
    rope: *const Innards,
    from: f32,
    burnt: f64,
    long: f64,
) void {
    const beat: i64 = rope.age / 2;
    if (out.from[0] >= out.to[0]) return;
    for (out.from[0]..out.to[0]) |row| for (out.from[1]..out.to[1]) |column| {
        const px = &out.px[row][column];
        if (px.* == .clear) continue;
        const own = along[row][column] - from;
        if (own < -5 or own >= apart - 5) continue;
        const behind = burnt - own / long;
        const x: i32 = @intCast(column);
        const y: i32 = @intCast(row);
        if (behind > 0 and behind < 0.12 and grain.at(x, y, beat) > 0.5) px.* = .orange;
        if (behind <= 0.16) continue;
        const left = grain.soft(@floatFromInt(column), @floatFromInt(row), 11);
        if (left < (behind - 0.1) * 2.4) px.* = .clear;
    };
}

// what clings to it while it is in the air: threads below it
fn hangs(out: *Cutout, path: *const Path, rope: *const Innards, seed: i64) void {
    var filth: Filth = undefined;
    filth.begin();
    const level: f64 = @floatFromInt(rope.level + 1);
    const age: f64 = @floatFromInt(rope.age);
    var i: usize = 6;
    while (i + 4 < path.n) : (i += 10) {
        const nth: i32 = @intCast(i / 2);
        if (grain.at(nth, 2, seed) <= 0.6) continue;
        const sway = 0.8 + 0.2 * trig.sin(age * 0.3 + @as(f64, @floatFromInt(nth)));
        const long = (3 + 2 * level) * grain.at(nth, 4, seed) * sway;
        filth.drip(path.points[i][0], path.points[i][1] + 1, long, 0.7 + 0.2 * level, 0);
    }
    if (filth.empty()) return;
    var wet: Cutout = undefined;
    wet.begin();
    filth.paint(&wet, 0, seed, .{ 0, 0 });
    for (wet.from[0]..wet.to[0]) |row| for (wet.from[1]..wet.to[1]) |column| {
        const color = wet.px[row][column];
        const at = [2]i32{
            @as(i32, @intCast(column)) - Cutout.middle,
            @as(i32, @intCast(row)) - Cutout.middle,
        };
        if (color != .clear and out.get(at) == .clear) out.set(at, color);
    };
}

/// the hole it comes out of, its middle at `at` from the canvas' middle
pub fn wound(out: *Cutout, kind: Innards.Kind, at: [2]f64) void {
    const x: i32 = @intFromFloat(@round(at[0]));
    const y: i32 = @intFromFloat(@round(at[1]));
    for ([_][2]i32{
        .{ -1, -2 }, .{ 0, -2 }, .{ -2, -1 }, .{ 1, -1 }, .{ -2, 0 }, .{ 1, 0 }, .{ -1, 1 },
        .{ 0, 1 },
    }) |off| out.set(.{ x + off[0], y + off[1] }, .ink);
    out.set(.{ x - 1, y - 1 }, .red);
    out.set(.{ x, y - 1 }, if (kind == .guts) .peach else .snow);
}

/// a torn little star at a bare end, white at its heart, two frames a shape
pub fn spark(out: *Cutout, at: [2]f64, beat: u16, size: f64) void {
    const shape: i32 = beat / 2;
    const x: i32 = @intFromFloat(@round(at[0]));
    const y: i32 = @intFromFloat(@round(at[1]));
    for (0..5) |ray| {
        const nth: i32 = @intCast(ray);
        const spread = grain.at(shape, nth, x) - 0.5;
        const long = ([3]f64{ 3, 4, 6 })[@intFromFloat(grain.at(nth, shape, x + 1) * 2.99)] * size;
        var reach: f64 = 0;
        while (reach < @round(long)) : (reach += 1) {
            const bent: f64 = if (reach > 2) 0.5 else 0;
            const angle = @as(f64, @floatFromInt(ray)) * 1.257 + spread + bent;
            const outer: Color = if (reach < long * 0.8) .sand else .orange;
            const color: Color = if (reach < long * 0.5) .snow else outer;
            out.set(.{
                x + @as(i32, @intFromFloat(@round(trig.cos(angle) * reach))),
                y + @as(i32, @intFromFloat(@round(trig.sin(angle) * reach))),
            }, color);
        }
    }
    for ([_][2]i32{ .{ 0, 0 }, .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |off| {
        out.set(.{ x + off[0], y + off[1] }, .snow);
    }
}

test "entrails: both kinds stay on the canvas, cables burn down to nothing, guts dry up" {
    const t = std.testing;
    for (std.enums.values(Innards.Kind)) |kind| for (0..3) |level| {
        errdefer std.debug.print("{t} {d}\n", .{ kind, level });
        const hook = [3]f64{ -30, 0, 9 };
        const to = [3]f64{ 30, 0, 8 };
        var rope: Innards = .{};
        rope.hooks(kind, @intCast(level), 1, hook, to);
        rope.out = Innards.distance(hook, to);
        for (0..6) |_| rope.step(.{ .hook = hook, .wound = to });
        try t.expect(inked(&rope) > 60);
        rope.drops(.{ 0, 3 });
        for (0..Innards.lies) |_| rope.step(null);
        try t.expect(inked(&rope) > 60);
        for (0..Innards.goes) |_| rope.step(null);
        try t.expect(inked(&rope) < 12);
    };
}

fn inked(rope: *const Innards) usize {
    var out: Cutout = undefined;
    out.begin();
    var ends: Ends = .{};
    draw(&out, rope, .{ .middle = .{ 0, 0 } }, &ends);
    if (out.from[0] >= out.to[0]) return 0;
    var n: usize = 0;
    for (out.from[0]..out.to[0]) |row| for (out.from[1]..out.to[1]) |column| {
        n += @intFromBool(out.px[row][column] != .clear);
    };
    return n;
}
