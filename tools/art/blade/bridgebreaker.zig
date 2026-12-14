//! the Bridgebreaker's three looks: girder, truss, span; their smears and hits

const std = @import("std");
const paint = @import("paint.zig");
const Pen = @import("Pen.zig");
const palette = @import("palette");
const blade_room = @import("blade_room");

pub const looks = [blade_room.looks]paint.Look{
    .{ .blade = girder, .start = 5.5, .smear = smear_girder, .facet = 22, .band = 8 },
    .{ .blade = truss, .start = 5.5, .smear = smear_truss, .band = 7 },
    .{ .blade = span, .start = 5.2, .smear = smear_span, .band = 8 },
};

// Bridgebreaker 1, girder: a riveted I-beam slab (the mockup's less 1 px each side, the user
// 2026-12-07), a bolted bracket guard, a cable wrapped grip, a wedge tip, rust blooms
fn girder(uu: f32, v: f32, c: paint.Shade) palette.Color {
    if (uu < -1.5 or uu > 26) return .clear;
    if (uu < 0) return if (@abs(v) <= 1.3)
        (if (@abs(v) < 0.5 and uu > -1) .sky else .navy)
    else
        .clear;
    if (uu < 4) return if (@abs(v) <= 0.9)
        (if (@mod(uu + v, 1.4) < 0.7) .sky else .navy)
    else
        .clear;
    if (uu < 5.5) {
        if (@abs(v) > 2.7) return .clear;
        if (@abs(@abs(v) - 1.6) < 0.5 and uu > 4.3 and uu < 5.3) return .sand;
        return if (v < 0) .orange else .rust;
    }
    const t = uu - 5.5;
    if (@abs(v) > 1.9) return .clear;
    if (t > 17.2 + v * 0.75) return .clear;
    if (v > 0.95) return if (c.lit) .snow else .sky;
    if (v < -0.95) return if (c.lit) .navy else .blue;
    if (v > 0 and @mod(t, 3) < 1 and t > 0.8 and t < 15) return .sky;
    if ((t > 6 and t < 8.5 and v < 0) or (t > 12 and t < 13.2)) return .rust;
    return .blue;
}

// Bridgebreaker 2, truss: a warren truss span (the mockup's less 1 px, the user 2026-12-07),
// two chords and a zigzag of struts over a dark web
fn truss(uu: f32, v: f32, c: paint.Shade) palette.Color {
    if (uu < -1.5 or uu > 26) return .clear;
    if (uu < 0) return if (@abs(v) <= 1.3) .navy else .clear;
    if (uu < 4) return if (@abs(v) <= 0.9)
        (if (paint.fl(uu) == 1 or paint.fl(uu) == 3) .rust else .wine)
    else
        .clear;
    if (uu < 5.5) return if (@abs(v) <= 3.1) (if (v < 0) .orange else .rust) else .clear;
    const t = uu - 5.5;
    if (@abs(v) > 2.6 or t > 18.5) return .clear;
    if (t > 17.5) return if (c.lit) .sky else .blue;
    if (v > 1.5) return if (c.lit) .snow else .sky;
    if (v < -1.5) return .blue;
    const tri = @abs(@mod(t, 6) - 3) / 3;
    const strut = -1.5 + 3.0 * tri;
    if (@abs(v - strut) < 0.75) return if (@mod(t, 6) < 3) .sky else .snow;
    if (t < 1.0) return .blue;
    return .navy;
}

// Bridgebreaker 3, painted span: a red lead painted slab flaking to rust, a hammered bright
// edge, plate seams
fn span(uu: f32, v: f32, c: paint.Shade) palette.Color {
    if (uu < -1.5 or uu > 26) return .clear;
    if (uu < 0) return if (@abs(v) <= 1.4) .rust else .clear;
    if (uu < 4) return if (@abs(v) <= 1.0)
        (if (@mod(uu - v, 1.4) < 0.7) .sky else .blue)
    else
        .clear;
    if (uu < 5.2) return if (@abs(v) <= 3.4) (if (@abs(v) > 2.6) .navy else .wine) else .clear;
    const t = uu - 5.2;
    if (@abs(v) > 2.7) return .clear;
    if (t > 17.5 - @max(0, -v) * 0.8) return .clear;
    if (v > 1.7) return if (c.lit) .snow else .sky;
    if (v < -1.7) return .wine;
    if ((t > 4 and t < 5.5 and v > 0) or (t > 10 and t < 11.4 and v < 0.5)) return .orange;
    if (@abs(v) < 0.5 and @mod(t, 4) < 1) return .wine;
    return .red;
}

// a slab, the tip path faceted like girder sections, the tail cut square, a rivet trail
fn smear_girder(t: f32, d: f32, len: f32, _: i32, _: i32) palette.Color {
    if (t < 0.08) return .clear;
    const thick = 3.5 + 6.5 * std.math.pow(f32, t, 0.6);
    if (d < -0.5 or d > thick) return .clear;
    if (d < 0.6) return .snow;
    if (d < 1.7) return .sky;
    if (@abs(d - 3.8) < 0.6 and @mod(len, 4) < 1.1 and t > 0.2) return .snow;
    if (d > thick - 1.2) return .navy;
    return .blue;
}

// the truss left in the air: two solid chords and a bold zigzag of struts
fn smear_truss(t: f32, d: f32, len: f32, _: i32, _: i32) palette.Color {
    const thick = 2.0 + 5.5 * std.math.pow(f32, t, 0.8);
    if (d < -0.5 or d > thick) return .clear;
    if (d < 0.6) return .snow;
    if (d > thick - 1.0) return .navy;
    const tri = @abs(@mod(len, 6) - 3) / 3;
    const strut = 0.8 + (thick - 1.8) * tri;
    if (@abs(d - strut) < 0.8) return .navy;
    return if (t > 0.2) .sky else .clear;
}

// the slab's red smear and the snapped stay cable whipping a wavy bright line outside it
fn smear_span(t: f32, d: f32, len: f32, _: i32, _: i32) palette.Color {
    const thick = 1.5 + 6.5 * std.math.pow(f32, t, 0.8);
    const cable = -3.6 - 1.4 * @sin(len * 0.32);
    if (@abs(d - cable) < 0.6 and t > 0.08 and t < 0.95) return if (t > 0.6) .snow else .sky;
    if (d < -0.5 or d > thick or t < 0.15) return .clear;
    if (d < 0.6) return .snow;
    if (d < 1.7) return .peach;
    if (d > thick - 1.2) return .wine;
    return .red;
}

// Bridgebreaker 1: a flat heavy shock, wide arms along the ground, rubble thrown up, dust after
fn girder_hit(pen: Pen, k: u2) void {
    switch (k) {
        0 => {
            pen.box(-9, 0, 19, 1, .snow);
            pen.box(-5, -1, 11, 3, .snow);
            pen.box(-1, -4, 3, 9, .snow);
            pen.box(-12, 0, 3, 1, .sky);
            pen.box(10, 0, 3, 1, .sky);
            pen.box(-1, -6, 3, 2, .sky);
        },
        1 => {
            pen.box(-15, 0, 5, 1, .sky);
            pen.box(11, 0, 5, 1, .sky);
            pen.box(-1, -1, 3, 3, .snow);
            for ([_]i32{ -1, 1 }) |side| {
                pen.box(side * 6 - 1, -6, 2, 2, .sand);
                pen.set(side * 6, -5, .rust);
                pen.box(side * 3 - 1, -9, 2, 2, .sand);
                pen.set(side * 3, -8, .rust);
            }
        },
        else => {
            for ([_]i32{ -1, 1 }) |side| {
                pen.box(side * 8 - 1, -3, 2, 2, .rust);
                pen.box(side * 4 - 1, -5, 2, 2, .sand);
                pen.set(side * 12, 1, .peach);
            }
            pen.box(-18, 1, 3, 1, .peach);
            pen.box(16, 1, 3, 1, .peach);
        },
    }
}

const rivet_angles = [_]f32{ -150, -90, -30, 30, 90, 150 };

// Bridgebreaker 2: a hard flash and the rivets shot out of the span
fn truss_hit(pen: Pen, k: u2) void {
    switch (k) {
        0 => {
            pen.box(-1, -3, 3, 7, .snow);
            pen.box(-3, -1, 7, 3, .snow);
            for (rivet_angles) |a| {
                const q = Pen.polar(6, a);
                pen.box(q[0], q[1], 2, 2, .sky);
            }
        },
        1 => {
            pen.box(-1, -1, 2, 2, .sky);
            for (rivet_angles) |a| {
                const q = Pen.polar(10, a);
                pen.box(q[0], q[1], 2, 2, .snow);
                const near = Pen.polar(8, a);
                pen.set(near[0], near[1], .sky);
            }
        },
        else => for (rivet_angles) |a| {
            const q = Pen.polar(13, a);
            pen.box(q[0], q[1] + 2, 2, 1, .blue);
        },
    }
}

const crack = [_][2]i32{ .{ -7, -6 }, .{ -2, -2 }, .{ -4, 1 }, .{ 2, 3 }, .{ 0, 5 }, .{ 7, 7 } };

const flakes = [_][2]i32{ .{ 5, -5 }, .{ -7, 4 }, .{ 8, 1 }, .{ -3, -7 }, .{ 2, 8 } };

// Bridgebreaker 3: a crack snapping across the target and red paint flakes, stronger than the
// mockup's (the user 2026-12-07): a flash at its heart, five flakes a frame flying out
fn span_hit(pen: Pen, k: u2) void {
    switch (k) {
        0 => {
            for (crack[0 .. crack.len - 1], crack[1..]) |a, z| {
                pen.seg(a, z, .snow);
                pen.seg(.{ a[0] + 1, a[1] }, .{ z[0] + 1, z[1] }, .peach);
            }
            pen.box(-1, -1, 3, 3, .snow);
            for (flakes) |f| pen.box(f[0], f[1], 2, 1, .red);
        },
        1 => {
            for (crack[0 .. crack.len - 1], crack[1..]) |a, z| {
                pen.seg(a, z, .sky);
                pen.seg(.{ a[0] + 1, a[1] }, .{ z[0] + 1, z[1] }, .red);
            }
            for (flakes, 0..) |f, i| {
                const color: palette.Color = if (i % 2 == 0) .red else .wine;
                pen.box(@divTrunc(f[0] * 3, 2), @divTrunc(f[1] * 3, 2), 2, 1, color);
            }
            pen.set(10, 2, .sand);
            pen.set(-10, -2, .sand);
        },
        else => {
            for (flakes, 0..) |f, i| {
                pen.box(f[0] * 2, f[1] * 2 + 2, 2, 1, if (i % 2 == 0) .red else .wine);
            }
            pen.set(1, 0, .red);
        },
    }
}

/// frame k of the hit of a look of `level`
pub fn hit(pen: Pen, level: blade_room.Look, k: u2) void {
    switch (level) {
        0 => girder_hit(pen, k),
        1 => truss_hit(pen, k),
        else => span_hit(pen, k),
    }
}
