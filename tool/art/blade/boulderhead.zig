//! Boulderhead's three stone looks, the clod, slab and mill smears and hits

const std = @import("std");
const paint = @import("paint.zig");
const art_hash = @import("../hash.zig");
const Pen = @import("Pen.zig");
const palette = @import("palette");
const blade_room = @import("blade_room");

pub const looks = [blade_room.looks]paint.Look{
    boulderhead_look(0),
    boulderhead_look(1),
    boulderhead_look(2),
};

// Boulderhead (kb/design/weapons.txt blade levels): a ship's mast, its butt
// behind the hands, a stone on its top. 1 a field stone strapped on with two ropes, 2 the stone
// squared and bound in two iron hoops, rivets bright, 3 a millstone, its furrows ground in, the
// mast through its eye, an iron rim
fn boulderhead_look(comptime level: blade_room.Look) paint.Look {
    return .{
        .blade = switch (level) {
            0 => field_stone,
            1 => hooped_stone,
            else => millstone,
        },
        .start = mast_top,
        .smear = switch (level) {
            0 => smear_clods,
            1 => smear_slab,
            else => smear_mill,
        },
        .band = 7 + @as(f32, @floatFromInt(level)),
    };
}

// u where the mast's top meets the stone: a shortened spec shortens only past it
const mast_top = 12;

fn mast(uu: f32, v: f32, c: paint.Shade, to: f32) palette.Color {
    if (uu < -6 or uu > to or v < -1 or v >= 1) return .clear;
    return if ((v < 0) == c.lit) .orange else .rust;
}

// the stone's light: the lit side toward the upper left, its middle tone, its dark under side
fn stone_shade(du: f32, v: f32, c: paint.Shade, radius: f32) palette.Color {
    const lv = if (c.lit) v else -v;
    const q = (lv - du * 0.5) / radius;
    if (q > 0.45) return .sky;
    if (q > -0.35) return .blue;
    return .navy;
}

fn field_stone(uu: f32, v: f32, c: paint.Shade) palette.Color {
    const du = uu - 18.5;
    const ang = std.math.atan2(v, du);
    const radius = 5.2 + 0.6 * @sin(3 * ang + 0.7) + 0.35 * @cos(5 * ang);
    const d = @sqrt(du * du + v * v);
    if (d < radius) {
        // the two rope straps from the mast
        if (@abs(@abs(v) - 1.8) < 0.55 and du < radius * 0.55) return if (d < radius - 1)
            .sand
        else
            .orange;
        if (paint.fl(du) == -2 and paint.fl(v) == (if (c.lit) @as(i32, 2) else -3)) return .snow;
        return stone_shade(du, v, c, radius);
    }
    // the lashing round the mast
    if (uu > 12 and uu < 14.2 and @abs(v) < 1.5) return .sand;
    return mast(uu, v, c, 14);
}

fn hooped_stone(uu: f32, v: f32, c: paint.Shade) palette.Color {
    const du = uu - 19.5;
    const q = std.math.pow(f32, @abs(du) / 6.0, 6) + std.math.pow(f32, @abs(v) / 5.4, 6);
    if (q <= 1) {
        if (@abs(@abs(du) - 3.2) < 1.0) {
            return if (@abs(v) < 0.6 or @abs(@abs(v) - 3.4) < 0.5) .snow else .navy;
        }
        const lv = if (c.lit) v else -v;
        const light = (lv - du * 0.5) / 5;
        if (light > 0.3) return .sky;
        if (light > -0.5) return .blue;
        return .navy;
    }
    // the mast's iron cap
    if (uu > 12 and uu < 14.2 and @abs(v) < 1.5) return .navy;
    return mast(uu, v, c, 14.2);
}

fn millstone(uu: f32, v: f32, c: paint.Shade) palette.Color {
    const du = uu - 20.5;
    const d = @sqrt(du * du + v * v);
    const radius: f32 = 7.4;
    if (d >= radius) return mast(uu, v, c, 13.2);
    const ang = std.math.atan2(v, du);
    // the iron rim and its rivets
    if (d > radius - 1) return if (@mod(ang * 8 / std.math.pi, 2) < 0.35) .snow else .navy;
    // the eye, the mast's wedge in it
    if (d < 1.4) return .ink;
    if (d < 2.2) return .rust;
    // the furrows
    if (@mod(ang * 6 / (2 * std.math.pi) + d * 0.09, 1) < 0.22 and d > 2.4) return .blue;
    const lv = if (c.lit) v else -v;
    return if ((lv - du * 0.5) / radius < -0.4) .blue else .sky;
}

// 1: a heavy short band shedding clods of earth
fn smear_clods(t: f32, d: f32, _: f32, x: i32, yy: i32) palette.Color {
    const thick = 2 + 6.5 * std.math.pow(f32, t, 1.1);
    if (d < -0.4 or d > thick) return .clear;
    const noise = art_hash.at(@divFloor(x, 2), @divFloor(yy, 2), 0);
    if (t < 0.45) return if (noise % 3 == 0) clod(noise) else .clear;
    if (d < 0.8) return .sand;
    if (d < 3.0) return if (noise % 5 == 0) .wine else .orange;
    if (d < 5.5) return if (noise % 4 == 0) .wine else .rust;
    return .wine;
}

// a clod of earth thrown off a smear's tail, its colour by the hash
fn clod(h: u32) palette.Color {
    return if (h % 2 == 0) .rust else .wine;
}

// 2: the earth band made iron, a dark slab of weight: its rim struck bright with sparks where
// the hoops grind, rust lines where they ran, its square tail run out into speed lines still
// shedding clods
fn smear_slab(t: f32, d: f32, len: f32, x: i32, yy: i32) palette.Color {
    const thick: f32 = 9;
    if (d < -0.4 or d > thick) return .clear;
    const noise = art_hash.at(@divFloor(x, 2), @divFloor(yy, 2), 0);
    if (t < 0.5) {
        if (@mod(d, 2.5) > 1.0) return if (t < 0.35 and noise % 5 == 0) clod(noise) else .clear;
        if (t < 0.5 - 0.35 * (1 - d / thick)) return .clear;
        if (d < 1) return .snow;
        if (d < 4) return .blue;
        return .navy;
    }
    if (d < 0.8) return if (@mod(len, 5) < 1.2) .sand else .snow;
    if (@abs(d - 2.8) < 0.6 or @abs(d - 6.4) < 0.6) return .rust;
    if (d < 2.2) return .sky;
    if (d < 4.6) return .blue;
    return .navy;
}

// 3: the millstone turning, furrows streaking through a wide band, flour blowing out of its tail
fn smear_mill(t: f32, d: f32, len: f32, x: i32, yy: i32) palette.Color {
    const thick = 2 + 9 * std.math.pow(f32, t, 0.9);
    if (t < 0.4 and d > -2.5 and d < thick + 1) {
        const noise = art_hash.at(@divFloor(x, 2), @divFloor(yy, 2), 0);
        if (noise % 3 != 0) return .clear;
        return if (noise % 2 == 0) .snow else .sand;
    }
    if (d < -0.4 or d > thick) return .clear;
    if (d < 1) return .navy;
    if (@mod(len + d * 1.6, 4.5) < 1.1) return .blue;
    return if (d < 4) .snow else .sand;
}

// Boulderhead 1: the ground cracks under the stone, clods of earth thrown up
fn clods(pen: Pen, k: u2) void {
    switch (k) {
        0 => {
            pen.ring(3, 180, 360, .snow);
            pen.seg(.{ -5, 3 }, .{ 5, 3 }, .navy);
            pen.puff(-3, -4, .rust, .wine);
            pen.puff(3, -5, .rust, .wine);
        },
        1 => {
            pen.seg(.{ -6, 3 }, .{ 6, 3 }, .navy);
            pen.seg(.{ -6, 3 }, .{ -8, 5 }, .navy);
            pen.puff(-5, -7, .rust, .wine);
            pen.puff(5, -8, .rust, .wine);
            pen.puff(-8, 0, .sand, .orange);
            pen.puff(7, 0, .sand, .orange);
        },
        else => {
            pen.seg(.{ -6, 3 }, .{ 6, 3 }, .navy);
            pen.puff(-7, -4, .rust, .wine);
            pen.puff(7, -4, .rust, .wine);
            pen.puff(-10, 1, .sand, .sand);
            pen.puff(10, 1, .sand, .sand);
        },
    }
}

// Boulderhead 2: a flattened shock ring on the ground, stone chips flying
fn shock(pen: Pen, k: u2) void {
    const ground: Pen = .{ .grid = pen.grid, .c = .{ pen.c[0], pen.c[1] + 2 } };
    switch (k) {
        0 => {
            ground.ellipse(6, 3, 0, 360, .snow);
            for ([_]f32{ -150, -110, -70, -30 }) |a| pen.ray(3, 7, a, .snow);
        },
        1 => {
            ground.ellipse(10, 4, 0, 360, .sky);
            ground.ellipse(6, 2, 0, 360, .snow);
            pen.puff(-7, -6, .sky, .blue);
            pen.puff(6, -7, .sky, .blue);
            pen.puff(2, -9, .snow, .blue);
        },
        else => {
            ground.ellipse(13, 5, 0, 180, .blue);
            pen.puff(-10, -7, .sky, .blue);
            pen.puff(9, -9, .sky, .blue);
        },
    }
}

// Boulderhead 3: the millstone's blow, a white burst, the ground cracked in rays, flour blowing
const flour_rays = [_]f32{ 10, 60, 120, 170, 220, 320 };

fn flour(pen: Pen, k: u2) void {
    switch (k) {
        0 => {
            pen.box(-1, -2, 3, 5, .snow);
            pen.box(-2, -1, 5, 3, .snow);
            pen.ring(3, 0, 360, .snow);
            for (flour_rays) |a| pen.ray(5, 10, a, .navy);
        },
        1 => {
            for (flour_rays) |a| pen.ray(5, 11, a, .navy);
            for ([_]f32{ 35, 90, 145, 195, 270, 345 }) |a| {
                const q = Pen.polar(7, a);
                pen.puff(q[0], q[1], .snow, .sand);
                pen.set(q[0] + 2, q[1], .snow);
            }
        },
        else => {
            for (flour_rays) |a| pen.ray(7, 11, a, .navy);
            for ([_]f32{ 40, 95, 150, 200, 265, 340 }) |a| {
                const q = Pen.polar(10, a);
                pen.puff(q[0], q[1], .sand, .sand);
            }
        },
    }
}

/// frame k of the hit of a look of `level`
pub fn hit(pen: Pen, level: blade_room.Look, k: u2) void {
    switch (level) {
        0 => clods(pen, k),
        1 => shock(pen, k),
        else => flour(pen, k),
    }
}
