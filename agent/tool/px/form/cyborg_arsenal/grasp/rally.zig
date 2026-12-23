//! heavy a, the rally: the thrown foe bounces off the row to his fist, struck in time it goes back

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const palm_parts = @import("palm_parts.zig");
const tossed = @import("tossed.zig");
const aftermath = @import("aftermath.zig");
const grasp_thrower = @import("thrower.zig");

const float = palm_parts.float;
const ground = palm_parts.ground;
const Key = cyborg_ideas.Key;
const tau = std.math.tau;

/// the frames of a run: the throw and each return in time, the catch, the end of its turn
const Run = struct {
    beats: []const usize,
    // how long it flies to the row
    out: []const usize,
    caught: usize,
    loose: usize,
};
const runs = [3]Run{
    .{ .beats = &.{ 17, 45 }, .out = &.{ 9, 8 }, .caught = 70, .loose = 84 },
    .{ .beats = &.{ 17, 43, 63 }, .out = &.{ 9, 7, 6 }, .caught = 80, .loose = 92 },
    .{ .beats = &.{ 17, 41, 59, 73 }, .out = &.{ 9, 7, 6, 5 }, .caught = 86, .loose = 97 },
};
const wind = 6;
const grabbed = 7;
const stop = 2;
const at_fist = [2]f64{ 21, 3 };

fn keys_of(comptime run: Run) []const Key {
    var all: []const Key = &.{
        .{ .move = "idle", .frame = 0, .hold = 4 },
        .{ .move = "bare_hn_club", .frame = 0, .hold = 6, .go = 8, .out = .cubic },
        .{ .move = "bare_hn_club", .frame = 1, .hold = run.beats[0] - 10, .go = -3, .out = .cubic },
    };
    for (run.beats, 0..) |beat, n| {
        const next = if (n + 1 < run.beats.len) run.beats[n + 1] else run.caught + wind;
        all = all ++ [_]Key{
            .{ .move = "bare_hn_club", .frame = 2, .hold = 5, .go = 6, .out = .cubic },
            .{ .move = "bare_hn_hurl", .frame = 1, .hold = 3, .go = -2 },
            .{ .move = "bare_hn_guard", .frame = 0, .hold = next - beat - 8 - wind, .go = -1 },
        };
        if (n + 1 < run.beats.len) all = all ++ [_]Key{
            .{ .move = "bare_hn_guard", .frame = 1, .hold = wind, .go = -3, .out = .cubic },
        };
    }
    return all ++ [_]Key{
        .{ .move = "bare_hn_sole", .frame = 0, .hold = run.loose - run.caught },
        .{ .move = "bare_hn_hurl", .frame = 0, .hold = 7, .go = 7, .out = .cubic },
        .{ .move = "bare_hn_hurl", .frame = 1, .hold = 9, .go = -3 },
        .{ .move = "idle", .frame = 0, .hold = 10 },
    };
}

pub const Flight = struct { from: usize, long: usize, a: [2]f64, b: [2]f64, high: f64 };

pub fn along(own: Flight, t: usize) [2]f64 {
    const u = palm_parts.part(t, own.from, own.long);
    return .{
        palm_parts.mix(own.a[0], own.b[0], u),
        palm_parts.mix(own.a[1], own.b[1], u) + own.high * 4 * u * (1 - u),
    };
}

pub fn heavy(comptime level: usize, comptime walled: bool) fn (
    cyborg_ideas.Cast,
    []Canvas,
) anyerror!void {
    return struct {
        const keys = keys_of(runs[level - 1]);
        fn draw(cast: cyborg_ideas.Cast, out: []Canvas) anyerror!void {
            try playing(cast, out, level, keys, walled);
        }
    }.draw;
}

const Hit = struct { t: usize = 999, at: [2]f64 = .{ 0, 0 }, size: f64 = 0, seed: usize = 0 };

fn playing(
    cast: cyborg_ideas.Cast,
    out: []Canvas,
    level: usize,
    keys: []const Key,
    walled: bool,
) !void {
    const run = runs[level - 1];
    const poses = cyborg_ideas.plan(34, keys);
    var row = [3]tossed.Foe{ .{ .x = 110 }, .{ .x = 131 }, .{ .x = 152 } };
    var big: tossed.Big = .{ .x = 122 };
    var body: tossed.Foe = .{ .x = 60 };
    var hits: [10]Hit = @splat(.{});
    var count: usize = 0;
    var flight: Flight = undefined;
    var returns: usize = 0;
    var broke: ?Hit = null;
    const last_from = run.loose;
    const last_long: usize = if (level == 3) 13 else 15;
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const acting = t >= 4 and t < run.loose + 16;
        const fist = [2]f64{ pose.x + at_fist[0], at_fist[1] };
        const turning = t >= run.caught and t < run.loose;
        const spun = palm_parts.part(t, run.caught, run.loose - run.caught);
        const round = tau * std.math.pow(f64, spun, 1.7);
        var lit = false;
        if (t >= grabbed and t < run.beats[0]) {
            const u = palm_parts.part(t, 10, 5);
            const x = palm_parts.mix(pose.x + 18, pose.x - 15, u);
            body.hold(x, 4 + 10 * @sin(u * 3.1), 3.14 * u);
        }
        for (run.beats, 0..) |beat, n| {
            const strikes_at = beat + stop + run.out[n];
            const next = if (n + 1 < run.beats.len) run.beats[n + 1] else run.caught;
            const wall = if (walled) big.x - 18 else front(&row, 108) - 15;
            if (t == beat) {
                returns = n;
                body.flash = 1;
                hits[count] = .{
                    .t = t,
                    .at = .{ fist[0], ground - 11 },
                    .size = 9 + 3 * float(n),
                    .seed = n,
                };
                count += 1;
            }
            if (t >= beat and t < beat + stop) body.hold(fist[0], fist[1], 0);
            if (t == beat + stop) flight = .{
                .from = t,
                .long = run.out[n],
                .a = .{ body.x, body.lift },
                .b = .{ wall, 5 },
                .high = 3 - float(n),
            };
            if (t == strikes_at) {
                hits[count] = .{
                    .t = t,
                    .at = .{ wall + 8, ground - 12 },
                    .size = 12 + 4 * float(n),
                    .seed = n + 5,
                };
                count += 1;
                strike(&row, &big, walled, n);
                flight = .{
                    .from = t + 1,
                    .long = next - t - 1,
                    .a = .{ body.x, body.lift },
                    .b = .{ poses[next].x + at_fist[0], at_fist[1] },
                    .high = 21 - 3 * float(n),
                };
            }
            if (t >= beat + stop and t < next) {
                const at = along(flight, t);
                const long: usize = if (t > strikes_at) 4 else 2;
                const quarter = (t -| flight.from) / long;
                const way: f64 = if (t > strikes_at) -1 else 1;
                // it comes to the fist face first, the light round it says: now
                const near = t + wind - 1 >= next;
                body.hold(at[0], at[1], if (near) 0 else way * float(quarter) * tau / 4);
                lit = near;
            }
        }
        if (turning) {
            const reach = 20 + 5 * palm_parts.part(t, run.caught, run.loose - run.caught);
            body.hold(pose.x + @cos(round) * reach, 8 - @sin(round) * 7, round);
        }
        const past: [2]f64 = if (level == 3) .{ 215, 5 } else .{ 168, 2 };
        if (t == run.loose) flight = .{
            .from = t,
            .long = last_long,
            .a = .{ body.x, 5 },
            .b = if (walled) .{ big.x - 14, 2 } else past,
            .high = 2,
        };
        if (t >= last_from and t < last_from + last_long and !body.gone) {
            const at = along(flight, t + 1);
            body.hold(at[0], at[1], float((t - last_from) / 2) * tau / 4);
            for (&row, 0..) |*foe, k| {
                if (walled or foe.gone or foe.vx > 3 or @abs(foe.x - at[0]) > 13) continue;
                foe.hit(3.4 + 0.6 * float(level), 2.6 + 0.7 * float((k + level) % 3));
                hits[count % 10] = .{
                    .t = t,
                    .at = .{ foe.x - 3, ground - 11 },
                    .size = 13 + 2 * float(level),
                    .seed = k,
                };
                count += 1;
            }
        }
        if (t + 1 == last_from + last_long and (walled or level == 2)) {
            const on: f64 = if (walled) big.x - 9 else body.x + 4;
            broke = .{ .t = t, .at = .{ on, ground - 12 } };
            body.gone = true;
            if (walled) big.hit(7);
            hits[count % 10] = .{ .t = t, .at = broke.?.at, .size = 22, .seed = 3 };
            count += 1;
        }
        const behind = turning and @sin(round) < -0.2;
        const heat = if (t >= run.caught) run.beats.len else returns;
        const flies = t >= run.beats[0] + stop and !body.gone and !turning and body.held;
        body.rim = null;
        if (lit) body.rim = if (t % 2 == 0) .snow else .sand;
        for (&row) |*foe| foe.step();
        big.step();
        const was = body;
        body.step();

        if (level == 3 and !walled) if (palm_parts.since(t, last_from)) |age|
            scorch(c, poses[last_from].x + 28, age);
        if (level < 3 or walled) if (palm_parts.since(t, last_from)) |age|
            tossed.furrows(c, poses[last_from].x + 24, if (walled) 104 else 160, age, level);
        for (hits) |hit| if (palm_parts.since(t, hit.t)) |age|
            kit.burst(c, hit.at, age, hit.seed * 3 + 1, hit.size, grasp_thrower.accents[level - 1]);
        if (walled) {
            try big.show(c, cast, t, false);
        } else for (row, 0..) |foe, k| foe.show(c, cast, t + 5 * k);
        if (flies) trail(c, was, flight, t, @min(level, heat + @intFromBool(heat > 0)), heat);
        if (turning) arc(c, pose.x, round, level, .back);
        if (behind) was.show(c, cast, t);
        if (turning) {
            const grip = [2]f64{ was.x - @cos(round) * 8, ground - 8 - was.lift };
            grasp_thrower.whirled(c, cast, pose, round, grip);
            arc(c, pose.x, round, level, .front);
        } else if (acting) {
            const root = palm_parts.man(c, cast, pose, .{});
            const holds = t >= grabbed and t < run.beats[0] + stop;
            const struck = t >= run.beats[0] and hit: {
                for (run.beats) |beat| if (t >= beat and t < beat + stop + 3) break :hit true;
                break :hit t >= run.loose and t < run.loose + 4;
            };
            const ahead = [2]f64{ root[0] + 14, root[1] + 2 };
            const drawn = cast.mark("fist", pose);
            const near = was.x - std.math.copysign(@as(f64, 8), was.x - pose.x);
            const at_body: [2]f64 = .{ near, ground - 8 - was.lift };
            const free = if (struck) ahead else drawn;
            const grip = if (holds) at_body else free;
            for (run.beats, 0..) |beat, n| if (palm_parts.since(t, beat)) |age|
                if (age < 10) punch(c, root, age, level, n);
            if (palm_parts.since(t, run.loose)) |age|
                if (age < 9) punch(c, root, age, level, level);
            palm_parts.machine(c, root, grip, .{
                .rows = if (holds or struck) palm_parts.fist else palm_parts.palm,
            });
        } else cyborg_ideas.body(c, cast, pose, null);
        if (!behind) was.show(c, cast, t);
        if (broke) |own| if (palm_parts.since(t, own.t)) |age|
            grasp_thrower.broken(c, own.at, age, level);
        for (hits) |hit| if (palm_parts.since(t, hit.t)) |age| {
            const strong = hit.size / 14;
            if (hit.size > 12) aftermath.bits(c, hit.at, age, hit.seed * 5 + 2, level, strong);
            const foot = [2]f64{ hit.at[0], ground + 1 };
            palm_parts.puff(c, age, foot, hit.seed, .{ .push = 1.6, .size = 3 });
        };
    }
}

fn front(row: []const tossed.Foe, most: f64) f64 {
    var near: f64 = 999;
    for (row) |foe| if (foe.x > most - 20 and foe.lift < 4 and foe.vx < 1) {
        near = @min(near, foe.x);
    };
    return if (near > 900) most + 40 else near;
}

/// the throw only stuns, every return takes the foremost out of the row
fn strike(row: []tossed.Foe, big: *tossed.Big, walled: bool, n: usize) void {
    if (walled) return big.hit(1.4 + 0.9 * float(n));
    var first: usize = 0;
    for (row, 0..) |foe, k| if (foe.vx < 1 and foe.lift < 4 and foe.x < row[first].x) {
        first = k;
    };
    if (n == 0) return row[first].hit(1, 1.2);
    row[first].hit(3.2 + 0.4 * float(n), 3.4 + 0.3 * float(n));
    for (row, 0..) |*foe, k| if (k != first and foe.lift < 4) {
        foe.hurt = 14;
    };
}

/// a crescent before the fist, taller with every return
fn punch(c: Canvas, root: [2]f64, age: usize, level: usize, n: usize) void {
    const size = 13 + 3 * float(n);
    tossed.swing(c, .{ root[0] + 3, root[1] + 2 }, .{
        .r = .{ size + 2, size },
        .from = -2.2 - 0.2 * float(n),
        .to = -2.2 + 2.9 * @min(1, float(age + 1) / 2),
        .wide = 7 + 2 * float(n),
        .ramp = grasp_thrower.accents[if (n == 0) 0 else level - 1],
        .seed = n + 1,
    }, age -| 1, .all);
}

fn arc(c: Canvas, x: f64, angle: f64, level: usize, half: @EnumLiteral()) void {
    tossed.swing(c, .{ x, ground - 14 }, .{
        .r = .{ 24, 9 },
        .from = @max(0, angle - 3.6),
        .to = angle,
        .wide = 13,
        .ramp = grasp_thrower.accents[level - 1],
        .seed = 2,
    }, 0, half);
}

/// strands behind it, one more a return; violet they wind round each other, red they burn
pub fn trail(c: Canvas, foe: tossed.Foe, own: Flight, t: usize, kind: usize, n: usize) void {
    const u = palm_parts.part(t, own.from, own.long);
    if (own.long == 0 or u <= 0) return;
    const far = @min(12 + 8 * float(n + 1), @abs(own.b[0] - own.a[0]) * u + 4);
    const back = [2]f64{ std.math.copysign(@as(f64, 1), own.a[0] - own.b[0]), 0 };
    const y = ground - 8 - foe.lift;
    const long: usize = @intFromFloat(far);
    for (0..n + 2) |lane| for (0..long) |d| {
        const thin = 1 - float(d) / far;
        const wound = 6 * @sin(float(d) * 0.28 + float(lane) * tau / 3 + float(t));
        const wave = if (kind == 2) wound else (float(lane) - float(n + 1) / 2) * 5;
        const ramp = grasp_thrower.accents[@max(1, kind) - 1];
        const x = foe.x + back[0] * (7 + float(d));
        // the arc it came along
        const v = std.math.clamp(u - float(d) / @max(1, @abs(own.b[0] - own.a[0])), 0, 1);
        const sag = own.high * 4 * (u * (1 - u) - v * (1 - v));
        const tone = ramp[@intFromFloat(@min(3, (1 - thin) * 3.4))];
        c.put(x, y + wave * (0.5 + thin / 2) + sag, tone);
        const under = ramp[@intFromFloat(@min(3, (1 - thin) * 3.4 + 1))];
        if (thin > 0.35) c.put(x, y + wave * (0.5 + thin / 2) + sag + 1, under);
    };
    if (kind == 3) for (0..4 + n) |k| {
        const at = [2]f64{ foe.x + back[0] * (3 + float(k) * 4), y - 4 + float(k % 3) * 4 };
        const aim = if (back[0] < 0) palm_parts.left + 0.4 else -0.4;
        const flame = (12 + 7 * palm_parts.noise(k, t / 2)) * @min(1, u * 3);
        aftermath.tongue(c, at, aim, flame);
    };
}

/// the last flight of the third level: the grass burns behind it
fn scorch(c: Canvas, from: f64, age: usize) void {
    const far = @min(150, 13 * float(age + 1));
    var x: f64 = 0;
    var k: usize = 0;
    while (x < far) : (x += 5) {
        k += 1;
        const own = float(age) - x / 13;
        const live = 14 + 18 * palm_parts.noise(k, 3);
        if (own > live + 12) continue;
        c.line(from + x, ground + 1, from + x + 4, ground + 1, &.{ .wine, .ink });
        if (own > live) continue;
        const long = (4 + 7 * palm_parts.noise(k, age / 3)) * (1 - own / live);
        aftermath.tongue(c, .{ from + x, ground + 1 + float(k % 2) }, palm_parts.up - 0.2, long);
    }
}
