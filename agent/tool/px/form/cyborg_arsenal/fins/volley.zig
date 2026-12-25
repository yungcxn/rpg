//! a full row of fins leaves by itself: kicked up, hung, lit, down on the crabs, the weakest first

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const flight = @import("flight.zig");
const burst = @import("burst.zig");
const launch = @import("launch.zig");
const forge = @import("forge.zig");
const cyborg_drawn = @import("cyborg_drawn");
const arc = cyborg_drawn.arc;
const hull = cyborg_drawn.hull;

const Color = palette.Color;
const float = form_fx.float;
const ground = form_fx.ground;
const since = cyborg_ideas.since;
pub const frames = cyborg_ideas.frames;

/// a foe a lane, one inside the other so that no two ways cross: how high each goes over the top
const tops = [3][3]f64{ .{ 4, 4, 4 }, .{ 18, 11, 4 }, .{ 23.5, 14.5, 4 } };

/// where a rocket hangs: from him, and under the top of its way; the last two of five wait behind
/// the first of their lane
const hangs = [3][]const [2]f64{
    &.{ .{ -14, 13 }, .{ -9, 12 } },
    &.{ .{ -24, 10 }, .{ 2, 4 }, .{ -14, 5 } },
    &.{ .{ -20, 6 }, .{ -32, 0.5 }, .{ -40, 1 }, .{ -22, 1.5 }, .{ -42, 5.5 } },
};

const Path = struct { hang: [2]f64, top: [2]f64 };

fn path(level: usize, n: usize, from: f64, target: usize, goal: [2]f64) Path {
    const top = tops[level - 1][target];
    const place = hangs[level - 1][n];
    const hang = [2]f64{ from + place[0], top + place[1] };
    const lead: f64 = if (target == launch.near) 14 else 22;
    return .{ .hang = hang, .top = .{ @max(hang[0] + 6, goal[0] - lead), top } };
}

pub fn draw(comptime level: usize) fn (cyborg_ideas.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: cyborg_ideas.Cast, out: []Canvas) anyerror!void {
            const fight = comptime launch.fights[level - 1];
            const shot_count = fight.targets.len;
            const salvos = shot_count / fight.full;
            const arena = cast.env.arena;
            const look = hull.looks[level - 1];

            var strikes: [fight.cuts.len]usize = undefined;
            for (&strikes, fight.cuts) |*at, key| {
                at.* = cyborg_ideas.start_of(fight.keys, key + 1);
            }
            const fin_count = shot_count + @intFromBool(fight.starts_next);
            var up: [fin_count]usize = undefined;
            var gone: [fin_count]usize = undefined;
            var whole: [fin_count]usize = undefined;
            var seat: [fin_count]usize = undefined;
            var shots: [shot_count]flight.Shot = undefined;
            for (0..salvos) |salvo| for (0..fight.full) |i| {
                const n = salvo * fight.full + i;
                const full = strikes[(salvo + 1) * fight.full - 1] + 1;
                up[n] = strikes[n] + 1;
                whole[n] = full + 3;
                gone[n] = full + fight.kicks[i];
                seat[n] = i;
                const hit = full + fight.hits[i];
                shots[n] = .{
                    .born = gone[n],
                    .lit = hit,
                    .hit = hit,
                    .target = fight.targets[n],
                };
            };
            if (fight.starts_next) {
                up[shot_count] = strikes[strikes.len - 1] + 1;
                gone[shot_count] = frames;
                whole[shot_count] = if (fight.full == 1) up[shot_count] + 3 else frames;
                seat[shot_count] = 0;
            }
            const him: launch.Him = .{
                .cast = cast,
                .look = look,
                .poses = cyborg_ideas.plan(launch.home, fight.keys),
                .up = &up,
                .gone = &gone,
                .whole = &whole,
                .seat = &seat,
                .count = fight.full,
            };

            var knocks: [3]std.ArrayList(launch.Knock) = @splat(.empty);
            for (strikes) |at| try knocks[launch.near].append(arena, .{
                .at = at,
                .to = .{ fight.push, 0 },
                .white = 2,
            });
            const last_far = for (0..shot_count) |back| {
                const shot = shots[shot_count - 1 - back];
                if (shot.target == launch.far) break shot.hit;
            } else unreachable;
            // it is seen whole in the blast before it comes apart
            const died = last_far + 3;
            const heavy = level == 3;
            for (&shots, 0..) |*shot, n| {
                const now = launch.tumble(
                    launch.spots[shot.target],
                    knocks[shot.target].items,
                )[shot.hit];
                const big = heavy and shot.target == launch.middle;
                const goal = [2]f64{
                    now.x - if (big) @as(f64, 7) else 6,
                    ground - now.up - @as(f64, if (big) 20 else 12),
                };
                const i = n % fight.full;
                const from = him.poses[gone[n - i]].x;
                const way = path(level, n, from, shot.target, goal);
                const pace: arc.Pace = .of(way.hang, way.top, goal, 300);
                shot.lit = shot.hit - @as(usize, @intFromFloat(pace.long()));
                hung(shot, him.fin_of(shot.born, n).foot, way.hang);
                try shot.fly(arena, way.top, goal);
                const high = 2.5 + 0.25 * float(level);
                try knocks[shot.target].append(arena, .{
                    .at = shot.hit,
                    .to = if (big) .{ 1.3, 0 } else .{ 0.5, high },
                    .spin = if (big) 0 else -360 / (2 * high / 0.42),
                    .white = 1,
                });
            }
            var crabs: [3][frames]launch.Mob = undefined;
            for (&crabs, launch.spots, &knocks) |*mob, x, list| {
                mob.* = launch.tumble(x, list.items);
            }

            const fire = hull.fires[level - 1];
            for (out, 0..) |c, t| {
                for (&shots, 0..) |*shot, i| {
                    if (shot.alive(t) and t > shot.lit) {
                        form_fx.shade(c, shot.at[t][0], ground + 1, 3);
                    }
                    if (since(t, shot.hit)) |age| {
                        const x = shot.at[shot.hit][0];
                        if (age < 5) burst.light(c, x, 12 + 4 * float(level), .sand);
                        const stays = @min(40, float(frames - 3 - shot.hit));
                        burst.scorch(c, x, 5 + 1.6 * float(level), age, stays, i);
                    }
                }
                var blasts: [shot_count]?Seen = undefined;
                for (&blasts, &shots, 0..) |*seen, *shot, i| {
                    const grown: f64 = if (i + 1 == shot_count and level > 1) 1.2 else 1;
                    const big = heavy and shot.target == launch.middle;
                    seen.* = if (since(t, shot.hit)) |age| .{
                        .at = shot.at[shot.hit],
                        .level = level,
                        .age = age,
                        .seed = i * 7 + 3,
                        .fire = fire,
                        .big = if (big) 0.75 else grown,
                    } else null;
                }
                // the foe flies up in front of the smoke that led to it
                for (&shots, 0..) |*shot, i| {
                    if (t >= shot.hit) flight.braid(c, shot, t, level, i, look.tail());
                }
                for (&blasts) |seen| {
                    if (seen) |one| forge.blast(c, one, .behind);
                }
                if (t < died) launch.crab(c, cast, t, crabs[launch.far][t], .broken);
                if (heavy) {
                    const now = crabs[launch.middle][t];
                    try kit.banger(c, cast, t, now.x, .{
                        .flash = now.white,
                        .hurt = if (now.hurt != null) 0 else null,
                    });
                } else if (level == 2) {
                    const worn: launch.Wear = if (t >= shots[2].hit) .plate_off else .whole;
                    launch.crab(c, cast, t, crabs[launch.middle][t], worn);
                }
                const loose = strikes[if (level == 1) 0 else 1];
                const worn: launch.Wear = if (t >= loose) .plate_off else .whole;
                launch.crab(c, cast, t, crabs[launch.near][t], worn);
                if (since(t, loose)) |age| {
                    const x = crabs[launch.near][loose].x;
                    kit.clods(c, .{ x + 1, ground - 12 }, age, 3, .{
                        .n = 3,
                        .out = 0.8,
                        .lean = 0.5,
                        .colors = &.{ .orange, .rust, .wine },
                        .rest = 8,
                    });
                }
                if (since(t, died)) |age| {
                    try launch.shatter(c, cast, arena, crabs[launch.far][died - 1], age);
                }
                try him.draw(c, t);
                for (strikes) |at| if (since(t, at)) |age| if (age < 6) {
                    const from = cyborg_ideas.tip(cast, him.poses[at], .{ .level = 0 });
                    kit.sparks(c, .{ from[0] - 2, from[1] - 3 }, age, at, .{
                        .n = 5,
                        .aim = -50,
                        .fan = 50,
                        .speed = 3,
                        .life = 6,
                        .colors = &.{ .snow, .sky, .blue },
                    });
                };
                for (&shots, 0..) |*shot, i| if (since(t, shot.born)) |age| {
                    hull.cough(c, him.fin_of(shot.born, i).foot, 160, age, 0.75, i);
                };
                for (&shots, 0..) |*shot, i| {
                    if (t < shot.hit) flight.braid(c, shot, t, level, i, look.tail());
                    forge.sparks(c, shot, t, level, look.tail());
                }
                for (&shots, 0..) |*shot, i| if (shot.alive(t)) {
                    const lit = since(t, shot.lit);
                    if (lit) |age| {
                        const big = hull.flame_size(level, age, shot.speed(t));
                        hull.flame(c, look, shot.at[t], shot.deg[t], t + i, big, fire);
                    }
                    const shown = if (lit == null) look.folded() else look;
                    hull.rocket(c, shown, shot.at[t], shot.deg[t]);
                };
                for (&blasts) |seen| {
                    if (seen) |one| forge.blast(c, one, .before);
                }
            }
        }
    }.draw;
}

pub const Part = enum { behind, before };

pub const Seen = struct {
    at: [2]f64,
    level: usize,
    age: usize,
    seed: usize,
    fire: []const Color,
    big: f64,
};

/// off the back first, over his head after; it leaves nose back, rolls once and finds the crabs
fn hung(shot: *flight.Shot, foot: [2]f64, hang: [2]f64) void {
    for (shot.born..shot.lit + 1) |t| {
        const age = float(t - shot.born);
        const now = arc.hop(age);
        shot.at[t] = .{
            foot[0] - 5 + (hang[0] - foot[0] + 5) * now.aside,
            foot[1] - 4 + (hang[1] - foot[1] + 4) * now.up + now.sunk,
        };
        const look = float(t) - float(shot.lit) + 6;
        shot.deg[t] = if (look > 0) -360 - look * 3 else -140 - 220 * now.up;
    }
}
