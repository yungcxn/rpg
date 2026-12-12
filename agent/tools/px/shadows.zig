//! px audit: orphan pixels, colour use and baked ground shadows of a sheet area

const std = @import("std");
const palette = @import("palette");
const png = @import("png");
const Ctx = @import("Ctx.zig");
const Command = @import("Command.zig");
const sheet = @import("sheet.zig");
const args = @import("args.zig");
const art = @import("art");

const max_orphans_listed = 24;

const navy = @backingInt(palette.Color.navy);

const ground_rows = 5;

pub fn ground_shadows(
    gpa: std.mem.Allocator,
    grid: art.Grid,
    cell_w: usize,
    cell_h: usize,
    mask: []bool,
) !usize {
    @memset(mask, false);
    const seen = try gpa.alloc(bool, grid.px.len);
    defer gpa.free(seen);
    @memset(seen, false);
    var queue: std.ArrayList(usize) = .empty;
    defer queue.deinit(gpa);
    var n: usize = 0;
    for (0..grid.h) |y| for (0..grid.w) |x| {
        const start = y * grid.w + x;
        const cell: Cell = .{
            .grid = grid,
            .seen = seen,
            .x0 = x / cell_w * cell_w,
            .y0 = y / cell_h * cell_h,
            .w = cell_w,
            .h = cell_h,
        };
        if (!cell.joins(start)) continue;
        queue.clearRetainingCapacity();
        try queue.append(gpa, start);
        _ = try art.flood.spread(gpa, &queue, grid.w, grid.h, .eight, cell);
        var touches_clear = false;
        var lowest: usize = 0;
        for (queue.items) |at| {
            lowest = @max(lowest, at / grid.w - cell.y0);
            touches_clear = touches_clear or cell.by_clear(at);
        }
        if (!touches_clear or lowest + ground_rows < cell_h) continue;
        for (queue.items) |at| mask[at] = true;
        n += queue.items.len;
    };
    return n;
}

// a navy px of one sprite cell not yet in a shadow
const Cell = struct {
    grid: art.Grid,
    seen: []bool,
    x0: usize,
    y0: usize,
    w: usize,
    h: usize,

    fn holds(cell: Cell, x: usize, y: usize) bool {
        return x >= cell.x0 and y >= cell.y0 and x < cell.x0 + cell.w and y < cell.y0 + cell.h;
    }

    pub fn joins(cell: Cell, at: usize) bool {
        const x = at % cell.grid.w;
        const y = at / cell.grid.w;
        if (!cell.holds(x, y) or cell.seen[at] or cell.grid.px[at] != navy) return false;
        cell.seen[at] = true;
        return true;
    }

    // a clear px beside it (4 way) inside the cell
    fn by_clear(cell: Cell, at: usize) bool {
        const x = at % cell.grid.w;
        const y = at / cell.grid.w;
        const sides = [_][2]isize{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 } };
        for (sides) |side| {
            const nx = @as(isize, @intCast(x)) + side[0];
            const ny = @as(isize, @intCast(y)) + side[1];
            if (nx < 0 or ny < 0) continue;
            const ux: usize = @intCast(nx);
            const uy: usize = @intCast(ny);
            if (!cell.holds(ux, uy)) continue;
            if (cell.grid.px[uy * cell.grid.w + ux] == 0) return true;
        }
        return false;
    }
};

fn audit(
    gpa: std.mem.Allocator,
    out: *std.Io.Writer,
    grid: art.Grid,
    cell_w: usize,
    cell_h: usize,
) !void {
    var listed: [max_orphans_listed]usize = undefined;
    const n = art.Grid.orphans(grid, &listed);
    try out.print("orphans {d}", .{n});
    for (listed[0..@min(n, listed.len)]) |i| try out.print(" {d},{d}", .{ i % grid.w, i / grid.w });
    try out.writeAll("\ncolors");
    var count: [art.Grid.glyphs.len]usize = @splat(0);
    for (grid.px) |p| count[p] += 1;
    for (count, 0..) |used, i| if (used > 0) try out.print(
        " {c}={d}",
        .{ art.Grid.glyphs[i], used },
    );
    const mask = try gpa.alloc(bool, grid.px.len);
    defer gpa.free(mask);
    const fits = grid.w % cell_w == 0 and grid.h % cell_h == 0;
    const shadows = if (fits) try ground_shadows(gpa, grid, cell_w, cell_h, mask) else 0;
    try out.print("\nground shadow px {d}\n", .{shadows});
}

test "ground shadows: navy touching clear at the bottom goes, enclosed navy stays" {
    const gpa = std.testing.allocator;
    var line: usize = 0;
    const grid = try art.Grid.parse(gpa,
        \\..kk..
        \\.kuuk.
        \\.kunk.
        \\.kuuk.
        \\.kuuk.
        \\.kuuk.
        \\nkkkkn
        \\.nnnn.
    , &line);
    defer gpa.free(grid.px);
    var mask: [6 * 8]bool = undefined;
    try std.testing.expectEqual(@as(usize, 6), try ground_shadows(gpa, grid, 6, 8, &mask));
    try std.testing.expect(!mask[2 * 6 + 3]);
    try std.testing.expect(mask[7 * 6 + 1] and mask[6 * 6]);
}

// FIXME: 23 unnamed tuples of sheet tile coords and cell sizes that drift as the sheet grows: take
// the rects from the game's sheet cells (src/game/art) the sprites use (cx-px-shadow-cells)
const sprite_regions = [_][6]usize{
    .{ 0, 33, 4, 2, 1, 2 },
    .{ 0, 35, 5, 2, 1, 2 },
    .{ 0, 37, 24, 2, 1, 2 },
    .{ 0, 39, 36, 2, 1, 2 },
    .{ 0, 11, 3, 2, 1, 2 },
    .{ 4, 11, 4, 4, 2, 4 },
    .{ 0, 46, 5, 1, 1, 1 },
    .{ 0, 47, 3, 1, 1, 1 },
    .{ 4, 47, 1, 1, 1, 1 },
    .{ 0, 50, 8, 1, 1, 1 },
    .{ 0, 51, 1, 3, 1, 3 },
    .{ 1, 51, 1, 2, 1, 2 },
    .{ 2, 51, 1, 4, 1, 4 },
    .{ 3, 51, 3, 2, 3, 2 },
    .{ 0, 55, 3, 1, 1, 1 },
    .{ 7, 55, 3, 1, 1, 1 },
    .{ 4, 57, 2, 2, 2, 2 },
    .{ 6, 57, 2, 2, 2, 2 },
    .{ 0, 59, 5, 4, 5, 4 },
    .{ 24, 63, 16, 2, 1, 2 },
    .{ 0, 63, 8, 2, 1, 2 },
    .{ 0, 41, 11, 1, 1, 1 },
    .{ 0, 42, 3, 2, 1, 2 },
};

test "sprites carry no baked ground shadows" {
    const gpa = std.testing.allocator;
    const img = try png.decode(gpa, @embedFile("sheet_png"));
    defer gpa.free(img.px);
    for (sprite_regions) |region| {
        const grid = try sheet.read(
            gpa,
            img,
            art.Rect.tiles(region[0], region[1], region[2], region[3]),
        );
        defer gpa.free(grid.px);
        const mask = try gpa.alloc(bool, grid.px.len);
        defer gpa.free(mask);
        const n = try ground_shadows(
            gpa,
            grid,
            region[4] * art.Grid.tile_px,
            region[5] * art.Grid.tile_px,
            mask,
        );
        if (n != 0) {
            std.debug.print("baked shadow at tiles {d},{d}: {d} px\n", .{
                region[0], region[1], n,
            });
        }
        try std.testing.expectEqual(@as(usize, 0), n);
    }
}

pub fn audit_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    var rest: []const []const u8 = &.{};
    const grid = try ctx.area(words, &rest);
    const cell_w = if (rest.len > 0) try art.cli.number(
        usize,
        rest[0],
    ) * art.Grid.tile_px else art.Grid.tile_px;
    const cell_h = if (rest.len > 1) try art.cli.number(
        usize,
        rest[1],
    ) * art.Grid.tile_px else 2 * art.Grid.tile_px;
    try audit(arena, out, grid, cell_w, cell_h);
}

pub fn unshadow_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    if (words.len != 6) return error.Usage;
    const rect = try args.rect(words);
    const grid = try sheet.read(arena, try ctx.sheet(), rect);
    const mask = try arena.alloc(bool, grid.px.len);
    const cell_w = try art.cli.number(usize, words[4]) * art.Grid.tile_px;
    const cell_h = try art.cli.number(usize, words[5]) * art.Grid.tile_px;
    const n = try ground_shadows(arena, grid, cell_w, cell_h, mask);
    for (grid.px, mask) |*pixel, masked| if (masked) {
        pixel.* = 0;
    };
    try sheet.write(try ctx.sheet(), rect.x, rect.y, grid);
    try ctx.save_sheet();
    try out.print("cleared {d} ground shadow px\n", .{n});
}

pub const commands = [_]Command{
    .{
        .name = "audit",
        .args = "<area> [cell_w cell_h]",
        .help =
        \\orphan pixels, color use, baked ground shadows (in sprites of cell_w x cell_h tiles,
        \\default 1x2)
        ,
        .run = audit_command,
    },
    .{
        .name = "unshadow",
        .args = "<tx> <ty> <w> <h> <cell_w> <cell_h>",
        .help = "clear the baked ground shadows of those sprites",
        .run = unshadow_command,
    },
};
