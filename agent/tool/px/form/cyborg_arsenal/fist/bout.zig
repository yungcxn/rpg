//! the punch's light: him, his arm and the foes through a row of blows, each several hits long

const std = @import("std");
const art = @import("art");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const Rig = @import("../../Rig.zig");
const form_fx = @import("../../fx.zig");
const cannon = @import("../../cannon.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const fist_of_light = @import("fist_of_light.zig");

pub const Color = kit.Color;
pub const float = kit.float;
pub const ground = kit.ground;
pub const frames = cyborg_ideas.frames;

pub const Beat = enum(u8) {
    tuck,
    rise,
    up,
    fall,
    drive,
    in,
    pull,
    in_deep,
    pull_deep,
    breath,
    last,
    push,
    recoil,
    settle,
    idle,

    pub fn strikes(beat: Beat) bool {
        return beat == .in or beat == .in_deep;
    }

    pub fn draws_back(beat: Beat) bool {
        return beat == .pull or beat == .pull_deep;
    }

    /// the fist is on its way into the sky or stands there
    pub fn loads(beat: Beat) bool {
        return beat == .tuck or beat == .rise or beat == .up;
    }
};

/// a tap has no light of its own: the pale air of his metal
pub const pale = [_]Color{ .purple, .pink, .peach, .snow };

// px a hit drives a small foe on
pub const dig = 3;

pub const Blow = struct {
    // 0 a tap, 1 to 5 the stage of the charge
    stage: usize = 0,
    load: usize,
    // the frame each stage of the light arrives
    lit: []const usize = &.{},
    // the fist comes down out of the sky
    drive: usize,
    hits: []const usize,
    recoil: usize,
    end: usize,
    // the way he walks while it loads, back if below 0
    walk: f64 = 0,
    go: f64,
    // how far the last hit carries him
    through: f64 = 4,
    through_long: usize = 7,
    // how far every hit before the last digs on, him and the foe
    dig: f64 = dig,
    // the slide back after it
    back: f64 = 2,

    pub fn last(blow: Blow) usize {
        return blow.hits[blow.hits.len - 1];
    }

    pub fn ramp(blow: Blow) []const Color {
        return if (blow.stage == 0) &pale else fist_of_light.ramps[blow.stage - 1];
    }

    // the way done while he loads
    fn walked(blow: Blow, t: usize) f64 {
        if (blow.walk == 0 or t < blow.load + 3) return 0;
        const u = @min(1, float(t - blow.load - 3) / float(blow.drive - blow.load - 4));
        // off in a few frames, then an even step
        const soft: f64 = 0.12;
        const run = if (u < soft) u * u / (2 * soft) else u - soft / 2;
        return blow.walk * run / (1 - soft / 2);
    }
};

pub const Moment = struct {
    x: f64 = 0,
    beat: Beat = .idle,
    age: usize = 0,
    before: Beat = .idle,
    blow: usize = 0,
    hit: usize = 0,
};

/// the air a stage moves, dark to light: brass keeps its white for the rim
pub fn air(stage: usize) []const Color {
    return if (stage == 1) &.{ .rust, .rust, .sand, .snow } else fist_of_light.ramps[stage - 1];
}

pub const Joints = struct { elbow: [2]f64, fist: [2]f64 };

// px of ground under one drawing of the walk
const step_long = 1.7;

// the arm on every beat, from the shoulder
const reaches = [15]Joints{
    .{ .elbow = .{ -7, 1 }, .fist = .{ -3, 5 } },
    .{ .elbow = .{ -8, -3 }, .fist = .{ -12, -10 } },
    .{ .elbow = .{ -8, -7 }, .fist = .{ -10, -17 } },
    .{ .elbow = .{ -10, -4 }, .fist = .{ -16, -9 } },
    .{ .elbow = .{ -11, 0 }, .fist = .{ -4, 1 } },
    .{ .elbow = .{ 4, 1 }, .fist = .{ 12, 1 } },
    .{ .elbow = .{ -3, 1 }, .fist = .{ 5, 1 } },
    .{ .elbow = .{ 5, -2 }, .fist = .{ 13, -2 } },
    .{ .elbow = .{ -4, -1 }, .fist = .{ 4, -1 } },
    .{ .elbow = .{ -17, -5 }, .fist = .{ -13, -1 } },
    .{ .elbow = .{ 7, 1 }, .fist = .{ 17, 1 } },
    .{ .elbow = .{ 7, 1 }, .fist = .{ 17, 1 } },
    .{ .elbow = .{ 2, -3 }, .fist = .{ 9, -7 } },
    .{ .elbow = .{ 0, 4 }, .fist = .{ 6, 5 } },
    .{ .elbow = .{ -1, 5 }, .fist = .{ 4, 7 } },
};
const tap_tuck: Joints = .{ .elbow = .{ -7, 0 }, .fist = .{ -1, 2 } };

pub const Scene = struct {
    cast: kit.Cast,
    blows: []const Blow,
    moments: [frames]Moment,

    pub fn init(cast: kit.Cast, start: f64, blows: []const Blow) Scene {
        var scene: Scene = .{ .cast = cast, .blows = blows, .moments = undefined };
        var before: Moment = .{ .x = start };
        for (&scene.moments, 0..) |*moment, t| {
            moment.* = scene.at(t, start);
            if (moment.beat != before.beat or moment.hit != before.hit) {
                moment.before = before.beat;
                moment.age = 0;
            } else {
                moment.before = before.before;
                moment.age = before.age + 1;
            }
            before = moment.*;
        }
        return scene;
    }

    fn at(scene: Scene, t: usize, start: f64) Moment {
        var out: Moment = .{ .x = start };
        for (scene.blows, 0..) |blow, n| {
            if (t < blow.load) break;
            out.blow = n;
            const first = blow.hits[0];
            const last = blow.last();
            out.x += blow.walked(@min(t, blow.drive));
            const run = part(t, blow.drive, first - blow.drive + 1);
            out.x += blow.go * std.math.pow(f64, run, 1.6);
            for (blow.hits[1 .. blow.hits.len - 1]) |hit| out.x += blow.dig * part(t, hit, 2);
            out.x += blow.through * ease.out(.cubic, part(t, last, blow.through_long));
            out.x -= blow.back * ease.out(.cubic, part(t, blow.recoil, 8));
            out.beat = scene.beat_of(blow, t, &out);
        }
        return out;
    }

    fn beat_of(_: Scene, blow: Blow, t: usize, out: *Moment) Beat {
        const first = blow.hits[0];
        const last = blow.last();
        if (t >= blow.end) return .idle;
        if (t >= blow.recoil + 6) return .settle;
        if (t >= blow.recoil) return .recoil;
        // a long way on behind the foe: his feet go on too
        const rides = blow.through > 14 and t >= last + 5;
        if (rides and (t - last) / 4 % 2 == 1) return .push;
        if (t >= last) return .last;
        if (t < blow.drive) {
            if (blow.stage == 0 or t < blow.load + 3) return .tuck;
            return if (t < blow.load + 6) .rise else .up;
        }
        if (t < first) return if (t < blow.drive + 2 and blow.stage > 0) .fall else .drive;
        var hit: usize = 0;
        for (blow.hits, 0..) |when, i| {
            if (t >= when) hit = i;
        }
        out.hit = hit;
        const struck = t - blow.hits[hit] < 3;
        if (!struck and hit + 2 == blow.hits.len and blow.stage > 0) {
            const from = blow.hits[hit] + 3;
            out.x -= 4 * ease.out(.cubic, part(t, from, last - from));
            return .breath;
        }
        if (hit % 2 == 1) return if (struck) .in_deep else .pull_deep;
        return if (struck) .in else .pull;
    }

    pub fn now(scene: Scene, t: usize) Blow {
        return scene.blows[scene.moments[t].blow];
    }

    pub fn pose(scene: Scene, t: usize) kit.Pose {
        const moment = scene.moments[t];
        const blow = scene.now(t);
        const beat: usize = @backingInt(moment.beat);
        var out: kit.Pose = .{
            .move = "bare_pl_ram",
            .frame = @intCast(@min(beat, 13)),
            .x = @round(moment.x),
            .key = 0,
            .age = moment.age,
        };
        if (moment.beat == .idle) {
            out.move = "bare_idle";
            out.frame = @intCast(t / 12 % 2);
        } else if (blow.stage == 0) {
            out.move = "bare_pl_ram_tap";
            out.frame = ([_]u8{ 0, 0, 0, 0, 0, 1, 2, 1, 2, 2, 3, 3, 4, 4 })[beat];
        } else if (moment.beat == .up and blow.walk != 0) {
            const way = blow.walked(t);
            out.move = "bare_pl_walk";
            out.frame = @intFromFloat(@mod(@floor(way / step_long), 8));
        }
        return out;
    }

    pub fn joints(scene: Scene, t: usize) Joints {
        const moment = scene.moments[t];
        const shoulder = scene.cast.mark("paul", scene.pose(t));
        const tapped = scene.now(t).stage == 0 and moment.beat == .tuck;
        const to = if (tapped) tap_tuck else reaches[@backingInt(moment.beat)];
        const from = reaches[@backingInt(moment.before)];
        const slow: usize = switch (moment.beat) {
            .in, .in_deep, .last, .push => 1,
            .pull, .pull_deep, .fall, .drive => 2,
            .rise, .tuck => 3,
            .up, .breath, .recoil, .settle, .idle => 5,
        };
        const gone = part(t, t -| moment.age, slow);
        const u = switch (moment.beat) {
            .tuck, .recoil, .settle, .idle => gone * gone * (3 - 2 * gone),
            .rise, .up, .fall, .drive, .in, .pull => ease.out(.cubic, gone),
            .in_deep, .pull_deep, .breath, .last, .push => ease.out(.cubic, gone),
        };
        return .{
            .elbow = add(shoulder, kit.mix(from.elbow, to.elbow, u)),
            .fist = off_ground(add(shoulder, kit.mix(from.fist, to.fist, u))),
        };
    }

    pub fn fist(scene: Scene, t: usize) [2]f64 {
        return scene.joints(t).fist;
    }

    /// where the knuckles point
    pub fn aim(scene: Scene, t: usize) f64 {
        const joint = scene.joints(t);
        const beat = scene.moments[t].beat;
        if (beat == .breath) return 0;
        if (beat == .fall) return -90;
        return std.math.radiansToDegrees(std.math.atan2(
            joint.fist[1] - joint.elbow[1],
            joint.fist[0] - joint.elbow[0],
        ));
    }

    pub const Light = struct { stage: usize, age: usize };

    /// the stage that stands on his fist and for how long
    pub fn light(scene: Scene, t: usize) ?Light {
        const blow = scene.now(t);
        if (t < blow.load or t >= blow.recoil) return null;
        var out: ?Light = null;
        for (blow.lit, 1..) |when, stage| {
            if (kit.since(t, when)) |age| out = .{ .stage = stage, .age = age };
        }
        return out;
    }

    pub fn body(scene: Scene, c: Canvas, t: usize) void {
        const pose_now = scene.pose(t);
        const blow = scene.now(t);
        const moment = scene.moments[t];
        const rig = scene.cast.rig(pose_now.move);
        form_fx.shade(c, pose_now.x, ground + 1, 7);
        const lit = scene.light(t);
        if (blow.stage >= 2 and !moment.beat.loads() and lit != null) {
            for (1..@min(blow.stage, 4)) |back| {
                const old = scene.moments[t -| back * 2].x;
                if (old > moment.x - 3) continue;
                form_fx.ghost(c, rig, pose_now.frame, @round(old), ground, blow.ramp()[
                    if (blow.stage == 5) 0 else 3 - @min(3, back)
                ], 0.75 - 0.17 * float(back));
            }
        }
        if (moment.beat.loads()) if (lit) |shine| {
            const at_fist = scene.fist(t);
            // the walk of the colours over him is calm: every second frame
            const calm = t / 2 * 2;
            if (shine.stage >= 3) cannon.aura_of(
                c,
                rig,
                pose_now.frame,
                pose_now.x,
                ground,
                calm,
                shine.stage - 1,
            );
            const ramp = fist_of_light.ramps[shine.stage - 1];
            form_fx.body(c, rig, pose_now.frame, pose_now.x, ground, .{
                .ramp = ramp,
                .shift = 1,
                .x = at_fist[0],
                .y = at_fist[1],
                .radius = 8 + 1.2 * float(shine.stage) + float(calm / 2 % 2),
            });
            return;
        };
        form_fx.body(c, rig, pose_now.frame, pose_now.x, ground, null);
        // the red light needs his cape dark behind it
        if (blow.stage == 5 and lit != null) scene.part_of_him(c, t, .cape);
    }

    /// his head once more over sleeve and plates: he looks at what he strikes
    pub fn head(scene: Scene, c: Canvas, t: usize) void {
        const beat = scene.moments[t].beat;
        if (beat.loads() or beat == .idle) return;
        scene.part_of_him(c, t, .head);
    }

    fn part_of_him(scene: Scene, c: Canvas, t: usize, what: enum { head, cape }) void {
        const pose_now = scene.pose(t);
        const rig = scene.cast.rig(pose_now.move);
        const neck = scene.cast.mark("neck", pose_now)[1];
        const left = @round(pose_now.x - rig.spec.center);
        const top = @round(ground - rig.spec.ground);
        for (rig.frames[pose_now.frame], 0..) |row, j| for (row, 0..) |index, i| {
            if (index == 0 or index == art.Grid.hole) continue;
            const y = top + float(j);
            if (what == .head) {
                if (y <= neck) c.put_raw(left + float(i), y, index);
            } else if (y > neck and index == @backingInt(Color.red)) {
                c.put(left + float(i), y, .wine);
            }
        };
    }

    pub const Plate = struct {
        // its hinge on the sleeve: 0 the elbow, 1 the fist
        hinge: f64,
        // -1 above, 1 below
        side: f64,
        long: f64,
        // degrees it stands off the sleeve
        open: f64,
    };

    pub const Sleeve = struct {
        // 0 home at the elbow, 1 slammed up to the knuckles
        slid: f64 = 0,
        size: f64 = 1,
        lit: ?[]const Color = null,
        plates: []const Plate = &.{},
    };

    /// the machine arm: upper arm, sleeve, fist; one outlined thing at any angle
    pub fn arm(scene: Scene, c: Canvas, t: usize, how: Sleeve) !void {
        const joint = scene.joints(t);
        const shoulder = scene.cast.mark("paul", scene.pose(t));
        const layer = try kit.fresh(scene.cast);
        const shell: []const Color = how.lit orelse &.{ .peach, .pink, .purple };
        const steel: []const Color = &.{ .sand, .rust };
        kit.bar(layer, shoulder, joint.elbow, 3, 3, steel);
        kit.bar(layer, joint.elbow, joint.fist, 3, 3, steel);
        const dx = joint.fist[0] - joint.elbow[0];
        const dy = joint.fist[1] - joint.elbow[1];
        const long = @max(1, std.math.hypot(dx, dy));
        const along = [2]f64{ dx / long, dy / long };
        const over = [2]f64{ along[1], -along[0] };
        const home = kit.mix(joint.elbow, joint.fist, how.slid * 0.4);
        const front = kit.mix(joint.elbow, joint.fist, 0.62 + how.slid * 0.2);
        const back = std.math.radiansToDegrees(std.math.atan2(-dy, -dx));
        for (how.plates) |plate| {
            if (plate.open <= 0) continue;
            const root = add(
                kit.mix(joint.elbow, joint.fist, plate.hinge),
                scale(over, -plate.side * 3),
            );
            const tip = kit.polar(root, back - plate.side * plate.open, plate.long);
            kit.bar(layer, root, tip, 2.4, 1.6, if (how.lit != null) shell[1..3] else shell[0..2]);
        }
        kit.bar(layer, home, front, 5 * how.size, 6 * how.size, shell);
        kit.lay(c, layer, .ink, 63);
        const half = 3 * how.size;
        const knuckle: []const Color = how.lit orelse &.{ .snow, .sky, .purple };
        const heel = add(joint.fist, scale(along, -half * 0.8));
        const face = add(joint.fist, scale(along, half));
        kit.bar(layer, heel, face, half * 2, half * 2 - 0.6, knuckle);
        kit.lay(c, layer, .ink, 63);
        for ([_]f64{ -0.4, 0.45 }) |lane| {
            const p = add(face, scale(over, half * lane));
            c.put(p[0], p[1], .ink);
            const q = add(p, scale(along, -1));
            c.put(q[0], q[1], if (how.lit) |lit| lit[lit.len - 1] else .purple);
        }
    }
};

// the fist never sinks into the grass
fn off_ground(at: [2]f64) [2]f64 {
    return .{ at[0], @min(at[1], ground - 4) };
}

pub fn part(t: usize, from: usize, long: usize) f64 {
    if (t < from) return 0;
    return @min(1, float(t - from + 1) / float(@max(1, long)));
}

pub fn add(a: [2]f64, b: [2]f64) [2]f64 {
    return .{ a[0] + b[0], a[1] + b[1] };
}

pub fn scale(a: [2]f64, by: f64) [2]f64 {
    return .{ a[0] * by, a[1] * by };
}

pub const Hit = struct {
    at: usize,
    push: f64 = 2.5,
    up: f64 = 0,
    // the way he flies after it, in frames; 0 a jolt on the spot
    far: usize = 3,
    // no white frame: the blow goes on
    quiet: bool = false,
};

pub const Foe = struct {
    x: f64,
    heavy: bool = false,
    from: ?struct { x: f64, start: usize, frames: usize } = null,
    hits: []const Hit = &.{},
    // breaks where the last hit throws him
    dies: bool = false,
    gone: usize = 999,
    fall: f64 = 0.34,
    // its own blow starts here: a crab's jab, the big one's fall forward
    strikes: ?usize = null,
    // it rears up for the next one: the ram comes first
    rears: ?usize = null,

    pub fn where(foe: Foe, t: usize) [2]f64 {
        var x = foe.x;
        var lift: f64 = 0;
        for (foe.hits) |hit| {
            if (t < hit.at + 1) continue;
            x += hit.push * ease.out(.cubic, part(t, hit.at + 1, hit.far));
            if (hit.up > 0) lift = kit.toss(float(t - hit.at), hit.up, foe.fall);
        }
        if (foe.from) |from| x += (from.x - foe.x) * (1 - part(t, from.start, from.frames));
        return .{ x, lift };
    }

    pub fn landing(foe: Foe) usize {
        const last = foe.hits[foe.hits.len - 1];
        return last.at + @as(usize, @intFromFloat(2 * last.up / foe.fall));
    }

    pub fn draw(foe: Foe, c: Canvas, cast: kit.Cast, t: usize) !void {
        const at = foe.where(t);
        if (foe.dies and t >= foe.landing()) return foe.wreck(c, t - foe.landing(), at[0]);
        var hurt: ?usize = null;
        var flash = false;
        var lean: f64 = 0;
        for (foe.hits) |hit| if (kit.since(t, hit.at)) |age| {
            flash = flash or (age == 0 and !hit.quiet);
            const thrown = foe.heavy and hit.far > 9;
            const long: usize = if (thrown) 24 else 12;
            hurt = if (age < long or at[1] > 0) @min(2, age / 3) else null;
            const jolt: f64 = if (age < 4) 2 else 0;
            lean = if (thrown) reel(age) else jolt;
            if (thrown and age > 1) skid(c, foe.where(hit.at)[0] - 4, at[0] - 3, age);
        };
        if (foe.heavy) {
            const layer = try kit.fresh(cast);
            const blow = if (foe.strikes) |from| kit.since(t, from) else null;
            if (blow) |age| if (hurt == null) {
                lean = falls(age);
                if (age >= 9) heel_dust(c, at[0] - 14, age - 9, 2);
                if (age >= 9) kit.clods(c, .{ at[0] - 16, ground }, age - 9, 3, .{ .n = 5 });
            };
            if (foe.rears) |from| if (kit.since(t, from)) |age| if (hurt == null) {
                const u = @min(1, float(age) / 14);
                lean = 8 * u * u * (3 - 2 * u);
            };
            const comes = if (foe.from) |from| t < from.start + from.frames else false;
            try kit.banger(layer, cast, t, @round(at[0]), .{
                .flash = flash,
                .hurt = hurt,
                .walks = comes,
            });
            return warp(c, layer, .{ .lean = lean });
        }
        const walks = if (foe.from) |from| kit.since(t, from.start) != null and
            t < from.start + from.frames else false;
        const last = if (foe.hits.len > 0) foe.hits[foe.hits.len - 1] else Hit{ .at = 0 };
        if (last.up > 0 and t > last.at + 2) return tumble(c, cast, at, (t - last.at) / 3);
        if (foe.strikes) |from| if (kit.since(t, from)) |age| if (age < 12 and hurt == null) {
            const rig = try cast.env.rig("crab_jab", cast.crab_idle.spec);
            form_fx.shade(c, at[0], ground + 1, 7);
            const drawing = @min(age / 3, rig.frames.len - 1);
            return rig.put(cast.env.arena, c, drawing, @round(at[0]), ground, .{ .flip = true });
        };
        try kit.crab(c, cast, t, @round(at[0]), .{
            .hurt = hurt,
            .flash = flash,
            .lift = @round(at[1]),
            .walk = if (walks) t / 3 else null,
        });
    }

    fn wreck(_: Foe, c: Canvas, age: usize, x: f64) void {
        const shell = [_]Color{ .orange, .red, .wine };
        kit.puff(c, x - 5, ground - 3, 4, age, 13, 4);
        kit.puff(c, x + 6, ground - 2, 3, age, 11, 9);
        if (age < 7) kit.burst(c, .{ x, ground - 6 }, age, 5, 11, &.{
            .snow, .sand, .orange, .wine,
        });
        kit.clods(c, .{ x, ground - 7 }, age, 31, .{
            .n = 9,
            .up = 3.4,
            .out = 2.4,
            .colors = &shell,
        });
    }
};

// a heavy one thrown off his stance: back at once, a sway, slowly upright
fn reel(age: usize) f64 {
    if (age < 3) return 3 * float(age + 1);
    if (age < 9) return 8 + @sin(float(age)) * 0.8;
    const up = @min(1, float(age - 8) / 10);
    return 8 * (1 - up * up * (3 - 2 * up));
}

// its own blow: it rears up, falls forward on its claw, comes back
fn falls(age: usize) f64 {
    if (age < 7) return 7 * ease.out(.cubic, float(age + 1) / 7);
    if (age < 9) return if (age == 7) -2 else -10;
    if (age < 13) return -10;
    return -10 * (1 - @min(1, float(age - 12) / 8));
}

const Warp = struct {
    // px the top stands behind the feet
    lean: f64 = 0,
};

/// a body from its own layer, leant back
fn warp(c: Canvas, layer: Canvas, how: Warp) void {
    for (0..c.h) |row| for (0..c.w) |column| {
        const up = @max(0, ground - float(row));
        const x = float(column) - @round(how.lean * up / 20);
        const index = layer.index_at(x, float(row)) orelse continue;
        if (index != 0) c.px[row * c.w + column] = index;
    };
}

/// a crab turning over in the air, a quarter a step
fn tumble(c: Canvas, cast: kit.Cast, at: [2]f64, turns: usize) void {
    form_fx.shade(c, at[0], ground + 1, @max(3, 7 - at[1] * 0.1));
    const rig: Rig = cast.crab_hurt;
    const rows = rig.frames[1 % rig.frames.len];
    for (rows, 0..) |row, j| for (row, 0..) |index, i| {
        if (index == 0 or index == art.Grid.hole) continue;
        const dx = rig.spec.center - float(i);
        const dy = float(j) - (rig.spec.ground - 7);
        const p: [2]f64 = switch (turns % 4) {
            0 => .{ dx, dy },
            1 => .{ -dy, dx },
            2 => .{ -dx, -dy },
            else => .{ dy, -dx },
        };
        c.put_raw(@round(at[0]) + p[0], @round(ground - 7 - at[1]) + p[1], index);
    };
}

pub const Tongue = struct {
    long: f64,
    wide: f64,
    ramp: []const Color,
    white: f64 = 0.45,
    // the part of it, from its root on, that is gone
    eaten: f64 = 0,
    // degrees it curls by its tip
    curl: f64 = 0,
    // 0.35 blunt at its root, 1 a shard as pointed there as at its tip
    root: f64 = 0.35,
    // a piece of a crescent: hollow on one side, white along the other
    torn: bool = false,
};

/// a ramp's colour at a depth from the edge that shines
pub fn tone_at(ramp: []const Color, deep: f64, white: f64, light: f64) Color {
    // violet only reads as a broad band: it takes its room from the white
    const violet = ramp[1] == .purple;
    if (deep < (if (violet) white * 0.55 else white)) return ramp[3];
    return ramp[if (deep < (if (violet) light * 0.72 else light)) 2 else 1];
}

/// a flame or a shard: fat near its root, a point at both ends
pub fn tongue(c: Canvas, at: [2]f64, aim: f64, how: Tongue) void {
    const fattest = std.math.pow(f64, how.root / (how.root + 1), how.root) / (how.root + 1);
    var p = at;
    var d: f64 = 0;
    while (d <= how.long) : (d += 0.5) {
        const u = d / how.long;
        const angle = aim + how.curl * u;
        p = kit.polar(p, angle, 0.5);
        if (u < how.eaten) continue;
        const v = (u - how.eaten) / @max(0.05, 1 - how.eaten);
        const half = how.wide * 0.44 * std.math.pow(f64, v, how.root) * (1 - v) / fattest;
        if (half < 0.3) continue;
        var e = if (how.torn) -half * 0.7 else -half;
        while (e <= half) : (e += 0.5) {
            const lane = if (how.torn) (half - e) / (1.7 * half) else @abs(e) / half;
            const q = kit.polar(p, angle + 90, e);
            c.put(q[0], q[1], tone_at(how.ramp, lane, how.white, 0.74));
        }
    }
}

/// flat lumps of dust kicked back off a heel, low over the grass
pub fn heel_dust(c: Canvas, x: f64, age: usize, seed: usize) void {
    for (0..4) |k| {
        const roll = kit.noise(k + seed, 6);
        const life = 9 + 6 * roll;
        const u = float(age) / life;
        if (u >= 1) continue;
        const run = ease.out(.cubic, u);
        const px = x - (3 + 4 * float(k)) * run;
        const py = ground - (1 + 5 * roll) * run;
        const half = @round((1.4 + 1.8 * roll) * (1 - u * u));
        var d = -half;
        while (d <= half) : (d += 1) {
            c.put(px + d, py, if (d < 0) .peach else .sand);
            if (@abs(d) < half) c.put(px + d, py - 1, .peach);
            if (d > -half) c.put(px + d, py + 1, .rust);
        }
    }
}

/// skid marks and dust behind the feet that brake
pub fn skid(c: Canvas, x0: f64, x1: f64, age: usize) void {
    if (age > 26) return;
    var x = x0;
    while (x < x1) : (x += 1) {
        const worn = float(age) / 26 + (x1 - x) / (x1 - x0 + 1) * 0.3;
        if (kit.noise(@intFromFloat(x), 3) < worn * 0.9) continue;
        const color: Color = if (age < 10) .wine else .rust;
        c.put(x, ground + 1, color);
        if (@mod(x, 5) < 3) c.put(x, ground + 3, color);
    }
    heel_dust(c, x0 + 3, age, 3);
    heel_dust(c, (x0 + x1) / 2, age, 8);
}

/// the whole picture a px up or down
pub fn quake(c: Canvas, age: usize) void {
    if (age >= 6 or age % 2 == 1) return;
    std.mem.copyForwards(u8, c.px[0 .. c.px.len - c.w], c.px[c.w..]);
}
