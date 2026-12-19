//! Fallow's three reaper looks, the sap smear and hits

const std = @import("std");
const paint = @import("paint.zig");
const art_hash = @import("../hash.zig");
const Pen = @import("Pen.zig");
const palette = @import("palette");
const blade_room = @import("blade_room");

pub const looks = [blade_room.looks]paint.Look{ fallow_look(0), fallow_look(1), fallow_look(2) };

// Fallow (kb/design/weapons.txt Fallow): the scythe of a field left to rest that never woke up, its
// blade sweating a green sap; a dark snath with a knob, a side grip peg and wraps, a collar, a
// blade hooking out to the edge side. 1 nicked rust iron beaded with sap in twine wraps, 2 sap
// in a vein and on the edge, green cord, a drip off the collar, 3 sap green glass with a thorned
// spine, a vine grown up the snath, the knob a sap bulb; shorter than the swing's reach would
// draw it (the user 2026-12-08: "a bit too much range"; then the snath only a little shorter)
const Reaper = struct { haft: f32, reach: f32, half: f32 };

const reapers = [blade_room.looks]Reaper{
    .{ .haft = 15, .reach = 9.5, .half = 1.8 },
    .{ .haft = 15.5, .reach = 10.5, .half = 2.1 },
    .{ .haft = 16, .reach = 11.5, .half = 2.4 },
};

// the side grip (a real snath's nib) a third up the haft, out on the back side
const peg_at = 0.45;

fn fallow_look(comptime level: blade_room.Look) paint.Look {
    return .{ .blade = scythe(level), .start = 4, .smear = smear_sap(level), .band = 5 };
}

fn scythe(comptime level: blade_room.Look) paint.BladeFn {
    const r_ = reapers[level];
    return struct {
        fn f(uu: f32, v: f32, c: paint.Shade) palette.Color {
            if (uu < -2 or uu > r_.haft + r_.half + 2) return .clear;
            if (v > 0.6 and v <= r_.reach) {
                const k = v / r_.reach;
                const curl = 3.5 * k * k * k / v;
                const half = r_.half * std.math.pow(f32, 1 - k, 0.7) + 0.35;
                const off = uu - (r_.haft + 0.5 - curl * v);
                if (@abs(off) <= half) return blade_px(off, half, v, c);
                if (level == 2 and off > half and off < half + 0.9 and @mod(v, 2.6) < 0.7)
                    return .navy;
            }
            if (uu > r_.haft - 0.8 and uu < r_.haft + 1.2 and @abs(v) <= 1.2) return collar(uu, v);
            if (level == 1 and uu > r_.haft - 3 and uu <= r_.haft - 0.8 and v > 0.7 and v < 1.6)
                return if (uu > r_.haft - 1.6) .green else .lime;
            const peg = r_.haft * peg_at;
            if (uu > peg - 0.5 and uu < peg + 0.6 and v < -0.7 and v > -2.6) {
                if (v < -2) return .sand;
                if (c.lit) return .rust;
                return .wine;
            }
            if (uu < 0) return knob(uu, v);
            if (level == 2) if (leaf(uu, v)) |color| return color;
            if (uu > r_.haft - 0.8) return .clear;
            const wrap = (uu > 0.4 and uu < 2.4) or (uu > peg + 1 and uu < peg + 2.4);
            if (wrap and @abs(v) <= 1.15) return wraps(uu);
            if (@abs(v) > 0.75) return .clear;
            if (level == 2 and @mod(uu * 0.8 + v * 1.4, 2.4) < 0.75) return if (c.lit)
                .lime
            else
                .green;
            return if (c.lit and v < 0) .rust else .wine;
        }

        fn knob(uu: f32, v: f32) palette.Color {
            const radius: f32 = if (level == 2) 1.5 else 1.15;
            if (@abs(v) > radius or uu < -0.3 - radius * 1.4) return .clear;
            return switch (level) {
                0 => if (v < -0.3 and uu > -1.2) .snow else .navy,
                1 => if (v < -0.3 and uu > -1.2) .lime else .green,
                else => if (v < -0.2 and uu > -1.6) .snow else .lime,
            };
        }

        fn collar(uu: f32, v: f32) palette.Color {
            return switch (level) {
                0 => if (@abs(v) < 0.4 and uu > r_.haft) .snow else .navy,
                1 => if (@mod(uu, 0.9) < 0.45) .sand else .green,
                else => if (v < -0.4) .lime else .green,
            };
        }

        fn wraps(uu: f32) palette.Color {
            return switch (level) {
                0 => if (@mod(uu, 0.8) < 0.4) .sand else .orange,
                1 => if (@mod(uu, 0.8) < 0.4) .green else .lime,
                else => if (@mod(uu, 0.8) < 0.4) .sand else .green,
            };
        }

        // level 3's vine puts out two leaves along the snath
        fn leaf(uu: f32, v: f32) ?palette.Color {
            const spots = [_][2]f32{ .{ r_.haft * 0.25, 1 }, .{ r_.haft * 0.7, -1 } };
            for (spots) |spot| {
                const along = uu - spot[0];
                const out = v * spot[1];
                if (out > 0.7 and out < 2.3 and along > -0.3 and along < 1.1 - (out - 0.7) * 0.5)
                    return if (out > 1.6) .lime else .green;
            }
            return null;
        }

        fn blade_px(off: f32, half: f32, v: f32, c: paint.Shade) palette.Color {
            const edge = off < -half + 1;
            const spine = off > half - 0.9;
            const bead = art_hash.at(paint.fl(v * 1.3), @as(i32, level) + 7, 0) % 4 == 0;
            switch (level) {
                0 => {
                    if (edge) {
                        if (art_hash.at(paint.fl(v * 1.1), 31, 0) % 4 == 0) return .rust;
                        return if (c.lit or c.hone) .snow else .sand;
                    }
                    if (spine) return .wine;
                    if (bead and off < 0) return .lime;
                    const fleck = art_hash.at(paint.fl(v), paint.fl(off + 3), 0) % 5 == 0;
                    return if (fleck) .orange else .rust;
                },
                1 => {
                    if (edge) return if (c.lit or c.hone) .lime else .green;
                    if (spine) return .wine;
                    if (@abs(off - 0.2) < 0.45 and v < r_.reach - 1.5) return .green;
                    if (bead and off < 0.3) return .lime;
                    const fleck = art_hash.at(paint.fl(v), paint.fl(off + 5), 0) % 6 == 0;
                    return if (fleck) .orange else .rust;
                },
                else => {
                    if (edge) return if (c.lit or c.hone) .snow else .lime;
                    if (spine) return .navy;
                    if (@abs(off - 0.3) < 0.4 and v < r_.reach - 1) return .lime;
                    const speck = art_hash.at(paint.fl(v * 1.5), paint.fl(off + 11), 0) % 9 == 0;
                    if (speck) return .snow;
                    return .green;
                },
            }
        }
    }.f;
}

// the Reaper's thin crescent (Chrono Trigger Macabre & Reaper studied): a pale rim on the
// tip's path thinning to nothing at the tail; the sap shows from level 2, at 3 a green wake
// breaking into drops behind the head
fn smear_sap(comptime level: blade_room.Look) paint.SmearFn {
    const rims = [blade_room.looks][3]palette.Color{
        .{ .snow, .sand, .rust },
        .{ .snow, .lime, .green },
        .{ .snow, .lime, .green },
    };
    const rim = rims[level];
    return struct {
        fn f(t: f32, d: f32, _: f32, x: i32, yy: i32) palette.Color {
            const thick = 0.6 + (2.2 + @as(f32, level) * 0.8) * std.math.pow(f32, t, 1.2);
            if (d < -0.5 or d > thick) return .clear;
            if (t < 0.25 and art_hash.at(x, yy, 0) % 3 != 0) return .clear;
            if (d < 0.5 and t > 0.55) return rim[0];
            if (d < 1.4) return rim[1];
            const notch = art_hash.at(@divFloor(x, 2), yy, 0) % 3 == 0;
            if (level == 2 and d > thick - 1 and notch) return .clear;
            return rim[2];
        }
    }.f;
}

// Fallow: a hooked cut that flares (Final Fantasy 6 weapon hits studied), then breaks into sap
// drops that fall; the drops turn green from level 2, the hook too at 3
fn sap(pen: Pen, k: u2, level: blade_room.Look) void {
    const cut: palette.Color = if (level == 2) .lime else .sand;
    const drop: palette.Color = if (level == 0) .rust else .green;
    switch (k) {
        0 => {
            pen.ring(6, 200, 330, .snow);
            pen.ring(5, 210, 320, cut);
            pen.seg(.{ 5, -3 }, .{ 7, 1 }, cut);
            pen.set(0, 0, .snow);
        },
        1 => {
            pen.ring(6, 230, 320, cut);
            pen.set(-3, 1, drop);
            pen.set(1, 2, .lime);
            pen.set(4, 1, drop);
        },
        else => {
            pen.set(-3, 4, drop);
            pen.set(1, 6, drop);
            pen.set(4, 4, .lime);
        },
    }
}

/// frame k of the hit of a look of `level`
pub fn hit(pen: Pen, level: blade_room.Look, k: u2) void {
    sap(pen, k, level);
}
