//! the heavy: a sphere set in the air, a ring closed on it with every press in time, struck, burst

const std = @import("std");
const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const ease = @import("engine:ease.zig");
const kit = @import("../kit.zig");
const pieces = @import("pieces.zig");
const thrown_crab = @import("thrown_crab.zig");
const shoved_giant = @import("shoved_giant.zig");

const both_ways = cyborg_drawn.both_ways;
const burst_rings = cyborg_drawn.burst_rings;
const great_blow = cyborg_drawn.great_blow;
const hoops = cyborg_drawn.hoops;
const hung = cyborg_drawn.hung;
const ion = cyborg_drawn.ion;
const flotsam = cyborg_drawn.flotsam;
const rammed = cyborg_drawn.rammed;
const Cast = cyborg_ideas.Cast;
const Key = cyborg_ideas.Key;
const float = form_fx.float;
const since = cyborg_ideas.since;
const ground = form_fx.ground;

const radius = hung.radius;
const accents = hung.accents;

fn both(c: Canvas) both_ways.Of(Canvas, Canvas) {
    return .{ .pen = c, .way = c, .floor = ground, .under = ground };
}

const walk_in = [_]Key{
    .{ .move = "walk", .frame = 2, .hold = 4, .go = 4 },
    .{
        .move = "walk",
        .frame = 3,
        .hold = 4,
        .go = 4,
    },
    .{ .move = "walk", .frame = 4, .hold = 4, .go = 4 },
    .{
        .move = "walk",
        .frame = 5,
        .hold = 4,
        .go = 4,
    },
};
const sets_it = [_]Key{
    .{ .move = "bu_push", .frame = 0, .hold = 4 },
    .{ .move = "bu_push", .frame = 1, .hold = 5, .go = 2, .out = .cubic },
    .{ .move = "bu_push", .frame = 2, .hold = 3 },
};

/// frames a ring takes to close, each quicker than the one before, and the breath between two
const closes = [3]usize{ 16, 13, 10 };
const breath_after = 3;
/// from the start of the wait to the press, as the poses before it leave room
const waits_for = [3]u8{ 12, 9, 6 };
const too_late = 4;

/// a press in time: his feet stand, only the arm goes back and lands on the sphere at once
fn jabs(comptime k: usize, comptime late: u8) [4]Key {
    const drawn = @min(6, waits_for[k]) - 1;
    return .{
        .{ .move = "bu_snap", .frame = 0, .hold = waits_for[k] - drawn },
        .{ .move = "bu_jab", .frame = 0, .hold = drawn + late },
        .{ .move = "bu_jab", .frame = 2, .hold = 4 },
        .{ .move = "bu_jab", .frame = 3, .hold = 3 },
    };
}

/// the last ring: he leans back out of the way of the great fist and drives it in, once. `gives`
/// is what he ends behind where he stood, so that a sphere that never moved is hit
fn strikes(
    comptime k: usize,
    comptime move: []const u8,
    comptime gives: f64,
    comptime rests: u8,
) [6]Key {
    const drives = 5;
    return .{
        .{ .move = "bu_snap", .frame = 0, .hold = waits_for[k] },
        .{ .move = "bu_snap", .frame = 1, .hold = 2, .go = -2 },
        .{ .move = move, .frame = 0, .hold = 2, .go = -2 },
        .{ .move = move, .frame = 1, .hold = 3, .go = -(gives + drives - 4) },
        .{ .move = move, .frame = 2, .hold = 4, .go = drives, .out = .expo },
        .{ .move = move, .frame = 3, .hold = rests },
    };
}

/// the hand held open, then wrenched shut: the ring slams on the first frame of the second pose
fn clench(comptime opens: u8) [2]Key {
    return .{
        .{ .move = "bu_clench", .frame = 0, .hold = opens },
        .{ .move = "bu_clench", .frame = 1, .hold = 3 },
    };
}
const lets_burst = [_]Key{
    .{ .move = "bu_clench", .frame = 2, .hold = 2 },
    .{ .move = "bu_clench", .frame = 3, .hold = 5, .go = -1 },
    .{ .move = "bu_clench", .frame = 4, .hold = 6, .go = 5, .out = .cubic },
    .{ .move = "bu_clench", .frame = 5, .hold = 6 },
    .{ .move = "bu_clench", .frame = 6, .hold = 5 },
};

fn walks_on(comptime steps: usize) [steps + 1]Key {
    var out: [steps + 1]Key = undefined;
    for (out[0..steps], 0..) |*key, i| {
        key.* = .{ .move = "walk", .frame = i % 6, .hold = 4, .go = 4 };
    }
    out[steps] = .{ .move = "idle", .hold = 12 };
    return out;
}

const Foe = struct { x: f64, heavy: bool = false };
const Scene = struct {
    level: usize,
    keys: []const Key,
    start: f64,
    /// the keys on which it is set, struck, and hammered last
    sets: usize,
    foes: []const Foe,
    target: usize,
    /// px a hammer drives the foe back
    drives: f64,
    blow: great_blow.Kind,
    /// frames from the blow to the target, and to the foe it goes through
    flight: usize,
    passes: ?usize = null,
    /// a third ring is pressed too late: it breaks, the sphere creeps off with the two it has
    late: bool = false,
};

const scenes = [5]Scene{
    .{
        .level = 1,
        .keys = &(walk_in[0..3].* ++ sets_it ++ strikes(0, "bu_jab", 7, 3) ++ clench(6) ++
            lets_burst ++ walks_on(7)),
        .start = 18,
        .sets = 4,
        .foes = &.{ .{ .x = 100 }, .{ .x = 143 } },
        .target = 0,
        .drives = 7,
        .blow = .straight,
        .flight = 5,
    },
    .{
        .level = 2,
        .keys = &(walk_in[0..1].* ++ sets_it ++ jabs(0, 0) ++ strikes(1, "bu_backfist", 6, 4) ++
            clench(5) ++ clench(3) ++ lets_burst ++ walks_on(6)),
        .start = 20,
        .sets = 2,
        .foes = &.{ .{ .x = 97 }, .{ .x = 139 } },
        .target = 0,
        .drives = 11,
        .blow = .back_fist,
        .flight = 5,
    },
    .{
        .level = 3,
        .keys = &(sets_it ++ jabs(0, 0) ++ jabs(1, 0) ++
            strikes(2, "bu_deep", 4, 6) ++ clench(5) ++ clench(3) ++ clench(2) ++ lets_burst ++
            walks_on(3)),
        .start = 23,
        .sets = 1,
        .foes = &.{ .{ .x = 83 }, .{ .x = 113 }, .{ .x = 156 } },
        .target = 1,
        .drives = 5,
        .blow = .hook,
        .flight = 8,
        .passes = 4,
    },
    .{
        .level = 3,
        .keys = &(sets_it ++ jabs(0, 0) ++ jabs(1, 0) ++
            strikes(2, "bu_deep", 4, 8) ++ clench(5) ++ clench(5) ++ clench(5) ++ lets_burst ++
            walks_on(2)),
        .start = 23,
        .sets = 1,
        .foes = &.{ .{ .x = 83 }, .{ .x = 125, .heavy = true } },
        .target = 1,
        .drives = 5,
        .blow = .hook,
        .flight = 10,
        .passes = 4,
    },
    .{
        .level = 2,
        .keys = &(sets_it ++ jabs(0, 0) ++ jabs(1, 0) ++ jabs(2, too_late) ++
            [_]Key{.{ .move = "bu_snap", .frame = 0, .hold = 7, .go = -2 }} ++
            cyborg_ideas.stand("idle", 24) ++ walks_on(5)),
        .start = 20,
        .sets = 1,
        .foes = &.{ .{ .x = 93 }, .{ .x = 135 } },
        .target = 0,
        .drives = 11,
        .blow = .straight,
        .flight = 26,
        .late = true,
    },
};

/// frames the fist stays in the sphere
const stopped = hung.stopped;

/// every frame the scene turns on, read off the keys
const Beats = struct {
    born: usize,
    /// a ring starts wide, and is pressed on as it touches
    opens: [3]usize = undefined,
    snaps: [3]usize = undefined,
    winds: usize,
    struck: usize,
    /// where it goes through a foe on its way
    through: ?usize,
    touch: usize,
    slams: [3]usize = undefined,
    burst: usize,

    fn of(s: Scene) Beats {
        const n = s.level;
        const born = cyborg_ideas.start_of(s.keys, s.sets) + 1;
        const wind = s.sets + 4 * n;
        const struck = cyborg_ideas.start_of(s.keys, if (s.late) wind + 4 else wind + 2);
        const touch = struck + s.flight + @as(usize, if (s.late) 0 else stopped);
        var beats: Beats = .{
            .born = born,
            .winds = if (s.late) struck else cyborg_ideas.start_of(s.keys, wind),
            .struck = struck,
            .through = if (s.passes) |passes|
                struck + stopped + passes
            else
                null,
            .touch = touch,
            .burst = if (s.late)
                touch + 17
            else
                cyborg_ideas.start_of(s.keys, wind + 4 + 2 * n + 2),
        };
        var opens = born + breath_after;
        for (0..closers(s)) |k| {
            beats.opens[k] = opens;
            beats.snaps[k] = opens + closes[k];
            opens = beats.snaps[k] + breath_after;
        }
        for (0..n) |k| beats.slams[k] = if (s.late)
            touch + 5 + 6 * k
        else
            cyborg_ideas.start_of(s.keys, wind + 5 + 2 * k);
        return beats;
    }
};

/// rings that come: the one pressed too late is one more than it wears
fn closers(s: Scene) usize {
    return s.level + @intFromBool(s.late);
}

/// rings on it now
fn worn(s: Shot) usize {
    var n: usize = 0;
    for (s.beats.snaps[0..s.scene.level]) |at| n += @intFromBool(s.t >= at);
    return n;
}

const Shot = struct {
    scene: Scene,
    beats: Beats,
    cast: Cast,
    muzzle: [2]f64,
    hang: [2]f64,
    /// where every jab finds it
    jabbed: [2]f64,
    t: usize,
};

const Blow = struct { at: usize, push: f64, up: f64 = 0 };
const Blows = struct {
    list: [8]Blow = undefined,
    n: usize = 0,

    fn add(blows: *Blows, blow: Blow) void {
        blows.list[blows.n] = blow;
        blows.n += 1;
    }
};

fn blows_on(s: Scene, b: Beats, foe: usize) Blows {
    var blows: Blows = .{};
    const on = s.foes[foe];
    if (foe == s.target) {
        blows.add(.{ .at = b.touch, .push = if (on.heavy) 2 else 4 });
        for (b.slams[0..s.level]) |at| blows.add(.{ .at = at, .push = s.drives });
        blows.add(.{
            .at = b.burst,
            .push = if (on.heavy) 7 else ([3]f64{ 2, -5, -6 })[s.level - 1],
            .up = if (on.heavy) 0 else ([3]f64{ 3.6, 4.8, 5 })[s.level - 1],
        });
        return blows;
    }
    if (foe < s.target) {
        blows.add(.{ .at = b.through.?, .push = -9, .up = 2.4 });
        // the blades that fly back find it on the ground
        blows.add(.{ .at = b.burst + 3, .push = -4, .up = 2.8 });
        return blows;
    }
    switch (s.level) {
        1 => blows.add(.{ .at = b.burst + cut_after, .push = 10 }),
        2 => {
            // the first is rammed into it, the burst throws both
            blows.add(.{ .at = b.slams[1] + 1, .push = 5 });
            blows.add(.{ .at = b.burst, .push = 15, .up = 3.4 });
        },
        else => blows.add(.{ .at = b.burst + 1, .push = 8, .up = 3.4 }),
    }
    return blows;
}
const cut_after = 3;

fn place(foe: Foe, blows: Blows, t: usize) f64 {
    var x = foe.x;
    for (blows.list[0..blows.n]) |blow| {
        const age = since(t, blow.at) orelse continue;
        // a big one goes a step in two frames and settles, a small one slides
        const shoved = if (foe.heavy)
            ([4]f64{ 0.5, 0.9, 1.06, 1 })[@min(3, age)]
        else
            ease.out(.cubic, @min(1, float(age + 1) / 6));
        x += blow.push * if (blow.up > 0)
            @min(1, float(age) / float(thrown_crab.air(blow.up)))
        else
            shoved;
    }
    return x;
}

fn draw_foe(c: Canvas, s: Shot, index: usize) !void {
    const foe = s.scene.foes[index];
    const blows = blows_on(s.scene, s.beats, index);
    var newest: ?usize = null;
    var flash = false;
    var thrown: ?Blow = null;
    var blows_so_far: usize = 0;
    for (blows.list[0..blows.n]) |blow| if (since(s.t, blow.at)) |age| {
        newest = age;
        blows_so_far += 1;
        const big = index != s.scene.target or blow.at == s.beats.touch or blow.at == s.beats.burst;
        flash = big and age == 0;
        thrown = if (blow.up > 0) blow else null;
    };
    const jolt: f64 = if (foe.heavy) 0 else switch (newest orelse 9) {
        1 => 1,
        2 => -1,
        else => 0,
    };
    const x = place(foe, blows, s.t) + jolt;
    // what is nailed can not come to itself between two hammers
    const nailed = index == s.scene.target and s.t >= s.beats.touch and s.t < s.beats.burst;
    if (foe.heavy) {
        // it was on its way to him
        const came = if (s.t < s.beats.touch) @round(float(s.beats.touch - s.t) * 0.22) else 0;
        return shoved_giant.draw(c, s.cast, x + came, .{
            .flash = flash,
            .since_blow = newest,
            .blows = blows_so_far,
            .nailed = nailed,
            .walks = if (newest == null) s.t / 6 else null,
        });
    }
    if (thrown) |blow| {
        const age = s.t - blow.at;
        const state = thrown_crab.state(age, blow.up);
        thrown_crab.dust(c, x, age, blow.up);
        if (!state.stands) return thrown_crab.draw(c, s.cast, x, .{
            .lift = state.lift,
            .turn = state.turn,
            .flash = flash,
        });
    }
    const aching = if (newest) |age| nailed or age < 12 else false;
    const hurt: ?usize = if (aching) @min(2, newest.? / 3) else null;
    try kit.crab(c, s.cast, s.t, x, .{ .flash = flash, .hurt = hurt });
}

// the sphere

/// where it hangs: out of the muzzle fast, slowing, then no press moves it; for the hook out of the
/// ground it climbs once, slowly, while the last ring closes
fn hangs(s: Shot) [2]f64 {
    const u = ease.out(.cubic, @min(1, float(s.t - s.beats.born + 1) / 10));
    const rest = if (s.scene.late or s.scene.level == 1) s.hang else s.jabbed;
    var at = kit.mix(s.muzzle, rest, u);
    if (!s.scene.late and s.scene.level > 1) {
        const begun = s.beats.snaps[s.scene.level - 2] + stopped;
        const up = float(s.t -| begun) / float(s.beats.struck - 2 - begun);
        at = kit.mix(at, s.hang, ease.smoothstep(@floatCast(@min(1, up))));
    }
    return .{ @round(at[0]), @round(at[1]) };
}

fn hung_now(s: Shot) hung.Look {
    const rings = worn(s);
    return .{
        .at = hangs(s),
        .t = s.t,
        .level = s.scene.level,
        .rings = rings,
        .age = s.t - s.beats.born,
        .fresh = if (rings == 0) 99 else s.t - s.beats.snaps[rings - 1],
        .jaw = jaw_now(s),
    };
}

fn hanging(c: Canvas, s: Shot, front: bool) void {
    const now = hung_now(s);
    if (!front) {
        const light = hung.accent_of(now.rings)[2];
        const x = now.at[0];
        if (now.rings == 3) pieces.gloom(c, x, 30) else pieces.shine(c, x, 14, light);
    }
    hung.hanging(both(c), now, if (front) .front else .back);
}

fn jaw_now(s: Shot) ?hung.Look.Closing {
    for (0..closers(s.scene)) |k| {
        const opens = s.beats.opens[k];
        const snaps = s.beats.snaps[k];
        const gone = if (k == s.scene.level) snaps + too_late else snaps;
        if (s.t < opens or s.t >= gone) continue;
        return .{
            .nth = k,
            .ripe = float(s.t - opens) / float(snaps - opens),
            .birth = @min(1, float(s.t - opens + 1) / 3),
        };
    }
    return null;
}

// the way

const front_of = radius + 1;

fn half_of(foe: Foe) f64 {
    return if (foe.heavy) 7 else 9;
}

/// the sphere's place in the foe after `step` hammers
fn stuck_at(s: Shot, step: usize) [2]f64 {
    const foe = s.scene.foes[s.scene.target];
    const x = place(foe, blows_on(s.scene, s.beats, s.scene.target), s.t);
    return .{ x - half_of(foe) - 5 + float(step) * 1.6, ground - 11 };
}

/// left to itself: 3 px in the first 15 frames, then faster all the way
fn creeps(s: Shot, to: [2]f64, t: usize) [2]f64 {
    const from = s.jabbed;
    const far = to[0] - from[0];
    const curve = @log(far / 3) / @log(float(s.scene.flight) / 15);
    const age = @min(float(s.scene.flight), float(t -| s.beats.struck));
    const x = 3 * std.math.pow(f64, age / 15, curve);
    const y = from[1] + (to[1] - from[1]) * x / far;
    return .{ from[0] + x, y + @sin(age * 0.5) * 1.6 * (1 - age / float(s.scene.flight)) };
}

fn flown(s: Shot, t: usize) [2]f64 {
    const foe = s.scene.foes[s.scene.target];
    const to = [2]f64{ foe.x - half_of(foe) - 5, ground - 11 };
    const from = s.beats.struck + stopped;
    if (s.scene.late) return creeps(s, to, t);
    const u = @min(1, float(t -| from) / float(s.beats.touch - from));
    return kit.mix(s.hang, to, u);
}

fn flying(c: Canvas, s: Shot) void {
    const age = s.t - s.beats.struck;
    const level = s.scene.level;
    const accent = accents[level - 1];
    if (!s.scene.late and age < stopped) {
        return rammed.struck(both(c), s.hang, level, s.t, great_blow.dents(s.scene.blow));
    }
    const at = flown(s, s.t);
    var how: rammed.Flown = .{
        .at = at,
        .far = at[0] - s.hang[0],
        .speed = at[0] - flown(s, s.t -| 1)[0],
        .age = age,
        .rings = level,
        .t = s.t,
    };
    if (s.scene.late) {
        how.speed = @max(0, how.speed);
        pieces.shine(c, at[0], 14, accent[1]);
        return rammed.creeps(both(c), how);
    }
    how.age -= stopped;
    kit.glow(c, at[0], 22, accent[2]);
    rammed.flies(both(c), how);
}

fn hammered(c: Canvas, s: Shot, front: bool) void {
    const level = s.scene.level;
    var step: usize = 0;
    while (step < level and s.t >= s.beats.slams[step]) step += 1;
    const begun = if (step == 0) s.beats.touch else s.beats.slams[step - 1];
    const next = if (step < level) s.beats.slams[step] else s.beats.burst;
    const how: rammed.In = .{
        .at = stuck_at(s, step),
        .rings = level,
        .step = step,
        .age = s.t - begun,
        .left = next - s.t,
        .t = s.t,
    };
    if (front) return rammed.hammered(both(c), how);
    kit.glow(c, how.at[0], 14 + float(step) * 4, accents[level - 1][2]);
    furrow(c, s, how.at[0]);
    rammed.hammered_behind(both(c), how);
}

fn furrow(c: Canvas, s: Shot, to: f64) void {
    const foe = s.scene.foes[s.scene.target];
    rammed.furrow(c, foe.x - 6, to + 8, ground, float(s.t -| s.beats.burst) / 34);
}

fn bursting(c: Canvas, s: Shot, at: [2]f64, behind: bool) void {
    const age = s.t - s.beats.burst;
    const level = s.scene.level;
    const light = accents[level - 1][2];
    if (behind) {
        if (age < 10) kit.glow(c, at[0], 34 * (1 - float(age) / 11), light);
        furrow(c, s, at[0]);
        return burst_rings.dish(c, at[0] + 5, ground, age, light);
    }
    var foes: [4][2]f64 = undefined;
    var n: usize = 0;
    for (s.scene.foes, 0..) |foe, index| if (index != s.scene.target) {
        foes[n] = .{ place(foe, blows_on(s.scene, s.beats, index), s.t), ground - 9 };
        n += 1;
    };
    burst_rings.burst(both(c), at, age, level, foes[0..n]);
}

pub fn shown(comptime which: usize) fn (Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: Cast, out: []Canvas) !void {
            const scene = scenes[which];
            const poses = cyborg_ideas.plan(scene.start, scene.keys);
            const beats: Beats = .of(scene);
            const muzzle = cast.mark("fist", poses[beats.born]);
            const fist = cast.mark("fist", poses[beats.struck + 3]);
            const off = great_blow.hangs_off(scene.blow);
            // the fist's place is that of a jab from where he stands as the first ring closes
            const stood = poses[beats.opens[0]].x;
            const knuckles = cast.mark("fist", .{
                .move = "bu_jab",
                .frame = 2,
                .x = stood,
                .key = 0,
                .age = 0,
            });
            // his bare fist, not the great one of the last blow
            const jabbed = [2]f64{ knuckles[0] + 10, knuckles[1] - 4 };
            const struck_at = [2]f64{ fist[0] + off[0], fist[1] + off[1] };
            const hang = if (scene.late) jabbed else struck_at;
            for (out, 0..) |c, t| try frame(c, .{
                .scene = scene,
                .beats = beats,
                .cast = cast,
                .muzzle = .{ muzzle[0] + 4, @min(muzzle[1], ground - 10) },
                .hang = hang,
                .jabbed = jabbed,
                .t = t,
            }, poses[t]);
        }
    }.draw;
}

fn frame(c: Canvas, s: Shot, pose: cyborg_ideas.Pose) !void {
    const b = s.beats;
    const t = s.t;
    const hangs_now = t >= b.born and t < b.struck;
    const inside = t >= b.touch and t < b.burst;
    const at = if (t >= b.burst) stuck_at(.{
        .scene = s.scene,
        .beats = b,
        .cast = s.cast,
        .muzzle = s.muzzle,
        .hang = s.hang,
        .jabbed = s.jabbed,
        .t = b.burst - 1,
    }, s.scene.level) else s.hang;
    if (hangs_now) hanging(c, s, false);
    if (inside) hammered(c, s, false);
    if (t >= b.burst) bursting(c, s, at, true);
    const target = s.scene.foes[s.scene.target];
    if (target.heavy) for (b.slams[0..s.scene.level], 0..) |slam, k| if (since(t, slam)) |age| {
        const heel = place(target, blows_on(s.scene, b, s.scene.target), @min(t, slam + 3));
        rammed.heel(both(c), .{ heel, ground }, age, k);
    };
    for (0..s.scene.foes.len) |index| try draw_foe(c, s, index);
    const light = power(s);
    const after = since(t, b.struck);
    if (after == null or after.? > stopped) ion.ion_back(c, s.cast.mark("fist", pose), t, light);
    const fist = s.cast.mark("fist", pose);
    if (!s.scene.late and t >= b.winds and t < b.struck and t % 4 < 3) {
        const near = hangs(s);
        flotsam.bolt(c, fist, .{ near[0] - 5, near[1] }, t / 2, 3, &.{ .peach, .purple });
    }
    cyborg_ideas.body(c, s.cast, pose, ion.tint(fist, light));
    if (hangs_now) hanging(c, s, true);
    if (since(t, b.born)) |age| if (age < 3) {
        const size = 7 - float(age) * 2;
        form_fx.star(c, s.muzzle[0], s.muzzle[1], size, size - 2, &.{ .snow, .sky });
    };
    if (s.scene.late) {
        if (after) |age| hoops.slipped(c, s.hang, 13, age, ground);
        if (after != null and t < b.touch) flying(c, s);
    } else if (after) |age| {
        const accent = accents[s.scene.level - 1];
        great_blow.smear(c, s.scene.blow, pose.x, fist, age, accent, ground);
        if (t < b.touch) flying(c, s);
        great_blow.lands(c, s.scene.blow, s.hang, age, accent, ground);
        if (age < 15) for (0..3) |k| {
            const back = 4 + float(k) * 3 + float(age) * 0.6;
            flotsam.puff(
                c,
                .{ pose.x - back, ground - 1 - float(k) },
                2.6 - float(k) * 0.4,
                float(age) / 15,
                flotsam.earth,
                ground,
            );
        };
    }
    if (inside) hammered(c, s, true);
    for (b.slams[0..s.scene.level], 0..) |slam, k| if (since(t, slam + rammed.whole)) |age| {
        var then = s;
        then.t = slam + rammed.whole;
        hoops.snapped(c, stuck_at(then, k + 1), age, ground);
    };
    if (t >= b.burst) bursting(c, s, at, false);
    if (!s.scene.late) if (after) |age| {
        if (age < great_blow.fist_lit) return great_blow.fist(c, s.scene.blow, fist, age);
    };
    ion.ion_front(c, s.cast.mark("paul", pose), fist, t, light);
}

/// the light in his fist: drawn up for the blow, lit again with every ring it calls down
fn power(s: Shot) f64 {
    const b = s.beats;
    for (b.snaps[0..s.scene.level]) |at| {
        if (s.t < b.winds and s.t + 5 >= at and s.t < at + 7) {
            return if (s.t < at) 0.5 else 1 - float(s.t - at) / 8;
        }
    }
    if (s.scene.late) return 0;
    if (s.t < b.winds or s.t > b.burst + 10) return 0;
    if (s.t < b.struck) return @min(1, float(s.t - b.winds + 1) / 4);
    if (s.t < b.touch) return @max(0.35, 1 - float(s.t - b.struck) / 12);
    if (s.t >= b.burst) return 1 - float(s.t - b.burst) / 10;
    var last = b.touch;
    for (b.slams[0..s.scene.level]) |at| if (s.t >= at) {
        last = at;
    };
    return @max(0.4, 1 - float(s.t - last) / 8);
}
