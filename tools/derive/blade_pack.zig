//! the blade pack: every blade spec rendered, each frame's inked tiles packed under the sheet

const std = @import("std");
const blob = @import("blob");
const pack = @import("blade_pack");
const blade_room = @import("blade_room");
const png = @import("png");
const art = @import("art");
const image = @import("image");

comptime {
    std.debug.assert(pack.weapons == std.enums.values(art.blade_looks.Weapon).len);
}

const cell_px = [2]usize{
    art.blade_overlay.px + blade_room.room.left + blade_room.room.right,
    art.blade_overlay.px + blade_room.room.up + blade_room.room.down,
};
const cell_tiles = [2]usize{ cell_px[0] / art.Grid.tile_px, cell_px[1] / art.Grid.tile_px };
// tile coordinates are u8: the pack ends at row 255
const max_tile = 255;

// what a box holds: a spec's frame (spec, look, facing, frame) or a hit's (weapon, look, frame)
const Of = union(enum) {
    blade: [4]usize,
    hit: [3]usize,

    // blades first, then each in index order: the pack's order on equal sizes
    fn before(a: Of, b: Of) bool {
        if (std.meta.activeTag(a) != std.meta.activeTag(b)) return a == .blade;
        return switch (a) {
            .blade => |at| std.mem.order(usize, &at, &b.blade) == .lt,
            .hit => |at| std.mem.order(usize, &at, &b.hit) == .lt,
        };
    }
};

// a frame's inked tiles: what it is, where it sits in its cell and in the pack (tiles), its px
const Box = struct {
    of: Of,
    cell: [2]usize,
    w: usize,
    h: usize,
    px: []const u8,
    tip: [2]u8 = .{ 0, 0 },
    x: usize = 0,
    y: usize = 0,
};

/// the pack's rows and its frame table blob
pub const Packed = struct { img: png.Rgba, bin: []const u8 };

/// the specs' paths, names by facings in blade_pack order; the pack starts under the sheet
pub fn pack_blades(
    arena: std.mem.Allocator,
    io: std.Io,
    sheet_w: u32,
    sheet_h: u32,
    spec_paths: []const []const u8,
) !Packed {
    if (spec_paths.len != pack.names.len * pack.facings.len) return error.Usage;

    const specs = try arena.alloc(art.blade.Spec, spec_paths.len);
    for (specs, spec_paths) |*spec, path| {
        const text = try std.Io.Dir.cwd().readFileAlloc(io, path, arena, .unlimited);
        spec.* = art.blade.parse(arena, text) catch |err| {
            std.log.err("{s}: {s}", .{ path, @errorName(err) });
            return err;
        };
    }
    var boxes: std.ArrayList(Box) = .empty;
    const Shared = [pack.names.len][blade_room.looks][pack.facings.len]bool;
    var shared: Shared = @splat(@splat(@splat(false)));
    for (0..pack.names.len) |name_index| for (0..pack.facings.len) |facing| {
        const spec = specs[name_index * pack.facings.len + facing];
        const borrowed = pack.specs[name_index].as;
        const borrowed_weapon = if (borrowed) |name| std.meta.stringToEnum(
            art.blade_looks.Weapon,
            name,
        ) else null;
        var first: art.Grid = undefined;
        for (0..blade_room.looks) |look| {
            const grid = try art.blade.draw(
                arena,
                spec,
                blade_room.room,
                @intCast(look),
                borrowed_weapon,
            );
            if (grid.h != cell_px[1] or grid.w % cell_px[0] != 0) return error.CellSize;
            if (look == 0) first = grid;
            if (look > 0 and std.mem.eql(u8, grid.px, first.px)) {
                shared[name_index][look][facing] = true;
                continue;
            }
            const frames = grid.w / cell_px[0];
            if (frames > pack.max_frames) return error.TooManyFrames;
            var hand: [2]f64 = .{ blade_room.feet[0], blade_room.feet[1] };
            for (0..frames) |frame| {
                if (spec.frames[frame].parts.hand) |at| hand = .{
                    at[0] + blade_room.room.left,
                    at[1] + blade_room.room.up,
                };
                var tiles = inked_tiles(grid, frame, cell_tiles) orelse continue;
                try grow_feet(&tiles[0], &tiles[1]);
                const of: Of = .{ .blade = .{ name_index, look, facing, frame } };
                var box = try boxed(arena, grid, frame, cell_tiles, tiles, of);
                box.tip = tip_of(grid, frame, hand);
                try boxes.append(arena, box);
            }
        }
    };
    const hit_px = blade_room.hit_cell_px;
    const hit_tiles = hit_px / art.Grid.tile_px;
    for (0..pack.weapons) |weapon| for (0..blade_room.looks) |look| {
        for (0..blade_room.hit_frames) |frame| {
            const grid = try art.Grid.init(arena, hit_px, hit_px);
            art.blade_looks.hit(
                grid,
                @fromBackingInt(@intCast(weapon)),
                @intCast(look),
                @intCast(frame),
            );
            const cell = [2]usize{ hit_tiles, hit_tiles };
            const tiles = inked_tiles(grid, 0, cell) orelse return error.EmptyHit;
            const of: Of = .{ .hit = .{ weapon, look, frame } };
            try boxes.append(arena, try boxed(arena, grid, 0, cell, tiles, of));
        }
    };

    const rows = shelve(boxes.items, sheet_w / art.Grid.tile_px);
    const first_row = sheet_h / art.Grid.tile_px;
    if (first_row + rows > max_tile + 1) return error.PackPastTileRange;
    const img: png.Rgba = .{
        .w = sheet_w,
        .h = @intCast(@max(rows, 1) * art.Grid.tile_px),
        .px = try arena.alloc(u8, sheet_w * @max(rows, 1) * art.Grid.tile_px * 4),
    };
    @memset(img.px, 0);
    const empty: pack.Frame = .{
        .tx = 0,
        .ty = 0,
        .w = 0,
        .h = 0,
        .cell_tx = 0,
        .cell_ty = 0,
        .tip_x = 0,
        .tip_y = 0,
    };
    var table: pack.Table = @splat(@splat(@splat(@splat(empty))));
    var hits: pack.Hits = @splat(@splat(@splat(empty)));
    for (boxes.items) |box| {
        for (0..box.h * art.Grid.tile_px) |y| for (0..box.w * art.Grid.tile_px) |x| {
            const i = box.px[y * box.w * art.Grid.tile_px + x];
            if (i != 0) img.at(
                box.x * art.Grid.tile_px + x,
                box.y * art.Grid.tile_px + y,
            ).* = image.palette.rgba_of(i);
        };
        const placed: pack.Frame = .{
            .tx = @intCast(box.x),
            .ty = @intCast(first_row + box.y),
            .w = @intCast(box.w),
            .h = @intCast(box.h),
            .cell_tx = @intCast(box.cell[0]),
            .cell_ty = @intCast(box.cell[1]),
            .tip_x = box.tip[0],
            .tip_y = box.tip[1],
        };
        switch (box.of) {
            .blade => |at| table[at[0]][at[1]][at[2]][at[3]] = placed,
            .hit => |at| hits[at[0]][at[1]][at[2]] = placed,
        }
    }
    for (shared, 0..) |spec, name_index| for (spec, 0..) |look, l| for (look, 0..) |same, facing| {
        if (same) table[name_index][l][facing] = table[name_index][0][facing];
    };
    var grips: pack.Grips = undefined;
    inline for (pack.wellchain_specs, 0..) |name, k| for (0..pack.facings.len) |facing| {
        const row: usize = comptime pack.source(name);
        grips[k][facing] = try grips_of(specs[row * pack.facings.len + facing]);
    };
    const bytes = try blob.with_stamp(arena, pack.Pack{
        .blades = table,
        .hits = hits,
        .grips = grips,
    });
    return .{ .img = img, .bin = bytes };
}

// each frame's hand and angle; a frame with none keeps the one before
fn grips_of(spec: art.blade.Spec) ![pack.max_frames]pack.Grip {
    if (spec.frames.len > pack.max_frames) return error.TooManyFrames;
    var out: [pack.max_frames]pack.Grip = @splat(.{ .x = 0, .y = 0, .ang = 0 });
    for (spec.frames, 0..) |frame, f| {
        var grip = if (f > 0) out[f - 1] else out[0];
        if (frame.parts.hand) |hand| grip = .{
            .x = @intFromFloat(hand[0]),
            .y = @intFromFloat(hand[1]),
            .ang = grip.ang,
        };
        if (frame.parts.deg) |deg| grip.ang = @intFromFloat(@round(@as(f32, @floatCast(deg))));
        out[f] = grip;
    }
    return out;
}

test "grips: each frame's hand and angle, in order; a frame without keeps the one before" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const spec = try art.blade.parse(arena_state.allocator(), "size 48 48\n" ++
        "frame hand 18 31 ang -125 style wellchain\n" ++
        "frame hand 30 31 ang 0 style wellchain smear 30 31 14 -160 -40 5\n" ++
        "frame style wellchain\n");
    const grips = try grips_of(spec);
    try std.testing.expectEqual(pack.Grip{ .x = 18, .y = 31, .ang = -125 }, grips[0]);
    try std.testing.expectEqual(pack.Grip{ .x = 30, .y = 31, .ang = 0 }, grips[1]);
    try std.testing.expectEqual(grips[1], grips[2]);
}

/// the pack's rows under the drawn sheet
pub fn under(gpa: std.mem.Allocator, drawn: png.Rgba, rows: png.Rgba) !png.Rgba {
    if (rows.w != drawn.w) return error.SizeMismatch;
    const px = try gpa.alloc(u8, drawn.px.len + rows.px.len);
    @memcpy(px[0..drawn.px.len], drawn.px);
    @memcpy(px[drawn.px.len..], rows.px);
    return .{ .w = drawn.w, .h = drawn.h + rows.h, .px = px };
}

test "the pack's rows go under the sheet, a width mismatch is refused" {
    const gpa = std.testing.allocator;
    var top: [4]u8 = .{ 1, 2, 3, 4 };
    var bottom: [4]u8 = .{ 5, 6, 7, 8 };
    const img = try under(gpa, .{ .w = 1, .h = 1, .px = &top }, .{ .w = 1, .h = 1, .px = &bottom });
    defer gpa.free(img.px);
    try std.testing.expectEqual(2, img.h);
    try std.testing.expectEqualSlices(u8, &.{ 1, 2, 3, 4, 5, 6, 7, 8 }, img.px);
    const wide: png.Rgba = .{ .w = 2, .h = 0, .px = &.{} };
    try std.testing.expectError(error.SizeMismatch, under(gpa, img, wide));
}

// frame f's inked tiles of a cell `cell` tiles wide and high: the lo and hi tile corners, null
// when nothing is inked
fn inked_tiles(grid: art.Grid, frame: usize, cell: [2]usize) ?[2][2]usize {
    const tile = art.Grid.tile_px;
    const left = frame * cell[0] * tile;
    const ink = grid.inked(.{ left, 0, cell[0] * tile, cell[1] * tile }) orelse return null;
    return .{
        .{ (ink.x0 - left) / tile, ink.y0 / tile },
        .{ (ink.x1 - left + tile - 1) / tile, (ink.y1 + tile - 1) / tile },
    };
}

// frame f's inked px farthest from its hand (cell px): where the blade's tip is
fn tip_of(grid: art.Grid, frame: usize, hand: [2]f64) [2]u8 {
    var tip: [2]u8 = .{ 0, 0 };
    var most: f64 = -1;
    for (0..cell_px[1]) |y| for (0..cell_px[0]) |x| {
        if (grid.at(frame * cell_px[0] + x, y) == 0) continue;
        const along = [2]f64{
            @as(f64, @floatFromInt(x)) - hand[0],
            @as(f64, @floatFromInt(y)) - hand[1],
        };
        const far = along[0] * along[0] + along[1] * along[1];
        if (far <= most) continue;
        most = far;
        tip = .{ @intCast(x), @intCast(y) };
    };
    return tip;
}

test "a tip is the inked px farthest from the hand" {
    const grid = try art.Grid.init(std.testing.allocator, cell_px[0] * 2, cell_px[1]);
    defer std.testing.allocator.free(grid.px);
    grid.px[20 * grid.w + cell_px[0] + 30] = 1;
    grid.px[22 * grid.w + cell_px[0] + 50] = 1;
    grid.px[40 * grid.w + 70] = 1;
    try std.testing.expectEqual([2]u8{ 50, 22 }, tip_of(grid, 1, .{ 30, 20 }));
}

// frame f's tiles lo to hi as a box, its px cropped out of the grid
fn boxed(
    gpa: std.mem.Allocator,
    grid: art.Grid,
    f: usize,
    cell: [2]usize,
    tiles: [2][2]usize,
    of: Of,
) !Box {
    const tile = art.Grid.tile_px;
    const lo, const hi = tiles;
    const w = hi[0] - lo[0];
    const h = hi[1] - lo[1];
    const px = try gpa.alloc(u8, w * h * tile * tile);
    const left = (f * cell[0] + lo[0]) * tile;
    for (0..h * tile) |y| for (0..w * tile) |x| {
        px[y * w * tile + x] = grid.at(left + x, lo[1] * tile + y);
    };
    return .{ .of = of, .cell = lo, .w = w, .h = h, .px = px };
}

// the sprite's feet fields hold the feet's offset from the box's middle and bottom: a box too far
// off them takes empty tiles on its feet side until they fit
fn grow_feet(lo: *[2]usize, hi: *[2]usize) !void {
    const x_most = std.math.maxInt(pack.FeetX);
    while (true) {
        const middle: i32 = @intCast((lo[0] + hi[0]) * art.Grid.tile_px / 2);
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
    return @as(i32, @intCast(bottom * art.Grid.tile_px)) - blade_room.feet[1];
}

// shelves, tallest boxes first (then widest, then spec order): sets each box's x, y in tiles
// and returns the rows used
fn shelve(boxes: []Box, width: usize) usize {
    const order = struct {
        fn less(_: void, a: Box, b: Box) bool {
            if (a.h != b.h) return a.h > b.h;
            if (a.w != b.w) return a.w > b.w;
            return a.of.before(b.of);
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
        const of: Of = .{ .blade = .{ i, 0, 0, 0 } };
        b.* = .{ .of = of, .cell = .{ 0, 0 }, .w = s[0], .h = s[1], .px = &.{} };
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
    const middle: i32 = @intCast((lo[0] + hi[0]) * art.Grid.tile_px / 2);
    try std.testing.expect(@abs(blade_room.feet[0] - middle) <= std.math.maxInt(pack.FeetX));
    try std.testing.expectEqual(cell_tiles[0], hi[0]);
    try std.testing.expect(feet_up(hi[1]) >= std.math.minInt(pack.FeetUp));
}

test "a frame's box is its inked tiles, at their place in the cell" {
    const w = cell_px[0] * 2;
    const px = try std.testing.allocator.alloc(u8, w * cell_px[1]);
    defer std.testing.allocator.free(px);
    @memset(px, 0);
    const grid: art.Grid = .{ .w = w, .h = cell_px[1], .px = px };
    px[(art.Grid.tile_px + 3) * w + cell_px[0] + 2 * art.Grid.tile_px + 5] = 4;
    px[(2 * art.Grid.tile_px + 1) * w + cell_px[0] + art.Grid.tile_px] = 7;
    try std.testing.expectEqual(null, inked_tiles(grid, 0, cell_tiles));
    const tiles = inked_tiles(grid, 1, cell_tiles).?;
    const box = try boxed(std.testing.allocator, grid, 1, cell_tiles, tiles, .{ .hit = @splat(0) });
    defer std.testing.allocator.free(box.px);
    try std.testing.expectEqual([2]usize{ 1, 1 }, box.cell);
    try std.testing.expectEqual([2]usize{ 2, 2 }, [2]usize{ box.w, box.h });
    try std.testing.expectEqual(
        @as(u8, 4),
        box.px[3 * box.w * art.Grid.tile_px + art.Grid.tile_px + 5],
    );
}
