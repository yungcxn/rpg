//! tests: the overworld's map, sight cover, places, terrain blocks, houses and puddles

const std = @import("std");
const art = @import("../../art/art.zig");
const world = @import("../world.zig");
const grid = @import("grid.zig");
const terrain = @import("terrain.zig");
const bake = @import("bake.zig");

const w = grid.w;
const h = grid.h;
const tile_px = grid.tile_px;
const tile_pos = grid.tile_pos;
const overworld = world.overworld;
const Place = world.Place;
const first_fill = bake.first_fill;
const places = world.places;
const engine = @import("engine");
const bottom = terrain.bottom;
const forest_band = grid.forest_band;
const max_blocks = terrain.max_blocks;
const terrain_blocks = terrain.terrain_blocks;
const coarse_profile = terrain.coarse_profile;

test "map invariants" {
    const t = std.testing;
    const o = &overworld;
    try t.expect(o.is_solid(0, 0) and o.is_solid(-1, 5) and o.is_solid(w, 5));
    try t.expect(!o.is_solid(40, 30));
    for (o.cells) |c| {
        const g: art.Cell = @bitCast(c[0]);
        try t.expect(g.present);
    }
    for (1..o.props.len) |i| try t.expect(bottom(o.props[i - 1]) <= bottom(o.props[i]));
    try t.expectEqual(art.cell(64, 33), o.cells[31 * w + 40][0]);
    try t.expectEqual(art.cell(69, 33), o.cells[33 * w + 72][0]);
    try t.expectEqual(art.cell(72, 33), o.cells[30 * w + 69][0]);
    try t.expectEqual(art.cell(66, 33), o.cells[40 * w + 30][0]);
    const middle = o.cells[32 * w + 40][0];
    try t.expect(std.mem.indexOfScalar(u32, &art.way.middle_x, middle) != null);
    try t.expectEqual(art.ground.water, o.cells[13 * w + 51][1]);
}

test "cover: trunks, houses, cliffs and the forest block sight; low solid tiles do not" {
    const t = std.testing;
    const o = &overworld;
    for (o.cover, o.solid) |c, s| try t.expect(!c or s);
    for ([_][2]usize{ .{ 34, 11 }, .{ 25, 17 }, .{ 0, 30 } }) |p| {
        try t.expect(o.cover[p[1] * w + p[0]]);
    }
    var plateau: usize = 0;
    for (o.stamps) |p| if (std.meta.eql(p.stamp, art.stamps.plateau_1)) {
        for (0..p.stamp.h) |j| for (0..p.stamp.w) |i| {
            const k = (@as(usize, @intCast(p.y)) + j) * w + @as(usize, @intCast(p.x)) + i;
            plateau += @intFromBool(o.cover[k]);
        };
    };
    try t.expect(plateau > 0);
    for ([_][2]usize{ .{ 43, 34 }, .{ 21, 18 }, .{ 62, 36 }, .{ 51, 13 } }) |p| {
        try t.expect(o.solid[p[1] * w + p[0]] and !o.cover[p[1] * w + p[0]]);
    }
}

test "places: forest 0 in the edge band and growing inward, every place somewhere" {
    const t = std.testing;
    const o = &overworld;
    const forest = @backingInt(Place.forest);
    try t.expectEqual(@as(u8, 0), o.near[30 * w + 0][forest]);
    try t.expectEqual(@as(u8, 0), o.near[30 * w + forest_band - 1][forest]);
    try t.expectEqual(@as(u8, 1), o.near[30 * w + forest_band][forest]);
    try t.expectEqual(@as(u8, 5), o.near[(h - forest_band - 5) * w + 40][forest]);
    for (0..places) |p| {
        var on: usize = 0;
        for (o.near) |n| on += @intFromBool(n[p] == 0);
        try t.expect(on > 0 and on < w * h / 2);
    }
    try t.expectEqual(@as(u8, 0), o.near[13 * w + 51][@backingInt(Place.water)]);
    try t.expectEqual(@as(u8, 0), o.near[34 * w + 16][@backingInt(Place.relic)]);
    try t.expectEqual(@as(u8, 2), o.near[36 * w + 16][@backingInt(Place.relic)]);
}

const lowest_face = 11;

test "terrain blocks: the plateaus stand on the map, each face on one feet row" {
    var buf: [max_blocks]art.Sprite = undefined;
    const blocks = terrain_blocks(&overworld, &buf);
    try std.testing.expect(blocks.len > overworld.stamps.len and blocks.len < max_blocks);
    const map_w: f32 = w * tile_px;
    const map_h: f32 = h * tile_px;
    var rows: [max_blocks]f32 = undefined;
    var faces: usize = 0;
    var ramp_rows: usize = 0;
    for (blocks) |b| {
        const k: art.Block = @bitCast(b.cell);
        try std.testing.expect(k.top > 0 and k.w > 0 and k.h > 0);
        try std.testing.expect(k.top <= engine.Renderer.max_lift);
        try std.testing.expect(b.x >= 0 and b.x + @as(f32, @floatFromInt(k.w)) <= map_w);
        const row = b.y + @as(f32, @floatFromInt(k.h));
        try std.testing.expect(row <= map_h);
        if (in_coarse(b)) continue;
        if (k.top < lowest_face) {
            ramp_rows += 1;
            continue;
        }
        rows[faces] = row;
        faces += 1;
    }
    try std.testing.expect(ramp_rows > 0);
    std.mem.sort(f32, rows[0..faces], {}, std.sort.asc(f32));
    var distinct: usize = 1;
    for (1..faces) |i| distinct += @intFromBool(rows[i] != rows[i - 1]);
    try std.testing.expect(distinct <= 4 * overworld.stamps.len);
}

fn in_coarse(b: art.Sprite) bool {
    for (overworld.stamps, 0..) |p, k| {
        if (!overworld.coarse(k)) continue;
        const x0 = tile_pos(p.x);
        const y0 = tile_pos(p.y);
        const inside_x = b.x >= x0 and b.x < x0 + tile_pos(p.stamp.w);
        if (inside_x and b.y >= y0 and b.y < y0 + tile_pos(p.stamp.h)) return true;
    }
    return false;
}

fn stamp_top(s: art.Stamp) u32 {
    var top: u32 = 0;
    const x0 = @as(u32, s.tx) * tile_px;
    const y0 = @as(u32, s.ty) * tile_px;
    for (y0..y0 + @as(u32, s.h) * tile_px) |y| for (x0..x0 + @as(u32, s.w) * tile_px) |x| {
        top = @max(top, art.elevation(@intCast(x), @intCast(y)));
    };
    return top;
}

test "houses: the door is used from the tile below, no prop inside, blocks under the top" {
    const t = std.testing;
    const o = &overworld;
    var buf: [max_blocks]art.Sprite = undefined;
    const blocks = terrain_blocks(o, &buf);
    var placed: usize = 0;
    inline for (comptime std.meta.declarations(art.houses)) |name| {
        const house: art.House = @field(art.houses, name);
        const s = house.stamp;
        for (o.stamps) |p| if (std.meta.eql(p.stamp, s)) {
            placed += 1;
            const door = [2]i32{ p.x + house.door, p.y + s.h - 1 };
            try t.expect(o.is_solid(door[0], door[1]) and !o.is_solid(door[0], door[1] + 1));
            var used = false;
            for (o.thing_pos, o.thing_kind) |pos, k| {
                used = used or (k == .door and pos[0] == tile_pos(door[0]) and
                    pos[1] == tile_pos(door[1]));
            }
            try t.expect(used);
            const x0 = tile_pos(p.x);
            const x1 = tile_pos(p.x + s.w);
            const y0 = tile_pos(p.y);
            const y1 = tile_pos(door[1] + 1);
            for (o.props) |sp| {
                const size: art.Size = @bitCast(sp.size);
                const in_x = sp.x >= x0 and sp.x < x1;
                const inside = in_x and bottom(sp) > y0 and bottom(sp) <= y1;
                try t.expect(size.flat or !inside);
            }
            const top = stamp_top(s);
            var highest: u32 = 0;
            for (blocks) |b| {
                const k: art.Block = @bitCast(b.cell);
                const inside = b.x >= x0 and b.x < x1 and b.y >= y0 and b.y < y1;
                if (inside) highest = @max(highest, k.top);
            }
            try t.expect(top > 3 * tile_px and top <= engine.Renderer.max_lift);
            try t.expect(highest > top / 2 and highest <= top);
        };
    }
    try t.expect(placed > 0);
}

test "house blocks: rise at most a px a row northward, empty rows stay empty, floored" {
    var col = [_]u8{ 0, 90, 90, 60, 40, 40, 0 };
    coarse_profile(&col);
    try std.testing.expectEqualSlices(u8, &.{ 0, 40, 40, 40, 40, 40, 0 }, &col);
    var low = [_]u8{ 0, 9, 21, 22, 0 };
    coarse_profile(&low);
    try std.testing.expectEqualSlices(u8, &.{ 0, 8, 20, 20, 0 }, &low);
}

test "puddle spots lie on free road tiles and fill at different wetness" {
    const t = std.testing;
    const ow = &overworld;
    try t.expect(ow.puddle_pos.len >= 5);
    var lo: f32 = 1;
    var hi: f32 = 0;
    for (ow.puddle_pos, ow.puddle_fill) |p, f| {
        const tx: usize = @intFromFloat(p[0] / tile_px);
        const i = @as(usize, @intFromFloat(p[1] / tile_px)) * w + tx;
        try t.expect(ow.surface[i] == .path and !ow.solid[i]);
        lo = @min(lo, f);
        hi = @max(hi, f);
    }
    try t.expect(lo >= first_fill and hi < 1 and hi - lo > 0.3);
}

test "forest floor: no meadow grass under the south band, the meadow edge row above it" {
    const t = std.testing;
    const floor_top = h - grid.forest_band;
    for (0..h) |y| for (0..w) |x| {
        const c = overworld.cells[y * w + x][0];
        const floor = std.mem.indexOfScalar(u32, &art.ground.floor, c) != null;
        const edge = c == art.ground.floor_edge;
        if (y >= floor_top) try t.expect(c != art.ground.grass and !edge);
        if (y == floor_top - 1) try t.expect(c != art.ground.grass and !floor);
        if (y < floor_top - 1) try t.expect(!floor and !edge);
    };
}
