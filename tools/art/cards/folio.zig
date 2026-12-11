//! the layout of the card binder's folio: belt slots and pockets

const std = @import("std");
const Canvas = @import("Canvas.zig");

const C = Canvas;

pub const w = 240;
pub const h = 176;
pub const belt_x = 15;
pub const belt_pitch = 33;
pub const belt_y = 21;
pub const pocket_x = 129;
pub const pocket_pitch_x = 52;
pub const pocket_y = 18;
pub const pocket_pitch_y = 76;

// FIXME: another hand rolled hash (the one hash thread: engine util/rng.zig FIXME); w, h, belt_*
// and pocket_* are src/game/art/card_parts.zig's folio numbers again (cards.zig FIXME)
fn hash(x: i32, y: i32) u32 {
    var v: u32 = @bitCast(x *% 73856093 ^ y *% 19349663);
    v ^= v >> 13;
    v *%= 0x5bd1e995;
    v ^= v >> 15;
    return v;
}

fn cap(c: Canvas, x: i32, y: i32, sx: i32, sy: i32) void {
    var j: i32 = 0;
    while (j < 13) : (j += 1) {
        var i: i32 = 0;
        while (i < 13 - j) : (i += 1) {
            const edge = i + j >= 12 or i == 0 or j == 0;
            c.put(x + i * sx, y + j * sy, if (edge) C.ink else if (i + j < 3) C.peach else C.sand);
        }
    }
    c.put(x + 3 * sx, y + 3 * sy, C.orange);
    c.put(x + 2 * sx, y + 5 * sy, C.orange);
    c.put(x + 5 * sx, y + 2 * sy, C.orange);
}

pub fn draw(arena: std.mem.Allocator) !Canvas {
    const c = try C.init(arena, w, h);
    c.rect(0, 0, w, h, C.ink);
    c.rect(1, 1, w - 2, h - 2, C.sand);
    var y: i32 = 1;
    while (y < h - 1) : (y += 1) {
        var x: i32 = 1;
        while (x < w - 1) : (x += 1) {
            const r = hash(x, y) % 100;
            if (r < 7) c.put(x, y, C.peach) else if (r < 13) c.put(x, y, C.orange);
        }
    }
    var x: i32 = 4;
    while (x < w - 4) : (x += 5) {
        c.rect(x, 3, 3, 1, C.rust);
        c.rect(x, h - 4, 3, 1, C.rust);
    }
    y = 4;
    while (y < h - 4) : (y += 5) {
        c.rect(3, y, 1, 3, C.rust);
        c.rect(w - 4, y, 1, 3, C.rust);
    }
    c.rect(5, 5, w - 10, h - 10, C.ink);
    c.rect(6, 6, w - 12, h - 12, C.wine);
    c.rect(116, 6, 8, h - 12, C.ink);
    c.rect(117, 6, 6, h - 12, C.navy);
    c.rect(119, 6, 1, h - 12, C.blue);
    for ([_]i32{ 30, 80, 130 }) |ry| {
        c.rect(115, ry, 10, 10, C.ink);
        c.rect(116, ry + 1, 8, 8, C.sand);
        c.rect(116, ry + 7, 8, 2, C.orange);
        c.rect(116, ry + 1, 8, 1, C.peach);
        c.rect(119, ry + 3, 2, 3, C.ink);
    }
    c.rect(7, 7, 108, 51, C.ink);
    c.rect(8, 8, 106, 49, C.rust);
    c.rect(8, 8, 106, 1, C.peach);
    x = 10;
    while (x < 112) : (x += 4) {
        c.rect(x, 9, 2, 1, C.sand);
        c.rect(x, 55, 2, 1, C.sand);
    }
    c.rect(8, 28, 5, 14, C.ink);
    c.rect(9, 29, 3, 12, C.sand);
    c.rect(10, 33, 1, 4, C.ink);
    for (0..3) |k| {
        const sx: i32 = belt_x + @as(i32, @intCast(k)) * belt_pitch;
        c.rect(sx - 1, belt_y - 1, 26, 34, C.ink);
        c.rect(sx, belt_y, 24, 32, C.navy);
        c.rect(sx, belt_y, 24, 1, C.blue);
    }
    c.rect(8, 60, 106, 1, C.rust);
    for (0..2) |row| for (0..2) |col| {
        const px: i32 = pocket_x + @as(i32, @intCast(col)) * pocket_pitch_x;
        const py: i32 = pocket_y + @as(i32, @intCast(row)) * pocket_pitch_y;
        c.rect(px - 1, py - 1, 48, 64, C.ink);
        c.rect(px, py, 46, 62, C.rust);
        c.rect(px, py, 46, 1, C.peach);
        c.rect(px + 1, py + 1, 44, 1, C.wine);
        c.rect(px + 1, py + 60, 44, 1, C.wine);
        c.rect(px + 1, py + 2, 1, 58, C.wine);
        c.rect(px + 44, py + 2, 1, 58, C.wine);
        c.checker(px + 2, py + 2, 42, 58, C.wine, 0);
    };
    cap(c, 1, 1, 1, 1);
    cap(c, w - 2, 1, -1, 1);
    cap(c, 1, h - 2, 1, -1);
    cap(c, w - 2, h - 2, -1, -1);
    return c;
}
