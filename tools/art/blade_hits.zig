//! the blade level hits (kb/design.txt blade levels): each look's 3 frames at the contact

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

pub const frames = 3;
/// the hit cell, px a side; its middle is the contact
pub const cell_px = 48;

/// frame k (0..2) of a look's hit into a cell_px grid
pub fn draw(grid: Grid, weapon: looks.Weapon, level: u2, k: u2) void {
    const c = [2]i32{ cell_px / 2, cell_px / 2 };
    const pen: Pen = .{ .grid = grid, .c = c };
    switch (weapon) {
        .sword => switch (level) {
            0 => hook(pen, k),
            1 => slash(pen, k),
            else => saw(pen, k),
        },
        .great => switch (level) {
            0 => girder(pen, k),
            1 => truss(pen, k),
            else => span(pen, k),
        },
        .saber => switch (level) {
            0 => lamp(pen, k, .{ y, b }),
            1 => lamp(pen, k, .{ s, o }),
            else => fire(pen, k),
        },
        .moon => moon(pen, k),
        .scythe => sap(pen, k, level),
        .dreck => splatter(pen, k, level),
    }
}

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

    fn box(p: Pen, x: i32, yy: i32, bw: i32, bh: i32, color: Color) void {
        var j: i32 = 0;
        while (j < bh) : (j += 1) {
            var i: i32 = 0;
            while (i < bw) : (i += 1) p.set(x + i, yy + j, color);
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
