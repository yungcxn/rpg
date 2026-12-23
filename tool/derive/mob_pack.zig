//! the mob pack: assets/mobs' frames trimmed to whole tiles, laid into the sheet's free tiles

const std = @import("std");
const blob = @import("blob");
const png = @import("png");
const art = @import("art");
const pack = @import("mob_pack");
const Free = @import("Free.zig");

const tile = art.Grid.tile_px;

// a frame's px box in its png, its feet as the sprite takes them; at: its row in the table
const Box = struct {
    at: [3]usize,
    img: png.Rgba,
    x: i32,
    y: i32,
    // the frame's own cell in px: nothing outside it is the frame's
    cell: art.Rect,
    w: u8,
    h: u8,
    feet_x: i8,
    feet_up: i8,

    fn before(_: void, a: Box, b: Box) bool {
        if (a.h != b.h) return a.h > b.h;
        if (a.w != b.w) return a.w > b.w;
        return std.mem.order(usize, &a.at, &b.at) == .lt;
    }
};

/// the mob a png is named after
pub fn mob_of(path: []const u8) ?pack.Mob {
    return std.meta.stringToEnum(pack.Mob, std.fs.path.stem(path));
}

pub const Source = struct { mob: pack.Mob, img: png.Rgba };

/// lays every frame into `sheet` where `free` has room and returns the table blob
pub fn lay(
    arena: std.mem.Allocator,
    sheet: png.Rgba,
    free: *Free,
    sources: []const Source,
) ![]const u8 {
    var boxes: std.ArrayList(Box) = .empty;
    for (sources) |source| try frames_of(arena, &boxes, source);
    std.mem.sort(Box, boxes.items, {}, Box.before);

    const none: pack.Frame = .{ .tx = 0, .ty = 0, .w = 0, .h = 0, .feet_x = 0, .feet_up = 0 };
    var table: pack.Table = @splat(@splat(@splat(none)));
    for (boxes.items) |box| {
        const spot = free.take(box.w, box.h) orelse return error.MobPackFull;
        try copy(sheet, box, spot);
        table[box.at[0]][box.at[1]][box.at[2]] = .{
            .tx = @intCast(spot[0]),
            .ty = @intCast(spot[1]),
            .w = box.w,
            .h = box.h,
            .feet_x = box.feet_x,
            .feet_up = box.feet_up,
        };
    }
    return blob.with_stamp(arena, table);
}

fn frames_of(arena: std.mem.Allocator, boxes: *std.ArrayList(Box), source: Source) !void {
    const of = pack.cells.get(source.mob);
    const w = @as(usize, of.w) * tile;
    const h = @as(usize, of.h) * tile;
    const lines: usize = if (of.loose > 0) pack.rows else pack.rows - 1;
    const columns: usize = @max(of.poses, of.loose);
    if (source.img.w != columns * w or source.img.h != lines * h) return error.MobPngSize;
    for (0..lines) |row| for (0..columns) |pose| {
        const cell: art.Rect = .{ .x = pose * w, .y = row * h, .w = w, .h = h };
        const ink = inked(source.img, cell) orelse continue;
        const poses = if (row == pack.loose_row) of.loose else of.poses;
        if (pose >= poses) return error.MobFrameWithoutPose;
        var box = trimmed(ink, .{
            @intCast(cell.x + of.feet[0]),
            @intCast(cell.y + of.feet[1]),
        });
        if (row != pack.loose_row and box.feet_up > std.math.maxInt(i6)) {
            return error.MobFeetTooHigh;
        }
        box.at = .{ @backingInt(source.mob), row, pose };
        box.img = source.img;
        box.cell = cell;
        try boxes.append(arena, box);
    };
}

// the inked px: left, top, right and bottom, the last two past the ink
fn inked(img: png.Rgba, cell: art.Rect) ?[4]i32 {
    var out: ?[4]i32 = null;
    for (cell.y..cell.y + cell.h) |y| for (cell.x..cell.x + cell.w) |x| {
        if (img.at(x, y)[3] == 0) continue;
        const px: i32 = @intCast(x);
        const py: i32 = @intCast(y);
        const old = out orelse [4]i32{ px, py, px + 1, py + 1 };
        out = .{
            @min(old[0], px),     @min(old[1], py),
            @max(old[2], px + 1), @max(old[3], py + 1),
        };
    };
    return out;
}

// whole tiles from the ink's lower left corner; grown toward the feet until the sprite's fields
// hold their offset (what hangs lower than they hold is a loose frame: the table keeps the truth)
fn trimmed(ink: [4]i32, feet: [2]i32) Box {
    var x = ink[0];
    var w = std.math.divCeil(i32, ink[2] - ink[0], tile) catch unreachable;
    var h = std.math.divCeil(i32, ink[3] - ink[1], tile) catch unreachable;
    while (feet[0] - (x + @divExact(w * tile, 2)) > std.math.maxInt(i5)) w += 1;
    while (feet[0] - (x + @divExact(w * tile, 2)) < std.math.minInt(i5)) {
        x -= tile;
        w += 1;
    }
    var bottom = ink[3];
    while (bottom - feet[1] < std.math.minInt(i6)) {
        bottom += tile;
        h += 1;
    }
    return .{
        .at = undefined,
        .img = undefined,
        .cell = undefined,
        .x = x,
        .y = bottom - h * tile,
        .w = @intCast(w),
        .h = @intCast(h),
        .feet_x = @intCast(feet[0] - (x + @divExact(w * tile, 2))),
        .feet_up = @intCast(bottom - feet[1]),
    };
}

fn copy(sheet: png.Rgba, box: Box, spot: [2]usize) !void {
    const cell = box.cell;
    for (0..@as(usize, box.h) * tile) |y| for (0..@as(usize, box.w) * tile) |x| {
        const to = sheet.at(spot[0] * tile + x, spot[1] * tile + y);
        if (to[3] != 0) return error.MobPackTileDrawn;
        const from_x = box.x + @as(i32, @intCast(x));
        const from_y = box.y + @as(i32, @intCast(y));
        const inside = from_x >= cell.x and from_x < cell.x + cell.w and
            from_y >= cell.y and from_y < cell.y + cell.h;
        if (inside) to.* = box.img.at(@intCast(from_x), @intCast(from_y)).*;
    };
}

test "a frame is trimmed to whole tiles, grown until the sprite holds its feet" {
    const t = std.testing;
    const near = trimmed(.{ 10, 4, 27, 40 }, .{ 20, 38 });
    try t.expectEqual([4]i32{ 10, -8, 2, 3 }, [4]i32{ near.x, near.y, near.w, near.h });
    try t.expectEqual([2]i8{ -6, 2 }, [2]i8{ near.feet_x, near.feet_up });
    const right_of_feet = trimmed(.{ 60, 0, 70, 10 }, .{ 20, 60 });
    try t.expect(right_of_feet.x <= 28 and right_of_feet.w >= 3);
    try t.expect(right_of_feet.feet_x >= -16 and right_of_feet.feet_up >= -32);
    try t.expectEqual(80, trimmed(.{ 0, 40, 10, 90 }, .{ 5, 10 }).feet_up);
}
