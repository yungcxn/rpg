//! heavy b, the long jaws: he runs two lit cuts out of a foe, and they shut behind him like jaws

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const twin_grip = @import("twin_grip.zig");
const duel = @import("duel.zig");
const fang_moves = @import("fang_moves.zig");

const Key = duel.Key;
const Hit = duel.Hit;
const View = duel.View;
const Color = duel.Color;
const float = duel.float;
const since = duel.since;
const ground = duel.ground;
const start_of = twin_grip.start_of;

// he runs past them on a line of the field nearer to us; the jaws lie round their middle
const lane = ground + 5;
const far = ground - 5;
const jaw_y = far - 7;

/// the two cuts lie from where the fangs went in to his hands; the upper one runs behind the
/// foes, the lower one between them and him
const Mouth = struct {
    at: usize,
    from: f64,
    to: f64,
    stops: usize,
    // when it shuts, once or twice
    shuts: []const usize,
    high: f64 = 13,
};

// how far open it stands, 1 as the cuts were drawn
fn gape(mouth: Mouth, t: usize) ?f64 {
    var open: f64 = @min(1, float(t + 1 - mouth.at) / 5);
    for (mouth.shuts, 0..) |shut, k| {
        const last = k + 1 == mouth.shuts.len;
        if (t + 2 >= shut and t < shut) open = 1.25;
        if (since(t, shut)) |age| {
            if (last and age > 6) return null;
            // never flat: what is bitten is seen between the rows
            const back = ([_]f64{ 0.42, 0.3, 0.3, 0.45, 0.65, 0.85, 1 })[@min(age, 6)];
            open = if (last) ([_]f64{ 0.42, 0.3, 0.3, 0.32, 0.36, 0.42, 0.5 })[age] else back;
        }
    }
    return open;
}

// both rows end in one point, where the fangs went in and at his hands
fn arch(u: f64) f64 {
    return std.math.pow(f64, @max(0, @sin(u * std.math.pi)), 0.6);
}

fn row(v: View, mouth: Mouth, upper: bool) void {
    if (v.t < mouth.at) return;
    const open = gape(mouth, v.t) orelse return;
    const look = v.look();
    const level = v.act.level;
    const run = @min(1, float(v.t + 1 - mouth.at) / float(mouth.stops - mouth.at));
    const long = (mouth.to - mouth.from) * run;
    const last = mouth.shuts[mouth.shuts.len - 1];
    const dies = float(v.t -| (last + 2)) / 5;
    const way: f64 = if (upper) -1 else 1;
    const shut = open < 0.45;
    const flat: f64 = if (upper) 1 else 0.62;
    const high = @max(7 * flat, mouth.high * open * flat);
    const steps: usize = @intFromFloat(@abs(long));
    for (0..steps) |k| {
        const u = float(k) / @max(1, float(steps));
        // eaten from where he came once it has bitten
        if (u < dies * (0.8 + 0.4 * twin_grip.noise(k / 3, last))) continue;
        const bow = arch(u);
        const x = mouth.from + std.math.sign(long) * float(k);
        const y = jaw_y + way * high * bow;
        const thick: usize = if (u > 0.15 and u < 0.9) 2 else 1;
        for (0..thick) |n| v.c.put(x, y - way * float(n), if (n == 0) .pink else .snow);
        v.c.put(x, y + way, if (look.edge) |edge| edge else .purple);
        v.c.put(x, y - way * float(thick), .pink);
    }
    const rim: Color = look.edge orelse .pink;
    // the teeth stand up out of the cuts as he stops
    const grown = @min(1, float(v.t + 5 -| mouth.stops) / 5) * (1 - @min(1, dies));
    if (grown <= 0.1) return;
    const every: f64 = ([3]f64{ 10, 9, 8 })[level - 1];
    const teeth: usize = @intFromFloat(@abs(long) / every);
    for (0..teeth) |k| {
        const along = every * (float(k) + if (upper) @as(f64, 0.5) else 0.9);
        const u = along / @max(1, @abs(long));
        if (u > 0.95) continue;
        const bow = arch(u);
        const size = ([3]f64{ 9, 7, 9 })[level - 1] * (if (k % 3 == 1) @as(f64, 1.25) else 0.9);
        const root: [2]f64 = .{
            mouth.from + std.math.sign(long) * along,
            jaw_y + way * high * bow,
        };
        twin_grip.blade(v.c, root, -90 * way + 14 * way * std.math.sign(long), .{
            .len = size * grown * (if (shut) @as(f64, 0.35) else 1),
            .half = if (level == 1) &.{ 2.9, 1.9, 0.5 } else &.{ 2.1, 1.4, 0.5 },
            .ramp = if (shut) &.{rim} else &.{ rim, .snow },
        });
    }
}

fn bitten(v: View, mouth: Mouth) void {
    const look = v.look();
    for (mouth.shuts) |shut| if (since(v.t, shut)) |age| {
        const long = @abs(mouth.to - mouth.from);
        const n: usize = @intFromFloat(long / 14);
        for (0..n) |k| {
            const x = @min(mouth.from, mouth.to) + 14 * (float(k) + 0.5);
            twin_grip.bits(v.c, age, .{
                .at = .{ x, jaw_y + @as(f64, if (k % 2 == 0) -8 else 5) },
                .n = 1 + v.act.level,
                .seed = shut + 7 * k,
                .life = 12 + 3 * float(v.act.level),
                .dir = -90,
                .spread = 70,
                .far = 14 + 5 * float(v.act.level),
                .fall = 0.24,
                .ramp = look.embers[1..],
                .shape = look.shape,
            });
        }
        duel.dust(v, mouth.from, shut, -6);
        duel.dust(v, mouth.to, shut, 6);
    };
}

const Depth = enum { behind_foes, before_foes, last };
fn drawn(comptime mouths: []const Mouth, comptime depth: Depth) fn (View) void {
    return struct {
        fn draw(v: View) void {
            if (depth != .last) {
                for (mouths) |mouth| row(v, mouth, depth == .behind_foes);
                return;
            }
            for (mouths) |mouth| {
                bitten(v, mouth);
                duel.dust(v, mouth.from - 4, mouth.at, -8);
                if (since(v.t, mouth.at)) |age| {
                    const run = @min(1, float(age) / float(mouth.stops - mouth.at));
                    const to = mouth.from + (mouth.to - mouth.from) * run;
                    twin_grip.furrow(v.c, mouth.from, to, far + 3, age / 2, 24);
                }
            }
        }
    }.draw;
}

const Dash = struct { from: f64, to: f64, long: usize, y: f64, flip: bool = false };

/// off low and flat, then his legs catch up under him
fn dash(comptime d: Dash) [d.long]Key {
    var out: [d.long]Key = undefined;
    for (&out, 1..) |*key, k| {
        const u = float(k) / float(d.long);
        const flat = k < 4;
        key.* = .{
            .move = if (flat) "fg_fly" else "fg_run",
            .frame = if (flat) 1 else (k / 2) % 8,
            .hold = 1,
            .x = d.from + (d.to - d.from) * u * (1.35 - 0.35 * u),
            .y = d.y,
            .lift = if (flat) 3 else 0,
            .flip = d.flip,
        };
    }
    return out;
}

fn act_of(comptime level: usize) duel.Act {
    const near = ([3]f64{ 48, 46, 44 })[level - 1];
    const first_end = near + 28;
    const start = near - 24;
    const legs = ([3]usize{ 12, 14, 14 })[level - 1];
    const second_end: f64 = 154;
    const tap = [_]Key{
        .{ .move = "idle", .hold = if (level == 1) 9 else 5 },
        .{ .move = "fg_set", .hold = 5 },
        .{ .move = "fg_hunt", .hold = 1 },
        .{ .move = "fg_hunt", .frame = 1, .hold = 3, .x = start - 1, .y = ground + 3 },
        .{ .move = "fg_hunt", .frame = 2, .hold = 4, .x = start - 3, .y = lane },
        .{ .move = "fg_fly", .hold = 2, .x = near - 15, .lift = 4 },
        .{ .move = "fg_bite", .frame = 1, .hold = 3, .x = near - 14, .lift = 0 },
    } ++ dash(.{ .from = near - 14, .to = first_end, .long = 7, .y = lane }) ++ [_]Key{
        .{
            .move = "fg_hunt",
            .frame = 5,
            .hold = 9,
            .x = first_end + 5,
            .out = .cubic,
        },
        .{ .move = "fg_set", .frame = 5, .hold = if (level == 1) 12 else 4 },
    };
    const goes = start_of(&tap, 7);
    const again = tap.len;
    const row_x = ([3][3]f64{ .{ 108, 132, 0 }, .{ 97, 115, 133 }, .{ 94, 114, 138 } })[level - 1];
    const lead = tap ++ [_]Key{
        .{ .move = "fg_hunt", .hold = 1 },
        .{ .move = "fg_hunt", .frame = 1, .hold = 2, .x = first_end + 4 },
        .{ .move = "fg_hunt", .frame = 2, .hold = 4, .x = first_end + 2 },
        .{ .move = "fg_fly", .hold = 2, .x = row_x[0] - 14, .lift = 4 },
        .{ .move = "fg_bite", .frame = 1, .hold = 3, .x = row_x[0] - 13, .lift = 0 },
    } ++ dash(.{ .from = row_x[0] - 13, .to = second_end, .long = legs, .y = lane });
    const goes_2 = start_of(&lead, again + 5);
    const home = 58;
    const tail = if (level < 3) [_]Key{.{
        .move = "fg_hunt",
        .frame = 5,
        .hold = 14,
        .x = second_end + 3,
        .out = .cubic,
    }} else [_]Key{
        .{ .move = "fg_set", .frame = 2, .hold = 2, .x = second_end + 2 },
        .{ .move = "fg_hunt", .frame = 1, .hold = 2, .flip = true },
    } ++ dash(.{ .from = 160, .to = home, .long = 14, .y = lane, .flip = true }) ++ [_]Key{
        .{
            .move = "fg_hunt",
            .frame = 5,
            .hold = 16,
            .x = home - 6,
            .out = .cubic,
            .flip = true,
        },
    };
    const flip = level == 3;
    const keys = lead ++ tail ++ [_]Key{
        .{ .move = "fg_set", .frame = 5, .hold = 8, .y = ground, .flip = flip },
        .{ .move = "idle", .hold = 60, .flip = flip },
    };
    const stops_2 = goes_2 + legs;
    const back = stops_2 + 4;
    const shut = goes + 7 + 4;
    const bites: []const usize = switch (level) {
        1 => &.{stops_2 + 5},
        2 => &.{ stops_2 + 5, stops_2 + 11 },
        else => &.{ back + 14 + 4, back + 14 + 10 },
    };
    const mouths = [_]Mouth{
        .{
            .at = goes,
            .from = near - 6,
            .to = first_end - 6,
            .stops = goes + 7,
            .shuts = &.{shut},
        },
        .{
            .at = goes_2,
            .from = row_x[0] - 8,
            .to = second_end - 6,
            .stops = stops_2,
            .shuts = if (level == 3) bites[0..1] else bites,
            .high = 15,
        },
    } ++ if (level == 3) [_]Mouth{.{
        .at = back,
        .from = 158,
        .to = home + 6,
        .stops = back + 14,
        .shuts = bites[1..],
        .high = 21,
    }} else [_]Mouth{};
    var crowd: [if (level == 1) 3 else 4]duel.Foe = undefined;
    crowd[0] = .{
        .x = near,
        .y = far,
        .hits = &.{
            .{ .at = goes - 3, .push = 1, .big = 2, .deg = 8 },
            .{ .at = shut, .push = 0, .big = 2, .deg = -8 },
        },
        .dies = shut,
        .split = -8,
        .fling = .{ -20, -8 },
        .fling_low = .{ -4, -3 },
    };
    for (crowd[1..], 0..) |*foe, k| {
        const big = level == 3 and k == 2;
        const entry = [_]Hit{.{
            .at = goes_2 - 3 + (if (k == 0) 0 else 4 + 3 * k),
            .push = 1,
            .big = if (k == 0) 2 else 1,
            .deg = 8,
        }};
        var chewed: [bites.len]Hit = undefined;
        for (&chewed, bites, 0..) |*hit, at, n| hit.* = .{
            .at = at,
            .push = if (big) 2 else 0,
            .big = if (level == 1 and n + 1 == bites.len) 2 else 1,
            .time = 12,
            .deg = ([3]f64{ -10, 12, -6 })[k],
        };
        const all = entry ++ chewed;
        foe.* = .{
            .x = row_x[k],
            .y = far,
            .heavy = big,
            .hits = &all,
            .dies = if (big) twin_grip.never else bites[bites.len - 1],
            .split = ([3]f64{ -10, 12, -6 })[k],
            .fling = ([3][2]f64{ .{ -22, -8 }, .{ -6, -10 }, .{ -14, -8 } })[k],
            .fling_low = ([3][2]f64{ .{ -8, -3 }, .{ 2, -3 }, .{ -4, -3 } })[k],
            .lanes = duel.lane(k == 1),
        };
    }
    const foes = crowd;
    return .{
        .level = level,
        .x = start,
        .keys = &keys,
        .lit = if (level == 1) 9 else 5,
        .out = start_of(&keys, keys.len - 1) - 4,
        .foes = &foes,
        .behind = drawn(&mouths, .behind_foes),
        .under = drawn(&mouths, .before_foes),
        .over = drawn(&mouths, .last),
    };
}

pub fn heavy(comptime level: usize) fn (duel.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: duel.Cast, out: []Canvas) !void {
            duel.play(cast, out, comptime act_of(level));
        }
    }.draw;
}
