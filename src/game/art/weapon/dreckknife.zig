//! Dreck by rule: steel in dry mud, eaten rust, a rotten stub; how dirty it is, what hangs off it

// ported from agent/workfiles/art/weapons/dreck.py Knife, the look the user picked: along from the
// hand to the point, across, the edge positive
const std = @import("std");
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;
const Cutout = @import("Cutout.zig");
const grain = @import("../base/grain.zig");
const Filth = @import("dreck/Filth.zig");

/// px from the hand to the point
pub const reach = [3]f64{ 13, 16, 20 };
/// film frames after which its own clock starts over
pub const turns = 1 << 16;

const grip_long = 5;
const farthest_across = 7;
// in the foe only the grip is seen, its ring at its end
const sunk_from = -2.5;
const sunk_to = 10;

pub const Seen = struct {
    level: u2,
    degrees: f64,
    /// 0 to 1: how much of the blade is filthy
    dirt: f64 = 0,
    /// freshly wiped: the steel under it shines
    shines: bool = false,
    /// in the foe to the grip
    sunk: bool = false,
    /// degrees its grip is turned about itself
    roll: f64 = 0,
    /// its broad side is shown
    flat: bool = false,
    /// px of the one long drip that hangs from its point while he loads
    drop: f64 = 0,
    /// px from between his feet: the grain of what hangs is fixed there
    hand: [2]i32 = .{ 0, 0 },
    /// this body shows no arm that reaches the grip: a sleeve does
    arm: ?Arm = null,
    /// its own clock, a step a film frame: it drips, a blister swells
    beat: f64 = 0,
};

/// a sleeve up to the grip, px from between his feet
pub const Arm = struct { from: [2]i32, elbow: ?[2]i32 = null };

pub fn draw(out: *Cutout, seen: Seen) void {
    const turn: Cutout.Turn = .of(seen.degrees);
    const roll = @abs(trig.cos(std.math.degreesToRadians(seen.roll)));
    const box: Cutout.Box = if (seen.sunk)
        .{ .from = sunk_from, .to = sunk_to, .across = farthest_across }
    else
        .{ .from = -grip_long, .to = reach[seen.level], .across = farthest_across };
    out.shape(turn, box, Knife{ .seen = seen, .roll = roll });
    if (seen.level == 2 and seen.dirt > 0 and !seen.sunk and !seen.flat) blister(out, turn, seen);
    out.outline();
    hanging(out, turn, seen);
    if (seen.arm) |arm| {
        const elbow = arm.elbow orelse arm.from;
        if (arm.elbow != null) sleeve(out, from_hand(arm.from, seen), from_hand(elbow, seen));
        sleeve(out, from_hand(elbow, seen), .{ 0, 0 });
    }
    fists(out, turn, seen.drop > 0);
}

const Knife = struct {
    seen: Seen,
    // 1: its side is seen, 0: its edge
    roll: f64,

    pub fn color(self: Knife, along: f64, across: f64) Color {
        const seen = &self.seen;
        const edge_on: f64 = if (self.roll > 0.5) 1 else 1.9;
        const broad: f64 = if (seen.flat and along > 1) 0.66 else 1;
        const aside = across * edge_on * broad;
        if (seen.sunk) return self.grip(along, aside);
        const at: i32 = @trunc(along);
        if (along >= -grip_long and along < 0) {
            if (@abs(aside) > 1.1) return .clear;
            if (seen.level == 0 and along < -4) return .snow;
            if (@mod(@as(i32, @trunc(along - 9)), 2) != 0) return .wine;
            return if (seen.level == 2) .green else .rust;
        }
        if (along >= 0 and along < 1.5) {
            if (@abs(aside) >= guard_wide[seen.level]) return .clear;
            return if (seen.level == 1) .wine else .navy;
        }
        const long = reach[seen.level];
        if (along < 0 or along > long) return .clear;
        const back: f64 = if (along > 5 and along < 7) -2 else -2.7;
        const toothed = @mod(at, 4) == 1 or @mod(at, 4) == 2;
        const edge: f64 = if (toothed) 4.2 else 2.4;
        if (seen.level == 2 and snapped(along - long, aside)) return .clear;
        if (aside < back or aside > edge) return .clear;
        const eaten = (along > 3.4 and along < 5.4) or (along > 6.6 and along < 7.7);
        if (seen.level == 1 and @abs(aside + 0.2) < 0.7 and eaten) return .ink;
        if (seen.shines) {
            if (aside > edge - 1.5 or along - 9 * @trunc(along / 9) < 2) return .snow;
            return if (seen.level == 1 and aside > 0) .sand else .sky;
        }
        const rim = (aside > edge - 1.1 and @rem(at, 5) != 0) or aside < back + 1;
        if (seen.level == 1 and rim) return if (aside > 0) .sand else .sky;
        return self.dirty(along, aside, back, edge) orelse clean(seen.level, at, aside, edge);
    }

    fn grip(self: Knife, along: f64, aside: f64) Color {
        const level = self.seen.level;
        const wide = 1.7 * @max(0.45, self.roll);
        const off = @abs(aside);
        if (along < sunk_from or along >= sunk_to) return .clear;
        if (along >= 8) return if (off < 1.6 + wide) .navy else .clear;
        if (along < -0.5) return if (off <= 1.7) .snow else .clear;
        if (off > wide) return .clear;
        const wound = @rem(@as(i32, @trunc(along + 9)), 3) == 0;
        if (wound) return ([3]Color{ .rust, .wine, .green })[level];
        return if (level == 1) .sand else .snow;
    }

    // null: the steel is seen there
    fn dirty(self: Knife, along: f64, aside: f64, back: f64, edge: f64) ?Color {
        const seen = &self.seen;
        const own = &Filth.matter[seen.level];
        const at: f64 = @trunc(along);
        const uneven = (grain.soft(at, @trunc(aside * 2) + 9, 3) - 0.5) * 0.5;
        const share = along / reach[seen.level];
        if (seen.dirt == 0 or share <= 1.02 - seen.dirt * 0.8 + uneven) return null;
        if (aside < back + 0.9 and grain.soft(at, 4, 8) > 0.66) return own.glint;
        if (aside >= edge - 1.4) return own.patch;
        const eaten = seen.level == 1 and grain.soft(at, @trunc(aside), 6) <= 0.5;
        return if (eaten) .ink else own.body;
    }
};
const guard_wide = [3]f64{ 2, 2.6, 3 };

// three teeth where its point was, px past the end it had
fn snapped(past: f64, aside: f64) bool {
    if (past <= -5) return false;
    return (aside > 1.6 and past > -1.4) or
        (aside > -1.1 and aside < 0.5 and past > -3.6) or
        (aside < -1.4 and past > -2.2);
}

fn clean(level: u2, at: i32, aside: f64, edge: f64) Color {
    return switch (level) {
        0 => steel: {
            if (aside > edge - 1.1) break :steel .snow;
            break :steel if (aside > -0.3) .sky else .blue;
        },
        1 => rust: {
            if (aside > edge - 1) break :rust .sand;
            break :rust if (aside > 0.2) .rust else .wine;
        },
        else => rot: {
            const moldy = aside > edge - 1 and grain.soft(@floatFromInt(at), 2, 5) > 0.3;
            if (moldy) break :rot .lime;
            break :rot if (aside > edge - 1.9) .sky else .navy;
        },
    };
}

// on the rotten blade: it swells and goes flat
fn blister(out: *Cutout, turn: Cutout.Turn, seen: Seen) void {
    const lasts = 34;
    const beats = seen.beat / lasts;
    const radius = (beats - @floor(beats)) * 2.7;
    if (radius <= 1) return;
    const x = Cutout.half_even(turn.cos * 9 + turn.sin * 2);
    const y = Cutout.half_even(turn.sin * 9 - @abs(turn.cos) * 2);
    for (0..7) |column| for (0..7) |row| {
        const across = @as(i32, @intCast(column)) - 3;
        const down = @as(i32, @intCast(row)) - 3;
        const off: f64 = @floatFromInt(down * down + across * across);
        if (off >= radius * radius) continue;
        out.set(.{ x + across, y + down }, if (across + down < -1) .lime else .ink);
    };
}

const Drop = struct { share: f64, long: f64 };
const drops = [3][]const Drop{
    &.{.{ .share = 0.7, .long = 3 }},
    &.{ .{ .share = 0.5, .long = 3 }, .{ .share = 0.85, .long = 5 } },
    &.{
        .{ .share = 0.35, .long = 4 }, .{ .share = 0.62, .long = 8 },
        .{ .share = 0.88, .long = 5 },
    },
};

// off its edge, or the one long drip at its point; it lies under all that is drawn
fn hanging(out: *Cutout, turn: Cutout.Turn, seen: Seen) void {
    const long = reach[seen.level];
    var filth: Filth = undefined;
    filth.begin();
    if (seen.drop > 0) {
        const radius = ([3]f64{ 1.3, 1.7, 2.2 })[seen.level];
        const sway = trig.sin(seen.beat * 0.22) * 1.2;
        filth.drip(turn.cos * (long - 1), turn.sin * (long - 1), seen.drop, radius, sway);
    } else if (!seen.sunk and seen.dirt > 0.15) {
        const radius = ([3]f64{ 0.8, 1, 1.4 })[seen.level];
        for (drops[seen.level], 0..) |drop, i| {
            const breath = 0.7 + 0.3 * trig.sin(seen.beat * 0.17 + @as(f64, @floatFromInt(i)) * 2);
            const hangs = drop.long * @min(1, seen.dirt * 1.3) * breath;
            const along = long * drop.share;
            filth.drip(turn.cos * along, turn.sin * along + 1, hangs, radius, 0);
        }
    }
    if (filth.empty()) return;
    var under: Cutout = undefined;
    under.begin();
    filth.paint(&under, seen.level, 3, seen.hand);
    under.lay(out);
    out.begin();
    out.lay(&under);
}

fn from_hand(at: [2]i32, seen: Seen) [2]i32 {
    return .{ at[0] - seen.hand[0], at[1] - seen.hand[1] };
}

// a lit px and one in its shade, inked on both sides of the way it goes
fn sleeve(out: *Cutout, from: [2]i32, to: [2]i32) void {
    const off = [2]i32{ to[0] - from[0], to[1] - from[1] };
    const steep = @abs(off[1]) > @abs(off[0]);
    const aside: [2]i32 = if (steep) .{ 1, 0 } else .{ 0, 1 };
    const steps: i32 = @intCast(@max(1, @max(@abs(off[0]), @abs(off[1]))));
    var step: i32 = 0;
    while (step <= steps) : (step += 1) {
        const share = @as(f64, @floatFromInt(step)) / @as(f64, @floatFromInt(steps));
        const x = from[0] + Cutout.half_even(@as(f64, @floatFromInt(off[0])) * share);
        const y = from[1] + Cutout.half_even(@as(f64, @floatFromInt(off[1])) * share);
        for ([4]i32{ 0, 1, -1, 2 }, [4]Color{ .rust, .wine, .ink, .ink }) |over, color| {
            const at = [2]i32{ x + aside[0] * over, y + aside[1] * over };
            const own = out.get(at);
            if (color != .ink or own == .clear) out.set(at, color);
        }
    }
}

fn fists(out: *Cutout, turn: Cutout.Turn, both: bool) void {
    const back: [2]i32 = if (both) turn.at(-3, 0) else .{ 0, 0 };
    for ([2][2]i32{ .{ 0, 0 }, back }) |at| {
        for ([4][2]i32{ .{ 0, 0 }, .{ 1, 0 }, .{ 0, 1 }, .{ 1, 1 } }) |px| {
            const lit = px[0] + px[1] == 0;
            out.set(.{ at[0] + px[0], at[1] + px[1] }, if (lit) .orange else .rust);
        }
    }
}

test "the knife is as long as it reaches, the grip alone is seen while it is in" {
    const t = std.testing;
    for (0..3) |level| for ([_]bool{ false, true }) |sunk| {
        var cutout: Cutout = undefined;
        cutout.begin();
        draw(&cutout, .{ .level = @intCast(level), .degrees = 0, .sunk = sunk });
        var last: i32 = 0;
        for (0..Cutout.middle - 2) |i| for ([_]i32{ -2, -1, 1, 2 }) |aside| {
            const color = cutout.get(.{ @intCast(i), aside });
            if (color != .clear and color != .ink) last = @intCast(i);
        };
        const far: i32 = if (sunk) sunk_to - 1 else @trunc(reach[level]);
        try t.expect(last <= far and far - last <= 3);
    };
}
