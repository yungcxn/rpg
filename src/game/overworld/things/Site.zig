//! where the old things are put down: checks the ground under each foot, keeps what is taken

const std = @import("std");
const Source = @import("../Source.zig");
const cliff = @import("../cliff.zig");
const lay = @import("../lay.zig");
const things = @import("../things.zig");
const world_grid = @import("../../world/grid.zig");
const land_pack = @import("../../art/land/pack.zig");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const shader_hash = @import("engine:shader/hash.zig");

const Site = @This();

gpa: std.mem.Allocator,
land: cliff.Land,
out: *things.Placed,
taken: *cliff.Solid,
/// what stands, in the order it is drawn on one foot row
stands: std.ArrayList(Stand) = .empty,
line: std.ArrayList(@import("mast.zig").Span) = .empty,

pub const tile = layout.tile_px;
pub const Error = error{ BadGround, NoRoom, OddWall } || std.mem.Allocator.Error;
pub const Stand = struct { key: i32, sprite: layout.Sprite };

/// px on the map
pub const Point = struct { x: i32, y: i32 };
/// a foot on the ground, px
pub const Rect = struct { x: i32, y: i32, w: i32, h: i32 };

/// the middle of a tile's lower edge
pub fn foot_of(x: i32, y: i32) Point {
    return .{ .x = x * tile + tile / 2, .y = (y + 1) * tile };
}

/// which ground a foot may stand on
pub const On = enum {
    land,
    // the great tree: the roads meet at its foot
    hub,
    flat,
    sea,
    // iron stands in water too, and where nobody ever looks
    any,

    fn takes(on: On, kind: Source.Kind) bool {
        return switch (kind) {
            .grass, .lawn, .heather, .moss, .petals, .floor => on != .flat and on != .sea,
            .sand => on == .land or on == .any,
            .road => on == .hub,
            .flat, .ebb => on == .flat or on == .any,
            .sea => on == .sea or on == .any,
            .none => on == .any,
            .creek, .stones, .field, .bog, .bridge, .river, .pool, .fall => false,
            .wood_mixed, .wood_groves, .wood_river, .wood_rowan, .wood_pine => false,
            .wood_shore, .giant_drowned, .giant_red, .giant_sakura, .wood_night => false,
            .trunk, .tree, .wall, .stairs, .hollow, .log => false,
        };
    }
};

/// the tiles a foot covers by a third or more
const Tiles = struct { x0: i32, y0: i32, x1: i32, y1: i32 };

fn tiles_of(rect: Rect) Tiles {
    const slack = tile / 3;
    const x0 = @divFloor(rect.x + slack, tile);
    const y0 = @divFloor(rect.y + slack, tile);
    return .{
        .x0 = x0,
        .y0 = y0,
        .x1 = @max(x0, @divFloor(rect.x + rect.w - 1 - slack, tile)),
        .y1 = @max(y0, @divFloor(rect.y + rect.h - 1 - slack, tile)),
    };
}

/// the first tile under a foot it cannot stand on; null: it can
fn bad_tile(site: *const Site, rect: Rect, on: On) ?[2]i32 {
    const at = tiles_of(rect);
    if (at.x0 < 0 or at.y0 < 0 or at.x1 >= world_grid.w or at.y1 >= world_grid.h) {
        return .{ at.x0, at.y0 };
    }
    const source = site.land.source;
    const step = source.high[@intCast(at.y0)][@intCast(at.x0)];
    var y = at.y0;
    while (y <= at.y1) : (y += 1) {
        var x = at.x0;
        while (x <= at.x1) : (x += 1) {
            const row: usize = @intCast(y);
            const col: usize = @intCast(x);
            const is_cliff = site.land.solid[row][col] or site.land.shown[row][col] == lay.rock or
                source.high[row][col] != step;
            if (is_cliff or site.taken[row][col] or !on.takes(source.kind[row][col])) {
                return .{ x, y };
            }
        }
    }
    return null;
}

pub fn fits(site: *const Site, rect: Rect, on: On) bool {
    return site.bad_tile(rect, on) == null;
}

/// the nearest point to `at`, whole tiles off, where every one of `feet` (from there) fits
pub fn near(site: *const Site, at: Point, feet: []const Rect, on: On, reach: i32) ?Point {
    var best: ?Point = null;
    var best_far: i32 = std.math.maxInt(i32);
    var dy = -reach;
    while (dy <= reach) : (dy += 1) {
        var dx = -reach;
        while (dx <= reach) : (dx += 1) {
            const far = dx * dx + dy * dy;
            if (far >= best_far) continue;
            const spot: Point = .{ .x = at.x + dx * tile, .y = at.y + dy * tile };
            const good = for (feet) |foot| {
                if (!site.fits(from(spot, foot), on)) break false;
            } else true;
            if (!good) continue;
            best = spot;
            best_far = far;
        }
    }
    return best;
}

pub fn from(at: Point, foot: Rect) Rect {
    return .{ .x = at.x + foot.x, .y = at.y + foot.y, .w = foot.w, .h = foot.h };
}

/// `near`, or the build stops and names the tile
pub fn found(
    site: *const Site,
    name: []const u8,
    at: Point,
    feet: []const Rect,
    on: On,
    reach: i32,
) Error!Point {
    return site.near(at, feet, on, reach) orelse {
        std.debug.print("no room for {s} round tile {d},{d}\n", .{
            name, @divFloor(at.x, tile), @divFloor(at.y - 1, tile),
        });
        return error.NoRoom;
    };
}

const Hides = enum { hides, low };

/// takes the ground under a foot: solid, cover when it hides him
pub fn claim(site: *Site, name: []const u8, rect: Rect, on: On, hides: Hides) Error!void {
    if (site.bad_tile(rect, on)) |at| {
        std.debug.print("{s} cannot stand on tile {d},{d}\n", .{ name, at[0], at[1] });
        return error.BadGround;
    }
    site.block(rect, hides);
}

/// the same with no look at the ground: what stands on a thing of its own
pub fn block(site: *Site, rect: Rect, hides: Hides) void {
    const at = tiles_of(rect);
    for (@intCast(at.y0)..@intCast(at.y1 + 1)) |y| for (@intCast(at.x0)..@intCast(at.x1 + 1)) |x| {
        site.taken[y][x] = true;
        site.land.solid[y][x] = true;
        if (hides == .hides) site.out.cover[y][x] = true;
    };
}

/// a sprite sorted by foot row `key`, whatever its own feet are
pub fn stand(site: *Site, key: i32, drawn: layout.Sprite) !void {
    try site.stands.append(site.gpa, .{ .key = key, .sprite = drawn });
}

pub fn lie(site: *Site, drawn: layout.Sprite) !void {
    try site.out.flats.append(site.gpa, cell.flat(drawn));
}

pub fn piece(at: land_pack.Piece, x: i32, y: i32) layout.Sprite {
    return land_pack.sprite(at, @floatFromInt(x), @floatFromInt(y));
}

/// a piece with its middle on x, its feet the last row over y
pub fn on_foot(at: land_pack.Piece, x: i32, y: i32) layout.Sprite {
    return piece(at, x - @as(i32, at.w) * (tile / 2), y - 1 - at.stands.?);
}

pub fn flipped(drawn: layout.Sprite) layout.Sprite {
    var out = drawn;
    var bits: layout.Cell = @bitCast(drawn.cell);
    bits.flip = !bits.flip;
    out.cell = @bitCast(bits);
    return out;
}

pub fn flipped_if(drawn: layout.Sprite, flip: bool) layout.Sprite {
    return if (flip) flipped(drawn) else drawn;
}

/// a flat piece that lies on something built: no water over it
pub fn raised(drawn: layout.Sprite) layout.Sprite {
    return cell.feet_up(drawn, 1);
}

/// its lowest `px` rows are in the ground or under water: not drawn
pub fn sunk(drawn: layout.Sprite, px: i32) layout.Sprite {
    const size: layout.Size = @bitCast(drawn.size);
    return cell.buried(cell.feet_up(drawn, @intCast(size.feet_up + px)));
}

pub fn roll(x: i32, y: i32) u32 {
    return shader_hash.scramble(@as(u32, @bitCast(x)) ^ @as(u32, @bitCast(y)) << 16);
}

/// empties a map cell: one ground, nothing over it
pub fn bare(site: *Site, x: usize, y: usize, ground: u32) void {
    site.land.cells[y][x] = .{ ground, cell.empty };
    var i: usize = 0;
    while (i < site.land.thirds.items.len) {
        const at = site.land.thirds.items[i].at;
        if (at[0] == x and at[1] == y) {
            _ = site.land.thirds.orderedRemove(i);
        } else i += 1;
    }
}

pub fn put(site: *Site, x: usize, y: usize, drawn: u32) !void {
    try cliff.put(site.gpa, site.land, x, y, drawn);
}
