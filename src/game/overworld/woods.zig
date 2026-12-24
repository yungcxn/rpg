//! the woods of the land, never a list: a frame's trees come from a byte a tile and its hash

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const world_grid = @import("../world/grid.zig");
const piece = @import("woods/piece.zig");
const growth = @import("woods/growth.zig");
const plot = @import("woods/plot.zig");

const Art = piece.Art;
const Seed = plot.Seed;
const Use = plot.Use;
const tile = layout.tile_px;

/// `fill` of woods/sow.zig makes it from the painted map, in the build
pub const Grid = [world_grid.h][world_grid.w]Seed;

/// a piece of a tree in the world's px; `sprite` is what the renderer takes
pub const Item = packed struct(u64) {
    x: i16,
    y: i16,
    art: Art,
    flip: bool = false,
    // rows of tiles left off its foot
    cut: u3 = 0,
    unused: u4 = 0,
    /// the line it stands on, in the unit of cull.bottom: what the list is sorted by
    foot: u16,
};

/// px, right and bottom outside
pub const Rect = struct {
    left: i32,
    top: i32,
    right: i32,
    bottom: i32,

    /// what the camera shows and `past` px more on each side
    pub fn of_view(cam: [2]f32, view: [2]f32, past: [2]i32) Rect {
        const at = layout.art_origin(cam);
        const left: i32 = @intFromFloat(at[0]);
        const top: i32 = @intFromFloat(at[1]);
        return .{
            .left = left - past[0],
            .top = top - past[1],
            .right = left + @as(i32, @intFromFloat(view[0])) + 1 + past[0],
            .bottom = top + @as(i32, @intFromFloat(view[1])) + 1 + past[1],
        };
    }

    fn holds(rect: Rect, inner: Rect) bool {
        return rect.left <= inner.left and rect.top <= inner.top and
            rect.right >= inner.right and rect.bottom >= inner.bottom;
    }
};

/// room for the widest view and the open trees whose shade may reach it: 488 at most in the land
pub const most_trees = 1024;
/// room for the small plants of the widest view
pub const most_plants = 256;
// the most a row of tiles gives: a giant is a root, middles and bands
const most_row = 512;
// no foot stands further over its tile's south line, px
const deepest = 13;
// px the crowns next to a rim hang lower than a row further in
const rim_row = 12;

/// the trees whose art reaches `seen`, and up to `cast` round it those that stand open and may
/// throw their shade in: by foot. a row of tiles `out` has no room for is left out whole, and all
/// south of it. a giant is there once its root comes into `seen`, and then up to the top of it
pub fn trees(grid: *const Grid, seen: Rect, cast: Rect, out: []Item) []Item {
    std.debug.assert(cast.holds(seen));
    const seen_x = columns(seen.left, seen.right);
    const cast_x = columns(cast.left, cast.right);
    const seen_y = rows(seen);
    const cast_y = rows(cast);
    var n: usize = 0;
    for (cast_y[0]..cast_y[1]) |y| {
        var buffer: [most_row]Item = undefined;
        var row: Row = .{ .items = &buffer, .seen = seen, .cast = cast };
        const inside = y >= seen_y[0] and y < seen_y[1];
        const middle = if (inside) seen_x else .{ cast_x[0], cast_x[0] };
        row.walk(grid, y, .{ cast_x[0], middle[0] }, Use.first_open);
        row.walk(grid, y, .{ middle[1], cast_x[1] }, Use.first_open);
        row.walk(grid, y, middle, Use.first_standing);
        if (row.full or row.n > out.len - n) break;
        row.sort(@intCast((y + 1) * tile), out[n..][0..row.n]);
        n += row.n;
    }
    return out[0..n];
}

fn columns(left: i32, right: i32) [2]usize {
    return .{
        clamped(left - piece.widest, world_grid.w),
        clamped(right + piece.widest + tile - 1, world_grid.w),
    };
}

// a rim's crowns hang a little below their tile's line
fn rows(rect: Rect) [2]usize {
    return .{
        clamped(rect.top - tile, world_grid.h),
        clamped(rect.bottom + piece.tallest + tile - 1, world_grid.h),
    };
}

fn clamped(px: i32, most: usize) usize {
    return @intCast(std.math.clamp(@divFloor(px, tile), 0, @as(i32, @intCast(most))));
}

/// one row of tiles' trees, in the order of their tiles
const Row = struct {
    items: *[most_row]Item,
    seen: Rect,
    cast: Rect,
    // what the tile being grown has to reach
    rect: Rect = undefined,
    n: usize = 0,
    full: bool = false,

    const lane = 32;
    const red = [4]Art{ .root_red, .mid_red, .root_red_far, .mid_red_far };

    fn walk(row: *Row, grid: *const Grid, y: usize, span: [2]usize, least: Use) void {
        const plots: *const [world_grid.w]u8 = @ptrCast(&grid[y]);
        const lowest: @Vector(lane, u8) = @splat(@bitCast(Seed{
            .stand = @fromBackingInt(0),
            .use = least,
        }));
        const shift = plot.roof_shift(@intCast(y));
        var at = span[0];
        while (at < span[1]) : (at += lane) {
            const from = @min(at, world_grid.w - lane);
            const bytes: @Vector(lane, u8) = plots[from..][0..lane].*;
            var standing: u32 = @bitCast(bytes >= lowest);
            standing &= ~@as(u32, 0) << @intCast(at - from);
            const past = from + lane;
            if (past > span[1]) standing &= ~@as(u32, 0) >> @intCast(past - span[1]);
            while (standing != 0) : (standing &= standing - 1) {
                const x = from + @ctz(standing);
                row.grow(grid[y][x], @intCast(x), @intCast(y), shift);
            }
        }
    }

    // all that stands on one tile: the same from every window
    fn grow(row: *Row, of: Seed, x: u32, y: u32, shift: u32) void {
        const is_open = @backingInt(of.use) >= @backingInt(Use.first_open);
        row.rect = if (is_open) row.cast else row.seen;
        const hash = plot.hash_of(x, y);
        const line: i32 = @intCast((y + 1) * tile);
        const west: i32 = @intCast(x * tile);
        const flip = hash & 1 != 0;
        const pick = hash >> 27;
        // px up to four either way, and up from the line
        const aside = @as(i32, @intCast((hash >> 1 & 0xff) * 9 >> 8)) - 4;
        const up: i32 = @intCast((hash >> 9 & 0xff) * 5 >> 8);
        switch (of.use) {
            .roof, .roof_side => row.add_roof(of.stand, x, line, shift, hash),
            .rim, .rim_end => {
                row.add_roof(of.stand, x, line, shift, hash);
                const roofs = growth.roofs.getPtrConst(of.stand);
                const next = roofs[hash >> 17 & 31];
                // one row of the wood goes on out of sight below the line, the next is cut by it
                const next_line = line + @min(rim_row, piece.shapes.getPtrConst(next).clear);
                row.add_over(next, west + 16 + aside, next_line, line - 2, !flip);
                if (of.use == .rim) {
                    row.add_cut(roofs[pick], west + 6 + aside, line, flip, hash >> 22 & 1);
                } else {
                    const lowest = line + piece.shapes.getPtrConst(roofs[pick]).clear;
                    row.add_over(roofs[pick], west + 6, lowest - 1 - up, line - 1, flip);
                }
            },
            .front, .loose => {
                const mix = if (of.use == .front) &growth.wood else &growth.loose;
                const art = mix.getPtrConst(of.stand)[pick];
                row.add(art, west + tile / 2 + aside, line - up, flip);
            },
            .bloom => {
                const patch = plot.hash_of(plot.patch_of(x, y), 0x7fff);
                const art = growth.blooms(of.stand)[patch >> 29];
                row.add(art, west + tile / 2 + aside, line - up, flip);
            },
            .giant => row.add_giant(of.stand, false, west + tile / 2 + aside, line - up, hash),
            .giant_far => row.add_giant(of.stand, true, west + tile / 2 + aside, line - up, hash),
            .trunk => {
                const stump = of.stand == .red and pick < 5;
                const middle = west + tile / 2;
                if (!stump) return row.add_giant(of.stand, false, middle, line, hash);
                row.add(.root_red, middle, line, false);
                row.add(.disc, middle, line, false);
            },
            .bare, .grass, .lawn, .heather, .moss, .wood => unreachable,
        }
    }

    // a crown of the wood's inside, if the row's loose beat has one on this tile
    fn add_roof(row: *Row, stand: plot.Stand, x: u32, line: i32, shift: u32, hash: u32) void {
        const in_tile = plot.roof_middle(x, shift) orelse return;
        const aside = @as(i32, @intCast((hash >> 1 & 0xff) * 11 >> 8)) - 5;
        const up: i32 = @intCast((hash >> 9 & 0xff) * 9 >> 8);
        const art = growth.roofs.getPtrConst(stand)[hash >> 27];
        const middle = @as(i32, @intCast(x * tile + in_tile)) + aside;
        row.add(art, middle, line - 3 - up, hash & 1 != 0);
    }

    // `foot`: the line it stands on, its art hangs over it as its shape says
    fn add(row: *Row, art: Art, middle: i32, foot: i32, flip: bool) void {
        row.add_over(art, middle, foot, foot, flip);
    }

    // as if it stood on `line`, sorted and lit by `foot`
    fn add_over(row: *Row, art: Art, middle: i32, line: i32, foot: i32, flip: bool) void {
        const shape = piece.shapes.getPtrConst(art);
        row.put(.{
            .x = @intCast(middle + shape.left[@intFromBool(flip)]),
            .y = @intCast(line + shape.top),
            .art = art,
            .flip = flip,
            .foot = @intCast(foot),
        }, shape.h);
    }

    // a tree below the rim: its last row in sight ends on the rim's line
    fn add_cut(row: *Row, art: Art, middle: i32, line: i32, flip: bool, deeper: u32) void {
        const shape = piece.shapes.getPtrConst(art);
        const cut = shape.sunk + deeper;
        const seen_h = shape.h - cut * tile;
        row.put(.{
            .x = @intCast(middle + shape.left[@intFromBool(flip)]),
            .y = @intCast(line - @as(i32, @intCast(seen_h))),
            .art = art,
            .flip = flip,
            .cut = @intCast(cut),
            .foot = @intCast(line - 1),
        }, seen_h);
    }

    // the root, then its middle again and again to the top of the view. the first is cut by hash:
    // two side by side never show the same grooves on one line
    fn add_giant(
        row: *Row,
        stand: plot.Stand,
        far: bool,
        middle: i32,
        foot: i32,
        hash: u32,
    ) void {
        const barks: [4]Art = switch (stand) {
            .drowned => .{ .root_drowned, .mid_drowned, .root_drowned_far, .mid_drowned_far },
            .sakura => .{ .root_cherry, .mid_cherry, .root_cherry_far, .mid_cherry_far },
            // in no giants' stand: the great tree
            .red, .mixed, .river, .rowan, .pine, .shore, .night, .grove_his, .grove_linden => red,
            .grove_oak, .grove_rowan, .grove_chestnut, .grove_shorepine => red,
        };
        const root = barks[if (far) 2 else 0];
        const mid = barks[if (far) 3 else 1];
        row.add(root, middle, foot, false);
        // no more of it throws shade
        row.rect = row.seen;
        if (foot - piece.giant_step >= row.rect.bottom) return;
        const shape = piece.shapes.getPtrConst(mid);
        var cut = hash >> 17 & 0xff;
        cut = cut * 3 >> 8;
        var bottom = foot - piece.giant_step;
        while (bottom > row.rect.top) : (cut = 0) {
            const h = shape.h - cut * tile;
            bottom -= @intCast(h);
            row.put(.{
                .x = @intCast(middle + shape.left[0]),
                .y = @intCast(bottom),
                .art = mid,
                .cut = @intCast(cut),
                .foot = @intCast(foot),
            }, h);
        }
        if (stand == .sakura and !far) row.add_bark(middle, foot, hash);
    }

    // a cherry's light bands, the two in turn, a third mirrored
    fn add_bark(row: *Row, middle: i32, foot: i32, hash: u32) void {
        const gap = 17;
        var i: u32 = 0;
        var up: i32 = 40;
        while (foot - up > row.rect.top) : ({
            up += gap;
            i += 1;
        }) {
            const roll = plot.hash_of(hash & 0xffff, i);
            const aside = @as(i32, @intCast((roll & 0xff) * 38 >> 8)) - 26;
            const art: Art = if (i & 1 == 0) .band_a else .band_b;
            const shape = piece.shapes.getPtrConst(art);
            row.put(.{
                .x = @intCast(middle + aside),
                .y = @intCast(foot - up - shape.h),
                .art = art,
                .flip = i % 3 == 0,
                .foot = @intCast(foot),
            }, shape.h);
        }
    }

    inline fn put(row: *Row, item: Item, h: u32) void {
        const rect = row.rect;
        const w: i32 = piece.shapes.getPtrConst(item.art).w;
        const reaches = (item.x < rect.right) and (item.x + w > rect.left) and
            (item.y < rect.bottom) and (item.y + @as(i32, @intCast(h)) > rect.top);
        if (row.n == row.items.len) {
            row.full = true;
            return;
        }
        row.items[row.n] = item;
        row.n += @intFromBool(reaches);
    }

    // by foot, few lines to a row of tiles: counted, never compared
    fn sort(row: *const Row, line: i32, out: []Item) void {
        const items = row.items[0..row.n];
        var starts: [deepest + 1]u16 = @splat(0);
        const top = line - (deepest - 1);
        for (items) |item| starts[@intCast(item.foot - top + 1)] += 1;
        for (starts[1..], starts[0..deepest]) |*start, before| start.* += before;
        for (items) |item| {
            const start = &starts[@intCast(item.foot - top)];
            out[start.*] = item;
            start.* += 1;
        }
    }
};

/// the sunflowers whose art reaches `rect`: what glows by night. past `out` none
pub fn sunflowers(grid: *const Grid, rect: Rect, out: []Item) []Item {
    // no flower stands further from its tile, and none is taller
    const flower_h = 2 * tile;
    var buffer: [most_row]Item = undefined;
    var row: Row = .{ .items = &buffer, .seen = rect, .cast = rect };
    const x0 = clamped(rect.left - tile, world_grid.w);
    const x1 = clamped(rect.right + 2 * tile - 1, world_grid.w);
    const y0 = clamped(rect.top - tile, world_grid.h);
    const y1 = clamped(rect.bottom + flower_h + tile - 1, world_grid.h);
    for (y0..y1) |y| for (grid[y][x0..x1], x0..) |of, x| {
        if (of.use == .bloom) row.grow(of, @intCast(x), @intCast(y), 0);
    };
    var n: usize = 0;
    for (buffer[0..row.n]) |item| {
        if (item.art != .sunflower or n == out.len) continue;
        out[n] = item;
        n += 1;
    }
    return out[0..n];
}

/// the item as the renderer takes it: heights and shade count from its foot as far as a sprite
/// can say
pub fn sprite(item: Item) layout.Sprite {
    const shape = piece.shapes.getPtrConst(item.art);
    var size: layout.Size = @bitCast(shape.size);
    size.h -= item.cut;
    if (!size.flat) {
        const bottom = item.y + @as(i32, size.h) * tile;
        const Up = @FieldType(layout.Size, "feet_up");
        const lowest = std.math.minInt(Up);
        const highest = std.math.maxInt(Up);
        size.feet_up = @intCast(std.math.clamp(bottom - item.foot, lowest, highest));
    }
    var drawn: layout.Cell = @bitCast(shape.cell);
    drawn.flip = item.flip;
    return .{
        .x = @floatFromInt(item.x),
        .y = @floatFromInt(item.y),
        .cell = @bitCast(drawn),
        .size = @bitCast(size),
    };
}

// a bed of plants to so many tiles, and how many of 16 hold one
const bed_w = 7;
const bed_h = 5;
const bed_share = 9;

/// the small plants whose art reaches `rect`: flat, for the ground's list. past `out` none
pub fn plants(grid: *const Grid, rect: Rect, out: []Item) []Item {
    // the furthest a plant stands from the tile its bed is counted by
    const reach = 5 * tile;
    const x0 = clamped(rect.left - reach, world_grid.w) / bed_w;
    const x1 = clamped(rect.right + reach, world_grid.w - 1) / bed_w + 1;
    const y0 = clamped(rect.top - reach, world_grid.h) / bed_h;
    const y1 = clamped(rect.bottom + reach, world_grid.h - 1) / bed_h + 1;
    var n: usize = 0;
    for (y0..y1) |by| for (x0..x1) |bx| {
        const hash = plot.hash_of(@intCast(bx + 2048), @intCast(by));
        if (hash >> 28 >= bed_share) continue;
        const x = bx * bed_w + (hash & 0xff) * bed_w / 256;
        const y = by * bed_h + (hash >> 8 & 0xff) * bed_h / 256;
        if (x >= world_grid.w or y >= world_grid.h) continue;
        const of = grid[y][x];
        if (!of.use.grows_plants()) continue;
        const bed = growth.beds(of.use, of.stand)[hash >> 16 & 7];
        const count = bed.least + (hash >> 19 & 0xff) * (bed.more + 1) / 256;
        for (0..count) |i| {
            const item = in_bed(bed, x, y, hash, @intCast(i)) orelse continue;
            if (!on_one_ground(grid, item, of.use)) continue;
            const shape = piece.shapes.getPtrConst(item.art);
            if (item.x >= rect.right or item.x + shape.w <= rect.left) continue;
            if (item.y >= rect.bottom or item.y + shape.h <= rect.top) continue;
            if (n == out.len) return out;
            out[n] = item;
            n += 1;
        }
    };
    return out[0..n];
}

// the first in the middle, the others round it, thinner outward
fn in_bed(bed: growth.Bed, x: usize, y: usize, hash: u32, i: u32) ?Item {
    const roll = plot.hash_of(hash >> 16, hash & 0xff ^ i << 8);
    const again = plot.hash_of(roll >> 16, i);
    const art = bed.of[roll & 3];
    const shape = piece.shapes.getPtrConst(art);
    const spread: [2]i32 = if (i == 0) .{ 0, 0 } else .{ 34, 24 };
    const dx = around(roll >> 2, spread[0]) + around(again, spread[0]);
    const dy = around(roll >> 12, spread[1]) + around(again >> 10, spread[1]);
    const middle_x = @as(i32, @intCast(x * tile + tile / 2)) + dx;
    const middle_y = @as(i32, @intCast(y * tile + tile / 2)) + dy;
    const left = middle_x - shape.w / 2;
    const top = middle_y - shape.h / 2;
    if (left < 0 or top < 0) return null;
    return .{
        .x = @intCast(left),
        .y = @intCast(top),
        .art = art,
        .flip = roll >> 31 != 0,
        .foot = @intCast(top + shape.h),
    };
}

// -half .. half by ten bits of a hash
fn around(bits: u32, half: i32) i32 {
    return (@as(i32, @intCast(bits & 0x3ff)) * (2 * half + 1) >> 10) - half;
}

fn on_one_ground(grid: *const Grid, item: Item, use: Use) bool {
    const shape = piece.shapes.getPtrConst(item.art);
    const x0: usize = @intCast(@divFloor(item.x, tile));
    const y0: usize = @intCast(@divFloor(item.y, tile));
    const x1: usize = @intCast(@divFloor(item.x + shape.w - 1, tile));
    const y1: usize = @intCast(@divFloor(item.y + shape.h - 1, tile));
    if (x1 >= world_grid.w or y1 >= world_grid.h) return false;
    for (grid[y0 .. y1 + 1]) |*row| for (row[x0 .. x1 + 1]) |of| {
        if (of.use != use) return false;
    };
    return true;
}

const testing = std.testing;

fn one_wood() !*Grid {
    const grid = try testing.allocator.create(Grid);
    for (grid, 0..) |*row, y| for (row, 0..) |*of, x| {
        const has_roof = plot.roof_middle(@intCast(x), plot.roof_shift(@intCast(y))) != null;
        of.* = .{ .stand = .mixed, .use = if (has_roof) .roof else .wood };
    };
    return grid;
}

test "no room: whole rows of the south are left out, what is there is what a big buffer holds" {
    const grid = try one_wood();
    defer testing.allocator.destroy(grid);
    const rect: Rect = .{ .left = 160, .top = 160, .right = 580, .bottom = 400 };
    var all: [most_trees]Item = undefined;
    var few: [100]Item = undefined;
    const whole = trees(grid, rect, rect, &all);
    const cut = trees(grid, rect, rect, &few);
    try testing.expect(cut.len > 60 and whole.len > few.len);
    try testing.expectEqualSlices(Item, whole[0..cut.len], cut);
    try testing.expect((whole[cut.len].foot - 1) / tile > (cut[cut.len - 1].foot - 1) / tile);
}

test "a wood's inside has no gap in a row, whatever the hash moves" {
    for (0..200) |y| {
        const shift = plot.roof_shift(@intCast(y));
        var last: ?u32 = null;
        for (0..world_grid.w) |x| {
            const middle = @as(u32, @intCast(x * tile)) +
                (plot.roof_middle(@intCast(x), shift) orelse continue);
            if (last) |before| try testing.expectEqual(26, middle - before);
            last = middle;
        }
    }
}

test "a giant is there once its root is in sight, then up to the top of the view" {
    const grid = try testing.allocator.create(Grid);
    defer testing.allocator.destroy(grid);
    grid.* = @splat(@splat(.{}));
    grid[40][40] = .{ .stand = .sakura, .use = .trunk };
    var out: [64]Item = undefined;
    const foot = 41 * tile;
    const seen: Rect = .{ .left = 500, .top = foot - 230, .right = 920, .bottom = foot + 10 };
    const all = trees(grid, seen, seen, &out);
    var highest: i32 = foot;
    for (all) |item| {
        try testing.expectEqual(foot, item.foot);
        highest = @min(highest, item.y);
    }
    try testing.expect(highest <= seen.top);
    var above = seen;
    above.top -= 10 + piece.giant_step;
    above.bottom -= 10 + piece.giant_step;
    try testing.expectEqual(0, trees(grid, above, above, &out).len);
    var wide = above;
    wide.bottom += 64;
    const shade = trees(grid, above, wide, &out);
    try testing.expectEqual(1, shade.len);
    try testing.expectEqual(Art.root_cherry, shade[0].art);
}

test "every sunflower of a frame's trees glows, and no other" {
    const grid = try testing.allocator.create(Grid);
    defer testing.allocator.destroy(grid);
    for (grid, 0..) |*row, y| for (row, 0..) |*of, x| {
        of.* = .{ .use = if ((x + y) % 5 == 0) .bloom else .grass };
    };
    const rect: Rect = .{ .left = 160, .top = 160, .right = 960, .bottom = 640 };
    var all: [most_trees]Item = undefined;
    var glowing: [most_row]Item = undefined;
    const found = sunflowers(grid, rect, &glowing);
    var n: usize = 0;
    for (trees(grid, rect, rect, &all)) |item| {
        if (item.art != .sunflower) continue;
        const is_found = for (found) |one| {
            if (one == item) break true;
        } else false;
        try testing.expect(is_found);
        n += 1;
    }
    try testing.expect(n > 0);
    try testing.expectEqual(n, found.len);
}

test "the sprite says where a crown's tree stands, a cut one ends on the rim's line" {
    var buffer: [most_row]Item = undefined;
    const all: Rect = .{ .left = 0, .top = 0, .right = 9999, .bottom = 9999 };
    for (std.enums.values(plot.Stand)) |stand| for ([_]Use{ .roof, .rim }) |use| {
        for (20..60) |x| {
            var row: Row = .{ .items = &buffer, .seen = all, .cast = all };
            const shift = plot.roof_shift(30);
            if (stand.is_giant()) continue;
            row.grow(.{ .stand = stand, .use = use }, @intCast(x), 30, shift);
            for (buffer[0..row.n]) |item| {
                const drawn = sprite(item);
                const size: layout.Size = @bitCast(drawn.size);
                const bottom = @as(i32, @intFromFloat(drawn.y)) + @as(i32, size.h) * tile;
                try testing.expectEqual(item.foot, bottom - size.feet_up);
                if (item.cut > 0) try testing.expectEqual(31 * tile, bottom);
            }
        }
    };
}
