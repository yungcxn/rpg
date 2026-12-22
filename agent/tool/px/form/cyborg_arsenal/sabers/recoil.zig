//! two rails and a weight between: at the tip it throws the crab, at the hilt it throws him

const fit = @import("fit.zig");
const Canvas = @import("../../Canvas.zig");
const Color = fit.Color;
const Key = fit.Key;
const float = fit.float;
const since = fit.since;
const ground = fit.ground;

const embers = [_]Color{ .snow, .snow, .ink, .purple };

const keys = [_]Key{
    .{ .move = "idle", .hold = 5, .deg = -66 },
    .{ .move = "st_recoil", .frame = 0, .hold = 8, .deg = -52 },
    .{ .move = "st_recoil", .frame = 1, .hold = 6, .x = 50, .deg = -8 },
    // leaned in: the crab goes
    .{ .move = "st_recoil", .frame = 2, .hold = 2, .x = 66, .deg = 0, .out = .expo },
    .{ .move = "st_recoil", .frame = 2, .hold = 8 },
    .{ .move = "st_recoil", .frame = 0, .hold = 6, .x = 62, .deg = -30 },
    // leaned away: he goes
    .{ .move = "st_recoil", .frame = 3, .hold = 3, .deg = -4 },
    .{ .move = "st_recoil", .frame = 3, .hold = 15, .x = 18, .out = .cubic },
    .{ .move = "st_recoil", .frame = 4, .hold = 6, .x = 16, .deg = -20 },
    // the row
    .{ .move = "dash", .frame = 1, .hold = 5, .x = 44, .deg = 10 },
    .{ .move = "st_recoil", .frame = 1, .hold = 9, .x = 50, .deg = -4, .out = .cubic },
    .{ .move = "st_recoil", .frame = 2, .hold = 2, .x = 62, .deg = 0, .out = .expo },
    .{ .move = "st_recoil", .frame = 2, .hold = 7 },
    .{ .move = "st_recoil", .frame = 3, .hold = 12, .x = 30, .deg = -10, .out = .cubic },
    .{ .move = "st_recoil", .frame = 5, .hold = 14, .deg = -58, .out = .cubic },
    .{ .move = "idle", .hold = 24, .deg = -66 },
};
const throw_at = fit.start_of(&keys, 3) + 1;
const away_at = fit.start_of(&keys, 6) + 1;
const load_at = fit.start_of(&keys, 10);
const row_at = fit.start_of(&keys, 11) + 1;
const back_at = fit.start_of(&keys, 13);
const rest_at = fit.start_of(&keys, 14);
const shell = 15;

pub fn draw(cast: fit.Cast, out: []Canvas) !void {
    const poses = fit.plan(.{ 46, ground }, -66, &keys);
    const row = [3]f64{ 98, 122, 146 };
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const state = fit.lit(t, 7, rest_at + 16);
        if (since(t, away_at)) |age| for ([2]f64{ 0, 3 }) |lane|
            fit.furrow(c, 66, @min(66, pose.x + 7 + lane), ground - lane, age, 30);
        if (since(t, back_at)) |age| fit.furrow(c, 68, @max(37, pose.x + 7), ground, age, 24);
        const hits = [3]usize{ row_at, row_at + 2, row_at + 4 };
        // the first: thrown, it comes back as the middle one of the row
        const walks = t > throw_at + 24 and t < row_at;
        const second = 128 + (row[1] - 128) * @min(1, float(t -| (throw_at + 24)) / 16);
        const thrown = if (t < throw_at + 24) @as(f64, 88) else second;
        _ = fit.crab(c, cast, t, .{ .x = thrown, .walk = walks }, if (t < throw_at + 24) &.{
            .{ .at = throw_at, .push = 40, .hop = 17, .quarters = 4, .time = 20 },
        } else &.{.{ .at = hits[1], .push = 2, .time = 3 }});
        // the second: it charges him, and claws the air he has left
        const came = @max(@as(f64, 88), 190 - 3.4 * float(t -| 9));
        const chase = if (t < away_at) came else @min(row[0], 88 + 0.4 * float(t - away_at));
        _ = fit.crab(c, cast, t, .{ .x = chase, .walk = came > 88 }, &.{
            .{ .at = away_at, .push = 2, .time = 4 },
            .{ .at = hits[0], .push = 2, .time = 3 },
        });
        const last = @max(row[2], 200 - 1.6 * float(t -| (away_at + 2)));
        _ = fit.crab(c, cast, t, .{ .x = last, .walk = last > row[2] }, &.{
            .{ .at = hits[2], .push = 70, .hop = 28, .quarters = 7, .time = 20 },
        });
        const slid = since(t, away_at) orelse 99;
        const slid_again = since(t, back_at) orelse 99;
        if (slid < 12 or slid_again < 9) for (1..3) |back| {
            const old = poses[t -| back * 2];
            if (old.x > pose.x + 3) fit.ghost(c, cast, old, if (back == 1) .purple else .navy, 0.5);
        };
        fit.body(c, cast, pose, null);
        const grip = fit.hand(cast, pose, "fist");
        rails(c, grip, pose.deg, state, weight(t), t);
        if (since(t, throw_at)) |age| {
            clap(c, .{ 86, ground - 9 }, age, 1, 1);
            fit.dust(c, 56, ground, age, 2.6, -6, 1);
        }
        if (since(t, away_at)) |age| {
            clap(c, .{ 50, ground - 9 }, age, -1, 1.25);
            fit.rays(c, .{ 82, ground - 9 }, age, 6, 5, &.{ .snow, .snow, .purple });
            const heel = poses[away_at + age / 2].x + 8;
            if (age < 15) fit.dust(c, heel, ground, age / 2, 2.4, 6, age / 6);
        }
        for (hits, row, 0..) |hit, x, k| if (since(t, hit)) |age| {
            through(c, x, age);
            if (k == 2) {
                clap(c, .{ x + 8, ground - 9 }, age, 1, 1.5);
                fit.rays(c, .{ x + 6, ground - 9 }, age, 9, 12, &.{ .snow, .snow, .ink, .purple });
            }
        };
        if (since(t, back_at)) |age| {
            clap(c, .{ 46, ground - 9 }, age, -1, 1);
            fit.dust(c, 58, ground, age, 3, 7, 4);
        }
    }
}

/// where the weight is between hilt (0) and tip (1)
fn weight(t: usize) f64 {
    if (t >= back_at) return @max(0, 1 - float(t - back_at) / 2);
    if (t >= row_at) return 1;
    if (t >= load_at) {
        // it runs up and down, faster and faster
        const age = float(t - load_at);
        return 0.5 - 0.5 * @cos(age * age * 0.16);
    }
    if (t >= away_at) return @max(0, 1 - float(t - away_at + 1) / 2);
    if (t >= throw_at) return @max(0.3, 1 - float(t -| (throw_at + 6)) * 0.1);
    return if (t > throw_at - 5) 0 else 0.3;
}

fn rails(c: Canvas, grip: [2]f64, deg: f64, state: fit.Lit, at: f64, t: usize) void {
    if (state.grown <= 0) return;
    const len = 24 * state.grown;
    for ([2]f64{ -1, 1 }) |side| {
        const root = fit.tip(grip, deg + 90 * side, 3.6);
        fit.blade(c, root, deg, .{
            .len = len,
            .half = &.{ 1.7, 1.8, 2, 2.4, 0.5 },
            .bow = -side * 0.8,
            .ramp = if (state.cold) &.{.ink} else &.{ .snow, .ink },
        });
        fit.blade(c, root, deg + 180, .{ .len = 3, .half = &.{ 1.6, 0.5 }, .ramp = &.{.ink} });
    }
    // sparks jump the gap behind the weight
    const x = 2 + (len - 5) * at;
    var d: f64 = 1;
    while (d < x) : (d += 3) {
        const p = fit.tip(grip, deg, d);
        const side: f64 = if ((t + @as(usize, @intFromFloat(d))) % 2 == 0) 1.4 else -1.4;
        const up = fit.tip(p, deg + 90, side);
        c.put(up[0], up[1], .pink);
    }
    fit.blade(c, fit.tip(grip, deg, x - 2.5), deg, .{
        .len = if (state.cold) 3 else 6,
        .half = &.{ 2.6, 2.6 },
        .ramp = if (state.cold) &.{ .purple, .pink } else &.{ .pink, .snow },
        .flat_end = true,
    });
}

// the blow leaves: black wedges with lit edges, thrown the way the weight went
fn clap(c: Canvas, at: [2]f64, age: usize, way: f64, size: f64) void {
    if (age > 9) return;
    const part = float(age) / 10;
    const gone = 1 - (1 - part) * (1 - part);
    const ahead: f64 = if (way > 0) 0 else 180;
    for (0..5) |k| {
        const off = (float(k) - 2) * 21 * way;
        const long: f64 = if (k % 2 == 0) 1 else 0.6;
        const from = fit.tip(at, ahead + off, (3 + 26 * gone) * size);
        const len = (20 - @abs(float(k) - 2) * 4) * long * size * (1 - part);
        fit.blade(c, from, ahead + off, .{
            .len = len,
            .half = &.{ 0.5, 2.6 * size * (1 - part), 1.6 * (1 - part), 0.5 },
            .ramp = if (age < 6) &.{ .snow, .ink } else &.{.purple},
        });
    }
    fit.bits(c, age, .{
        .at = at,
        .n = 8,
        .seed = @intFromFloat(at[0]),
        .dir = ahead,
        .spread = 45,
        .far = 30 * size,
        .life = 11,
        .ramp = &embers,
    });
}

// the blow inside a shell: two brackets of black light that pass over it
fn through(c: Canvas, x: f64, age: usize) void {
    if (age > 4) return;
    const at = x - 9 + float(age) * 5;
    for ([2]f64{ 0, -5 }) |lag| fit.sweep(c, .{
        .at = .{ at + lag - 5, ground - 8 },
        .rx = 7,
        .ry = 13 + lag * 0.6,
        .a0 = -85,
        .a1 = 85,
        .thick = 5,
        .blunt = false,
        .comb = 0,
        .bands = &.{ .snow, .ink, .purple },
    });
}
