//! the light of Shepherd's Reach: a thrust's needle, the crook's arc, the round he turns

// ported from agent/workfiles/art/weapons/reach.py Needle and Fan, reach_held.py Coil
const std = @import("std");
const quick = @import("engine:quick.zig");
const Color = @import("palette").Color;
const Cutout = @import("../Cutout.zig");
const herdpole = @import("herdpole.zig");
const grain = @import("../../base/grain.zig");
const reach_beats = @import("beats.zig");
const Rounds = reach_beats.Rounds;

/// film frames a needle and an arc live
pub const grows = 2;
pub const stands = 2;
pub const tears = 4;
pub const lasts = grows + stands + tears;

const Age = struct {
    out: f64,
    torn: f64,

    fn of(frame: u32) Age {
        const late = @as(f64, @floatFromInt(frame + 1)) - grows - stands;
        return .{
            .out = @min(1, @as(f64, @floatFromInt(frame + 1)) / grows),
            .torn = @max(0, late) / (tears + 1),
        };
    }
};

/// `long` px ahead of the point's way, `wide` at its belly; `share` as the pole is foreshortened
pub fn needle(
    out: *Cutout,
    level: u2,
    degrees: f64,
    long: f64,
    wide: f64,
    share: f64,
    frame: u32,
) void {
    const rule: Needle = .{
        .level = level,
        .long = long,
        .wide = wide,
        .share = share,
        .age = .of(frame),
        .beat = @floatFromInt(frame),
    };
    const turn: Cutout.Turn = .of(degrees);
    out.shape(turn, .{ .from = 0, .to = long * share, .across = wide + 4 }, rule);
    if (rule.age.torn == 0) out.outline();
}

const Needle = struct {
    level: u2,
    long: f64,
    wide: f64,
    share: f64,
    age: Age,
    beat: f64,

    pub fn color(self: Needle, along: f64, across: f64) Color {
        const u = along / self.share;
        const q = u / self.long;
        if (q < 0 or q > self.age.out) return .clear;
        const torn = self.age.torn;
        if (torn > 0) {
            const grit = grain.soft(u, across * 2, 31);
            if (q < torn * 1.05 + (grit - 0.5) * 0.5) return .clear;
        }
        const head = q / self.age.out;
        const swell = if (head < 0.62)
            quick.pow_wide(head, 1.1) * 1.5
        else
            0.9 * quick.pow_wide(1 - (head - 0.62) / 0.38, 0.8);
        var b = self.wide * swell * (1 - torn * 0.5) + 0.45;
        if (self.level == 0 and across > 0) {
            b += (grain.at(@intFromFloat(u * 0.5), 1, 31) - 0.45) * 2.6 * head;
        }
        if (@abs(across) > b) return .clear;
        const m = across / @max(0.6, b);
        if (head > 0.25 and head < 0.9 and @abs(across) < 0.5 and b > 1.8) {
            return ([3]Color{ .rust, .wine, .navy })[self.level];
        }
        const lit = switch (self.level) {
            0 => m < -0.1 and head > 0.35,
            1 => m < -0.3 and head > 0.4,
            2 => m < 0.15 and head > 0.15,
            3 => unreachable,
        };
        if (lit) return .snow;
        return switch (self.level) {
            0 => if (m < 0.6) .sand else .rust,
            1 => herdpole.shaded(m, .{ 0.35, 0.7 }, .{ .sand, .orange, .rust }),
            2 => herdpole.shaded(m, .{ 0.5, 0.85 }, .{ .sky, .blue, .navy }),
            3 => unreachable,
        };
    }
};

const thick = [3]f64{ 5, 8, 11 };

/// the crook's fall round the fist, from `from` to `to` degrees, `far` px out
pub fn arc(out: *Cutout, level: u2, from: f64, to: f64, far: f64, narrow: f64, frame: u32) void {
    const age: Age = .of(frame);
    const span = @abs(to - from);
    const way: f64 = if (to > from) 1 else -1;
    const steps: u32 = @intFromFloat(span * far / 40);
    for (0..steps + 1) |i| {
        const q = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(steps));
        if (q > age.out) break;
        const head = q / age.out;
        const grit = grain.soft(q * 30, 3, 17);
        if (age.torn > 0 and q < age.torn * 1.1 + (grit - 0.5) * 0.45) continue;
        const turn: Cutout.Turn = .of(from + way * span * q);
        const b = thick[level] * quick.pow_wide(head, 1.2) + 0.5;
        var e: f64 = 0;
        while (e <= b) : (e += 0.6) {
            const r = far - e;
            const at = [2]i32{
                Cutout.half_even(turn.cos * r * narrow), Cutout.half_even(turn.sin * r),
            };
            out.set(at, banded(level, e, e / b, i));
        }
    }
    if (age.torn == 0) out.outline();
}

fn banded(level: u2, e: f64, m: f64, i: usize) Color {
    const lit = switch (level) {
        0 => e < 1.3,
        1 => e < 1.6 or (i % 16 < 2 and m < 0.8),
        2 => e < 2.2,
        3 => unreachable,
    };
    if (lit) return .snow;
    return switch (level) {
        0 => herdpole.shaded(m, .{ 0.55, 2 }, .{ .sand, if (i % 7 < 2) .rust else .orange, .rust }),
        1 => if (m < 0.5) .sand else .orange,
        2 => herdpole.shaded(m, .{ 0.42, 0.8 }, .{ .sky, .blue, .navy }),
        3 => unreachable,
    };
}

/// the round behind the pole `ticks` into its rounds, about his hips: the half that lies before
/// him (`before`) or behind him; `view` the way he faces
pub fn round(
    out: *Cutout,
    level: u2,
    view: reach_beats.View,
    far: f64,
    ticks: u32,
    before: bool,
) void {
    const now = Rounds.at(ticks);
    if (!now.strikes) return;
    const nth: f64 = @floatFromInt(now.round);
    const wide_span = ([3]f64{ 125, 150, 180 })[level] + 14 * nth;
    const into = now.degrees - (if (now.round == Rounds.count) @as(f64, 172) else 180);
    const gone = if (now.round == 0 or now.round == Rounds.count) into else 360;
    const span = @min(wide_span, @max(12, gone - 6));
    const wide = thick[level] * 0.95 + 0.8 * nth;
    const steps: u32 = @intFromFloat(@round(span * far / 36));
    for (0..steps) |i| {
        const q = 1 - @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(steps));
        const turn: Cutout.Turn = .of(view.base() + now.degrees - (1 - q) * span);
        if ((turn.sin > 0) != before) continue;
        const b = wide * quick.pow_wide(q, 1.1) + 0.6;
        const r0 = far - (1 - q) * 4;
        const up = now.up * (1 - (1 - q) * 0.3);
        var e: f64 = 0;
        while (e < b) : (e += 0.67) {
            const r = r0 - e;
            const at = [2]i32{
                Cutout.half_even(turn.cos * r),
                Cutout.half_even(turn.sin * r * Rounds.flat(view) - up * r / far),
            };
            out.set(at, banded(level, e, e / b, i));
        }
    }
    out.outline();
}

test "reach: the needle grows, stands and is torn to nothing" {
    const t = std.testing;
    var seen: [lasts + 2]u32 = @splat(0);
    for (&seen, 0..) |*count, frame| {
        var out: Cutout = undefined;
        out.begin();
        needle(&out, 2, 0, 46, 3.4, 1, @intCast(frame));
        for (out.from[0]..@max(out.from[0], out.to[0])) |row| {
            for (out.px[row][out.from[1]..out.to[1]]) |px| count.* += @intFromBool(px != .clear);
        }
    }
    try t.expect(seen[1] > seen[0] and seen[1] > 200);
    try t.expect(seen[lasts - 1] < seen[1] / 2);
}
