//! Shepherd's Reach by rule: ash and iron, wood in brass, black iron; crook, bell and ribbon

// ported from agent/workfiles/art/weapons/reach.py Pole, the look the user picked: `behind` is px
// behind the point, across the shaft the side the crook is on positive
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;
const Cutout = @import("../Cutout.zig");
const Hang = @import("Hang.zig");

/// px from the fist to the point in a blow, and the whole pole
pub const front = [3]f64{ 28, 31, 35 };
pub const long = [3]f64{ 43, 47, 53 };
/// px of it behind the fist while he carries it
pub const carried_butt = 9;
/// how much of its length a view from the front or the back shows in a blow
pub const upright_share = 0.72;

const Loop = struct { behind: f64, across: f64, round: f64, from: f64, to: f64, thick: f64 };
const loops = [3]Loop{
    .{ .behind = 14, .across = 4.6, .round = 4.4, .from = -95, .to = 135, .thick = 1 },
    .{ .behind = 15.5, .across = 6.6, .round = 6.2, .from = -95, .to = 200, .thick = 1.25 },
    .{ .behind = 22, .across = 7.4, .round = 6.8, .from = -95, .to = 150, .thick = 1.5 },
};
const loop_colors = [3][3]Color{
    .{ .snow, .sky, .blue }, .{ .snow, .sand, .orange }, .{ .sky, .blue, .navy },
};

pub const Seen = struct {
    level: u2,
    degrees: f64,
    /// px from the fist to the point, the shaft slides through it
    front: f64,
    /// the crook on the other side, over his shoulder
    turned: bool = false,
    /// how long it looks, 1 from the side
    share: f64 = 1,
    /// the bell and the ribbon; the ribbon's px from the fist
    hang: *const Hang,
    /// his fist's second hold on it
    two: bool = false,
};

/// px from the fist to where the bell hangs
pub fn eye(seen: Seen) [2]f64 {
    return spot(seen, loops[seen.level].behind, loops[seen.level].across);
}

/// px from the fist to where the ribbon is tied
pub fn knot(seen: Seen) [2]f64 {
    return spot(seen, ([3]f64{ 13, 12, 18 })[seen.level], 0);
}

fn spot(seen: Seen, behind: f64, across: f64) [2]f64 {
    const turn: Cutout.Turn = .of(seen.degrees);
    const along = (seen.front - behind) * seen.share;
    const side = if (seen.turned) -across else across;
    return .{
        turn.cos * along - turn.sin * side,
        turn.sin * along + turn.cos * side,
    };
}

pub fn draw(out: *Cutout, seen: Seen) void {
    var part: Cutout = undefined;
    if (seen.level == 2) {
        part.begin();
        ribbon(&part, seen);
        part.outline();
        out.lay(&part);
    }
    part.begin();
    crook(&part, seen);
    part.outline();
    out.lay(&part);
    const shaft: Shaft = .{ .seen = seen };
    const turn: Cutout.Turn = .of(seen.degrees);
    const box: Cutout.Box = .{
        .from = (seen.front - long[seen.level]) * seen.share,
        .to = seen.front * seen.share,
        .across = 4,
    };
    part.begin();
    part.shape(turn, box, shaft);
    part.outline();
    out.lay(&part);
    part.begin();
    bell(&part, seen);
    part.outline();
    out.lay(&part);
    // the shaft runs before the bell, its ink does not
    out.shape(turn, box, shaft);
    fist(out, .{ 0, 0 });
    if (seen.two) fist(out, turn.at(-7, 0));
}

fn fist(out: *Cutout, at: [2]i32) void {
    var hand: Cutout = undefined;
    hand.begin();
    hand.set(at, .orange);
    hand.set(.{ at[0] + 1, at[1] }, .peach);
    hand.set(.{ at[0], at[1] + 1 }, .rust);
    hand.set(.{ at[0] + 1, at[1] + 1 }, .orange);
    hand.outline();
    out.lay(&hand);
}

fn ribbon(out: *Cutout, seen: Seen) void {
    const line = &seen.hang.ribbon;
    for (line[0 .. line.len - 1], line[1..], 1..) |a, b, i| for (0..3) |third| {
        const share = @as(f64, @floatFromInt(third)) / 3;
        const x = Cutout.half_even(a[0] + (b[0] - a[0]) * share);
        const y = Cutout.half_even(a[1] + (b[1] - a[1]) * share);
        out.set(.{ x, y }, .red);
        out.set(.{ x, y + 1 }, if (i % 4 == 0 or i > 9) .wine else .red);
    };
}

// the iron bow of the crook, thinner to its end
fn crook(out: *Cutout, seen: Seen) void {
    const loop = loops[seen.level];
    const colors = loop_colors[seen.level];
    const steps = 120;
    for (0..steps + 1) |i| {
        const share = @as(f64, @floatFromInt(i)) / steps;
        const turn: Cutout.Turn = .of(loop.from + (loop.to - loop.from) * share);
        const wide = loop.thick * (1.15 - 0.5 * share);
        for ([_]f64{ -1, -0.5, 0, 0.5, 1 }) |off| {
            const round = loop.round + off * wide;
            const at = spot(seen, loop.behind - turn.cos * round, loop.across + turn.sin * round);
            const lit = if (seen.level != 2) off < -0.3 else off > 0.6 and i < steps / 2;
            const dull = shaded(off, .{ 0.7, 2 }, .{ colors[1], colors[2], .ink });
            const px = [2]i32{ Cutout.half_even(at[0]), Cutout.half_even(at[1]) };
            out.set(px, if (lit) colors[0] else dull);
        }
    }
}

const Shaft = struct {
    seen: Seen,

    pub fn color(self: Shaft, along: f64, side: f64) Color {
        const level = self.seen.level;
        const behind = self.seen.front - along / self.seen.share;
        const across = if (self.seen.turned) -side else side;
        const rest = long[level] - behind;
        if (behind < 0 or rest < 0) return .clear;
        return switch (level) {
            0 => ash(behind, rest, across),
            1 => brass(behind, rest, across),
            2 => iron(behind, rest, across),
            3 => unreachable,
        };
    }
};

/// the color of `at` by the two edges between three bands
pub fn shaded(at: f64, edges: [2]f64, colors: [3]Color) Color {
    if (at < edges[0]) return colors[0];
    return if (at < edges[1]) colors[1] else colors[2];
}

fn ash(behind: f64, rest: f64, across: f64) Color {
    const off = @abs(across);
    if (behind < 10) {
        if (off > @min(1.7, 0.35 + behind * 0.3)) return .clear;
        return shaded(across, .{ -0.2, 0.7 }, .{ .snow, .sky, .blue });
    }
    if (behind < 12.5) return if (off < 1.9) .navy else .clear;
    if (rest < 2) return if (off < 1.6) .navy else .clear;
    if (off > 1.05) return .clear;
    const knot_here = @trunc(behind) == 22 or @trunc(behind) == 33;
    return if (across >= 0 or knot_here) .rust else .sand;
}

fn brass(behind: f64, rest: f64, across: f64) Color {
    const off = @abs(across);
    if (behind < 10) {
        const wide = if (behind < 6) @min(2.7, 0.3 + behind * 0.62) else 2.7 - (behind - 6) * 0.3;
        if (off > wide) return .clear;
        return shaded(across, .{ -0.9, 0.7 }, .{ .snow, .sand, .orange });
    }
    const ring = (behind > 24 and behind < 26) or (behind > 33 and behind < 35);
    if (behind < 13 or rest < 3 or ring) {
        if (off > 1.9) return .clear;
        return if (across < 0.2) .sand else .orange;
    }
    if (off > 1.1) return .clear;
    return if (across < 0) .rust else .wine;
}

fn iron(behind: f64, rest: f64, across: f64) Color {
    const off = @abs(across);
    if (behind < 17) {
        const quarter = 90 * @min(1, behind / 11);
        const wide = if (behind < 11)
            3.7 * Cutout.Turn.of(quarter).sin
        else
            3.7 - (behind - 11) * 0.3;
        if (off > wide) return .clear;
        if (across < -wide + 1.5) return .snow;
        if (off < 0.5 and behind > 5 and behind < 15) return .navy;
        return if (across < 0.6) .sky else .blue;
    }
    if (behind < 20) {
        if (off > 2.4) return .clear;
        return if (across < -1) .sky else .navy;
    }
    if (rest < 4) {
        if (off > 1.2 + rest * 0.35) return .clear;
        return if (across < -0.4) .sky else .navy;
    }
    if (off > 1.2) return .clear;
    if (across >= 0) return .navy;
    return if (@as(u32, @intFromFloat(behind)) % 6 == 0) .sky else .blue;
}

fn bell(out: *Cutout, seen: Seen) void {
    const loop = loops[seen.level];
    const at = eye(seen);
    const up = if (seen.level == 0) loop.round * 0.5 else loop.round;
    const swing = seen.hang.angle;
    const most: f64 = ([3]f64{ 1.6, 2, 3 })[seen.level];
    const body: Bell = .{
        .level = seen.level,
        .clapper = @max(-most, @min(most, seen.hang.speed * 9)),
    };
    const turn: Cutout.Turn = .of(90 - swing * 180 / 3.14159265);
    var hung: Cutout = undefined;
    hung.begin();
    hung.shape(turn, .{ .from = -3, .to = 15, .across = 8 }, body);
    out.lay_at(&hung, .{ Cutout.half_even(at[0]), Cutout.half_even(at[1] - up) });
}

const Bell = struct {
    level: u2,
    clapper: f64,

    // `down` from its eye, `side` of its middle
    pub fn color(self: Bell, down: f64, side: f64) Color {
        return switch (self.level) {
            0 => self.tin(down, side),
            1 => ball(down, side),
            2 => self.deep(down, side),
            3 => unreachable,
        };
    }

    fn tin(self: Bell, down: f64, side: f64) Color {
        const off = @abs(side);
        if (down >= -1 and down < 0) return if (off < 1) .ink else .clear;
        const wide = 1.9 + down * 0.24;
        if (down >= 0 and down < 6.4 and off < wide) {
            if (down < 1 and side < 0) return .snow;
            if (side < wide - 1.6 and down < 5) return .orange;
            return if (down < 5.2) .rust else .sand;
        }
        const tongue = down >= 6.4 and down < 7.8 and @abs(side + self.clapper) < 0.9;
        return if (tongue) .navy else .clear;
    }

    fn deep(self: Bell, down: f64, side: f64) Color {
        const off = @abs(side);
        if (down >= -1.5 and down < 0) return if (off < 1.3) .blue else .clear;
        const flare = @max(0, down - 6.6);
        const wide = 2.6 + 0.28 * down + flare * @sqrt(flare) * 0.36;
        if (down >= 0 and down < 11.2 and off < wide) {
            if (@abs(side - 1.6 + (down - 7) * 0.3) < 0.5 and down > 6) return .ink;
            if (down > 10) return .sand;
            if (down > 8.9) return if (side < 1.5) .orange else .rust;
            if (side > -wide + 0.7 and side < -wide + 1.9) return .snow;
            if (side < -wide + 3) return .sky;
            return if (side < wide - 1.8) .blue else .navy;
        }
        const tongue = down >= 11.2 and down < 13.6 and @abs(side + self.clapper) < 1.4;
        return if (tongue) .sky else .clear;
    }
};

fn ball(down: f64, side: f64) Color {
    if (down >= -0.6 and down < 0.4 and @abs(side) < 1.2) return .orange;
    if (trig.hypot(down - 4.6, side) > 4.7) return .clear;
    if ((down > 5 and @abs(side) < 0.6) or trig.hypot(down - 5, side) < 1.2) return .ink;
    if (trig.hypot(down - 2.6, side + 1.6) < 1.2) return .snow;
    const dark = side * 0.8 - (4.6 - down);
    return shaded(dark, .{ 0.6, 3.4 }, .{ .sand, .orange, .rust });
}
