//! the Glowy's three looks: the cool and the warm lamp, the fire swift; smears and hits

const std = @import("std");
const paint = @import("paint.zig");
const art_hash = @import("../hash.zig");
const Pen = @import("Pen.zig");
const palette = @import("palette");
const blade_room = @import("blade_room");

pub const looks = [blade_room.looks]paint.Look{
    lamp_look(cool_lamp, .blue),
    lamp_look(warm_lamp, .rust),
    .{
        .blade = fire_hilt,
        .start = 4.3,
        .stroke = .{
            .start = 4.3,
            .len = 14.5,
            .bend = -0.022,
            .hum = .snow,
            .spark = .sand,
            .tongues = .{ .red, .wine },
            .rows = &.{
                .{ .off = 1, .color = .orange, .upto = 0.85, .root = .sand, .root_upto = 0.6 },
                .{ .off = 0, .color = .sand, .root = .snow, .root_upto = 0.7 },
                .{ .off = -1, .color = .red, .upto = 0.8 },
            },
        },
        .outline = .red,
        .rim_shadow = .wine,
        .smear = smear_fire,
        .lead = 6,
        .band = 3,
        .band_max = 3.6,
    },
};

// Glowy 1 and 2, lamp: a courier Glowy with a groove of light down its middle, its guard the
// hooded lamp of the post rider; level 1 in the swift's cool colors, 2 warm as drawn
const LampColors = struct {
    grip: palette.Color,
    wrap: palette.Color,
    hood: [2]palette.Color,
    light: [2]palette.Color,
    edge: palette.Color,
    back: palette.Color,
    rim_shadow: palette.Color,
};

const warm_lamp: LampColors = .{
    .grip = .rust,
    .wrap = .wine,
    .hood = .{ .rust, .wine },
    .light = .{ .snow, .sand },
    .edge = .sand,
    .back = .orange,
    .rim_shadow = .wine,
};

const cool_lamp: LampColors = .{
    .grip = .navy,
    .wrap = .navy,
    .hood = .{ .sand, .navy },
    .light = .{ .snow, .sky },
    .edge = .sky,
    .back = .blue,
    .rim_shadow = .navy,
};

fn lamp_look(comptime colors: LampColors, rim: palette.Color) paint.Look {
    const shape = struct {
        fn blade(uu: f32, v: f32, c: paint.Shade) palette.Color {
            if (uu < -1 or uu > 4.6) return .clear;
            if (uu < 0) return if (@abs(v) <= 0.9) colors.grip else .clear;
            if (uu < 2.6) return if (@abs(v) <= 0.7) colors.wrap else .clear;
            const dv = @abs(v);
            if (dv > 2.4 - @abs(uu - 3.6) * 0.5) return .clear;
            if (dv < 0.9 and uu > 3 and uu < 4.2) return colors.light[
                @intFromBool(
                    !paint.blink(c.tick),
                )
            ];
            return colors.hood[@intFromBool(v >= 0)];
        }
        fn smear(t: f32, d: f32, len: f32, _: i32, _: i32) palette.Color {
            const thick: f32 = if (t > 0.5) 3.2 else 2.2;
            if (d < -0.5 or d > thick) return .clear;
            const pat = @mod(len, 12);
            const on = pat < 5 or (pat >= 7 and pat < 9.5) or len < 3;
            if (!on or t < 0.12) return .clear;
            if (d < 0.6) return .snow;
            if (d < 1.7) return colors.edge;
            return colors.back;
        }
    };
    return .{
        .blade = shape.blade,
        .start = 4.6,
        .stroke = .{
            .start = 4.6,
            .len = 13.5,
            .bend = -0.014,
            .blink = colors.edge,
            .spark = colors.edge,
            .rows = &.{
                .{ .off = 1, .color = colors.edge, .upto = 0.85 },
                .{ .off = 0, .color = colors.edge, .root = .snow, .root_upto = 0.6 },
                .{ .off = -1, .color = colors.back, .upto = 0.7 },
            },
        },
        .outline = rim,
        .rim_shadow = colors.rim_shadow,
        .smear = shape.smear,
        .lead = 3,
        .band = 3,
    };
}

// Glowy 3, fire swift: the swift's slim curved Glowy redrawn in fire, far redder than the lamp
// (the user 2026-12-07); a knuckle bow of hot rust, a wine grip
fn fire_hilt(uu: f32, v: f32, _: paint.Shade) palette.Color {
    if (uu < -1 or uu > 4.3) return .clear;
    if (uu < 0) return if (@abs(v) <= 0.8) .orange else .clear;
    if (uu < 3.5) {
        if (@abs(v) <= 0.6) return .wine;
        if (v < -1.3 and v > -2.5 and uu > 0.3) return .orange;
        return .clear;
    }
    return if (v >= -2.5 and v <= 1.5) .rust else .clear;
}

// the swift's wing in fire: a sickle, long and thin at the tail, broad at the head, its lead
// rim white hot, then sand, orange and red; flame teeth slant back off its trailing edge
// (wine tipped), cinders in pairs fly off the tail half
fn smear_fire(t: f32, d: f32, len: f32, x: i32, yy: i32) palette.Color {
    const thick = 1.0 + 4.2 * std.math.pow(f32, t, 0.7);
    const phase = @mod(len + (d - thick) * 1.1, 3.0);
    const tooth: f32 = if (t > 0.2) @max(0, 2.6 - phase * 1.3) * @min(1, t * 1.5) else 0;
    if (d < -0.5) return .clear;
    if (d > thick + tooth) {
        const cinder = t < 0.55 and t > 0.1 and d < thick + 4.5 and
            art_hash.at(@divFloor(x, 2), yy, 0) % 17 == 0;
        return if (cinder) (if (t > 0.3) .orange else .red) else .clear;
    }
    if (d > thick) return if (d > thick + tooth - 1.0) .wine else .red;
    if (d < 0.6) return if (t > 0.3) .snow else .sand;
    if (d < 1.6) return .sand;
    if (d < thick * 0.7) return .orange;
    return .red;
}

// Glowy 1 and 2: a burst of light, a ring of dots spreading like a signal; level 1 cool, 2 warm
fn lamp(pen: Pen, k: u2, colors: [2]palette.Color) void {
    switch (k) {
        0 => {
            pen.box(-1, -1, 3, 3, .snow);
            for (0..8) |q| {
                const at = Pen.polar(5, @as(f32, @floatFromInt(q)) * 45);
                pen.box(at[0], at[1], 2, 2, colors[0]);
            }
        },
        1 => {
            pen.set(0, 0, colors[0]);
            for (0..8) |q| {
                const at = Pen.polar(8, @as(f32, @floatFromInt(q)) * 45 + 22);
                pen.box(at[0], at[1], 2, 1, colors[1]);
            }
        },
        else => for (0..8) |q| {
            const at = Pen.polar(11, @as(f32, @floatFromInt(q)) * 45);
            if (q % 2 == 0) pen.set(at[0], at[1], colors[1]);
        },
    }
}

// Glowy 3: the swift's long thin cross cut in fire, its heart white hot
fn fire(pen: Pen, k: u2) void {
    switch (k) {
        0 => {
            pen.seg(.{ -8, -6 }, .{ 8, 6 }, .sand);
            pen.seg(.{ -8, 6 }, .{ 8, -6 }, .orange);
            pen.seg(.{ -7, -6 }, .{ 9, 6 }, .red);
            pen.box(-1, -1, 3, 3, .snow);
        },
        1 => {
            pen.seg(.{ -5, -4 }, .{ 5, 4 }, .orange);
            pen.seg(.{ -5, 4 }, .{ 5, -4 }, .red);
            pen.set(0, 0, .sand);
        },
        else => pen.set(0, 0, .red),
    }
}

/// frame k of the hit of a look of `level`
pub fn hit(pen: Pen, level: blade_room.Look, k: u2) void {
    switch (level) {
        0 => lamp(pen, k, .{ .sky, .blue }),
        1 => lamp(pen, k, .{ .sand, .orange }),
        else => fire(pen, k),
    }
}
