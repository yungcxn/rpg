//! the store's bodies as the build collects them: ink cut to whole tiles, each body kept once

const std = @import("std");
const png = @import("png");
const image = @import("image");
const art = @import("art");
const body_runs = @import("engine:sheet/body_runs.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");

const BodyPacker = @This();

const tile = layout.tile_px;
const most_px = body_runs.max_tiles * tile;

arena: std.mem.Allocator,
list: std.ArrayList(body_runs.Body) = .empty,
runs: std.ArrayList(u8) = .empty,
// by its box and runs
known: std.StringHashMapUnmanaged(layout.BodyId) = .empty,

/// a frame's body and where its feet stand in the box, as the sprite takes them
pub const Placed = struct {
    body: layout.BodyId,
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

/// `placed` with the lawn in it as bare ground in the body after it; null: there is none in it
pub fn add_bare(bodies: *BodyPacker, placed: Placed) !?Placed {
    const body = bodies.list.items[placed.body];
    const kept: body_runs.Kept = .{ .bodies = bodies.list.items, .runs = bodies.runs.items };
    var buffer: body_runs.Rows = undefined;
    const rows = kept.rows(placed.body, &buffer);
    var px: [most_px * most_px]u8 = undefined;
    const count = rows.len * tile;
    var lawn: [most_px * most_px]u8 = undefined;
    var has_lawn = false;
    for (px[0..count], lawn[0..count], 0..) |*p, *own, i| {
        const color: u4 = @truncate(rows[i / tile] >> @intCast(i % tile * 4));
        own.* = color;
        p.* = @backingInt(palette.bare_ground[color]);
        has_lawn = has_lawn or p.* != color;
    }
    if (!has_lawn) return null;
    if (try bodies.once(px[0..count], body.w, body.h) == placed.body + 1) return placed;
    // one of the two came in before without the other: both once more, side by side
    var out = placed;
    out.body = try bodies.anew(lawn[0..count], body.w, body.h);
    _ = try bodies.anew(px[0..count], body.w, body.h);
    return out;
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

fn once(bodies: *BodyPacker, px: []const u8, w: Side, h: Side) !layout.BodyId {
    const at = bodies.runs.items.len;
    try body_runs.pack(bodies.arena, &bodies.runs, px);
    const key = try std.mem.concat(bodies.arena, u8, &.{ &.{ w, h }, bodies.runs.items[at..] });
    const entry = try bodies.known.getOrPut(bodies.arena, key);
    if (entry.found_existing) {
        bodies.runs.shrinkRetainingCapacity(at);
        return entry.value_ptr.*;
    }
    entry.value_ptr.* = try bodies.listed(at, w, h);
    return entry.value_ptr.*;
}

// though it is there already; from now on this one is found
fn anew(bodies: *BodyPacker, px: []const u8, w: Side, h: Side) !layout.BodyId {
    const at = bodies.runs.items.len;
    try body_runs.pack(bodies.arena, &bodies.runs, px);
    const key = try std.mem.concat(bodies.arena, u8, &.{ &.{ w, h }, bodies.runs.items[at..] });
    const body = try bodies.listed(at, w, h);
    try bodies.known.put(bodies.arena, key, body);
    return body;
}

// the body whose runs begin at `at` and end the list
fn listed(bodies: *BodyPacker, at: usize, w: Side, h: Side) !layout.BodyId {
    if (bodies.list.items.len == layout.max_bodies) return error.TooManyBodies;
    if (at >= body_runs.max_runs) return error.TooManyRuns;
    const body: layout.BodyId = @intCast(bodies.list.items.len);
    const step = @divExact(at, body_runs.run_step);
    try bodies.list.append(bodies.arena, .{ .step = @intCast(step), .w = w, .h = h });
    const past = bodies.runs.items.len % body_runs.run_step;
    if (past > 0) try bodies.runs.appendNTimes(bodies.arena, 0, body_runs.run_step - past);
    return body;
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

const object_source = std.fmt.comptimePrint(
    \\//! the body store as one object, written by tool/bodies.zig
    \\const store align({d}) = @embedFile("store.bin").*;
    \\comptime {{
    \\    @export(&store, .{{ .name = "{s}", .visibility = .hidden }});
    \\}}
    \\
, .{ std.atomic.cache_line, body_runs.symbol });

/// into the folder `path` the store (body_runs.Header, the bodies, their runs), the source of the
/// object the game links it by, and its head alone, which the game embeds
pub fn write(bodies: *const BodyPacker, io: std.Io, path: []const u8) !void {
    var dir = try std.Io.Dir.cwd().openDir(io, path, .{});
    defer dir.close(io);
    const file = try dir.createFile(io, "store.bin", .{});
    defer file.close(io);
    var buf: [4096]u8 = undefined;
    var writer = file.writer(io, &buf);
    const list = std.mem.sliceAsBytes(bodies.list.items);
    const header: body_runs.Header = .of(bodies.list.items, bodies.runs.items);
    try writer.interface.writeAll(std.mem.asBytes(&header));
    try writer.interface.writeAll(list);
    try writer.interface.writeAll(bodies.runs.items);
    try writer.interface.flush();
    try dir.writeFile(io, .{ .sub_path = "store.zig", .data = object_source });
    try dir.writeFile(io, .{ .sub_path = "head.bin", .data = std.mem.asBytes(&header) });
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

test "the lawn in a body turns to bare ground in the one after it, a body without any stays alone" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    var bodies: BodyPacker = .{ .arena = arena.allocator() };
    const lawn = [3]palette.Color{ .green, .lime, .wine };
    var px: [tile * tile]u8 = @splat(0);
    for (px[0..lawn.len], lawn) |*p, color| p.* = @backingInt(color);
    const turf: Placed = .{ .body = try bodies.once(&px, 1, 1), .feet_x = 0, .feet_up = 0 };
    try t.expectEqual(turf, try bodies.add_bare(turf));
    // the same picture once more finds the same pair
    try t.expectEqual(turf, try bodies.add_bare(turf));
    try t.expectEqual(2, bodies.list.items.len);
    const kept: body_runs.Kept = .{ .bodies = bodies.list.items, .runs = bodies.runs.items };
    var buffer: body_runs.Rows = undefined;
    const row = kept.rows(turf.body + 1, &buffer)[0];
    for ([_]palette.Color{ .orange, .sand, .wine }, 0..) |color, x| {
        try t.expectEqual(@backingInt(color), @as(u4, @truncate(row >> @intCast(4 * x))));
    }
    const bare: Placed = .{ .body = turf.body + 1, .feet_x = 0, .feet_up = 0 };
    try t.expectEqual(null, try bodies.add_bare(bare));
}

test "a picture that came in before without its bare one is laid again, the two side by side" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    var bodies: BodyPacker = .{ .arena = arena.allocator() };
    var px: [tile * tile]u8 = @splat(0);
    px[0] = @backingInt(palette.Color.green);
    var other: [tile * tile]u8 = @splat(0);
    other[0] = @backingInt(palette.Color.ink);
    const alone: Placed = .{ .body = try bodies.once(&px, 1, 1), .feet_x = 0, .feet_up = 0 };
    _ = try bodies.once(&other, 1, 1);
    const pair = (try bodies.add_bare(alone)).?;
    try t.expect(pair.body != alone.body);
    // from now on it is the pair that is found
    try t.expectEqual(pair.body, try bodies.once(&px, 1, 1));
    try t.expectEqual(pair, try bodies.add_bare(pair));
    const kept: body_runs.Kept = .{ .bodies = bodies.list.items, .runs = bodies.runs.items };
    var buffer: body_runs.Rows = undefined;
    const under = kept.rows(pair.body + 1, &buffer)[0];
    try t.expectEqual(@backingInt(palette.Color.orange), @as(u4, @truncate(under)));
}

test "the last number and the last run step are given out, one more is refused by its name" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const alloc = arena.allocator();
    var bodies: BodyPacker = .{ .arena = alloc };
    // one px less of colour 1 a body: each is another one
    const tile_of = struct {
        fn tile_of(clear: usize) [tile * tile]u8 {
            var px: [tile * tile]u8 = @splat(1);
            @memset(px[0..clear], 0);
            return px;
        }
    }.tile_of;
    try t.expectEqual(0, try bodies.once(&tile_of(1), 1, 1));
    try t.expectEqual(1, try bodies.once(&tile_of(2), 1, 1));
    const second = bodies.list.items[1];
    try t.expectEqual(0, second.first_run() % body_runs.run_step);

    try bodies.list.appendNTimes(alloc, second, layout.max_bodies - 3);
    const last = try bodies.once(&tile_of(3), 1, 1);
    try t.expectEqual(layout.max_bodies - 1, last);
    try t.expectError(error.TooManyBodies, bodies.once(&tile_of(4), 1, 1));
    try t.expectEqual(last, try bodies.once(&tile_of(3), 1, 1));
    const late: Placed = .{ .body = last, .feet_x = 0, .feet_up = 0 };
    try t.expectError(error.BodyLaidTooLate, late.low());

    bodies.list.shrinkRetainingCapacity(3);
    try bodies.runs.resize(alloc, body_runs.max_runs - body_runs.run_step);
    const end = try bodies.once(&tile_of(5), 1, 1);
    const at_end = body_runs.max_runs - body_runs.run_step;
    try t.expectEqual(at_end, bodies.list.items[end].first_run());
    try t.expectError(error.TooManyRuns, bodies.once(&tile_of(6), 1, 1));
}

fn cell_at(i: usize) art.Rect {
    return .{ .x = i * 96, .y = 0, .w = 96, .h = 96 };
}
