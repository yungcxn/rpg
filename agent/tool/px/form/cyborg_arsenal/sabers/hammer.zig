//! the hilt opens to a square block of light: it goes first and tows him, he only hangs on

const std = @import("std");
const fit = @import("fit.zig");
const Canvas = @import("../../Canvas.zig");
const Color = fit.Color;
const Key = fit.Key;
const float = fit.float;
const since = fit.since;
const ground = fit.ground;

const bands = [_]Color{ .snow, .snow, .sand, .orange, .orange, .wine };
const dying = [_]Color{ .orange, .orange, .rust, .wine };
const embers = [_]Color{ .snow, .sand, .orange, .orange, .rust };
const block = [_]Color{ .wine, .orange, .sand, .snow, .snow, .sand };
const cooled = [_]Color{ .wine, .rust, .orange };

// a turn on his heels: right, to us, left, away
fn lap(comptime holds: [4]u8, comptime from: f64, comptime to: f64) [4]Key {
    var out: [4]Key = undefined;
    const views = [4][]const u8{ "st_hurl", "st_hurl_d", "st_hurl", "st_hurl_u" };
    for (&out, holds, views, 0..) |*key, hold, view, i| key.* = .{
        .move = view,
        .frame = if (hold < 3) 1 else 0,
        .hold = hold,
        .flip = i == 2,
        .x = from + (to - from) * float(i + 1) / 4,
    };
    return out;
}

const wind_up = [_]Key{
    .{ .move = "idle", .hold = 5, .deg = 150 },
    .{ .move = "st_hammer", .frame = 0, .hold = 9, .x = 26, .deg = 158 },
    .{ .move = "st_hammer", .frame = 5, .hold = 6, .x = 23, .deg = 172 },
    .{ .move = "st_hammer", .frame = 3, .hold = 4, .x = 46, .deg = -14, .out = .expo },
    .{ .move = "st_hammer", .frame = 3, .hold = 6, .x = 58, .deg = -42, .out = .cubic },
    .{ .move = "st_hammer", .frame = 1, .hold = 9, .x = 61, .deg = -118, .out = .cubic },
    .{ .move = "st_hammer", .frame = 2, .hold = 2, .x = 70, .deg = 34, .out = .expo },
    .{ .move = "st_hammer", .frame = 2, .hold = 9 },
    .{ .move = "st_hammer", .frame = 0, .hold = 4, .x = 66, .deg = 60 },
};
const laps = lap(.{ 4, 3, 3, 2 }, 66, 70) ++ lap(.{ 2, 2, 1, 1 }, 70, 78) ++
    lap(.{ 1, 1, 1, 1 }, 78, 86);
const keys = wind_up ++ laps ++ [_]Key{
    .{ .move = "st_hammer", .frame = 3, .hold = 2, .x = 94, .deg = -6 },
    .{ .move = "st_hammer", .frame = 3, .hold = 5, .x = 97 },
    .{ .move = "st_hammer", .frame = 3, .hold = 9, .x = 134, .deg = 8, .out = .cubic },
    .{ .move = "st_hammer", .frame = 4, .hold = 22, .x = 138, .deg = 26, .out = .cubic },
    .{ .move = "idle", .hold = 24 },
};
const lift_at = fit.start_of(&keys, 3);
const drop_at = fit.start_of(&keys, 6) + 1;
const laps_at = fit.start_of(&keys, wind_up.len);
const last_at = fit.start_of(&keys, wind_up.len + laps.len);
const tow_at = last_at + 7;
const kneel_at = tow_at + 9;
const out_at = kneel_at + 10;
const mob_x = 76;
const struck_x = 120;

pub fn draw(cast: fit.Cast, out: []Canvas) !void {
    const poses = fit.plan(.{ 26, ground }, 150, &keys);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const state = fit.lit(t, 7, out_at);
        const orbit = lap_angle(t);
        const at = head(cast, pose, orbit);
        if (state.grown > 0) fit.glow(c, at[0], ground, 17);
        print(c, 96, since(t, drop_at));
        print(c, 150, since(t, kneel_at));
        if (since(t, tow_at)) |age| for ([2]f64{ 0, 2 }) |lane|
            fit.furrow(c, 90, poses[t].x - 6, ground - lane, age, 26);
        const squash = [_]f64{ 1, 0.3, 0.3, 0.35, 0.35, 0.4, 0.45, 1.25, 1.1, 1 };
        _ = fit.crab(c, cast, t, .{
            .x = mob_x,
            .tall = squash[@min(9, t -| (drop_at - 1))],
        }, &.{
            .{ .at = lift_at + 1, .push = 20, .hop = 9, .time = 12 },
            .{ .at = drop_at, .push = 0, .time = 9 },
            .{ .at = drop_at + 7, .push = 24, .hop = 7, .time = 10 },
            .{ .at = last_at + 1, .push = 0, .time = 4 },
            .{ .at = last_at + 4, .push = 84, .hop = 30, .quarters = 7, .time = 17 },
        });
        const turning = orbit != null;
        if (turning) wheel(c, pose, t, .back);
        const behind = turning and at[1] < ground - 9;
        if (behind) hammer(c, cast, pose, at, state, orbit);
        fit.body(c, cast, pose, null);
        if (turning) wheel(c, pose, t, .front);
        smears(c, poses[lift_at + 3], poses[drop_at], t);
        if (since(t, last_at)) |age| if (age < 10) fit.sweep(c, .{
            .at = .{ poses[last_at + 1].x, ground - 12 },
            .rx = 40,
            .ry = 20,
            .tilt = -6,
            .a0 = -230,
            .a1 = 12,
            .thick = 24 - float(age),
            .blunt = true,
            .strands = true,
            .eat = ([_]f64{ 0, 0, 0, 0.1, 0.25, 0.45, 0.6, 0.72, 0.83, 0.92 })[age],
            .bands = if (age < 5) &bands else &dying,
        });
        if (!behind) hammer(c, cast, pose, at, state, orbit);
        blows(c, t);
        if (since(t, out_at)) |age| fit.bits(c, age, .{
            .at = at,
            .n = 9,
            .life = 18,
            .spread = 70,
            .far = 9,
            .fall = 0.2,
            .ramp = &.{ .orange, .rust, .rust, .wine },
            .shape = .chip,
        });
    }
}

fn lap_angle(t: usize) ?f64 {
    if (t < laps_at or t >= last_at) return null;
    var from = laps_at;
    for (laps, 0..) |key, i| {
        if (t < from + key.hold) {
            const u = float(t - from + 1) / float(key.hold);
            return float(i) * 90 + 90 * u - 45;
        }
        from += key.hold;
    }
    return null;
}

fn head(cast: fit.Cast, pose: fit.Pose, orbit: ?f64) [2]f64 {
    if (orbit) |angle| {
        const a = std.math.degreesToRadians(angle);
        return .{ pose.x + @cos(a) * 25, ground - 10 + @sin(a) * 9 };
    }
    const grip = fit.hand(cast, pose, "fist");
    const at = fit.tip(grip, pose.deg, 14);
    return .{ at[0], @min(at[1], ground - 5) };
}

fn hammer(c: Canvas, cast: fit.Cast, pose: fit.Pose, at: [2]f64, state: fit.Lit, orbit: ?f64) void {
    const grip = fit.hand(cast, pose, "fist");
    const deg = std.math.radiansToDegrees(std.math.atan2(at[1] - grip[1], at[0] - grip[0]));
    c.line(grip[0], grip[1], at[0], at[1], &.{ .ink, .sand, .ink });
    if (state.grown <= 0) return;
    // toward us it is nearer: bigger
    const near = if (orbit) |angle| @sin(std.math.degreesToRadians(angle)) * 1.4 else 0;
    const half = @max(0.6, (7.5 + near) * if (state.hot) state.grown - 0.2 else state.grown);
    const long = 12 + near;
    fit.blade(c, fit.tip(at, deg, -long / 2), deg, .{
        .len = long,
        .half = &.{ half, half },
        .flat_end = true,
        .ramp = if (state.cold) &cooled else &block,
    });
    // the collar the block grows out of
    const root = fit.tip(at, deg, -long / 2);
    fit.blade(c, root, deg, .{ .len = 2, .half = &.{ 2.6, 2.6 }, .ramp = &.{.ink} });
}

fn wheel(c: Canvas, pose: fit.Pose, t: usize, side: fit.Side) void {
    const angle = lap_angle(t).?;
    const age = t - laps_at;
    const long = @min(300, 24 + float(age * age) * 0.6);
    fit.sweep(c, .{
        .at = .{ pose.x, ground - 9 },
        .rx = 32,
        .ry = 14,
        .a0 = angle - long,
        .a1 = angle,
        .thick = 14,
        .blunt = true,
        .strands = true,
        .bands = &bands,
        .side = side,
        .seed = t,
    });
}

fn smears(c: Canvas, lifted: fit.Pose, dropped: fit.Pose, t: usize) void {
    const eaten = [_]f64{ 0, 0, 0.2, 0.45, 0.65, 0.8, 0.9 };
    if (since(t, lift_at)) |age| if (age < 7) fit.sweep(c, .{
        .at = .{ lifted.x - 4, ground - 9 },
        .rx = 31,
        .ry = 13,
        .a0 = 175,
        .a1 = -16,
        .thick = 15 - float(age),
        .blunt = true,
        .eat = eaten[age],
        .bands = if (age < 3) &bands else &dying,
    });
    if (since(t, drop_at)) |age| if (age < 7) fit.sweep(c, .{
        .at = .{ dropped.x + 2, ground - 12 },
        .rx = 32,
        .ry = 32,
        .a0 = -165,
        .a1 = 14,
        .thick = 18 - float(age),
        .blunt = true,
        .strands = true,
        .eat = eaten[age],
        .bands = if (age < 3) &bands else &dying,
    });
}

fn blows(c: Canvas, t: usize) void {
    if (since(t, lift_at + 1)) |age| {
        corners(c, .{ mob_x + 2, ground - 9 }, age, 6, 1);
        fit.bits(c, age, .{ .at = .{ mob_x, ground - 9 }, .n = 7, .dir = -30, .ramp = &embers });
        fit.dust(c, 40, ground, age, 3, -9, 4);
    }
    if (since(t, drop_at)) |age| {
        corners(c, .{ 96, ground - 3 }, age, 13, 0.42);
        for ([2]f64{ -1, 1 }) |way| {
            fit.dust(c, 96 + way * 10, ground, age, 3.6, way * 13, 11);
            fit.bits(c, age, .{
                .at = .{ 96 + way * 8, ground },
                .n = 6,
                .seed = @intFromFloat(30 + way),
                .life = 20,
                .dir = -90 + way * 35,
                .spread = 25,
                .far = 24,
                .fall = 0.3,
                .ramp = &.{ .lime, .rust, .rust },
                .shape = .clod,
            });
        }
    }
    if (since(t, last_at + 1)) |age| {
        corners(c, .{ struck_x + 3, ground - 11 }, age, 14, 1);
        if (age > 1) fit.rays(c, .{ struck_x + 4, ground - 10 }, age - 1, 9, 13, &bands);
        fit.bits(c, age, .{
            .at = .{ struck_x, ground - 10 },
            .n = 16,
            .seed = 61,
            .life = 20,
            .dir = -25,
            .spread = 55,
            .far = 44,
            .ramp = &embers,
        });
    }
    if (since(t, kneel_at)) |age| fit.dust(c, 148, ground, age, 3, 9, 14);
}

// the blow is square: four corners of light thrown apart
fn corners(c: Canvas, at: [2]f64, age: usize, size: f64, flat: f64) void {
    if (age > 8) return;
    const part = float(age) / 9;
    const r = size * (0.7 + 1.1 * (1 - (1 - part) * (1 - part)));
    const arm = r * (1 - part) * 0.9;
    const color = embers[@min(4, age / 2)];
    for ([4][2]f64{ .{ 1, 1 }, .{ -1, 1 }, .{ 1, -1 }, .{ -1, -1 } }) |way| {
        const x = at[0] + way[0] * r;
        const y = at[1] + way[1] * r * flat;
        const thick: usize = if (age < 3) 2 else 1;
        for (0..thick) |k| {
            const in = float(k);
            c.line(x - way[0] * in, y - way[1] * in, x - way[0] * arm, y - way[1] * in, &.{color});
            c.line(x - way[0] * in, y, x - way[0] * in, y - way[1] * arm * flat, &.{color});
        }
    }
}

// the block's print: the ground burnt square, it cools from the rim
fn print(c: Canvas, x: f64, struck: ?usize) void {
    const age = struck orelse return;
    if (age > 44) return;
    const heat = [_]Color{ .sand, .orange, .orange, .rust, .rust, .wine, .wine, .wine };
    const color = heat[@min(7, age / 5)];
    var dy: f64 = -2;
    while (dy <= 2) : (dy += 1) {
        var dx: f64 = -9;
        while (dx <= 9) : (dx += 1) {
            const rim = @abs(dx) == 9 or @abs(dy) == 2;
            if (age > 30 and !Canvas.keep_at(x + dx, ground + dy, float(44 - age) / 14)) continue;
            c.put(x + dx - dy, ground + dy, if (rim) .wine else color);
        }
    }
}
