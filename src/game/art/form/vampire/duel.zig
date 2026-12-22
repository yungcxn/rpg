//! the vampire's Bloodslash light as drawn: two swords duelling before him, the storm they run into

// both swing round one pivot before his chest, as if an arm held them; ages and `k` in ticks

const std = @import("std");
const palette = @import("palette");
const vampire_ink = @import("ink.zig");
const blades = @import("blades.zig");
const trig = @import("trig.zig");

const float = vampire_ink.float;
const noise = vampire_ink.noise;

/// right (left is the pen's mirror), toward the viewer, away
pub const Side = enum { side, down, up };

/// a level's swords: the blade's px, px the hilt stands off the pivot, px further it lunges
const Arm = struct { length: f64, out: f64, lunge: f64 };
const arms = [3]Arm{
    .{ .length = 18, .out = 4, .lunge = 4 },
    .{ .length = 25, .out = 5, .lunge = 5 },
    .{ .length = 33, .out = 6, .lunge = 6 },
};

/// px the pivot stands before his middle and over his ground
const ahead = 7;
const chest = 13;
// the swings' plane leans away from the viewer
const lean = 0.8;

fn round(comptime v: f64) i32 {
    return @intFromFloat(@round(v));
}

/// px before his middle a level's swords cut, what the drawn tips reach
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
/// px across his way they sweep: the ground beside it seen from the side, else the drawn arc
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

pub fn blade(level: u2) blades.Blade {
    var out = blades.blade_of(level);
    out.length = arms[level - 1].length;
    return out;
}

/// where a sword is: its angle off his way (down or to his left grows), px its hilt stands off the
/// pivot, how far its swing's plane leans
pub const Pose = struct {
    a: f64 = 0,
    r: f64 = 0,
    flat: f64 = lean,

    fn to(from: Pose, next: Pose, u: f64) Pose {
        return .{
            .a = vampire_ink.lerp(from.a, next.a, u),
            .r = vampire_ink.lerp(from.r, next.r, u),
            .flat = vampire_ink.lerp(from.flat, next.flat, u),
        };
    }
};

/// the swings a string runs through, the storm's last cut
pub const Swing = enum { first, second, third, last };
pub const Time = struct { windup: f64, active: f64 };

const high = -1.35;
const low = 1.0;

// where sword `i` starts its swing and ends it: one falls as the other rises; both up again, one
// behind the other; both drawn back, then thrust out side by side; the first again, wider
fn ends(swing: Swing, i: usize, arm: Arm) [2]Pose {
    const falls = i == 0;
    const side: f64 = if (falls) -1 else 1;
    return switch (swing) {
        .first => if (falls)
            .{ .{ .a = high, .r = arm.out }, .{ .a = low, .r = arm.out } }
        else
            .{ .{ .a = low, .r = arm.out }, .{ .a = high, .r = arm.out } },
        .second => .{
            .{ .a = low + 0.1, .r = arm.out },
            .{ .a = if (falls) high else -0.7, .r = arm.out },
        },
        .third => .{
            .{ .a = side * 0.55, .r = arm.out - 9 },
            .{ .a = side * 0.11, .r = arm.out + arm.lunge },
        },
        .last => .{
            .{ .a = side * 1.5, .r = arm.out },
            .{ .a = -side * 1.2, .r = arm.out },
        },
    };
}

/// the swords as they come out of his hands' air
pub fn drawn(i: usize) Pose {
    return .{ .a = if (i == 0) -0.9 else 0.7, .r = -6 };
}

fn swept(u: f64) f64 {
    const v = std.math.clamp(u, 0, 1);
    return v * v * v * (v * (v * 6 - 15) + 10);
}

// ticks the second sword trails the first in the second swing
const chase = 2.5;

/// sword `i`, `k` ticks into a swing it began at `from`
pub fn swung(swing: Swing, i: usize, level: u2, time: Time, k: f64, from: Pose) Pose {
    const arm = arms[level - 1];
    const start, const end = ends(swing, i, arm);
    if (k < time.windup) return from.to(start, vampire_ink.ease_in_out(k / time.windup));
    const late: f64 = if (swing == .second and i == 1) chase else 0;
    const u = (k - time.windup - late) / time.active;
    var out = start.to(end, swept(u));
    const mid = std.math.clamp(u, 0, 1);
    if (swing != .third) out.r += arm.lunge * trig.sin(mid * std.math.pi);
    // spent it hangs a little past its end
    if (u > 1) out.r -= @min(4, (u - 1) * 2);
    return out;
}

// the storm

/// ticks from stroke `n` of the storm to the next: faster the longer it goes on
pub fn gap(level: u2, n: usize) u8 {
    const quickest: usize = if (level == 3) 4 else 5;
    return @intCast(@max(quickest, 8 -| n / 2));
}

// where stroke `n` ends: high and low in turn for each sword, never twice the same
fn stormed(level: u2, n: usize) Pose {
    const arm = arms[level - 1];
    const falls = (n / 2 + n) % 2 == 0;
    const far = noise(n, 3);
    return .{
        .a = if (falls) 0.6 + 0.7 * far else -0.75 - 0.75 * far,
        .r = arm.out + (noise(n, 5) - 0.7) * 6,
        .flat = lean * (0.4 + 0.75 * noise(n, 7)),
    };
}

/// the storm at stroke `n`, `k` ticks into it, begun at `from`: the two swords stroke in turn, each
/// stroke two gaps long, so neither ever rests
pub const Storm = struct {
    level: u2,
    n: usize,
    k: f64,
    from: [2]Pose,

    /// ticks since stroke `n` or one before it began, its length
    fn age(storm: Storm, n: usize) f64 {
        var out = storm.k;
        for (n..storm.n) |past| out += float(gap(storm.level, past));
        return out;
    }

    fn long(storm: Storm, n: usize) f64 {
        return float(gap(storm.level, n)) + float(gap(storm.level, n + 1));
    }

    /// the stroke sword `i` is in: null before its first
    fn stroke(storm: Storm, i: usize) ?usize {
        if (storm.n % 2 == i) return storm.n;
        return if (storm.n == 0) null else storm.n - 1;
    }

    /// stroke `n`'s sword `ticks` into it
    fn at(storm: Storm, n: usize, ticks: f64) Pose {
        const from = if (n < 2) storm.from[n] else stormed(storm.level, n - 2);
        const u = std.math.clamp(ticks / storm.long(n), 0, 1);
        var out = from.to(stormed(storm.level, n), vampire_ink.ease_in_out(u));
        out.r += (arms[storm.level - 1].lunge + 1) * trig.sin(u * std.math.pi);
        return out;
    }

    /// sword `i`'s stroke a few ticks back and now, null before its first
    pub fn wake(storm: Storm, i: usize) ?[2]Pose {
        const n = storm.stroke(i) orelse return null;
        const now = storm.age(n);
        return .{ storm.at(n, @max(0, now - trail)), storm.at(n, now) };
    }

    pub fn pose(storm: Storm, i: usize) Pose {
        const n = storm.stroke(i) orelse return storm.from[i];
        return storm.at(n, storm.age(n));
    }
};

// what is drawn

/// a level's swords as seen from one side, his ground at `feet`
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

    /// `d` px off the pivot along a sword at `pose`
    pub fn point(stage: Stage, pose: Pose, d: f64) [2]f64 {
        const way: f64 = switch (stage.side) {
            .side => 0,
            .down => std.math.pi / 2.0,
            .up => -std.math.pi / 2.0,
        };
        // the lean flattens what runs along the screen's height
        const flat = if (stage.side == .side) pose.flat else lean;
        const from = stage.pivot();
        return .{
            from[0] + trig.cos(way + pose.a) * d,
            from[1] + trig.sin(way + pose.a) * d * flat,
        };
    }

    pub fn hilt(stage: Stage, pose: Pose) [2]f64 {
        return stage.point(pose, pose.r);
    }

    pub fn tip(stage: Stage, pose: Pose) [2]f64 {
        return stage.point(pose, pose.r + blade(stage.level).length);
    }

    pub fn angle(stage: Stage, pose: Pose) f64 {
        const from = stage.hilt(pose);
        const to = stage.tip(pose);
        return trig.atan2(to[1] - from[1], to[0] - from[0]);
    }

    /// a sword where it is, as long as it looks from there; `keep` thins it
    pub fn sword(stage: Stage, pen: anytype, pose: Pose, t: usize, keep: f64) void {
        const from = stage.hilt(pose);
        const to = stage.tip(pose);
        var look = blade(stage.level);
        look.length = trig.hypot(to[0] - from[0], to[1] - from[1]);
        blades.sword(pen, from, stage.angle(pose), look, t, keep);
    }

    /// the crescent a blade cuts between two poses of one stroke: its rim lit, widest at the blade,
    /// a point at its tail
    pub fn crescent(stage: Stage, pen: anytype, tail: Pose, lead: Pose) void {
        const span = lead.a - tail.a;
        const length = blade(stage.level).length;
        const most = @max(tail.r, lead.r) + length;
        const steps: usize = @intFromFloat(@ceil(@abs(span) * most / 0.8));
        if (steps < 3) return;
        for (0..steps + 1) |s| {
            const u = 1 - float(s) / float(steps);
            const pose = lead.to(tail, u);
            const rim = pose.r + length;
            const root = rim - length * (0.68 - 0.62 * u);
            var d = root;
            while (d <= rim) : (d += 0.8) {
                const p = stage.point(pose, d);
                const lit = d > rim - 1.8;
                const front: palette.Color = if (lit) .snow else .pink;
                const middle: palette.Color = if (lit) .pink else .red;
                const color = blades.banded(u, &.{ 0.3, 0.68 }, &.{ front, middle, .wine });
                if (u > 0.85 and !pen.kept(p[0], p[1], 0.6)) continue;
                pen.put(p[0], p[1], color);
            }
        }
    }

    /// a thrust's streak: from where the blade's tip was to where it is, thin at its tail
    pub fn streak(stage: Stage, pen: anytype, tail: Pose, lead: Pose) void {
        const length = blade(stage.level).length * 0.4;
        const far = lead.r - tail.r + length;
        if (lead.r - tail.r < 3) return;
        var d: f64 = 0;
        while (d <= far) : (d += 0.7) {
            const u = d / far;
            const half = 0.4 + 2.6 * u;
            const pose = tail.to(lead, u);
            const p = stage.point(pose, tail.r + length + d);
            var off = -half;
            while (off <= half) : (off += 0.7) {
                const edge = @abs(off) > half - 0.8;
                const inner: palette.Color = if (u > 0.5) .snow else .pink;
                const color: palette.Color = if (edge) .red else inner;
                if (stage.side == .side) pen.put(p[0], p[1] + off, color) else {
                    pen.put(p[0] + off, p[1], color);
                }
            }
        }
    }

    /// the air both points push on before them, `age` ticks after they stop: a bow that opens and
    /// thins
    pub fn bow(stage: Stage, pen: anytype, age: f64) void {
        if (age < 0 or age >= bow_ticks) return;
        const arm = arms[stage.level - 1];
        const old = age / bow_ticks;
        const rim = arm.out + arm.lunge + arm.length + 1 + old * 5;
        const open = 0.28 + 0.3 * old;
        const steps: usize = @intFromFloat(2 * open * rim * 1.4);
        for (0..steps + 1) |s| {
            const a = (float(s) / float(steps) * 2 - 1) * open;
            const thick = 3.2 * (1 - (a / open) * (a / open)) * (1 - old);
            var in: f64 = 0;
            while (in <= thick) : (in += 0.8) {
                const p = stage.point(.{ .a = a }, rim - in);
                const front = in < 1.2;
                const young: palette.Color = if (front) .snow else .pink;
                const late: palette.Color = if (front) .pink else .red;
                pen.put(p[0], p[1], if (old < 0.4) young else late);
            }
        }
    }

    /// the storm's strokes gone by, still in the air: each its rim, going out from where it began,
    /// a straight cut flashing among them, drops flung off its end
    pub fn hanging(stage: Stage, pen: anytype, storm: Storm) void {
        for (1..1 + hung) |back| {
            if (back > storm.n) return;
            const n = storm.n - back;
            const since = storm.age(n) - storm.long(n);
            if (back > 1) stage.rim_left(pen, storm, n, since / hang_ticks);
            stage.flash(pen, n, since + 3);
            stage.flung(pen, storm, n, since);
        }
    }

    fn rim_at(stage: Stage, pose: Pose) [2]f64 {
        return stage.point(pose, pose.r + blade(stage.level).length - 0.5);
    }

    fn rim_left(stage: Stage, pen: anytype, storm: Storm, n: usize, old: f64) void {
        if (old < 0 or old >= 1) return;
        const long = storm.long(n);
        const steps: usize = @intFromFloat(3 * blade(stage.level).length);
        const colors = &.{ .pink, .red, .wine };
        for (0..steps + 1) |s| {
            const u = float(s) / float(steps);
            if (u < old) continue;
            const p = stage.rim_at(storm.at(n, u * long));
            pen.put(p[0], p[1], blades.banded(old, &.{ 0.35, 0.65 }, colors));
            if (old < 0.65) pen.put(p[0], p[1] + 1, if (old < 0.35) .red else .wine);
        }
    }

    // a cut too fast for its blade to be seen, out where the foes stand, each turned well away from
    // the last, thickest in its middle
    fn flash(stage: Stage, pen: anytype, n: usize, age: f64) void {
        if (age < 0 or age >= flash_ticks) return;
        const arm = arms[stage.level - 1];
        const out = (arm.out + arm.length) * (0.62 + 0.25 * noise(n, 23));
        const middle = stage.point(.{ .a = (noise(n, 29) - 0.5) * 0.8 }, out);
        const turn = float(n % 16) * 2.4 + noise(n, 31) * 0.5;
        const way = [2]f64{ trig.cos(turn), trig.sin(turn) };
        const half = arm.length * (0.45 + 0.2 * noise(n, 37));
        const old = age / flash_ticks;
        const color = blades.banded(age, &.{ 2, 4 }, &.{ .snow, .pink, .red });
        var d = -half;
        while (d <= half) : (d += 0.7) {
            if ((d + half) / (2 * half) < old - 0.3) continue;
            const x = middle[0] + way[0] * d;
            const y = middle[1] + way[1] * d;
            pen.put(x, y, color);
            if (@abs(d) > half * 0.6 or age >= 4) continue;
            pen.put(x - way[1], y + way[0], if (age < 2) .snow else .red);
        }
    }

    fn flung(stage: Stage, pen: anytype, storm: Storm, n: usize, age: f64) void {
        if (age < 0 or age >= flung_ticks) return;
        const end = stage.rim_at(storm.at(n, storm.long(n)));
        const before = stage.rim_at(storm.at(n, storm.long(n) * 0.7));
        const way = trig.atan2(end[1] - before[1], end[0] - before[0]);
        for (0..3) |k| {
            const a = way + (noise(n, k + 11) - 0.5) * 0.9;
            const d = age * (1 + noise(n, k + 17));
            const x = end[0] + trig.cos(a) * d;
            const y = end[1] + trig.sin(a) * d + 0.05 * age * age;
            pen.put(x, y, if (age < flung_ticks / 2) .red else .wine);
        }
    }
};

const flash_ticks = 7;
const flung_ticks = 12;
const bow_ticks = 9;
const hung = 4;
const hang_ticks = 16;

/// ticks behind it a blade's crescent runs
pub const trail = 5;

test "duel: what it cuts is what is seen: the tips reach each level's px, further every level" {
    const time: Time = .{ .windup = 8, .active = 6 };
    for (1..4) |level| for (std.enums.values(Side)) |side| {
        const stage: Stage = .{ .side = side, .level = @intCast(level), .feet = .{ 0, 0 } };
        var far: f64 = 0;
        for (std.enums.values(Swing)) |swing| for (0..2) |i| for (0..40) |k| {
            const pose = swung(swing, i, stage.level, time, float(k) / 2, drawn(i));
            const tip = stage.tip(pose);
            const out = switch (side) {
                .side => tip[0],
                .down => tip[1] + chest,
                .up => -tip[1] - chest,
            };
            far = @max(far, out);
        };
        const reach = float(@intCast(reaches[level - 1].get(side)));
        try std.testing.expect(@abs(far - reach) <= 2);
        if (level > 1) try std.testing.expect(reach > float(@intCast(
            reaches[level - 2].get(side),
        )) + 4);
    };
}

test "duel: the storm never jumps: every sword a small step on each tick, stroke into stroke" {
    for ([_]u2{ 2, 3 }) |level| {
        var storm: Storm = .{ .level = level, .n = 0, .k = 0, .from = .{ drawn(0), drawn(1) } };
        var was = [2]Pose{ storm.pose(0), storm.pose(1) };
        for (0..600) |_| {
            storm.k += 1;
            if (storm.k >= float(gap(level, storm.n))) {
                storm.k = 0;
                storm.n += 1;
            }
            for (&was, 0..) |*before, i| {
                const now = storm.pose(i);
                try std.testing.expect(@abs(now.a - before.a) < 0.7);
                try std.testing.expect(@abs(now.r - before.r) < 7);
                before.* = now;
            }
        }
    }
}
