//! roads and paths over the builder's tiles: the way brush and road lookups

const std = @import("std");
const world_grid = @import("../world/grid.zig");
const Builder = @import("Builder.zig");

const bake = @import("bake.zig");
const art_ground = @import("../art/ground.zig");

pub fn way(builder: *Builder, x0: i32, y0: i32, x1: i32, y1: i32) void {
    var y = y0;
    while (y <= y1) : (y += 1) {
        var x = x0;
        while (x <= x1) : (x += 1) {
            const forest_band = world_grid.forest_band;
            const band = x < forest_band or y < forest_band or
                x >= world_grid.w - forest_band or y >= world_grid.h - forest_band;
            if (!band) builder.require_free(x, y);
            builder.kind[@intCast(y)][@intCast(x)] = .path;
        }
    }
}

pub fn road_at(builder: *const Builder, x: i32, y: i32) bool {
    const column: usize = @intCast(std.math.clamp(x, 0, world_grid.w - 1));
    const row: usize = @intCast(std.math.clamp(y, 0, world_grid.h - 1));
    return builder.kind[row][column] == .path;
}

pub fn wide(builder: *const Builder, x: i32, y: i32) bool {
    const across_y = road_at(builder, x, y - 1) or road_at(builder, x, y + 1);
    const across_x = road_at(builder, x - 1, y) or road_at(builder, x + 1, y);
    return across_y and across_x;
}

pub fn quad(builder: *const Builder, x: i32, y: i32, dx: i32, dy: i32) art_ground.way.Quad {
    const vertical = road_at(builder, x, y + dy);
    const horizontal = road_at(builder, x + dx, y);
    if (!vertical and !horizontal) return .convex;
    if (!vertical) return .along_x;
    if (!horizontal) return .along_y;
    return if (road_at(builder, x + dx, y + dy)) .inside else .concave;
}

pub fn run(builder: *const Builder, x: i32, y: i32, dx: i32, dy: i32) i32 {
    var length: i32 = 0;
    var column = x + dx;
    var row = y + dy;
    while (Builder.in_map(column, row) and road_at(builder, column, row)) : ({
        column += dx;
        row += dy;
        length += 1;
    }) {}
    return length;
}

pub fn way_cell(builder: *const Builder, x: i32, y: i32) u32 {
    const quads = [4]art_ground.way.Quad{
        quad(builder, x, y, -1, -1),
        quad(builder, x, y, 1, -1),
        quad(builder, x, y, -1, 1),
        quad(builder, x, y, 1, 1),
    };
    if (std.mem.allEqual(art_ground.way.Quad, &quads, .inside)) {
        const along_x = run(builder, x, y, -1, 0) + run(builder, x, y, 1, 0) >=
            run(builder, x, y, 0, -1) + run(builder, x, y, 0, 1);
        const middle = if (along_x) &art_ground.way.middle_x else &art_ground.way.middle_y;
        return middle[bake.hash(@intCast(x), @intCast(y)) % middle.len];
    }
    for (art_ground.way.tiles) |tile| {
        if (std.mem.eql(art_ground.way.Quad, &tile[0], &quads)) return tile[1];
    }
    Builder.fail("no way tile for {d},{d}: {any}", .{ x, y, quads });
}

pub fn ground_cell(builder: *const Builder, x: i32, y: i32) u32 {
    switch (builder.kind[@intCast(y)][@intCast(x)]) {
        .path => {
            if (wide(builder, x, y)) return way_cell(builder, x, y);
            var sides: usize = 0;
            if (is(builder, x, y - 1, .path)) sides |= 1;
            if (is(builder, x + 1, y, .path)) sides |= 2;
            if (is(builder, x, y + 1, .path)) sides |= 4;
            if (is(builder, x - 1, y, .path)) sides |= 8;
            return art_ground.path_by_sides[sides];
        },
        .sand => {
            const row = slice_index(is(builder, x, y - 1, .sand), is(builder, x, y + 1, .sand));
            const col = slice_index(is(builder, x - 1, y, .sand), is(builder, x + 1, y, .sand));
            return art_ground.sand[row][col];
        },
        .grass => return grass_cell(x, y),
    }
}

// the south band's ground: a moss and litter floor under the crowns, its top row the meadow
// edge, so no meadow grass shows between the trunks
fn grass_cell(x: i32, y: i32) u32 {
    const floor_top = world_grid.h - world_grid.forest_band;
    if (y == floor_top - 1) return art_ground.floor_edge;
    if (y < floor_top) return art_ground.grass;
    const pick = bake.hash(@intCast(x), @intCast(y)) % art_ground.floor.len;
    return art_ground.floor[pick];
}

pub fn is(builder: *const Builder, x: i32, y: i32, kind: Builder.Kind) bool {
    if (!Builder.in_map(x, y)) return false;
    return builder.kind[@intCast(y)][@intCast(x)] == kind;
}

pub fn slice_index(has_before: bool, has_after: bool) usize {
    if (!has_before) return 0;
    return if (has_after) 1 else 2;
}
