//! the Well Chain's three heads: bucket hook, grapnel, crane magnet; smears and hits

const std = @import("std");
const paint = @import("paint.zig");
const art_hash = @import("../hash.zig");
const Pen = @import("Pen.zig");
const palette = @import("palette");
const blade_room = @import("blade_room");

pub const looks = [blade_room.looks]paint.Look{
    wellchain_look(0),
    wellchain_look(1),
    wellchain_look(2),
};

// Well Chain (kb/design/weapons.txt blade levels, the four): only the head
// at the chain's end is drawn here, `wellchain_len` out from the hand along the frame's angle; the
// links run live from the hand to it (view/fight/wellchain.zig). 1 the well's plain iron J hook,
// 2 the bucket's hoop hammered into a grapnel, rust bright at the barbs, 3 an old world crane
// magnet, a red painted horseshoe whose poles hum bright

// u past the chain's end the longest head reaches: no spec length ever stretches a head
const wellchain_head = 8;

fn wellchain_look(comptime level: blade_room.Look) paint.Look {
    return .{
        .blade = switch (level) {
            0 => bucket_hook,
            1 => grapnel,
            else => crane_magnet,
        },
        .start = blade_room.wellchain_len + wellchain_head,
        .smear = switch (level) {
            0 => smear_drops,
            1 => smear_rust,
            else => smear_filings,
        },
        .band = if (level == 2) 4 else 3,
    };
}

fn bucket_hook(uu: f32, v: f32, _: paint.Shade) palette.Color {
    const h = uu - blade_room.wellchain_len;
    if (h >= -0.5 and h < 3 and @abs(v) < 0.6) return .blue;
    const d = @sqrt(paint.sq(h - 4) + paint.sq(v - 1.6));
    if (d <= 0.9 or d >= 2.2 or (h <= 4 and v <= 1.6)) return .clear;
    if (h < 3.4 and v > 2.4) return .snow;
    return if (v < 1.6) .sky else .blue;
}

fn grapnel(uu: f32, v: f32, _: paint.Shade) palette.Color {
    const h = uu - blade_room.wellchain_len;
    if (h >= -0.5 and h < 7.5 and @abs(v) < 0.6) {
        if (h > 6.5) return .snow;
        if (paint.fl(h) == 1) return .orange;
        return .rust;
    }
    // the arms bent back from the crown like an anchor's, the barbs bright
    const d = @sqrt(paint.sq(h - 3.2) + paint.sq(v));
    if (d <= 2.8 or d >= 4.0 or h <= 2.9) return .clear;
    if (h < 4.2 and @abs(v) > 2.6) return .snow;
    return if (h > 6) .orange else .rust;
}

fn crane_magnet(uu: f32, v: f32, c: paint.Shade) palette.Color {
    const h = uu - blade_room.wellchain_len;
    if (h >= -0.5 and h < 1.2 and @abs(v) < 0.7) return .navy;
    const du = h - 4.2;
    const lit_side = (v < 0) == c.lit;
    if (du < 0) {
        const d = @sqrt(du * du + v * v);
        if (d > 1.6 and d < 4.2) return if (lit_side) .red else .wine;
        return .clear;
    }
    const av = @abs(v);
    if (du >= 4.5 or av <= 1.6 or av >= 4.2) return .clear;
    if (du > 2.6) return if (c.tick % 4 < 2) .snow else .sky;
    return if (lit_side) .red else .wine;
}

// 1: the wet chain flings well water off its arc, the tail breaking into drops
fn smear_drops(t: f32, d: f32, _: f32, x: i32, yy: i32) palette.Color {
    const thick = 0.6 + 2.6 * std.math.pow(f32, t, 1.2);
    if ((d > -4 and d < -0.5 and t > 0.3) or (t < 0.5 and d > -0.5 and d < thick)) {
        const speck = art_hash.at(x, @divFloor(yy, 2), 0) % 7 == 0;
        if (speck) return if (@mod(yy, 2) == 0) .snow else .sky;
        return .clear;
    }
    if (d < -0.5 or d > thick) return .clear;
    if (d < 0.8) return .snow;
    if (d < 2) return .sky;
    return .blue;
}

// 2: the grapnel cuts a rust crescent at full reach
fn smear_rust(t: f32, d: f32, _: f32, x: i32, yy: i32) palette.Color {
    const thick = 0.8 + 4.2 * std.math.pow(f32, t, 1.2);
    if (d < -0.4 or d > thick) return .clear;
    const fleck = art_hash.at(@divFloor(x, 2), @divFloor(yy, 2), 0) % 3 == 0;
    if (t < 0.4) return if (fleck) .rust else .clear;
    if (d < 0.8) return .snow;
    if (d < 2.2) return .orange;
    if (d < 3.6) return .rust;
    return .wine;
}

// 3: the magnet drags iron filings along its arc: a lit rim, a thick band of 2 px clumps that
// thins to loose clumps at the tail, one dashed field line outside the rim
fn smear_filings(t: f32, d: f32, len: f32, x: i32, yy: i32) palette.Color {
    if (t < 0.15) return .clear;
    if (@abs(d + 2) < 0.55 and t > 0.4 and @mod(len, 6) < 3.5) return .sky;
    const thick = 1.5 + 4.5 * std.math.pow(f32, t, 1.1);
    if (d < -0.4 or d > thick) return .clear;
    if (d < 1 and t > 0.35) return .snow;
    const hs = art_hash.at(@divFloor(x, 2), @divFloor(yy, 2), 0);
    if (t < 0.45 and hs % 3 != 0) return .clear;
    return switch (hs % 4) {
        0 => .navy,
        1, 2 => .blue,
        else => .sky,
    };
}

// Well Chain 1: a clank of iron, a splash of well water
fn clank(pen: Pen, k: u2) void {
    switch (k) {
        0 => {
            for ([_]f32{ -45, 45, 135, 225 }) |a| pen.ray(1, 4, a, .snow);
            pen.box(-4, -4, 1, 2, .sky);
            pen.box(4, -5, 1, 2, .sky);
        },
        1 => {
            for ([_]f32{ -45, 45, 135, 225 }) |a| pen.ray(4, 6, a, .sand);
            pen.box(-6, -7, 1, 2, .sky);
            pen.box(6, -8, 1, 2, .snow);
            pen.box(1, -9, 1, 2, .sky);
            pen.box(-2, -7, 1, 2, .snow);
        },
        else => {
            pen.box(-8, -5, 1, 2, .sky);
            pen.box(8, -4, 1, 2, .sky);
            pen.box(1, -6, 1, 2, .blue);
        },
    }
}

// Well Chain 2: the grapnel's three claw rakes and rust flakes
fn rakes(pen: Pen, k: u2) void {
    const colors = [3]palette.Color{ .snow, .orange, .rust };
    const reach: i32 = if (k == 2) 3 else 4;
    const short: i32 = @intFromBool(k == 2);
    for (0..3) |j| {
        const dj: i32 = @as(i32, @intCast(j)) * 3 - 3;
        pen.seg(.{ -reach, -3 + dj + short }, .{ reach, 2 + dj - short }, colors[k]);
    }
    switch (k) {
        0 => {},
        1 => {
            pen.puff(7, -4, .orange, .rust);
            pen.puff(-6, 6, .orange, .rust);
        },
        else => pen.puff(9, -2, .rust, .wine),
    }
}

// Well Chain 3: the pull, field lines bending in to the magnet, loose bolts dragged to the player
fn pull(pen: Pen, k: u2) void {
    switch (k) {
        0 => {
            for ([_]f32{ 0, 45, 90, 135, 180, 225, 270, 315 }) |a| {
                pen.ray(1, if (@mod(a, 90) == 0) 5 else 3, a, .snow);
            }
            pen.ring_at(7, 7, 135, 225, .snow);
            pen.ring_at(11, 11, 145, 215, .sky);
            pen.ring_at(15, 15, 152, 208, .blue);
            pen.puff(12, -6, .navy, .navy);
            pen.puff(14, 4, .navy, .navy);
            pen.puff(9, 8, .navy, .navy);
        },
        1 => {
            pen.ring_at(5, 5, 130, 230, .snow);
            pen.ring_at(8, 8, 140, 220, .snow);
            pen.ring_at(12, 12, 148, 212, .sky);
            pen.puff(7, -4, .blue, .navy);
            pen.puff(9, 3, .blue, .navy);
            pen.puff(6, 6, .blue, .navy);
            pen.zig(-8, 5, 1, .snow);
        },
        else => {
            pen.ring_at(3, 4, 125, 235, .snow);
            pen.ring_at(6, 7, 140, 220, .sky);
            pen.puff(2, -2, .sky, .blue);
            pen.puff(3, 2, .sky, .blue);
            pen.puff(2, 4, .sky, .blue);
            pen.set(0, 0, .snow);
        },
    }
}

/// frame k of the hit of a look of `level`
pub fn hit(pen: Pen, level: blade_room.Look, k: u2) void {
    switch (level) {
        0 => clank(pen, k),
        1 => rakes(pen, k),
        else => pull(pen, k),
    }
}
