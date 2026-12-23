//! set a, the vaulter: stabs, the wheel, the leap over; what he flew he hits with

const ease = @import("engine:ease.zig");
const shaft_fit = @import("shaft_fit.zig");
const kit = @import("../kit.zig");
const hops = @import("hops.zig");
const leap = @import("leap.zig");
const pole = @import("pole.zig");
const Canvas = @import("../../Canvas.zig");
const Key = shaft_fit.Key;
const float = shaft_fit.float;
const since = shaft_fit.since;
const ground = shaft_fit.ground;

const Draw = fn (shaft_fit.Cast, []Canvas) anyerror!void;
const frames = 132;

// one leap and its slam come first; where the chain begins after it
const opening = 23;
const begins = 92;
const near_foe = begins + 50;
const field = 176 + hops.repeat;

const pair = [_]Key{
    .{ .move = "sf_stab", .frame = 0, .hold = 5, .x = 94, .deg = -12, .slide = 8, .out = .cubic },
    .{ .move = "sf_stab", .frame = 1, .hold = 2, .x = 105, .deg = 0, .slide = -9 },
    // held while the light of the leaves goes on alone
    .{ .move = "sf_stab", .frame = 2, .hold = 8, .x = 108, .slide = -10, .out = .cubic },
    // half round over the top, the other end through
    .{ .move = "sf_stab", .frame = 4, .hold = 5, .x = 111, .deg = -150, .slide = 0 },
    .{ .move = "sf_stab", .frame = 3, .hold = 2, .x = 119, .deg = -180, .slide = 9 },
    .{ .move = "sf_stab", .frame = 3, .hold = 5, .x = 122, .slide = 10, .out = .cubic },
};
const long_stab = [_]Key{
    .{ .move = "sf_stab", .frame = 0, .hold = 6, .x = 120, .deg = -360, .slide = 8, .out = .cubic },
    .{ .move = "sf_stab", .frame = 1, .hold = 2, .x = 130, .slide = -9 },
    .{ .move = "sf_stab", .frame = 2, .hold = 7, .x = 134, .slide = -11, .out = .cubic },
};
const shot_out = [_]Key{
    .{ .move = "sf_stab", .frame = 0, .hold = 7, .x = 116, .deg = -360, .slide = 9, .out = .cubic },
    .{ .move = "sf_stab", .frame = 1, .hold = 2, .x = 124, .slide = -9 },
    .{ .move = "sf_stab", .frame = 2, .hold = 12, .x = 128, .slide = -9, .out = .cubic },
};

fn steps(comptime from: f64, comptime go: f64, comptime n: usize) [n]Key {
    var out: [n]Key = undefined;
    for (&out, 0..) |*key, i| key.* = .{
        .move = "sf_whirl",
        .frame = i % 4,
        .hold = 6,
        .x = from + go * float(i + 1),
        .deg = -360,
        .slide = 0,
    };
    return out;
}

const Turn = struct { at: usize, off: usize, shots: []const usize };
// a shot is spat so long before the wheel turns; its way to it, once round, back to who spat it
const early = 8;
const meet = 12;
const ridden = 12;
const returns = 10;

pub fn light(comptime level: usize) Draw {
    const third = if (level == 1) long_stab else shot_out;
    const far = if (level == 1) 134 else 128;
    const go = ([_]f64{ 1.6, 2, 2.4 })[level - 1];
    const count = ([_]usize{ 6, 5, 5 })[level - 1];
    // let go: the turn ends in a stab
    const flung = [_]Key{
        .{ .move = "sf_stab", .frame = 0, .hold = 4, .deg = -368, .slide = 9 },
        .{ .move = "sf_stab", .frame = 1, .hold = 2, .x = far + go * count + 10, .deg = -360 },
        .{ .move = "sf_stab", .frame = 2, .hold = 9, .slide = -9, .out = .cubic },
    };
    const keys = pair ++ third ++ steps(far, go, count) ++ flung ++ [_]Key{
        .{ .move = "sf_stab", .frame = 4, .hold = 5, .deg = -380, .slide = -4 },
        .{ .move = "sf_rest", .hold = 40, .deg = -423, .slide = -6, .out = .expo },
    };
    const first_at = opening + shaft_fit.start_of(&keys, 1);
    const second_at = opening + shaft_fit.start_of(&keys, 4);
    const third_at = opening + shaft_fit.start_of(&keys, 7);
    const turn_at = opening + shaft_fit.start_of(&keys, 9);
    // the burning leaves are spent: one press, two hits
    const again = first_at + 6;
    const turn: Turn = .{
        .at = turn_at,
        .off = turn_at + 6 * count,
        .shots = ([_][]const usize{ &.{8}, &.{ 0, 13 }, &.{ 0, 7, 14 } })[level - 1],
    };
    // the rim walks up to the crab again: it is batted off once more, if there is time for it
    const meets_at = turn_at + @as(usize, @intFromFloat(@ceil((138 - far) * 6 / go)));
    const batted_at = if (meets_at + 2 < turn.off) meets_at else shaft_fit.never;
    const tone = level - 1;
    const Scene = struct {
        fn draw(small: shaft_fit.Cast, out: []Canvas) !void {
            const cast = hops.wide_cast(small, field);
            const look: pole.Look = .{ .level = tone };
            const start: hops.Track = .{ .cast = cast, .x = 30 };
            var leapt: hops.Scene = .{ .track = start, .level = tone };
            const track = &leapt.track;
            leaps(track);
            const struck_at = track.slams[0].at;
            const chain = shaft_fit.plan(.{ begins, ground }, 0, &keys);
            const poses = &track.poses;
            @memcpy(poses[opening..], chain[0 .. frames - opening]);
            const last_at = turn.off + 4;
            const spitter: f64 = if (level == 3) 218 else 222;
            for (out, 0..) |to, t| {
                const c = try cast.env.canvas(9);
                defer hops.cut_out(c, to, leapt.camera(t, 46, hops.repeat));
                const pose = poses[t];
                const turning = t >= turn.at and t < turn.off;
                var near: [9]shaft_fit.Blow = undefined;
                near[0] = .{ .at = first_at + 1, .push = 2 };
                near[1] = .{ .at = second_at + 1, .push = 6 };
                near[2] = .{ .at = third_at + 1, .push = 11, .hop = 4 };
                // at the first touch
                near[3] = .{ .at = turn.at + 1, .push = 17, .hop = 7, .time = 11 };
                near[4] = .{ .at = last_at + 1, .push = 10, .hop = 9, .time = 11 };
                near[5] = .{ .at = batted_at, .push = 12, .hop = 3, .time = 8 };
                // the slam, its leaf, the second hit of the first stab
                near[6] = .{ .at = struck_at, .push = 2 };
                near[7] = .{ .at = struck_at + 2, .push = 12, .hop = 10, .time = 9 };
                near[8] = .{ .at = again + 1, .push = 5, .hop = 4 };
                if (level == 3) near[4] = .{
                    .at = last_at + 1,
                    .push = 20,
                    .hop = 14,
                    .quarters = 4,
                    .time = 18,
                };
                _ = shaft_fit.crab(c, cast, t, .{ .x = near_foe - 14 }, &near);
                const blows = try struck(cast, spitter, last_at, again);
                _ = shaft_fit.crab(c, cast, t, .{ .x = spitter }, blows);
                if (t < opening) {
                    try leapt.draw(c, t);
                    continue;
                }
                const hub: [2]f64 = .{ pose.x + 9, ground - 17 };
                const spent = @min(9, t -| turn.off);
                if (t >= turn.at) shaft_fit.glow(c, hub[0], ground, 26 - 6 * float(spent));
                if (!turning) leap.wake(c, cast, poses, t, tone);
                shaft_fit.body(c, cast, pose, null);
                if (turning) {
                    const age = t - turn.at;
                    const open = @min(1, float(age + 2) / 5) * @min(1, float(turn.off - t) / 3);
                    // up before him out of the last stab, down again into the next
                    const up = @min(1, float(age + 1) / 4);
                    const fist = shaft_fit.hand(cast, pose, "fist");
                    const raised = kit.mix(.{ fist[0] + 6, fist[1] }, hub, up);
                    const next = poses[turn.off];
                    const low = shaft_fit.hand(cast, next, "fist");
                    const left = @min(1, float(turn.off - t) / 5);
                    const at = kit.mix(.{ low[0] - next.slide, low[1] }, raised, left);
                    try leap.stretched(c, cast, .{ pose.x + 3, ground - 10 }, at);
                    try leap.wheel(c, cast, .{
                        .at = at,
                        .deg = leap.stepped(age),
                        .span = 60 + (if (level == 1) @as(f64, 25) else 95) * open,
                        .fat = 2 + (if (level == 1) @as(f64, 1.5) else 6) * open,
                    }, look);
                    mowed(c, hub[0], age);
                    off_the_rim(c, at, age, tone);
                    if (since(age, 1)) |done| {
                        hit(c, .{ hub[0] + 23, ground - 13 }, done, .{ 52, 1.2, -30 });
                    }
                    if (since(t, batted_at)) |done| {
                        hit(c, .{ hub[0] + 24, ground - 12 }, done, .{ 53, 1.2, -30 });
                    }
                    for (turn.shots) |spat_at| try carried(c, at, age, spat_at);
                } else if (level > 1 and since(t, third_at) != null and t < third_at + 14) {
                    try shot(c, cast, pose, t - third_at, look, 1);
                } else if (level == 3 and t >= last_at and t < last_at + 14) {
                    try shot(c, cast, pose, t - last_at, look, 1.5);
                } else {
                    const roots = try leap.gripped(c, cast, pose, look);
                    if (t < again) leap.burning(c, roots, t, .{ .level = tone });
                }
                if (t >= turn.off and spent < 4) {
                    const fist = shaft_fit.hand(cast, pose, "fist");
                    leap.fading(c, .{ fist[0] - pose.slide, fist[1] }, spent, tone);
                }
                strikes(c, cast, poses, t);
                double(c, cast, poses, t, spitter);
                for (turn.shots, 0..) |at, n| {
                    spat(c, t, turn.at - early + at, spitter - 9, poses, n);
                }
                try leapt.left_behind(c, t);
            }
        }

        /// one press of heavy: plant, over, down; its light burns on in the leaves
        fn leaps(track: *hops.Track) void {
            track.go(.{ .move = "sf_rest", .hold = 2 });
            track.go(.{
                .move = "dash",
                .frame = 1,
                .hold = 2,
                .x = 8,
                .deg = -100,
                .slide = 4,
            });
            const foot: [2]f64 = .{ 60, ground - 1 };
            track.grip = 20;
            track.fly(foot, 3, 2, false);
            track.swing(foot, 5, -52);
            track.slam(.{ .x = begins - track.x, .top = 24, .rise = 3, .hang = 1 });
            track.pay(opening - track.t);
        }

        /// the fire leaves the leaf and strikes once more: 1 a needle through the foe, 2 a leaf
        /// that flies on, 3 a bolt that jumps to the next foe
        fn double(
            c: Canvas,
            cast: shaft_fit.Cast,
            poses: []const shaft_fit.Pose,
            t: usize,
            other: f64,
        ) void {
            const age = since(t, again) orelse return;
            const pose = poses[again];
            const y = shaft_fit.hand(cast, pose, "fist")[1];
            const from = pose.x + 34;
            const foe = near_foe + 5;
            if (age > 0) hit(c, .{ foe, y }, age - 1, .{ 77, 1.5, 180 });
            switch (level) {
                1 => leap.lance(c, from - 12, foe + 22, y, age, 4, tone),
                2 => leap.flung_leaf(c, .{ from, y }, foe + 40, age, tone),
                else => {
                    if (age > 7) return;
                    const near: [2]f64 = .{ foe - 4, y };
                    leap.lance(c, from - 12, foe, y, age, 3, tone);
                    if (age < 2) return;
                    leap.arc(c, near, .{ other - 8, y - 3 }, age / 2, age > 5);
                    if (age < 5) leap.arc(c, near, .{ other - 10, y + 5 }, age / 2 + 4, true);
                },
            }
        }

        // its number, how big it is, which way it goes off
        fn hit(c: Canvas, at: [2]f64, age: usize, how: struct { usize, f64, f64 }) void {
            leap.blow(c, at, age, .{
                .seed = how[0],
                .big = how[1],
                // leaves fall slowly: up and off him
                .dir = if (level == 2) -75 else how[2],
                .level = tone,
            });
        }

        fn struck(
            cast: shaft_fit.Cast,
            x: f64,
            last_at: usize,
            bolt_at: usize,
        ) ![]const shaft_fit.Blow {
            const blows = try cast.env.arena.alloc(shaft_fit.Blow, turn.shots.len + 2);
            const home = turn.at - early + meet + ridden + returns;
            for (blows[0..turn.shots.len], turn.shots) |*b, at| b.* = .{
                .at = if (level == 2) home + at else shaft_fit.never,
                .push = 3,
            };
            blows[turn.shots.len] = .{
                .at = last_at + 3,
                .push = if (level == 3) 243 - x else 5,
                .hop = if (level == 3) 12 else 5,
                .quarters = if (level == 3) 4 else 0,
                .time = if (level == 3) 18 else 9,
            };
            blows[turn.shots.len + 1] = .{
                .at = if (level == 3) bolt_at + 3 else shaft_fit.never,
                .push = 2,
                .hop = 3,
            };
            return blows;
        }

        /// caught by the leaf that met it, it goes round on the rim; level 3 keeps all it caught
        fn carried(c: Canvas, hub: [2]f64, age: usize, spat_at: usize) !void {
            if (level == 1) return;
            const caught = since(age + early, spat_at + meet) orelse return;
            if (level == 2 and caught >= ridden) return;
            const deg = 30 * float(caught) - 6;
            for (0..5) |k| {
                const back = shaft_fit.tip(hub, deg - 11 * float(5 - k), 23);
                c.disc(back[0], back[1], 0.6 + 0.35 * float(k), if (k < 3) .orange else .snow, 1);
            }
            const at = shaft_fit.tip(hub, deg, 23);
            c.disc(at[0], at[1], 4, .ink, 1);
            c.disc(at[0], at[1], 3, .orange, 1);
            c.disc(at[0], at[1], 1.6, .snow, 1);
        }

        fn strikes(
            c: Canvas,
            cast: shaft_fit.Cast,
            poses: []const shaft_fit.Pose,
            t: usize,
        ) void {
            var y = shaft_fit.hand(cast, poses[first_at + 1], "fist")[1];
            if (since(t, first_at)) |age| {
                leap.lance(c, 112, 140, y, age, 3, tone);
                if (age > 0) hit(c, .{ 138, y }, age - 1, .{ 1, 1, 180 });
            }
            y = shaft_fit.hand(cast, poses[second_at + 1], "fist")[1];
            if (since(t, second_at)) |age| {
                leap.lance(c, 124, 150, y, age, 3, tone);
                if (age > 0) hit(c, .{ 146, y }, age - 1, .{ 2, 1.1, 190 });
            }
            y = shaft_fit.hand(cast, poses[third_at + 2], "fist")[1];
            if (since(t, third_at)) |age| {
                if (level == 1) leap.lance(c, 138, 168, y, age, 4, tone);
                if (age > 0) hit(c, .{ 158, y }, age - 1, .{ 3, 1.5, 200 });
            }
            const off = since(t, turn.off) orelse return;
            const thrust = poses[turn.off + 6];
            y = shaft_fit.hand(cast, thrust, "fist")[1];
            if (level == 3) {
                const drops = poses[turn.off];
                const fist = shaft_fit.hand(cast, drops, "fist");
                return let_go(c, .{ fist[0] - drops.slide, fist[1] }, .{ thrust.x + 40, y }, off);
            }
            const age = since(off, 4) orelse return;
            leap.lance(c, thrust.x + 8, thrust.x + 42, y, age, 5, tone);
            if (age > 0) hit(c, .{ thrust.x + 34, y }, age - 1, .{ 41, 1.6, 200 });
        }

        /// what circled in the wheel runs to its point and flies before the pieces
        fn let_go(c: Canvas, hub: [2]f64, point: [2]f64, age: usize) void {
            for (0..3) |n| {
                const u = float(age) / 4;
                const behind = float(n) * 9;
                const deg = 30 * float(turn.off - turn.at + early - meet - turn.shots[n]) - 6;
                const near: [2]f64 = .{ point[0] - 18 - behind, point[1] };
                const at: [2]f64 = if (age < 4)
                    kit.mix(shaft_fit.tip(hub, deg + 30 * float(age), 23), near, u * u)
                else
                    .{ near[0] + 15 * float(age - 3), near[1] };
                if (at[0] > field) continue;
                if (age >= 4) leap.lance(c, at[0] - 14, at[0], at[1], 1, 2, tone);
                c.disc(at[0], at[1], 4, .ink, 1);
                c.disc(at[0], at[1], 3, .orange, 1);
                c.disc(at[0], at[1], 1.6, .snow, 1);
            }
        }

        // a crab's shot: to the wheel, and by level off into the grass or back where it came from
        fn spat(c: Canvas, t: usize, at: usize, from: f64, poses: anytype, n: usize) void {
            const age = since(t, at) orelse return;
            const wall = poses[@min(frames - 1, at + meet)].x + 31;
            const y = ground - 19 - float(n % 2) * 3;
            if (age < meet) {
                const x = from + (wall - from) * float(age) / meet;
                if (age < 3) c.disc(from + 1, y, 3 - float(age), .snow, 1);
                return leap.spit(c, .{ x, y }, -1, t, false);
            }
            const gone = age - meet;
            if (level == 3) return;
            if (gone < 5) {
                shaft_fit.rays(c, .{ wall, y }, gone, .{
                    .n = 6,
                    .r = 5,
                    .ramp = pole.accents[tone].rays,
                });
            }
            leap.shed(c, .{ wall, y }, gone, .{
                .n = 3,
                .seed = n + 20,
                .dir = -30,
                .spread = 70,
                .far = 14,
                .level = tone,
            });
            if (level == 1) {
                // the leaf comes down on it: into the grass before the crab, where it burns out
                const falls = 7;
                const from_x = wall + float(@min(gone, falls)) * 0.4;
                const at_y = y - 1.2 * float(gone) + 0.55 * float(gone * gone);
                if (gone < falls) return leap.spit(c, .{ from_x, @min(at_y, ground) }, 1, t, true);
                const lain = gone - falls;
                leap.earth(c, from_x, lain, 9, 0.7);
                if (lain < 26) {
                    const burnt = 5 - float(lain) * 0.12;
                    c.line(from_x - burnt, ground + 1, from_x + burnt, ground + 1, &.{.navy});
                    if (lain < 16) c.disc(from_x, ground, 2.4 - float(lain) * 0.1, .sky, 1);
                    if (lain < 8) c.put(from_x, ground - 1, .snow);
                }
                return;
            }
            const back = since(gone, ridden) orelse return;
            if (back < returns) {
                const x = wall + (from - wall) * float(back) / returns;
                leap.lance(c, wall, x, y, 2 + back / 4, 1, tone);
                return leap.spit(c, .{ x, y }, 1, t, true);
            }
            hit(c, .{ from, y }, back - returns, .{ n + 7, 1.3, 180 });
        }
    };
    return Scene.draw;
}

/// each half turn a leaf goes through the grass before his feet
fn mowed(c: Canvas, x: f64, age: usize) void {
    for (0..3) |back| {
        const turn = age / 6 -| back;
        if (back > 0 and age / 6 < back) break;
        shaft_fit.bits(c, age - turn * 6, .{
            .at = .{ x + 2, ground + 5 },
            .n = 5,
            .seed = turn * 5,
            .dir = -130,
            .spread = 40,
            .far = 13,
            .fall = 0.22,
            .ramp = &.{ .lime, .lime, .navy },
            .shape = .blade,
            .floor = ground + 6,
        });
    }
}

/// what the turning light loses: leaves flung off its top, or bolts that leap from leaf to leaf
fn off_the_rim(c: Canvas, hub: [2]f64, age: usize, tone: usize) void {
    if (tone == 0) return;
    if (tone == 2) {
        const beat = age / 5;
        if (age % 5 > 2) return;
        const from = 200 + 70 * float(beat % 3);
        const a = shaft_fit.tip(hub, from, 25);
        const b = shaft_fit.tip(hub, from + 48, 27);
        return leap.arc(c, a, b, beat * 3 + age % 5, age % 5 == 2);
    }
    for (0..5) |back| {
        const every = 9;
        if (age / every < back) break;
        const thrown = age / every - back;
        const from: f64 = if (thrown % 2 == 0) -60 else -120;
        leap.shed(c, shaft_fit.tip(hub, from, 22), age - thrown * every, .{
            .n = 1,
            .seed = thrown * 11 + 3,
            .dir = from,
            .far = 13,
            .level = tone,
        });
    }
}

/// flung out, piece after piece, hung in the air, clacked home again one by one
fn shot(
    c: Canvas,
    cast: shaft_fit.Cast,
    pose: shaft_fit.Pose,
    age: usize,
    look: pole.Look,
    big: f64,
) !void {
    const gaps = [_]f64{ 6, 15, 17, 16, 16, 15, 15, 14, 10, 6, 3, 1, 0, 0 };
    const gap = gaps[@min(age, 13)] * big;
    const hand = shaft_fit.hand(cast, pose, "fist");
    const from: [2]f64 = .{ hand[0] - 6, hand[1] };
    const end = from[0] + 3 * pole.piece + 2 * gap;
    leap.lance(c, hand[0] + 8, end + 13, hand[1], age, 3 + 2 * big, look.level);
    const path = [_][2]f64{ from, .{ from[0] + 200, from[1] } };
    var lit = look;
    lit.hot = age < 3;
    // red runs along the cords, no leaves and no torn air alone
    if (look.level == 2 and age > 0 and age < 9) for (0..2) |k| {
        const y = hand[1] + if (k == 0) @as(f64, -4) else 5;
        const far: f64 = if (k == 0) 12 else 4;
        leap.arc(c, .{ hand[0] + 6, y }, .{ end + far, hand[1] }, age / 2 + k * 5, age > 5);
    };
    _ = try pole.open(c, cast, &path, .{ .gap = gap }, lit);
    pole.close(c, cast, pose, "fist");
    if (age >= 11) kit.click(c, .{ from[0] + 14, from[1] }, age - 11, .snow);
}
