//! the umbrella from the side: its steel, its cloth shut or open, the drops of light on it

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");

const Color = palette.Color;
const float = cyborg_ink.float;

pub const spans = [_]Color{ .snow, .peach, .pink, .purple, .wine };
pub const dew = [_]Color{ .snow, .sky, .blue, .navy };

/// what a level (from 1) adds beside the rose of the cloth: dew, pollen, red petals
pub const accents = [4][3]Color{
    .{ .snow, .sky, .blue },
    .{ .snow, .sky, .blue },
    .{ .sand, .orange, .rust },
    .{ .peach, .red, .wine },
};

/// taut it keeps the light of a blow, slack it only stops it
pub const Mood = enum { easy, taut, slack };

pub const Look = struct {
    at: [2]f64,
    aim: f64,
    // 0 a rapier, 1 a dome of 26 px
    open: f64 = 0,
    turn: f64 = 0,
    grown: f64 = 1,
    size: f64 = 1,
    drops: usize = 0,
    // the wind that fills the cloth
    full: f64 = 0,
    saw: bool = false,
    level: usize = 1,
    // a blow on the cloth: 1 as it lands
    dent: f64 = 0,
    mood: Mood = .easy,
};

const panels = 5;

pub fn asin(x: f64) f64 {
    return trig.atan2(x, @sqrt(@max(0, 1 - x * x)));
}

const Frame = struct {
    at: [2]f64,
    x: f64,
    y: f64,

    fn put(frame: Frame, pen: anytype, u: f64, v: f64, color: Color) void {
        const p = frame.point(u, v);
        pen.put(p[0], p[1], color);
    }

    fn point(frame: Frame, u: f64, v: f64) [2]f64 {
        const x = frame.at[0] + u * frame.x - v * frame.y;
        return .{ x, frame.at[1] + u * frame.y + v * frame.x };
    }
};

fn frame_of(how: Look) Frame {
    const a = std.math.degreesToRadians(how.aim);
    return .{ .at = how.at, .x = trig.cos(a), .y = trig.sin(a) };
}

fn length(how: Look) f64 {
    return (18 - 4 * how.open) * how.grown * how.size;
}

pub fn tip(how: Look) [2]f64 {
    return frame_of(how).point(length(how) + 5 * how.grown, 0);
}

/// where a rib ends at the edge of the open cloth, `side` 1 before him, -1 behind
fn rib_end(how: Look, side: f64) [2]f64 {
    const wide = (1.8 + 11.4 * how.open) * how.size;
    return frame_of(how).point(length(how) - (14 - 6 * how.open) * how.size, side * (wide - 1));
}

pub fn draw(pen: anytype, how: Look) void {
    const frame = frame_of(how);
    const limp: f64 = if (how.mood == .slack) how.open else 0;
    const size: Size = .{
        .wide = (1.8 + 11.4 * how.open + 1.5 * how.dent - 1.6 * limp) * how.size,
        .deep = (13 - 6 * how.open + 3 * how.full - 3.5 * how.dent + 2.6 * limp) * how.size,
        .long = length(how) - 2 * how.dent,
    };
    var u: f64 = -4;
    while (u < size.long + 5 * how.grown) : (u += 0.5) {
        const steel: Color = if (u > size.long + 2) .snow else .sky;
        frame.put(pen, u, 0, if (u < 0) .sand else steel);
    }
    frame.put(pen, -4, 1, .sand);
    if (how.grown < 0.6) return;
    cloth(pen, how, frame, size);
    if (how.drops > 0) wet(pen, how, frame, size);
    if (how.saw) teeth(pen, how, frame, size);
}

/// taut: a spark on the upper end of its hem, `age` frames after it snapped
pub fn glint(pen: anytype, how: Look, age: usize) void {
    star(pen, rib_end(how, -1), 5 - @min(4, float(age)));
}

/// four rays of white, their ends sky
pub fn star(pen: anytype, at: [2]f64, long: f64) void {
    for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |way| {
        var d: f64 = 0;
        while (d <= long) : (d += 1) {
            pen.put(at[0] + way[0] * d, at[1] + way[1] * d, if (d < 3) .snow else .sky);
        }
    }
}

const Size = struct { wide: f64, deep: f64, long: f64 };

fn top_at(how: Look, size: Size, across: f64) f64 {
    const dome = 1 - @sqrt(@max(0, 1 - across * across));
    return size.long - size.deep * (dome * how.open + (1 - how.open) * @abs(across));
}

fn cloth(pen: anytype, how: Look, frame: Frame, size: Size) void {
    const hem = accents[how.level];
    var v = -size.wide;
    while (v <= size.wide) : (v += 0.5) {
        const across = v / size.wide;
        const round = (asin(across) + how.turn) / std.math.pi * panels;
        const panel = cyborg_ink.wrap(round, 1);
        const top = top_at(how, size, across);
        const low = size.long - size.deep - 1 + 2.4 * trig.sin(panel * std.math.pi) * how.open;
        const odd = cyborg_ink.wrap(@floor(round), 2) == 0;
        const lit = v * @as(f64, if (frame.x > 0.3) 1 else -1) < 0.2 * size.wide;
        var u = low;
        while (u <= top) : (u += 0.5) {
            const tone: Color = pick: {
                if (panel < 0.17) break :pick .navy;
                if (u > top - 1.4) break :pick .snow;
                if (how.level > 1 and u < low + 1.6) break :pick hem[1];
                if (how.level > 2 and odd and u < top - 3) break :pick .red;
                break :pick rose(odd, lit);
            };
            frame.put(pen, u, v, if (how.mood == .slack) dull(tone) else tone);
        }
        if (panel < 0.17 and how.open > 0.5) {
            const drip = if (how.mood == .slack) .wine else hem[0];
            for (1..1 + how.level) |k| frame.put(pen, low - float(k), v * 1.04, drip);
        }
    }
}

pub fn rose(odd: bool, lit: bool) Color {
    if (odd) return if (lit) .peach else .pink;
    return if (lit) .pink else .purple;
}

pub fn dull(tone: Color) Color {
    return switch (tone) {
        .snow, .peach, .sand, .sky => .purple,
        .pink, .red, .orange => .wine,
        .purple => .navy,
        .clear, .ink, .wine, .navy, .rust, .green, .lime, .blue => tone,
    };
}

/// the most drops a cloth holds
pub const drops_most = 5;

// a bead a drop, spread over the open cloth; shut they are run together at the tip
fn wet(pen: anytype, how: Look, frame: Frame, size: Size) void {
    const places = [drops_most]f64{ -0.1, 0.5, -0.62, 0.86, -0.92 };
    const count = @min(how.drops, places.len);
    if (how.open < 0.3) {
        const end = frame.point(size.long + 3, 0);
        const r = 1.6 + 0.35 * float(count);
        cyborg_ink.disc(pen, end[0], end[1], r, .blue, 1);
        cyborg_ink.disc(pen, end[0] - 0.4, end[1] - 0.4, r * 0.7, .sky, 1);
        cyborg_ink.disc(pen, end[0] - 0.6, end[1] - 0.6, r * 0.4, .snow, 1);
        return;
    }
    for (places[0..count]) |place| {
        bead(pen, frame.point(top_at(how, size, place) + 0.8, place * size.wide));
    }
}

const bead_rows = [5]*const [5]u8{ ".nnn.", "nwwsn", "nwssn", "nssbn", ".nnn." };

pub fn bead(pen: anytype, at: [2]f64) void {
    const x = @round(at[0]);
    const y = @round(at[1]);
    for (bead_rows, 0..) |row, j| for (row, 0..) |cell, i| {
        const tone: Color = switch (cell) {
            'n' => .navy,
            'b' => .blue,
            's' => .sky,
            'w' => .snow,
            else => continue,
        };
        pen.put(x + float(i) - 2, y + float(j) - 2, tone);
    };
}

// the rim at full spin: two commas of light that chase each other round the edge of the cloth
fn teeth(pen: anytype, how: Look, frame: Frame, size: Size) void {
    const rim = size.long - size.deep;
    const beat: usize = @intFromFloat(cyborg_ink.wrap(how.turn * 1.4, 4));
    for ([2]f64{ -1, 1 }, 0..) |way, side| {
        const long: f64 = ([4]f64{ 13, 7, 11, 5 })[(beat + side * 2) % 4];
        var d: f64 = 0;
        while (d <= long) : (d += 0.5) {
            const u = d / long;
            const fat = comma(u);
            var e: f64 = 0;
            while (e < fat) : (e += 0.5) {
                const tone = comma_tone(e, u, how.level);
                frame.put(pen, rim + 3 - d, (size.wide + e - u * u * 5) * way, tone);
            }
        }
    }
    var v = -size.wide * 0.9;
    while (v < size.wide * 0.9) : (v += 0.5) {
        const wave = cyborg_ink.wrap(v / 5 + how.turn * 3, 2);
        if (wave < 0.9) frame.put(pen, top_at(how, size, v / size.wide) + 1.2, v, .snow);
    }
}

const comma_fat = 3.4;

/// how thick a comma of light is at `u` of its length from its head
pub fn comma(u: f64) f64 {
    return comma_fat * trig.sin(@min(1, (1 - u) * 1.3) * std.math.pi / 2);
}

pub fn comma_tone(across: f64, u: f64, level: usize) Color {
    const lit: usize = @intFromFloat((across / comma_fat + u * 0.8) * 3);
    return if (lit > 1) accents[level][1] else spans[lit];
}
