//! two short fangs of light: he never stops turning, at last he is a top that skips over the crabs

const fit = @import("fit.zig");
const Canvas = @import("../../Canvas.zig");
const Color = fit.Color;
const Key = fit.Key;
const float = fit.float;
const since = fit.since;
const ground = fit.ground;

const bands = [_]Color{ .snow, .snow, .pink, .pink, .purple };
const dying = [_]Color{ .pink, .purple, .purple };
const glass = [_]Color{ .purple, .pink, .snow };
const embers = [_]Color{ .snow, .pink, .pink, .purple };

fn turn(comptime from: f64, comptime to: f64, comptime back: bool) [3]Key {
    const ways = [2][3][]const u8{
        .{ "st_top_u", "st_top", "st_top_d" }, .{ "st_top_d", "st_top", "st_top_u" },
    };
    const views = ways[@intFromBool(back)];
    const go = to - from;
    return .{
        .{ .move = views[0], .hold = 3, .x = from + go * 0.2 },
        .{ .move = views[1], .hold = 2, .x = from + go * 0.55, .flip = true },
        .{ .move = views[2], .hold = 2, .x = to },
    };
}

fn spin_keys(comptime n: usize) [n]Key {
    var out: [n]Key = undefined;
    for (&out, 0..) |*key, i| key.* = .{
        .move = ([4][]const u8{ "st_top", "st_top_d", "st_top", "st_top_u" })[i % 4],
        .frame = 1,
        .hold = 1,
        .flip = i % 4 == 2,
    };
    return out;
}

const chain = [_]Key{
    .{ .move = "idle", .hold = 7 },
    .{ .move = "st_twin", .frame = 2, .hold = 4 },
    .{ .move = "st_twin", .frame = 0, .hold = 5 },
} ++ turn(16, 34, false) ++ [_]Key{
    .{ .move = "st_twin", .frame = 1, .hold = 6, .x = 40, .out = .cubic },
} ++ turn(40, 48, true) ++ [_]Key{
    .{ .move = "st_twin", .frame = 3, .hold = 4 },
    .{ .move = "st_twin", .frame = 2, .hold = 6, .x = 54, .out = .cubic },
    .{ .move = "st_twin", .frame = 2, .hold = 5 },
};
const top_frames = 46;
const keys = chain ++ spin_keys(top_frames) ++ [_]Key{
    .{ .move = "st_top_d", .hold = 3, .x = 157 },
    .{ .move = "st_twin", .frame = 2, .hold = 14 },
    .{ .move = "idle", .hold = 40 },
};
const first = 21;
const second = 37;
const leap_at = fit.start_of(&keys, chain.len);
const land_at = leap_at + top_frames;
const mobs = [3]f64{ 64, 100, 134 };
const touch = [3]usize{ leap_at + 11, leap_at + 23, leap_at + 35 };

// from crab to crab: down on each shell, up off it
fn hop(age: usize) struct { x: f64, lift: f64 } {
    const stops = [_][3]f64{
        .{ 0, 54, 0 }, .{ 11, 72, 10 }, .{ 23, 106, 10 }, .{ 35, 138, 10 }, .{ 46, 156, 0 },
    };
    const at = float(age);
    for (stops[0 .. stops.len - 1], stops[1..]) |a, b| if (at <= b[0]) {
        const u = (at - a[0]) / (b[0] - a[0]);
        return .{
            .x = @round(a[1] + (b[1] - a[1]) * u),
            .lift = @round(a[2] + (b[2] - a[2]) * u + 4 * 11 * u * (1 - u)),
        };
    };
    return .{ .x = 156, .lift = 0 };
}

fn fang(c: Canvas, from: [2]f64, deg: f64, state: fit.Lit, bow: f64) void {
    if (state.end) |age| if (age >= 4 and age < 9) {
        const at = fit.tip(from, deg, 7 + float(age));
        c.line(at[0], at[1], at[0] - 1, at[1] - 1, &.{.purple});
    };
    fit.blade(c, from, deg, .{
        .len = 11 * state.grown,
        .half = &.{ 1.6, 2.4, 2.1, 1.3, 0.5 },
        .bow = bow,
        .ramp = if (state.hot) &.{ .pink, .snow } else glass[0..if (state.cold) 2 else 3],
    });
}

fn whirl(c: Canvas, at: [2]f64, spin: f64, tilt: f64, r: f64, eat: f64, side: fit.Side) void {
    for (0..2) |k| fit.sweep(c, .{
        .at = at,
        .rx = r,
        .ry = r * 0.36,
        .tilt = tilt,
        .a0 = spin + 180 * float(k) - 165,
        .a1 = spin + 180 * float(k),
        .thick = 14,
        .eat = eat,
        .bands = &bands,
        .side = side,
        .seed = k,
    });
}

pub fn draw(cast: fit.Cast, out: []Canvas) !void {
    var poses = fit.plan(.{ 16, ground }, 0, &keys);
    for (0..top_frames) |age| {
        const at = hop(age);
        poses[leap_at + age].x = at.x;
        poses[leap_at + age].lift = at.lift;
    }
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const state = fit.lit(t, 8, land_at + 12);
        const top = t >= leap_at and t < land_at;
        const heart: [2]f64 = .{ pose.x, ground - pose.lift - 9 };
        if (state.grown > 0) fit.glow(c, pose.x, ground, if (top) 26 else 14);
        for (mobs, touch, 0..) |x, hit, k| {
            const blows = [_]fit.Blow{
                .{ .at = first, .push = 3 },
                .{ .at = second, .push = 5, .hop = 3 },
                .{ .at = hit, .push = 0, .time = 4 },
                .{ .at = hit + 4, .push = -5, .hop = 10, .quarters = 4, .time = 14 },
            };
            _ = fit.crab(c, cast, t, .{ .x = x }, if (k == 0) &blows else blows[2..]);
        }
        const spin = float(t) * 100;
        const wobble = @sin(float(t) * 0.42) * 13;
        const calm = float(t -| (land_at - 8)) * 0.07;
        if (top) for (1..3) |back| {
            const old = poses[@max(leap_at, t -| back * 3)];
            whirl_ghost(c, .{ old.x, ground - old.lift - 9 }, wobble, 17 - float(back) * 2, back);
        };
        if (top) whirl(c, heart, spin, wobble, 23, calm, .back);
        fit.body(c, cast, pose, null);
        if (top) whirl(c, heart, spin, wobble, 23, calm, .front);
        if (!top) blades(c, cast, pose, state);
        cuts(c, poses[first], t);
        crossed(c, t);
        for (touch, mobs, 0..) |hit, x, k| if (since(t, hit)) |age| {
            fit.rays(c, .{ x + 3, ground - 13 }, age, 8, 8, &.{ .snow, .snow, .pink, .purple });
            fit.bits(c, age, .{
                .at = .{ x + 4, ground - 13 },
                .n = 9,
                .seed = k + 20,
                .dir = -60,
                .spread = 70,
                .far = 24,
                .ramp = &embers,
            });
        };
        if (top) for (0..3) |k| fit.bits(c, (t + k * 3) % 9, .{
            .at = .{ poses[t - (t + k * 3) % 9].x, ground - 1 },
            .n = 3,
            .seed = t - (t + k * 3) % 9,
            .life = 11,
            .spread = 90,
            .far = 13,
            .ramp = &.{ .lime, .lime, .navy },
            .shape = .blade,
        });
        if (since(t, leap_at)) |age| fit.dust(c, 50, ground, age, 3, -7, 3);
        if (since(t, land_at)) |age| {
            fit.dust(c, 150, ground, age, 3.4, -8, 5);
            fit.dust(c, 164, ground, age, 3, 7, 6);
        }
    }
}

fn whirl_ghost(c: Canvas, at: [2]f64, tilt: f64, r: f64, back: usize) void {
    fit.sweep(c, .{
        .at = at,
        .rx = r,
        .ry = r * 0.3,
        .tilt = tilt,
        .a0 = 90,
        .a1 = 270,
        .thick = 3.5 - float(back),
        .bands = &.{ .purple, .navy },
    });
}

fn blades(c: Canvas, cast: fit.Cast, pose: fit.Pose, state: fit.Lit) void {
    if (state.grown <= 0 and state.end == null) return;
    const right = fit.hand(cast, pose, "fist");
    const left = fit.hand(cast, pose, "hand_l");
    const way: f64 = if (pose.flip) -1 else 1;
    const ahead: f64 = if (pose.flip) 180 else 0;
    const angles: [2]f64 = pick: {
        if (fit.is(pose.move, "st_twin")) break :pick ([4][2]f64{
            .{ -38, 168 }, .{ -8, 188 }, .{ -62, -118 }, .{ -40, -140 },
        })[pose.frame];
        if (fit.is(pose.move, "st_top_d")) break :pick .{ 180, 0 };
        if (fit.is(pose.move, "st_top_u")) break :pick .{ 0, 180 };
        break :pick .{
            ahead - 20 * way, ahead + 180 + 20 * way,
        };
    };
    fang(c, left, angles[1], state, -1.6);
    fang(c, right, angles[0], state, 1.6);
}

// the pair in one light, level, a dark line between the two
fn cuts(c: Canvas, pose: fit.Pose, t: usize) void {
    const age = since(t, first) orelse return;
    if (age > 5) return;
    const eat = ([_]f64{ 0, 0, 0.3, 0.55, 0.75, 0.88 })[age];
    fit.sweep(c, .{
        .at = .{ pose.x + 9, ground - 10 },
        .rx = 25,
        .ry = 12,
        .tilt = -8,
        .a0 = 205,
        .a1 = -15,
        .thick = 15 - float(age) * 1.5,
        .split = true,
        .eat = eat,
        .bands = if (age < 2) &bands else &dying,
        .side = .front,
    });
    fit.rays(c, .{ mobs[0] - 4, ground - 9 }, age, 6, 6, &.{ .snow, .snow, .pink, .purple });
}

fn crossed(c: Canvas, t: usize) void {
    const age = since(t, second) orelse return;
    if (age < 13) fit.bits(c, age, .{
        .at = .{ mobs[0] + 2, ground - 8 },
        .n = 8,
        .dir = -50,
        .spread = 60,
        .far = 20,
        .ramp = &embers,
    });
    if (age > 5) return;
    // the second over the first, its dark rim marks where they cross
    const heart: [2]f64 = .{ mobs[0] + 3, ground - 12 };
    const eat = ([_]f64{ 0, 0, 0.25, 0.5, 0.72, 0.88 })[age];
    const wide = ([_]f64{ 4.6, 4, 3, 2.2, 1.5, 0.8 })[age];
    for ([2]f64{ -1, 1 }) |way| {
        const deg = if (way > 0) @as(f64, 42) else 138;
        const from = fit.tip(heart, deg + 180, 24 - 46 * eat);
        fit.blade(c, from, deg, .{
            .len = 47 * (1 - eat),
            .half = &.{ 0.5, wide * 0.6, wide, wide * 0.8, 0.5 },
            .bow = -5 * way,
            .ramp = if (age < 2) &.{ .purple, .pink, .snow } else &.{ .purple, .pink },
        });
    }
}
