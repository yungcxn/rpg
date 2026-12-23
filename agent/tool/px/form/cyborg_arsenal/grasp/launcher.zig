//! the launcher: a breech on his sleeve; the caught foe is the shell, the shot throws him back

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const palm_parts = @import("palm_parts.zig");
const iron_foot = @import("iron_foot.zig");
const tossed = @import("tossed.zig");

const float = palm_parts.float;
const ground = palm_parts.ground;
const part = palm_parts.part;
const Cast = palm_parts.Cast;
const Color = palm_parts.Color;
const Key = cyborg_ideas.Key;
const shell = "bare_hn_shell";
const carry = "bare_hn_carry";
const high = -0.96;

const flames = [3][4]Color{
    .{ .snow, .sand, .peach, .rust },
    .{ .snow, .sky, .blue, .navy },
    .{ .snow, .sand, .orange, .red },
};

const Shot = struct { t: usize = 999, at: [2]f64 = .{ 0, 0 }, aim: f64 = 0, big: f64 = 0 };

/// what the machine does from a frame on
const Beat = struct { t: usize, do: enum { snap, ram, notch, fire, lob, shove, land } };

const Scene = struct {
    level: usize,
    keys: []const Key,
    beats: []const Beat,
    foes: [5]tossed.Foe,
    start: f64 = 40,
    big: ?tossed.Big = null,
    next_load: usize = 0,
    /// where the high shells come down, in turn
    marks: []const f64 = &.{},
};

const Gun = struct {
    aim: f64,
    drawn: f64,
    open: f64,
    level: usize,
    lit: bool,
    /// how far it is unfolded out of his arm
    out: f64 = 1,
};

/// the sleeve: a dark barrel in brass bands, the piston out behind it, two claws at the muzzle
fn breech(c: Canvas, root: [2]f64, gun: Gun) [2]f64 {
    const heel = palm_parts.polar(root, gun.aim, -5);
    const mouth = palm_parts.polar(root, gun.aim, -3 + 13 * gun.out);
    const knob = palm_parts.polar(heel, gun.aim, -2 - gun.drawn);
    const fire = &flames[gun.level - 1];
    c.line(heel[0], heel[1], knob[0], knob[1], &.{ .ink, .sky, .snow, .ink });
    c.disc(knob[0], knob[1], 2.6, .ink, 1);
    c.disc(knob[0], knob[1], 1.6, if (gun.drawn > 2) fire[1] else .orange, 1);
    c.line(heel[0], heel[1], mouth[0], mouth[1], &.{
        .ink, .blue, .sky, .blue, .navy, .navy, .ink,
    });
    for ([3]f64{ -4, 2, 8 }) |d| {
        if (d > 13 * gun.out - 4) continue;
        const a = palm_parts.polar(root, gun.aim, d);
        const b = palm_parts.polar(root, gun.aim, d + 1.4);
        const band: []const Color = if (gun.lit and d > -4)
            &.{ .ink, fire[0], fire[1], fire[1], fire[2], fire[2], .ink }
        else
            &.{ .ink, .sand, .sand, .orange, .orange, .rust, .ink };
        c.line(a[0], a[1], b[0], b[1], band);
    }
    if (gun.out > 0.5) for ([2]f64{ -1, 1 }) |side| {
        const far = 5 * gun.out;
        const joint = palm_parts.polar(mouth, gun.aim + side * std.math.pi / 2.0, 3);
        const knuckle = palm_parts.polar(joint, gun.aim + side * (0.35 + gun.open * 0.7), far);
        const tip = palm_parts.polar(knuckle, gun.aim - side * (0.5 - gun.open * 0.7), far);
        c.line(joint[0], joint[1], knuckle[0], knuckle[1], &.{ .ink, .sand, .orange, .ink });
        c.line(knuckle[0], knuckle[1], tip[0], tip[1], &.{ .ink, .snow, .sky, .ink });
    };
    return mouth;
}

/// the shot: one cone out of the muzzle with a front of teeth, then the level's own rest: smoke
/// that is pushed on and curls up, blue sparks, one flame that tears in three
fn flash(c: Canvas, at: [2]f64, muzzle: [2]f64, shot: Shot, age: usize, level: usize) void {
    const fire = &flames[level - 1];
    const aim = shot.aim;
    const size = shot.big;
    // he is thrown back, the cone keeps to the muzzle while it lasts
    const from = if (age < 3) muzzle else at;
    const gap = std.math.hypot(at[0] - from[0], at[1] - from[1]);
    if (age < 5) palm_parts.burst(c, from, age, .{
        .long = size * 1.9 + gap,
        .high = size * 0.62,
        .angle = aim,
        .seed = 3 + level,
        .ramp = fire.*,
    });
    switch (level) {
        1 => for (0..3) |k| {
            if (age < 2) break;
            const pushed = 5 + float(k) * 7 + 9 * (1 - @exp(-float(age) / 5));
            const p = palm_parts.polar(at, aim, pushed);
            const curl = float(age) * (0.3 + 0.22 * float(k)) + 2 * float(k % 2);
            kit.puff(c, p[0], p[1] - curl, 3.4 + float(k % 2), age, 8 + 3 * float(k), k + 3);
        },
        2 => kit.sparks(c, at, age, 7, .{
            .n = 9,
            .aim = std.math.radiansToDegrees(aim),
            .fan = 40,
            .speed = 7,
            .life = 13,
            .colors = fire,
        }),
        else => torn(c, at, aim, age, size),
    }
}

/// one tongue of flame that runs on from the muzzle and tears in three
fn torn(c: Canvas, at: [2]f64, aim: f64, age: usize, size: f64) void {
    // gone while its pieces are still flames, never down to dots
    if (age < 3 or age > 7) return;
    const past = float(age - 3);
    for (@as(usize, if (age > 6) 1 else 0)..3) |k| {
        const own = float(k);
        const apart = past * (0.7 + 0.7 * own);
        const root = palm_parts.polar(at, aim, size * (0.3 + 0.55 * own) + apart);
        const long = size * (1.25 - 0.2 * own) * (1 - past / 12);
        const curls = aim - (0.08 + 0.05 * past) * (0.4 + own * 0.6);
        iron_foot.tongue(c, .{ root[0], root[1] - past * 0.35 * own }, curls, long);
    }
}

/// a strike on the ground: the burst, a crater, and the level's own rest
fn strike(c: Canvas, x: f64, age: usize, level: usize, size: f64) void {
    kit.burst(c, .{ x, ground - 5 }, age, 5, size, &flames[level - 1]);
    if (age > 32) return;
    const grown = size * @min(1, float(age + 1) / 3);
    palm_parts.cracks(c, x, grown, 5 + level, 4, 1.7 - float(age) / 18);
    palm_parts.puff(c, age, .{ x - 8, ground + 1 }, 2, .{ .push = -3, .size = 5 });
    palm_parts.puff(c, age, .{ x + 8, ground + 1 }, 7, .{ .push = 3, .size = 5 });
    kit.clods(c, .{ x, ground }, age, 12, .{ .n = 5 + level, .up = 3.2, .grass = level == 1 });
    if (level == 2) kit.sparks(c, .{ x, ground - 3 }, age, 5, .{
        .n = 10,
        .aim = -90,
        .fan = 75,
        .speed = 6,
        .life = 14,
        .colors = &flames[1],
    });
    if (level == 3) iron_foot.stamp(c, x, age, 3);
}

/// the sleeve springs out of his arm at the first move and folds in before he stands again
fn unfolded(poses: []const cyborg_ideas.Pose, t: usize) f64 {
    const steps = [_]f64{ 0.3, 0.6, 0.85 };
    for (steps, 1..) |out, n| {
        const before = t < n or cyborg_ideas.is(poses[t - n].move, "idle");
        const after = t + n < poses.len and cyborg_ideas.is(poses[t + n].move, "idle");
        if (before or after) return out;
    }
    return 1;
}

fn done(beats: []const Beat, t: usize, comptime what: @TypeOf(@as(Beat, undefined).do)) ?usize {
    var last: ?usize = null;
    for (beats) |beat| if (beat.do == what and beat.t <= t) {
        last = t - beat.t;
    };
    return last;
}

fn play(cast: Cast, out: []Canvas, scene: Scene) !void {
    const level = scene.level;
    const poses = cyborg_ideas.plan(scene.start, scene.keys);
    var foes = scene.foes;
    var big = scene.big;
    var loaded: ?usize = null;
    var flat: ?struct { who: usize, hits: usize } = null;
    var lobbed: ?struct { who: usize, from: f64, t: usize, mark: usize } = null;
    var marks: usize = 0;
    var shots: [6]Shot = @splat(.{});
    var fired: usize = 0;
    var lands: [6]struct { t: usize = 999, x: f64 = 0, size: f64 = 0 } = @splat(.{});
    var landed: usize = 0;
    // where he takes the next one: a small one thrown up by the first shot comes down there
    const next_load = scene.next_load;
    const load_x = poses[next_load].x + 27;
    var drawn: f64 = 0;
    var sink: f64 = 0;
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const acting = !cyborg_ideas.is(pose.move, "idle");
        const kneels = cyborg_ideas.is(pose.move, shell) and (pose.frame == 3 or pose.frame == 4);
        const flung = cyborg_ideas.is(pose.move, shell) and pose.frame == 5;
        const lift: f64 = if (flung) 1 + 9 * @sin(std.math.pi * part(t, t - pose.age, 11)) else 0;
        const mark = if (acting) cast.mark("paul", pose) else .{ pose.x, ground - 10 };
        const root: [2]f64 = .{ mark[0], mark[1] - lift };
        const low = big != null and kneels;
        const raised: f64 = if (low) -0.45 else high;
        const level_aim: f64 = if (flung) -0.25 else 0;
        const aim = if (kneels) raised else level_aim;
        const muzzle = palm_parts.polar(root, aim, 18);
        var pull: f64 = 0;
        for (scene.beats) |beat| {
            if (beat.t == t) switch (beat.do) {
                .snap => for (&foes, 0..) |*foe, k| {
                    if (loaded != null or foe.gone or @abs(foe.x - muzzle[0]) > 22) continue;
                    loaded = k;
                    if (flat) |own| if (own.who == k) {
                        flat = null;
                    };
                    foe.jolt();
                },
                .ram => if (loaded) |own| for (&foes, 0..) |*foe, k| {
                    if (k == own) foe.jolt() else if (!foe.gone and foe.x - foes[own].x < 34)
                        foe.hit(1.6 + 0.4 * float(level), 1.8);
                },
                .fire => if (loaded) |own| {
                    foes[own].hold(muzzle[0] + 6, 5, 0);
                    foes[own].step();
                    foes[own].hit(7.5, 0.5);
                    foes[own].turn = 0.6;
                    flat = .{ .who = own, .hits = 0 };
                    loaded = null;
                },
                .lob => if (loaded) |own| {
                    lobbed = .{ .who = own, .from = muzzle[0], .t = t, .mark = marks };
                    marks += 1;
                    loaded = null;
                },
                .shove => if (big) |*wall| {
                    // the blow lands on it where it stands, it gives way a frame later
                    wall.hit(if (drawn > 8) 9 else 5);
                    wall.x -= wall.vx;
                },
                .notch, .land => {},
            };
            if (beat.do == .fire or beat.do == .lob or beat.do == .shove) if (beat.t == t) {
                shots[fired] = .{ .t = t, .at = muzzle, .aim = aim, .big = 9 + drawn * 0.6 };
                fired += 1;
                drawn = 0;
            };
            if (beat.do == .notch and beat.t <= t and t < beat.t + 3) pull = 1.6;
            if (beat.do == .ram and beat.t > t and beat.t < t + 5) pull = 2;
            if (beat.do == .ram and beat.t == t) drawn = 0;
        }
        drawn += pull;
        const shot_age = if (fired > 0) t - shots[fired - 1].t else 99;
        if (loaded) |own| {
            const snap = part(t, t - (done(scene.beats, t, .snap) orelse 0), 4);
            const at = palm_parts.polar(muzzle, aim, 4);
            const shake: f64 = if (drawn > 3) float(t % 2) else 0;
            foes[own].hold(
                palm_parts.mix(foes[own].x, at[0] + shake, snap),
                palm_parts.mix(foes[own].lift, @max(0, ground - 8 - at[1]), snap),
                aim,
            );
            // the shell shoves who stands in his way
            if (cyborg_ideas.is(pose.move, carry)) for (&foes, 0..) |*foe, k| {
                if (k == own or foe.gone or foe.lift > 2) continue;
                if (@abs(foe.x - foes[own].x) < 19) foe.hit(2.6, 1.1);
            };
        }
        if (flat) |*own| {
            const body = foes[own.who];
            for (&foes, 0..) |*foe, k| {
                if (k == own.who or foe.gone or foe.flash > 0 or @abs(foe.vx) > 1.2) continue;
                if (body.x < foe.x - 14 or body.x > foe.x + 14) continue;
                own.hits += 1;
                // the burst goes off behind the first, who falls where he can be loaded next
                const near = level == 3 and own.hits == 1 and t < next_load;
                foe.hit(2.4, 2.8 + 0.5 * float(k % 2));
                if (near) foe.throw_to(load_x, next_load - t);
                lands[landed % 6] = .{ .t = t, .x = foe.x, .size = 13 + 3 * float(level) };
                landed += 1;
                var more = false;
                for (foes, 0..) |other, n| if (n != own.who and n != k and !other.gone) {
                    if (other.x > foe.x and other.x < 170) more = true;
                };
                if (own.hits < level and more) continue;
                foes[own.who].hit(-0.8, 2.6);
                if (level == 1 and t < next_load) foes[own.who].throw_to(load_x, next_load - t);
                foes[own.who].gone = level == 3;
                flat = null;
                break;
            }
        }
        if (lobbed) |own| {
            const to = scene.marks[own.mark];
            const foe = &foes[own.who];
            const up = t - own.t;
            const air = 20;
            const x = palm_parts.mix(own.from, to, part(t, own.t, air));
            const y: f64 = if (up < 11) 14 + 8 * float(up) else 6 + 9 * float(air - @min(air, up));
            foe.hold(if (up < 11) own.from + 5 * float(up) else to, y, 0.5 * float(up));
            const wide = 3 + 5 * part(t, own.t + 8, 12);
            c.disc(x, ground + 1, wide * 0.5, .navy, 1);
            c.line(x - wide, ground + 1, x + wide, ground + 1, &.{ .navy, .ink, .navy });
            if (up >= 11 or up < 5) for (0..3) |k| {
                const back: f64 = if (up < 5) high + std.math.pi else palm_parts.up;
                const at: [2]f64 = .{ foe.x - 5 + 5 * float(k), ground - 8 - y };
                palm_parts.blade(c, at, back, 24, 5, flames[level - 1][2]);
                palm_parts.blade(c, at, back, 17, 2.6, flames[level - 1][1]);
            };
            if (up == air) {
                lobbed = null;
                foe.hold(to, 0, 0);
                foe.step();
                // the far one of the second level skips on once
                const skips = level == 2 and own.mark == 1;
                foe.hit(if (skips) 3.2 else 0.8, if (skips) 3 else 1.6);
                // the first strike parts the row, so that each stands alone for the second
                if (own.mark == 0) foe.throw_to(to + if (level == 1) @as(f64, 43) else 19, 15);
                const size = 15 + 4 * float(level) + 5 * float(own.mark);
                lands[landed % 6] = .{ .t = t, .x = to, .size = size };
                landed += 1;
                if (skips) flat = .{ .who = own.who, .hits = 1 };
                for (&foes, 0..) |*near, k| {
                    if (k == own.who or near.gone or @abs(near.x - to) > size) continue;
                    const off = near.x - to;
                    near.hit((off + 1) * 0.1, 2.6 + 0.4 * float(level));
                    if (own.mark == 0 and off > -10) near.throw_to(
                        to + if (off < 10) @as(f64, -4) else 42,
                        15 + 2 * level,
                    );
                    // only the shell and who it falls on flash, the rest keep their colours
                    if (@abs(off) > 12) near.flash = 0;
                }
            }
        }
        for (&foes) |*foe| foe.step();
        if (big) |*wall| {
            wall.step();
            sink += ((if (fired == 2 and shot_age < 26) @as(f64, 7) else 0) - sink) * 0.25;
            try iron_foot.kneeler(c, cast, wall.*, sink);
        }
        for (lands) |own| if (palm_parts.since(t, own.t)) |age|
            strike(c, own.x, age, level, own.size);
        for (foes, 0..) |foe, k| if (loaded != k) {
            if (flat) |own| if (own.who == k) for (0..3) |n| {
                const at: [2]f64 = .{ foe.x - 5, ground - 13 - foe.lift + 5 * float(n) };
                const long = 20 + 5 * float(level) - 6 * float(n % 2);
                palm_parts.blade(c, at, palm_parts.left, long, 5, flames[level - 1][2]);
                palm_parts.blade(c, at, palm_parts.left, long * 0.7, 3, flames[level - 1][1]);
                palm_parts.blade(c, at, palm_parts.left, long * 0.4, 1.6, .snow);
            };
            foe.show(c, cast, t + 5 * k);
        };
        if (acting) {
            _ = palm_parts.man(c, cast, pose, .{ .lift = lift });
            const kicked: f64 = if (shot_age < 7) 4 - 0.6 * float(shot_age) else 0;
            const sleeve = palm_parts.polar(root, aim, -kicked);
            _ = breech(c, sleeve, .{
                .aim = aim,
                .drawn = drawn,
                .open = if (loaded == null) 1 else 0.35,
                .level = level,
                .lit = drawn > 3 or shot_age < 8,
                .out = unfolded(&poses, t),
            });
        } else cyborg_ideas.body(c, cast, pose, null);
        if (loaded) |own| foes[own].show(c, cast, t);
        for (shots[0..fired]) |shot| flash(c, shot.at, muzzle, shot, t - shot.t, level);
        for (scene.beats) |beat| if (palm_parts.since(t, beat.t)) |age| switch (beat.do) {
            .snap => kit.click(c, muzzle, age, .snow),
            .notch => kit.click(c, palm_parts.polar(root, aim, -8 - drawn), age, .snow),
            .ram => if (age < 6) palm_parts.burst(c, .{ muzzle[0] + 14, muzzle[1] }, age, .{
                .long = 14 + 4 * float(level),
                .high = 7 + float(level),
                .ramp = flames[level - 1],
            }),
            .fire, .lob, .shove => if (age < 20) {
                const dust: [2]f64 = .{ pose.x + 4, ground + 1 };
                palm_parts.puff(c, age, dust, 9, .{ .push = 2, .size = 3.4 });
                if (beat.do != .lob) tossed.furrows(c, poses[beat.t].x, pose.x - 4, age, 2);
            },
            .land => palm_parts.puff(c, age, .{ pose.x - 5, ground + 1 }, 4, .{ .push = -2.6 }),
        };
    }
}

fn row(comptime spots: []const f64) [5]tossed.Foe {
    var out: [5]tossed.Foe = @splat(.{ .x = 0, .gone = true });
    for (spots, 0..) |x, k| out[k] = .{ .x = x };
    return out;
}

pub fn light(comptime level: usize) fn (Cast, []Canvas) anyerror!void {
    const keys = [_]Key{
        .{ .move = "idle", .hold = 5 },
        .{ .move = shell, .frame = 0, .hold = 6, .go = 14, .out = .cubic },
        .{ .move = shell, .frame = 1, .hold = 10, .go = -3 },
        .{ .move = shell, .frame = 0, .hold = 6, .go = 4 },
        .{ .move = shell, .frame = 1, .hold = 11, .go = -2 },
        .{ .move = shell, .frame = 2, .hold = 11, .go = -15, .out = .quart },
        .{ .move = shell, .frame = 6, .hold = 5, .go = 3 },
        .{ .move = carry, .frame = 0, .hold = 4, .go = if (level == 3) 9 else 20 },
        .{ .move = shell, .frame = 0, .hold = 6, .go = if (level == 3) 12 else 30, .out = .cubic },
    } ++ [_]Key{
        .{ .move = carry, .frame = 0, .hold = 4, .go = 3 },
        .{ .move = carry, .frame = 1, .hold = 4, .go = 3 },
        .{ .move = carry, .frame = 2, .hold = 4, .go = 3 },
        .{ .move = carry, .frame = 3, .hold = 4, .go = 3 },
        .{ .move = carry, .frame = 0, .hold = 4, .go = 4 },
        .{ .move = carry, .frame = 1, .hold = 4, .go = 4 },
        .{ .move = shell, .frame = 1, .hold = 6, .go = -1 },
        .{ .move = shell, .frame = 2, .hold = 11, .go = -15, .out = .quart },
        .{ .move = shell, .frame = 6, .hold = 5 },
        .{ .move = "idle", .hold = 20 },
    };
    return struct {
        fn draw(cast: Cast, out: []Canvas) anyerror!void {
            try play(cast, out, .{
                .level = level,
                .keys = &keys,
                .beats = &.{
                    .{ .t = 9, .do = .snap },  .{ .t = 22, .do = .ram },
                    .{ .t = 38, .do = .fire }, .{ .t = 62, .do = .snap },
                    .{ .t = 94, .do = .fire },
                },
                .foes = row(&.{ 66, 88, 108, 130 }),
                .start = 28,
                .next_load = 62,
            });
        }
    }.draw;
}

pub fn heavy(comptime level: usize) fn (Cast, []Canvas) anyerror!void {
    // every notch presses him down a little, he comes up under the load
    const teeth = ([3][]const usize{ &.{70}, &.{ 65, 73 }, &.{ 62, 68, 74 } })[level - 1];
    comptime var held: []const Key = &.{};
    comptime var from: usize = 55;
    inline for (teeth) |tooth| {
        held = held ++ [_]Key{
            .{ .move = shell, .frame = 3, .hold = tooth - from },
            .{ .move = shell, .frame = 4, .hold = 3, .go = -1 },
        };
        from = tooth + 3;
    }
    held = held ++ [_]Key{.{ .move = shell, .frame = 3, .hold = 82 - from }};
    const keys = [_]Key{
        .{ .move = "idle", .hold = 5 },
        .{ .move = shell, .frame = 0, .hold = 6, .go = 14, .out = .cubic },
        .{ .move = shell, .frame = 3, .hold = 10, .go = -2, .out = .cubic },
        .{ .move = shell, .frame = 4, .hold = 10, .go = -2, .out = .cubic },
        .{ .move = shell, .frame = 6, .hold = 9 },
        .{ .move = carry, .frame = 1, .hold = 4, .go = 6 },
        .{ .move = shell, .frame = 0, .hold = 6, .go = 14, .out = .cubic },
        .{ .move = shell, .frame = 3, .hold = 5, .go = -2, .out = .cubic },
    } ++ held ++ [_]Key{
        .{ .move = shell, .frame = 4, .hold = 14, .go = -4, .out = .cubic },
        .{ .move = shell, .frame = 6, .hold = 8 },
        .{ .move = "idle", .hold = 30 },
    };
    comptime var beats: []const Beat = &.{
        .{ .t = 9, .do = .snap },  .{ .t = 21, .do = .lob },
        .{ .t = 53, .do = .snap }, .{ .t = 82, .do = .lob },
    };
    inline for (teeth) |tooth| beats = beats ++ [_]Beat{.{ .t = tooth, .do = .notch }};
    const all_keys = keys;
    const all_beats = beats;
    return struct {
        fn draw(cast: Cast, out: []Canvas) anyerror!void {
            try play(cast, out, .{
                .level = level,
                .keys = all_keys,
                .beats = all_beats,
                .foes = row(&.{ 78, 95, 122, 143 }),
                .marks = &.{ 122, 124 + 6 * float(level) },
            });
        }
    }.draw;
}

/// too big for the claws: the piston is set on its body and thrown out; he flies back
pub fn shoved(cast: Cast, out: []Canvas) anyerror!void {
    const keys = [_]Key{
        .{ .move = "idle", .hold = 5 },
        .{ .move = shell, .frame = 0, .hold = 15, .go = 30, .out = .quart },
        .{ .move = shell, .frame = 5, .hold = 11, .go = -36, .out = .cubic },
        .{ .move = shell, .frame = 6, .hold = 7, .go = -3, .out = .cubic },
        .{ .move = carry, .frame = 0, .hold = 4, .go = 13 },
        .{ .move = carry, .frame = 2, .hold = 4, .go = 14 },
        .{ .move = shell, .frame = 0, .hold = 6, .go = 19, .out = .cubic },
        .{ .move = shell, .frame = 3, .hold = 27, .go = 1 },
        .{ .move = shell, .frame = 5, .hold = 11, .go = -46, .out = .cubic },
        .{ .move = shell, .frame = 6, .hold = 9, .go = -4, .out = .cubic },
        .{ .move = "idle", .hold = 40 },
    };
    try play(cast, out, .{
        .level = 2,
        .keys = &keys,
        .beats = &.{
            .{ .t = 9, .do = .notch },  .{ .t = 19, .do = .shove }, .{ .t = 31, .do = .land },
            .{ .t = 58, .do = .notch }, .{ .t = 65, .do = .notch }, .{ .t = 72, .do = .notch },
            .{ .t = 78, .do = .shove }, .{ .t = 90, .do = .land },
        },
        .foes = row(&.{}),
        .start = 58,
        .big = .{ .x = 108 },
    });
}
