//! Dreck's three knife looks, rust to rot, the grime smear and the splatter hits

const std = @import("std");
const paint = @import("paint.zig");
const art_hash = @import("../hash.zig");
const Pen = @import("Pen.zig");
const palette = @import("palette");
const blade_room = @import("blade_room");

pub const looks = [blade_room.looks]paint.Look{ knife_look(0), knife_look(1), knife_look(2) };

// Dreck (kb/design/weapons.txt Dreck): the never washed knife, short, one hand, a rag round the
// grip and a dark iron bolster; rust to rot by level: 1 steel spotted with rust, 2 rust eaten
// through, two holes and a nicked edge, 3 a rotten broken stub with a serrated edge
const knife_tips = [blade_room.looks]f32{ 9.5, 9.5, 8 };

const knife_bolster = 3.2;

fn knife_look(comptime level: blade_room.Look) paint.Look {
    return .{
        .blade = knife(level),
        .start = knife_bolster + 0.8,
        .smear = smear_grime(level),
        .lead = 2,
        .band = 3,
        .band_max = 3,
    };
}

fn knife(comptime level: blade_room.Look) paint.BladeFn {
    const point = knife_tips[level];
    return struct {
        fn f(uu: f32, v: f32, c: paint.Shade) palette.Color {
            if (uu < -1 or uu > point + 0.5) return .clear;
            if (uu < 0) return if (@abs(v) <= 0.9) (if (level == 2) .green else .wine) else .clear;
            if (uu < knife_bolster) {
                if (@abs(v) > 0.85) return .clear;
                const band = @mod(uu + @as(f32, level) * 0.3, 1.1) < 0.55;
                return switch (level) {
                    0 => if (band) .sand else .rust,
                    1 => if (band) .rust else .wine,
                    else => if (band) .green else .wine,
                };
            }
            if (uu < knife_bolster + 0.8) {
                if (@abs(v) > 1.4) return .clear;
                if (level == 0) return .navy;
                if (c.lit) return .rust;
                return .wine;
            }
            const t = uu - knife_bolster - 0.8;
            const len = point - knife_bolster - 0.8;
            const k = t / len;
            // a clipped point: the edge curves up to meet a straight spine
            const half: f32 = 1.4;
            const edge_out = if (k < 0.6) half else half * (1 - (k - 0.6) / 0.4);
            if (v < -0.9 or v > edge_out) return .clear;
            return switch (level) {
                0 => steel(t, v, edge_out, c),
                1 => eaten(t, v, edge_out, c),
                else => rot(t, v, edge_out, k, c),
            };
        }

        fn steel(t: f32, v: f32, edge_out: f32, c: paint.Shade) palette.Color {
            if (v > edge_out - 0.8) return if (c.lit or c.hone) .snow else .sky;
            if (v < -0.4) return .blue;
            if (art_hash.at(paint.fl(t * 1.2), paint.fl(v + 4), 0) % 5 == 0) return .rust;
            return .sky;
        }

        fn eaten(t: f32, v: f32, edge_out: f32, c: paint.Shade) palette.Color {
            if (v > edge_out - 0.8) {
                if (art_hash.at(paint.fl(t * 1.4), 23, 0) % 4 == 0) return .clear;
                return if (c.lit or c.hone) .sand else .orange;
            }
            if (@abs(v) < 0.6 and (paint.fl(t) == 1 or paint.fl(t) == 4)) return .ink;
            if (v < -0.4) return .wine;
            return if (art_hash.at(paint.fl(t), paint.fl(v + 6), 0) % 4 == 0) .orange else .rust;
        }

        fn rot(t: f32, v: f32, edge_out: f32, k: f32, c: paint.Shade) palette.Color {
            // the broken end, snapped on a slant
            if (k > 0.75 and v > (1 - k) * 10 - 1.5) return .clear;
            if (v > edge_out - 0.8) {
                if (@mod(t, 1.2) < 0.55) return .clear;
                return if (c.lit or c.hone) .orange else .rust;
            }
            if (v < -0.4) return .ink;
            if (art_hash.at(paint.fl(t * 1.3), paint.fl(v + 2), 0) % 3 == 0) return .green;
            if (art_hash.at(paint.fl(t), paint.fl(v + 8), 0) % 7 == 0) return .lime;
            return .wine;
        }
    }.f;
}

// the knife's short smear, grimy: a dull rim, specks of dirty blood shaken off its tail
fn smear_grime(comptime level: blade_room.Look) paint.SmearFn {
    const rims = [blade_room.looks][3]palette.Color{
        .{ .snow, .sky, .wine },
        .{ .sand, .orange, .wine },
        .{ .orange, .green, .wine },
    };
    const rim = rims[level];
    return struct {
        fn f(t: f32, d: f32, _: f32, x: i32, yy: i32) palette.Color {
            const thick = 0.5 + 1.8 * std.math.pow(f32, t, 1.4);
            if (t < 0.45 and d > -0.5 and d < 3 and art_hash.at(x, yy, 0) % 9 == 0) return .red;
            if (d < -0.5 or d > thick) return .clear;
            if (t < 0.3 and art_hash.at(x, yy, 0) % 2 != 0) return .clear;
            if (d < 0.5 and t > 0.6) return rim[0];
            if (d < 1.3) return rim[1];
            return rim[2];
        }
    }.f;
}

// Dreck: dirty blood splatter, a short cut, the blood thrown off it dark and grimed (rust,
// then rot green by level), the drops falling
fn splatter(pen: Pen, k: u2, level: blade_room.Look) void {
    const grime: palette.Color = switch (level) {
        0 => .wine,
        1 => .rust,
        else => .green,
    };
    switch (k) {
        0 => {
            pen.seg(.{ -3, 2 }, .{ 3, -2 }, .snow);
            pen.seg(.{ -2, 3 }, .{ 4, -1 }, .red);
            for ([_][2]i32{ .{ 5, -3 }, .{ 7, -1 }, .{ 6, 2 }, .{ 9, -4 }, .{ 4, -5 } }) |d|
                pen.set(d[0], d[1], .red);
            pen.box(7, -2, 2, 2, grime);
            pen.set(10, 0, .wine);
        },
        1 => {
            for ([_][2]i32{ .{ 7, -2 }, .{ 9, 0 }, .{ 8, 3 }, .{ 11, -3 }, .{ 6, -5 } }) |d|
                pen.set(d[0], d[1], .red);
            pen.box(9, -1, 2, 2, grime);
            pen.set(12, 1, .wine);
            pen.set(-1, 1, .wine);
        },
        else => {
            for ([_][2]i32{ .{ 8, 2 }, .{ 10, 4 }, .{ 12, 1 } }) |d| pen.set(d[0], d[1], .wine);
            pen.set(10, 2, grime);
        },
    }
}

/// frame k of the hit of a look of `level`
pub fn hit(pen: Pen, level: blade_room.Look, k: u2) void {
    splatter(pen, k, level);
}
