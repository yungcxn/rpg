//! roads and paths over the builder's tiles: the way brush and road lookups

const std = @import("std");
const grid = @import("grid.zig");
const Builder = @import("Builder.zig");

const w = grid.w;
const h = grid.h;
const forest_band = grid.forest_band;
const Kind = Builder.Kind;
const bake = @import("bake.zig");
const art_ground = @import("../../art/ground.zig");

pub fn way(b: *Builder, x0: i32, y0: i32, x1: i32, y1: i32) void {
    var y = y0;
    while (y <= y1) : (y += 1) {
        var x = x0;
        while (x <= x1) : (x += 1) {
            const band = x < forest_band or y < forest_band or
                x >= w - forest_band or y >= h - forest_band;
            if (!band) b.require_free(x, y);
            b.kind[@intCast(y)][@intCast(x)] = .path;
        }
    }
}

pub fn road_at(b: *const Builder, x: i32, y: i32) bool {
    const cx: usize = @intCast(std.math.clamp(x, 0, w - 1));
    const cy: usize = @intCast(std.math.clamp(y, 0, h - 1));
    return b.kind[cy][cx] == .path;
}

pub fn wide(b: *const Builder, x: i32, y: i32) bool {
    const across_y = road_at(b, x, y - 1) or road_at(b, x, y + 1);
    const across_x = road_at(b, x - 1, y) or road_at(b, x + 1, y);
    return across_y and across_x;
}

pub fn quad(b: *const Builder, x: i32, y: i32, dx: i32, dy: i32) art_ground.way.Quad {
    const vertical = road_at(b, x, y + dy);
    const horizontal = road_at(b, x + dx, y);
    if (!vertical and !horizontal) return .convex;
    if (!vertical) return .along_x;
    if (!horizontal) return .along_y;
    return if (road_at(b, x + dx, y + dy)) .inside else .concave;
}

pub fn run(b: *const Builder, x: i32, y: i32, dx: i32, dy: i32) i32 {
    var n: i32 = 0;
    var cx = x + dx;
    var cy = y + dy;
    while (cx >= 0 and cy >= 0 and cx < w and cy < h and road_at(b, cx, cy)) : ({
        cx += dx;
        cy += dy;
        n += 1;
    }) {}
    return n;
}

pub fn way_cell(b: *const Builder, x: i32, y: i32) u32 {
    const q = [4]art_ground.way.Quad{
        quad(b, x, y, -1, -1), quad(b, x, y, 1, -1), quad(b, x, y, -1, 1), quad(b, x, y, 1, 1),
    };
    if (std.mem.allEqual(art_ground.way.Quad, &q, .inside)) {
        const along_x = run(b, x, y, -1, 0) + run(b, x, y, 1, 0) >=
            run(b, x, y, 0, -1) + run(b, x, y, 0, 1);
        const middle = if (along_x) &art_ground.way.middle_x else &art_ground.way.middle_y;
        return middle[bake.hash(@intCast(x), @intCast(y)) % middle.len];
    }
    for (art_ground.way.tiles) |t| if (std.mem.eql(art_ground.way.Quad, &t[0], &q)) return t[1];
    Builder.fail("no way tile for {d},{d}: {any}", .{ x, y, q });
}

pub fn ground_cell(b: *const Builder, x: i32, y: i32) u32 {
    switch (b.kind[@intCast(y)][@intCast(x)]) {
        .path => {
            if (wide(b, x, y)) return way_cell(b, x, y);
            var sides: usize = 0;
            if (is(b, x, y - 1, .path)) sides |= 1;
            if (is(b, x + 1, y, .path)) sides |= 2;
            if (is(b, x, y + 1, .path)) sides |= 4;
            if (is(b, x - 1, y, .path)) sides |= 8;
            return art_ground.path_by_sides[sides];
        },
        .sand => {
            const row = slice_index(is(b, x, y - 1, .sand), is(b, x, y + 1, .sand));
            const col = slice_index(is(b, x - 1, y, .sand), is(b, x + 1, y, .sand));
            return art_ground.sand[row][col];
        },
        .grass => return grass_cell(x, y),
    }
}

// the south band's ground: a moss and litter floor under the crowns, its top row the meadow
// edge, so no meadow grass shows between the trunks
fn grass_cell(x: i32, y: i32) u32 {
    const floor_top = h - forest_band;
    if (y == floor_top - 1) return art_ground.floor_edge;
    if (y < floor_top) return art_ground.grass;
    const pick = bake.hash(@intCast(x), @intCast(y)) % art_ground.floor.len;
    return art_ground.floor[pick];
}

pub fn is(b: *const Builder, x: i32, y: i32, k: Kind) bool {
    if (x < 0 or y < 0 or x >= w or y >= h) return false;
    return b.kind[@intCast(y)][@intCast(x)] == k;
}

pub fn slice_index(has_before: bool, has_after: bool) usize {
    if (!has_before) return 0;
    return if (has_after) 1 else 2;
}
