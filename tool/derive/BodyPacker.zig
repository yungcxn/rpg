//! the store's bodies as the build collects them: ink cut to whole tiles, each body kept once

const std = @import("std");
const png = @import("png");
const image = @import("image");
const art = @import("art");
const body_runs = @import("engine:sheet/body_runs.zig");
const layout = @import("engine:shader/layout.zig");

const BodyPacker = @This();

const tile = layout.tile_px;
const most_px = body_runs.max_tiles * tile;

arena: std.mem.Allocator,
list: std.ArrayList(body_runs.Body) = .empty,
runs: std.ArrayList(u8) = .empty,
// by its box and runs
known: std.StringHashMapUnmanaged(u17) = .empty,

/// a frame's body and where its feet stand in the box, as the sprite takes them
pub const Placed = struct {
    body: u17,
    feet_x: i8,
    feet_up: i8,

    /// the number for a table of the first 65536 bodies: a set laid early keeps to 2 bytes each
    pub fn low(placed: Placed) !u16 {
        return std.math.cast(u16, placed.body) orelse error.BodyLaidTooLate;
    }
};

/// the ink of `cell`, its feet at `feet` in it; null: nothing is drawn
pub fn add(bodies: *BodyPacker, img: png.Rgba, cell: art.Rect, feet: [2]i32) !?Placed {
    const ink = inked(img, cell) orelse return null;
    return try bodies.boxed(img, cell, feet, .round(ink, feet));
}

/// as `add`, but the ink may lie far from the feet, further than a sprite can say
/// (art/base/stored.zig keeps the sprite to what it can)
pub fn add_far(bodies: *BodyPacker, img: png.Rgba, cell: art.Rect, feet: [2]i32) !?Placed {
    const ink = inked(img, cell) orelse return null;
    return try bodies.boxed(img, cell, feet, .tight(ink));
}

fn boxed(bodies: *BodyPacker, img: png.Rgba, cell: art.Rect, feet: [2]i32, box: Box) !Placed {
    if (@max(box.w, box.h) > body_runs.max_tiles) return error.BodyTooBig;

    var px: [most_px * most_px]u8 = undefined;
    const body_px = px[0..@intCast(box.w * box.h * tile * tile)];
    const w: usize = @intCast(box.w * tile);
    for (body_px, 0..) |*p, i| {
        const x = box.x + @as(i32, @intCast(i % w));
        const y = box.y + @as(i32, @intCast(i / w));
        const inside = x >= 0 and y >= 0 and x < cell.w and y < cell.h;
        p.* = if (inside) try index(img, cell, x, y) else 0;
    }
    return .{
        .body = try bodies.once(body_px, @intCast(box.w), @intCast(box.h)),
        .feet_x = @intCast(feet[0] - (box.x + @divExact(box.w * tile, 2))),
        .feet_up = @intCast(box.y + box.h * tile - feet[1]),
    };
}

fn index(img: png.Rgba, cell: art.Rect, x: i32, y: i32) !u8 {
    const px = img.at(cell.x + @as(usize, @intCast(x)), cell.y + @as(usize, @intCast(y)));
    return if (px[3] == 0) 0 else try image.palette.index_of(px);
}

const Side = @FieldType(body_runs.Body, "w");

fn once(bodies: *BodyPacker, px: []const u8, w: Side, h: Side) !u17 {
    const at = bodies.runs.items.len;
    try body_runs.pack(bodies.arena, &bodies.runs, px);
    const key = try std.mem.concat(bodies.arena, u8, &.{ &.{ w, h }, bodies.runs.items[at..] });
    const entry = try bodies.known.getOrPut(bodies.arena, key);
    if (entry.found_existing) {
        bodies.runs.shrinkRetainingCapacity(at);
        return entry.value_ptr.*;
    }
    if (bodies.list.items.len == layout.max_bodies) return error.TooManyBodies;
    entry.value_ptr.* = @intCast(bodies.list.items.len);
    try bodies.list.append(bodies.arena, .{ .at = @intCast(at), .w = w, .h = h });
    return entry.value_ptr.*;
}

// left, top, right and bottom of the ink in the cell, the last two past it
fn inked(img: png.Rgba, cell: art.Rect) ?[4]i32 {
    var out: ?[4]i32 = null;
    for (0..cell.h) |y| for (0..cell.w) |x| {
        if (img.at(cell.x + x, cell.y + y)[3] == 0) continue;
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

// whole tiles from the ink's lower left corner, grown toward the feet until the sprite's fields
// hold how they stand, mirrored too
const Box = struct {
    x: i32,
    y: i32,
    w: i32,
    h: i32,

    const Across = @FieldType(layout.Size, "feet_x");
    const Up = @FieldType(layout.Size, "feet_up");

    fn tight(ink: [4]i32) Box {
        const w = std.math.divCeil(i32, ink[2] - ink[0], tile) catch unreachable;
        const h = std.math.divCeil(i32, ink[3] - ink[1], tile) catch unreachable;
        return .{ .x = ink[0], .y = ink[3] - h * tile, .w = w, .h = h };
    }

    fn round(ink: [4]i32, feet: [2]i32) Box {
        var x = ink[0];
        var w = std.math.divCeil(i32, ink[2] - ink[0], tile) catch unreachable;
        while (feet[0] - (x + @divExact(w * tile, 2)) > std.math.maxInt(Across)) w += 1;
        while (feet[0] - (x + @divExact(w * tile, 2)) < -std.math.maxInt(Across)) {
            x -= tile;
            w += 1;
        }
        var bottom = ink[3];
        while (bottom - feet[1] < std.math.minInt(Up)) bottom += tile;
        const h = std.math.divCeil(i32, bottom - ink[1], tile) catch unreachable;
        return .{ .x = x, .y = bottom - h * tile, .w = w, .h = h };
    }
};

/// the file the game embeds: body_runs.Header, the bodies, their runs
pub fn write(bodies: *const BodyPacker, io: std.Io, path: []const u8) !void {
    const file = try std.Io.Dir.cwd().createFile(io, path, .{});
    defer file.close(io);
    var buf: [4096]u8 = undefined;
    var writer = file.writer(io, &buf);
    const list = std.mem.sliceAsBytes(bodies.list.items);
    const header: body_runs.Header = .of(bodies.list.items, bodies.runs.items);
    try writer.interface.writeAll(std.mem.asBytes(&header));
    try writer.interface.writeAll(list);
    try writer.interface.writeAll(bodies.runs.items);
    try writer.interface.flush();
}

test "frames of one body are one, each with its own feet; ink past the biggest box is refused" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const w = 3 * 96;
    const px = try arena.allocator().alloc(u8, w * 96 * 4);
    @memset(px, 0);
    const img: png.Rgba = .{ .w = w, .h = 96, .px = px };
    // 3 x 20 px of two colours, in the second cell 5 px further right and 2 higher
    for (0..20) |y| for (0..3) |x| {
        const color = image.palette.rgba_of(if (y < 9) 1 else 8);
        img.at(40 + x, 30 + y).* = color;
        img.at(96 + 45 + x, 28 + y).* = color;
    };
    var bodies: BodyPacker = .{ .arena = arena.allocator() };
    const feet = [2]i32{ 41, 50 };
    const first = (try bodies.add(img, cell_at(0), feet)).?;
    const second = (try bodies.add(img, cell_at(1), feet)).?;
    try t.expectEqual(1, bodies.list.items.len);
    try t.expectEqual(Placed{ .body = 0, .feet_x = -7, .feet_up = 0 }, first);
    try t.expectEqual(Placed{ .body = 0, .feet_x = -12, .feet_up = -2 }, second);

    const kept: body_runs.Kept = .{ .bodies = bodies.list.items, .runs = bodies.runs.items };
    var buffer: body_runs.Rows = undefined;
    const rows = kept.rows(0, &buffer);
    try t.expectEqual(32, rows.len);
    try t.expectEqual(0, rows[11]);
    try t.expectEqual(0x111, rows[12]);
    try t.expectEqual(0x888, rows[31]);

    const away = (try bodies.add_far(img, cell_at(0), .{ 90, 10 })).?;
    try t.expectEqual(Placed{ .body = 0, .feet_x = 42, .feet_up = 40 }, away);

    try t.expectEqual(null, try bodies.add(img, cell_at(2), feet));
    for (0..81) |x| img.at(2 * 96 + x, 0).* = image.palette.rgba_of(1);
    try t.expectError(error.BodyTooBig, bodies.add(img, cell_at(2), feet));
}

fn cell_at(i: usize) art.Rect {
    return .{ .x = i * 96, .y = 0, .w = 96, .h = 96 };
}
