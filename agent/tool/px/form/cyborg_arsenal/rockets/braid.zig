//! out of the arm's open sleeve: ropes of smoke that braid, fan out and close on the crab

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const flight = @import("flight.zig");
const burst = @import("burst.zig");
const mount = @import("mount.zig");
const salvo = @import("salvo.zig");

const Color = palette.Color;
const Key = cyborg_ideas.Key;
const float = form_fx.float;
const since = cyborg_ideas.since;
const ground = form_fx.ground;

const gap = 6;
const kick = 4;

const looks = [3]flight.Look{
    .{ .long = 6.5, .half = 1, .nose = 3, .fin = 1.4, .tip = .red, .vane = .navy },
    .{ .long = 8.5, .half = 1, .nose = 4, .fin = 1.8, .tip = .red, .vane = .navy, .band = .red },
    .{
        .long = 9.5,
        .half = 1.5,
        .nose = 4.5,
        .fin = 1.8,
        .sweep = 2,
        .tip = .pink,
        .vane = .purple,
        .band = .pink,
    },
};

// a colour a rope, so the braid can be read
const ropes = [5][4]Color{
    .{ .snow, .sky, .blue, .navy },
    .{ .snow, .sand, .orange, .wine },
    .{ .snow, .peach, .pink, .purple },
    .{ .snow, .sky, .blue, .navy },
    .{ .snow, .sand, .orange, .wine },
};

fn keys(comptime level: usize) []const Key {
    const count = mount.counts(level);
    var out: []const Key = &mount.opening;
    out = out ++ &[_]Key{
        .{ .move = "rk_tube", .frame = 0, .hold = 3 },
        .{ .move = "rk_tube", .frame = 1, .hold = 4 },
    };
    for (0..count) |i| {
        const last = i + 1 == count and level > 1;
        out = out ++ &[_]Key{
            .{ .move = "rk_tube", .frame = 1, .hold = 2 },
            .{ .move = "rk_tube", .frame = if (last) 3 else 2, .hold = kick, .go = -2 },
        };
    }
    out = out ++ &[_]Key{
        .{ .move = "rk_tube", .frame = 1, .hold = 9 },
        .{ .move = "rk_tube", .frame = 4, .hold = 8 },
        .{ .move = "walk", .frame = 1, .hold = 4, .go = float(count) },
        .{ .move = "walk", .frame = 2, .hold = 4, .go = float(count) },
    };
    return out ++ &cyborg_ideas.stand("idle", 6);
}

// where the ropes part, and how each comes at its crab: over it, straight on, up from under it
const parting = 94.0;
const Come = struct { bow: [2]f64, goal: [2]f64, from: f64 };
fn come(crab: f64, way: usize) Come {
    return switch (way) {
        0 => .{ .bow = .{ crab + 4, -16 }, .goal = .{ crab + 3, ground - 15 }, .from = 90 },
        1 => .{ .bow = .{ crab - 24, 38 }, .goal = .{ crab - 9, ground - 10 }, .from = 0 },
        else => .{ .bow = .{ crab - 14, 67 }, .goal = .{ crab, ground - 5 }, .from = -90 },
    };
}

const Spot = struct { [2]f64, bool };
fn lane(from: [2]f64, slid: f64, i: usize, count: usize, crab: f64, u: f64) Spot {
    const share = float(i) / float(count) * std.math.tau;
    const reach = parting - from[0];
    // the braid: one long turn, open in its middle, tied again where they part
    if (u < 0.55) {
        const far = u / 0.55;
        const x = reach * far;
        const open = @min(1, x / 14) * (if (count > 3) @as(f64, 10) else 8);
        // the turn is the place's, not the shot's: he slides back, the braid stays
        const long: f64 = if (count > 3) 44 else 36;
        const turn = (x - slid) / long * std.math.tau + share;
        const y = from[1] - 10 * far + @sin(turn) * open;
        return .{ .{ from[0] + x, y }, @cos(turn) < 0 };
    }
    const start, const back = lane(from, slid, i, count, crab, 0.5499);
    const way = come(crab, if (count == 1) 0 else i % 3);
    const part = (u - 0.55) / 0.45;
    return .{ @import("fins.zig").curve(start, way.bow, way.goal, part), back };
}

pub fn draw(comptime level: usize) fn (cyborg_ideas.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: cyborg_ideas.Cast, out: []Canvas) anyerror!void {
            const count = comptime mount.counts(level);
            const plan = comptime keys(level);
            const first = mount.ready + 7;
            var spent: [count]usize = undefined;
            for (&spent, 0..) |*gone, i| gone.* = first + i * gap;
            var act: mount.Act = .{
                .cast = cast,
                .level = level,
                .poses = cyborg_ideas.plan(mount.home, plan),
                .spent = &spent,
                .last = spent[count - 1],
            };
            const arena = cast.env.arena;
            const fire = mount.fires[level - 1];
            var shots: [count]flight.Shot = undefined;
            var bursts: [count]burst.Blast = undefined;
            var smoke: [count]flight.Smoke = undefined;
            var mouths: [count][2]f64 = undefined;
            for (&mouths, spent) |*mouth, gone| mouth.* = tube(cast, act.poses[gone]).mouth;
            const crabs = [2]f64{ mount.near_x + 14, mount.far_x };
            for (&shots, &bursts, &smoke, 0..) |*shot, *b, *trail, i| {
                const long: usize = 26;
                shot.* = .{ .born = spent[i], .lit = spent[i], .hit = spent[i] + long };
                const crab = crabs[if (count > 3 and i > 2) 1 else 0] + float(i);
                for (shot.born..shot.hit + 1) |t| {
                    if (t >= flight.frames) break;
                    const u = float(t - shot.born) / float(long);
                    const w = 0.35 * u + 0.65 * std.math.pow(f64, u, 1.6);
                    shot.at[t], shot.behind[t] = lane(
                        mouths[i],
                        mouths[0][0] - mouths[i][0],
                        i,
                        count,
                        crab,
                        w,
                    );
                }
                shot.head();
                const way = come(crab, if (count == 1) 0 else i % 3);
                b.* = .{
                    .at = shot.at[shot.hit],
                    .size = 4 + 2 * float(level),
                    .ramp = fire,
                    .seed = i * 5 + 11,
                    // blown on the way it flew, out of the far side
                    .blown = if (way.from == 90) -90 else way.from,
                    .cone = if (way.from == 90) 0.1 else 0.75,
                    .tongues = 6 + level,
                    .plates = level + 1,
                    .clods = if (way.from == 0) 0 else level + 1,
                };
                trail.* = .{
                    .thick = if (level == 1) 0.7 else 1.1,
                    .swell = if (level == 1) 0.5 else 0.8,
                    .life = 28 + 2.5 * float(level),
                    .curl = 2.2,
                    .rise = 0.05,
                    .tones = ropes[i],
                    .seed = i + 1,
                    .glow = fire[0..2],
                };
            }
            // one rocket alone still braids: its smoke comes off in two threads
            var threads: [2]flight.Shot = undefined;
            for (&threads, [2]f64{ 0, std.math.pi }) |*thread, phase| {
                thread.* = shots[0];
                for (thread.lit..thread.hit + 1) |t| {
                    const here = shots[0].at[t];
                    const age = float(t - thread.lit);
                    const turn = here[0] / 13 * std.math.pi + phase + age * 0.1;
                    const a = std.math.degreesToRadians(shots[0].deg[t]);
                    const off = @sin(turn) * 3.2 * @min(1, age / 4) *
                        @min(1, float(thread.hit - t) / 4);
                    thread.at[t] = .{ here[0] - @sin(a) * off, here[1] + @cos(a) * off };
                    thread.behind[t] = @cos(turn) < 0;
                }
            }
            var second = smoke[0];
            second.tones = ropes[1];
            const to = [2]f64{ 0.6, 1.2 + 0.6 * float(level) };
            const spin: f64 = if (level == 1) 0 else -11;
            const volley: salvo.Order = .{
                .arena = arena,
                .shots = &shots,
                .bursts = &bursts,
                .look = looks[level - 1],
                .smoke = if (level == 1) &.{ smoke[0], second } else &smoke,
                .fire = fire,
                .choke = 3,
                .first = 1.1,
                .threads = if (level == 1) &threads else null,
                .big = 1 + 0.15 * float(level),
                .crabs = .{
                    mount.tumble(mount.near_x, try blows(arena, &shots, 0, to, spin), 104),
                    mount.tumble(mount.far_x, try blows(arena, &shots, 1, to, spin), 104),
                },
            };
            for (out, 0..) |c, t| {
                volley.under(c, cast, t);
                try act.draw(c, t, false);
                const pose = act.poses[t];
                sleeve_of(c, cast, pose);
                for (spent, mouths, 0..) |gone, mouth, i| if (since(t, gone)) |age| {
                    if (age < 3 or age > 9) continue;
                    const big = 0.4 + 0.11 * float(level);
                    flight.cough(c, mouth, 180, age, big, .{ .snow, .peach, .rust, .wine }, i);
                };
                try volley.over(c, t);
                for (spent, mouths, 0..) |gone, mouth, i| if (since(t, gone)) |age| {
                    if (age < 3) muzzle(c, mouth, age, i, level, fire);
                };
            }
        }

        fn blows(
            arena: std.mem.Allocator,
            shots: []const flight.Shot,
            whose: usize,
            to: [2]f64,
            spin: f64,
        ) ![]mount.Knock {
            var out: std.ArrayList(mount.Knock) = .empty;
            if (whose == 0) try out.append(arena, .{ .at = mount.cut_at, .to = .{ 3.4, 0 } });
            for (shots, 0..) |shot, i| {
                if (@intFromBool(i > 2) != whose) continue;
                try out.append(arena, .{ .at = shot.hit, .to = to, .spin = spin });
            }
            if (out.items.len == 0) return &.{};
            const last = &out.items[out.items.len - 1];
            if (level == 3) last.to = .{ 5.4, 2.9 };
            return out.items;
        }
    }.draw;
}

const sleeve_rows = Canvas.rows(&.{ ".kk.", "kyik", "kwwk", "kwwk", "kipk", ".kk." });

const Tube = struct { frame: usize, at: [2]f64, mouth: [2]f64 };

/// the arm held out before him: level as it fires, thrown up by the kick
fn tube(cast: cyborg_ideas.Cast, pose: cyborg_ideas.Pose) Tube {
    const frame: usize = if (pose.frame == 1) 1 else 2;
    const at: [2]f64 = if (frame == 1) .{ pose.x + 5, ground } else .{ pose.x + 8, ground - 3 };
    const m = cast.rig("rk_tube").mark("fist", frame, at[0], at[1]);
    const out: [2]f64 = if (frame == 1) .{ 3, -1 } else .{ 3, -3 };
    return .{ .frame = frame, .at = at, .mouth = .{ @round(m.x) + out[0], @round(m.y) + out[1] } };
}

/// the hand folded away, the arm open at its end
fn sleeve_of(c: Canvas, cast: cyborg_ideas.Cast, pose: cyborg_ideas.Pose) void {
    if (!cyborg_ideas.is(pose.move, "rk_tube") or pose.frame == 0 or pose.frame == 4) return;
    const arm = tube(cast, pose);
    mount.raised(c, cast, "rk_tube", arm.frame, arm.at);
    form_fx.stamp(c, sleeve_rows, arm.mouth[0], arm.mouth[1], 1);
}

/// a flash of unequal horns at the open sleeve
fn muzzle(c: Canvas, from: [2]f64, age: usize, i: usize, level: usize, fire: []const Color) void {
    const big = 0.7 + 0.2 * float(level);
    const k = float(age);
    const up: f64 = if (i % 2 == 0) 1 else 0.6;
    const horns = [3][2]f64{ .{ -0.75, 9 * up }, .{ 0.7, 9 * (1.6 - up) }, .{ -0.05, 13 } };
    for ([2]usize{ 2, 0 }) |tone| for (horns) |horn| {
        const long = horn[1] * big * (1 - k * 0.15);
        const fat = (2.4 - k * 0.7) * big + @as(f64, if (tone == 2) 0.9 else 0);
        const less: f64 = if (tone == 2) 0 else 2;
        burst.thorn(c, from, horn[0], k * 2, long - less, fat, fire[tone + age / 2]);
    };
}
