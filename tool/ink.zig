//! build step: the baked sheet's ink per tile and pixel column (layout: art/base/ink.zig)

// usage: ink <sheet.png> <ink.bin>: the derived sheet (blade pack rows included)
const std = @import("std");
const blob = @import("blob");
const png = @import("png");
const art = @import("art");
const art_ink = @import("art_ink");

pub fn bake(gpa: std.mem.Allocator, sheet: art.Grid) !art_ink.Blob {
    const tile = art_ink.tile_px;
    if (sheet.w % tile != 0 or sheet.h % tile != 0) return error.NotTiles;
    const tiles_w = sheet.w / tile;
    const tiles = tiles_w * (sheet.h / tile);
    var fields: [5][]u8 = undefined;
    for (&fields) |*field| field.* = try gpa.alloc(u8, tiles);
    const x0, const x1, const y0, const y1, const bright_w = fields;
    for (0..tiles) |i| {
        const left = i % tiles_w * tile;
        const top = i / tiles_w * tile;
        const box = sheet.inked(.{ left, top, tile, tile }) orelse
            art.Grid.Box{ .x0 = left + tile, .y0 = top + tile, .x1 = left, .y1 = top };
        x0[i] = @intCast(box.x0 - left);
        x1[i] = @intCast(box.x1 - left);
        y0[i] = @intCast(box.y0 - top);
        y1[i] = @intCast(box.y1 - top);
        bright_w[i] = 0;
        for (0..tile) |y| for (0..tile) |x| {
            const bright = sheet.at(left + x, top + y) > 1;
            if (bright) bright_w[i] = @max(bright_w[i], @as(u8, @intCast(x + 1)));
        };
    }
    const column_top = try gpa.alloc(u8, sheet.w * (sheet.h / tile));
    for (column_top, 0..) |*top, i| {
        const x = i % sheet.w;
        const row = i / sheet.w * tile;
        top.* = for (0..tile) |y| {
            if (sheet.at(x, row + y) != 0) break @intCast(y);
        } else art_ink.none;
    }
    return .{
        .tiles_w = @intCast(tiles_w),
        .x0 = x0,
        .x1 = x1,
        .y0 = y0,
        .y1 = y1,
        .bright_w = bright_w,
        .column_top = column_top,
    };
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(gpa);
    if (argv.len != 3) return error.Usage;
    const bytes = try std.Io.Dir.cwd().readFileAlloc(init.io, argv[1], gpa, .unlimited);
    const img = try png.decode(gpa, bytes);
    const sheet = try art.Grid.of_image(gpa, img, .{ 0, 0, img.w, img.h });
    try blob.bake(gpa, init.io, argv[2], try bake(gpa, sheet));
}

test "a tile's box, its bright width and the column tops" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const sheet = try art.Grid.init(arena, 16, 16);
    sheet.put(3, 5, .ink);
    sheet.put(9, 7, .wine);
    const ink = try bake(arena, sheet);
    try std.testing.expectEqualSlices(
        u8,
        &.{ 3, 10, 5, 8, 10 },
        &.{ ink.x0[0], ink.x1[0], ink.y0[0], ink.y1[0], ink.bright_w[0] },
    );
    try std.testing.expectEqual(16, ink.column_top.len);
    try std.testing.expectEqual(5, ink.column_top[3]);
    try std.testing.expectEqual(7, ink.column_top[9]);
    try std.testing.expectEqual(art_ink.none, ink.column_top[0]);
}
