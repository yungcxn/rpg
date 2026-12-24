//! the grounds of the land: their fill tiles, and what the build makes of each part of an edge tile

const std = @import("std");
const palette = @import("palette");
const shader_hash = @import("engine:shader/hash.zig");
const Piece = @import("Piece.zig");
const land_drawn = @import("drawn.zig");

pub const Ground = enum {
    grass,
    moss,
    lawn,
    shade,
    heather,
    road,
    beach,
    flat,
    pool,
    heaps,
    heaps_deep,
};

/// the grounds high land ends with
pub const High = enum {
    lawn,
    heather,
    grass,
    shade,

    /// the one fill its edge pieces show
    pub fn fill(high: High) Piece.Paint {
        const ground: Ground = switch (high) {
            .lawn => .lawn,
            .heather => .heather,
            .grass => .grass,
            .shade => .shade,
        };
        return looks.get(ground).fills[0];
    }
};

/// what becomes of an edge tile's parts, each drawn in a colour of its own (`part`): its fill and
/// the second px from the border show the ground, the rest is said here; null: the ground too
pub const Edge = struct {
    border: ?palette.Color = null,
    outside: palette.Color = .clear,
    blade_foot: palette.Color = .clear,
    blade: palette.Color = .clear,

    pub const part = struct {
        pub const fill: palette.Color = .orange;
        pub const second: palette.Color = .sand;
        pub const border: palette.Color = .rust;
        pub const outside: palette.Color = .green;
        pub const blade_foot: palette.Color = .navy;
        pub const blade: palette.Color = .blue;
    };

    fn blades(color: palette.Color) Edge {
        return .{ .blade_foot = color, .blade = color };
    }
};

/// a tile shows one of `fills`, `rare_percent` of the tiles one of `rare`, either way round
pub const Look = struct {
    fills: []const Piece.Paint,
    rare: []const Piece.Paint = &.{},
    rare_percent: u8 = 0,
    edge: Edge,

    /// how many tiles the ground takes on the page: its edges, then the fills and the rare ones,
    /// each list followed by its mirrored twins (a map cell has no flip)
    pub fn tiles(look: Look) u8 {
        return @intCast(edges.len + 2 * (look.fills.len + look.rare.len));
    }
};

pub const looks: std.EnumArray(Ground, Look) = .init(.{
    .grass = .{
        .fills = paints(.{land_drawn.land.green}),
        .rare = paints(.{land_drawn.land.green_b}),
        .rare_percent = 25,
        .edge = .blades(.green),
    },
    .moss = .{
        .fills = paints(.{land_drawn.land.green}),
        .rare = scattered(land_drawn.land.green_a),
        .rare_percent = 35,
        .edge = .blades(.green),
    },
    .lawn = .{ .fills = paints(.{land_drawn.land.lime}), .edge = .blades(.lime) },
    .shade = .{
        .fills = paints(.{land_drawn.land.navy}),
        .rare = paints(.{land_drawn.land.navy_a}),
        .rare_percent = 40,
        .edge = .blades(.navy),
    },
    .heather = .{
        .fills = paints(.{land_drawn.land.heath}),
        .rare = paints(.{land_drawn.land.heath_a}),
        .rare_percent = 50,
        .edge = .blades(.purple),
    },
    .road = .{
        .fills = paints(.{
            land_drawn.land.beach, land_drawn.land.beach_a, land_drawn.land.beach,
        }),
        .rare = paints(.{ land_drawn.land.mid0, land_drawn.land.mid2 }),
        .rare_percent = 10,
        .edge = .{ .border = .rust, .outside = .green, .blade_foot = .green, .blade = .green },
    },
    .beach = .{
        .fills = paints(.{land_drawn.land.beach}),
        .rare = paints(.{land_drawn.land.beach_a}),
        .rare_percent = 50,
        .edge = .{ .border = .orange },
    },
    .flat = .{
        .fills = paints(.{land_drawn.land.wet}),
        .rare = paints(.{ land_drawn.land.wet_a, land_drawn.land.wet_b }),
        .rare_percent = 45,
        .edge = .{ .border = .orange },
    },
    .pool = .{
        .fills = paints(.{land_drawn.land.water}),
        .rare = paints(.{land_drawn.land.water_b}),
        .rare_percent = 50,
        .edge = .{ .border = .snow, .outside = .orange, .blade_foot = .orange },
    },
    .heaps = .{
        .fills = paints(.{land_drawn.land.heap}),
        .rare = paints(.{ land_drawn.land.heap_b, land_drawn.land.heap_c }),
        .rare_percent = 70,
        .edge = .{ .outside = .purple, .blade_foot = .purple },
    },
    .heaps_deep = .{
        .fills = paints(.{land_drawn.land.heap_a}),
        .rare = paints(.{land_drawn.land.heap_d}),
        .rare_percent = 50,
        .edge = .{},
    },
});

// a tile's mark in other places of it: in the middle of each it would show the map's grid
fn scattered(comptime of: Piece) []const Piece.Paint {
    return &.{
        .{ .of = of, .swaps = &.{}, .moved = .{ 3, 2 } },
        .{ .of = of, .swaps = &.{}, .moved = .{ 13, 14 } },
        .{ .of = of, .swaps = &.{}, .moved = .{ 12, 3 } },
        .{ .of = of, .swaps = &.{}, .moved = .{ 1, 15 } },
    };
}

fn paints(comptime list: anytype) []const Piece.Paint {
    var out: [list.len]Piece.Paint = undefined;
    for (&out, list) |*paint, of| {
        paint.* = if (@TypeOf(of) == Piece) .{ .of = of, .swaps = &.{} } else of;
    }
    const all = out;
    return &all;
}

const Shape = struct {
    corners: u4,
    second: bool = false,
    of: Piece,

    /// which of `fills` fill tiles lies under it
    pub fn fill(shape: Shape, fills: usize) usize {
        return (@as(usize, shape.corners) + @intFromBool(shape.second)) % fills;
    }
};

/// the edge tiles in their order in a ground's run: by the corners the ground holds (north west 1,
/// north east 2, south west 4, south east 8), then the second drawing of the two straight ones
pub const edges = [_]Shape{
    .{ .corners = 1, .of = land_drawn.land.edge1 },
    .{ .corners = 2, .of = land_drawn.land.edge2 },
    .{ .corners = 3, .of = land_drawn.land.edge3 },
    .{ .corners = 4, .of = land_drawn.land.edge4 },
    .{ .corners = 5, .of = land_drawn.land.edge5 },
    .{ .corners = 6, .of = land_drawn.land.edge6 },
    .{ .corners = 7, .of = land_drawn.land.edge7 },
    .{ .corners = 8, .of = land_drawn.land.edge8 },
    .{ .corners = 9, .of = land_drawn.land.edge9 },
    .{ .corners = 10, .of = land_drawn.land.edge10 },
    .{ .corners = 11, .of = land_drawn.land.edge11 },
    .{ .corners = 12, .of = land_drawn.land.edge12 },
    .{ .corners = 13, .of = land_drawn.land.edge13 },
    .{ .corners = 14, .of = land_drawn.land.edge14 },
    .{ .corners = 3, .second = true, .of = land_drawn.land.edge3b },
    .{ .corners = 12, .second = true, .of = land_drawn.land.edge12b },
};

const north: u4 = 1 | 2;
const south: u4 = 4 | 8;
const whole: u4 = north | south;

/// which tile of the ground's run lies at map tile x, y, by the corners the ground holds there;
/// null: none
pub fn run_tile(ground: Ground, x: u32, y: u32, corners: u4) ?u8 {
    if (corners == 0) return null;
    if (corners == whole) return fill_tile(looks.get(ground), x, y);
    const second = (x + y) % 2 == 1;
    if (second and corners == north) return edges.len - 2;
    if (second and corners == south) return edges.len - 1;
    return @as(u8, corners) - 1;
}

fn fill_tile(look: Look, x: u32, y: u32) u8 {
    const hash = shader_hash.scramble(x ^ y << 16);
    const rare = (hash & 0xffff) * 100 >> 16 < look.rare_percent;
    const first = edges.len + if (rare) 2 * look.fills.len else 0;
    const either_way = 2 * if (rare) look.rare.len else look.fills.len;
    return @intCast(first + (hash >> 16) % either_way);
}

test "every corner mask finds its edge drawing, the straight ones a second on every other tile" {
    const t = std.testing;
    for (edges, 0..) |shape, i| {
        const x: u32 = @intFromBool(shape.second);
        try t.expectEqual(i, run_tile(.road, x, 0, shape.corners).?);
    }
    try t.expectEqual(null, run_tile(.road, 3, 4, 0));
}

test "fills: the rare share as said, every fill both ways round, inside the ground's run" {
    const t = std.testing;
    const side = 100;
    for (std.enums.values(Ground)) |ground| {
        const look = looks.get(ground);
        var seen: [64]usize = @splat(0);
        for (0..side) |y| for (0..side) |x| {
            seen[run_tile(ground, @intCast(x), @intCast(y), whole).?] += 1;
        };
        for (seen[edges.len..look.tiles()]) |count| try t.expect(count > 0);
        for (seen[look.tiles()..]) |count| try t.expectEqual(0, count);
        var rare: usize = 0;
        for (seen[edges.len + 2 * look.fills.len ..]) |count| rare += count;
        const percent = @as(f32, @floatFromInt(rare)) * 100 / (side * side);
        try t.expectApproxEqAbs(@as(f32, @floatFromInt(look.rare_percent)), percent, 2);
    }
}
