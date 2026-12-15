//! sheet cells of the ground: grass, water, paths and ways

const std = @import("std");
const engine_sheet_cell = @import("engine:sheet/cell.zig");

pub const grass = engine_sheet_cell.at(1, 0);
pub const floor = [_]u32{
    engine_sheet_cell.at(0, 156),
    engine_sheet_cell.at(1, 156),
    engine_sheet_cell.at(2, 156),
    engine_sheet_cell.at(3, 156),
};
pub const floor_edge = engine_sheet_cell.at(4, 156);
pub const water = engine_sheet_cell.glowing(engine_sheet_cell.shimmering(engine_sheet_cell.anim(
    10,
    1,
    3,
    18,
    true,
)));

pub const path_by_sides = blk: {
    const north = 1;
    const east = 2;
    const south = 4;
    const west = 8;
    var t: [16]u32 = @splat(engine_sheet_cell.at(3, 0));
    t[north | south] = engine_sheet_cell.at(3, 0);
    t[north] = engine_sheet_cell.at(3, 4);
    t[south] = engine_sheet_cell.at(3, 2);
    t[east | west] = engine_sheet_cell.at(3, 1);
    t[east] = engine_sheet_cell.at(3, 5);
    t[west] = engine_sheet_cell.at(3, 3);
    t[west | south] = engine_sheet_cell.at(4, 0);
    t[north | west] = engine_sheet_cell.at(4, 1);
    t[north | east] = engine_sheet_cell.at(4, 2);
    t[east | south] = engine_sheet_cell.at(4, 3);
    t[east | west | north] = engine_sheet_cell.at(3, 1);
    t[east | west | south] = engine_sheet_cell.at(3, 1);
    break :blk t;
};

pub const way = struct {
    pub const Quad = enum(u8) { inside, along_x, along_y, convex, concave };
    pub const tiles = [_]struct { [4]Quad, u32 }{
        .{ .{ .along_x, .along_x, .inside, .inside }, engine_sheet_cell.at(64, 33) },
        .{ .{ .inside, .inside, .along_x, .along_x }, engine_sheet_cell.at(65, 33) },
        .{ .{ .along_y, .inside, .along_y, .inside }, engine_sheet_cell.at(66, 33) },
        .{ .{ .inside, .along_y, .inside, .along_y }, engine_sheet_cell.at(67, 33) },
        .{ .{ .along_x, .convex, .inside, .along_y }, engine_sheet_cell.at(68, 33) },
        .{ .{ .inside, .along_y, .along_x, .convex }, engine_sheet_cell.at(69, 33) },
        .{ .{ .along_y, .inside, .convex, .along_x }, engine_sheet_cell.at(70, 33) },
        .{ .{ .convex, .along_x, .along_y, .inside }, engine_sheet_cell.at(71, 33) },
        .{ .{ .concave, .inside, .inside, .inside }, engine_sheet_cell.at(72, 33) },
        .{ .{ .inside, .concave, .inside, .inside }, engine_sheet_cell.at(73, 33) },
        .{ .{ .inside, .inside, .concave, .inside }, engine_sheet_cell.at(74, 33) },
        .{ .{ .inside, .inside, .inside, .concave }, engine_sheet_cell.at(75, 33) },
    };
    pub const middle_x = [_]u32{
        engine_sheet_cell.at(76, 33),
        engine_sheet_cell.at(77, 33),
        engine_sheet_cell.at(78, 33),
    };
    pub const middle_y = [_]u32{
        engine_sheet_cell.at(79, 33),
        engine_sheet_cell.at(80, 33),
        engine_sheet_cell.at(81, 33),
    };
};

pub const sand = [3][3]u32{
    .{ engine_sheet_cell.at(5, 0), engine_sheet_cell.at(6, 0), engine_sheet_cell.at(7, 0) },
    .{ engine_sheet_cell.at(5, 1), engine_sheet_cell.at(6, 1), engine_sheet_cell.at(7, 1) },
    .{ engine_sheet_cell.at(5, 2), engine_sheet_cell.at(6, 2), engine_sheet_cell.at(7, 2) },
};

pub const pond_water = struct {
    pub const tx = 10;
    pub const ty_first = 1;
    pub const ty_last = 4;
};

pub const decor = struct {
    pub const tall_grass = engine_sheet_cell.swaying(engine_sheet_cell.at(0, 46));
    pub const sprout = engine_sheet_cell.swaying(engine_sheet_cell.at(1, 46));
    pub const flowers = [_]u32{
        engine_sheet_cell.swaying(engine_sheet_cell.at(2, 46)),
        engine_sheet_cell.swaying(engine_sheet_cell.at(3, 46)),
        engine_sheet_cell.swaying(engine_sheet_cell.at(4, 46)),
    };
};

pub const props = struct {
    pub const tree = engine_sheet_cell.swaying(engine_sheet_cell.at(4, 11));
    pub const forest = engine_sheet_cell.swaying(engine_sheet_cell.at(6, 11));
    pub const sunflower = engine_sheet_cell.swaying(
        engine_sheet_cell.glowing(engine_sheet_cell.anim(0, 11, 3, 30, false)),
    );
};

pub const flora = struct {
    pub const Ramp = enum { autumn, gold, blossom, dark };
    pub const trees = std.enums.EnumArray(Ramp, u32).init(.{
        .autumn = engine_sheet_cell.swaying(engine_sheet_cell.at(40, 54)),
        .gold = engine_sheet_cell.swaying(engine_sheet_cell.at(42, 54)),
        .blossom = engine_sheet_cell.swaying(engine_sheet_cell.at(44, 54)),
        .dark = engine_sheet_cell.swaying(engine_sheet_cell.at(46, 54)),
    });
    pub const short = engine_sheet_cell.swaying(engine_sheet_cell.at(48, 54));
    pub const short_gold = engine_sheet_cell.swaying(engine_sheet_cell.at(50, 54));
    pub const tall = engine_sheet_cell.swaying(engine_sheet_cell.at(52, 54));
    pub const broad = engine_sheet_cell.swaying(engine_sheet_cell.at(54, 54));
    pub const pine = engine_sheet_cell.swaying(engine_sheet_cell.at(92, 16));
    pub const birch = engine_sheet_cell.swaying(engine_sheet_cell.at(94, 16));
    pub const willow = engine_sheet_cell.swaying(engine_sheet_cell.at(96, 16));
    pub const pine_pair = engine_sheet_cell.swaying(engine_sheet_cell.at(0, 144));
    pub const pine_three = engine_sheet_cell.swaying(engine_sheet_cell.at(4, 144));
    pub const birch_pair = engine_sheet_cell.swaying(engine_sheet_cell.at(9, 144));
    pub const pine_birch = engine_sheet_cell.swaying(engine_sheet_cell.at(16, 144));
    pub const forest_trees = [_]u32{
        pine, birch, willow, pine_pair, pine_three, birch_pair, pine_birch,
    };
    pub const stump = engine_sheet_cell.at(99, 16);
    pub const log = engine_sheet_cell.at(100, 16);
    pub const brambles = [_]u32{
        engine_sheet_cell.at(3, 11),
        engine_sheet_cell.at(3, 12),
        engine_sheet_cell.at(3, 13),
        engine_sheet_cell.at(3, 14),
    };

    pub const Mix = enum { meadow, poppy, buttercup, lavender };
    pub const patch_w = [4]u8{ 4, 4, 3, 2 };
    pub fn patch(mix: Mix, index: usize) u32 {
        const first_tile = [4][2]u8{ .{ 35, 46 }, .{ 48, 46 }, .{ 61, 46 }, .{ 35, 48 } };
        const x_offset = [4]u8{ 0, 4, 8, 11 };
        const base = first_tile[@backingInt(mix)];
        return engine_sheet_cell.swaying(engine_sheet_cell.at(base[0] + x_offset[index], base[1]));
    }

    pub const Plant = enum(u8) { none, wheat, reeds, foxglove };
    pub const Tall = struct { stand: []const u32, parted: u32, lean: u32, front: [2]u32 };
    pub const tall_plants = std.enums.EnumArray(Plant, Tall).init(.{
        .none = undefined,
        .wheat = plant(48, 3, 35),
        .reeds = plant(53, 2, 37),
        .foxglove = plant(57, 2, 39),
    });
    fn plant(comptime tx: u8, comptime n: u8, comptime front_tx: u8) Tall {
        const stand = comptime blk: {
            var cells: [n]u32 = undefined;
            for (&cells, 0..) |*cell, i| cell.* =
                engine_sheet_cell.swaying(engine_sheet_cell.at(tx + i, 48));
            break :blk cells;
        };
        return .{
            .stand = &stand,
            .parted = engine_sheet_cell.swaying(engine_sheet_cell.at(tx + n, 48)),
            .lean = engine_sheet_cell.swaying(engine_sheet_cell.at(tx + n + 1, 48)),
            .front = .{
                engine_sheet_cell.swaying(engine_sheet_cell.at(front_tx, 50)),
                engine_sheet_cell.swaying(engine_sheet_cell.at(front_tx + 1, 50)),
            },
        };
    }
    pub const tall_rect = [4]u8{ 48, 48, 60, 48 };
};

pub const blooms = struct {
    pub const Kind = enum(u8) {
        marguerite,
        coneflower,
        poppy,
        allium,
        hollyhock,
        foxglove,
        lupin,
        iris,
    };
    pub fn of(k: Kind) u32 {
        return engine_sheet_cell.swaying(engine_sheet_cell.anim(
            20 + 3 * @backingInt(k),
            58,
            3,
            30,
            false,
        ));
    }
};
