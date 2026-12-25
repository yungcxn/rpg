//! five drops melted: the umbrella of light, shut in flight, open where it saws, its last spans

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const Scratch = @import("../Scratch.zig");
const pipe_glass = @import("../pipe/glass.zig");
const cloth = @import("cloth.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const bar = cyborg_ink.bar;
const polar = cyborg_ink.polar;

const no_floor = std.math.inf(f64);

/// frames the drops take to run together on the tip
pub const melts_frames = 10;
/// frames it saws before its spans fly
const saws_frames = 10;

// the cloth in flight made of the drops' light: white, its panels a line apart
const of_light = swap: {
    var map: [16]Color = undefined;
    for (&map, 0..) |*color, i| color.* = @fromBackingInt(@as(u4, i));
    map[@backingInt(Color.peach)] = .snow;
    map[@backingInt(Color.pink)] = .snow;
    map[@backingInt(Color.purple)] = .sky;
    map[@backingInt(Color.navy)] = .blue;
    map[@backingInt(Color.sky)] = .snow;
    map[@backingInt(Color.sand)] = .sky;
    break :swap map;
};

const Lit = struct {
    scratch: *Scratch,

    pub fn put(lit: Lit, x: f64, y: f64, color: Color) void {
        lit.scratch.put(x, y, of_light[@backingInt(color)]);
    }

    pub fn kept(lit: Lit, x: f64, y: f64, share: f64) bool {
        return lit.scratch.kept(x, y, share);
    }
};

/// the drops wind into the tip
pub fn melts(pen: anytype, scratch: *Scratch, end: [2]f64, age: usize) void {
    if (age >= melts_frames) return;
    const far = 13 * (1 - ease.out(.cubic, float(age) / 9)) + 1;
    for (0..cloth.drops_most) |k| {
        const aim = float(k) * 72 + float(age) * 26;
        bar(scratch, polar(end, aim - 34, far + 2), polar(end, aim, far), 0.8, 2.2, &.{
            .snow, .sky,
        });
    }
    scratch.lay(pen, .navy, no_floor);
}

/// where it is and which of the four ways it goes
pub const Way = struct {
    at: [2]f64,
    along: [2]f64,

    fn point(way: Way, u: f64, v: f64) [2]f64 {
        const x = way.at[0] + u * way.along[0] + v * @abs(way.along[1]);
        return .{ x, way.at[1] + u * way.along[1] + v * @abs(way.along[0]) };
    }

    fn aim(way: Way) f64 {
        if (way.along[1] != 0) return 90 * way.along[1];
        return if (way.along[0] < 0) 180 else 0;
    }
};

/// shut, two streaks behind it; `way.at` is its handle, its point 31 px ahead
pub fn flies(pen: anytype, scratch: *Scratch, way: Way, age: usize) void {
    for ([_]f64{ -5, 5 }, 0..) |row, k| {
        const cut = 5 + 9 * cyborg_ink.noise(k + age, 4);
        bar(scratch, way.point(-cut, row), way.point(5, row), 0.6, 1.4, &.{.sky});
    }
    cloth.draw(Lit{ .scratch = scratch }, .{
        .at = way.at,
        .aim = way.aim(),
        .open = 0.2,
        .turn = float(age) * 0.7,
        .size = 1.5,
    });
    scratch.lay(pen, .navy, no_floor);
}

/// it saws: open, wide, then it breaks into spans
pub fn saws(pen: anytype, scratch: *Scratch, way: Way, age: usize, floor: f64) void {
    const now = float(age);
    if (age < saws_frames) {
        const wide = ease.out(.cubic, @min(1, (now + 1) / 3));
        opened(scratch, way, .{
            .wide = 19 * wide + trig.sin(now * 1.6),
            .deep = 25 - 5 * wide,
            .turn = now * 0.16,
        });
        if (age > 7) pipe_glass.tear(scratch, (now - 7) * 0.22, age + 9);
        scratch.lay(pen, .navy, floor);
    }
    if (age + 1 < saws_frames) return;
    const lit = ease.out(.cubic, @min(1, (now - 8) / 7));
    const root = way.point(8, 0);
    for (0..7) |k| {
        const aim = way.aim() - 75 + float(k) * 25;
        const near = 8 + 18 * lit;
        const far = near + 11 * (1 - lit) + 2;
        bar(scratch, polar(root, aim, near), polar(root, aim, far), 3.4 * (1.1 - lit), 0.6, &.{
            .snow, .sky,
        });
    }
    scratch.lay(pen, .navy, no_floor);
}

const Dome = struct { wide: f64, deep: f64, turn: f64 };

// from the side: a dome whose ribs run together at its point, a red scalloped hem, the hollow
// under it and the shaft that comes out of there
fn opened(pen: anytype, way: Way, how: Dome) void {
    const put = struct {
        fn put(on: anytype, from: Way, u: f64, v: f64, color: Color) void {
            const p = from.point(u, v);
            on.put(p[0], p[1], color);
        }
    }.put;
    const sides = 8;
    const wide = how.wide;
    const deep = how.deep;
    var v = -wide;
    while (v <= wide) : (v += 0.5) {
        const inside = 5 * @sqrt(@max(0, 1 - (v / wide) * (v / wide)));
        var u = -inside;
        while (u < 0) : (u += 0.5) put(pen, way, u, v, if (u < 1 - inside) .sky else .blue);
        u = 0;
        while (u < deep) : (u += 0.5) {
            const round = wide * @sqrt(1 - (u / deep) * (u / deep));
            if (@abs(v) > round) break;
            const part = (cloth.asin(v / round) / std.math.pi + how.turn) * sides;
            const panel = cyborg_ink.wrap(part, 1);
            if (u < 1.6 * trig.sin(panel * std.math.pi)) continue;
            const tone: Color = pick: {
                if (panel < 0.14 and round > 4) break :pick .blue;
                if (u < 4) break :pick .red;
                if (round - @abs(v) < 1.6 or round < 4) break :pick .snow;
                break :pick if (cyborg_ink.wrap(@floor(part), 2) == 0) .snow else .sky;
            };
            put(pen, way, u, v, tone);
        }
    }
    shaft(pen, way, -15, 0);
    shaft(pen, way, deep, deep + 5);
}

fn shaft(pen: anytype, way: Way, from: f64, to: f64) void {
    const a = way.point(from, 0);
    const b = way.point(to, 0);
    cyborg_ink.line(pen, a[0], a[1], b[0], b[1], &.{.snow});
}
