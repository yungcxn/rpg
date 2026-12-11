//! the layout of one card face: plate, gold plate and parts

const std = @import("std");
const Canvas = @import("Canvas.zig");
const arts = @import("arts.zig");

const C = Canvas;

// FIXME: kind is a bare usize, gold is "kind == kinds - 1" in four places (and cards.zig), and
// kinds = 5 copies the game's Kind enum: take cards.Kind; w, h, the plate and mini sizes are
// src/game/art/card_parts.zig's numbers again (cards.zig FIXME)
pub const w = 44;
pub const h = 60;
pub const plate_y = 31;
pub const plate_x = 3;
pub const plate_w = 38;
pub const plate_h = 23;
pub const gold_plate_h = 24;
pub const kinds = 5;

const sparkle_per_mille = 45;

const Look = struct { main: u8, light: u8, dark: u8, ground: u8, plate: u8 };

const looks = [kinds]Look{
    .{ .main = C.red, .light = C.pink, .dark = C.wine, .ground = C.pink, .plate = C.snow },
    .{ .main = C.wine, .light = C.navy, .dark = C.ink, .ground = C.blue, .plate = C.snow },
    .{ .main = C.green, .light = C.lime, .dark = C.navy, .ground = C.green, .plate = C.snow },
    .{ .main = C.purple, .light = C.pink, .dark = C.ink, .ground = C.purple, .plate = C.snow },
    .{ .main = C.sand, .light = C.peach, .dark = C.orange, .ground = C.orange, .plate = C.sand },
};

// FIXME: look_of has no caller
pub fn look_of(kind: usize) Look {
    return looks[kind];
}

// FIXME: folio.zig's hash again with a seed: one hash (engine util/rng.zig FIXME)
fn hash(x: i32, y: i32, seed: u32) u32 {
    var v: u32 = @bitCast(x *% 73856093 ^ y *% 19349663);
    v ^= seed *% 2654435761;
    v ^= v >> 13;
    v *%= 0x5bd1e995;
    v ^= v >> 15;
    return v;
}

fn rounded(c: Canvas, x: i32, y: i32, rw: i32, rh: i32, color: u8) void {
    c.rect(x, y, rw, rh, color);
    c.put(x, y, C.clear);
    c.put(x + rw - 1, y, C.clear);
    c.put(x, y + rh - 1, C.clear);
    c.put(x + rw - 1, y + rh - 1, C.clear);
}

pub fn face(arena: std.mem.Allocator, index: usize, kind: usize) !Canvas {
    const look = looks[kind];
    const gold = kind == kinds - 1;
    const c = try C.init(arena, w, h);
    rounded(c, 0, 0, w, h, C.ink);
    rounded(c, 1, 1, w - 2, h - 2, if (gold) C.peach else C.sky);
    c.rect(2, 2, w - 4, h - 4, look.main);
    c.rect(2, 2, w - 4, 1, look.light);
    c.rect(2, 2, 1, h - 4, look.light);
    c.rect(2, h - 3, w - 4, 1, look.dark);
    c.rect(w - 3, 2, 1, h - 4, look.dark);
    c.rect(3, 3, w - 6, 28, C.ink);
    c.rect(4, 4, 36, 26, look.plate);
    const art = try C.init(arena, arts.window_w, arts.window_h);
    arts.ground(art, look.ground);
    try arts.scenes[index](arena, art);
    c.blit(art, 4, 4);
    const rows: i32 = if (gold) gold_plate_h else plate_h;
    c.rect(plate_x - 1, plate_y - 1, plate_w + 2, rows + 2, C.ink);
    c.rect(plate_x, plate_y, plate_w, rows, if (gold) C.ink else look.plate);
    if (gold) {
        c.rect(plate_x, plate_y, plate_w, 1, C.sand);
        c.rect(plate_x, plate_y + rows - 1, plate_w, 1, C.sand);
    }
    c.put(3, 56, look.light);
    c.put(w - 4, 56, look.light);
    c.put(3, 3, look.light);
    c.put(w - 4, 3, look.light);
    const crack = [_][2]i32{
        .{ 28, 56 }, .{ 29, 57 }, .{ 30, 56 }, .{ 31, 57 }, .{ 33, 56 }, .{ 34, 57 },
    };
    for (crack) |q| c.put(q[0], q[1], C.snow);
    if (gold) sparkle(c, index);
    return c;
}

fn sparkle(c: Canvas, seed: usize) void {
    var marked: [w * h]bool = @splat(false);
    var y: i32 = 2;
    while (y < h - 2) : (y += 1) {
        var x: i32 = 2;
        while (x < w - 2) : (x += 1) {
            if (c.at(x, y) != C.sand or marked[@intCast(y * w + x)]) continue;
            const roll = hash(x, y, @intCast(seed + 41)) % 1000;
            if (roll >= sparkle_per_mille) continue;
            c.put(x, y, if (roll % 4 == 0) C.snow else C.peach);
            for ([_][2]i32{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 } }) |d| {
                marked[@intCast((y + d[1]) * w + x + d[0])] = true;
            }
        }
    }
}

pub fn back(arena: std.mem.Allocator) !Canvas {
    const c = try C.init(arena, w, h);
    rounded(c, 0, 0, w, h, C.ink);
    rounded(c, 1, 1, w - 2, h - 2, C.snow);
    c.rect(2, 2, w - 4, h - 4, C.sky);
    c.rect(2, h - 3, w - 4, 1, C.blue);
    c.rect(w - 3, 2, 1, h - 4, C.blue);
    c.rect(3, 3, w - 6, h - 6, C.ink);
    c.rect(4, 4, w - 8, h - 8, C.navy);
    var y: i32 = 4;
    while (y < h - 4) : (y += 1) {
        var x: i32 = 4;
        while (x < w - 4) : (x += 1) {
            if (@mod(x + y, 6) == 0 or @mod(x - y, 6) == 0) c.put(x, y, C.blue);
            if (@mod(x + y, 6) == 0 and @mod(x - y, 12) == 0) c.put(x, y, C.sky);
        }
    }
    y = 4;
    while (y < h - 4) : (y += 1) {
        var x: i32 = 4;
        while (x < w - 4) : (x += 1) {
            const rim = @min(@min(x - 4, w - 5 - x), @min(y - 4, h - 5 - y));
            const dx: f32 = @floatFromInt(x - 22);
            const dy: f32 = @floatFromInt(y - 40);
            const rub = dx * dx / 90 + dy * dy / 60 < 1;
            const roll = hash(x, y, 7) % 100;
            const chance: u32 = if (rub) 22 else if (rim < 2) 45 else if (rim < 4) 18 else 0;
            if (roll < chance) c.put(x, y, if (roll % 3 == 0) C.snow else C.sky);
        }
    }
    var k: i32 = 0;
    while (k < 34) : (k += 1) {
        const px = 5 + k;
        const py = 51 - @divTrunc(k * 42, 34);
        c.put(px, py, if (@mod(k, 4) == 3) C.navy else C.sky);
        c.put(px + 1, py, C.ink);
    }
    return c;
}

pub fn thumb(arena: std.mem.Allocator, face_src: Canvas, gold: bool) !Canvas {
    const src = if (gold) try sand_plate(arena, face_src) else face_src;
    const c = try C.init(arena, w / 2, h / 2);
    for (0..c.h) |j| for (0..c.w) |i| {
        c.put(@intCast(i), @intCast(j), pick(src, @intCast(i * 2), @intCast(j * 2), 2, 2));
    };
    return c;
}

// the gold name plate is dark to hold the gold name; a thumb shows no name, so at half size
// the plate would read as a dark slab instead of a gold card
fn sand_plate(arena: std.mem.Allocator, src: Canvas) !Canvas {
    const c = try C.init(arena, w, h);
    @memcpy(c.px, src.px);
    c.rect(plate_x, plate_y, plate_w, gold_plate_h, C.sand);
    return c;
}

pub fn half(arena: std.mem.Allocator, src: Canvas) !Canvas {
    const c = try C.init(arena, w / 2, h);
    for (0..c.h) |j| for (0..c.w) |i| {
        c.put(@intCast(i), @intCast(j), pick(src, @intCast(i * 2), @intCast(j), 2, 1));
    };
    return c;
}

fn pick(src: Canvas, x: i32, y: i32, bw: i32, bh: i32) u8 {
    var count: [16]u8 = @splat(0);
    var j: i32 = 0;
    while (j < bh) : (j += 1) {
        var i: i32 = 0;
        while (i < bw) : (i += 1) count[src.at(x + i, y + j)] += 1;
    }
    var best: u8 = 0;
    var best_n: u8 = 0;
    for (count[1..], 1..) |n, color| {
        if (n > best_n or (n == best_n and n > 0 and color == C.ink)) {
            best = @intCast(color);
            best_n = n;
        }
    }
    if (count[0] * 2 >= bw * bh) return C.clear;
    return best;
}

pub fn edge(arena: std.mem.Allocator, kind: usize) !Canvas {
    const look = looks[kind];
    const c = try C.init(arena, 4, h);
    c.rect(0, 1, 4, h - 2, C.ink);
    c.rect(1, 1, 2, h - 2, look.main);
    c.rect(1, 1, 1, h - 2, look.light);
    return c;
}

pub fn mini(arena: std.mem.Allocator, kind: usize, lit: bool) !Canvas {
    const look = looks[kind];
    const c = try C.init(arena, 10, 14);
    c.rect(0, 0, 10, 14, C.ink);
    c.rect(1, 1, 8, 12, look.main);
    c.rect(1, 1, 8, 1, look.light);
    c.rect(2, 2, 6, 6, if (lit) look.plate else C.navy);
    if (lit) {
        c.rect(4, 3, 2, 4, C.ink);
        c.rect(3, 6, 1, 1, C.ink);
        c.rect(6, 6, 1, 1, C.ink);
    }
    c.rect(2, 9, 6, 3, if (lit) look.plate else C.navy);
    if (lit and kind == kinds - 1) c.rect(2, 9, 6, 3, C.ink);
    if (lit and kind == kinds - 1) c.rect(3, 10, 4, 1, C.sand);
    c.put(0, 0, C.clear);
    c.put(9, 0, C.clear);
    c.put(0, 13, C.clear);
    c.put(9, 13, C.clear);
    return c;
}

// FIXME: mini and mini_back clear their four corners by hand: rounded() above does it
pub fn mini_back(arena: std.mem.Allocator) !Canvas {
    const c = try C.init(arena, 10, 14);
    c.rect(0, 0, 10, 14, C.ink);
    c.rect(1, 1, 8, 12, C.sky);
    c.rect(2, 2, 6, 10, C.navy);
    c.checker(2, 2, 6, 10, C.blue, 0);
    c.put(0, 0, C.clear);
    c.put(9, 0, C.clear);
    c.put(0, 13, C.clear);
    c.put(9, 13, C.clear);
    return c;
}

pub fn mini_empty(arena: std.mem.Allocator) !Canvas {
    const c = try C.init(arena, 10, 14);
    c.frame(0, 0, 10, 14, C.wine);
    c.checker(1, 1, 8, 12, C.navy, 0);
    return c;
}
