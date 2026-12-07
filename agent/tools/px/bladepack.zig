//! px bladepack: every blade spec rendered in the blade cell, each frame's inked tiles packed

const std = @import("std");
const blob = @import("blob");
const pack = @import("blade_pack");
const blade_room = @import("blade_room");
const png = @import("png");
const blade = @import("blade.zig");
const blade_hits = @import("blade_hits.zig");
const overlay = @import("overlay.zig");
const Ctx = @import("Ctx.zig");
const Grid = @import("../Grid.zig");
const image_file = @import("../image_file.zig");
const palette_rgba = @import("../palette_rgba.zig");

const tile_px = Grid.tile_px;
const room = overlay.cell_room;
const cell_px = [2]usize{
    overlay.overlay_px + room.left + room.right,
    overlay.overlay_px + room.up + room.down,
};
const cell_tiles = [2]usize{ cell_px[0] / tile_px, cell_px[1] / tile_px };
// tile coordinates are u8: the pack ends at row 255
const max_tile = 255;

// a frame's inked tiles: where it sits in its cell and in the pack (tiles), its pixels; at: its
// spec, look, facing and frame (a hit: names.len + its weapon, look, 0, frame)
const Box = struct {
    at: [4]usize = .{ 0, 0, 0, 0 },
    cell: [2]usize,
    w: usize,
    h: usize,
    px: []const u8,
    x: usize = 0,
    y: usize = 0,
};

// <sheet.png> <pack.png> <pack.bin> then the specs, names by facings in blade_pack order
pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    const specs = pack.names.len * pack.facings.len;
    if (words.len != 3 + specs) return error.Usage;
    const sheet = try image_file.read_png(io, arena, words[0]);

    var boxes: std.ArrayList(Box) = .empty;
    var shared: [pack.names.len][pack.looks][pack.facings.len]bool = @splat(@splat(@splat(false)));
    for (0..pack.names.len) |s| for (0..pack.facings.len) |facing| {
        const path = words[3 + s * pack.facings.len + facing];
        const text = try std.Io.Dir.cwd().readFileAlloc(io, path, arena, .unlimited);
        var first: Grid = undefined;
        for (0..pack.looks) |look| {
            const grid = try blade.blades(arena, text, room, @intCast(look));
            if (grid.h != cell_px[1] or grid.w % cell_px[0] != 0) return error.CellSize;
            if (look == 0) first = grid;
            if (look > 0 and std.mem.eql(u8, grid.px, first.px)) {
                shared[s][look][facing] = true;
                continue;
            }
            const frames = grid.w / cell_px[0];
            if (frames > pack.max_frames) return error.TooManyFrames;
            for (0..frames) |f| if (try inked_box(arena, grid, f, cell_tiles)) |box| {
                var b = box;
                try grow_to_feet(&b.cell, &b.w, &b.h);
                b.px = try crop(arena, grid, f * cell_px[0], b.cell, b.w, b.h);
                b.at = .{ s, look, facing, f };
                try boxes.append(arena, b);
            };
        }
    };
    const hit_tiles = pack.hit_cell_px / tile_px;
    for (0..pack.weapons) |weapon| for (0..pack.looks) |look| for (0..pack.hit_frames) |f| {
        const px = try arena.alloc(u8, pack.hit_cell_px * pack.hit_cell_px);
        @memset(px, 0);
        const grid: Grid = .{ .w = pack.hit_cell_px, .h = pack.hit_cell_px, .px = px };
        blade_hits.draw(grid, @fromBackingInt(@intCast(weapon)), @intCast(look), @intCast(f));
        var b = (try inked_box(arena, grid, 0, .{ hit_tiles, hit_tiles })) orelse
            return error.EmptyHit;
        b.at = .{ pack.names.len + weapon, look, 0, f };
        try boxes.append(arena, b);
    };

    const rows = shelve(boxes.items, sheet.w / tile_px);
    const first_row = sheet.h / tile_px;
    if (first_row + rows > max_tile + 1) return error.PackPastTileRange;
    const img: png.Rgba = .{
        .w = sheet.w,
        .h = @intCast(@max(rows, 1) * tile_px),
        .px = try arena.alloc(u8, sheet.w * @max(rows, 1) * tile_px * 4),
    };
    @memset(img.px, 0);
    const empty: pack.Frame = .{ .tx = 0, .ty = 0, .w = 0, .h = 0, .cell_tx = 0, .cell_ty = 0 };
    var table: pack.Table = @splat(@splat(@splat(@splat(empty))));
    var hits: pack.Hits = @splat(@splat(@splat(empty)));
    for (boxes.items) |b| {
        for (0..b.h * tile_px) |y| for (0..b.w * tile_px) |x| {
            const i = b.px[y * b.w * tile_px + x];
            if (i != 0) img.at(b.x * tile_px + x, b.y * tile_px + y).* = palette_rgba.rgba_of(i);
        };
        const placed: pack.Frame = .{
            .tx = @intCast(b.x),
            .ty = @intCast(first_row + b.y),
            .w = @intCast(b.w),
            .h = @intCast(b.h),
            .cell_tx = @intCast(b.cell[0]),
            .cell_ty = @intCast(b.cell[1]),
        };
        if (b.at[0] >= pack.names.len) {
            hits[b.at[0] - pack.names.len][b.at[1]][b.at[3]] = placed;
        } else table[b.at[0]][b.at[1]][b.at[2]][b.at[3]] = placed;
    }
    for (shared, 0..) |spec, s| for (spec, 0..) |look, l| for (look, 0..) |same, facing| {
        if (same) table[s][l][facing] = table[s][0][facing];
    };
    try image_file.write_png(io, arena, words[1], img);
    const bytes = try blob.with_stamp(arena, pack.Pack{ .blades = table, .hits = hits });
    try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = words[2], .data = bytes });
    try out.print("bladepack: {d} frames in {d} tile rows from row {d}\n", .{
        boxes.items.len, rows, first_row,
    });
}

// frame f's inked tiles of a cell `cell` tiles wide and high as one box, null when nothing is
// inked
fn inked_box(gpa: std.mem.Allocator, grid: Grid, f: usize, cell: [2]usize) !?Box {
    var lo = cell;
    var hi = [2]usize{ 0, 0 };
    const left = f * cell[0] * tile_px;
    for (0..cell[1]) |ty| for (0..cell[0]) |tx| {
        if (!tile_inked(grid, left, tx, ty)) continue;
        lo = .{ @min(lo[0], tx), @min(lo[1], ty) };
        hi = .{ @max(hi[0], tx + 1), @max(hi[1], ty + 1) };
    };
    if (hi[0] == 0) return null;
    const w = hi[0] - lo[0];
    const h = hi[1] - lo[1];
    return .{ .cell = lo, .w = w, .h = h, .px = try crop(gpa, grid, left, lo, w, h) };
}

// the box's px from a frame starting at grid column `left`
fn crop(gpa: std.mem.Allocator, grid: Grid, left: usize, at: [2]usize, w: usize, h: usize) ![]u8 {
    const px = try gpa.alloc(u8, w * h * tile_px * tile_px);
    for (0..h * tile_px) |y| for (0..w * tile_px) |x| {
        px[y * w * tile_px + x] = grid.at(left + at[0] * tile_px + x, at[1] * tile_px + y);
    };
    return px;
}

// the sprite's feet fields hold the feet's offset from the box's middle and bottom: a box too far
// off them takes empty tiles on its feet side until they fit
fn grow_to_feet(at: *[2]usize, w: *usize, h: *usize) !void {
    var lo = at.*;
    var hi = [2]usize{ at[0] + w.*, at[1] + h.* };
    try grow_feet(&lo, &hi);
    at.* = lo;
    w.* = hi[0] - lo[0];
    h.* = hi[1] - lo[1];
}

fn grow_feet(lo: *[2]usize, hi: *[2]usize) !void {
    const x_most = std.math.maxInt(pack.FeetX);
    while (true) {
        const middle: i32 = @intCast((lo[0] + hi[0]) * tile_px / 2);
        const off = blade_room.feet[0] - middle;
        if (off >= -x_most and off <= x_most) break;
        if (off > 0 and hi[0] < cell_tiles[0]) {
            hi[0] += 1;
        } else if (off < 0 and lo[0] > 0) {
            lo[0] -= 1;
        } else return error.FeetPastBox;
    }
    while (feet_up(hi[1]) < std.math.minInt(pack.FeetUp)) {
        if (hi[1] == cell_tiles[1]) return error.FeetPastBox;
        hi[1] += 1;
    }
    if (feet_up(hi[1]) > std.math.maxInt(pack.FeetUp)) return error.FeetPastBox;
}

// px the feet stand above a box ending at tile row `bottom` of the cell
fn feet_up(bottom: usize) i32 {
    return @as(i32, @intCast(bottom * tile_px)) - blade_room.feet[1];
}

fn tile_inked(grid: Grid, left: usize, tx: usize, ty: usize) bool {
    for (0..tile_px) |y| for (0..tile_px) |x| {
        if (grid.at(left + tx * tile_px + x, ty * tile_px + y) != 0) return true;
    };
    return false;
}

// shelves, tallest boxes first (then widest, then spec order): sets each box's x, y in tiles
// and returns the rows used
fn shelve(boxes: []Box, width: usize) usize {
    const order = struct {
        fn less(_: void, a: Box, b: Box) bool {
            if (a.h != b.h) return a.h > b.h;
            if (a.w != b.w) return a.w > b.w;
            return std.mem.order(usize, &a.at, &b.at) == .lt;
        }
    };
    std.mem.sort(Box, boxes, {}, order.less);
    var x: usize = 0;
    var y: usize = 0;
    var shelf_h: usize = 0;
    for (boxes) |*b| {
        if (x + b.w > width) {
            y += shelf_h;
            x = 0;
            shelf_h = 0;
        }
        b.x = x;
        b.y = y;
        x += b.w;
        shelf_h = @max(shelf_h, b.h);
    }
    return y + shelf_h;
}

test "shelves never overlap and stay inside the width" {
    var boxes: [7]Box = undefined;
    const sizes = [_][2]usize{ .{ 3, 2 }, .{ 2, 4 }, .{ 4, 1 }, .{ 1, 1 }, .{ 3, 3 }, .{ 2, 2 } };
    for (&boxes, sizes ++ .{.{ 4, 4 }}, 0..) |*b, s, i| {
        b.* = .{ .at = .{ i, 0, 0, 0 }, .cell = .{ 0, 0 }, .w = s[0], .h = s[1], .px = &.{} };
    }
    const rows = shelve(&boxes, 6);
    for (boxes, 0..) |a, i| {
        try std.testing.expect(a.x + a.w <= 6 and a.y + a.h <= rows);
        for (boxes[i + 1 ..]) |b| {
            const apart_x = a.x + a.w <= b.x or b.x + b.w <= a.x;
            const apart = apart_x or a.y + a.h <= b.y or b.y + b.h <= a.y;
            try std.testing.expect(apart);
        }
    }
}

test "a box far right of the feet grows left until the feet offset fits" {
    var lo = [2]usize{ cell_tiles[0] - 1, 0 };
    var hi = [2]usize{ cell_tiles[0], 1 };
    try grow_feet(&lo, &hi);
    const middle: i32 = @intCast((lo[0] + hi[0]) * tile_px / 2);
    try std.testing.expect(@abs(blade_room.feet[0] - middle) <= std.math.maxInt(pack.FeetX));
    try std.testing.expectEqual(cell_tiles[0], hi[0]);
    try std.testing.expect(feet_up(hi[1]) >= std.math.minInt(pack.FeetUp));
}

test "a frame's box is its inked tiles, at their place in the cell" {
    const w = cell_px[0] * 2;
    const px = try std.testing.allocator.alloc(u8, w * cell_px[1]);
    defer std.testing.allocator.free(px);
    @memset(px, 0);
    const grid: Grid = .{ .w = w, .h = cell_px[1], .px = px };
    px[(tile_px + 3) * w + cell_px[0] + 2 * tile_px + 5] = 4;
    px[(2 * tile_px + 1) * w + cell_px[0] + tile_px] = 7;
    try std.testing.expectEqual(null, try inked_box(std.testing.allocator, grid, 0, cell_tiles));
    const box = (try inked_box(std.testing.allocator, grid, 1, cell_tiles)).?;
    defer std.testing.allocator.free(box.px);
    try std.testing.expectEqual([2]usize{ 1, 1 }, box.cell);
    try std.testing.expectEqual([2]usize{ 2, 2 }, [2]usize{ box.w, box.h });
    try std.testing.expectEqual(@as(u8, 4), box.px[3 * box.w * tile_px + tile_px + 5]);
}
