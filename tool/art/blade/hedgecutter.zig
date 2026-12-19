//! the Hedgecutter's three looks: hook, slasher, sawback; their smears and hits

const std = @import("std");
const paint = @import("paint.zig");
const art_hash = @import("../hash.zig");
const Pen = @import("Pen.zig");
const palette = @import("palette");
const blade_room = @import("blade_room");

pub const looks = [blade_room.looks]paint.Look{
    .{ .blade = hook, .start = 4, .smear = smear_hook },
    .{ .blade = slasher, .start = 4.5, .smear = smear_slash, .facet = 33 },
    .{ .blade = sawback, .start = 4, .smear = smear_saw },
};

// Hedgecutter 1, billhook: twine grip, brass ferrule, rust body, honed edge, hooked tip, two
// notches in the spine
fn hook(uu: f32, v: f32, c: paint.Shade) palette.Color {
    if (uu < -1.2 or uu > 15) return .clear;
    if (uu < 0) return if (@abs(v) <= 1.0) (if (c.lit) .orange else .rust) else .clear;
    if (uu < 3) return if (@abs(v) <= 0.7) (if (paint.fl(uu) == 1) .sand else .wine) else .clear;
    if (uu < 4) return if (@abs(v) <= 1.3) (if (v < 0) .orange else .rust) else .clear;
    const t = uu - 4;
    const curl: f32 = if (t > 6) 0.24 * (t - 6) * (t - 6) else 0;
    const half: f32 = if (t < 7.5) 1.6 else 1.6 - (t - 7.5) * 0.34;
    if (t > 10.6 or half < 0.3) return .clear;
    const dv = v - curl;
    if (@abs(dv) > half) return .clear;
    const spine = dv < -half + 1.0;
    if (spine and ((t >= 3 and t < 3.9) or (t >= 6 and t < 6.9))) return .clear;
    if (dv > half - 1.0) return if (c.lit or c.hone) .snow else .sky;
    if (spine) return .wine;
    if (paint.fl(t) == 2 or paint.fl(t) == 5) return .orange;
    return .rust;
}

// Hedgecutter 2, wire slasher: a post handle, a barbed wire knot for a guard, a broad square
// tipped blade with fence wire coiled round its root
fn slasher(uu: f32, v: f32, c: paint.Shade) palette.Color {
    if (uu < -0.8 or uu > 16) return .clear;
    if (uu < 3.5) return if (@abs(v) <= 0.8) (if (uu < 0.6 or v < 0) .sand else .rust) else .clear;
    if (uu < 4.5) return if (@abs(v) <= 2.4) (if (@abs(v) > 1.5) .sky else .navy) else .clear;
    const t = uu - 4.5;
    if (v < -1.6 or v > 1.9) return .clear;
    if (t > 10.8 - 0.9 * @max(0, -v - 0.2)) return .clear;
    if (t < 4.2 and @mod(t + v * 0.9, 1.5) < 0.75) return if (c.lit) .snow else .sky;
    if (v > 1.0) return if (c.lit or c.hone) .snow else .sky;
    if (v < -0.7) return .wine;
    if (paint.fl(t) == 6 or paint.fl(t) == 9) return .orange;
    return .rust;
}

// Hedgecutter 3, saw back: a leaf shaped chopper, its back worn into teeth by wire and bramble
fn sawback(uu: f32, v: f32, c: paint.Shade) palette.Color {
    if (uu < -1 or uu > 17) return .clear;
    if (uu < 0) return if (@abs(v) <= 0.9) .rust else .clear;
    if (uu < 3) return if (@abs(v) <= 0.7) .wine else .clear;
    if (uu < 4) return if (@abs(v) <= 2.2) (if (v < 0) .orange else .rust) else .clear;
    const t = uu - 4;
    if (t > 12) return .clear;
    var edge: f32 = 1.3 + 0.13 * t;
    if (t > 9) edge = (1.3 + 0.13 * 9) * (1 - ((t - 9) / 3) * ((t - 9) / 3));
    var back: f32 = -1.3;
    if (t > 10) back = -1.3 + (t - 10) * 0.9;
    if (v > edge or v < back - 1.3) return .clear;
    if (v < back) {
        if (t >= 1 and t < 9.5 and @mod(t, 2.2) < 1.1) return if (c.lit) .snow else .sky;
        return .clear;
    }
    if (v > edge - 1.0) return if (c.lit or c.hone) .snow else .sky;
    if (v < back + 0.9) return .wine;
    if (paint.fl(t) == 3 or paint.fl(t) == 7) return .orange;
    return .rust;
}

// a warm crescent, the honed edge its bright rim, a hooked beak at the head, the tail breaking
// into rust dust
fn smear_hook(t: f32, d: f32, len: f32, x: i32, yy: i32) palette.Color {
    var thick = 0.8 + 4.6 * std.math.pow(f32, t, 1.3);
    if (len < 4.5) thick += 2.4 * (1 - len / 4.5);
    if (d < -0.5 or d > thick) return .clear;
    if (t < 0.4) {
        if (art_hash.at(@divFloor(x, 2), @divFloor(yy, 2), 0) % 3 != 0) return .clear;
        return if (d < 1.5) .orange else .rust;
    }
    if (d < 0.6) return .snow;
    if (d < 1.7) return .sand;
    if (d < 3.0) return .orange;
    return .rust;
}

// a bright cut line and the fence wire whipping behind it in loose coils
fn smear_slash(t: f32, d: f32, len: f32, _: i32, _: i32) palette.Color {
    const thick = 1.2 + 4.6 * std.math.pow(f32, t, 0.8);
    const amp = thick / 2 + 0.4;
    const wire = thick / 2 + amp * @sin(len * 0.75);
    const slope = amp * 0.75 * @cos(len * 0.75);
    const on_wire = @abs(d - wire) < 0.65 * @sqrt(1 + slope * slope);
    if (t < 0.3) return if (on_wire and t > 0.06) .sky else .clear;
    if (d < -0.5 or d > thick) return .clear;
    if (on_wire) return .blue;
    if (d < 0.6) return .snow;
    return .sky;
}

// a dark steel band with white saw teeth biting inward, a spark off every tooth
fn smear_saw(t: f32, d: f32, len: f32, _: i32, _: i32) palette.Color {
    const thick = 1.2 + 3.4 * std.math.pow(f32, t, 0.8);
    const phase = @mod(len, 4.0);
    const tooth: f32 = if (t > 0.2) @max(0, 3.2 - phase * 1.6) else 0;
    if (d < -0.5 or d > thick + tooth + 0.6) return .clear;
    if (d > thick + tooth - 0.4) return if (phase < 0.8 and t > 0.35 and tooth > 2.2)
        .orange
    else
        .snow;
    if (d > thick) return .snow;
    if (d < 0.6) return .snow;
    if (d < 1.6) return .orange;
    if (d > thick - 1.0) return .wine;
    return .rust;
}

// Hedgecutter 1: a hooked tear and warm sparks, rust flakes falling after
fn hook_hit(pen: Pen, k: u2) void {
    switch (k) {
        0 => {
            pen.ring(5, -70, 190, .snow);
            pen.ring(4, -70, 190, .snow);
            pen.ring(3, -40, 160, .sand);
            for ([_]f32{ -30, 35 }) |a| pen.ray(7, 10, a, .orange);
            pen.ray(7, 9, 100, .orange);
        },
        1 => {
            pen.ring(6, -50, 150, .sand);
            for ([_]f32{ -30, 35 }) |a| pen.ray(10, 12, a, .orange);
            pen.box(-6, 6, 2, 1, .rust);
            pen.box(8, -2, 1, 2, .rust);
        },
        else => {
            pen.box(-7, 9, 2, 1, .rust);
            pen.box(9, 2, 1, 2, .rust);
            pen.set(13, 3, .orange);
        },
    }
}

// Hedgecutter 2: the wire's twang, a zigzag snapping straight
fn slash(pen: Pen, k: u2) void {
    switch (k) {
        0 => {
            pen.zig(0, 9, 3, .snow);
            pen.zig(1, 9, 3, .sky);
            pen.ray(11, 13, 0, .sand);
            pen.ray(11, 13, 180, .sand);
        },
        1 => {
            pen.zig(0, 12, 1, .sky);
            pen.set(15, -1, .sand);
            pen.set(-15, 1, .sand);
        },
        else => {
            pen.set(17, -1, .sand);
            pen.set(-17, 2, .sky);
        },
    }
}

// Hedgecutter 3: a bite, a row of teeth flashing, sparks thrown down off them
fn saw(pen: Pen, k: u2) void {
    switch (k) {
        0 => {
            var t: i32 = -6;
            while (t <= 6) : (t += 4) {
                pen.seg(.{ t - 2, 1 }, .{ t, -2 }, .snow);
                pen.seg(.{ t, -2 }, .{ t + 2, 1 }, .snow);
            }
            pen.seg(.{ -8, 2 }, .{ 8, 2 }, .sky);
            for ([_]f32{ 60, 100, 140 }) |a| pen.ray(5, 8, a, .orange);
        },
        1 => {
            var t: i32 = -6;
            while (t <= 6) : (t += 4) pen.set(t, -2, .sky);
            pen.ray(9, 11, 60, .orange);
            pen.ray(9, 11, 100, .orange);
            pen.ray(9, 11, 140, .sand);
        },
        else => {
            pen.set(7, 12, .orange);
            pen.set(-5, 13, .rust);
        },
    }
}

/// frame k of the hit of a look of `level`
pub fn hit(pen: Pen, level: blade_room.Look, k: u2) void {
    switch (level) {
        0 => hook_hit(pen, k),
        1 => slash(pen, k),
        else => saw(pen, k),
    }
}
