//! the Shears' three looks: the split half, the needle, the spring; smears and hits

const std = @import("std");
const paint = @import("paint.zig");
const art_hash = @import("../hash.zig");
const Pen = @import("Pen.zig");
const palette = @import("palette");
const blade_room = @import("blade_room");

pub const looks = [blade_room.looks]paint.Look{ shear_look(0), shear_look(1), shear_look(2) };

// Shears (kb/design/weapons.txt blade levels): half a sheep shear, the
// spring bow's half curled back behind the hand as its guard. 1 the split half, a flat
// triangle; 2 ground to a needle, red thread on the grip, a fleece tuft in the bow; 3 the needle
// grown long and broad, both edges live, the bow ground into a hooked second edge, a gleam
// running down it
fn shear_look(comptime level: blade_room.Look) paint.Look {
    return .{
        .blade = switch (level) {
            0 => split_shear,
            1 => needle_shear,
            else => spring_shear,
        },
        .start = 1,
        .smear = switch (level) {
            0 => smear_snip,
            1 => smear_fleece,
            else => smear_jaw,
        },
        .lead = @floatFromInt(level + 1),
        .band = if (level == 2) 4 else 3,
    };
}

// the spring bow's half: a ring arc behind the hand, open toward the blade on the spine side
fn bow(uu: f32, v: f32, radius: f32, sharp: bool) palette.Color {
    const cu: f32 = -2.0;
    const cv: f32 = -radius + 0.6;
    const d = @sqrt(paint.sq(uu - cu) + paint.sq(v - cv));
    if (d < radius - 1.1 or d > radius) return .clear;
    if (uu > cu + 0.4 and v < cv) return .clear;
    if (sharp and d > radius - 0.55 and uu < cu) return .snow;
    return if (uu < cu) .blue else .navy;
}

fn grip(uu: f32, v: f32, threaded: bool) palette.Color {
    if (uu <= -2 or uu > 1 or v < -1 or v >= 0.6) return .clear;
    if (threaded) return if (@mod(paint.fl(uu), 2) == 0) .red else .wine;
    return if (paint.fl(uu) == -1) .sand else .rust;
}

fn fleece(uu: f32, v: f32, at: [2]f32, size: f32, squash: f32, split: f32) palette.Color {
    const fu = uu + at[0];
    const fv = v + at[1];
    if (paint.sq(fu) + paint.sq(fv) * squash >= size) return .clear;
    return if (fv < split) .snow else .sand;
}

// each point is kept a px row wide to its end (the blade is sampled on whole px)
fn split_shear(uu: f32, v: f32, _: paint.Shade) palette.Color {
    if (uu > 1 and uu < 11) {
        const t = (uu - 1) / 10;
        const edge = @max(-0.9 + 2.9 * (1 - t), 0.3);
        if (v > -1.0 and v < edge) {
            if (v > edge - 0.9) return .snow;
            return if (v < -0.2) .blue else .sky;
        }
    }
    const k = bow(uu, v, 2.4, false);
    if (k != .clear) return k;
    return grip(uu, v, false);
}

fn needle_shear(uu: f32, v: f32, c: paint.Shade) palette.Color {
    if (uu > 1 and uu < 13.5) {
        const t = (uu - 1) / 12.5;
        const edge = @max(-0.8 + 2.2 * (1 - t * t), 0.2);
        if (v > -0.9 and v < edge) {
            if (v > edge - 0.9) return if (c.lit or c.hone) .snow else .sky;
            return if (v < -0.1) .blue else .sky;
        }
    }
    const tuft = fleece(uu, v, .{ 3.6, 2.4 }, 3.2, 1.4, 0);
    if (tuft != .clear) return tuft;
    const k = bow(uu, v, 2.6, false);
    if (k != .clear) return k;
    return grip(uu, v, true);
}

fn spring_shear(uu: f32, v: f32, c: paint.Shade) palette.Color {
    if (uu > 1 and uu < 15) {
        const t = (uu - 1) / 14;
        const edge = @max(-1.3 + 3.4 * (1 - t * t), 0.2);
        if (v > -1.3 and v < edge) {
            const gleam = @as(f32, @floatFromInt(c.tick % 14)) + 1;
            if (@abs(uu - gleam) < 0.6) return .snow;
            if (v > edge - 0.9 or v < -0.7) return .snow;
            return .sky;
        }
    }
    const tuft = fleece(uu, v, .{ 4.2, 2.8 }, 5, 1.3, -0.3);
    if (tuft != .clear) return tuft;
    const k = bow(uu, v, 3.3, true);
    if (k != .clear) return k;
    return grip(uu, v, true);
}

// 1: a short steel sliver off the blade's arc
fn smear_snip(t: f32, d: f32, _: f32, _: i32, _: i32) palette.Color {
    const thick = 0.8 + 2.6 * t;
    if (d < -0.3 or d > thick or t < 0.2) return .clear;
    if (d < 0.8) return .snow;
    if (d < 2) return .sky;
    return .blue;
}

// 2: the sliver, fleece shed off its tail
fn smear_fleece(t: f32, d: f32, _: f32, x: i32, yy: i32) palette.Color {
    if (t < 0.55 and d > -3.5 and d < 1) {
        const noise = art_hash.at(@divFloor(x, 2), @divFloor(yy, 2), 0);
        if (noise % 5 == 0) return if (noise % 2 == 0) .snow else .sand;
    }
    const thick = 0.6 + 2.0 * t;
    if (d < -0.3 or d > thick or t < 0.3) return .clear;
    return if (d < 0.8) .snow else .sky;
}

// 3: a jaw, a bright crescent closing to a snap at its head, more fleece shed off its tail
fn smear_jaw(t: f32, d: f32, len: f32, x: i32, yy: i32) palette.Color {
    if (t < 0.6 and d > -4 and d < 0.5) {
        const noise = art_hash.at(@divFloor(x, 2), @divFloor(yy, 2), 0);
        if (noise % 4 == 0) return if (noise % 2 == 0) .snow else .sand;
    }
    var thick = 0.7 + 2.8 * std.math.pow(f32, t, 1.4);
    if (len < 2.5) thick += 2.0;
    if (d < -0.5 or d > thick or t < 0.2) return .clear;
    if (d < 0.9) return .snow;
    if (d < 2.0) return .sky;
    return .blue;
}

// Shears 1: a snip, two edges closing on the contact
fn snip(pen: Pen, k: u2) void {
    switch (k) {
        0 => {
            pen.seg(.{ -5, -4 }, .{ 0, 0 }, .snow);
            pen.seg(.{ -5, 4 }, .{ 0, 0 }, .snow);
        },
        1 => {
            pen.seg(.{ -6, -1 }, .{ 2, 0 }, .snow);
            pen.seg(.{ -6, 1 }, .{ 2, 0 }, .sky);
            pen.box(4, -3, 1, 2, .sky);
        },
        else => {
            pen.box(6, -4, 1, 2, .blue);
            pen.box(3, 3, 1, 2, .blue);
        },
    }
}

// Shears 2: an x cut, fleece tufts flying
fn cross(pen: Pen, k: u2) void {
    switch (k) {
        0 => {
            pen.seg(.{ -4, -4 }, .{ 4, 4 }, .snow);
            pen.seg(.{ -4, 4 }, .{ 4, -4 }, .snow);
            pen.seg(.{ -3, -4 }, .{ 4, 3 }, .sky);
        },
        1 => {
            pen.seg(.{ -5, -5 }, .{ 5, 5 }, .sky);
            pen.seg(.{ -5, 5 }, .{ 5, -5 }, .sky);
            pen.puff(5, -7, .snow, .sand);
            pen.puff(-7, -4, .snow, .sand);
            pen.puff(6, 4, .snow, .sand);
        },
        else => {
            pen.puff(7, -6, .snow, .sand);
            pen.puff(-9, -1, .snow, .sand);
            pen.puff(8, 7, .sand, .sand);
        },
    }
}

// Shears 3: cut twice, one deep slash and a second beside it, fleece thrown off
fn deep(pen: Pen, k: u2) void {
    switch (k) {
        0 => {
            pen.seg(.{ -5, -5 }, .{ 4, 4 }, .snow);
            pen.seg(.{ -4, -5 }, .{ 5, 4 }, .snow);
            pen.ray(6, 9, -45, .sky);
        },
        1 => {
            pen.seg(.{ -5, -5 }, .{ 4, 4 }, .sky);
            pen.seg(.{ -2, -7 }, .{ 7, 2 }, .snow);
            pen.seg(.{ -1, -7 }, .{ 8, 2 }, .snow);
            const beside: Pen = .{ .grid = pen.grid, .c = .{ pen.c[0] + 2, pen.c[1] - 2 } };
            beside.ray(7, 10, 45, .snow);
            beside.ray(7, 10, -100, .sky);
            pen.puff(8, -8, .snow, .sand);
            pen.puff(-8, -3, .snow, .sand);
        },
        else => {
            pen.seg(.{ -2, -7 }, .{ 7, 2 }, .blue);
            pen.puff(10, -7, .snow, .sand);
            pen.puff(-10, -1, .sand, .sand);
        },
    }
}

/// frame k of the hit of a look of `level`
pub fn hit(pen: Pen, level: blade_room.Look, k: u2) void {
    switch (level) {
        0 => snip(pen, k),
        1 => cross(pen, k),
        else => deep(pen, k),
    }
}
