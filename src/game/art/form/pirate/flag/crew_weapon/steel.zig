//! the crew's sabre, pike and axe: one drawing each, turned to its angle, by level

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const Scratch = @import("../../../cyborg/Scratch.zig");
const pirate_crew_pack = @import("../../crew_pack.zig");

const Color = palette.Color;

/// the fist it lies in, the way it points (0 ahead, 90 down)
pub const Held = struct {
    at: [2]f64,
    degrees: f64,
    level: u2,

    pub fn way(held: Held) [2]f64 {
        const turned = std.math.degreesToRadians(held.degrees);
        return .{ trig.cos(turned), trig.sin(turned) };
    }
};

/// the light side of the steel, its middle, its shade, its fittings, by level
const tones = [pirate_crew_pack.levels][4]Color{
    .{ .orange, .orange, .rust, .wine },
    .{ .snow, .sky, .blue, .sand },
    .{ .snow, .sand, .orange, .sand },
};

/// what of its own space, along and across it, holds px of it
const Box = struct { along: [2]f64, across: [2]f64 };

fn box_of(who: pirate_crew_pack.Man) Box {
    return switch (who) {
        .sabre => .{ .along = .{ -3.5, 20 }, .across = .{ -7.2, 3.7 } },
        .pike => .{ .along = .{ -12, 29 }, .across = .{ -4.7, 6.5 } },
        .axe => .{ .along = .{ -8, 27 }, .across = .{ -5.7, 8.1 } },
    };
}

pub fn draw(pen: anytype, scratch: *Scratch, who: pirate_crew_pack.Man, held: Held) void {
    const way = held.way();
    const box = box_of(who);
    const far = 32;
    scratch.begin(.{ held.at[0] - far, held.at[1] - far }, .{ 2 * far + 1, 2 * far + 1 });
    var y: f64 = 1 - far;
    while (y < far) : (y += 1) {
        var ends = [2]f64{ 1 - far, far - 1 };
        // along = x cos + y sin, across = y cos - x sin: what of the row lies in the box
        within(&ends, way[0], box.along, y * way[1]);
        within(&ends, -way[1], box.across, y * way[0]);
        var x = @floor(ends[0]);
        while (x <= ends[1] + 1) : (x += 1) {
            const along = x * way[0] + y * way[1];
            const across = -x * way[1] + y * way[0];
            const color = switch (who) {
                .sabre => sabre(held.level, along, across),
                .pike => pike(held.level, along, across),
                .axe => axe(held.level, along, across),
            } orelse continue;
            const at = [2]f64{ held.at[0] + x, held.at[1] + y };
            // its own dark px get no edge
            if (color == .ink) pen.put(at[0], at[1], .ink) else scratch.put(at[0], at[1], color);
        }
    }
    scratch.lay(pen, .ink, std.math.inf(f64));
}

// the ends of x drawn in to where `least <= x * slope + offset <= most`
fn within(ends: *[2]f64, slope: f64, bounds: [2]f64, offset: f64) void {
    if (@abs(slope) < 1e-6) {
        if (offset < bounds[0] - 1 or offset > bounds[1] + 1) ends[1] = ends[0] - 2;
        return;
    }
    const a = (bounds[0] - offset) / slope;
    const b = (bounds[1] - offset) / slope;
    ends.* = .{ @max(ends[0], @min(a, b)), @min(ends[1], @max(a, b)) };
}

// 1 short, rusty, bitten; 2 a clean cutlass; 3 broad, its back on fire
fn sabre(level: u2, u: f64, across: f64) ?Color {
    const lit, const middle, const shade, const fitting = tones[level - 1];
    const l: usize = level - 1;
    const long = ([3]f64{ 15, 18, 20 })[l];
    if (u >= -3.5 and u < 0 and @abs(across) <= 0.9) return .rust;
    if (u >= 0 and u < 1.6) {
        if (@abs(across) > ([3]f64{ 2, 3, 3.6 })[l]) return null;
        return if (level > 1) fitting else .rust;
    }
    if (level > 1 and u >= -3 and u < 0 and across > 1.6 and across <= 3) return fitting;
    if (u < 1.6 or u > long) return null;
    const k = u / long;
    const v = across + ([3]f64{ 2.2, 3.2, 3.6 })[l] * k * k;
    const swell = trig.sin(@min(1, k * 1.15) * std.math.pi * 0.62);
    var wide = if (k < 0.8)
        ([3]f64{ 1.2, 1.5, 1.8 })[l] + ([3]f64{ 0.8, 1.1, 1.7 })[l] * swell
    else
        ([3]f64{ 2, 2.6, 3.4 })[l] * (1 - k) / 0.2;
    const notch = switch (@as(u8, @intFromFloat(u))) {
        6, 7, 11 => true,
        else => false,
    };
    if (level == 1 and v > 0 and notch) wide -= 1.3;
    if (@abs(v) > wide) return null;
    if (v > wide - 1.25) return lit;
    if (level == 3 and @abs(v) < 0.7 and u > 3 and u < long * 0.7) return fitting;
    return if (v > -wide + 1.1) middle else shade;
}

// 2 a boarding pike; 3 a halberd
fn pike(level: u2, u: f64, v: f64) ?Color {
    const lit, const middle, const shade, const fitting = tones[level - 1];
    if (u > -12 and u < 20 and @abs(v) <= 0.6) {
        if (level == 3 and every(u + 20, 8)) return fitting;
        const band = every(u, 6);
        if (level == 3) return if (band) .ink else .wine;
        return if (band) .wine else .rust;
    }
    if (u >= 19 and u < 21 and @abs(v) <= 1.8) return fitting;
    if (u >= 21 and u < 29 and @abs(v) <= 2.4 * (29 - u) / 8) return if (v < 0) lit else middle;
    if (level < 3) return null;
    const slant = @abs(u - 17.5) * 0.7;
    if (u > 14 and u < 20.5 and v > 0.6 and v < 6.4 - slant) {
        if (v > 4.6 - slant) return lit;
        return if (v > 2) middle else shade;
    }
    const hook = u > 15.5 and u < 19 and v > -4.6 + @abs(u - 17.2) * 1.8 and v < -0.6;
    return if (hook) middle else null;
}

// 3 a great axe with two edges, the fore one the bigger
fn axe(level: u2, u: f64, v: f64) ?Color {
    const lit, const middle, const shade, const fitting = tones[level - 1];
    const off = @abs(u - 18.5);
    if (u > 13 and u < 24 and v > 0 and v < 8 - off * 0.5 and off < 1.6 + v * 0.56) {
        if (v > 5.8 - off * 0.4) return lit;
        return if (v > 3.2) middle else shade;
    }
    if (u > 14 and u < 23 and v > -5.6 and v <= 0 and off < 1.4 - v * 0.6) {
        if (v < -4.2) return lit;
        return if (v < -2) middle else shade;
    }
    if (u > 17.4 and u < 19.6 and @abs(v) < 1.2) return fitting;
    if (u >= 24 and u < 27 and @abs(v) < (27 - u) * 0.6) return fitting;
    if (u <= -8 or u >= 24 or @abs(v) > 0.9) return null;
    if (every(u + 20, 9)) return fitting;
    return if (v > 0) .wine else .rust;
}

// the px of `u` toward 0 is a whole number of `step`s
fn every(u: f64, comptime step: i32) bool {
    return @rem(@as(i32, @intFromFloat(u)), step) == 0;
}

test "the box of each weapon holds all of its px" {
    const t = std.testing;
    for (std.enums.values(pirate_crew_pack.Man)) |who| {
        const box = box_of(who);
        const levels = pirate_crew_pack.levels + 1;
        for (who.from_level()..levels) |level| for (0..240) |i| for (0..160) |j| {
            const u = -20 + @as(f64, @floatFromInt(i)) / 4;
            const v = -20 + @as(f64, @floatFromInt(j)) / 4;
            const inside = u >= box.along[0] and u <= box.along[1] and
                v >= box.across[0] and v <= box.across[1];
            const color = switch (who) {
                .sabre => sabre(@intCast(level), u, v),
                .pike => pike(@intCast(level), u, v),
                .axe => axe(@intCast(level), u, v),
            };
            if (color != null) try t.expect(inside);
        };
    }
}
