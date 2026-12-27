//! the Bridgebreaker by rule: girder, truss, a torn piece of road; it slides, bends and rings

// ported from agent/workfiles/art/weapons/bridgebreaker.py beam, the look the user picked: along
// from its near end, across it, the lit side negative
const std = @import("std");
const cyborg_ink = @import("../form/cyborg/ink.zig");
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;
const Cutout = @import("Cutout.zig");
const grain = @import("../base/grain.zig");

/// px end to end, by level
pub const long = [3]f64{ 38, 42, 46 };
/// px from its middle line to its side
pub const half = [3]f64{ 4, 6.5, 8 };

/// how it is held and bent
pub const Seen = struct {
    level: u2,
    /// 0 ahead, 90 down
    degrees: f64,
    /// px of it behind the hand
    slide: f64 = 0,
    /// its other end lies near, its other side is up
    turned: bool = false,
    upside: bool = false,
    /// px it bends once, twice, its tip lags behind
    bow: f64 = 0,
    ess: f64 = 0,
    whip: f64 = 0,
    /// how long it is seen, turned toward the eye or away from it
    share: f64 = 1,
};

const bends_across = 10;
// the seen through part of the truss, no color of the beam: no edge is drawn round it
const window: Color = .lime;

pub fn draw(out: *Cutout, seen: Seen) void {
    const length = long[seen.level];
    const beam: Beam = .{
        .seen = seen,
        .lit = if (trig.cos(std.math.degreesToRadians(seen.degrees)) >= -0.02) 1 else -1,
    };
    out.shape(.of(seen.degrees), .{
        .from = -(seen.slide + 4) * seen.share,
        .to = (length + 4 - seen.slide) * seen.share,
        .across = bends_across + @abs(seen.bow) + @abs(seen.ess) + @abs(seen.whip),
    }, beam);
    out.outline();
    if (seen.level == 1) out.clear_of(window);
}

const Beam = struct {
    seen: Seen,
    lit: f64,

    pub fn color(self: Beam, along: f64, straight: f64) Color {
        const seen = self.seen;
        const length = long[seen.level];
        const at = along / seen.share + seen.slide;
        if (at < -4 or at > length + 4) return .clear;
        const share = at / length;
        const across = straight - seen.bow * trig.sin(std.math.pi * std.math.clamp(share, 0, 1)) -
            seen.ess * trig.sin(std.math.tau * share) - seen.whip * share * share;
        const up = across * self.lit < 0;
        const from_near = if (seen.turned) length - at else at;
        const side = if (seen.upside) -across else across;
        return skin(seen.level, from_near, side, up);
    }
};

/// the beam's px `along` it from its own near end; `up`: the light falls on that side
pub fn skin(level: u2, along: f64, across: f64, up: bool) Color {
    return switch (level) {
        0 => girder(along, across, up),
        1 => truss(along, across, up),
        else => road(along, across),
    };
}

// a riveted I beam, rust at its seams, one end torn
fn girder(along: f64, across: f64, up: bool) Color {
    const length = long[0];
    const beside: i32 = @trunc(across);
    const notch: f64 = if (across > -1.5 and across < 2.5) 2.5 else 0;
    const torn = length - notch - 1.6 * grain.at(beside, 3, 0);
    if (along < 0 or along > torn) return .clear;
    const foot = along < 2.6;
    if (@abs(across) > @as(f64, if (foot) 5 else 4)) return .clear;
    if (foot) {
        if (across >= 0) return .blue;
        return if (up) .snow else .sky;
    }
    const at: i32 = @trunc(along);
    const column = num(at) * 0.7 + 11;
    const rusty = grain.soft(column, num(beside) * 1.2, 4) > 0.66;
    if (@abs(across) > 2.4) {
        if (rusty and across > 0) return .rust;
        return if (up) .sky else .blue;
    }
    if (@rem(at, 7) == 4 and @abs(across) > 1 and @abs(across) < 2.2) return .sand;
    if (rusty) return if (grain.at(at, beside, 7) > 0.55) .orange else .rust;
    return if (across < 1.4) .blue else .navy;
}

// a lattice, the meadow seen through it
fn truss(along: f64, across: f64, up: bool) Color {
    const length = long[1];
    const end = length - 2 * grain.at(@trunc(across), 5, 0);
    if (along < 0 or along > end or @abs(across) > half[1]) return .clear;
    if (@abs(across) > 4.3) {
        if (across >= 0 and across <= 5.4) return .sky;
        return if (up) .snow else .blue;
    }
    if (along < 2 or (along > length - 4 and across < 1)) return .sky;
    const panel: f64 = 13;
    const into = cyborg_ink.wrap(along - 2, panel);
    const brace = 4.3 * (1 - @abs(into / panel * 2 - 1) * 2);
    if (@abs(across - brace) < 1.15) return if (across < brace) .snow else .blue;
    const above = @min(into, panel - into);
    const below = @abs(into - panel / 2);
    if ((above < 1.6 and across < -2.8) or (below < 1.6 and across > 2.8)) {
        return if (above < 0.9 or below < 0.9) .sand else .blue;
    }
    return window;
}

// what is left of the rail: where a stub stands, how high, how far it is bent
const Post = struct { at: f64, high: f64, bent: f64 };
const posts = [_]Post{
    .{ .at = 15, .high = 7.6, .bent = -0.35 },
    .{ .at = 24, .high = 5.4, .bent = 0 },
    .{ .at = 32, .high = 7.8, .bent = 0.5 },
    .{ .at = 39, .high = 5.6, .bent = 0.9 },
};

// a torn piece of an old road: tar, a worn line, a lump of parapet, bent stubs, iron out of the
// break
fn road(along: f64, across: f64) Color {
    const length = long[2];
    const at: i32 = @trunc(along);
    const beside: i32 = @trunc(across);
    const pair = @divFloor(beside, 2);
    const ragged = 2 + 4 * grain.at(pair, 9, 0);
    const torn = length - if (across > -1 and across < 2) 0 else ragged;
    if (along < 1.6 * grain.at(pair, 4, 0) or along > torn) {
        const iron = along > 0 and along < torn + 5 and (beside == -2 or beside == 3);
        if (!iron) return .clear;
        return if (along > torn + 2.6) .orange else .rust;
    }
    if (across < -3) return rail(along, across, at, beside);
    const pier: f64 = if (along > 33 and along < 40) 1.8 else 0;
    const arch = if (along < 12.5)
        7.8 - @max(0, along - 7) * 0.7
    else
        4.4 + 1.2 * grain.at(@divFloor(at, 3), 7, 0) + pier;
    if (across > arch) return .clear;
    if (across < -1.9) {
        if (grain.at(@divFloor(at, 3), 1, 8) > 0.66) return .blue;
        return if (grain.at(@divFloor(at, 2), 3, 8) > 0.12) .sky else .snow;
    }
    if (across < 2.4) {
        const worn = (along > 5 and along < 10) or (along > 28 and along < 31);
        if (@abs(across - 0.2) < 0.8 and worn) return .sand;
        const crack = @abs(along - 19 - across * 1.4 - 2 * grain.at(beside, 2, 0)) < 0.7;
        if (crack or @abs(along - 36 + across) < 0.6) return .ink;
        return if (grain.soft(num(at), num(beside * 2), 12) > 0.78) .blue else .navy;
    }
    if (across > arch - 1.2) return .navy;
    if (grain.soft(num(at + 5), num(beside + 3), 8) > 0.7) return .rust;
    return if (across < 3.4 and grain.at(@divFloor(at, 4), 6, 0) > 0.45) .sky else .blue;
}

fn num(whole: i32) f64 {
    return @floatFromInt(whole);
}

fn rail(along: f64, across: f64, at: i32, beside: i32) Color {
    for (posts) |post| {
        const off = along - post.at - post.bent * (-3 - across) * 0.8;
        if (off < 0 or off >= 2.2 or across <= -post.high) continue;
        if (across < -post.high + 1.6) return .snow;
        return if (off < 1.2) .sky else .blue;
    }
    const lump = along < 10 and across > -7.6 + 2.6 * grain.at(@divFloor(at, 2), 21, 0);
    if (!lump) return .clear;
    const painted = (across < -4.4 and (at == 2 or at == 3 or at == 7)) or
        (across < -5.4 and at == 5);
    if (painted) return .red;
    if (across < -6 or along < 1.5) return .sky;
    return if (grain.at(@divFloor(at, 2), beside, 5) > 0.25) .blue else .navy;
}

test "the beam lies whole in its cutout at every turn, held at its end or its middle" {
    for (0..3) |level| for ([_]f64{ 0, 0.62 }) |held| for (0..24) |turn| {
        var cutout: Cutout = .{};
        draw(&cutout, .{
            .level = @intCast(level),
            .degrees = @floatFromInt(turn * 15),
            .slide = held * long[level],
            .whip = 8,
        });
        var drawn: usize = 0;
        for (cutout.from[0]..cutout.to[0]) |row| for (cutout.from[1]..cutout.to[1]) |column| {
            drawn += @intFromBool(cutout.px[row][column] != .clear);
        };
        try std.testing.expect(drawn > 200);
        try std.testing.expect(cutout.from[0] > 0 and cutout.from[1] > 0);
    };
}
