//! the land page as the build drew it: every place inked, none shared, paints and joins by hand

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const anim = @import("engine:shader/anim.zig");
const base_sheet = @import("base/sheet.zig");
const palette = @import("palette");
const land_pack = @import("land/pack.zig");
const Piece = @import("land/Piece.zig");
const LandTree = @import("land/Tree.zig");
const land_drawn = @import("land/drawn.zig");

const tile_px = layout.tile_px;
const page_y = layout.second_page_row * tile_px;

// px x, y of a piece on the page; clear outside its tiles
fn px_of(at: Piece, x: i32, y: i32) palette.Color {
    if (x < 0 or y < 0 or x >= at.w * @as(i32, tile_px) or y >= at.h * @as(i32, tile_px)) {
        return .clear;
    }
    const left: u32 = @as(u32, at.tx) * tile_px;
    const top: u32 = page_y + @as(u32, at.ty) * tile_px;
    const px = base_sheet.pixel(left + @as(u32, @intCast(x)), top + @as(u32, @intCast(y)));
    return @fromBackingInt(@intCast(px));
}

test "every piece, paint, ground and tree is inked at its place and shares it with none" {
    var taken: [256 * 256]bool = @splat(false);
    for (land_pack.drawn) |one| try check_place(one.name, one.at, &taken);
    for (land_pack.placed) |one| {
        try check_place(one.name, one.at, &taken);
        try std.testing.expect(one.at.ty + one.at.h <= land_pack.rows);
        if (one.made != .ground) continue;
        for (0..one.at.w) |x| try check_ink(one.name, .{
            .tx = @intCast(one.at.tx + x),
            .ty = one.at.ty,
            .w = 1,
            .h = 1,
        });
    }
}

fn check_ink(name: []const u8, at: Piece) !void {
    // clear in its set: the grass it lies on shows
    if (std.mem.eql(u8, name, "cut_grass")) return;
    if (base_sheet.block_drawn(at.tx, @as(u16, layout.second_page_row) + at.ty, at.w, at.h)) return;
    std.debug.print("{s}: nothing drawn at {d},{d} {d}x{d}\n", .{ name, at.tx, at.ty, at.w, at.h });
    return error.EmptyPlace;
}

fn check_place(name: []const u8, at: Piece, taken: *[256 * 256]bool) !void {
    try check_ink(name, at);
    for (at.ty..@as(usize, at.ty) + at.h) |ty| for (at.tx..@as(usize, at.tx) + at.w) |tx| {
        if (taken[ty * 256 + tx]) {
            std.debug.print("{s}: tile {d},{d} is another's too\n", .{ name, tx, ty });
            return error.PlaceShared;
        }
        taken[ty * 256 + tx] = true;
    };
}

test "a paint: all swaps at once, ink beside an empty px kept" {
    const crown = land_drawn.land.c_shorepine;
    const at = land_pack.of(land_drawn.land.c_shorepine_own);
    var inside: usize = 0;
    for (0..crown.h * tile_px) |row| for (0..crown.w * tile_px) |column| {
        const x: i32 = @intCast(column);
        const y: i32 = @intCast(row);
        const outer = px_of(crown, x - 1, y) == .clear or px_of(crown, x + 1, y) == .clear or
            px_of(crown, x, y - 1) == .clear or px_of(crown, x, y + 1) == .clear;
        const drawn = px_of(crown, x, y);
        const want: palette.Color = switch (drawn) {
            .lime => .sand,
            .green => .lime,
            .navy => .green,
            .ink => if (outer) .ink else .navy,
            .clear, .wine, .red, .rust, .orange, .sand, .purple => drawn,
            .blue, .pink, .sky, .peach, .snow => drawn,
        };
        inside += @intFromBool(drawn == .ink and !outer);
        try std.testing.expectEqual(want, px_of(at, x, y));
    };
    try std.testing.expect(inside > 0);
}

test "an edge tile of the road: the sand under it, its rust border, green blades outside" {
    const cell: layout.Cell = @bitCast(land_pack.ground(.road, 1, 0, 1 | 2));
    const at: Piece = .{ .tx = cell.tx, .ty = cell.ty, .w = 1, .h = 1 };
    var parts: std.EnumSet(palette.Color) = .empty;
    for (0..tile_px) |row| for (0..tile_px) |column| {
        const x: i32 = @intCast(column);
        const y: i32 = @intCast(row);
        const part = px_of(land_drawn.land.edge3b, x, y);
        parts.insert(part);
        const want: palette.Color = switch (part) {
            .clear => .clear,
            .rust => .rust,
            .green, .navy, .blue => .green,
            // the second drawing (3 + 1) lies on the second of the road's three fills
            .orange, .sand => px_of(land_drawn.land.beach_a, x, y),
            .ink, .wine, .red, .lime, .purple, .pink, .sky, .peach, .snow => return error.NoPart,
        };
        try std.testing.expectEqual(want, px_of(at, x, y));
    };
    try std.testing.expect(parts.contains(.rust) and parts.contains(.orange));
}

test "a tree: its crown over its trunk, navy shade 2 px below the crown, the feet at the bottom" {
    const oak = land_pack.of(LandTree.kinds.oak);
    // the crown 54 x 40 over the trunk 39 x 36 by 8 px: 54 x 68, on 4 x 5 tiles from px 5, 12
    try std.testing.expectEqual([3]u8{ 4, 5, 79 }, .{ oak.w, oak.h, oak.stands.? });
    var shaded: usize = 0;
    for (0..5 * tile_px) |row| for (0..4 * tile_px) |column| {
        const x: i32 = @intCast(column);
        const y: i32 = @intCast(row);
        const crown_x = x - 5 + 2;
        const crown_y = y - 12 + 8;
        const crown = px_of(land_drawn.land.c_oak, crown_x, crown_y);
        const above = px_of(land_drawn.land.c_oak, crown_x, crown_y - 2);
        const trunk = px_of(land_drawn.land.t_stout, x - 12 + 11, y - 44 + 12);
        const in_shade = above != .clear and trunk != .clear and trunk != .ink;
        const under: palette.Color = if (in_shade) .navy else trunk;
        shaded += @intFromBool(in_shade and crown == .clear);
        try std.testing.expectEqual(if (crown != .clear) crown else under, px_of(oak, x, y));
    };
    try std.testing.expect(shaded > 0);
}

test "a map cell and a sprite of the page read their px 256 tile rows down, the feet as drawn" {
    const t = std.testing;
    const at = land_pack.of(land_drawn.iron.base);
    const cell = land_pack.tile(at, 2, 1);
    const cell_origin = anim.origin(cell, 1, 1, 0, 0) +
        layout.page_origin(layout.Cell, "tint", cell);
    const x = @as(u32, at.tx) * tile_px;
    const y = page_y + @as(u32, at.ty) * tile_px;
    try t.expectEqual(x + 2 * tile_px | (y + tile_px) << 16, cell_origin);

    const sprite = land_pack.sprite(at, 0, 0);
    const origin = anim.origin(sprite.cell, at.w, at.h, 0, 0) +
        layout.page_origin(layout.Size, "second_page", sprite.size);
    try t.expectEqual(x | y << 16, origin);
    // its feet stand on row 40 of 48
    try t.expectEqual(7, layout.get_int(layout.Size, "feet_up", sprite.size));
}

test "every piece that stands reaches its feet as a sprite" {
    inline for (comptime std.meta.declarations(land_drawn)) |set| {
        const Set = @field(land_drawn, set);
        inline for (comptime std.meta.declarations(Set)) |name| {
            const at = comptime land_pack.of(@field(Set, name));
            const sprite = land_pack.sprite(at, 0, 0);
            const feet_up = layout.get_int(layout.Size, "feet_up", sprite.size);
            const row = at.h * @as(i32, tile_px) - 1 - feet_up;
            try std.testing.expectEqual(at.stands orelse row, row);
        }
    }
}
