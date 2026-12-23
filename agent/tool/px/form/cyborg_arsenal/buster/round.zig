//! a charged shot: its keys, flight and beats, he walks while he loads and shoots

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const cannon = @import("../../cannon.zig");
const charge = @import("../../cannon/charge.zig");
const ease = @import("engine:ease.zig");
const kit = @import("../kit.zig");
const thrown_crab = @import("thrown_crab.zig");

const Color = palette.Color;
const Key = cyborg_ideas.Key;
const float = form_fx.float;
const since = cyborg_ideas.since;
const ground = form_fx.ground;

/// the tap, then five stages
pub const stages = 6;

/// dark to white, a stage's own colours
pub const ramps = [stages][4]Color{
    .{ .rust, .orange, .sand, .snow },
    .{ .rust, .orange, .sand, .snow },
    .{ .navy, .blue, .sky, .snow },
    .{ .red, .orange, .sand, .snow },
    .{ .navy, .blue, .sky, .snow },
    .{ .purple, .red, .pink, .snow },
};

pub const Held = struct { at: [2]f64, stage: usize, age: usize, of: usize, t: usize };
pub const Fly = struct {
    at: [2]f64,
    from: [2]f64,
    speed: f64,
    stage: usize,
    age: usize,
    t: usize,
    /// parts of the shot left on a foe it went through
    spent: usize,
    /// how much of its way to the next foe lies behind it
    way: f64,
    first: bool,
    last: bool,
    /// the foe ahead is a big one
    heavy: bool,
};
pub const Hit = struct {
    /// where the shot stood when its front touched the foe
    at: [2]f64,
    /// the foe now, and half its width
    mob: f64,
    half: f64,
    /// where the foe stood when the last blow fell
    struck: f64,
    stage: usize,
    age: usize,
    t: usize,
    last: bool,
    heavy: bool,
    spent: usize,
};

/// what the full charge does to a small foe on its way: blows `gap` apart, the last one throws,
/// it goes on `leave` frames after the touch, on the `far` side or where it stood
pub const Pass = struct { blows: usize, gap: usize, leave: usize, far: bool, spends: usize = 0 };

pub const Take = struct {
    /// from the shot's own point to its front, from the fist to that point
    front: [stages]f64,
    back: [stages]f64,
    /// at the muzzle while he charges, over the charge's own light
    held: *const fn (Canvas, Held) void,
    /// the first frames at the muzzle, `age` from the shot
    birth: *const fn (Canvas, Fly) void,
    fly: *const fn (Canvas, Fly) void,
    behind: *const fn (Canvas, Hit) void,
    hit: *const fn (Canvas, Hit) void,
    /// blows a stage lands on the foe it ends on, and when each falls after the touch
    beats: [stages]usize,
    beat_at: *const fn (stage: usize, k: usize, heavy: bool) usize,
    pass: Pass,
};

const Shot = struct { stage: usize, key: usize, load: ?usize, mobs: []const usize };
const Mob = struct { x: f64, heavy: bool = false };
const Bout = struct {
    start: f64,
    keys: []const Key,
    shots: []const Shot,
    mobs: []const Mob,
};

/// steps under a steady arm, deeper into the shot from `depth` 1 to 3
fn aims(comptime depth: usize, comptime from: usize, comptime steps: usize) [steps]Key {
    const move = "bu_aim" ++ &[_]u8{'0' + depth};
    var out: [steps]Key = undefined;
    for (&out, 0..) |*key, i| {
        const go = 2.5 - 0.5 * float(depth);
        key.* = .{ .move = move, .frame = (from + i) % 6, .hold = 3, .go = go };
    }
    return out;
}

const tap = [_]Key{
    .{ .move = "bu_tap", .frame = 0, .hold = 3, .go = 2 },
    .{ .move = "bu_tap", .frame = 1, .hold = 3, .go = 1 },
    .{ .move = "bu_tap", .frame = 2, .hold = 3, .go = 2 },
};

// two steps back, then on
const kick = [_]Key{
    .{ .move = "bu_fire", .frame = 0, .hold = 3, .go = 1 },
    .{ .move = "bu_fire", .frame = 1, .hold = 3, .go = -4 },
    .{ .move = "bu_fire", .frame = 2, .hold = 4, .go = -2 },
    .{ .move = "bu_fire", .frame = 3, .hold = 3 },
};

// thrown back fastest at the shot, a step slower with every pose
const full_kick = [_]Key{
    .{ .move = "bu_full", .frame = 0, .hold = 3, .go = 1 },
    .{ .move = "bu_full", .frame = 1, .hold = 2, .go = -5 },
    .{ .move = "bu_full", .frame = 2, .hold = 3, .go = -5 },
    .{ .move = "bu_full", .frame = 3, .hold = 3, .go = -3 },
    .{ .move = "bu_full", .frame = 4, .hold = 4, .go = -3 },
    .{ .move = "bu_full", .frame = 5, .hold = 4, .go = -2 },
    .{ .move = "bu_full", .frame = 6, .hold = 5, .go = -1 },
    .{ .move = "bu_full", .frame = 7, .hold = 4, .go = 1 },
};

const off = cyborg_ideas.stand("idle", 3);

/// a weapon level opens stage 1, then 2 and 3, then 4 and 5
const bouts = [3]Bout{
    .{
        .start = 16,
        .keys = &(aims(1, 0, 2) ++ tap ++ aims(1, 3, 2) ++ tap ++ aims(1, 0, 1) ++
            aims(2, 1, 6) ++ kick ++ aims(1, 5, 2) ++ tap ++ aims(1, 3, 1) ++ aims(2, 4, 6) ++
            kick ++ aims(1, 1, 4) ++ off),
        .shots = &.{
            .{ .stage = 0, .key = 2, .load = null, .mobs = &.{0} },
            .{ .stage = 0, .key = 7, .load = null, .mobs = &.{0} },
            .{ .stage = 1, .key = 17, .load = 10, .mobs = &.{0} },
            .{ .stage = 0, .key = 23, .load = null, .mobs = &.{0} },
            .{ .stage = 1, .key = 33, .load = 26, .mobs = &.{0} },
        },
        .mobs = &.{ .{ .x = 98 }, .{ .x = 152 } },
    },
    .{
        .start = 15,
        .keys = &(aims(1, 0, 5) ++ aims(2, 5, 5) ++ kick ++ aims(1, 5, 5) ++ aims(2, 4, 4) ++
            aims(3, 2, 4) ++ kick ++ aims(1, 0, 6) ++ off),
        .shots = &.{
            .{ .stage = 2, .key = 10, .load = 1, .mobs = &.{0} },
            .{ .stage = 3, .key = 27, .load = 15, .mobs = &.{0} },
        },
        .mobs = &.{ .{ .x = 98 }, .{ .x = 152 } },
    },
    .{
        .start = 14,
        .keys = &(aims(1, 0, 2) ++ aims(2, 2, 3) ++ aims(3, 5, 3) ++ kick ++ aims(1, 5, 3) ++
            aims(2, 2, 4) ++ aims(3, 0, 4) ++ full_kick ++ aims(1, 0, 4) ++ off),
        .shots = &.{
            .{ .stage = 4, .key = 8, .load = 0, .mobs = &.{0} },
            .{ .stage = 5, .key = 23, .load = 13, .mobs = &.{ 0, 1 } },
        },
        .mobs = &.{ .{ .x = 100 }, .{ .x = 146 } },
    },
};

/// `up` over 0 throws
const Blow = struct { at: usize, push: f64, mob: usize, up: f64 = 0, white: bool };
const Leg = struct {
    shot: usize,
    from: [2]f64,
    to: f64,
    leaves: usize,
    lands: usize,
    mob: usize,
    last: bool,
    spent: usize,
    over: usize,
};

const flight = [stages]usize{ 5, 7, 8, 8, 9, 10 };
const weight = [stages]f64{ 1.1, 1.3, 1.5, 1.8, 2.1, 2.5 };
// from one foe to the next
const onward = 5;
const onward_weight = 1.3;
const thrown_up = [stages]f64{ 0, 1.8, 2.6, 3, 3.5, 3.5 };
const passed_up = 4.4;

const Course = struct {
    blows: [48]Blow = undefined,
    blow_count: usize = 0,
    legs: [8]Leg = undefined,
    leg_count: usize = 0,

    fn blow(course: *Course, struck: Blow) void {
        course.blows[course.blow_count] = struck;
        course.blow_count += 1;
    }

    fn mob_at(course: Course, bout: Bout, mob: usize, t: usize) f64 {
        var x = bout.mobs[mob].x;
        for (course.blows[0..course.blow_count]) |struck| if (struck.mob == mob) {
            const age = since(t, struck.at) orelse continue;
            x += struck.push * if (struck.up > 0)
                @min(1, float(age) / float(thrown_crab.air(struck.up)))
            else
                ease.out(.cubic, @min(1, float(age + 1) / 7));
        };
        return x;
    }
};

fn half_of(mob: Mob) f64 {
    return if (mob.heavy) 7 else 9;
}

/// the shot's own point before the muzzle of a pose
fn muzzle_of(cast: cyborg_ideas.Cast, pose: cyborg_ideas.Pose, take: Take, stage: usize) [2]f64 {
    const fist = cast.mark("fist", pose);
    return .{ fist[0] + 2 + take.back[stage], @min(fist[1], ground - 11) };
}

fn chart(cast: cyborg_ideas.Cast, bout: Bout, take: Take, poses: anytype) Course {
    var course: Course = .{};
    for (bout.shots, 0..) |shot, index| {
        const fired = cyborg_ideas.start_of(bout.keys, shot.key);
        var from = muzzle_of(cast, poses[fired], take, shot.stage);
        var leaves = fired + 1;
        var spent: usize = 0;
        for (shot.mobs, 0..) |mob, stop| {
            const last = stop + 1 == shot.mobs.len;
            const half = half_of(bout.mobs[mob]);
            const lands = leaves + if (stop == 0) flight[shot.stage] else onward;
            const heavy = bout.mobs[mob].heavy;
            const beats = if (last) take.beats[shot.stage] - spent else take.pass.blows;
            course.legs[course.leg_count] = .{
                .shot = index,
                .from = from,
                .to = course.mob_at(bout, mob, lands) - half - take.front[shot.stage],
                .leaves = leaves,
                .lands = lands,
                .mob = mob,
                .last = last,
                .spent = spent,
                .over = lands + if (last) take.beat_at(shot.stage, beats - 1, heavy) else 0,
            };
            course.leg_count += 1;
            for (0..beats) |k| {
                const ends = k + 1 == beats;
                const thrown: f64 = if (last) 3 + 1.4 * float(shot.stage) else 6;
                const push = if (ends) thrown else 1;
                const up = if (last) thrown_up[shot.stage] else passed_up;
                const after = if (last) take.beat_at(shot.stage, k, heavy) else k * take.pass.gap;
                course.blow(.{
                    .at = lands + after,
                    .push = if (heavy) push * 0.3 else push,
                    .mob = mob,
                    .up = if (ends and !heavy) up else 0,
                    .white = k == 0 or ends,
                });
            }
            if (last) {
                break;
            }
            leaves = lands + take.pass.leave;
            spent += take.pass.spends;
            if (take.pass.far) {
                from[0] = course.mob_at(bout, mob, leaves) + half + take.front[shot.stage];
            } else from[0] = course.legs[course.leg_count - 1].to;
        }
    }
    return course;
}

fn flown(leg: Leg, stage: usize, first: bool, t: usize) f64 {
    const u = @min(1, float(t - leg.leaves + 1) / float(leg.lands - leg.leaves));
    const w = if (first) weight[stage] else onward_weight;
    return leg.from[0] + (leg.to - leg.from[0]) * (0.1 * u + 0.9 * std.math.pow(f64, u, w));
}

fn stage_of(age: usize, long: usize, top: usize) struct { stage: usize, age: usize } {
    const each = @max(1, long / top);
    const stage = @min(top - 1, age / each);
    return .{ .stage = stage, .age = age - stage * each };
}

fn skid(c: Canvas, x: f64, age: usize, stage: usize) void {
    if (stage < 3 or age < 3 or age > 24) return;
    const dug = 3 + float(stage) * 2;
    for (0..@intFromFloat(dug)) |k| {
        if (form_fx.noise(k, stage) * 24 < float(age) - 8) continue;
        c.put(x + 6 + float(k), ground, .rust);
        if (k % 3 != 0) c.put(x + 6 + float(k), ground + 1, .wine);
    }
    for (0..stage - 1) |k| {
        const out = float(k) * 3.4 - 3;
        kit.puff(c, x - out, ground - 2, 1.6 + float(stage) * 0.3, age - 3, 15, k + stage);
    }
}

fn draw_mob(
    c: Canvas,
    cast: cyborg_ideas.Cast,
    course: Course,
    bout: Bout,
    index: usize,
    t: usize,
) !void {
    var newest: ?usize = null;
    var flash = false;
    var thrown: ?Blow = null;
    for (course.blows[0..course.blow_count]) |blow| if (blow.mob == index) {
        const age = since(t, blow.at) orelse continue;
        newest = @min(age, newest orelse age);
        flash = flash or (blow.white and age < 1);
        if (blow.up > 0) thrown = blow;
    };
    // every blow shakes it, only the first and the last are white: more would flicker
    const shake: f64 = switch (newest orelse 0) {
        1 => 1,
        2 => -1,
        else => 0,
    };
    const x = course.mob_at(bout, index, t) + shake;
    const hurt = if (newest) |age| (if (age < 9) age / 3 else null) else null;
    if (bout.mobs[index].heavy) {
        return kit.banger(c, cast, t, x, .{ .flash = flash, .hurt = hurt });
    }
    if (thrown) |blow| {
        const age = t - blow.at;
        const state = thrown_crab.state(age, blow.up);
        thrown_crab.dust(c, x, age, blow.up);
        if (!state.stands) {
            return thrown_crab.draw(c, cast, x, .{
                .lift = state.lift,
                .turn = state.turn,
                .flash = flash,
            });
        }
    }
    try kit.crab(c, cast, t, x, .{ .flash = flash, .hurt = hurt });
}

const broken_up = 6;

/// the charge's light after the shot: it stays where he stood and falls apart in pieces
fn let_go(
    c: Canvas,
    cast: cyborg_ideas.Cast,
    pose: cyborg_ideas.Pose,
    t: usize,
    age: usize,
    stage: usize,
) !void {
    const layer = try kit.fresh(cast);
    const fist = cast.mark("fist", pose);
    const clock = cannon.reach[stage] + age;
    charge.pool(layer, clock, stage, pose.x);
    var painted = layer;
    painted.remap = &cannon.maps[stage];
    cannon.aura_of(painted, cast.rig(pose.move), pose.frame, pose.x, ground, t, stage);
    charge.frame(painted, t, clock, stage, fist[0] + 3, @min(fist[1], ground - 11), pose.x, ground);
    kit.tear(layer, float(age) / broken_up, t / 2);
    for (c.px, layer.px) |*under, over| {
        if (over != 0) under.* = over;
    }
}

fn draw_bout(cast: cyborg_ideas.Cast, out: []Canvas, bout: Bout, take: Take) !void {
    const poses = cyborg_ideas.plan(bout.start, bout.keys);
    const course = chart(cast, bout, take, &poses);
    const legs = course.legs[0..course.leg_count];
    for (out, 0..) |*canvas, t| {
        const c = canvas.*;
        const pose = poses[t];
        for (legs) |leg| if (since(t, leg.lands)) |age| {
            take.behind(c, hit_of(bout, course, leg, age, t));
        };
        for (0..bout.mobs.len) |index| try draw_mob(c, cast, course, bout, index, t);
        var loaded: ?Held = null;
        for (bout.shots) |shot| {
            const fired = cyborg_ideas.start_of(bout.keys, shot.key);
            if (since(t, fired)) |age| if (age < 26) skid(c, poses[fired + 3].x, age, shot.stage);
            const begun = cyborg_ideas.start_of(bout.keys, shot.load orelse continue);
            if (t < begun + 2 or t > fired) continue;
            const now = stage_of(t - begun - 2, fired - begun - 2, shot.stage);
            loaded = .{
                .at = muzzle_of(cast, pose, take, now.stage + 1),
                .stage = now.stage + 1,
                .age = now.age,
                .of = shot.stage,
                .t = t,
            };
        }
        if (loaded) |held| {
            const stage = held.stage - 1;
            const clock = cannon.reach[stage] + held.age;
            const fist = cast.mark("fist", pose);
            const light_x = fist[0] + 3 + float(stage) * 1.6;
            charge.pool(c, clock, stage, pose.x);
            const flash = charge.flash_of(stage, t, clock, light_x, held.at[1]);
            var painted = c;
            painted.remap = &cannon.maps[stage];
            const rig = cast.rig(pose.move);
            cannon.aura_of(painted, rig, pose.frame, pose.x, ground, t, stage);
            cyborg_ideas.body(painted, cast, pose, flash);
            charge.frame(painted, t, clock, stage, light_x, held.at[1], pose.x, ground);
            take.held(c, held);
        } else {
            for (bout.shots) |shot| if (shot.load != null) {
                const fired = cyborg_ideas.start_of(bout.keys, shot.key);
                const age = since(t, fired) orelse continue;
                if (age < broken_up) try let_go(c, cast, pose, t, age, shot.stage - 1);
            };
            cyborg_ideas.body(c, cast, pose, null);
        }
        for (legs) |leg| {
            const shot = bout.shots[leg.shot];
            const first = leg.leaves == cyborg_ideas.start_of(bout.keys, shot.key) + 1;
            const from = leg.from;
            var flying: Fly = .{
                .at = from,
                .from = from,
                .speed = 0,
                .stage = shot.stage,
                .age = t -| leg.leaves,
                .t = t,
                .spent = leg.spent,
                .way = 0,
                .first = first,
                .last = leg.last,
                .heavy = bout.mobs[leg.mob].heavy,
            };
            if (first and t >= leg.leaves) take.birth(c, flying);
            if (t >= leg.leaves and t < leg.lands) {
                flying.at[0] = flown(leg, shot.stage, first, t);
                const before = if (t > leg.leaves)
                    flown(leg, shot.stage, first, t - 1)
                else
                    from[0];
                flying.speed = flying.at[0] - before;
                flying.way = @min(1, float(t - leg.leaves + 1) / float(leg.lands - leg.leaves));
                take.fly(c, flying);
            }
            if (since(t, leg.lands)) |age| take.hit(c, hit_of(bout, course, leg, age, t));
        }
    }
}

fn hit_of(bout: Bout, course: Course, leg: Leg, age: usize, t: usize) Hit {
    return .{
        .at = .{ leg.to, leg.from[1] },
        .mob = course.mob_at(bout, leg.mob, t),
        .half = half_of(bout.mobs[leg.mob]),
        .struck = course.mob_at(bout, leg.mob, @min(t, leg.over)),
        .stage = bout.shots[leg.shot].stage,
        .age = age,
        .t = t,
        .last = leg.last,
        .heavy = bout.mobs[leg.mob].heavy,
        .spent = leg.spent,
    };
}

pub fn shown(
    comptime take: Take,
    comptime level: usize,
) fn (cyborg_ideas.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: cyborg_ideas.Cast, out: []Canvas) !void {
            return draw_bout(cast, out, bouts[level - 1], take);
        }
    }.draw;
}
