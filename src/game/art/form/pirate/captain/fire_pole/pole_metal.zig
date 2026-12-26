//! what of his pole a point `u` px ahead of his hand and `v` across it is, up is minus

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const Color = palette.Color;

/// px of it ahead of his hand to the root of its points, and behind his hand
pub const Span = struct { ahead: f64, behind: f64 };

pub const spans = [3]Span{
    .{ .ahead = 24, .behind = 9 },
    .{ .ahead = 28, .behind = 9 },
    .{ .ahead = 32, .behind = 10 },
};

/// the place `u` px along `way` from the hand `from` and `v` across it
pub fn along(way: [2]f64, from: [2]f64, u: f64, v: f64) [2]f64 {
    return .{ from[0] + way[0] * u - way[1] * v, from[1] + way[1] * u + way[0] * v };
}

pub fn at(level: u2, span: Span, u: f64, v: f64) ?Color {
    // from here on it is counted from the root of the points
    const past = u - span.ahead;
    const off = @abs(v);
    const head = switch (level) {
        1 => pike(past, u, v),
        2 => fork(past, u, v, span.behind),
        else => trident(past, u, v, span.behind),
    };
    if (head) |color| return color;
    if (u < -span.behind or past > -6) return null;
    const bone = level == 3;
    if (off > @as(f64, if (bone) 1.4 else 1)) return null;
    if (!bone) return if (v < 0) .rust else .wine;
    if (v < -0.4) return .snow;
    return if (v < 0.7) .peach else .rust;
}

// a spike of steel, a red hot band under it, the match beside it
fn pike(past: f64, u: f64, v: f64) ?Color {
    const off = @abs(v);
    if (past > -5 and past <= 4 and off < 2.6 * (4.6 - past) * (1.0 / 9.6) + 0.2)
        return if (v < 0) .snow else .sky;
    if (past > -7 and past <= -4 and off < 1.7) return if (v < 0) .sky else .blue;
    if (past >= -12 and past < -8 and off < 2.1) return if (odd(u)) .sand else .wine;
    if (past >= -12 and past < -9 and v > 1.6 and v < 6)
        return if (past < -10) .sand else .rust;
    return null;
}

// three tines of steel, rope round the shaft
fn fork(past: f64, u: f64, v: f64, behind: f64) ?Color {
    const off = @abs(v);
    const middle = if (past < 1) 1.5 else 1.6 * (5.6 - past) * 0.2;
    if (past > -7 and past <= 5 and off < middle) return if (v < 0) .snow else .sky;
    if (tine(5.6, 2, 1.25, false, past, off)) |outer| {
        if (outer and past > -3) return .snow;
        return if (v < 0) .sky else .blue;
    }
    const bound = (u >= 4 and u < 6) or (u >= 11 and u < 14);
    if (bound and off < 2) return if (v < 0.4) .sand else .orange;
    if (u >= -behind and u < 3 - behind and off < 1.7) return if (v < 0) .sky else .blue;
    return null;
}

// gold on bone, its side points barbed
fn trident(past: f64, u: f64, v: f64, behind: f64) ?Color {
    const off = @abs(v);
    const middle = if (past < -1) 1.9 else 2.7 * (7.6 - past) * (1.0 / 8.6);
    if (past > -9 and past <= 7 and off < middle) {
        if (v < -0.4) return .snow;
        return if (v < 0.7) .sand else .orange;
    }
    if (tine(7.6, 3, 1.7, true, past, off)) |outer| {
        if (outer and past > -4) return .snow;
        return if (outer or v < 0) .sand else .orange;
    }
    const foot = u >= -behind and u < 3 - behind;
    if (foot and off < @as(f64, if (u < 1 - behind) 1 else 2))
        return if (v < 0) .sand else .orange;
    const ring = @rem(@as(i32, @intFromFloat(u - 5)), 9) == 0;
    if (u >= -behind and past <= -8 and ring and off < 2)
        return if (v < 0.4) .sand else .orange;
    return null;
}

// an outer tine: out from the shaft, then forward, its point drawn in; whether it is its lit side
fn tine(half: f64, ahead: f64, thick: f64, barbed: bool, past: f64, off: f64) ?bool {
    const share = (past + 9) / (9 + ahead);
    if (share < 0 or share > 1) return null;
    const spread = trig.sin(@min(1, share * 1.9 + 0.12) * std.math.pi / 2.0);
    const middle = half * spread - 3.5 * @max(0, share - 0.6);
    const wide = thick * (1 - @max(0, share - 0.55) * (0.75 / 0.45));
    if (@abs(off - middle) <= wide) return off < middle;
    const barb = barbed and share > 0.5 and share < 0.74;
    if (barb and off > middle and off - middle < 3.4 - (share - 0.5) * 13) return false;
    return null;
}

fn odd(u: f64) bool {
    return @as(i32, @intFromFloat(u)) & 1 == 1;
}
