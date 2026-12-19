//! the moon sword's three basalt looks, its smear and its hit

const std = @import("std");
const paint = @import("paint.zig");
const art_hash = @import("../hash.zig");
const Pen = @import("Pen.zig");
const palette = @import("palette");
const blade_room = @import("blade_room");

pub const looks = [blade_room.looks]paint.Look{ basalt_look(0), basalt_look(1), basalt_look(2) };

fn basalt_look(comptime level: blade_room.Look) paint.Look {
    return .{
        .blade = basalt(level),
        .start = 5,
        .outline = .navy,
        .smear = smear_basalt,
        .band = 7,
    };
}

// Moon sword, dark basalt (kb/design/weapons.txt moon sword, page moon-sword take b): the moon's
// dark maria stone flecked with pale highland, a snow crescent along the edge (the lit limb); 2 px
// broader a level, level 3 a little less (wider, its up facing sweep reaches under the feet)
const basalt_half = [blade_room.looks]f32{ 2.2, 3.2, 3.9 };

// the guard as level 1 drew it: a guard grown with the blade reached under the feet facing up
const basalt_guard = 2.8;

fn basalt(comptime level: blade_room.Look) paint.BladeFn {
    const half = basalt_half[level];
    return struct {
        fn f(uu: f32, v: f32, c: paint.Shade) palette.Color {
            if (uu < -1.5 or uu > 25) return .clear;
            if (uu < -0.3) return if (@abs(v) <= 1.1) .snow else .clear;
            if (uu < 4) return if (@abs(v) <= 0.8)
                (if (@mod(uu, 1.4) < 0.7) .sand else .rust)
            else
                .clear;
            if (uu < 5) return if (@abs(v) <= basalt_guard)
                (if (v > 0) .sky else .blue)
            else
                .clear;
            const t = uu - 5;
            const len: f32 = 17.5;
            if (t > len) return .clear;
            const k = t / len;
            const width = if (k < 0.55) half else half * (1 - (k - 0.55) / 0.45);
            if (@abs(v) > width + 0.3) return .clear;
            const limb = 0.8 + 1.6 * @sin(std.math.pi * @min(1, k / 0.9));
            if (v > width + 0.3 - limb) return if (v > width - 0.7 or c.lit) .snow else .sky;
            if (v > width + 0.3 - limb - 0.9) return .sky;
            if (art_hash.at(paint.fl(t * 0.7), paint.fl(v + 9), 0) % 5 == 0) return .navy;
            if (art_hash.at(paint.fl(t), paint.fl(v * 2 + 9), 0) % 23 == 0) return .snow;
            return .blue;
        }
    }.f;
}

// the dark moon passing: a basalt band, the lit limb its rim, the dark side going navy and, near
// the head, a breath of purple (it signals sleep, the user 2026-12-08)
fn smear_basalt(t: f32, d: f32, _: f32, _: i32, _: i32) palette.Color {
    const thick = 1.5 + 6.5 * std.math.pow(f32, t, 0.7);
    if (d < -0.5 or d > thick) return .clear;
    const limb = 0.8 + 1.8 * t;
    if (d < limb * 0.5) return .snow;
    if (d < limb) return .sky;
    if (d > thick - 1.2 and t > 0.62) return .purple;
    if (d > thick - 1.2 and t > 0.4) return .navy;
    return .blue;
}

// the moon sword: a cold flash, a snow cross in a sky ring, the ring breaking into puffs, the
// last of them sleepy purple
fn moon(pen: Pen, k: u2) void {
    switch (k) {
        0 => {
            pen.seg(.{ -2, 0 }, .{ 2, 0 }, .snow);
            pen.seg(.{ 0, -2 }, .{ 0, 2 }, .snow);
            pen.ring(4, 0, 360, .sky);
        },
        1 => {
            pen.ring(6, -60, 60, .sky);
            pen.ring(6, 120, 240, .sky);
            pen.box(-1, -1, 2, 2, .snow);
            pen.box(7, -3, 2, 2, .sky);
            pen.box(-8, 3, 2, 2, .navy);
        },
        else => {
            pen.box(8, -1, 2, 2, .blue);
            pen.box(-9, 5, 2, 2, .purple);
            pen.set(2, -7, .blue);
        },
    }
}

/// frame k of the hit, one for every level
pub fn hit(pen: Pen, _: blade_room.Look, k: u2) void {
    moon(pen, k);
}
