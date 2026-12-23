//! the punch's heavy: him, the ram's arm on every pose, the fist of light round his fist

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const bout = @import("../fist/bout.zig");
const breath_glove = @import("breath_glove.zig");
const won_ram = @import("won_ram.zig");

const Color = kit.Color;
const float = kit.float;
const ground = kit.ground;
pub const frames = cyborg_ideas.frames;

/// the pose strip br_blow of breath.py in its order; `idle` is his own standing strip
pub const Stance = enum(u8) {
    wait,
    wait_on,
    cock,
    dive,
    sink,
    bury,
    wrench,
    reach,
    haul,
    haul_deep,
    full,
    press,
    lift,
    sky,
    sky_on,
    ram,
    recoil,
    settle,
    // he walks on with the lit fist at his hip
    carry,
    idle,

    fn is(stance: Stance, any: []const Stance) bool {
        return std.mem.indexOfScalar(Stance, any, stance) != null;
    }
};

const Joints = struct { elbow: [2]f64, fist: [2]f64 };

// from the shoulder
fn arm_of(stance: Stance) Joints {
    return switch (stance) {
        // low behind his hip, face and chest are free
        .wait, .wait_on => .{ .elbow = .{ -7, 0 }, .fist = .{ -12, 5 } },
        .cock => .{ .elbow = .{ -11, -4 }, .fist = .{ -15, 1 } },
        .carry => .{ .elbow = .{ -8, 0 }, .fist = .{ -13, 4 } },
        .dive => .{ .elbow = .{ -11, -2 }, .fist = .{ -14, 3 } },
        .sink => .{ .elbow = .{ 4, 3 }, .fist = .{ 12, 0 } },
        .bury => .{ .elbow = .{ 5, 2 }, .fist = .{ 14, -2 } },
        .wrench => .{ .elbow = .{ -7, 2 }, .fist = .{ 1, 0 } },
        .reach => .{ .elbow = .{ 5, -2 }, .fist = .{ 13, -3 } },
        .haul => .{ .elbow = .{ 4, -2 }, .fist = .{ 13, -4 } },
        .haul_deep => .{ .elbow = .{ 3, -3 }, .fist = .{ 12, -5 } },
        .full => .{ .elbow = .{ 1, -1 }, .fist = .{ 10, -1 } },
        .press => .{ .elbow = .{ 4, 1 }, .fist = .{ 12, 2 } },
        .lift => .{ .elbow = .{ -10, -2 }, .fist = .{ -8, 3 } },
        .sky, .sky_on => .{ .elbow = .{ -8, -7 }, .fist = .{ -10, -17 } },
        .ram => .{ .elbow = .{ 7, 1 }, .fist = .{ 17, 1 } },
        .recoil => .{ .elbow = .{ 2, -3 }, .fist = .{ 9, -7 } },
        .settle => .{ .elbow = .{ 0, 4 }, .fist = .{ 6, 5 } },
        .idle => .{ .elbow = .{ -1, 5 }, .fist = .{ 4, 7 } },
    };
}

pub const Step = struct {
    stance: Stance,
    hold: usize,
    go: f64 = 0,
    curve: ?ease.Curve = null,
    // the fist of light: 0 none, 1 to 5 the ram's five stages
    light: usize = 0,
    // how far the plates of the sleeve stand open
    open: f64 = 0,
    // the sleeve run up to the knuckles
    slid: f64 = 0,
    palm: bool = false,
    // breaths in the sleeve, a lit ring each
    held: usize = 0,
    // a foe's blow lands on him
    struck: bool = false,
    // the whole ram, `hold` frames of it from its frame `lead` on
    ram: ?bout.Blow = null,
    lead: usize = 0,
};

pub const Moment = struct { step: Step, before: Step, x: f64, age: usize, ram: ?usize = null };

/// the frame a ram lets go that never does
pub const never = 200;

/// a ram in a clock of its own: its frame 0 is the scene's `at` less `lead`
pub const Ram = struct {
    at: usize,
    lead: usize,
    scene: bout.Scene,

    pub fn clock(ram: Ram, t: usize) ?usize {
        return if (t < ram.at) null else t - ram.at + ram.lead;
    }

    /// struck before he let go: no hit of it ever comes
    pub fn is_broken(ram: Ram) bool {
        return ram.scene.blows[0].drive == never;
    }

    /// the scene's frame of a frame of the ram
    pub fn frame(ram: Ram, own: usize) usize {
        return own + ram.at - ram.lead;
    }
};

pub const Him = struct {
    cast: kit.Cast,
    moments: [frames]Moment,
    ramp: []const Color,
    rams: [2]?Ram = .{ null, null },

    pub fn init(cast: kit.Cast, start: f64, ramp: []const Color, steps: []const Step) Him {
        var out: Him = .{ .cast = cast, .moments = undefined, .ramp = ramp };
        var count: usize = 0;
        const still: Step = .{ .stance = .idle, .hold = 1 };
        var before = still;
        var x = start;
        var t: usize = 0;
        for (steps) |*step| {
            if (step.ram != null) {
                const scene: bout.Scene = .init(cast, x, (&step.ram.?)[0..1]);
                out.rams[count] = .{ .at = t, .lead = step.lead, .scene = scene };
                for (0..step.hold) |age| {
                    if (t >= frames) return out;
                    x = scene.moments[age + step.lead].x;
                    out.moments[t] = .{
                        .step = step.*,
                        .before = before,
                        .x = x,
                        .age = age,
                        .ram = count,
                    };
                    t += 1;
                }
                count += 1;
                before = if (out.rams[count - 1].?.is_broken()) .{
                    .stance = .sky,
                    .hold = 1,
                    .light = step.ram.?.stage,
                } else still;
                continue;
            }
            for (0..step.hold) |age| {
                if (t >= frames) return out;
                const u = float(age + 1) / float(step.hold);
                const way = if (step.curve) |curve| ease.out(curve, u) else u;
                out.moments[t] = .{
                    .step = step.*,
                    .before = before,
                    .x = x + step.go * way,
                    .age = age,
                };
                t += 1;
            }
            x += step.go;
            before = step.*;
        }
        while (t < frames) : (t += 1) {
            out.moments[t] = .{ .step = still, .before = before, .x = x, .age = 9 };
        }
        return out;
    }

    /// the nth ram walks as far as it must, so that its first hit lands in a foe at `x`
    pub fn meet(him: *Him, steps: []Step, nth: usize, x: f64) void {
        const start = him.moments[0].x - steps[0].go;
        var seen: usize = 0;
        for (steps, 0..) |*step, i| if (step.ram) |*blow| {
            if (seen == nth) {
                const loads = step.lead == 0;
                him.* = .init(him.cast, start, him.ramp, steps);
                const short = x - won_ram.inside - him.rams[nth].?.scene.fist(blow.hits[0])[0];
                // one that is loaded already is carried there by the step before it
                if (loads) blow.walk += short else steps[i - 1].go += short;
                him.* = .init(him.cast, start, him.ramp, steps);
                return;
            }
            seen += 1;
        };
        unreachable;
    }

    /// the frame of the nth ram's hit
    pub fn struck_at(him: Him, nth: usize, hit: usize) usize {
        const ram = him.rams[nth].?;
        return ram.frame(ram.scene.blows[0].hits[hit]);
    }

    pub fn pose(him: Him, t: usize) kit.Pose {
        const now = him.moments[t];
        if (now.ram) |n| return him.rams[n].?.scene.pose(him.rams[n].?.clock(t).?);
        if (now.step.stance == .carry) return .{
            .move = "bare_br_walk",
            .frame = @intFromFloat(@mod(@floor(@abs(now.x) / 2), 8)),
            .x = @round(now.x),
            .key = 0,
            .age = now.age,
        };
        const stands = now.step.stance == .idle;
        const loads = now.step.stance == .sky or now.step.stance == .sky_on;
        if (loads) return .{
            .move = "bare_br_walk",
            .frame = @intCast(now.age / 2 + @as(usize, if (now.step.stance == .sky) 0 else 4)),
            .x = @round(now.x),
            .key = 0,
            .age = now.age,
        };
        return .{
            .move = if (stands) "bare_idle" else "bare_br_blow",
            .frame = if (stands) @intCast(t / 12 % 2) else @backingInt(now.step.stance),
            .x = @round(now.x),
            .key = 0,
            .age = now.age,
        };
    }

    fn joints(him: Him, t: usize) Joints {
        const now = him.moments[t];
        if (now.ram) |n| {
            const own = him.rams[n].?.scene.joints(him.rams[n].?.clock(t).?);
            return .{ .elbow = own.elbow, .fist = own.fist };
        }
        const shoulder = him.cast.mark("paul", him.pose(t));
        const to = arm_of(now.step.stance);
        const from = arm_of(now.before.stance);
        const slow: f64 = switch (now.step.stance) {
            .sink, .bury, .ram, .press, .dive, .reach => 1,
            .lift, .wrench, .full => 3,
            .wait, .wait_on, .cock, .haul, .haul_deep, .recoil, .settle => 5,
            .carry, .sky, .sky_on, .idle => 5,
        };
        const u = ease.out(.cubic, @min(1, float(now.age + 1) / slow));
        const fist = add(shoulder, kit.mix(from.fist, to.fist, u));
        return .{
            .elbow = add(shoulder, kit.mix(from.elbow, to.elbow, u)),
            .fist = .{ fist[0], @min(fist[1], ground - 4) },
        };
    }

    /// the frame he takes a stance for the nth time, from 0
    pub fn when(him: Him, stance: Stance, nth: usize) usize {
        var seen: usize = 0;
        for (him.moments, 0..) |now, t| {
            if (now.step.stance != stance or now.age != 0) continue;
            if (seen == nth) return t;
            seen += 1;
        }
        unreachable;
    }

    pub fn hand(him: Him, t: usize) [2]f64 {
        return him.joints(t).fist;
    }

    pub fn elbow(him: Him, t: usize) [2]f64 {
        return him.joints(t).elbow;
    }

    pub fn body(him: Him, c: Canvas, t: usize) void {
        const pose_now = him.pose(t);
        const now = him.moments[t];
        const rig = him.cast.rig(pose_now.move);
        const fast = now.step.stance.is(&.{ .dive, .sink });
        if (fast) for (1..3) |back| {
            const old = him.moments[t -| back * 2].x;
            if (old > now.x - 3) continue;
            const tone = him.ramp[2 - back];
            const x = @round(old);
            form_fx.ghost(c, rig, pose_now.frame, x, ground, tone, 0.7 - 0.2 * float(back));
        };
        form_fx.shade(c, pose_now.x, ground + 1, 7);
        form_fx.body(c, rig, pose_now.frame, pose_now.x, ground, null);
        if (now.step.struck and now.age < 2) for (rig.frames[pose_now.frame], 0..) |row, j| {
            for (row, 0..) |index, i| {
                if (index == 0 or index >= 16 or index == @backingInt(Color.ink)) continue;
                const left = @round(pose_now.x - rig.spec.center);
                c.put(left + float(i), @round(ground - rig.spec.ground) + float(j), .snow);
            }
        };
    }

    /// the arm hangs behind him: he waits, winds up or carries the light
    pub fn hides_arm(him: Him, t: usize) bool {
        const stance = him.moments[t].step.stance;
        return stance.is(&.{ .wait, .wait_on, .cock, .dive, .lift, .carry });
    }

    pub fn arm(him: Him, c: Canvas, t: usize) !void {
        const now = him.moments[t];
        const step = now.step;
        const joint = him.joints(t);
        const shoulder = him.cast.mark("paul", him.pose(t));
        const layer = try kit.fresh(him.cast);
        const steel: []const Color = &.{ .sand, .rust };
        // the light of the fist runs down the sleeve
        const lit = breath_glove.ramps[@max(1, step.light) - 1];
        const shell: []const Color = if (step.light == 0) &.{ .peach, .pink, .purple } else &.{
            lit[3], lit[2], lit[1],
        };
        kit.bar(layer, shoulder, joint.elbow, 3, 3, steel);
        kit.bar(layer, joint.elbow, joint.fist, 3, 3, steel);
        const dx = joint.fist[0] - joint.elbow[0];
        const dy = joint.fist[1] - joint.elbow[1];
        const long = @max(1, std.math.hypot(dx, dy));
        const along = [2]f64{ dx / long, dy / long };
        const over = [2]f64{ along[1], -along[0] };
        const home = kit.mix(joint.elbow, joint.fist, step.slid * 0.4);
        const front = kit.mix(joint.elbow, joint.fist, 0.62 + step.slid * 0.2);
        const settled = @min(1, float(now.age + 1) / 3);
        const open = now.before.open + (step.open - now.before.open) * settled;
        const wide = 5;
        if (open > 0) for ([_]f64{ -1, 1 }) |side| {
            const hinge = add(front, scale(over, side * 3));
            const tip = add(add(hinge, scale(along, -5)), scale(over, side * 4 * open));
            kit.bar(layer, hinge, tip, 2, 2, shell[0..2]);
        };
        kit.bar(layer, home, front, wide, wide + 1, shell);
        kit.lay(c, layer, .ink, 63);
        for (0..step.held) |ring| {
            const at = add(front, scale(along, -1.5 - 2 * float(ring)));
            kit.bar(c, at, at, wide, wide, &.{ .snow, him.ramp[2], him.ramp[1] });
        }
        if (step.palm) return open_hand(c, joint.fist);
        const heel = add(joint.fist, scale(along, -2.4));
        kit.bar(layer, heel, add(joint.fist, scale(along, 3)), 6, 5.4, &.{
            .snow, .sky, .purple,
        });
        kit.lay(c, layer, .ink, 63);
        for ([_]f64{ -1.2, 1.4 }) |lane| {
            const p = add(add(joint.fist, scale(along, 3)), scale(over, lane));
            c.put(p[0], p[1], .ink);
            const q = add(p, scale(along, -1));
            c.put(q[0], q[1], .purple);
        }
    }

    /// his head once more over sleeve and light: he looks at what he strikes
    pub fn head(him: Him, c: Canvas, t: usize) void {
        if (!him.moments[t].step.stance.is(&.{ .sink, .bury, .press, .reach })) return;
        const pose_now = him.pose(t);
        const rig = him.cast.rig(pose_now.move);
        const neck = him.cast.mark("neck", pose_now)[1];
        const left = @round(pose_now.x - rig.spec.center);
        const top = @round(ground - rig.spec.ground);
        for (rig.frames[pose_now.frame], 0..) |row, j| for (row, 0..) |index, i| {
            if (index == 0 or index >= 16 or top + float(j) > neck) continue;
            c.put_raw(left + float(i), top + float(j), index);
        };
    }

    /// the way of the fist from behind his hip into the foe, eaten from its start
    pub fn sweep(him: Him, c: Canvas, t: usize) !void {
        const now = him.moments[t];
        if (now.age > 2 or !now.step.stance.is(&.{ .sink, .press })) return;
        const from = him.hand(t - now.age - 1);
        const to = him.hand(t);
        const layer = try kit.fresh(him.cast);
        const ramp = if (now.step.light > 0) breath_glove.ramps[now.step.light - 1] else &bout.pale;
        const eaten = 0.35 * float(now.age);
        const root = [2]f64{ to[0] - 2, to[1] };
        const tail = kit.mix(from, root, eaten);
        const under = [2]f64{ (tail[0] + root[0]) / 2, @min(ground - 1, @max(from[1], to[1]) + 5) };
        var u: f64 = 0;
        while (u <= 1) : (u += 0.02) {
            const p = kit.bend(tail, under, root, u);
            const wide = 0.8 + 6 * u * (1 - 0.25 * float(now.age));
            var e: f64 = 0;
            while (e < wide) : (e += 0.5) {
                layer.put(p[0], p[1] - wide / 2 + e, bout.tone_at(ramp, 1 - e / wide, 0.25, 0.6));
            }
        }
        kit.lay(c, layer, ramp[0], ground + 2);
    }

    /// the fist of light over his metal one, a finger's width a stage
    pub fn glove(him: Him, c: Canvas, t: usize) void {
        const now = him.moments[t];
        const joint = him.joints(t);
        // behind his hip it lies level, whatever the elbow does
        const aim = if (him.hides_arm(t)) 180 else std.math.radiansToDegrees(std.math.atan2(
            joint.fist[1] - joint.elbow[1],
            joint.fist[0] - joint.elbow[0],
        ));
        const stage = now.step.light;
        if (stage == 0) {
            // spent: it tears off
            if (now.before.light == 0 or now.age > 2) return;
            return breath_glove.draw(c, joint.fist, .{
                .stage = now.before.light,
                .aim = aim,
                .torn = 0.25 * float(now.age + 1),
            });
        }
        const fresh = now.before.light != stage and now.age < 4;
        breath_glove.draw(c, joint.fist, .{
            .stage = stage,
            .aim = aim,
            .solid = if (fresh and now.age == 0) .snow else null,
            .edge = if (now.step.stance.is(&.{ .dive, .sink, .bury, .press })) .ink else null,
        });
        // the caps of its knuckles fly off, the hand stays
        if (fresh and now.age > 0) breath_glove.draw(c, joint.fist, .{
            .stage = stage,
            .aim = aim,
            .shell = 2 * float(now.age),
        });
    }
};

pub fn add(a: [2]f64, b: [2]f64) [2]f64 {
    return .{ a[0] + b[0], a[1] + b[1] };
}

pub fn scale(a: [2]f64, by: f64) [2]f64 {
    return .{ a[0] * by, a[1] * by };
}

// his metal hand open against a chest: four fingers spread, the thumb below
const spread = [_][]const u8{
    ".....kkk",
    "...kkWWk",
    ".kkWWkkk",
    "kWWWWWWk",
    "kyWWkkkk",
    "kyWWWWWk",
    "kpyykkkk",
    ".kpyyyyk",
    "..kppkkk",
    "...kyyk.",
    "....kk..",
};

fn open_hand(c: Canvas, at: [2]f64) void {
    for (spread, 0..) |row, j| for (row, 0..) |letter, i| {
        const color: Color = switch (letter) {
            'W' => .snow,
            'y' => .sky,
            'p' => .purple,
            'k' => .ink,
            else => continue,
        };
        c.put(@round(at[0]) - 3 + float(i), @round(at[1]) - 6 + float(j), color);
    };
}
