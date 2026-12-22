//! a pole with a leaf of light at each end: three joints flung out, a sweep, a vault

const std = @import("std");
const fit = @import("fit.zig");
const Canvas = @import("../../Canvas.zig");
const Color = fit.Color;
const Key = fit.Key;
const float = fit.float;
const since = fit.since;
const ground = fit.ground;

const bands = [_]Color{ .snow, .snow, .sky, .sky, .purple, .navy };
const dying = [_]Color{ .sky, .purple, .navy };
const embers = [_]Color{ .snow, .sky, .sky, .purple };

const keys = [_]Key{
    .{ .move = "idle", .hold = 6, .deg = -58 },
    .{ .move = "st_staff", .frame = 0, .hold = 8, .deg = -24 },
    .{ .move = "st_staff", .frame = 1, .hold = 7, .x = 46, .deg = -2 },
    .{ .move = "st_staff", .frame = 2, .hold = 7, .x = 58, .deg = 0, .out = .expo },
    .{ .move = "st_staff", .frame = 2, .hold = 5 },
    .{ .move = "st_staff", .frame = 1, .hold = 6, .x = 54, .deg = -30 },
    // the sweep: his back, his left, his front
    .{ .move = "st_top_u", .hold = 3, .x = 56 },
    .{ .move = "st_top", .hold = 4, .flip = true },
    .{ .move = "st_top_d", .hold = 3 },
    .{ .move = "st_staff", .frame = 0, .hold = 5, .x = 60, .deg = -24 },
    // the run up, the pole down, over
    .{ .move = "dash", .frame = 1, .hold = 5, .x = 72, .deg = 10 },
    .{ .move = "st_staff", .frame = 3, .hold = 4, .x = 80, .lift = 2 },
    .{ .move = "st_staff", .frame = 4, .hold = 4, .x = 87, .lift = 13 },
    .{ .move = "st_staff", .frame = 4, .hold = 4, .x = 98, .lift = 24, .quarter = 3 },
    .{ .move = "st_staff", .frame = 4, .hold = 5, .x = 113, .lift = 29, .quarter = 2 },
    .{ .move = "st_staff", .frame = 4, .hold = 3, .x = 126, .lift = 24, .quarter = 1 },
    .{ .move = "st_staff", .frame = 6, .hold = 5, .x = 142, .lift = 9, .flip = true },
    .{ .move = "st_staff", .frame = 5, .hold = 3, .x = 146, .lift = 0, .flip = true },
    .{ .move = "st_staff", .frame = 5, .hold = 14, .flip = true },
    .{ .move = "st_staff", .frame = 0, .hold = 12, .flip = true, .x = 150 },
    .{ .move = "idle", .hold = 30, .flip = true },
};
const stab_at = fit.start_of(&keys, 3);
const sweep_at = fit.start_of(&keys, 6);
const plant_at = fit.start_of(&keys, 11);
const over_at = fit.start_of(&keys, 16);
const chop_at = fit.start_of(&keys, 17);
const rest_at = fit.start_of(&keys, 19);
const front_mob = 104;
const back_mob = 26;
const foot: [2]f64 = .{ 93, ground };

pub fn draw(cast: fit.Cast, out: []Canvas) !void {
    const poses = fit.plan(.{ 40, ground }, -58, &keys);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const state = fit.lit(t, 8, rest_at + 12);
        const swept = since(t, sweep_at);
        if (state.grown > 0) fit.glow(c, pose.x, ground, 15);
        const come = @min(back_mob, -12 + 1.1 * float(t));
        _ = fit.crab(c, cast, t, .{
            .x = come,
            .flip = false,
            .walk = come < back_mob,
        }, &.{.{ .at = sweep_at + 4, .push = -44, .hop = 9, .quarters = -4, .time = 20 }});
        const mob = fit.crab(c, cast, t, .{ .x = front_mob }, &.{
            .{ .at = stab_at + 1, .push = 8 },
            .{ .at = chop_at, .push = -26, .hop = 14, .quarters = -4, .time = 18 },
        });
        if (since(t, chop_at)) |age| cracked(c, age);
        const wide = swept != null and swept.? < 11;
        if (wide) ring(c, pose, swept.?, .back);
        const vaults = t >= plant_at and t < over_at;
        if (vaults) vault(c, cast, pose, t - plant_at, state);
        if (t >= over_at + 2 and t < over_at + 9) for (1..3) |k| {
            const old = poses[t -| k * 2];
            if (old.move.ptr == pose.move.ptr and old.x != pose.x)
                fit.ghost(c, cast, old, if (k == 1) .purple else .navy, 0.5);
        };
        fit.body(c, cast, pose, null);
        if (wide) ring(c, pose, swept.?, .front);
        if (!vaults and !wide) hold(c, cast, pose, t, state);
        if (since(t, stab_at + 1)) |age| {
            fit.rays(c, .{ front_mob - 4, ground - 9 }, age, 7, 7, &bands);
            fit.bits(c, age, .{
                .at = .{ front_mob - 6, ground - 9 },
                .n = 8,
                .dir = 190,
                .spread = 50,
                .ramp = &embers,
            });
        }
        if (since(t, sweep_at + 4)) |age| {
            fit.rays(c, .{ back_mob + 6, ground - 10 }, age, 7, 7, &bands);
            for (0..2) |k| fit.bits(c, age, .{
                .at = .{ 34 + float(k) * 42, ground },
                .n = 9,
                .seed = 40 + k,
                .dir = -90,
                .spread = 75,
                .far = 16,
                .ramp = &.{ .lime, .lime, .navy },
                .shape = .blade,
            });
        }
        if (since(t, plant_at)) |age| fit.dust(c, foot[0], ground, age, 2.6, 5, 2);
        if (since(t, chop_at)) |age| {
            fit.rays(c, .{ mob[0] + 6, ground - 9 }, age, 9, 10, &bands);
            chop(c, age);
            fit.bits(c, age, .{
                .at = .{ 116, ground },
                .n = 9,
                .seed = 9,
                .life = 22,
                .spread = 55,
                .far = 26,
                .fall = 0.3,
                .ramp = &.{ .rust, .rust, .wine },
                .shape = .clod,
            });
            fit.dust(c, 112, ground, age, 3.6, -14, 8);
            fit.dust(c, 124, ground, age, 3, 10, 9);
        }
    }
}

const Pole = struct { bow: [2]f64 = .{ 0, 0 }, near: f64 = 1, far: f64 = 1 };

// steel from end to end, a leaf of light on both
fn pole(c: Canvas, a: [2]f64, b: [2]f64, state: fit.Lit, how: Pole) void {
    const deg = std.math.radiansToDegrees(std.math.atan2(b[1] - a[1], b[0] - a[0]));
    const lean = std.math.radiansToDegrees(std.math.atan2(
        how.bow[1] * 4,
        @max(1, std.math.hypot(b[0] - a[0], b[1] - a[1])),
    ));
    fit.rope(c, a, b, how.bow, &.{ .ink, .sky, .ink });
    leaf(c, b, deg - lean, state, how.far);
    leaf(c, a, deg + 180 + lean, state, how.near);
}

fn leaf(c: Canvas, at: [2]f64, deg: f64, state: fit.Lit, grown: f64) void {
    fit.blade(c, at, deg, .{
        .len = 12 * state.grown * grown,
        .half = &.{ 0.8, 3, 2.6, 1.7, 0.5 },
        .ramp = if (state.hot) &.{ .sky, .snow } else glass[0..if (state.cold) 2 else 3],
    });
}
const glass = [_]Color{ .purple, .sky, .snow };

fn hold(c: Canvas, cast: fit.Cast, pose: fit.Pose, t: usize, state: fit.Lit) void {
    const grip = fit.hand(cast, pose, "fist");
    const stabbed = since(t, stab_at);
    if (stabbed != null and stabbed.? < 15) return jointed(c, grip, stabbed.?, state);
    var deg = if (pose.flip) 180 - pose.deg else pose.deg;
    if (since(t, over_at)) |age| if (t < rest_at) {
        // raised behind him as he falls, then all the way over
        deg = if (t < chop_at) -30 - float(age) * 8 else 172;
        const butt: [2]f64 = .{ grip[0] + 8, grip[1] - 2 };
        if (t >= chop_at) return pole(c, butt, .{ 124, ground - 5 }, state, .{});
    };
    const under = @max(0.2, @abs(@sin(std.math.degreesToRadians(deg))));
    const near = @min(13, (pose.y - grip[1]) / under);
    pole(c, fit.tip(grip, deg, -near), fit.tip(grip, deg, 24 - near), state, .{});
}

// three lengths of steel on a string of light, flung out one after the other and pulled back
fn jointed(c: Canvas, grip: [2]f64, age: usize, state: fit.Lit) void {
    const out = ([_]f64{ 0.55, 1, 1.1, 1.06, 1, 0.96, 0.92, 0.7, 0.4, 0.2, 0.08, 0, 0, 0, 0 })[age];
    const gap = 9 * out;
    var x = grip[0] - 10;
    const y = grip[1];
    leaf(c, .{ x, y }, 180, state, 0.8);
    for (0..3) |k| {
        const len: f64 = 8;
        if (k > 0) {
            const wave: f64 = if (age % 2 == 0) 1 else -1;
            fit.rope(c, .{ x, y }, .{ x + gap, y }, .{ 0, wave * out }, &.{ .sky, .snow, .sky });
            x += gap;
        }
        c.line(x, y, x + len, y, &.{ .ink, .sky, .ink });
        c.line(x, y - 1, x, y + 1, &.{.snow});
        x += len;
    }
    leaf(c, .{ x, y }, 0, state, 1 + 0.3 * out);
    // the air torn along the thrust
    if (age < 6) for (0..5) |k| {
        const lane = float(k) * 3 - 6;
        const from = grip[0] + 6 + fit.noise(k, 4) * 18 + float(age) * 4;
        const to = x + 4 - @abs(lane) * 1.5;
        if (to > from and @abs(lane) > 1) c.line(from, y + lane, to, y + lane, &.{
            bands[@min(4, age + 1)],
        });
    };
}

fn ring(c: Canvas, pose: fit.Pose, age: usize, side: fit.Side) void {
    const turned = @min(1, float(age + 1) / 7);
    const eat = @max(0, float(age) - 4) / 6.5;
    fit.sweep(c, .{
        .at = .{ pose.x, ground - 9 },
        .rx = 33,
        .ry = 12,
        .tilt = 4,
        .a0 = -30,
        .a1 = -30 - 350 * turned,
        .thick = 15,
        .bands = if (age < 7) &bands else &dying,
        .blunt = true,
        .eat = @min(0.95, eat),
        .strands = true,
        .side = side,
    });
    const deg = (-30 - 350 * turned) * std.math.pi / 180.0;
    const end: [2]f64 = .{ pose.x + @cos(deg) * 23, ground - 9 + @sin(deg) * 8 };
    if ((end[1] < ground - 9) != (side == .back)) return;
    const near: [2]f64 = .{ pose.x - @cos(deg) * 12, ground - 9 - @sin(deg) * 4 };
    pole(c, near, end, .{ .grown = 1 }, .{ .near = 0.7 });
}

fn vault(c: Canvas, cast: fit.Cast, pose: fit.Pose, age: usize, state: fit.Lit) void {
    const grip = fit.hand(cast, pose, "fist");
    if (age >= 15) {
        const from = fit.tip(grip, 100 + float(age - 15) * 60, 14);
        return pole(c, from, .{ 2 * grip[0] - from[0], 2 * grip[1] - from[1] }, state, .{});
    }
    const load = @sin(std.math.pi * @min(1, float(age) / 14));
    const away = fit.tip(grip, std.math.radiansToDegrees(std.math.atan2(
        grip[1] - foot[1],
        grip[0] - foot[0],
    )), 7);
    pole(c, .{ foot[0], foot[1] - 5 }, away, state, .{ .bow = .{ 5 * load, 3 * load } });
}

// the whole half circle at once, blunt at its end like the leaf
fn chop(c: Canvas, age: usize) void {
    if (age > 6) return;
    fit.sweep(c, .{
        .at = .{ 142, ground - 6 },
        .rx = 38,
        .ry = 42,
        .a0 = -30,
        .a1 = -184,
        .thick = 17 - float(age) * 1.6,
        .bands = if (age < 2) &bands else &dying,
        .blunt = true,
        .eat = ([_]f64{ 0, 0, 0.25, 0.5, 0.7, 0.82, 0.92 })[age],
        .strands = true,
        .floor = ground,
    });
}

// the ground split where the leaf went in, lit from below, cooling
fn cracked(c: Canvas, age: usize) void {
    if (age > 34) return;
    const cooling = [_]Color{ .snow, .sky, .sky, .purple, .purple, .navy, .navy };
    const color = cooling[age / 5];
    fit.glow(c, 112, ground, 26 - float(age));
    const ways = [_][3]f64{ .{ -18, 1, 3 }, .{ 13, 2, -2 }, .{ -9, 5, 1 }, .{ 7, 6, 2 } };
    for (ways) |way| {
        const u = @min(1, float(age + 1) / 3);
        const mid: [2]f64 = .{ 112 + way[0] * 0.5 * u, ground + way[2] * 0.6 };
        c.line(112, ground, mid[0], mid[1], &.{color});
        if (age < 26) c.line(mid[0], mid[1], 112 + way[0] * u, ground + way[1], &.{color});
    }
}
