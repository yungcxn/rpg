//! the vampire's Bloodslash light as drawn: the one sword before him, its slashes, its smears

// it swings round a pivot before his chest, as if an arm held it; ages and `k` in ticks

const std = @import("std");
const palette = @import("palette");
const vampire_ink = @import("ink.zig");
const blades = @import("blades.zig");
const trig = @import("trig.zig");

const float = vampire_ink.float;
const noise = vampire_ink.noise;
const pi = std.math.pi;

/// right (left is the pen's mirror), toward the viewer, away
pub const Side = enum { side, down, up };

/// a level's sword: the blade's px, px the hilt stands off the pivot, px further it lunges
const Arm = struct { length: f64, out: f64, lunge: f64 };
const arms = [3]Arm{
    .{ .length = 18, .out = 4, .lunge = 4 },
    .{ .length = 25, .out = 5, .lunge = 5 },
    .{ .length = 33, .out = 6, .lunge = 6 },
};

/// px the pivot stands before his middle and over his ground
const ahead = 7;
const chest = 13;
// seen from before or behind him the ground runs away from the viewer
const lean = 0.8;

fn round(comptime v: f64) i32 {
    return @intFromFloat(@round(v));
}

/// px before his middle a level's sword cuts, what the drawn tip reaches
pub const reaches = blk: {
    var out: [3]std.EnumArray(Side, i32) = undefined;
    for (&out, arms) |*reach, arm| {
        const tip = arm.out + arm.lunge + arm.length;
        reach.* = .init(.{
            .side = round(ahead + tip),
            .down = round(ahead + tip * lean),
            .up = round(ahead + tip * lean),
        });
    }
    break :blk out;
};
/// px across his way it sweeps: the ground beside it seen from the side, else the drawn arc
pub const widths = blk: {
    var out: [3]std.EnumArray(Side, i32) = undefined;
    for (&out, arms) |*width, arm| {
        const tip = arm.out + arm.lunge + arm.length;
        width.* = .init(.{
            .side = round(14 + tip * 0.6),
            .down = round(tip * 1.6),
            .up = round(tip * 1.6),
        });
    }
    break :blk out;
};

fn blade(level: u2) blades.Blade {
    var out = blades.blade_of(level);
    out.length = arms[level - 1].length;
    return out;
}

/// where the sword is: its angle off his way (down or to his left grows), px its hilt stands off
/// the pivot, how flat the ellipse it swings on is and how far that is rolled
pub const Pose = struct {
    a: f64 = 0,
    r: f64 = 0,
    flat: f64 = 1,
    roll: f64 = 0,

    fn to(from: Pose, next: Pose, u: f64) Pose {
        return .{
            .a = vampire_ink.lerp(from.a, next.a, u),
            .r = vampire_ink.lerp(from.r, next.r, u),
            .flat = vampire_ink.lerp(from.flat, next.flat, u),
            .roll = vampire_ink.lerp(from.roll, next.roll, u),
        };
    }

    /// the same pose with its whole turns taken off
    pub fn unwound(pose: Pose) Pose {
        var out = pose;
        out.a -= std.math.tau * @round(pose.a / std.math.tau);
        return out;
    }
};

/// one swing from pose to pose, furthest out halfway by `lunge` px
pub const Stroke = struct {
    from: Pose,
    to: Pose,
    lunge: f64 = 0,

    /// `share` of its way done
    pub fn at(stroke: Stroke, share: f64) Pose {
        var out = stroke.from.to(stroke.to, share);
        out.r += stroke.lunge * trig.sin(std.math.clamp(share, 0, 1) * pi);
        return out;
    }
};

/// the swings a string runs through, the storm's last cut
pub const Swing = enum { first, second, third, last };
pub const Time = struct { windup: f64, active: f64 };

const high = -1.9;
const low = 1.2;

/// the cut of a swing: it falls; it rises back on a steep slant; it wheels round once over his
/// head and comes down into the ground; from far behind him down through all of it
pub fn cut(swing: Swing, level: u2) Stroke {
    const arm = arms[level - 1];
    return switch (swing) {
        .first => .{
            .from = .{ .a = high, .r = arm.out, .flat = 0.85, .roll = 0.15 },
            .to = .{ .a = low, .r = arm.out, .flat = 0.85, .roll = 0.15 },
            .lunge = arm.lunge,
        },
        .second => .{
            .from = .{ .a = 1.5, .r = arm.out, .flat = 0.5, .roll = -0.5 },
            .to = .{ .a = -2, .r = arm.out, .flat = 0.5, .roll = -0.5 },
            .lunge = arm.lunge,
        },
        .third => .{
            .from = .{ .a = high + std.math.tau, .r = arm.out },
            .to = .{ .a = ground_angle + std.math.tau, .r = arm.out + arm.lunge },
        },
        .last => .{
            .from = .{ .a = -2.5, .r = arm.out },
            .to = .{ .a = 1.5, .r = arm.out },
            .lunge = arm.lunge,
        },
    };
}

// where the third ends: its tip in the ground before him
const ground_angle = 0.42;

/// the sword as it comes out of his hand's air
pub const drawn: Pose = .{ .a = -0.9, .r = -6 };

/// a cut's share done `u` of its ticks in: slow, all at once, slow
pub fn swept(u: f64) f64 {
    const v = std.math.clamp(u, 0, 1);
    return v * v * v * (v * (v * 6 - 15) + 10);
}

/// `k` ticks into a swing begun at `from`
pub fn swung(swing: Swing, level: u2, time: Time, k: f64, from: Pose) Pose {
    const stroke = cut(swing, level);
    if (k < time.windup) return raised(swing, level, from).at(raise(k / time.windup));
    const u = (k - time.windup) / time.active;
    var out = stroke.at(swept(u));
    // spent it hangs a little past its end
    if (u > 1 and swing != .third) out.r -= @min(4, (u - 1) * 2);
    return out;
}

/// the way it is drawn up to a cut: the third's is a whole turn
pub fn raised(swing: Swing, level: u2, from: Pose) Stroke {
    return .{ .from = from, .to = cut(swing, level).from };
}

pub const raise = vampire_ink.ease_in_out;

// the storm

/// ticks from stroke `n` of the storm to the next: faster the longer it goes on
pub fn gap(level: u2, n: usize) u8 {
    const quickest: usize = if (level == 3) 4 else 5;
    return @intCast(@max(quickest, 8 -| n / 2));
}

// where stroke `n` ends: low and high in turn, never twice the same, on a new slant each time
fn stormed(level: u2, n: usize) Pose {
    const far = noise(n, 3);
    return .{
        .a = if (n % 2 == 0) 0.9 + 0.7 * far else -1.2 - 0.8 * far,
        .r = arms[level - 1].out + (noise(n, 5) - 0.7) * 5,
        .flat = 0.35 + 0.6 * noise(n, 7),
        .roll = (noise(n, 9) - 0.5) * 1.5,
    };
}

/// the storm at stroke `n`, `k` ticks into it, begun at `from`: one stroke runs into the next
pub const Storm = struct {
    level: u2,
    n: usize,
    k: f64,
    from: Pose,

    pub fn stroke(storm: Storm, n: usize) Stroke {
        return .{
            .from = if (n == 0) storm.from else stormed(storm.level, n - 1),
            .to = stormed(storm.level, n),
            .lunge = arms[storm.level - 1].lunge,
        };
    }

    /// the share of the stroke under way that is done
    pub fn share(storm: Storm) f64 {
        return raise(storm.k / float(gap(storm.level, storm.n)));
    }

    pub fn pose(storm: Storm) Pose {
        return storm.stroke(storm.n).at(storm.share());
    }

    /// ticks since stroke `n` ended
    fn since(storm: Storm, n: usize) f64 {
        var out = storm.k;
        for (n + 1..storm.n) |past| out += float(gap(storm.level, past));
        return out;
    }
};

// what is drawn

/// how the blade smears, on trial (the user 2026-12-22: "it should have smearing"): a wave of wet
/// blood that tears and drips; a dry brush, every bristle its own stroke; a wound in the air, black
/// inside, that closes
const Smear = enum { wet, brush, wound };
const smears: Smear = @field(Smear, @import("trial.zig").smear);

/// ticks a cut's smear stays after it
const linger = 14;
const storm_linger = 9;
const storm_hung = 3;

/// a smear's stroke between two shares of it, `old` 0 fresh to 1 gone, `heft` its share of the
/// blade's length
const Smeared = struct { stroke: Stroke, tail: f64, head: f64, old: f64 = 0, heft: f64 = 1 };

// one line of a smear from its rim in, along the blade as it stood there
const Rib = struct {
    from: [2]f64,
    way: [2]f64,
    rim: f64,
    // 0 at the smear's tail, 1 at its head
    along: f64,
    // px of the rim to it, counted from the stroke's start: what stays put as the smear ages
    run: f64,

    fn put(rib: Rib, pen: anytype, d: f64, fall: f64, color: palette.Color) void {
        pen.put(rib.from[0] + rib.way[0] * d, rib.from[1] + rib.way[1] * d + fall, color);
    }
};

/// a level's sword as seen from one side, his ground at `feet`
pub const Stage = struct {
    side: Side,
    level: u2,
    feet: [2]f64,

    fn pivot(stage: Stage) [2]f64 {
        const x, const y = stage.feet;
        return switch (stage.side) {
            .side => .{ x + ahead, y - chest },
            .down => .{ x, y + ahead - chest },
            .up => .{ x, y - ahead - chest },
        };
    }

    // a px along the blade at `pose` as px on the screen
    fn way_of(stage: Stage, pose: Pose) [2]f64 {
        const turn: f64 = switch (stage.side) {
            .side => 0,
            .down => pi / 2.0,
            .up => -pi / 2.0,
        };
        const deep: f64 = if (stage.side == .side) 1 else lean;
        const x = trig.cos(pose.a);
        const y = trig.sin(pose.a) * pose.flat;
        const c = trig.cos(pose.roll + turn);
        const s = trig.sin(pose.roll + turn);
        return .{ x * c - y * s, (x * s + y * c) * deep };
    }

    /// `d` px off the pivot along the sword at `pose`
    pub fn point(stage: Stage, pose: Pose, d: f64) [2]f64 {
        const from = stage.pivot();
        const way = stage.way_of(pose);
        return .{ from[0] + way[0] * d, from[1] + way[1] * d };
    }

    pub fn hilt(stage: Stage, pose: Pose) [2]f64 {
        return stage.point(pose, pose.r);
    }

    pub fn middle(stage: Stage, pose: Pose) [2]f64 {
        return stage.point(pose, pose.r + arms[stage.level - 1].length / 2);
    }

    pub fn tip(stage: Stage, pose: Pose) [2]f64 {
        return stage.point(pose, pose.r + arms[stage.level - 1].length);
    }

    pub fn angle(stage: Stage, pose: Pose) f64 {
        const way = stage.way_of(pose);
        return trig.atan2(way[1], way[0]);
    }

    /// the sword where it is, as long as it looks from there, bent back by the angle it turned in
    /// the last tick; `keep` thins it
    pub fn sword(stage: Stage, pen: anytype, pose: Pose, turned: f64, t: usize, keep: f64) void {
        const way = stage.way_of(pose);
        var look = blade(stage.level);
        look.length *= trig.hypot(way[0], way[1]);
        look.curve += std.math.clamp(turned * bend, -bend_most, bend_most);
        blades.sword(pen, stage.hilt(pose), stage.angle(pose), look, t, keep);
    }

    fn smear(stage: Stage, pen: anytype, of: Smeared) void {
        const arm = arms[stage.level - 1];
        const span = @abs(of.stroke.to.a - of.stroke.from.a);
        const most = arm.out + arm.lunge + arm.length;
        const steps: usize = @intFromFloat(@ceil(span * (of.head - of.tail) * most / 0.7));
        if (steps < 3) return;
        for (0..steps + 1) |s| {
            const along = float(s) / float(steps);
            const share = of.tail + (of.head - of.tail) * along;
            const pose = of.stroke.at(share);
            const rib: Rib = .{
                .from = stage.pivot(),
                .way = stage.way_of(pose),
                .rim = pose.r + arm.length,
                .along = along,
                .run = share * span * most,
            };
            const deep = arm.length * of.heft;
            switch (smears) {
                .wet => wet_rib(pen, rib, deep, of.old),
                .brush => brush_rib(pen, rib, deep, of.old),
                .wound => wound_rib(pen, rib, deep, of.old),
            }
        }
        if (smears == .wet and of.heft == 1) stage.drips(pen, of);
    }

    /// `after` ticks since the cut of `swing` began: its smear grows with it, then goes from its
    /// tail on
    pub fn cut_smear(stage: Stage, pen: anytype, swing: Swing, time: Time, after: f64) void {
        const stroke = cut(swing, stage.level);
        if (after <= time.active) return stage.smear(pen, .{
            .stroke = stroke,
            .tail = 0,
            .head = swept(after / time.active),
        });
        const old = (after - time.active) / linger;
        if (old >= 1) return;
        const gone = switch (smears) {
            .wet => old * old,
            .brush => old * 0.6,
            .wound => old * 0.3,
        };
        stage.smear(pen, .{ .stroke = stroke, .tail = gone, .head = 1, .old = old });
    }

    /// the third's turn over his head before it falls: a thin ring behind the blade
    pub fn wheel_smear(stage: Stage, pen: anytype, from: Pose, time: Time, k: f64) void {
        const head = raise(k / time.windup);
        stage.smear(pen, .{
            .stroke = raised(.third, stage.level, from),
            .tail = @max(0, head - 0.45),
            .head = head,
            .heft = 0.4,
        });
    }

    /// the storm's strokes: the one under way and the last few, still in the air; between them
    /// cuts too fast for the blade to be seen, drops flung off every end
    pub fn storm_smears(stage: Stage, pen: anytype, storm: Storm) void {
        var back: usize = @min(storm.n, storm_hung);
        while (back > 0) : (back -= 1) {
            const n = storm.n - back;
            const age = storm.since(n);
            const old = age / storm_linger;
            if (old < 1) stage.smear(pen, .{
                .stroke = storm.stroke(n),
                .tail = old * 0.7,
                .head = 1,
                .old = old,
                .heft = 0.75,
            });
            stage.flash(pen, n, age);
            stage.flung(pen, storm.stroke(n), n, age);
        }
        const head = storm.share();
        stage.smear(pen, .{
            .stroke = storm.stroke(storm.n),
            .tail = 0,
            .head = head,
            .heft = 0.75,
        });
    }

    // blood that runs off a wet smear's rim as it hangs, falling once its thread tears
    fn drips(stage: Stage, pen: anytype, of: Smeared) void {
        if (of.old <= 0.1) return;
        const ticks = of.old * linger;
        for (0..drip_count) |k| {
            const share = (float(k) + noise(k, 41)) / drip_count;
            if (share < of.tail) continue;
            const pose = of.stroke.at(share);
            const from = stage.point(pose, pose.r + arms[stage.level - 1].length - 1);
            const fall = ticks * ticks * (0.05 + 0.07 * noise(k, 43));
            const thread = @min(fall, 4);
            var d: f64 = 0;
            while (d <= thread) : (d += 1) {
                pen.put(from[0], from[1] + fall - d, if (d == 0) .red else .wine);
            }
        }
    }

    // a cut out where the foes stand, each turned well away from the last, thickest in its middle
    fn flash(stage: Stage, pen: anytype, n: usize, age: f64) void {
        if (age >= flash_ticks) return;
        const arm = arms[stage.level - 1];
        const out = (arm.out + arm.length) * (0.62 + 0.25 * noise(n, 23));
        const at = stage.point(.{ .a = (noise(n, 29) - 0.5) * 0.8 }, out);
        const turn = float(n % 16) * 2.4 + noise(n, 31) * 0.5;
        const way = [2]f64{ trig.cos(turn), trig.sin(turn) };
        const half = arm.length * (0.45 + 0.2 * noise(n, 37));
        const old = age / flash_ticks;
        const color = blades.banded(age, &.{ 2, 4 }, &.{ .snow, .pink, .red });
        var d = -half;
        while (d <= half) : (d += 0.7) {
            if ((d + half) / (2 * half) < old - 0.3) continue;
            const x = at[0] + way[0] * d;
            const y = at[1] + way[1] * d;
            pen.put(x, y, color);
            if (@abs(d) > half * 0.6 or age >= 4) continue;
            pen.put(x - way[1], y + way[0], if (age < 2) .snow else .red);
        }
    }

    /// drops flung on off a stroke's end, `age` ticks after it
    pub fn flung(stage: Stage, pen: anytype, stroke: Stroke, seed: usize, age: f64) void {
        if (age < 0 or age >= flung_ticks) return;
        const end = stage.tip(stroke.at(1));
        const before = stage.tip(stroke.at(0.85));
        const way = trig.atan2(end[1] - before[1], end[0] - before[0]);
        for (0..flung_count) |k| {
            const a = way + (noise(seed, k + 11) - 0.5) * 0.9;
            const d = age * (0.9 + 1.3 * noise(seed, k + 17));
            const x = end[0] + trig.cos(a) * d;
            const y = end[1] + trig.sin(a) * d + 0.05 * age * age;
            pen.put(x, y, if (age < flung_ticks / 2) .red else .wine);
            if (k % 2 == 0 and age < 6) pen.put(x - trig.cos(a), y - trig.sin(a), .pink);
        }
    }

    /// the third in the ground: a crack of blood running on before the tip, a crown thrown up
    pub fn struck_ground(stage: Stage, pen: anytype, age: f64) void {
        if (age < 0 or age >= crack_ticks) return;
        const tip_at = stage.tip(cut(.third, stage.level).at(1));
        const old = age / crack_ticks;
        const wide = (5 + 3 * float(stage.level)) * vampire_ink.ease_out(age / 5);
        const steps: usize = @intFromFloat(wide * 4);
        for (0..steps) |s| {
            const a = float(s) / float(steps) * std.math.tau;
            if (noise(s / 3, 51) < old) continue;
            const jag = 0.75 + 0.35 * noise(s / 3, 53);
            const color = blades.banded(old, &.{ 0.25, 0.6 }, &.{ .pink, .red, .wine });
            const out = [2]f64{ trig.cos(a) * wide * jag, trig.sin(a) * wide * jag * 0.35 };
            pen.put(tip_at[0] + out[0], tip_at[1] + out[1], color);
        }
        const frames: usize = @intFromFloat(age / 2);
        const count = 4 + 3 * @as(usize, stage.level);
        const x, const y = tip_at;
        vampire_ink.spray(pen, x, y, y + 1, frames, 61, count, -pi / 2.0, 2.2);
    }
};

const bend = 5;
const bend_most = 2.6;
const drip_count = 9;
const flash_ticks = 7;
const flung_ticks = 12;
const flung_count = 5;
const crack_ticks = 22;

// blood's color once a smear is `old`, `steps`: the ages where it first dulls, where its lit rim
// goes red, where its red goes wine
fn dried(fresh: palette.Color, old: f64, steps: [3]f64) palette.Color {
    if (old < steps[0]) return fresh;
    if (fresh == .snow) return if (old < steps[1]) .pink else .red;
    if (fresh == .pink) return .red;
    return if (old < steps[2]) fresh else .wine;
}

// a: broad at its head, a lit rim, a wet gloss inside, its inner edge torn into strands; old it
// goes red to wine and comes apart in holes
fn wet_rib(pen: anytype, rib: Rib, deep: f64, old: f64) void {
    const strand: usize = @intFromFloat(rib.run / 3);
    const torn = noise(strand, 3);
    const body = deep * (0.08 + 0.72 * rib.along) * (1 - 0.4 * old);
    const whole = body * (if (torn > 0.7) @as(f64, 1.25) else 0.75 + 0.35 * torn);
    var in: f64 = 0;
    while (in <= whole) : (in += 0.7) {
        const across = in / @max(whole, 1);
        const hole = noise(strand, @as(usize, @intFromFloat(in / 2.5)) + 7);
        if (hole < (old - 0.25) * 1.5) continue;
        const lit = in < 1.7 and rib.along > 0.25;
        const gloss = rib.along > 0.55 and @abs(across - 0.42) < 0.07;
        const inner = blades.banded(across, &.{ 0.26, 0.74 }, &.{ .pink, .red, .wine });
        const fresh: palette.Color = if (gloss) .pink else inner;
        const color = dried(if (lit) .snow else fresh, old, .{ 0.12, 0.45, 0.55 });
        rib.put(pen, rib.rim - in, old * old * 5 * torn, color);
    }
}

// b: bristles a px or two wide, each starting, breaking off and drying up by itself
fn brush_rib(pen: anytype, rib: Rib, deep: f64, old: f64) void {
    var in: f64 = 0;
    while (in <= deep * 0.95) : (in += 0.7) {
        const hair: usize = @intFromFloat(in / 1.4);
        const own = noise(hair, 11);
        const starts = 0.1 + 0.55 * own + 0.25 * in / deep;
        if (rib.along < starts) continue;
        const dab: usize = @intFromFloat((rib.run + own * 20) / 7);
        const dry = (1 - rib.along) * 0.55 + old * 0.8 * (0.6 + own);
        if (noise(hair, dab + 13) < dry) continue;
        const tone = noise(hair, 17);
        const own_tone = blades.banded(tone, &.{ 0.3, 0.72 }, &.{ .pink, .red, .wine });
        const color = dried(if (hair == 0) .snow else own_tone, old, .{ 0.25, 0.7, 0.6 });
        rib.put(pen, rib.rim - in, 0, color);
    }
}

// c: a lens of night torn open along the cut, snow and pink at its lip, red under it; it closes to
// a line of light
fn wound_rib(pen: anytype, rib: Rib, deep: f64, old: f64) void {
    const swell = trig.sin(@min(1, rib.along * 0.86 + 0.07) * pi);
    const open = deep * 0.62 * swell * (1 - vampire_ink.ease_in_out(old * 1.35));
    if (old > 0.75 and noise(@intFromFloat(rib.run / 4), 19) < (old - 0.75) * 4) return;
    const lip = rib.rim - deep * 0.3 * (1 - swell) - (deep * 0.62 * swell - open) * 0.4;
    var in: f64 = 0;
    while (in <= open + 1) : (in += 0.7) {
        const left = open + 1 - in;
        const speck = noise(@intFromFloat(rib.run / 1.5), @as(usize, @intFromFloat(in)) + 31);
        const night: palette.Color = if (speck > 0.985) .purple else .ink;
        const shades = &.{ .red, .wine, night };
        const lit: palette.Color = if (old < 0.7) .snow else .pink;
        const inner = blades.banded(left, &.{ 1.8, 3.4 }, shades);
        const color = blades.banded(in, &.{ 1.2, 2.2 }, &.{ lit, .pink, inner });
        rib.put(pen, lip - in, 0, color);
    }
}

test "flying sword: the drawn tip reaches each level's px, further every level" {
    const time: Time = .{ .windup = 8, .active = 6 };
    for (1..4) |level| for (std.enums.values(Side)) |side| {
        const stage: Stage = .{ .side = side, .level = @intCast(level), .feet = .{ 0, 0 } };
        const reach = float(@intCast(reaches[level - 1].get(side)));
        for (std.enums.values(Swing)) |swing| {
            var far: f64 = 0;
            for (0..80) |k| {
                const tip = stage.tip(swung(swing, stage.level, time, float(k) / 4, drawn));
                const out = switch (side) {
                    .side => tip[0],
                    .down => tip[1] + chest,
                    .up => -tip[1] - chest,
                };
                far = @max(far, out);
            }
            try std.testing.expect(far <= reach + 1 and far >= reach - 5);
        }
        if (level > 1) try std.testing.expect(reach > float(@intCast(
            reaches[level - 2].get(side),
        )) + 4);
    };
}

test "flying sword: the storm never jumps: stroke into stroke, each begins where the last ended" {
    for ([_]u2{ 2, 3 }) |level| for (0..200) |n| {
        const ends: Storm = .{ .level = level, .n = n, .k = float(gap(level, n)), .from = drawn };
        const next: Storm = .{ .level = level, .n = n + 1, .k = 0, .from = drawn };
        try std.testing.expectApproxEqAbs(ends.pose().a, next.pose().a, 1e-9);
        try std.testing.expectApproxEqAbs(ends.pose().r, next.pose().r, 1e-9);
        try std.testing.expectApproxEqAbs(ends.pose().roll, next.pose().roll, 1e-9);
        try std.testing.expect(@abs(next.stroke(n + 1).to.a - next.pose().a) > 2);
    };
}
