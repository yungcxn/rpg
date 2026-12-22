//! needle and thread: two crabs and the ground sewn together, then the thread is pulled tight

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const ease = @import("engine:ease.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const lab = @import("lab.zig");

const float = form_fx.float;
const ground = form_fx.ground;
const since = cyborg_ideas.since;
const Cast = cyborg_ideas.Cast;
const Key = cyborg_ideas.Key;
const Color = palette.Color;

const start = 24;
const keys = cyborg_ideas.stand("idle", 1) ++ [_]Key{
    .{ .move = "od_sew", .frame = 0, .hold = 8, .go = -2 },
    .{ .move = "od_sew", .frame = 1, .hold = 9, .go = 7, .out = .cubic },
    .{ .move = "od_sew", .frame = 2, .hold = 7, .go = -1 },
    .{ .move = "od_sew", .frame = 3, .hold = 15, .go = 2, .out = .cubic },
    .{ .move = "od_haul", .frame = 0, .hold = 8, .go = 2 },
    .{ .move = "od_haul", .frame = 1, .hold = 12, .go = -3 },
    .{ .move = "od_haul", .frame = 2, .hold = 14, .go = -12, .out = .cubic },
    .{ .move = "od_haul", .frame = 3, .hold = 12, .go = -1 },
    .{ .move = "od_haul", .frame = 2, .hold = 5, .go = -2 },
    .{ .move = "od_haul", .frame = 3, .hold = 6 },
} ++ cyborg_ideas.stand("idle", 2);
const first = cyborg_ideas.start_of(&keys, 2);
const second = cyborg_ideas.start_of(&keys, 4);
const strain = cyborg_ideas.start_of(&keys, 6);
const haul = cyborg_ideas.start_of(&keys, 7);
const clash = haul + 4;
const snap = cyborg_ideas.start_of(&keys, 9);

const near = 94;
const far = 142;
const met = 112;
const half = 9.5;

// one length of thread between two holes: `side` says where it runs
const Side = enum { over, behind, under };
const Stitch = struct { from: [2]f64, to: [2]f64, sag: [2]f64, side: Side };

fn stitches(hand: [2]f64, a: f64, b: f64, tight: f64) [10]Stitch {
    const loose = 1 - tight;
    const mid = (hand[1] + ground - 11) / 2;
    const p = [_][2]f64{
        hand,
        .{ a - 7, ground - 11 },
        .{ a + 1, ground - 4 },
        .{ a + 8, ground - 11 },
        .{ a + 12, ground + 2 },
        .{ b - 13, ground + 2 },
        .{ b - 8, ground - 11 },
        .{ b - 1, ground - 4 },
        .{ b + 7, ground - 11 },
        .{ b + 12, ground + 2 },
        .{ b + 15, ground - 3 },
    };
    const sides = [10]Side{
        .over, .behind, .over, .over, .under, .over, .behind, .over, .over, .over,
    };
    const lift = [10]f64{ 13, -5, 5, -13, 0, -12, -5, 5, -12, 2 };
    var out: [10]Stitch = undefined;
    for (&out, 0..) |*s, i| {
        const middle = lab.mix_at(p[i], p[i + 1], 0.5);
        s.* = .{
            .from = p[i],
            .to = p[i + 1],
            .sag = .{ middle[0], (if (i == 0) mid else middle[1]) + lift[i] * loose },
            .side = sides[i],
        };
    }
    return out;
}

pub fn draw(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(start, &keys);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const hand = cast.mark("fist", pose);
        const pulled = ease.out(.quart, lab.part(t, haul, clash));
        const after = since(t, clash);
        const hop = if (after) |age| hopped(age) else 0;
        const drawn = if (t >= strain and t < haul) float((t - strain) / 3) else 0;
        const shake: f64 = if (t >= strain and t < haul and t % 2 == 0) 1 else 0;
        const tug = if (after) |age| @round(1.4 * @sin(float(age) * 0.9)) else 0;
        const drift = if (after) |age| @min(6, float(age) * 0.7) else 0;
        const a = lab.mix(near + drawn * 0.7, met - half + 1, pulled) + shake - drift + tug;
        const b = lab.mix(far - drawn, met + half - 1, pulled) - shake - drift + tug;
        const tight = if (t < strain) 0.12 * @sin(float(t) * 0.35) else 1;
        const reach = if (t < second)
            3.4 * ease.out(.cubic, lab.part(t, first, first + 6))
        else
            3.4 + 6.6 * ease.out(.cubic, lab.part(t, second, second + 9));
        const all = stitches(hand, a, b, tight);
        // once they are one lump only the thread to his hand is still outside
        const line = all[0..if (after == null) all.len else 1];
        const lit = (t >= strain and t < strain + 3) or (t >= haul and t < haul + 2);
        const cut = since(t, snap);
        if (t >= haul) furrows(c, a, b, t - haul);
        if (t >= second + 3 and t < clash) mound(c, all[4], t);
        if (t >= first and cut == null) sew(c, line, reach, .behind, lit);
        for ([_]f64{ a, b }, 0..) |x, k| {
            const at: usize = if (k == 0) first + 2 else second + 6;
            const white = (t >= at and t < at + 2) or t == clash or t == clash + 1;
            const caught = t >= at and t < at + 7 or t >= strain and t < clash + 12;
            try lab.crab(c, cast, t, x, .{
                .y = ground - hop,
                .shaded = hop < 2,
                .hurt = if (caught) (t / 2) % 3 else null,
                .solid = if (white) .snow else null,
                .flip = k == 0 or after == null,
            });
            if (since(t, at)) |age| if (age < 12) pierce(c, x - 5 + float(k * 2), age);
        }
        if (t >= first and cut == null) sew(c, line, reach, .over, lit);
        if (t >= first and t < strain) needle(c, line, reach);
        if (after) |age| seam(c, (a + b) / 2, ground - hop, age);
        cyborg_ideas.body(c, cast, pose, null);
        if (t < first and t >= 14) needle_at(c, .{ hand[0], hand[1] - 1 }, -0.5);
        if (t >= first and t < snap) wound(c, hand, t);
        if (t >= strain and t < haul) for (0..3) |k| {
            const x = hand[0] + 12 + float((t * 7 + k * 17) % 34);
            const y = lab.mix(hand[1], ground - 11, (x - hand[0]) / (a - hand[0]));
            c.line(x, y - 2, x + 1, y - 4, &.{.snow});
        };
        if (cut) |age| recoil(c, hand, .{ a - 7, ground - 11 }, age);
        if (after) |age| {
            burst(c, met, ground - 9, age);
            if (age > 8) lab.dust(c, age - 9, met - drift, ground + 1, 5, .{ .snow, .sand, .rust });
        }
    }
}

fn hopped(age: usize) f64 {
    const at = float(age);
    if (age < 11) return @max(0, 3.1 * at - 0.29 * at * at);
    if (age < 17) return @max(0, 1.2 * (at - 11) - 0.2 * (at - 11) * (at - 11));
    return 0;
}

// a red cord two px thick with a lit lane, dark under it so it stands on the grass
fn sew(c: Canvas, line: []const Stitch, reach: f64, side: Side, lit: bool) void {
    for (0..2) |pass| for (line, 0..) |stitch, i| {
        if (stitch.side == .under or (stitch.side == side) == false) continue;
        const long = reach - float(i);
        if (long <= 0) continue;
        const count: usize = @intFromFloat(
            3 * @max(6, @abs(stitch.to[0] - stitch.from[0]) + @abs(stitch.to[1] - stitch.from[1])),
        );
        for (0..count + 1) |k| {
            const u = float(k) / float(count);
            if (u > long) break;
            const at = lab.bend(stitch.from, stitch.to, stitch.sag, u);
            const twist = @mod(@floor(at[0] / 2) + @floor(at[1] / 2), 3) == 0;
            if (pass == 0) {
                c.put(at[0], at[1] + 1, .wine);
                if (lit) c.put(at[0], at[1] - 1, .pink);
            } else c.put(at[0], at[1], pick: {
                if (lit) break :pick .snow;
                if (twist) break :pick .pink;
                break :pick .red;
            });
        }
    };
}

fn needle(c: Canvas, line: []const Stitch, reach: f64) void {
    const i: usize = @min(line.len - 1, @as(usize, @intFromFloat(@floor(@max(0, reach - 0.001)))));
    if (line[i].side == .under) return;
    const u = reach - float(i);
    const at = lab.bend(line[i].from, line[i].to, line[i].sag, u);
    const back = lab.bend(line[i].from, line[i].to, line[i].sag, @max(0, u - 0.08));
    needle_at(c, at, std.math.atan2(at[1] - back[1], at[0] - back[0] + 0.01));
}

fn needle_at(c: Canvas, at: [2]f64, a: f64) void {
    const dx = @cos(a);
    const dy = @sin(a);
    c.line(at[0] - dx * 2, at[1] - dy * 2, at[0] + dx * 7, at[1] + dy * 7, &.{ .ink, .ink, .ink });
    c.line(at[0] - dx * 2, at[1] - dy * 2, at[0] + dx * 8, at[1] + dy * 8, &.{.snow});
    c.line(at[0] - dx, at[1] - dy, at[0] + dx * 3, at[1] + dy * 3, &.{.sky});
    c.put(at[0] - dx, at[1] - dy, .red);
}

// turns of thread round the iron fist
fn wound(c: Canvas, hand: [2]f64, t: usize) void {
    const turns: f64 = if (t >= strain) 3 else 1;
    var k: f64 = 0;
    while (k < turns) : (k += 1) {
        c.line(hand[0] - 2 + k * 2, hand[1] - 2, hand[0] - 3 + k * 2, hand[1] + 2, &.{.red});
        c.put(hand[0] - 2 + k * 2, hand[1] - 2, .pink);
    }
}

fn pierce(c: Canvas, x: f64, age: usize) void {
    lab.chips(c, age, x, ground - 11, .{
        .count = 7,
        .way = -160,
        .fan = 110,
        .life = 14,
        .colors = &.{ .snow, .pink, .red, .wine },
        .seed = 4,
    });
    if (age < 2) form_fx.star(c, x, ground - 11, 6 - float(age) * 3, 4, &.{ .snow, .pink });
}

// the thread runs under the grass: a raised line of earth over it
fn mound(c: Canvas, stitch: Stitch, t: usize) void {
    const grown = lab.part(t, second + 2, second + 6);
    var x = stitch.from[0];
    const end = lab.mix(stitch.from[0], stitch.to[0], grown);
    while (x < end) : (x += 1) {
        const bump = @round(form_fx.noise(@intFromFloat(x), 6) * 1.4);
        c.put(x, ground + 1 - bump, .lime);
        c.put(x, ground + 2 - bump, .rust);
        c.put(x, ground + 3, .wine);
    }
}

// what the dragged feet tear open
fn furrows(c: Canvas, a: f64, b: f64, age: usize) void {
    const old = float(age) / 50;
    for ([_][2]f64{ .{ near, a }, .{ b, far } }) |span| {
        var x = @min(span[0], span[1]);
        while (x < @max(span[0], span[1])) : (x += 1) {
            const seed: usize = @intFromFloat(x);
            for ([_]f64{ 0, 3 }) |row| {
                if (form_fx.noise(seed / 3, 5 + @as(usize, @intFromFloat(row))) < old) continue;
                lab.turf(c, x, ground + row, if (seed % 5 == 0) .rust else .wine);
            }
        }
    }
    if (age < 16) lab.chips(c, age, b + 10, ground, .{
        .count = 8,
        .way = -40,
        .fan = 90,
        .colors = &.{ .lime, .rust, .wine },
        .seed = 9,
    });
}

// four crosses pull shut over the two shells
fn seam(c: Canvas, x: f64, foot: f64, age: usize) void {
    for (0..4) |k| {
        const at = 3 + k * 3;
        if (age < at) continue;
        const y = foot - 3 - float(k) * 3.4;
        const wide: f64 = if (age < at + 2) 6 else 3;
        const color: Color = if (age < at + 2) .snow else .red;
        c.line(x - wide, y - 1.4, x + wide, y + 2.4, &.{.wine});
        c.line(x - wide, y - 2, x + wide, y + 1.6, &.{color});
        c.line(x - wide, y + 1.6, x + wide, y - 2, &.{if (age < at + 2) .snow else .pink});
    }
}

fn burst(c: Canvas, x: f64, y: f64, age: usize) void {
    if (age < 4) for (0..9) |k| {
        const a = -std.math.pi * (0.02 + 0.12 * float(k)) + (form_fx.noise(k, age) - 0.5) * 0.2;
        const long: f64 = if (k % 3 == 1) 17 else 11;
        const from = 5 + float(age) * 4;
        const tail = [2]f64{ x + @cos(a) * from, y + @sin(a) * from };
        const tip = [2]f64{
            x + @cos(a) * (long + float(age) * 3),
            y + @sin(a) * (long + float(age) * 3),
        };
        c.line(tail[0], tail[1], tip[0], tip[1], if (age < 2) &.{ .snow, .snow } else &.{.pink});
    };
    lab.chips(c, age, x, y, .{
        .count = 14,
        .fan = 200,
        .speed = 3.4,
        .life = 26,
        .colors = &.{ .snow, .pink, .red, .wine },
        .seed = 12,
    });
}

// the thread torn off: both ends whip back curling, then burn away from their ends
fn recoil(c: Canvas, hand: [2]f64, hole: [2]f64, age: usize) void {
    if (age > 18) return;
    const old = float(age);
    for ([_][2]f64{ hand, hole }, [_]f64{ 1, -1 }) |root, way| {
        const long = @max(0, 26 - old * 1.5);
        var at = root;
        var a: f64 = if (way > 0) 0.1 else std.math.pi - 0.1;
        var d: f64 = 0;
        while (d < long) : (d += 0.5) {
            a += way * (0.02 + 0.012 * old) * (0.4 + d / 14);
            at = .{ at[0] + @cos(a) * 0.5, @min(ground + 2, at[1] + @sin(a) * 0.5 + 0.004 * old) };
            const hot = d > long - 3;
            c.put(at[0], at[1] + 1, .wine);
            c.put(at[0], at[1], if (hot) .sand else .red);
        }
        if (long > 0) c.put(at[0], at[1] - 1, .snow);
    }
    if (age < 3) form_fx.star(
        c,
        (hand[0] + hole[0]) / 2,
        (hand[1] + hole[1]) / 2,
        9 - old * 3,
        5 - old,
        &.{ .snow, .pink },
    );
}
