//! heavy c, the borrowed claw: the held foe is turned on its own, its claw strikes, its shell takes

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const palm_parts = @import("palm_parts.zig");
const tossed = @import("tossed.zig");
const aftermath = @import("aftermath.zig");
const grasp_thrower = @import("thrower.zig");
const rally = @import("rally.zig");
const bang_rows = @import("bang_rows.zig");

const float = palm_parts.float;
const ground = palm_parts.ground;
const Key = cyborg_ideas.Key;
const guard = "bare_hn_guard";
const carry = "bare_hn_carry";

/// the presses on the lifted claw, the blow its shell takes, the shot
const Run = struct { presses: []const usize, struck: usize, loose: usize };
const runs = [3]Run{
    .{ .presses = &.{36}, .struck = 70, .loose = 80 },
    .{ .presses = &.{ 32, 52 }, .struck = 78, .loose = 88 },
    .{ .presses = &.{ 30, 47, 64 }, .struck = 84, .loose = 94 },
};
const grabbed = 8;
/// it lifts its claw, then shivers: the moment to press
const lifts = 11;
const shivers = 5;
const reach = 21;

fn keys_of(comptime run: Run) []const Key {
    var all: []const Key = &.{
        .{ .move = "idle", .frame = 0, .hold = 4 },
        .{ .move = "bare_hn_club", .frame = 0, .hold = 6, .go = 8, .out = .cubic },
        .{ .move = guard, .frame = 1, .hold = 6, .go = -2 },
    };
    var t: usize = 16;
    for (run.presses) |press| {
        all = all ++ steps(press - 4 - t) ++ [_]Key{
            .{ .move = guard, .frame = 1, .hold = 4, .go = -4, .out = .cubic },
            .{ .move = guard, .frame = 2, .hold = 7, .go = 9, .out = .cubic },
            .{ .move = guard, .frame = 0, .hold = 3, .go = -2 },
        };
        t = press + 10;
    }
    return all ++ steps(run.struck - 6 - t) ++ [_]Key{
        .{ .move = guard, .frame = 0, .hold = 6 },
        .{ .move = guard, .frame = 3, .hold = 6, .go = -9, .out = .cubic },
        .{ .move = guard, .frame = 1, .hold = run.loose - run.struck - 6 },
        .{ .move = "bare_hn_hurl", .frame = 0, .hold = 8, .go = 9, .out = .cubic },
        .{ .move = "bare_hn_hurl", .frame = 1, .hold = 8, .go = -2 },
        .{ .move = "idle", .frame = 0, .hold = 10 },
    };
}

fn steps(comptime long: usize) []const Key {
    var all: []const Key = &.{};
    for (0..long / 4) |k| all = all ++ [_]Key{
        .{ .move = carry, .frame = k % 4, .hold = if (k == 0) 4 + long % 4 else 4, .go = 2 },
    };
    return all;
}

pub fn heavy(comptime level: usize, comptime walled: bool) fn (
    cyborg_ideas.Cast,
    []Canvas,
) anyerror!void {
    return struct {
        const keys = keys_of(runs[level - 1]);
        fn draw(cast: cyborg_ideas.Cast, out: []Canvas) anyerror!void {
            try holding(cast, out, level, keys, walled);
        }
    }.draw;
}

fn holding(
    cast: cyborg_ideas.Cast,
    out: []Canvas,
    level: usize,
    keys: []const Key,
    walled: bool,
) !void {
    const run = runs[level - 1];
    const bites = run.presses.len;
    const poses = cyborg_ideas.plan(24, keys);
    var held: tossed.Foe = .{ .x = 50 };
    var foes: [5]tossed.Foe = @splat(.{ .x = 0, .gone = true });
    const stands = poses[run.struck].x + reach;
    // one for each bite, one that strikes the shell, one behind it
    var due: [5]usize = @splat(run.struck - 14);
    for (0..bites + 2) |k| foes[k] = .{ .x = 0, .gone = walled };
    for (run.presses, 0..) |press, k| due[k] = press - 5;
    var big: tossed.Big = .{ .x = poses[run.presses[bites - 1]].x + reach + 32 };
    var flight: rally.Flight = .{
        .from = run.loose,
        .long = 11,
        .a = .{ poses[run.loose].x + 24, 4 },
        .b = .{ if (level == 1) stands + 60 else 215, 4 },
        .high = 1,
    };
    var broke: ?struct { t: usize, at: [2]f64 } = null;
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const acting = t >= 4 and t < run.loose + 16;
        const root = if (acting) cast.mark("paul", pose) else .{ pose.x, ground - 12 };
        for (foes[0..], 0..) |*foe, k| {
            if (k >= bites + 2 or foe.gone or foe.hurt > 0 or foe.vx != 0) continue;
            const place = if (k < bites)
                poses[run.presses[k]].x + reach + 27
            else
                stands + 21 + 23 * float(k - bites);
            foe.x = place + 1.5 * float(due[k] -| t);
            foe.walks = t < due[k];
            if (k == bites) foe.jab = blow_of(t, run.struck);
        }
        held.jab = null;
        held.rim = null;
        var ripe: ?usize = null;
        if (t >= grabbed and t < run.loose) {
            const near = palm_parts.part(t, grabbed, 5);
            const turns = palm_parts.part(t, grabbed + 3, 6);
            var at = [2]f64{ root[0] + reach - 5, 3 };
            for (run.presses) |press| {
                if (t + lifts >= press and t < press) {
                    held.jab = if (t + shivers >= press) 1 else 0;
                    if (t + shivers >= press) ripe = t + shivers - press;
                    at[0] -= 4 * palm_parts.part(t, press - 4, 4);
                }
                if (t >= press and t < press + 8) {
                    held.jab = if (t < press + 5) 2 else 3;
                    at[0] += 5;
                }
            }
            if (palm_parts.since(t, run.struck)) |age| {
                held.rim = grasp_thrower.accents[level - 1][if (age % 4 < 2) 0 else 2];
                at[0] += if (age < 3) @as(f64, -4) else -2;
            }
            held.hold(
                palm_parts.mix(held.x, at[0], near),
                at[1] * near + 5 * @sin(turns * std.math.pi),
                std.math.pi * turns,
            );
            held.hurt = if (held.jab == null and t >= run.struck) 12 else 0;
        }
        if (t == run.struck) held.flash = 1;
        // it steps up until its hammer reaches the shell
        if (walled and t < run.struck and t + 22 >= run.struck)
            big.x += std.math.clamp(stands + 23 - big.x, -1, 1);
        for (run.presses, 0..) |press, k| if (t == press + 1) {
            if (walled) big.hit(1.2) else foes[k].hit(3.6 + 0.5 * float(level), 3 + 0.4 * float(k));
        };
        if (t == run.loose and walled) {
            flight.b[0] = big.x - 12;
            flight.long = 4;
        }
        const flies = t >= run.loose and t < run.loose + flight.long;
        if (flies) {
            const at = rally.along(flight, t + 1);
            held.hold(at[0], at[1], std.math.pi + float((t - run.loose) / 2) * std.math.tau / 4.0);
            held.hurt = 12;
            for (&foes, 0..) |*foe, k| if (!foe.gone and foe.vx < 3 and foe.x < at[0] + 12) {
                foe.jab = null;
                foe.hit(4 + 0.6 * float(level), 2.8 + 0.6 * float(k % 3));
            };
        }
        if (t == run.loose + flight.long and (walled or level == 3)) {
            broke = .{ .t = t, .at = .{ if (walled) big.x - 9 else held.x, ground - 12 } };
            held.gone = true;
            if (walled) big.hit(7);
        } else if (t == run.loose + flight.long) held.hit(3, 2.4);
        for (&foes) |*foe| foe.step();
        big.step();
        const was = held;
        held.step();

        if (palm_parts.since(t, run.struck)) |age| {
            tossed.furrows(c, stands - 14, stands - 24, age, 2);
        }
        if (palm_parts.since(t, run.loose)) |age|
            tossed.furrows(c, flight.a[0], flight.b[0], age, level);
        if (walled) try hammering(c, cast, big, t, run.struck) else for (foes, 0..) |foe, k|
            foe.show(c, cast, t + 5 * k);
        if (flies) rally.trail(c, was, flight, t, level, level);
        if (acting) {
            const arm = palm_parts.man(c, cast, pose, .{});
            const holds = t >= grabbed and t < run.loose;
            const ahead = [2]f64{ arm[0] + 15, arm[1] + 2 };
            const free = if (flies) ahead else cast.mark("fist", pose);
            const at_body = [2]f64{ was.x - 9, ground - 8 - was.lift };
            const grip = if (holds) at_body else free;
            palm_parts.machine(c, arm, grip, .{
                .rows = if (holds or flies) palm_parts.fist else palm_parts.palm,
            });
        } else cyborg_ideas.body(c, cast, pose, null);
        was.show(c, cast, t);
        if (ripe) |age| glint(c, .{ was.x + 9, ground - 17 - was.lift }, age);
        for (run.presses, 0..) |press, k| if (palm_parts.since(t, press)) |age| {
            const at = [2]f64{ poses[press + 3].x + reach + 17, ground - 11 };
            jaws(c, at, age, level, k);
            const strong = 0.8 + 0.3 * float(k);
            const tip = [2]f64{ at[0] + 8, at[1] };
            if (age > 0) aftermath.bits(c, tip, age - 1, k * 7 + 2, level, strong);
            palm_parts.puff(c, age, .{ at[0], ground + 1 }, k, .{ .push = 1.8, .size = 3 });
        };
        if (palm_parts.since(t, run.struck)) |age| {
            const at = [2]f64{ stands + 9, ground - 12 };
            taken(c, at, age, level, walled);
            if (t < run.loose) kept(c, was, t, level);
        }
        if (broke) |own| if (palm_parts.since(t, own.t)) |age| {
            kit.burst(c, own.at, age, 4, 24, grasp_thrower.accents[level - 1]);
            grasp_thrower.broken(c, own.at, age, level);
            aftermath.bits(c, own.at, age, 9, level, 1.6);
        };
    }
}

/// its own blow on the shell: the lifted claw, the shiver, the snap
fn blow_of(t: usize, struck: usize) ?usize {
    if (t + 12 < struck or t > struck + 9) return null;
    if (t >= struck) return @min(3, 2 + (t - struck) / 5);
    return if (t + 5 < struck) 0 else 1;
}

/// four long rays on the lifted claw: now
fn glint(c: Canvas, at: [2]f64, age: usize) void {
    const long = ([5]f64{ 2, 4, 6, 4, 2 })[@min(4, age)];
    for ([4]f64{ 0, 0.25, 0.5, 0.75 }) |a|
        palm_parts.blade(c, at, a * std.math.tau, long, 2, .snow);
}

/// its claw's blow, drawn great: two horns of light that shut, a level more of them
fn jaws(c: Canvas, at: [2]f64, age: usize, level: usize, n: usize) void {
    for (0..level) |pair| {
        const own = palm_parts.since(age, pair * 2) orelse break;
        if (own > 9) continue;
        const size = 1 + 0.12 * float(n) - 0.28 * float(pair);
        const shut = @min(1, float(own + 1) / 3);
        const r = [2]f64{ 18 * size, (15 - 5 * shut) * size };
        const ramp = grasp_thrower.accents[if (pair == 0) level - 1 else pair - 1];
        for ([2]f64{ -1, 1 }) |side| tossed.swing(c, .{ at[0], at[1] + side }, .{
            .r = r,
            .from = side * 2.7,
            .to = side * (2.7 - 2.6 * shut),
            .wide = 9 * size,
            .ramp = ramp,
            .seed = pair + 2,
        }, own -| 3, .all);
    }
}

/// the blow the shell takes: flat fans to both sides, nothing goes through
fn taken(c: Canvas, at: [2]f64, age: usize, level: usize, great: bool) void {
    if (age > 6) return;
    const size: f64 = if (great) 20 else 13;
    for (0..5) |k| {
        const aim = -1.2 + 0.6 * float(k);
        const from = palm_parts.polar(at, palm_parts.up + aim * 1.1, 2 + 2 * float(age));
        const long = size * (1 - float(age) / 8) * (0.6 + 0.4 * palm_parts.noise(k, 3));
        const tone = grasp_thrower.accents[level - 1][1 + k % 2];
        palm_parts.blade(c, from, palm_parts.up + aim * 1.1, long, 4, tone);
        palm_parts.blade(c, from, palm_parts.up + aim * 1.1, long * 0.6, 2.4, .snow);
    }
}

/// the force that is kept runs round the shell until he lets it go
fn kept(c: Canvas, foe: tossed.Foe, t: usize, level: usize) void {
    const ramp = grasp_thrower.accents[level - 1];
    for (0..2 + level) |k| {
        const a = float(t) * 0.5 + float(k) * std.math.tau / float(2 + level);
        const at = [2]f64{ foe.x + @cos(a) * 14, ground - 8 - foe.lift + @sin(a) * 9 };
        palm_parts.blade(c, at, a - 1.7, 8, 3.4, ramp[2]);
        palm_parts.blade(c, at, a - 1.7, 5, 2, ramp[0]);
    }
}

/// the big one lifts its hammer, a light on it, and brings it down on the shell
fn hammering(
    c: Canvas,
    cast: cyborg_ideas.Cast,
    big: tossed.Big,
    t: usize,
    struck: usize,
) !void {
    if (t >= struck and t < struck + 10 and big.hurt == 0) {
        palm_parts.glyphs(c, bang_rows.frames[(t - struck) / 5], @round(big.x), ground, .{
            .middle = bang_rows.middle,
            .foot = bang_rows.ground_row,
            .flip = true,
            .how = .{ .x = big.x },
        });
        if (t < struck + 5) tossed.swing(c, .{ big.x, ground - 14 }, .{
            .r = .{ 25, 19 },
            .from = -0.9,
            .to = -2.9,
            .wide = 9,
            .ramp = grasp_thrower.accents[0],
        }, t - struck, .all);
        return;
    }
    var own = big;
    if (t < struck and t + 14 >= struck) own.x += 3 * palm_parts.part(t, struck - 14, 10);
    try own.show(c, cast, t, t < struck and t + 22 >= struck);
    if (t < struck and t + 10 >= struck)
        glint(c, .{ own.x + 8, ground - 27 }, (t + 10 - struck) / 2);
}
