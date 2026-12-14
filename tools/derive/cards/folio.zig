//! the layout of the card binder's folio: belt slots and pockets

const std = @import("std");
const art = @import("art");
const palette = @import("palette");

const card_rows = @import("card_rows");

const w = card_rows.folio_w;
const h = card_rows.folio_h;

fn cap(canvas: art.Grid, x: i32, y: i32, sx: i32, sy: i32) void {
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
            canvas.put(x + i * sx, y + j * sy, color);
        }
    }
    canvas.put(x + 3 * sx, y + 3 * sy, .orange);
    canvas.put(x + 2 * sx, y + 5 * sy, .orange);
    canvas.put(x + 5 * sx, y + 2 * sy, .orange);
}

pub fn draw(arena: std.mem.Allocator) !art.Grid {
    const canvas = try art.Grid.init(arena, w, h);
    canvas.rect(0, 0, w, h, .ink);
    canvas.rect(1, 1, w - 2, h - 2, .sand);
    var y: i32 = 1;
    while (y < h - 1) : (y += 1) {
        var x: i32 = 1;
        while (x < w - 1) : (x += 1) {
            const noise = art.hash.at(x, y, 0) % 100;
            if (noise < 7) canvas.put(x, y, .peach) else if (noise < 13) canvas.put(x, y, .orange);
        }
    }
    var x: i32 = 4;
    while (x < w - 4) : (x += 5) {
        canvas.rect(x, 3, 3, 1, .rust);
        canvas.rect(x, h - 4, 3, 1, .rust);
    }
    y = 4;
    while (y < h - 4) : (y += 5) {
        canvas.rect(3, y, 1, 3, .rust);
        canvas.rect(w - 4, y, 1, 3, .rust);
    }
    canvas.rect(5, 5, w - 10, h - 10, .ink);
    canvas.rect(6, 6, w - 12, h - 12, .wine);
    canvas.rect(116, 6, 8, h - 12, .ink);
    canvas.rect(117, 6, 6, h - 12, .navy);
    canvas.rect(119, 6, 1, h - 12, .blue);
    for ([_]i32{ 30, 80, 130 }) |ry| {
        canvas.rect(115, ry, 10, 10, .ink);
        canvas.rect(116, ry + 1, 8, 8, .sand);
        canvas.rect(116, ry + 7, 8, 2, .orange);
        canvas.rect(116, ry + 1, 8, 1, .peach);
        canvas.rect(119, ry + 3, 2, 3, .ink);
    }
    canvas.rect(7, 7, 108, 51, .ink);
    canvas.rect(8, 8, 106, 49, .rust);
    canvas.rect(8, 8, 106, 1, .peach);
    x = 10;
    while (x < 112) : (x += 4) {
        canvas.rect(x, 9, 2, 1, .sand);
        canvas.rect(x, 55, 2, 1, .sand);
    }
    canvas.rect(8, 28, 5, 14, .ink);
    canvas.rect(9, 29, 3, 12, .sand);
    canvas.rect(10, 33, 1, 4, .ink);
    for (0..3) |k| {
        const sx: i32 = card_rows.belt_at[0] + @as(i32, @intCast(k)) * card_rows.belt_pitch;
        const sy = card_rows.belt_at[1];
        canvas.rect(sx - 1, sy - 1, card_rows.slot_w + 2, card_rows.slot_h + 2, .ink);
        canvas.rect(sx, sy, card_rows.slot_w, card_rows.slot_h, .navy);
        canvas.rect(sx, sy, card_rows.slot_w, 1, .blue);
    }
    canvas.rect(8, 60, 106, 1, .rust);
    for (0..2) |row| for (0..2) |col| {
        const pitch = card_rows.pocket_pitch;
        const px: i32 = card_rows.pocket_at[0] + @as(i32, @intCast(col)) * pitch[0];
        const py: i32 = card_rows.pocket_at[1] + @as(i32, @intCast(row)) * pitch[1];
        canvas.rect(px - 1, py - 1, card_rows.pocket_w + 2, card_rows.pocket_h + 2, .ink);
        canvas.rect(px, py, card_rows.pocket_w, card_rows.pocket_h, .rust);
        canvas.rect(px, py, 46, 1, .peach);
        canvas.rect(px + 1, py + 1, 44, 1, .wine);
        canvas.rect(px + 1, py + 60, 44, 1, .wine);
        canvas.rect(px + 1, py + 2, 1, 58, .wine);
        canvas.rect(px + 44, py + 2, 1, 58, .wine);
        canvas.checker(px + 2, py + 2, 42, 58, .wine, 0);
    };
    cap(canvas, 1, 1, 1, 1);
    cap(canvas, w - 2, 1, -1, 1);
    cap(canvas, 1, h - 2, 1, -1);
    cap(canvas, w - 2, h - 2, -1, -1);
    return canvas;
}
