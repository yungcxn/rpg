//! the big foe: a fang in its leg is an anchor, he is swung round it along the ground

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const twin_grip = @import("twin_grip.zig");
const duel = @import("duel.zig");
const fang_moves = @import("fang_moves.zig");

const Key = duel.Key;
const View = duel.View;
const float = duel.float;
const since = duel.since;
const ground = duel.ground;
const start_of = twin_grip.start_of;

const foe_x = 88;
const far = 32.0;
const lead = fang_moves.ready ++ fang_moves.bite(44, 58, 10, .left) ++ [_]Key{
    .{ .move = "fg_hunt", .hold = 1, .bare = .left },
    .{ .move = "fg_hunt", .frame = 1, .hold = 3, .x = 56, .bare = .left },
};
const shut = start_of(&lead, 5);

// from its front to its back, round the side toward us; later the same way home
const Orbit = struct { at: usize, long: usize, from: f64, to: f64 };
const first: Orbit = .{ .at = start_of(&lead, lead.len), .long = 13, .from = 180, .to = 0 };
const spin: fang_moves.Turning = .{
    .at = first.at + first.long,
    .turns = &.{ 8, 6, 5, 4, 4, 9 },
    .slows = 1,
    .from = foe_x + far,
    .rush = -1.5,
    .walks = 0.1,
};
const thrown = spin.at + 27;
const after = lead ++ [_]Key{
    .{ .move = "fg_sway", .hold = first.long, .x = foe_x + far },
    .{ .move = "fg_turn", .hold = spin.long() },
    .{ .move = "fg_set", .frame = 2, .hold = 8, .x = 134, .out = .cubic, .flip = true },
    .{ .move = "fg_hunt", .frame = 1, .hold = 3, .x = 136, .flip = true },
    .{ .move = "fg_hunt", .frame = 2, .hold = 4, .x = 138, .flip = true },
    .{ .move = "fg_fly", .hold = 3, .x = foe_x + far + 4, .lift = 4, .flip = true },
};
const second: Orbit = .{ .at = start_of(&after, after.len), .long = 15, .from = 0, .to = 180 };
const keys = after ++ [_]Key{
    .{ .move = "fg_sway", .hold = second.long, .x = foe_x - far, .lift = 0 },
    .{ .move = "fg_cord", .frame = 3, .hold = 9, .x = foe_x - far - 8, .out = .cubic },
    .{ .move = "fg_set", .frame = 5, .hold = 8 },
    .{ .move = "idle", .hold = 60 },
};
const falls = second.at + second.long;

// slow off the ground, fast past its side
fn degrees(orbit: Orbit, t: usize) f64 {
    const u = @min(1, float(t + 1 - orbit.at) / float(orbit.long));
    return orbit.from + (orbit.to - orbit.from) * std.math.pow(f64, u, 1.35);
}

fn swung(poses: *[132]duel.Pose) void {
    fang_moves.turned(poses, spin);
    // `turned` moves all that follows with the ring, here the keys know their place
    const went = @round(spin.x(spin.long() - 1)) - spin.from;
    for (poses[spin.end()..]) |*pose| pose.x -= went;
    for ([2]Orbit{ first, second }) |orbit| {
        for (poses[orbit.at..][0..orbit.long], orbit.at..) |*pose, t| {
            const a = degrees(orbit, t) * std.math.pi / 180.0;
            pose.x = @round(foe_x + 2 + @cos(a) * far);
            pose.y = @round(ground + @sin(a) * 6);
            // he hangs away from it: his hands point back at the leg
            const eighth = @mod(@round((degrees(orbit, t) + 180) / 45), 8);
            pose.frame = @intFromFloat(eighth);
        }
    }
}

fn hauled(v: View, orbit: Orbit) void {
    const age = since(v.t, orbit.at) orelse return;
    if (age > orbit.long + 3) return;
    const at = @min(v.t, orbit.at + orbit.long - 1);
    const now = degrees(orbit, at);
    const back = degrees(orbit, @max(orbit.at, at -| 4));
    const leg: [2]f64 = .{ foe_x, ground - 3 };
    twin_grip.sweep(v.c, .{
        .at = .{ foe_x + 2, ground - 4 },
        .rx = far + 8,
        .ry = 11,
        .a0 = back,
        .a1 = now + @as(f64, if (orbit.to < orbit.from) -8 else 8),
        .thick = 7,
        .eat = 0.28 * float(age -| (orbit.long - 1)),
        .bands = v.look().bands,
        .side = .front,
        .floor = ground + 8,
    });
    for (0..orbit.long / 3) |k| {
        const then = orbit.at + 3 * k;
        const pose = v.poses[@min(131, then)];
        if (since(v.t, then)) |old| twin_grip.dust(v.c, pose.x, pose.y, old, 2.4, 0, then);
    }
    if (age >= orbit.long) return;
    const hand = twin_grip.hand(v.cast, v.pose, "fist");
    const deg = std.math.atan2(leg[1] - hand[1], leg[0] - hand[0]) * 180 / std.math.pi;
    // the grip in his hand, the light drawn out to the tooth in its leg
    const tooth = twin_grip.tip(leg, deg, -9);
    twin_grip.blade(v.c, hand, deg, .{
        .len = @max(2, std.math.hypot(tooth[0] - hand[0], tooth[1] - hand[1])),
        .half = &.{ 1.9, 1.3, 1.6, 1.3, 1.9 },
        .ramp = &.{ if (v.t % 4 < 2) .purple else .sky, .snow },
    });
    duel.fang(v.c, tooth, deg, 1, 1, v.t % 4 < 2, v.look());
}

/// what flies off where a thrown one lands: rays, pieces, earth
fn crash(v: View, x: f64, at: usize, size: f64) void {
    const age = since(v.t, at) orelse return;
    const look = v.look();
    twin_grip.rays(v.c, .{ x, ground - 9 }, age, 9, size, look.embers);
    for ([2]f64{ -9, 9 }) |go| duel.dust(v, x + go, at, go);
    twin_grip.bits(v.c, age, .{
        .at = .{ x, ground - 9 },
        .n = 4 + 4 * v.act.level,
        .seed = at,
        .life = 14 + 3 * float(v.act.level),
        .dir = -70,
        .spread = 75,
        .far = 20 + 5 * float(v.act.level),
        .fall = 0.26,
        .ramp = look.embers,
        .shape = look.shape,
    });
}

fn under(v: View) void {
    fang_moves.dragged(v, spin, .back);
}

fn over(v: View) void {
    fang_moves.dragged(v, spin, .front);
    fang_moves.shed(v, spin);
    for (0..2) |k| if (since(v.t, shut + 5 * k)) |age| {
        duel.jaws(v.c, .{ foe_x - 6, ground - 11 }, 1, age, .{ .size = 20, .teeth = 3 }, v.look());
    };
    if (v.t >= shut + 8 and v.t < first.at) {
        duel.fang(v.c, .{ foe_x - 12, ground - 8 }, 40, 1, 1, v.t % 8 < 3, v.look());
    }
    hauled(v, first);
    hauled(v, second);
    crash(v, foe_x - 6, falls, 7);
    duel.dust(v, 124, thrown, 9);
}

const act: duel.Act = .{
    .level = 2,
    .x = 44,
    .keys = &keys,
    .lit = 5,
    .out = start_of(&keys, keys.len - 1) - 4,
    .foes = &.{.{
        .x = foe_x,
        .heavy = true,
        // it turns to him once he grinds in its back, and again as its leg is pulled away
        .turned = .{ thrown - 2, falls + 4 },
        .hits = &.{
            .{ .at = shut, .push = 1, .big = 2, .deg = 10 },
            .{ .at = shut + 5, .push = 1, .big = 2, .deg = 168 },
            .{ .at = spin.at + 3, .push = -1, .big = 2, .deg = 200 },
            .{ .at = spin.at + 9, .push = 0, .deg = 160, .quiet = true },
            .{ .at = spin.at + 14, .push = -1, .deg = 200, .quiet = true },
            .{ .at = spin.at + 18, .push = 0, .deg = 160, .quiet = true },
            .{ .at = spin.at + 22, .push = 1, .deg = 200, .big = 2 },
            .{ .at = second.at - 1, .push = 0, .deg = 150, .big = 2 },
            .{ .at = falls, .push = -3, .deg = -30, .big = 3, .hop = 3, .time = 12 },
            .{ .at = falls + 8, .push = 0, .quiet = true },
        },
    }},
    .paint = swung,
    .under = under,
    .over = over,
};

pub fn big(cast: duel.Cast, out: []Canvas) !void {
    duel.play(cast, out, act);
}
