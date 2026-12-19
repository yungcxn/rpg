//! Shepherd's Reach's three crook looks, the wool, peal and ribbon smears and hits

const std = @import("std");
const paint = @import("paint.zig");
const art_hash = @import("../hash.zig");
const Pen = @import("Pen.zig");
const palette = @import("palette");
const blade_room = @import("blade_room");

pub const looks = [blade_room.looks]paint.Look{ reach_look(0), reach_look(1), reach_look(2) };

// Shepherd's Reach (kb/design/weapons.txt blade levels): a herder's long ash
// staff, u 0 at the fore hand, the haft running back through the rear one; the crook on the
// leading side (+v), so it hangs under a levelled Reach and hits first in a strike. 1 the plain
// crook, its hook ground sharp, a short spike forged on; 2 a bigger crook with a brass herd bell
// in it, a leaf blade, cord where the hands go; 3 a long bright leaf blade forged into the
// crook, the bell kept, the herd's red ribbon streaming back from the collar
fn reach_look(comptime level: blade_room.Look) paint.Look {
    return .{
        .blade = switch (level) {
            0 => plain_crook,
            1 => bell_crook,
            else => leaf_crook,
        },
        .start = reach_collar,
        .smear = switch (level) {
            0 => smear_wool,
            1 => smear_peal,
            else => smear_ribbon,
        },
        .lead = 2,
        // the flash alone but for the ribbon's whip
        .band = if (level == 2) 6 else 0,
        .cone = switch (level) {
            0 => .{ .snow, .sand },
            1 => .{ .sand, .orange },
            else => .{ .snow, .sky },
        },
    };
}

// u where the iron meets the haft: a shortened spec shortens only past it
const reach_collar = 11;

const reach_butt = -13;

fn staff(uu: f32, v: f32, c: paint.Shade) palette.Color {
    if (uu < reach_butt or uu > reach_collar or v < -1 or v >= 1) return .clear;
    return if ((v >= 0) == c.lit) .sand else .rust;
}

// the crook's hook: a ring past the haft's end, open back toward the hand
fn crook(uu: f32, v: f32, at: f32, radius: f32) palette.Color {
    const side = radius - 0.3;
    const d = @sqrt(paint.sq(uu - at) + paint.sq(v - side));
    if (d < radius - 1.15 or d > radius) return .clear;
    if (uu < at - 0.6 and v > side) return .clear;
    if (d > radius - 0.6 and uu > at - 0.5) return .snow;
    return if (v > side) .blue else .navy;
}

// a brass herd bell, its mouth dark, its short cord up into the hook
fn herd_bell(uu: f32, v: f32, at: [2]f32) palette.Color {
    const bu = uu - at[0];
    const bv = v - at[1];
    if (@abs(bu) < 0.5 and bv < -1.6 and bv > -2.6) return .sand;
    if (@abs(bu) >= 1.6 or bv <= -1.6 or bv >= 1.6) return .clear;
    if (bv > 0.8) return if (@abs(bu) < 0.7) .wine else .orange;
    return if (bu < 0) .sand else .orange;
}

fn plain_crook(uu: f32, v: f32, c: paint.Shade) palette.Color {
    if (uu > 15 and uu < 21.5) {
        const half = 1.1 * (1 - (uu - 15) / 6.5) + 0.2;
        if (@abs(v) < half) return if ((v >= 0) == c.lit) .snow else .sky;
    }
    const iron = crook(uu, v, 15.6, 4);
    if (iron != .clear) return iron;
    if (uu > 13 and uu < 14 and @abs(v) < 1.3) return .navy;
    if (uu >= 11 and uu <= 13 and v >= -1 and v < 1) return .navy;
    return staff(uu, v, c);
}

fn bell_crook(uu: f32, v: f32, c: paint.Shade) palette.Color {
    if (uu > 15 and uu < 24) {
        const t = (uu - 15) / 9;
        const half = 1.9 * @sin(std.math.pi * @min(1, t * 1.25)) * (1 - 0.6 * t) + 0.15;
        if (@abs(v) < half) {
            const lv = if (c.lit) v else -v;
            if (lv > half - 0.9) return .snow;
            if (lv < -half + 0.8) return .navy;
            return .blue;
        }
    }
    const bell = herd_bell(uu, v, .{ 11.8, 6.6 });
    if (bell != .clear) return bell;
    const iron = crook(uu, v, 14.6, 4.6);
    if (iron != .clear) return iron;
    if (uu >= 11 and uu < 13.2 and @abs(v) < 1.3) return .navy;
    if (uu > 1 and uu < 4 and paint.fl(uu * 2) != 3 and v >= -1 and v < 1) return .wine;
    return staff(uu, v, c);
}

fn leaf_crook(uu: f32, v: f32, c: paint.Shade) palette.Color {
    if (uu > 13.5 and uu < 28) {
        const t = (uu - 13.5) / 14.5;
        const belly = @sin(std.math.pi * @min(1, 0.18 + t * 0.9));
        const half = 2.6 * belly * (1 - 0.45 * t) + 0.2;
        if (@abs(v) < half) {
            const lv = if (c.lit) v else -v;
            if (lv > half - 1) return .snow;
            if (@abs(v) < 0.45 and t < 0.8) return .navy;
            return if (lv < -half + 0.9) .blue else .sky;
        }
    }
    const bell = herd_bell(uu, v, .{ 9.8, 6.4 });
    if (bell != .clear) return bell;
    const iron = crook(uu, v, 12.6, 4);
    if (iron != .clear) return iron;
    if (uu > 11 and uu < 13.5 and @abs(v) < 1.4) return if (paint.fl(uu) == 12) .sand else .navy;
    if (uu > 2 and uu < 11) {
        const tick: f32 = @floatFromInt(c.tick);
        const wave = -2.6 - 1.4 * (11 - uu) / 9 + 0.9 * @sin(uu * 0.9 + tick * 1.3);
        if (@abs(v - wave) < 0.75) return if (v < wave) .red else .wine;
    }
    if (@abs(uu) < 0.6 and @abs(v) < 1.3) return .wine;
    return staff(uu, v, c);
}

// 1: a thin wool white line, curling at its head like the crook
fn smear_wool(t: f32, d: f32, len: f32, x: i32, yy: i32) palette.Color {
    var thick = 0.6 + 1.3 * std.math.pow(f32, t, 0.8);
    if (len < 3) thick += 1.4 * (1 - len / 3);
    if (d < -0.4 or d > thick) return .clear;
    if (t < 0.3) return if (art_hash.at(x, yy, 0) % 3 == 0) .sand else .clear;
    return if (d < 0.7) .snow else .sand;
}

// 2: the same line ringing, the bell's peals as brass ripples along it
fn smear_peal(t: f32, d: f32, len: f32, _: i32, _: i32) palette.Color {
    const thick = 0.7 + 1.6 * t;
    const peal = @mod(len, 6.5);
    if (peal < 1.1 and t > 0.25 and d > -2.2 and d < thick + 1.6) return if (peal < 0.55)
        .sand
    else
        .orange;
    if (d < -0.4 or d > thick or t < 0.25) return .clear;
    return if (d < 0.7) .snow else .sand;
}

// 3: a broad steel band, the red ribbon whipping along its rim
fn smear_ribbon(t: f32, d: f32, len: f32, _: i32, _: i32) palette.Color {
    const thick = 0.8 + 3.6 * std.math.pow(f32, t, 1.2);
    const wave = -1.8 + 1.3 * @sin(len * 0.55);
    if (t > 0.15 and @abs(d - wave) < 0.7) return if (d < wave) .red else .wine;
    if (d < -0.4 or d > thick) return .clear;
    if (d < 0.7) return .snow;
    if (d < 2.2) return .sky;
    return .blue;
}

// Shepherd's Reach 1: the herd parted, two brackets thrown apart, dust kicked up
fn parted(pen: Pen, k: u2) void {
    switch (k) {
        0 => {
            pen.box(-1, -2, 3, 5, .snow);
            pen.box(-2, -1, 5, 3, .snow);
            pen.moved(-3).ring(4, 110, 250, .snow);
            pen.moved(3).ring(4, -70, 70, .snow);
            pen.moved(-4).ring(4, 130, 230, .sand);
            pen.moved(4).ring(4, -50, 50, .sand);
        },
        1 => {
            pen.moved(-5).ring(4, 125, 235, .sand);
            pen.moved(5).ring(4, -55, 55, .sand);
            pen.puff(-2, 4, .sand, .rust);
            pen.puff(1, 5, .sand, .rust);
        },
        else => {
            pen.moved(-8).ring(4, 135, 225, .sand);
            pen.moved(8).ring(4, -45, 45, .sand);
            pen.box(-3, 7, 2, 1, .sand);
        },
    }
}

// Shepherd's Reach 2: the bell's ring rolling out from the contact
fn peal_hit(pen: Pen, k: u2) void {
    switch (k) {
        0 => {
            pen.ring(6, 0, 360, .sand);
            pen.ring(5, 0, 360, .snow);
            for ([_]f32{ 0, 90, 180, 270 }) |deg| pen.ray(0, 3, deg, .snow);
            pen.moved(-4).ring(5, 120, 240, .orange);
            pen.moved(4).ring(5, -60, 60, .orange);
        },
        1 => {
            pen.ring(6, 0, 360, .sand);
            pen.ring(3, 0, 360, .sky);
            pen.moved(-6).ring(4, 130, 230, .snow);
            pen.moved(6).ring(4, -50, 50, .snow);
        },
        else => {
            pen.ring(9, 0, 360, .sand);
            pen.moved(-10).ring(4, 140, 220, .sand);
            pen.moved(10).ring(4, -40, 40, .sand);
        },
    }
}

// Shepherd's Reach 3: a long white flash, two ram's horn curls thrown apart, ribbon flecks
fn horns(pen: Pen, k: u2) void {
    switch (k) {
        0 => {
            pen.seg(.{ -8, 0 }, .{ 8, 0 }, .snow);
            pen.seg(.{ -9, -1 }, .{ 9, -1 }, .sky);
            pen.seg(.{ -9, 1 }, .{ 9, 1 }, .sky);
            pen.spiral(.{ 0, -3 }, .{ 1, 4 }, 90, 300, .snow);
            pen.spiral(.{ 0, 3 }, .{ 1, 4 }, -90, -300, .snow);
        },
        1 => {
            pen.ray(3, 10, 0, .sky);
            pen.ray(3, 10, 180, .sky);
            pen.spiral(.{ 0, -5 }, .{ 1, 5 }, 90, 320, .snow);
            pen.spiral(.{ 0, 5 }, .{ 1, 5 }, -90, -320, .snow);
            pen.box(6, -6, 2, 1, .red);
            pen.box(-7, 6, 2, 1, .red);
        },
        else => {
            pen.spiral(.{ 0, -7 }, .{ 2, 5 }, 90, 300, .sand);
            pen.spiral(.{ 0, 7 }, .{ 2, 5 }, -90, -300, .sand);
            pen.box(9, -8, 2, 1, .red);
            pen.box(-9, 9, 2, 1, .wine);
        },
    }
}

/// frame k of the hit of a look of `level`
pub fn hit(pen: Pen, level: blade_room.Look, k: u2) void {
    switch (level) {
        0 => parted(pen, k),
        1 => peal_hit(pen, k),
        else => horns(pen, k),
    }
}
