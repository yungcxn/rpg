//! the japanese bridges' gardens: stone lanterns, cherry trees, irises, lily pads, where koi swim

const std = @import("std");
const Site = @import("Site.zig");
const land_pack = @import("../../art/land/pack.zig");
const art_ground = @import("../../art/ground.zig");
const cell = @import("engine:sheet/cell.zig");
const bridge = @import("../../art/land/drawn.zig").bridge;

const tile = Site.tile;

/// koi round a middle, px: `wide` to each side, less up and down
pub const Koi = struct {
    x: i32,
    y: i32,
    wide: i32,
    count: u8,

    /// parts of `wide`: seen from above and aslant
    pub const flat = 0.4;
};

const Garden = struct {
    // px: what the rest lies off
    at: [2]i32,
    lanterns: []const [2]i32 = &.{},
    cherries: []const [2]i32 = &.{},
    irises: []const [2]i32 = &.{},
    pads: []const [2]i32 = &.{},
    koi: []const Koi = &.{},
};

const gardens = [_]Garden{
    // the moon bridge: a lantern at each end, by the rail away from the viewer
    .{ .at = middle_of(0), .lanterns = &.{ .{ -126, -46 }, .{ 126, -46 } } },
    // the crooked planks below the brook
    .{
        .at = middle_of(2),
        .irises = &.{ .{ -112, 36 }, .{ -103, 39 }, .{ -46, 62 }, .{ -38, 65 }, .{ -30, 61 } },
        .pads = &.{ .{ -80, 40 }, .{ -66, 48 }, .{ -8, 44 }, .{ 40, -46 }, .{ 54, -40 } },
        .koi = &.{.{ .x = -90, .y = 78, .wide = 30, .count = 2 }},
    },
    // the crooked planks at the black pond
    .{
        .at = middle_of(3),
        .irises = &.{
            .{ -62, -6 }, .{ -54, -3 }, .{ 62, 14 }, .{ 70, 17 }, .{ 78, 13 }, .{ 60, -56 },
        },
        .pads = &.{ .{ -84, 22 }, .{ -70, 30 }, .{ 84, -26 }, .{ 98, -20 }, .{ -40, 54 } },
        .koi = &.{.{ .x = 100, .y = -4, .wide = 26, .count = 2 }},
    },
    // the red bow in the wood's glade
    .{ .at = middle_of(4), .cherries = &.{ .{ -128, -46 }, .{ 128, -54 }, .{ -136, 116 } } },
    // the red bow between the two ponds
    .{
        .at = middle_of(5),
        .cherries = &.{ .{ -120, -58 }, .{ 136, -50 }, .{ 124, 104 } },
        .irises = &.{
            .{ -92, 156 }, .{ -84, 159 }, .{ -76, 155 }, .{ 88, 150 }, .{ 96, 153 },
            .{ 84, -152 }, .{ 92, -149 },
        },
        .pads = &.{
            .{ -44, 142 },  .{ -30, 150 }, .{ 48, 172 }, .{ 62, 166 }, .{ -60, -150 },
            .{ -46, -142 },
        },
        .koi = &.{
            .{ .x = 4, .y = 172, .wide = 40, .count = 3 },
            .{ .x = 10, .y = -170, .wide = 36, .count = 2 },
        },
    },
};

fn middle_of(comptime which: usize) [2]i32 {
    const box = land_pack.span.all[which].box;
    return .{ box.x * tile + box.w * tile / 2, box.y * tile + box.h * tile / 2 };
}

const lantern_foot: Site.Rect = .{ .x = -6, .y = -8, .w = 12, .h = 8 };
// over its foot
const flame_up = 20;
const trunk: Site.Rect = .{ .x = -8, .y = -16, .w = 16, .h = 16 };
const tree_wide = 2;
const tree_high = 4;

pub const Out = struct { koi: []const Koi, flames: []const [2]f32 };

pub fn lay_all(site: *Site) Site.Error!Out {
    var koi: std.ArrayList(Koi) = .empty;
    var flames: std.ArrayList([2]f32) = .empty;
    for (gardens) |garden| {
        for (garden.lanterns) |off| {
            const at = try site.found("a lantern", from(garden, off), &.{lantern_foot}, .land, 2);
            try site.claim("a lantern", Site.from(at, lantern_foot), .land, .low);
            try site.stand(at.y, Site.on_foot(land_pack.of(bridge.lantern), at.x, at.y));
            try flames.append(site.gpa, .{ @floatFromInt(at.x), @floatFromInt(at.y - flame_up) });
        }
        for (garden.cherries) |off| {
            const at = try site.found("a cherry tree", from(garden, off), &.{trunk}, .land, 3);
            try site.claim("a cherry tree", Site.from(at, trunk), .land, .hides);
            try site.stand(at.y, cell.sprite(
                @floatFromInt(at.x - tree_wide * tile / 2),
                @floatFromInt(at.y - tree_high * tile),
                art_ground.flora.trees.get(.blossom),
                tree_wide,
                tree_high,
            ));
        }
        for (garden.irises) |off| {
            const at = from(garden, off);
            try on_water(site, "an iris", at);
            try site.stand(at.y, Site.on_foot(land_pack.of(bridge.iris), at.x, at.y));
        }
        for (garden.pads) |off| {
            const at = from(garden, off);
            for ([_]i32{ -6, 6 }) |side| {
                try on_water(site, "a lily pad", .{ .x = at.x + side, .y = at.y });
            }
            try site.lie(Site.piece(land_pack.of(bridge.pad), at.x - tile / 2, at.y - tile / 2));
        }
        for (garden.koi) |round| {
            const middle = from(garden, .{ round.x, round.y });
            for ([_]i32{ -1, 1 }) |side| {
                const reach = side * (round.wide + tile / 2);
                try on_water(site, "a koi", .{ .x = middle.x + reach, .y = middle.y });
                const down = side * (@divTrunc(round.wide * 2, 5) + tile / 2);
                try on_water(site, "a koi", .{ .x = middle.x, .y = middle.y + down });
            }
            var placed = round;
            placed.x = middle.x;
            placed.y = middle.y;
            try koi.append(site.gpa, placed);
        }
    }
    return .{ .koi = koi.items, .flames = flames.items };
}

fn from(garden: Garden, off: [2]i32) Site.Point {
    return .{ .x = garden.at[0] + off[0], .y = garden.at[1] + off[1] };
}

fn on_water(site: *const Site, name: []const u8, at: Site.Point) Site.Error!void {
    const col = @divFloor(at.x, tile);
    const row = @divFloor(at.y - 1, tile);
    if (site.land.source.kind[@intCast(row)][@intCast(col)] == .river) return;
    std.debug.print("{s} lies on no water at tile {d},{d}\n", .{ name, col, row });
    return error.BadGround;
}
