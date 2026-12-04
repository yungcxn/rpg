const std = @import("std");
const png = @import("png");
const cli = @import("../cli.zig");
const Grid = @import("../Grid.zig");
const Ctx = @import("Ctx.zig");
const Sheet = @import("Sheet.zig");
const args = @import("args.zig");
const tiles = args.tiles;
const rect_arg = args.rect;
const tile_px = args.tile_px;
const read = Sheet.read;
const write = Sheet.write;
const save = Sheet.save;

const max_orphans_listed = 24;

const navy = 3;

const ground_rows = 5;

pub fn ground_shadows(gpa: std.mem.Allocator, g: Grid, cw: usize, ch: usize, mask: []bool) !usize {
    @memset(mask, false);
    const seen = try gpa.alloc(bool, g.px.len);
    defer gpa.free(seen);
    @memset(seen, false);
    const pending = try gpa.alloc(usize, g.px.len);
    defer gpa.free(pending);
    const area = try gpa.alloc(usize, g.px.len);
    defer gpa.free(area);
    var n: usize = 0;
    for (0..g.h) |y| for (0..g.w) |x| {
        const start = y * g.w + x;
        if (seen[start] or g.px[start] != navy) continue;
        const x0 = x / cw * cw;
        const y0 = y / ch * ch;
        var top: usize = 1;
        pending[0] = start;
        seen[start] = true;
        var len: usize = 0;
        var touches_clear = false;
        var lowest: usize = 0;
        while (top > 0) {
            top -= 1;
            const i = pending[top];
            area[len] = i;
            len += 1;
            const px = i % g.w;
            const py = i / g.w;
            lowest = @max(lowest, py - y0);
            for (0..3) |dy| for (0..3) |dx| {
                if (dx == 1 and dy == 1) continue;
                if (px + dx < x0 + 1 or py + dy < y0 + 1) continue;
                if (px + dx > x0 + cw or py + dy > y0 + ch) continue;
                const q = (py + dy - 1) * g.w + px + dx - 1;
                if (g.px[q] == 0 and (dx == 1 or dy == 1)) touches_clear = true;
                if (g.px[q] == navy and !seen[q]) {
                    seen[q] = true;
                    pending[top] = q;
                    top += 1;
                }
            };
        }
        if (!touches_clear or lowest + ground_rows < ch) continue;
        for (area[0..len]) |i| mask[i] = true;
        n += len;
    };
    return n;
}

fn lint(gpa: std.mem.Allocator, out: *std.Io.Writer, g: Grid, cw: usize, ch: usize) !void {
    var listed: [max_orphans_listed]usize = undefined;
    const n = Grid.orphans(g, &listed);
    try out.print("orphans {d}", .{n});
    for (listed[0..@min(n, listed.len)]) |i| try out.print(" {d},{d}", .{ i % g.w, i / g.w });
    try out.writeAll("\ncolors");
    var count: [Grid.glyphs.len]usize = @splat(0);
    for (g.px) |p| count[p] += 1;
    for (count, 0..) |c, i| if (c > 0) try out.print(" {c}={d}", .{ Grid.glyphs[i], c });
    const mask = try gpa.alloc(bool, g.px.len);
    defer gpa.free(mask);
    const fits = g.w % cw == 0 and g.h % ch == 0;
    const shadows = if (fits) try ground_shadows(gpa, g, cw, ch, mask) else 0;
    try out.print("\nground shadow px {d}\n", .{shadows});
}

test "ground shadows: navy touching clear at the bottom goes, enclosed navy stays" {
    const gpa = std.testing.allocator;
    var line: usize = 0;
    const g = try Grid.parse(gpa,
        \\..kk..
        \\.kuuk.
        \\.kunk.
        \\.kuuk.
        \\.kuuk.
        \\.kuuk.
        \\nkkkkn
        \\.nnnn.
    , &line);
    defer gpa.free(g.px);
    var mask: [6 * 8]bool = undefined;
    try std.testing.expectEqual(@as(usize, 6), try ground_shadows(gpa, g, 6, 8, &mask));
    try std.testing.expect(!mask[2 * 6 + 3]);
    try std.testing.expect(mask[7 * 6 + 1] and mask[6 * 6]);
}

const sprite_regions = [_][6]usize{
    .{ 0, 33, 4, 2, 1, 2 }, // princess
    .{ 0, 35, 5, 2, 1, 2 }, // player idle
    .{ 0, 37, 24, 2, 1, 2 }, // player walk
    .{ 0, 39, 36, 2, 1, 2 }, // player rolls
    .{ 0, 11, 3, 2, 1, 2 }, // sunflower
    .{ 4, 11, 4, 4, 2, 4 }, // tree, forest
    .{ 0, 46, 5, 1, 1, 1 }, // grass tufts, sprout, flowers
    .{ 0, 47, 3, 1, 1, 1 }, // lantern, apple, lantern in hand
    .{ 4, 47, 1, 1, 1, 1 }, // soda
    .{ 0, 50, 8, 1, 1, 1 }, // sign, chests, thorns, mushrooms, firefly, cable
    .{ 0, 51, 1, 3, 1, 3 }, // streetlamp
    .{ 1, 51, 1, 2, 1, 2 }, // vending machine
    .{ 2, 51, 1, 4, 1, 4 }, // power pole
    .{ 3, 51, 3, 2, 3, 2 }, // car
    .{ 0, 55, 3, 1, 1, 1 }, // pot, rock, bush
    .{ 7, 55, 3, 1, 1, 1 }, // fence: left end, middle, right end
    .{ 4, 57, 2, 2, 2, 2 }, // well
    .{ 6, 57, 2, 2, 2, 2 }, // dish
    .{ 0, 59, 5, 4, 5, 4 }, // house
    .{ 24, 63, 16, 2, 1, 2 }, // player swing
    .{ 0, 63, 8, 2, 1, 2 }, // player hurt, hurt flash
    .{ 0, 41, 11, 1, 1, 1 }, // rogue robot
    .{ 0, 42, 3, 2, 1, 2 }, // training dummy
};

test "sprites carry no baked ground shadows" {
    const gpa = std.testing.allocator;
    const img = try png.decode(gpa, @embedFile("sheet_png"));
    defer gpa.free(img.px);
    for (sprite_regions) |r| {
        const g = try read(gpa, img, tiles(r[0], r[1], r[2], r[3]));
        defer gpa.free(g.px);
        const mask = try gpa.alloc(bool, g.px.len);
        defer gpa.free(mask);
        const n = try ground_shadows(gpa, g, r[4] * tile_px, r[5] * tile_px, mask);
        if (n != 0) std.debug.print("baked shadow at tiles {d},{d}: {d} px\n", .{ r[0], r[1], n });
        try std.testing.expectEqual(@as(usize, 0), n);
    }
}

pub fn lint_command(c: *Ctx, out: *std.Io.Writer, a: []const []const u8) !void {
    const arena = c.arena;
    var rest: []const []const u8 = &.{};
    const g = try c.area(a, &rest);
    const cw = if (rest.len > 0) try cli.number(usize, rest[0]) * tile_px else tile_px;
    const ch = if (rest.len > 1) try cli.number(usize, rest[1]) * tile_px else 2 * tile_px;
    try lint(arena, out, g, cw, ch);
}

pub fn unshadow_command(c: *Ctx, out: *std.Io.Writer, a: []const []const u8) !void {
    const arena = c.arena;
    const io = c.io;
    if (a.len != 6) return args.usage(out);
    const r = try rect_arg(a);
    const g = try read(arena, try c.sheet(), r);
    const mask = try arena.alloc(bool, g.px.len);
    const cw = try cli.number(usize, a[4]) * tile_px;
    const n = try ground_shadows(arena, g, cw, try cli.number(usize, a[5]) * tile_px, mask);
    for (g.px, mask) |*p, m| if (m) {
        p.* = 0;
    };
    try write(try c.sheet(), r.x, r.y, g);
    try save(io, arena, try c.sheet());
    try out.print("cleared {d} ground shadow px\n", .{n});
}
