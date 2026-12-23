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
const crackle = @import("crackle.zig");
const rocket_art = @import("rocket_art.zig");
const ease = @import("engine:ease.zig");

const Color = palette.Color;
const float = form_fx.float;
const ground = form_fx.ground;
const since = cyborg_ideas.since;
pub const frames = cyborg_ideas.frames;

pub const Take = enum { forge, crackle, drawn };

const looks = [3]flight.Look{
    .{ .long = 7, .half = 1, .nose = 2.4, .fin = 1.6 },
    .{ .long = 8, .half = 1.2, .nose = 3, .fin = 2, .band = .sand },
    .{ .long = 9, .half = 1.5, .nose = 3.4, .fin = 2.4, .band = .sand, .vane = .wine },
};

/// the ramps of the bursts and flames, by level
pub const fires = [3][]const Color{
    &.{ .sand, .orange, .red, .rust, .wine },
    &.{ .sand, .orange, .red, .rust, .wine },
    &.{ .sand, .orange, .red, .purple, .wine },
};

const lives = [3]f64{ 26, 21, 9 };
const kicked = 9;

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

pub fn draw(
    comptime take: Take,
    comptime level: usize,
) fn (cyborg_ideas.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: cyborg_ideas.Cast, out: []Canvas) anyerror!void {
            const fight = comptime launch.fights[level - 1];
            const shot_count = fight.targets.len;
            const salvos = shot_count / fight.full;
            const arena = cast.env.arena;
            const look = looks[level - 1];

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
            const wait: usize = if (take == .drawn) rocket_art.wait else 0;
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
                    .bang = hit + wait,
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
                if (shot.target == launch.far) break shot.bang;
            } else unreachable;
            // it is seen whole in the blast before it comes apart
            const died = last_far + 3 + if (take == .crackle) crackle.beat * (level - 1) else 0;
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
                const pace: flight.Pace = .of(way.hang, way.top, goal);
                shot.lit = shot.hit - @as(usize, @intFromFloat(pace.climb + pace.fall));
                hung(shot, him.fin_of(shot.born, n).foot, way.hang);
                try shot.fly(arena, way.top, goal);
                if (take == .drawn) try knocks[shot.target].append(
                    arena,
                    .{ .at = shot.hit, .to = .{ 0, 0 }, .white = 0 },
                );
                const high = (if (take == .drawn) @as(f64, 2.9) else 2.5) + 0.25 * float(level);
                // the standing fire throws it clear, to be seen beside it
                const aside: f64 = if (take == .drawn) 0.95 else 0.5;
                const blows = if (take == .crackle) level else 1;
                const turn: f64 = if (big) 0 else -360 / (2 * high / 0.42 + 6 * float(blows - 1));
                for (0..blows) |blow| {
                    // each bang of a string throws it up once more
                    const throw: [2]f64 = .{
                        aside / float(blow + 1),
                        if (blow == 0) high else high * 0.45,
                    };
                    try knocks[shot.target].append(arena, .{
                        .at = shot.bang + blow * crackle.beat,
                        .to = if (big) .{ 1.3 / float(blows), 0 } else throw,
                        .spin = turn,
                        .white = if (blow == 0) 1 else 0,
                    });
                }
            }
            var crabs: [3][frames]launch.Mob = undefined;
            for (&crabs, launch.spots, &knocks) |*mob, x, list| {
                mob.* = launch.tumble(x, list.items);
            }

            const fire = fires[level - 1];
            for (out, 0..) |c, t| {
                for (&shots, 0..) |*shot, i| {
                    if (shot.alive(t) and t > shot.lit) {
                        form_fx.shade(c, shot.at[t][0], ground + 1, 3);
                    }
                    if (since(t, shot.bang)) |age| {
                        const x = shot.at[shot.hit][0];
                        if (age < 5) burst.light(c, x, 12 + 4 * float(level), .sand);
                        const stays = @min(40, float(frames - 3 - shot.bang));
                        burst.scorch(c, x, 5 + 1.6 * float(level), age, stays, i);
                    }
                    if (take == .drawn) rocket_art.under(c, shot, t, level);
                }
                var blasts: [shot_count]?Seen = undefined;
                for (&blasts, &shots, 0..) |*seen, *shot, i| {
                    const grown: f64 = if (i + 1 == shot_count and level > 1) 1.2 else 1;
                    const big = heavy and shot.target == launch.middle;
                    seen.* = if (since(t, shot.bang)) |age| .{
                        .arena = arena,
                        .at = shot.at[shot.hit],
                        .mob = &crabs[shot.target],
                        .heavy = big,
                        .level = level,
                        .age = age,
                        .bang = shot.bang,
                        .seed = i * 7 + 3,
                        .fire = fire,
                        .big = if (big) 0.75 else grown,
                    } else null;
                }
                // the foe flies up in front of the smoke that led to it
                for (&shots, 0..) |*shot, i| {
                    if (t >= shot.bang) try smoke(take, arena, c, shot, t, level, i);
                }
                for (&blasts, &shots) |seen, *shot| {
                    if (seen) |one| try blast(take, c, shot, one, .behind);
                }
                if (t < died) launch.crab(c, cast, t, crabs[launch.far][t], .broken);
                if (heavy) {
                    const now = crabs[launch.middle][t];
                    try kit.banger(c, cast, t, now.x, .{
                        .flash = now.white,
                        .hurt = if (now.hurt != null) 0 else null,
                    });
                } else if (level == 2) {
                    const worn: launch.Wear = if (t >= shots[2].bang) .plate_off else .whole;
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
                    flight.cough(c, him.fin_of(shot.born, i).foot, 160, age, 0.75, i);
                };
                for (&shots, 0..) |*shot, i| {
                    if (t < shot.bang) try smoke(take, arena, c, shot, t, level, i);
                    if (take == .forge) forge.sparks(c, shot, t, level, look.long / 2 + 1);
                }
                for (&shots, 0..) |*shot, i| if (shot.alive(t)) {
                    const lit = since(t, shot.lit);
                    if (lit) |age| {
                        const first = if (age < 3) @as(f64, 1.7) else 1;
                        const fast = std.math.clamp(shot.speed(t) / 9, 0.8, 1.5);
                        const big = (0.85 + 0.12 * float(level)) * @max(first, fast);
                        flight.flame(c, look, shot.at[t], shot.deg[t], t + i, big, fire);
                    }
                    // cold it is a folded dart, the vanes snap open as it lights
                    var shown = look;
                    if (lit == null) shown.fin = 0.4;
                    flight.rocket(c, shown, shot.at[t], shot.deg[t]);
                };
                if (take == .drawn) for (&shots) |*shot| {
                    rocket_art.leaking(c, shot, &crabs[shot.target], t, level);
                };
                for (&blasts, &shots) |seen, *shot| {
                    if (seen) |one| try blast(take, c, shot, one, .before);
                }
            }
        }
    }.draw;
}

fn smoke(
    take: Take,
    arena: std.mem.Allocator,
    c: Canvas,
    shot: *const flight.Shot,
    t: usize,
    level: usize,
    i: usize,
) !void {
    const how: flight.Braid = switch (take) {
        .forge => .{ .strands = level, .life = lives[level - 1], .seed = i },
        .crackle => crackle.lasting(shot, t, level, i),
        .drawn => rocket_art.pulled(shot, t, level, i),
    };
    try flight.braid(arena, c, shot, t, how, looks[level - 1].long / 2 + 1);
}

pub const Part = enum { behind, before };

fn blast(take: Take, c: Canvas, shot: *const flight.Shot, seen: Seen, part: Part) !void {
    switch (take) {
        .forge => try forge.blast(c, seen, part),
        .crackle => try crackle.blast(c, shot, seen, part),
        .drawn => try rocket_art.blast(c, seen, part),
    }
}

pub const Seen = struct {
    arena: std.mem.Allocator,
    at: [2]f64,
    // the foe it hit, frame by frame
    mob: *const [frames]launch.Mob,
    heavy: bool,
    level: usize,
    age: usize,
    bang: usize,
    seed: usize,
    fire: []const Color,
    big: f64,
};

/// off the back first, over his head after; it leaves nose back, rolls once and finds the crabs
fn hung(shot: *flight.Shot, foot: [2]f64, hang: [2]f64) void {
    for (shot.born..shot.lit + 1) |t| {
        const age = float(t - shot.born);
        const u = ease.out(.cubic, @min(1, age / kicked));
        const side = ease.smoothstep(@floatCast(@min(1, @max(0, age - 1.5) / 9)));
        const sink = @max(0, age - kicked) * 0.14 + @sin(age * 0.5) * 0.5;
        shot.at[t] = .{
            foot[0] - 5 + (hang[0] - foot[0] + 5) * side,
            foot[1] - 4 + (hang[1] - foot[1] + 4) * u + sink,
        };
        const look = float(t) - float(shot.lit) + 6;
        shot.deg[t] = if (look > 0) -360 - look * 3 else -140 - 220 * u;
    }
}
