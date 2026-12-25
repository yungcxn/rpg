//! the painted land: a kind and a step a tile, read from assets/map.png and map_height.png

const std = @import("std");
const world_grid = @import("../world/grid.zig");

const Source = @This();

kind: [world_grid.h][world_grid.w]Kind,
/// how many tiles each stands over the sea
high: [world_grid.h][world_grid.w]u8,
/// how high its ground stands under the tide (layout.Floor), map_floor.png
floor: [world_grid.h][world_grid.w]u8 = @splat(@splat(255)),

pub const Kind = enum(u8) {
    none,
    grass,
    lawn,
    heather,
    moss,
    road,
    sand,
    flat,
    creek,
    ebb,
    stones,
    field,
    petals,
    floor,
    bog,
    bridge,
    sea,
    river,
    pool,
    fall,
    wood_mixed,
    wood_groves,
    wood_river,
    wood_rowan,
    wood_pine,
    wood_shore,
    giant_drowned,
    giant_red,
    giant_sakura,
    trunk,
    tree,
    wall,
    stairs,
    hollow,
    log,
    wood_night,
};

/// each kind's colour in map.png, as agent/workfiles/art/world/compose.py paints it
const colours: std.EnumArray(Kind, u24) = .init(.{
    .none = 0x000000,
    .grass = 0x3ba05a,
    .lawn = 0x8bc848,
    .heather = 0x7a3a78,
    .moss = 0x2c6e54,
    .road = 0xf0c890,
    .sand = 0xffe6b0,
    .flat = 0xeeb090,
    .creek = 0x9cd8e8,
    .ebb = 0xd89878,
    .stones = 0x8a94a8,
    .field = 0xe0a040,
    .petals = 0xffc8d8,
    .floor = 0x1f4a3c,
    .bog = 0x3c6a7a,
    .bridge = 0xc03838,
    .sea = 0x3050a8,
    .river = 0x4a78d0,
    .pool = 0x26304c,
    .fall = 0xd8f4ff,
    .wood_mixed = 0x5a8a20,
    .wood_groves = 0x3a7020,
    .wood_river = 0x70a878,
    .wood_rowan = 0x9a5a30,
    .wood_pine = 0x184a38,
    .wood_shore = 0x58602c,
    .giant_drowned = 0x143028,
    .giant_red = 0x80402c,
    .giant_sakura = 0xd87898,
    .trunk = 0x401820,
    .tree = 0xb8e020,
    .wall = 0x5a6480,
    .stairs = 0xc8d0dc,
    .hollow = 0xa05828,
    .log = 0x6a3420,
    .wood_night = 0x1c3448,
});

/// map_height.png's red a tile of height
const height_unit = 16;

pub const Error = error{ WrongSize, UnknownColour, UnevenHeight };

/// the three pictures' px as rgba, a px a tile
pub fn read(
    self: *Source,
    kinds: []const [4]u8,
    heights: []const [4]u8,
    floors: []const [4]u8,
) Error!void {
    const tiles = world_grid.w * world_grid.h;
    if (kinds.len != tiles or heights.len != tiles or floors.len != tiles) return error.WrongSize;
    for (kinds, heights, floors, 0..) |colour, height, floor, i| {
        const x = i % world_grid.w;
        const y = i / world_grid.w;
        self.kind[y][x] = kind_of(colour) orelse {
            std.debug.print("map.png {d},{d}: {x} is no kind\n", .{ x, y, colour[0..3] });
            return error.UnknownColour;
        };
        if (height[0] % height_unit != 0) return error.UnevenHeight;
        self.high[y][x] = height[0] / height_unit;
        self.floor[y][x] = floor[0];
    }
}

fn kind_of(px: [4]u8) ?Kind {
    const wanted = @as(u24, px[0]) << 16 | @as(u24, px[1]) << 8 | px[2];
    for (std.enums.values(Kind)) |kind| if (colours.get(kind) == wanted) return kind;
    return null;
}

test "every kind has a colour of its own" {
    for (std.enums.values(Kind)) |kind| {
        const rgb = colours.get(kind);
        const px = [4]u8{ @truncate(rgb >> 16), @truncate(rgb >> 8), @truncate(rgb), 255 };
        try std.testing.expectEqual(kind, kind_of(px).?);
    }
    try std.testing.expectEqual(null, kind_of(.{ 1, 2, 3, 255 }));
}
