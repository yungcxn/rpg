//! the layout of one card face: plate, gold plate and parts

const std = @import("std");
const art = @import("art");
const palette = @import("palette");
const arts = @import("arts.zig");
const cards = @import("cards");
const card_rows = @import("card_rows");

const w = card_rows.card_w;
const h = card_rows.card_h;
const plate_x = card_rows.plate_at[0];
const plate_y = card_rows.plate_at[1];
const plate_w = card_rows.plate_size[0];

const sparkle_per_mille = 45;

const Look = struct {
    main: palette.Color,
    light: palette.Color,
    dark: palette.Color,
    ground: palette.Color,
    plate: palette.Color,
};

const looks = std.enums.EnumArray(cards.Kind, Look).init(.{
    .trigger = .{ .main = .red, .light = .pink, .dark = .wine, .ground = .pink, .plate = .snow },
    .constant = .{ .main = .wine, .light = .navy, .dark = .ink, .ground = .blue, .plate = .snow },
    .field = .{ .main = .green, .light = .lime, .dark = .navy, .ground = .green, .plate = .snow },
    .bound = .{ .main = .purple, .light = .pink, .dark = .ink, .ground = .purple, .plate = .snow },
    .gold = .{ .main = .sand, .light = .peach, .dark = .orange, .ground = .orange, .plate = .sand },
});

fn rounded(c: art.Grid, x: i32, y: i32, rw: i32, rh: i32, color: palette.Color) void {
    c.rect(x, y, rw, rh, color);
    c.put(x, y, .clear);
    c.put(x + rw - 1, y, .clear);
    c.put(x, y + rh - 1, .clear);
    c.put(x + rw - 1, y + rh - 1, .clear);
}

pub fn face(arena: std.mem.Allocator, card: cards.Id, kind: cards.Kind) !art.Grid {
    const look = looks.get(kind);
    const gold = kind == .gold;
    const c = try art.Grid.init(arena, w, h);
    rounded(c, 0, 0, w, h, .ink);
    rounded(c, 1, 1, w - 2, h - 2, if (gold) .peach else .sky);
    c.rect(2, 2, w - 4, h - 4, look.main);
    c.rect(2, 2, w - 4, 1, look.light);
    c.rect(2, 2, 1, h - 4, look.light);
    c.rect(2, h - 3, w - 4, 1, look.dark);
    c.rect(w - 3, 2, 1, h - 4, look.dark);
    c.rect(3, 3, w - 6, 28, .ink);
    c.rect(4, 4, 36, 26, look.plate);
    const scene = try art.Grid.init(arena, arts.window_w, arts.window_h);
    arts.ground(scene, look.ground);
    try arts.scenes.get(card)(arena, scene);
    c.blit(scene, 4, 4);
    const rows: i32 = if (gold) card_rows.gold_plate_h else card_rows.plate_size[1];
    c.rect(plate_x - 1, plate_y - 1, plate_w + 2, rows + 2, .ink);
    c.rect(plate_x, plate_y, plate_w, rows, if (gold) .ink else look.plate);
    if (gold) {
        c.rect(plate_x, plate_y, plate_w, 1, .sand);
        c.rect(plate_x, plate_y + rows - 1, plate_w, 1, .sand);
    }
    c.put(3, 56, look.light);
    c.put(w - 4, 56, look.light);
    c.put(3, 3, look.light);
    c.put(w - 4, 3, look.light);
    const crack = [_][2]i32{
        .{ 28, 56 }, .{ 29, 57 }, .{ 30, 56 }, .{ 31, 57 }, .{ 33, 56 }, .{ 34, 57 },
    };
    for (crack) |q| c.put(q[0], q[1], .snow);
    if (gold) sparkle(c, @backingInt(card));
    return c;
}

fn sparkle(c: art.Grid, seed: usize) void {
    var marked: [w * h]bool = @splat(false);
    var y: i32 = 2;
    while (y < h - 2) : (y += 1) {
        var x: i32 = 2;
        while (x < w - 2) : (x += 1) {
            const sand = c.get(x, y) == @backingInt(palette.Color.sand);
            if (!sand or marked[@intCast(y * w + x)]) continue;
            const roll = art.hash.at(x, y, @intCast(seed + 41)) % 1000;
            if (roll >= sparkle_per_mille) continue;
            c.put(x, y, if (roll % 4 == 0) .snow else .peach);
            for ([_][2]i32{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 } }) |d| {
                marked[@intCast((y + d[1]) * w + x + d[0])] = true;
            }
        }
    }
}

pub fn back(arena: std.mem.Allocator) !art.Grid {
    const c = try art.Grid.init(arena, w, h);
    rounded(c, 0, 0, w, h, .ink);
    rounded(c, 1, 1, w - 2, h - 2, .snow);
    c.rect(2, 2, w - 4, h - 4, .sky);
    c.rect(2, h - 3, w - 4, 1, .blue);
    c.rect(w - 3, 2, 1, h - 4, .blue);
    c.rect(3, 3, w - 6, h - 6, .ink);
    c.rect(4, 4, w - 8, h - 8, .navy);
    var y: i32 = 4;
    while (y < h - 4) : (y += 1) {
        var x: i32 = 4;
        while (x < w - 4) : (x += 1) {
            if (@mod(x + y, 6) == 0 or @mod(x - y, 6) == 0) c.put(x, y, .blue);
            if (@mod(x + y, 6) == 0 and @mod(x - y, 12) == 0) c.put(x, y, .sky);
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
            const roll = art.hash.at(x, y, 7) % 100;
            const chance: u32 = chance: {
                if (rub) break :chance 22;
                if (rim < 2) break :chance 45;
                if (rim < 4) break :chance 18;
                break :chance 0;
            };
            if (roll < chance) c.put(x, y, if (roll % 3 == 0) .snow else .sky);
        }
    }
    var k: i32 = 0;
    while (k < 34) : (k += 1) {
        const px = 5 + k;
        const py = 51 - @divTrunc(k * 42, 34);
        c.put(px, py, if (@mod(k, 4) == 3) .navy else .sky);
        c.put(px + 1, py, .ink);
    }
    return c;
}

pub fn thumb(arena: std.mem.Allocator, face_src: art.Grid, gold: bool) !art.Grid {
    const src = if (gold) try sand_plate(arena, face_src) else face_src;
    const c = try art.Grid.init(arena, card_rows.thumb_w, card_rows.thumb_h);
    for (0..c.h) |j| for (0..c.w) |i| {
        c.put(@intCast(i), @intCast(j), pick(src, @intCast(i * 2), @intCast(j * 2), 2, 2));
    };
    return c;
}

// the gold name plate is dark to hold the gold name; a thumb shows no name, so at half size
// the plate would read as a dark slab instead of a gold card
fn sand_plate(arena: std.mem.Allocator, src: art.Grid) !art.Grid {
    const c = try art.Grid.init(arena, w, h);
    @memcpy(c.px, src.px);
    c.rect(plate_x, plate_y, plate_w, card_rows.gold_plate_h, .sand);
    return c;
}

pub fn half(arena: std.mem.Allocator, src: art.Grid) !art.Grid {
    const c = try art.Grid.init(arena, card_rows.half_w, h);
    for (0..c.h) |j| for (0..c.w) |i| {
        c.put(@intCast(i), @intCast(j), pick(src, @intCast(i * 2), @intCast(j), 2, 1));
    };
    return c;
}

fn pick(src: art.Grid, x: i32, y: i32, bw: i32, bh: i32) palette.Color {
    var count: [16]u8 = @splat(0);
    var j: i32 = 0;
    while (j < bh) : (j += 1) {
        var i: i32 = 0;
        while (i < bw) : (i += 1) count[src.get(x + i, y + j)] += 1;
    }
    var best: u4 = 0;
    var best_n: u8 = 0;
    for (count[1..], 1..) |n, color| {
        if (n > best_n or (n == best_n and n > 0 and color == @backingInt(palette.Color.ink))) {
            best = @intCast(color);
            best_n = n;
        }
    }
    if (count[0] * 2 >= bw * bh) return .clear;
    return @fromBackingInt(best);
}

pub fn edge(arena: std.mem.Allocator, kind: cards.Kind) !art.Grid {
    const look = looks.get(kind);
    const c = try art.Grid.init(arena, card_rows.edge_w, h);
    c.rect(0, 1, 4, h - 2, .ink);
    c.rect(1, 1, 2, h - 2, look.main);
    c.rect(1, 1, 1, h - 2, look.light);
    return c;
}

pub fn mini(arena: std.mem.Allocator, kind: cards.Kind, lit: bool) !art.Grid {
    const look = looks.get(kind);
    const c = try art.Grid.init(arena, card_rows.mini_w, card_rows.mini_h);
    rounded(c, 0, 0, 10, 14, .ink);
    c.rect(1, 1, 8, 12, look.main);
    c.rect(1, 1, 8, 1, look.light);
    c.rect(2, 2, 6, 6, if (lit) look.plate else .navy);
    if (lit) {
        c.rect(4, 3, 2, 4, .ink);
        c.rect(3, 6, 1, 1, .ink);
        c.rect(6, 6, 1, 1, .ink);
    }
    c.rect(2, 9, 6, 3, if (lit) look.plate else .navy);
    if (lit and kind == .gold) c.rect(2, 9, 6, 3, .ink);
    if (lit and kind == .gold) c.rect(3, 10, 4, 1, .sand);
    return c;
}

pub fn mini_back(arena: std.mem.Allocator) !art.Grid {
    const c = try art.Grid.init(arena, card_rows.mini_w, card_rows.mini_h);
    rounded(c, 0, 0, 10, 14, .ink);
    c.rect(1, 1, 8, 12, .sky);
    c.rect(2, 2, 6, 10, .navy);
    c.checker(2, 2, 6, 10, .blue, 0);
    return c;
}

pub fn mini_empty(arena: std.mem.Allocator) !art.Grid {
    const c = try art.Grid.init(arena, card_rows.mini_w, card_rows.mini_h);
    c.frame(0, 0, 10, 14, .wine);
    c.checker(1, 1, 8, 12, .navy, 0);
    return c;
}
