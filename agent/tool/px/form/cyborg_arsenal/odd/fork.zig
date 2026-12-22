//! the arm as a tuning fork: the first tone makes the crab shiver, the second is its own tone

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

const start = 28;
const mob = 126;
const keys = cyborg_ideas.stand("idle", 1) ++ [_]Key{
    .{ .move = "od_tone", .frame = 0, .hold = 9, .go = 3 },
    .{ .move = "od_tone", .frame = 1, .hold = 4, .go = 2 },
    .{ .move = "od_tone", .frame = 2, .hold = 20, .go = 4, .out = .cubic },
    .{ .move = "od_tone", .frame = 3, .hold = 10, .go = 3 },
    .{ .move = "od_tone", .frame = 4, .hold = 6, .go = 3 },
    .{ .move = "od_tone", .frame = 5, .hold = 38, .go = -3, .out = .cubic },
    .{ .move = "od_tone", .frame = 2, .hold = 14 },
} ++ cyborg_ideas.stand("idle", 2);
const light = cyborg_ideas.start_of(&keys, 2);
const quiet = cyborg_ideas.start_of(&keys, 4);
const heavy = cyborg_ideas.start_of(&keys, 5);
const apart = heavy + 24;
const silent = cyborg_ideas.start_of(&keys, 7);

pub fn draw(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(start, &keys);
    const whole = try lab.layer(cast);
    try lab.crab(whole, cast, 0, mob, .{ .shaded = false });
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const hums = (t >= light and t < quiet) or (t >= heavy and t < silent);
        const beat = if (t >= heavy) t - heavy else t -| light;
        if (t >= heavy + 4 and t < silent + 14) figure(c, t);
        const hand = cast.mark("fist", pose);
        const tip = [2]f64{ hand[0] + 15, hand[1] };
        if (t < apart) {
            const shiver = if (hums and beat > 6) @min(3, float(beat - 6) * 0.25) else 0;
            const way: f64 = if (t % 2 == 0) 1 else -1;
            if (shiver >= 1) for ([_]f64{ -1, 1 }) |side| try lab.crab(
                c,
                cast,
                0,
                mob + side * shiver,
                .{
                    .solid = if (side == way) .sand else .orange,
                    .keep = 0.55,
                    .shaded = false,
                },
            );
            try lab.crab(c, cast, t, mob + @round(shiver * 0.4) * way, .{
                .hurt = if (shiver > 0) (t / 3) % 3 else null,
                .solid = if (t == apart - 1) .snow else null,
            });
        } else pieces(c, whole, t - apart);
        if (hums and beat > 4 and pose.frame != 4) {
            const reach = mob - 13 - tip[0];
            const grown = ease.out(.cubic, @min(1, float(beat - 4) / 8));
            const rising = [_]f64{ 3, 3, 4, 6 };
            const bellies = if (t < quiet) 2 else rising[@min(3, (beat - 4) / 6)];
            const stops = if (t < quiet) quiet else silent;
            const ends = lab.part(t, stops - 6, stops);
            wave(c, tip, reach * grown, bellies, if (t < quiet) 7 else 10, t, ends);
        }
        var braced = pose;
        if (t + 10 >= apart and t < silent and t % 4 < 2) braced.x -= 1;
        cyborg_ideas.body(c, cast, braced, null);
        try prongs(c, cast, pose, hand, t, hums);
        for ([_]usize{ light, heavy }, 0..) |at, k| if (since(t, at)) |age| {
            struck(c, .{ poses[at].x + 9, ground - 7 + float(k) * 4 }, age, k == 1);
        };
        if (since(t, apart)) |age| if (age < 5) {
            const r = 10 + float(age) * 5;
            for (0..10) |k| {
                const a = float(k) * 0.628 + 0.2;
                const long = 5 + form_fx.noise(k, 5) * 9 - float(age);
                const x = mob + @cos(a) * r;
                const y = ground - 9 + @sin(a) * r * 0.7;
                c.line(x, y, x + @cos(a) * long, y + @sin(a) * long * 0.7, &.{
                    if (age < 2) .snow else .sand,
                });
            }
        };
    }
}

// two brass prongs out of the open forearm, blurred into four while they sound
fn prongs(
    c: Canvas,
    cast: Cast,
    pose: cyborg_ideas.Pose,
    hand: [2]f64,
    t: usize,
    hums: bool,
) !void {
    if (cyborg_ideas.is(pose.move, "idle")) return;
    _ = cast;
    const grown = @min(1, float(t -| 12) / 5) * (1 - lab.part(t, silent + 8, silent + 14));
    const angles = [_]f64{ -112, 62, 0, -96, 58, -2 };
    const a = std.math.degreesToRadians(angles[pose.frame]);
    const long = 13 * grown;
    if (long < 2) return;
    const ux = @cos(a);
    const uy = @sin(a);
    const swing: f64 = if (hums and t % 2 == 0) 1 else 0;
    for (0..2) |pass| for ([_]f64{ -1, 1 }) |side| {
        const open = 2.5 + swing * 1.2;
        const root = [2]f64{
            hand[0] + ux * 2 - uy * side * 2.5,
            hand[1] + uy * 2 + ux * side * 2.5,
        };
        const end = [2]f64{
            hand[0] + ux * long - uy * side * open,
            hand[1] + uy * long + ux * side * open,
        };
        if (pass == 0) {
            c.line(hand[0], hand[1], root[0], root[1], &.{ .ink, .ink, .ink });
            c.line(root[0], root[1], end[0] + ux, end[1] + uy, &.{ .ink, .ink, .ink, .ink });
        } else {
            c.line(hand[0], hand[1], root[0], root[1], &.{ .orange, .rust });
            c.line(
                root[0],
                root[1],
                end[0],
                end[1],
                if (side < 0) &.{ .snow, .sand } else &.{ .sand, .orange },
            );
        }
    };
}

fn struck(c: Canvas, at: [2]f64, age: usize, hard: bool) void {
    const wide = 8 - float(age) * 2 + @as(f64, if (hard) 4 else 0);
    const high: f64 = if (age % 2 == 0) 3 else 7;
    if (age < 4) form_fx.star(c, at[0], at[1], wide, high, &.{ .snow, .sand });
    lab.chips(c, age, at[0], at[1], .{
        .count = if (hard) 12 else 7,
        .way = -60,
        .fan = 170,
        .speed = if (hard) 3 else 2.2,
        .life = 18,
    });
    if (hard and age < 20) lab.dust(c, age, at[0], ground + 1, 5, .{ .snow, .sand, .rust });
}

// the standing wave: its belly outlines stay, the string beats between them, the knots stand still
fn wave(c: Canvas, from: [2]f64, long: f64, bellies: f64, tall: f64, t: usize, ends: f64) void {
    const now = @cos(float(t) * 1.25);
    var x: f64 = 0;
    while (x < long) : (x += 0.5) {
        const u = x / (mob - 13 - from[0]);
        if (lab.torn(x, 0, 5, ends * 1.1)) continue;
        const env = @sin(u * bellies * std.math.pi) * tall * (0.75 + 0.25 * u) * (1 - ends * 0.5);
        const y = from[1] + (ground - 9 - from[1]) * u;
        const px = from[0] + x;
        for ([_]f64{ -1, 1 }) |side| {
            const rim = y + side * env;
            if (@mod(x, 4) < 2.5) c.put(px, rim, .orange);
            if (@mod(x, 4) < 2.5) c.put(px, rim + side, .rust);
            c.put(px, y + side * env * 0.55 * now, .sand);
        }
        c.put(px, y + env * now + 1, .rust);
        c.put(px, y + env * now, .snow);
        c.put(px, y + env * now - 1, .sand);
        if (@abs(env) < 1.1) {
            c.put(px, y - 1, .snow);
            c.put(px, y + 1, .snow);
        }
    }
}

// the tone drawn in the grass round the crab: blades stand along the lines that do not move
fn figure(c: Canvas, t: usize) void {
    const age = t - heavy - 4;
    const steps = [_][2]f64{ .{ 1, 2 }, .{ 1, 3 }, .{ 1, 4 }, .{ 2, 3 } };
    const mode = steps[@min(3, age / 6)];
    const gone = lab.part(t, silent, silent + 14);
    const grown = @min(1, float(age + 3) / 12);
    const rx = 44 * grown;
    const ry = 21 * grown;
    var y = -ry;
    while (y <= ry) : (y += 1) {
        var x = -rx;
        while (x <= rx) : (x += 1) {
            const u = x / 44 * 1.1;
            const v = y / 21 * 1.1;
            if (std.math.hypot(x / rx, y / ry) > 1 or lab.torn(x, y, 4, gone)) continue;
            const pi = std.math.pi;
            const f = @cos(mode[0] * pi * u) * @cos(mode[1] * pi * v) -
                @cos(mode[1] * pi * u) * @cos(mode[0] * pi * v);
            const px = @round(mob + x);
            const py = @round(ground - 6 + y);
            if (@abs(f) < 0.15) {
                lab.turf(c, px, py, if (t + 2 >= apart and t < apart + 5) .sand else .lime);
                lab.turf(c, px, py + 1, .navy);
            } else if (@abs(f) > 1.1 and Canvas.keep_at(px, py + float(t % 2), 0.3)) {
                lab.turf(c, px, py, .navy);
            }
        }
    }
}

const seeds = [_][2]f64{
    .{ -9, -13 }, .{ -8, -7 }, .{ -1, -11 }, .{ 5, -10 },
    .{ -2, -5 },  .{ 5, -5 },  .{ -6, -1 },  .{ 9, -2 },
};

// the crab taken apart like a drawing of a machine: every part hangs in its place and hums, and
// when the tone stops they drop
fn pieces(c: Canvas, whole: Canvas, age: usize) void {
    const falls = silent - apart;
    const open = ease.out(.quart, @min(1, float(age + 1) / 7));
    if (age < falls + 24) form_fx.shade(c, mob, ground + 1, 7 + open * 6);
    for (seeds, 0..) |seed, k| {
        const down = float(age -| (falls + k % 3));
        const hum: f64 = if (age < falls) (if ((age + k) % 2 == 0) 0.6 else -0.6) else 0;
        const base = [2]f64{
            mob + seed[0] * (1 + open * 0.95),
            ground - 9 + (seed[1] + 7) * (1 + open * 1.5) - open * 5,
        };
        const lowest = ground + 1 + float(k % 3);
        const drop = down * down * 0.22;
        var y0 = base[1] + drop;
        if (y0 > lowest - 2) y0 = lowest - 2 - @abs(@sin(down * 0.55)) * 5 * @max(0, 1 - down / 14);
        const gone = (down - 16) / 10;
        var y: f64 = ground - 20;
        while (y < ground + 2) : (y += 1) {
            var x: f64 = mob - 16;
            while (x < mob + 16) : (x += 1) {
                const index = whole.index_at(x, y) orelse continue;
                if (index == 0) continue;
                const own = nearest(x - mob, y - ground);
                if (own != k or lab.torn(x, y, 2, gone)) continue;
                const px = base[0] + hum + x - mob - seed[0];
                const py = y0 + y - ground - seed[1];
                c.put_raw(px, @min(py, lowest + 2), if (age < 2) lab.index_of(.snow) else index);
            }
        }
        if (age < falls and age > 3) {
            const from = lab.mix_at(.{ mob, ground - 9 }, base, 0.35);
            const to = lab.mix_at(.{ mob, ground - 9 }, base, 0.62);
            c.line(from[0], from[1], to[0], to[1], &.{if ((age + k) % 4 < 2) .sand else .orange});
        }
    }
    if (since(age, falls + 6)) |landed| if (landed < 20) {
        lab.dust(c, landed, mob, ground + 2, 5, .{ .snow, .sand, .rust });
    };
}

fn nearest(x: f64, y: f64) usize {
    var best: usize = 0;
    var least: f64 = 1000;
    for (seeds, 0..) |seed, k| {
        const d = std.math.hypot(x - seed[0], y - seed[1]);
        if (d < least) {
            least = d;
            best = k;
        }
    }
    return best;
}
