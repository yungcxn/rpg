//! the blade level hits (kb/design.txt blade levels): each look's 3 frames at the contact
// FIXME: a weapon level's hit lives here behind a 10 by 3 switch while its blade and smear sit
// in blade_looks.zig's table: a hit fn in Look puts all three in one row (and in the per weapon
// files of the blade_looks.zig FIXME); the same colour aliases and stale mock path as there

// ported from the weapon-look mockups the user picked (agent/crew/weapon-look-1/mock.zig
// drawHit), drawn for a right facing swing around the hit cell's middle; the game shows them
// as one particle stepping through its frames (particles.zig blade_hit), mirrored facing left
const std = @import("std");
const palette = @import("palette");
const Grid = @import("Grid.zig");
const looks = @import("blade_looks.zig");

const Color = palette.Color;
const w = Color.wine;
const r = Color.red;
const u_ = Color.rust;
const o = Color.orange;
const s = Color.sand;
const b = Color.blue;
const y = Color.sky;
const e = Color.peach;
const W = Color.snow;
const n = Color.navy;
const pu = Color.purple;
const gn = Color.green;
const li = Color.lime;

// FIXME: frames and cell_px have no reader outside this file: bladepack.zig uses blade_pack.zig
// hit_frames and hit_cell_px, the same numbers: import those
pub const frames = 3;
/// the hit cell, px a side; its middle is the contact
pub const cell_px = 48;

/// frame k (0..2) of a look's hit into a cell_px grid
pub fn draw(grid: Grid, weapon: looks.Weapon, level: u2, k: u2) void {
    const c = [2]i32{ cell_px / 2, cell_px / 2 };
    const pen: Pen = .{ .grid = grid, .c = c };
    switch (weapon) {
        .hedgecutter => switch (level) {
            0 => hook(pen, k),
            1 => slash(pen, k),
            else => saw(pen, k),
        },
        .bridgebreaker => switch (level) {
            0 => girder(pen, k),
            1 => truss(pen, k),
            else => span(pen, k),
        },
        .wren => switch (level) {
            0 => lamp(pen, k, .{ y, b }),
            1 => lamp(pen, k, .{ s, o }),
            else => fire(pen, k),
        },
        .moon => moon(pen, k),
        .fallow => sap(pen, k, level),
        .dreck => splatter(pen, k, level),
        .shears => switch (level) {
            0 => snip(pen, k),
            1 => cross(pen, k),
            else => deep(pen, k),
        },
        .reach => switch (level) {
            0 => parted(pen, k),
            1 => peal(pen, k),
            else => horns(pen, k),
        },
        .boulderhead => switch (level) {
            0 => clods(pen, k),
            1 => shock(pen, k),
            else => flour(pen, k),
        },
        .wellchain => switch (level) {
            0 => clank(pen, k),
            1 => rakes(pen, k),
            else => pull(pen, k),
        },
    }
}

// FIXME: Pen is a sixth bounds checked canvas (set, a bresenham seg, ring, box) beside Grid,
// cards/Canvas.zig (line, arc, rect) and draw.zig: its shapes join the one Grid drawing lib
// lines and boxes around the contact c
const Pen = struct {
    grid: Grid,
    c: [2]i32,

    fn set(p: Pen, x: i32, yy: i32, color: Color) void {
        const at = [2]i32{ p.c[0] + x, p.c[1] + yy };
        if (at[0] < 0 or at[1] < 0 or at[0] >= p.grid.w or at[1] >= p.grid.h) return;
        const i = @as(usize, @intCast(at[1])) * p.grid.w + @as(usize, @intCast(at[0]));
        p.grid.px[i] = @backingInt(color);
    }

    fn seg(p: Pen, from: [2]i32, to: [2]i32, color: Color) void {
        var at = from;
        const dx: i32 = @intCast(@abs(to[0] - from[0]));
        const dy: i32 = -@as(i32, @intCast(@abs(to[1] - from[1])));
        const sx: i32 = if (from[0] < to[0]) 1 else -1;
        const sy: i32 = if (from[1] < to[1]) 1 else -1;
        var err = dx + dy;
        while (true) {
            p.set(at[0], at[1], color);
            if (at[0] == to[0] and at[1] == to[1]) break;
            const e2 = 2 * err;
            if (e2 >= dy) {
                err += dy;
                at[0] += sx;
            }
            if (e2 <= dx) {
                err += dx;
                at[1] += sy;
            }
        }
    }

    fn ray(p: Pen, r0: f32, r1: f32, deg: f32, color: Color) void {
        p.seg(polar(r0, deg), polar(r1, deg), color);
    }

    fn ring(p: Pen, radius: f32, from: f32, to: f32, color: Color) void {
        var a = from;
        while (a <= to) : (a += 2) {
            const q = polar(radius, a);
            p.set(q[0], q[1], color);
        }
    }

    fn spiral(p: Pen, at: [2]i32, radius: [2]f32, from: f32, turn: f32, color: Color) void {
        var a: f32 = 0;
        while (a <= @abs(turn)) : (a += 4) {
            const grown = radius[0] + (radius[1] - radius[0]) * a / @abs(turn);
            const q = polar(grown, from + std.math.sign(turn) * a);
            p.set(at[0] + q[0], at[1] + q[1], color);
        }
    }

    fn moved(p: Pen, x: i32) Pen {
        return .{ .grid = p.grid, .c = .{ p.c[0] + x, p.c[1] } };
    }

    fn box(p: Pen, x: i32, yy: i32, bw: i32, bh: i32, color: Color) void {
        var j: i32 = 0;
        while (j < bh) : (j += 1) {
            var i: i32 = 0;
            while (i < bw) : (i += 1) p.set(x + i, yy + j, color);
        }
    }

    fn ellipse(p: Pen, rx: f32, ry: f32, from: f32, to: f32, color: Color) void {
        var a = from;
        while (a < to) : (a += 3) {
            const q = std.math.degreesToRadians(a);
            p.set(@intFromFloat(@round(@cos(q) * rx)), @intFromFloat(@round(@sin(q) * ry)), color);
        }
    }

    fn zig(p: Pen, dy: i32, half: i32, amp: i32, color: Color) void {
        var x = -half;
        var prev = [2]i32{ -half, dy };
        while (x <= half) : (x += 3) {
            const k = @divFloor(x + half, 3);
            const at = [2]i32{ x, dy + (if (@mod(k, 2) == 0) -amp else amp) };
            p.seg(prev, at, color);
            prev = at;
        }
    }
};

fn polar(radius: f32, deg: f32) [2]i32 {
    const a = deg * std.math.pi / 180;
    return .{ @intFromFloat(@round(@cos(a) * radius)), @intFromFloat(@round(@sin(a) * radius)) };
}

// Hedgecutter 1: a hooked tear and warm sparks, rust flakes falling after
fn hook(p: Pen, k: u2) void {
    switch (k) {
        0 => {
            p.ring(5, -70, 190, W);
            p.ring(4, -70, 190, W);
            p.ring(3, -40, 160, s);
            for ([_]f32{ -30, 35 }) |a| p.ray(7, 10, a, o);
            p.ray(7, 9, 100, o);
        },
        1 => {
            p.ring(6, -50, 150, s);
            for ([_]f32{ -30, 35 }) |a| p.ray(10, 12, a, o);
            p.box(-6, 6, 2, 1, u_);
            p.box(8, -2, 1, 2, u_);
        },
        else => {
            p.box(-7, 9, 2, 1, u_);
            p.box(9, 2, 1, 2, u_);
            p.set(13, 3, o);
        },
    }
}

// Hedgecutter 2: the wire's twang, a zigzag snapping straight
fn slash(p: Pen, k: u2) void {
    switch (k) {
        0 => {
            p.zig(0, 9, 3, W);
            p.zig(1, 9, 3, y);
            p.ray(11, 13, 0, s);
            p.ray(11, 13, 180, s);
        },
        1 => {
            p.zig(0, 12, 1, y);
            p.set(15, -1, s);
            p.set(-15, 1, s);
        },
        else => {
            p.set(17, -1, s);
            p.set(-17, 2, y);
        },
    }
}

// Hedgecutter 3: a bite, a row of teeth flashing, sparks thrown down off them
fn saw(p: Pen, k: u2) void {
    switch (k) {
        0 => {
            var t: i32 = -6;
            while (t <= 6) : (t += 4) {
                p.seg(.{ t - 2, 1 }, .{ t, -2 }, W);
                p.seg(.{ t, -2 }, .{ t + 2, 1 }, W);
            }
            p.seg(.{ -8, 2 }, .{ 8, 2 }, y);
            for ([_]f32{ 60, 100, 140 }) |a| p.ray(5, 8, a, o);
        },
        1 => {
            var t: i32 = -6;
            while (t <= 6) : (t += 4) p.set(t, -2, y);
            p.ray(9, 11, 60, o);
            p.ray(9, 11, 100, o);
            p.ray(9, 11, 140, s);
        },
        else => {
            p.set(7, 12, o);
            p.set(-5, 13, u_);
        },
    }
}

// Bridgebreaker 1: a flat heavy shock, wide arms along the ground, rubble thrown up, dust after
fn girder(p: Pen, k: u2) void {
    switch (k) {
        0 => {
            p.box(-9, 0, 19, 1, W);
            p.box(-5, -1, 11, 3, W);
            p.box(-1, -4, 3, 9, W);
            p.box(-12, 0, 3, 1, y);
            p.box(10, 0, 3, 1, y);
            p.box(-1, -6, 3, 2, y);
        },
        1 => {
            p.box(-15, 0, 5, 1, y);
            p.box(11, 0, 5, 1, y);
            p.box(-1, -1, 3, 3, W);
            for ([_]i32{ -1, 1 }) |side| {
                p.box(side * 6 - 1, -6, 2, 2, s);
                p.set(side * 6, -5, u_);
                p.box(side * 3 - 1, -9, 2, 2, s);
                p.set(side * 3, -8, u_);
            }
        },
        else => {
            for ([_]i32{ -1, 1 }) |side| {
                p.box(side * 8 - 1, -3, 2, 2, u_);
                p.box(side * 4 - 1, -5, 2, 2, s);
                p.set(side * 12, 1, e);
            }
            p.box(-18, 1, 3, 1, e);
            p.box(16, 1, 3, 1, e);
        },
    }
}

const rivet_angles = [_]f32{ -150, -90, -30, 30, 90, 150 };

// Bridgebreaker 2: a hard flash and the rivets shot out of the span
fn truss(p: Pen, k: u2) void {
    switch (k) {
        0 => {
            p.box(-1, -3, 3, 7, W);
            p.box(-3, -1, 7, 3, W);
            for (rivet_angles) |a| {
                const q = polar(6, a);
                p.box(q[0], q[1], 2, 2, y);
            }
        },
        1 => {
            p.box(-1, -1, 2, 2, y);
            for (rivet_angles) |a| {
                const q = polar(10, a);
                p.box(q[0], q[1], 2, 2, W);
                const near = polar(8, a);
                p.set(near[0], near[1], y);
            }
        },
        else => for (rivet_angles) |a| {
            const q = polar(13, a);
            p.box(q[0], q[1] + 2, 2, 1, b);
        },
    }
}

const crack = [_][2]i32{ .{ -7, -6 }, .{ -2, -2 }, .{ -4, 1 }, .{ 2, 3 }, .{ 0, 5 }, .{ 7, 7 } };
const flakes = [_][2]i32{ .{ 5, -5 }, .{ -7, 4 }, .{ 8, 1 }, .{ -3, -7 }, .{ 2, 8 } };

// Bridgebreaker 3: a crack snapping across the target and red paint flakes, stronger than the
// mockup's (the user 2026-12-07): a flash at its heart, five flakes a frame flying out
fn span(p: Pen, k: u2) void {
    switch (k) {
        0 => {
            for (crack[0 .. crack.len - 1], crack[1..]) |a, z| {
                p.seg(a, z, W);
                p.seg(.{ a[0] + 1, a[1] }, .{ z[0] + 1, z[1] }, e);
            }
            p.box(-1, -1, 3, 3, W);
            for (flakes) |f| p.box(f[0], f[1], 2, 1, r);
        },
        1 => {
            for (crack[0 .. crack.len - 1], crack[1..]) |a, z| {
                p.seg(a, z, y);
                p.seg(.{ a[0] + 1, a[1] }, .{ z[0] + 1, z[1] }, r);
            }
            for (flakes, 0..) |f, i| {
                const color = if (i % 2 == 0) r else w;
                p.box(@divTrunc(f[0] * 3, 2), @divTrunc(f[1] * 3, 2), 2, 1, color);
            }
            p.set(10, 2, s);
            p.set(-10, -2, s);
        },
        else => {
            for (flakes, 0..) |f, i| {
                p.box(f[0] * 2, f[1] * 2 + 2, 2, 1, if (i % 2 == 0) r else w);
            }
            p.set(1, 0, r);
        },
    }
}

// Wren 1 and 2: a burst of light, a ring of dots spreading like a signal; level 1 cool, 2 warm
fn lamp(p: Pen, k: u2, colors: [2]Color) void {
    switch (k) {
        0 => {
            p.box(-1, -1, 3, 3, W);
            for (0..8) |q| {
                const at = polar(5, @as(f32, @floatFromInt(q)) * 45);
                p.box(at[0], at[1], 2, 2, colors[0]);
            }
        },
        1 => {
            p.set(0, 0, colors[0]);
            for (0..8) |q| {
                const at = polar(8, @as(f32, @floatFromInt(q)) * 45 + 22);
                p.box(at[0], at[1], 2, 1, colors[1]);
            }
        },
        else => for (0..8) |q| {
            const at = polar(11, @as(f32, @floatFromInt(q)) * 45);
            if (q % 2 == 0) p.set(at[0], at[1], colors[1]);
        },
    }
}

// the moon sword: a cold flash, a snow cross in a sky ring, the ring breaking into puffs, the
// last of them sleepy purple
fn moon(p: Pen, k: u2) void {
    switch (k) {
        0 => {
            p.seg(.{ -2, 0 }, .{ 2, 0 }, W);
            p.seg(.{ 0, -2 }, .{ 0, 2 }, W);
            p.ring(4, 0, 360, y);
        },
        1 => {
            p.ring(6, -60, 60, y);
            p.ring(6, 120, 240, y);
            p.box(-1, -1, 2, 2, W);
            p.box(7, -3, 2, 2, y);
            p.box(-8, 3, 2, 2, n);
        },
        else => {
            p.box(8, -1, 2, 2, b);
            p.box(-9, 5, 2, 2, pu);
            p.set(2, -7, b);
        },
    }
}

// Fallow: a hooked cut that flares (Final Fantasy 6 weapon hits studied), then breaks into sap
// drops that fall; the drops turn green from level 2, the hook too at 3
fn sap(p: Pen, k: u2, level: u2) void {
    const cut: Color = if (level == 2) li else s;
    const drop: Color = if (level == 0) u_ else gn;
    switch (k) {
        0 => {
            p.ring(6, 200, 330, W);
            p.ring(5, 210, 320, cut);
            p.seg(.{ 5, -3 }, .{ 7, 1 }, cut);
            p.set(0, 0, W);
        },
        1 => {
            p.ring(6, 230, 320, cut);
            p.set(-3, 1, drop);
            p.set(1, 2, li);
            p.set(4, 1, drop);
        },
        else => {
            p.set(-3, 4, drop);
            p.set(1, 6, drop);
            p.set(4, 4, li);
        },
    }
}

// Dreck: dirty blood splatter, a short cut, the blood thrown off it dark and grimed (rust,
// then rot green by level), the drops falling
fn splatter(p: Pen, k: u2, level: u2) void {
    const grime: Color = switch (level) {
        0 => w,
        1 => u_,
        else => gn,
    };
    switch (k) {
        0 => {
            p.seg(.{ -3, 2 }, .{ 3, -2 }, W);
            p.seg(.{ -2, 3 }, .{ 4, -1 }, r);
            for ([_][2]i32{ .{ 5, -3 }, .{ 7, -1 }, .{ 6, 2 }, .{ 9, -4 }, .{ 4, -5 } }) |d|
                p.set(d[0], d[1], r);
            p.box(7, -2, 2, 2, grime);
            p.set(10, 0, w);
        },
        1 => {
            for ([_][2]i32{ .{ 7, -2 }, .{ 9, 0 }, .{ 8, 3 }, .{ 11, -3 }, .{ 6, -5 } }) |d|
                p.set(d[0], d[1], r);
            p.box(9, -1, 2, 2, grime);
            p.set(12, 1, w);
            p.set(-1, 1, w);
        },
        else => {
            for ([_][2]i32{ .{ 8, 2 }, .{ 10, 4 }, .{ 12, 1 } }) |d| p.set(d[0], d[1], w);
            p.set(10, 2, grime);
        },
    }
}

// two px tall, the rust or water pair of a flake or a drop
fn puff(p: Pen, x: i32, yy: i32, top: Color, under: Color) void {
    p.box(x, yy, 2, 1, top);
    p.box(x, yy + 1, 2, 1, under);
}

// a ring around a point off the contact
fn ring_at(p: Pen, dx: i32, radius: f32, from: f32, to: f32, color: Color) void {
    const at: Pen = .{ .grid = p.grid, .c = .{ p.c[0] + dx, p.c[1] } };
    at.ring(radius, from, to, color);
}

// Shears 1: a snip, two edges closing on the contact
fn snip(p: Pen, k: u2) void {
    switch (k) {
        0 => {
            p.seg(.{ -5, -4 }, .{ 0, 0 }, W);
            p.seg(.{ -5, 4 }, .{ 0, 0 }, W);
        },
        1 => {
            p.seg(.{ -6, -1 }, .{ 2, 0 }, W);
            p.seg(.{ -6, 1 }, .{ 2, 0 }, y);
            p.box(4, -3, 1, 2, y);
        },
        else => {
            p.box(6, -4, 1, 2, b);
            p.box(3, 3, 1, 2, b);
        },
    }
}

// Shears 2: an x cut, fleece tufts flying
fn cross(p: Pen, k: u2) void {
    switch (k) {
        0 => {
            p.seg(.{ -4, -4 }, .{ 4, 4 }, W);
            p.seg(.{ -4, 4 }, .{ 4, -4 }, W);
            p.seg(.{ -3, -4 }, .{ 4, 3 }, y);
        },
        1 => {
            p.seg(.{ -5, -5 }, .{ 5, 5 }, y);
            p.seg(.{ -5, 5 }, .{ 5, -5 }, y);
            puff(p, 5, -7, W, s);
            puff(p, -7, -4, W, s);
            puff(p, 6, 4, W, s);
        },
        else => {
            puff(p, 7, -6, W, s);
            puff(p, -9, -1, W, s);
            puff(p, 8, 7, s, s);
        },
    }
}

// Shears 3: cut twice, one deep slash and a second beside it, fleece thrown off
fn deep(p: Pen, k: u2) void {
    switch (k) {
        0 => {
            p.seg(.{ -5, -5 }, .{ 4, 4 }, W);
            p.seg(.{ -4, -5 }, .{ 5, 4 }, W);
            p.ray(6, 9, -45, y);
        },
        1 => {
            p.seg(.{ -5, -5 }, .{ 4, 4 }, y);
            p.seg(.{ -2, -7 }, .{ 7, 2 }, W);
            p.seg(.{ -1, -7 }, .{ 8, 2 }, W);
            const beside: Pen = .{ .grid = p.grid, .c = .{ p.c[0] + 2, p.c[1] - 2 } };
            beside.ray(7, 10, 45, W);
            beside.ray(7, 10, -100, y);
            puff(p, 8, -8, W, s);
            puff(p, -8, -3, W, s);
        },
        else => {
            p.seg(.{ -2, -7 }, .{ 7, 2 }, b);
            puff(p, 10, -7, W, s);
            puff(p, -10, -1, s, s);
        },
    }
}

// Shepherd's Reach 1: the herd parted, two brackets thrown apart, dust kicked up
fn parted(p: Pen, k: u2) void {
    switch (k) {
        0 => {
            p.box(-1, -2, 3, 5, W);
            p.box(-2, -1, 5, 3, W);
            p.moved(-3).ring(4, 110, 250, W);
            p.moved(3).ring(4, -70, 70, W);
            p.moved(-4).ring(4, 130, 230, s);
            p.moved(4).ring(4, -50, 50, s);
        },
        1 => {
            p.moved(-5).ring(4, 125, 235, s);
            p.moved(5).ring(4, -55, 55, s);
            puff(p, -2, 4, s, u_);
            puff(p, 1, 5, s, u_);
        },
        else => {
            p.moved(-8).ring(4, 135, 225, s);
            p.moved(8).ring(4, -45, 45, s);
            p.box(-3, 7, 2, 1, s);
        },
    }
}

// Shepherd's Reach 2: the bell's ring rolling out from the contact
fn peal(p: Pen, k: u2) void {
    switch (k) {
        0 => {
            p.ring(6, 0, 360, s);
            p.ring(5, 0, 360, W);
            for ([_]f32{ 0, 90, 180, 270 }) |deg| p.ray(0, 3, deg, W);
            p.moved(-4).ring(5, 120, 240, o);
            p.moved(4).ring(5, -60, 60, o);
        },
        1 => {
            p.ring(6, 0, 360, s);
            p.ring(3, 0, 360, y);
            p.moved(-6).ring(4, 130, 230, W);
            p.moved(6).ring(4, -50, 50, W);
        },
        else => {
            p.ring(9, 0, 360, s);
            p.moved(-10).ring(4, 140, 220, s);
            p.moved(10).ring(4, -40, 40, s);
        },
    }
}

// Shepherd's Reach 3: a long white flash, two ram's horn curls thrown apart, ribbon flecks
fn horns(p: Pen, k: u2) void {
    switch (k) {
        0 => {
            p.seg(.{ -8, 0 }, .{ 8, 0 }, W);
            p.seg(.{ -9, -1 }, .{ 9, -1 }, y);
            p.seg(.{ -9, 1 }, .{ 9, 1 }, y);
            p.spiral(.{ 0, -3 }, .{ 1, 4 }, 90, 300, W);
            p.spiral(.{ 0, 3 }, .{ 1, 4 }, -90, -300, W);
        },
        1 => {
            p.ray(3, 10, 0, y);
            p.ray(3, 10, 180, y);
            p.spiral(.{ 0, -5 }, .{ 1, 5 }, 90, 320, W);
            p.spiral(.{ 0, 5 }, .{ 1, 5 }, -90, -320, W);
            p.box(6, -6, 2, 1, r);
            p.box(-7, 6, 2, 1, r);
        },
        else => {
            p.spiral(.{ 0, -7 }, .{ 2, 5 }, 90, 300, s);
            p.spiral(.{ 0, 7 }, .{ 2, 5 }, -90, -300, s);
            p.box(9, -8, 2, 1, r);
            p.box(-9, 9, 2, 1, w);
        },
    }
}

// Boulderhead 1: the ground cracks under the stone, clods of earth thrown up
fn clods(p: Pen, k: u2) void {
    switch (k) {
        0 => {
            p.ring(3, 180, 360, W);
            p.seg(.{ -5, 3 }, .{ 5, 3 }, n);
            puff(p, -3, -4, u_, w);
            puff(p, 3, -5, u_, w);
        },
        1 => {
            p.seg(.{ -6, 3 }, .{ 6, 3 }, n);
            p.seg(.{ -6, 3 }, .{ -8, 5 }, n);
            puff(p, -5, -7, u_, w);
            puff(p, 5, -8, u_, w);
            puff(p, -8, 0, s, o);
            puff(p, 7, 0, s, o);
        },
        else => {
            p.seg(.{ -6, 3 }, .{ 6, 3 }, n);
            puff(p, -7, -4, u_, w);
            puff(p, 7, -4, u_, w);
            puff(p, -10, 1, s, s);
            puff(p, 10, 1, s, s);
        },
    }
}

// Boulderhead 2: a flattened shock ring on the ground, stone chips flying
fn shock(p: Pen, k: u2) void {
    const ground: Pen = .{ .grid = p.grid, .c = .{ p.c[0], p.c[1] + 2 } };
    switch (k) {
        0 => {
            ground.ellipse(6, 3, 0, 360, W);
            for ([_]f32{ -150, -110, -70, -30 }) |a| p.ray(3, 7, a, W);
        },
        1 => {
            ground.ellipse(10, 4, 0, 360, y);
            ground.ellipse(6, 2, 0, 360, W);
            puff(p, -7, -6, y, b);
            puff(p, 6, -7, y, b);
            puff(p, 2, -9, W, b);
        },
        else => {
            ground.ellipse(13, 5, 0, 180, b);
            puff(p, -10, -7, y, b);
            puff(p, 9, -9, y, b);
        },
    }
}

// Boulderhead 3: the millstone's blow, a white burst, the ground cracked in rays, flour blowing
const flour_rays = [_]f32{ 10, 60, 120, 170, 220, 320 };

fn flour(p: Pen, k: u2) void {
    switch (k) {
        0 => {
            p.box(-1, -2, 3, 5, W);
            p.box(-2, -1, 5, 3, W);
            p.ring(3, 0, 360, W);
            for (flour_rays) |a| p.ray(5, 10, a, n);
        },
        1 => {
            for (flour_rays) |a| p.ray(5, 11, a, n);
            for ([_]f32{ 35, 90, 145, 195, 270, 345 }) |a| {
                const q = polar(7, a);
                puff(p, q[0], q[1], W, s);
                p.set(q[0] + 2, q[1], W);
            }
        },
        else => {
            for (flour_rays) |a| p.ray(7, 11, a, n);
            for ([_]f32{ 40, 95, 150, 200, 265, 340 }) |a| {
                const q = polar(10, a);
                puff(p, q[0], q[1], s, s);
            }
        },
    }
}

// Well Chain 1: a clank of iron, a splash of well water
fn clank(p: Pen, k: u2) void {
    switch (k) {
        0 => {
            for ([_]f32{ -45, 45, 135, 225 }) |a| p.ray(1, 4, a, W);
            p.box(-4, -4, 1, 2, y);
            p.box(4, -5, 1, 2, y);
        },
        1 => {
            for ([_]f32{ -45, 45, 135, 225 }) |a| p.ray(4, 6, a, s);
            p.box(-6, -7, 1, 2, y);
            p.box(6, -8, 1, 2, W);
            p.box(1, -9, 1, 2, y);
            p.box(-2, -7, 1, 2, W);
        },
        else => {
            p.box(-8, -5, 1, 2, y);
            p.box(8, -4, 1, 2, y);
            p.box(1, -6, 1, 2, b);
        },
    }
}

// Well Chain 2: the grapnel's three claw rakes and rust flakes
fn rakes(p: Pen, k: u2) void {
    const colors = [3]Color{ W, o, u_ };
    const reach: i32 = if (k == 2) 3 else 4;
    const short: i32 = @intFromBool(k == 2);
    for (0..3) |j| {
        const dj: i32 = @as(i32, @intCast(j)) * 3 - 3;
        p.seg(.{ -reach, -3 + dj + short }, .{ reach, 2 + dj - short }, colors[k]);
    }
    switch (k) {
        0 => {},
        1 => {
            puff(p, 7, -4, o, u_);
            puff(p, -6, 6, o, u_);
        },
        else => puff(p, 9, -2, u_, w),
    }
}

// Well Chain 3: the pull, field lines bending in to the magnet, loose bolts dragged to the player
fn pull(p: Pen, k: u2) void {
    switch (k) {
        0 => {
            for ([_]f32{ 0, 45, 90, 135, 180, 225, 270, 315 }) |a| {
                p.ray(1, if (@mod(a, 90) == 0) 5 else 3, a, W);
            }
            ring_at(p, 7, 7, 135, 225, W);
            ring_at(p, 11, 11, 145, 215, y);
            ring_at(p, 15, 15, 152, 208, b);
            puff(p, 12, -6, n, n);
            puff(p, 14, 4, n, n);
            puff(p, 9, 8, n, n);
        },
        1 => {
            ring_at(p, 5, 5, 130, 230, W);
            ring_at(p, 8, 8, 140, 220, W);
            ring_at(p, 12, 12, 148, 212, y);
            puff(p, 7, -4, b, n);
            puff(p, 9, 3, b, n);
            puff(p, 6, 6, b, n);
            p.zig(-8, 5, 1, W);
        },
        else => {
            ring_at(p, 3, 4, 125, 235, W);
            ring_at(p, 6, 7, 140, 220, y);
            puff(p, 2, -2, y, b);
            puff(p, 3, 2, y, b);
            puff(p, 2, 4, y, b);
            p.set(0, 0, W);
        },
    }
}

// Wren 3: the swift's long thin cross cut in fire, its heart white hot
fn fire(p: Pen, k: u2) void {
    switch (k) {
        0 => {
            p.seg(.{ -8, -6 }, .{ 8, 6 }, s);
            p.seg(.{ -8, 6 }, .{ 8, -6 }, o);
            p.seg(.{ -7, -6 }, .{ 9, 6 }, r);
            p.box(-1, -1, 3, 3, W);
        },
        1 => {
            p.seg(.{ -5, -4 }, .{ 5, 4 }, o);
            p.seg(.{ -5, 4 }, .{ 5, -4 }, r);
            p.set(0, 0, s);
        },
        else => p.set(0, 0, r),
    }
}

test "every hit draws in its cell on every frame, the first the fullest" {
    var px: [cell_px * cell_px]u8 = undefined;
    const grid: Grid = .{ .w = cell_px, .h = cell_px, .px = &px };
    for (std.enums.values(looks.Weapon)) |weapon| for (0..looks.levels) |level| {
        var inked: [frames]usize = undefined;
        for (0..frames) |k| {
            @memset(&px, 0);
            draw(grid, weapon, @intCast(level), @intCast(k));
            inked[k] = 0;
            for (0..cell_px) |yy| for (0..cell_px) |x| {
                const c = px[yy * cell_px + x];
                if (c == 0) continue;
                inked[k] += 1;
                try std.testing.expect(x > 0 and yy > 0 and x < cell_px - 1 and yy < cell_px - 1);
            };
            try std.testing.expect(inked[k] > 0);
        }
        try std.testing.expect(inked[0] > inked[2]);
    };
}
