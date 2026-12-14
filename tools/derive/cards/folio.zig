//! the layout of the card binder's folio: belt slots and pockets

const std = @import("std");
const art = @import("art");
const palette = @import("palette");

const card_rows = @import("card_rows");

const w = card_rows.folio_w;
const h = card_rows.folio_h;

fn cap(c: art.Grid, x: i32, y: i32, sx: i32, sy: i32) void {
    var j: i32 = 0;
    while (j < 13) : (j += 1) {
        var i: i32 = 0;
        while (i < 13 - j) : (i += 1) {
            const edge = i + j >= 12 or i == 0 or j == 0;
            const color: palette.Color = color: {
                if (edge) break :color .ink;
                if (i + j < 3) break :color .peach;
                break :color .sand;
            };
            c.put(x + i * sx, y + j * sy, color);
        }
    }
    c.put(x + 3 * sx, y + 3 * sy, .orange);
    c.put(x + 2 * sx, y + 5 * sy, .orange);
    c.put(x + 5 * sx, y + 2 * sy, .orange);
}

pub fn draw(arena: std.mem.Allocator) !art.Grid {
    const c = try art.Grid.init(arena, w, h);
    c.rect(0, 0, w, h, .ink);
    c.rect(1, 1, w - 2, h - 2, .sand);
    var y: i32 = 1;
    while (y < h - 1) : (y += 1) {
        var x: i32 = 1;
        while (x < w - 1) : (x += 1) {
            const r = art.hash.at(x, y, 0) % 100;
            if (r < 7) c.put(x, y, .peach) else if (r < 13) c.put(x, y, .orange);
        }
    }
    var x: i32 = 4;
    while (x < w - 4) : (x += 5) {
        c.rect(x, 3, 3, 1, .rust);
        c.rect(x, h - 4, 3, 1, .rust);
    }
    y = 4;
    while (y < h - 4) : (y += 5) {
        c.rect(3, y, 1, 3, .rust);
        c.rect(w - 4, y, 1, 3, .rust);
    }
    c.rect(5, 5, w - 10, h - 10, .ink);
    c.rect(6, 6, w - 12, h - 12, .wine);
    c.rect(116, 6, 8, h - 12, .ink);
    c.rect(117, 6, 6, h - 12, .navy);
    c.rect(119, 6, 1, h - 12, .blue);
    for ([_]i32{ 30, 80, 130 }) |ry| {
        c.rect(115, ry, 10, 10, .ink);
        c.rect(116, ry + 1, 8, 8, .sand);
        c.rect(116, ry + 7, 8, 2, .orange);
        c.rect(116, ry + 1, 8, 1, .peach);
        c.rect(119, ry + 3, 2, 3, .ink);
    }
    c.rect(7, 7, 108, 51, .ink);
    c.rect(8, 8, 106, 49, .rust);
    c.rect(8, 8, 106, 1, .peach);
    x = 10;
    while (x < 112) : (x += 4) {
        c.rect(x, 9, 2, 1, .sand);
        c.rect(x, 55, 2, 1, .sand);
    }
    c.rect(8, 28, 5, 14, .ink);
    c.rect(9, 29, 3, 12, .sand);
    c.rect(10, 33, 1, 4, .ink);
    for (0..3) |k| {
        const sx: i32 = card_rows.belt_at[0] + @as(i32, @intCast(k)) * card_rows.belt_pitch;
        const sy = card_rows.belt_at[1];
        c.rect(sx - 1, sy - 1, card_rows.slot_w + 2, card_rows.slot_h + 2, .ink);
        c.rect(sx, sy, card_rows.slot_w, card_rows.slot_h, .navy);
        c.rect(sx, sy, card_rows.slot_w, 1, .blue);
    }
    c.rect(8, 60, 106, 1, .rust);
    for (0..2) |row| for (0..2) |col| {
        const pitch = card_rows.pocket_pitch;
        const px: i32 = card_rows.pocket_at[0] + @as(i32, @intCast(col)) * pitch[0];
        const py: i32 = card_rows.pocket_at[1] + @as(i32, @intCast(row)) * pitch[1];
        c.rect(px - 1, py - 1, card_rows.pocket_w + 2, card_rows.pocket_h + 2, .ink);
        c.rect(px, py, card_rows.pocket_w, card_rows.pocket_h, .rust);
        c.rect(px, py, 46, 1, .peach);
        c.rect(px + 1, py + 1, 44, 1, .wine);
        c.rect(px + 1, py + 60, 44, 1, .wine);
        c.rect(px + 1, py + 2, 1, 58, .wine);
        c.rect(px + 44, py + 2, 1, 58, .wine);
        c.checker(px + 2, py + 2, 42, 58, .wine, 0);
    };
    cap(c, 1, 1, 1, 1);
    cap(c, w - 2, 1, -1, 1);
    cap(c, 1, h - 2, 1, -1);
    cap(c, w - 2, h - 2, -1, -1);
    return c;
}
