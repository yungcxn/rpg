//! brush strokes written in the air: wet they drip, sealed they are iron, and iron falls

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

const start = 30;
const mobs = [_]f64{ 82, 114, 146 };
const keys = cyborg_ideas.stand("idle", 1) ++ [_]Key{
    .{ .move = "od_brush", .frame = 4, .hold = 7, .go = -2 },
    .{ .move = "od_brush", .frame = 3, .hold = 13, .go = 6, .out = .cubic },
    .{ .move = "od_brush", .frame = 0, .hold = 11, .go = -2 },
    .{ .move = "od_brush", .frame = 1, .hold = 4, .go = 3 },
    .{ .move = "od_brush", .frame = 2, .hold = 6, .go = 3 },
    .{ .move = "od_brush", .frame = 3, .hold = 14, .go = 6, .out = .cubic },
    .{ .move = "od_seal", .frame = 0, .hold = 8, .go = -4 },
    .{ .move = "od_seal", .frame = 1, .hold = 6, .go = 3, .out = .cubic },
    .{ .move = "od_seal", .frame = 2, .hold = 12 },
    .{ .move = "od_brush", .frame = 4, .hold = 11, .go = -4 },
} ++ cyborg_ideas.stand("idle", 3);
const dab = cyborg_ideas.start_of(&keys, 2);
const dips = cyborg_ideas.start_of(&keys, 3);
const writes = cyborg_ideas.start_of(&keys, 4);
const cocked = cyborg_ideas.start_of(&keys, 7);
const sealed = cyborg_ideas.start_of(&keys, 8);
const lands = sealed + 13;

const Stroke = struct { a: [2]f64, over: [2]f64, b: [2]f64, wide: f64, seed: usize };
const short: Stroke = .{
    .a = .{ 60, 22 },
    .over = .{ 74, 20 },
    .b = .{ 95, 30 },
    .wide = 4,
    .seed = 3,
};
const great: Stroke = .{
    .a = .{ 54, 33 },
    .over = .{ 74, 6 },
    .b = .{ 166, 24 },
    .wide = 7,
    .seed = 8,
};
const Look = struct { iron: ?usize = null, drop: f64 = 0, wet: usize = 0 };

pub fn draw(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(start, &keys);
    const fist = cast.mark("fist", poses[sealed]);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const fall = if (since(t, sealed + 4)) |age| float(age * age) * 0.33 else 0;
        if (since(t, lands)) |age| crater(c, age);
        for (mobs, 0..) |x, k| {
            const under = since(t, lands);
            const first = since(t, dab + 11);
            const poked = k == 0 and first != null and first.? < 9;
            const flat = under != null and under.? < 16;
            try lab.crab(c, cast, t + k * 5, x, .{
                .y = if (flat) ground + 3 else ground,
                .hurt = if (poked or flat) (t / 3) % 3 else null,
                .solid = if (under != null and under.? < 2) .snow else null,
            });
        }
        const hand = cast.mark("hand", pose);
        if (since(t, dab)) |age| {
            const drop = if (age > 6) float((age - 6) * (age - 6)) * 0.75 else 0;
            const grown = ease.out(.cubic, @min(1, float(age + 1) / 4));
            if (age < 11) {
                stroke(c, short, grown, .{ .iron = since(age, 5), .drop = drop, .wet = age });
            } else shatter(c, age - 11, 80, ground - 12, 30, 9);
        }
        if (t >= dips and t < writes) well(c, .{ hand[0] - 6, ground }, t - dips);
        const written = lab.part(t, writes - 1, writes + 13);
        const grown = written * written * (3 - 2 * written);
        if (t >= writes and t < lands) {
            stroke(
                c,
                great,
                grown,
                .{ .iron = since(t, sealed + 1), .drop = fall, .wet = t - writes },
            );
        }
        const leap: f64 = switch (t -| sealed) {
            0 => if (t < sealed) 0 else 8,
            1...5 => 9,
            6 => 6,
            7 => 3,
            else => 0,
        };
        form_fx.shade(c, pose.x, ground + 1, if (leap > 4) 5 else 7);
        form_fx.body(c, cast.rig(pose.move), pose.frame, pose.x, ground - leap, null);
        if (t >= dab - 7 and t < cocked) {
            const on: ?[2]f64 = if (t >= writes and t < writes + 14)
                lab.bend(great.a, great.b, great.over, grown)
            else
                null;
            brush(c, hand, on, t);
        }
        if (since(t, sealed)) |age| if (t < lands) seal(
            c,
            .{ fist[0] + 12, fist[1] - 14 + fall },
            age,
        );
        if (since(t, lands)) |age| {
            for ([_]f64{ 74, 104, 134, 160 }, 0..) |x, k| shatter(c, age, x, ground - 9, 34, k + 1);
            if (age < 4) for (0..12) |k| {
                const x = 60 + float(k) * 9;
                const up = 6 + form_fx.noise(k, 4) * 14 - float(age) * 2;
                const y = ground - 14 - float(age) * 4;
                c.line(x, y, x + (float(k) - 5.5) * 0.7, y - up, &.{if (age < 2) .snow else .navy});
            };
        }
    }
}

// one stroke: pressed at both ends, lanes of hair at the dry end, a sheen while it is wet, a lit
// edge once it is iron
fn stroke(c: Canvas, s: Stroke, grown: f64, look: Look) void {
    const long = std.math.hypot(s.b[0] - s.a[0], s.b[1] - s.a[1]) * 3;
    for (0..2) |pass| {
        var k: f64 = 0;
        while (k < long * grown) : (k += 1) {
            const u = k / long;
            const p = lab.bend(s.a, s.b, s.over, u);
            const q = lab.bend(s.a, s.b, s.over, u + 0.02);
            const a = std.math.atan2(q[1] - p[1], q[0] - p[0]);
            const press = 0.74 + 0.26 * @cos(u * std.math.tau) + 0.12 * @sin(u * 23);
            const half = s.wide * press * @min(1, (1.03 - u) * 9) * @min(1, 0.4 + u * 12);
            var w = -half;
            while (w <= half) : (w += 0.5) {
                const lane: usize = @intFromFloat((w + 20) * 0.8);
                const dry = form_fx.noise(lane, s.seed) * 0.6 + 0.52;
                if (u > dry and form_fx.noise(@intFromFloat(k / 7), lane) < 0.7) continue;
                const x = p[0] - @sin(a) * w;
                const y = @min(ground + 2, p[1] + @cos(a) * w + look.drop);
                if (pass == 0) {
                    c.put(x, y - 1, if (look.iron != null) .sky else .navy);
                    continue;
                }
                const gleam = if (look.iron) |age|
                    @abs(u * 1.3 - float(age) * 0.14) < 0.07
                else
                    false;
                const sheen = @abs(w + half * 0.35) < 0.6 and form_fx.noise(
                    @intFromFloat(k / 9),
                    2,
                ) > 0.35;
                c.put(x, y, pick: {
                    if (gleam) break :pick .snow;
                    if (sheen) break :pick .blue;
                    break :pick .ink;
                });
            }
        }
    }
    if (look.iron != null) return;
    for (0..9) |k| {
        const u = 0.06 + float(k) * 0.1;
        if (u > grown) continue;
        const run = @max(0, float(look.wet) - u * 14 - form_fx.noise(k, s.seed) * 6);
        const p = lab.bend(s.a, s.b, s.over, u);
        const long_drip = @min(8, run * 0.5);
        const y = p[1] + 2;
        c.line(p[0], y, p[0], y + long_drip, &.{.ink});
        const free = @max(0, run - 10 - float(k % 3) * 3);
        const bead = @min(ground + 2, y + long_drip + free * free * 0.12);
        c.line(p[0], bead, p[0], bead + 1.5, &.{ .ink, .ink });
        c.put(p[0], bead, .blue);
    }
}

// the blade as a brush: a steel stem, a head of wet hair that trails behind the hand
fn brush(c: Canvas, hand: [2]f64, on: ?[2]f64, t: usize) void {
    var tip = [2]f64{ hand[0] + 11, hand[1] - 5 };
    if (t < dab) tip = .{ hand[0] - 10, hand[1] - 5 };
    if (t >= dips and t < writes) tip = .{ hand[0] - 6, ground };
    if (on) |p| {
        const a = std.math.atan2(p[1] - hand[1], p[0] - hand[0]);
        tip = .{ hand[0] + @cos(a) * 15, hand[1] + @sin(a) * 15 };
    }
    const neck = lab.mix_at(hand, tip, 0.55);
    c.line(hand[0], hand[1], neck[0], neck[1], &.{ .ink, .ink, .ink });
    c.line(hand[0], hand[1], neck[0], neck[1], &.{.sky});
    c.disc(neck[0], neck[1], 1.6, .red, 1);
    c.line(neck[0], neck[1], tip[0], tip[1], &.{ .ink, .ink, .ink });
    c.line(neck[0], neck[1], tip[0], tip[1], &.{.navy});
    const reach = on orelse return;
    // the ink thrown off the hair to where the stroke is being written
    for (0..7) |k| {
        const u = (float(k) + form_fx.noise(k, t)) / 7;
        const p = lab.mix_at(tip, reach, u);
        const r = 0.8 + form_fx.noise(t, k) * 1.2;
        c.disc(p[0], p[1] + (form_fx.noise(k + 9, t) - 0.5) * 5, r, .ink, 1);
    }
}

// ink wells up out of the ground round the dipped tip
fn well(c: Canvas, p: [2]f64, age: usize) void {
    const r = @min(9, 2 + float(age) * 0.9);
    form_fx.oval(c, p[0], p[1] + 2, r + 1, r * 0.34 + 1, .navy, 1);
    form_fx.oval(c, p[0], p[1] + 2, r, r * 0.34, .ink, 1);
    c.line(p[0] - r * 0.5, p[1] + 1, p[0] - r * 0.1, p[1] + 1, &.{.blue});
    lab.chips(
        c,
        age % 6,
        p[0],
        p[1],
        .{ .count = 4, .speed = 1.4, .life = 8, .colors = &.{ .ink, .navy } },
    );
}

const mark = Canvas.rows(&.{
    "rrrrrrrrr", "rrWWWWWrr", "rWrrrrrWr", "rWrrWWrWr", "rWrWWWrWr",
    "rWrrWWrWr", "rWrrrrrWr", "rrWWWWWrr", "rrrrrrrrr",
});

// his fist's red seal, the lens eye, on the stroke: it closes the word, and the ink sets
fn seal(c: Canvas, p: [2]f64, age: usize) void {
    if (age < 2) c.disc(p[0], p[1], 8, .snow, 1);
    for (0..11) |j| for (0..11) |i| c.put(p[0] - 5 + float(i), p[1] - 5 + float(j), .wine);
    form_fx.stamp(c, mark, p[0], p[1], 1);
    if (age < 7) for (0..8) |k| {
        const a = float(k) * std.math.tau / 8 + 0.4;
        const from = 8 + float(age) * 2.4;
        const long = 7 - float(age) + float(k % 2) * 4;
        const tail = [2]f64{ p[0] + @cos(a) * from, p[1] + @sin(a) * from };
        c.line(tail[0], tail[1], tail[0] + @cos(a) * long, tail[1] + @sin(a) * long, &.{
            pick: {
                if (age < 2) break :pick .snow;
                if (age < 5) break :pick .red;
                break :pick .wine;
            },
        });
    };
}

fn shatter(c: Canvas, age: usize, x: f64, y: f64, wide: f64, seed: usize) void {
    for (0..3) |k| lab.chips(c, age, x - wide / 2 + float(k) * wide / 2, y, .{
        .count = 6,
        .size = 7,
        .speed = 2.6,
        .fan = 170,
        .life = 30,
        .seed = seed * 5 + k,
        .colors = &.{ .ink, .ink, .navy, .navy },
    });
    if (age < 20) lab.dust(c, age, x, ground + 1, 5, .{ .sky, .blue, .navy });
}

// the shape of the stroke stays pressed in the grass as a stain that dries from its ends
fn crater(c: Canvas, age: usize) void {
    var x: f64 = 58;
    while (x < 168) : (x += 1) {
        const u = (x - 58) / 110;
        const half = 2.2 + 1.6 * @cos(u * std.math.tau);
        var w = -half;
        while (w <= half) : (w += 1) {
            if (lab.torn(x, w, 3, (float(age) - 6) / 30 + @abs(u - 0.5) * 0.3)) continue;
            lab.turf(c, x, ground + 2 + w, .ink);
        }
    }
}
