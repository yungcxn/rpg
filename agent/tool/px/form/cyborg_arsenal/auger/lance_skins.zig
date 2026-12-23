//! what the lance is made of by level: three sets, all inside the one outline

const std = @import("std");
const kit = @import("../kit.zig");
const twist = @import("twist.zig");

const Color = kit.Color;
const pi = std.math.pi;

/// the plain thread; a shell that opens on its light; another matter; heads against each other
pub const Skin = enum { thread, shell, matter, heads };

pub const Spot = struct {
    /// 0 at the collar, 1 at the tip
    part: f64,
    v: f64,
    half: f64,
    turn: f64,
    heat: f64,
    lit: bool,

    /// the angle on the cone that faces us here
    fn round(s: Spot) f64 {
        return std.math.asin(std.math.clamp(s.v / (s.half + 0.9), -1, 1));
    }
};

pub fn tone(skin: Skin, level: usize, s: Spot) Color {
    return switch (skin) {
        .thread => unreachable,
        .shell => shell(level, s),
        .matter => switch (level) {
            0 => studs(s),
            1 => gem(s),
            else => storm(s),
        },
        .heads => heads(level, s),
    };
}

/// how far a spot is round from the edge of a flute that winds `turns` times to the tip
fn wound(s: Spot, turns: f64, gap: f64, turn: f64) f64 {
    return @mod(turns * kit.tau * std.math.pow(f64, s.part, 1.3) - turn - s.round() * 1.25, gap);
}

/// level 1 a shell with one slit, level 2 half open, level 3 three ribs round a bare heart
fn shell(level: usize, s: Spot) Color {
    const ramp = twist.threads[level];
    const gap = ([3]f64{ kit.tau, pi, kit.tau / 3.0 })[level];
    const share = ([3]f64{ 0.27, 0.52, 0.7 })[level];
    const turns = ([3]f64{ 1.5, 0.95, 0.6 })[level];
    const at = wound(s, turns, gap, s.turn) / gap;
    const deep = @abs(s.v) / (s.half + 0.4);
    if (at < share) {
        // light has no surface: it is whitest in the middle of the cone, whatever turns over it
        const white = ([3]f64{ 0.3, 0.42, 0.55 })[level] + 0.12 * s.heat;
        return ramp[twist.tier(deep, &.{ white, 0.8 })];
    }
    const edge = 0.9 / (s.half * gap) + 0.02;
    if (at > 1 - edge or at < share + edge * 0.7) return .ink;
    return if (s.lit and deep > 0.35) .blue else .navy;
}

/// iron set with picks of brass light, in rows that stand between each other
fn studs(s: Spot) Color {
    const ramp = twist.threads[0];
    const rows = 4;
    const along = (1 - std.math.pow(f64, 1 - s.part, 1.25)) * rows;
    const row = @floor(along);
    const third: f64 = kit.tau / 3.0;
    const shift = if (@mod(row, 2) == 0) @as(f64, 0) else third / 2;
    const at = @mod(s.round() * 1.15 + s.turn + shift, third) - third / 2;
    const x = (along - row - 0.5) * 5.4;
    const y = at * (s.half + 0.8);
    // a pick points at the tip: a wedge, white where it cuts
    const wedge = @abs(y) + (x + 2) * 0.55;
    if (x > -2 and wedge < 2.5) return ramp[if (x > 0.6) 0 else twist.tier(y, &.{0.4}) + 1];
    if (x > -2.6 and wedge < 3.4 and y > 0) return .ink;
    if (x < -2.2) return .ink;
    return if (s.lit) .blue else .navy;
}

/// one cut stone: flat faces, each of one tone, that flash as they come round to the light
fn gem(s: Spot) Color {
    const ramp = twist.threads[1];
    const rows = 2.4;
    const along = (1 - std.math.pow(f64, 1 - s.part, 1.3)) * rows;
    const row = @floor(along);
    const inside = along - row;
    const wide: f64 = kit.tau / 3.0;
    const angle = s.round() + s.turn * 1.0 + @mod(row, 2) * wide / 2;
    const cell = @mod(angle, wide) / wide;
    // a kite in the middle of its cell, two darker wings beside it
    const past = 1 - @abs(inside - 0.45) * 1.7 - @abs(cell - 0.5) * 2;
    const kite = past > 0;
    if (@abs(past) < 0.16 and s.half > 2) return ramp[if (s.lit) 0 else 3];
    const middle = s.round() - (cell - 0.5) * wide;
    const facing = @cos(middle + 0.75) + (if (kite) @as(f64, 0.35) else -0.45);
    return ramp[twist.tier(-facing, &.{ -1.26, -0.6, 0.15 })];
}

/// dark glass, a storm shut in: three bolts from collar to tip, blue light round them
fn storm(s: Spot) Color {
    const ramp = twist.threads[2];
    var near: f64 = 9;
    for (0..3) |k| {
        const zig = @abs(@mod(s.part * 3.2 + kit.float(k) * 0.37, 1) - 0.5) * 4 - 1;
        const on = -s.turn + kit.float(k) * kit.tau / 3 + zig * 0.5 + s.part * 1.5;
        const off = @mod(s.round() * 1.15 - on + pi, kit.tau) - pi;
        near = @min(near, @abs(off) * (s.half + 0.6));
    }
    if (near < 0.85) return ramp[0];
    if (near < 1.5 + 0.3 * s.heat) return ramp[1];
    if (near < 2.3) return ramp[2];
    // the glass itself: one still glint along its upper side
    const deep = s.v / (s.half + 0.4);
    return if (s.lit and @abs(deep) > 0.5 and @abs(deep) < 0.85) .blue else .ink;
}

/// a head a level, each with flutes that lean against its neighbour's and turns the other way
fn heads(level: usize, s: Spot) Color {
    const ramp = twist.threads[level];
    const count = kit.float(level + 1);
    const along = (1 - std.math.pow(f64, 1 - s.part, 1.2)) * count;
    const head = @min(count - 1, @floor(along));
    const inside = along - head;
    const px = inside * 21 / count;
    if (head > 0 and px < 1) return .ink;
    if (head > 0 and px < 2) return ramp[0];
    const way: f64 = if (@mod(head, 2) == 0) 1 else -1;
    const lean = way * inside * 2.4 / count * 1.5;
    const at = @mod(s.round() * 1.1 - lean + way * s.turn, kit.tau / 3.0) / (kit.tau / 3.0);
    if (at < 0.36) return ramp[if (at < 0.13) 0 else 1];
    if (at < 0.48) return ramp[2];
    if (at > 0.9) return .ink;
    return if (s.lit) .blue else .navy;
}
