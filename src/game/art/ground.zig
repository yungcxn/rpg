//! sheet cells of the ground: grass, water, paths and ways

const std = @import("std");

const cell_file = @import("cell.zig");

const cell = cell_file.cell;
const glowing = cell_file.glowing;
const swaying = cell_file.swaying;
const shimmering = cell_file.shimmering;
const anim = cell_file.anim;

pub const ground = struct {
    pub const grass = cell(1, 0);
    pub const floor = [_]u32{ cell(0, 156), cell(1, 156), cell(2, 156), cell(3, 156) };
    pub const floor_edge = cell(4, 156);
    pub const water = glowing(shimmering(anim(10, 1, 3, 18, true)));
};

pub const path_by_sides = blk: {
    const north = 1;
    const east = 2;
    const south = 4;
    const west = 8;
    var t: [16]u32 = @splat(cell(3, 0));
    t[north | south] = cell(3, 0);
    t[north] = cell(3, 4);
    t[south] = cell(3, 2);
    t[east | west] = cell(3, 1);
    t[east] = cell(3, 5);
    t[west] = cell(3, 3);
    t[west | south] = cell(4, 0);
    t[north | west] = cell(4, 1);
    t[north | east] = cell(4, 2);
    t[east | south] = cell(4, 3);
    t[east | west | north] = cell(3, 1);
    t[east | west | south] = cell(3, 1);
    break :blk t;
};

pub const way = struct {
    pub const Quad = enum(u8) { inside, along_x, along_y, convex, concave };
    pub const tiles = [_]struct { [4]Quad, u32 }{
        .{ .{ .along_x, .along_x, .inside, .inside }, cell(64, 33) },
        .{ .{ .inside, .inside, .along_x, .along_x }, cell(65, 33) },
        .{ .{ .along_y, .inside, .along_y, .inside }, cell(66, 33) },
        .{ .{ .inside, .along_y, .inside, .along_y }, cell(67, 33) },
        .{ .{ .along_x, .convex, .inside, .along_y }, cell(68, 33) },
        .{ .{ .inside, .along_y, .along_x, .convex }, cell(69, 33) },
        .{ .{ .along_y, .inside, .convex, .along_x }, cell(70, 33) },
        .{ .{ .convex, .along_x, .along_y, .inside }, cell(71, 33) },
        .{ .{ .concave, .inside, .inside, .inside }, cell(72, 33) },
        .{ .{ .inside, .concave, .inside, .inside }, cell(73, 33) },
        .{ .{ .inside, .inside, .concave, .inside }, cell(74, 33) },
        .{ .{ .inside, .inside, .inside, .concave }, cell(75, 33) },
    };
    pub const middle_x = [_]u32{ cell(76, 33), cell(77, 33), cell(78, 33) };
    pub const middle_y = [_]u32{ cell(79, 33), cell(80, 33), cell(81, 33) };
};

pub const sand = [3][3]u32{
    .{ cell(5, 0), cell(6, 0), cell(7, 0) },
    .{ cell(5, 1), cell(6, 1), cell(7, 1) },
    .{ cell(5, 2), cell(6, 2), cell(7, 2) },
};

pub const Stamp = struct { tx: u8, ty: u8, w: u8, h: u8 };
pub const stamps = struct {
    pub const pond: Stamp = .{ .tx = 9, .ty = 0, .w = 3, .h = 6 };
    pub const puddle: Stamp = .{ .tx = 0, .ty = 57, .w = 4, .h = 2 };
    pub const ring: Stamp = .{ .tx = 13, .ty = 0, .w = 3, .h = 3 };
    pub const gorge: Stamp = .{ .tx = 21, .ty = 0, .w = 3, .h = 4 };
    pub const plateau_ramps: Stamp = .{ .tx = 46, .ty = 65, .w = 11, .h = 9 };
    pub const plateau_1: Stamp = .{ .tx = 59, .ty = 65, .w = 9, .h = 8 };
    pub const plateau_2: Stamp = .{ .tx = 68, .ty = 65, .w = 9, .h = 9 };
    pub const plateau_3: Stamp = .{ .tx = 77, .ty = 65, .w = 9, .h = 10 };
    pub const plateau_4: Stamp = .{ .tx = 86, .ty = 65, .w = 9, .h = 11 };
    pub const plateau_5: Stamp = .{ .tx = 95, .ty = 65, .w = 9, .h = 11 };
};
pub const pond_water = struct {
    pub const tx = 10;
    pub const ty_first = 1;
    pub const ty_last = 4;
};

pub const decor = struct {
    pub const tall_grass = swaying(cell(0, 46));
    pub const sprout = swaying(cell(1, 46));
    pub const flowers = [_]u32{ swaying(cell(2, 46)), swaying(cell(3, 46)), swaying(cell(4, 46)) };
};

pub const props = struct {
    pub const tree = swaying(cell(4, 11));
    pub const forest = swaying(cell(6, 11));
    pub const sunflower = swaying(glowing(anim(0, 11, 3, 30, false)));
};

pub const flora = struct {
    pub const Ramp = enum { autumn, gold, blossom, dark };
    pub const trees = std.enums.EnumArray(Ramp, u32).init(.{
        .autumn = swaying(cell(40, 54)),
        .gold = swaying(cell(42, 54)),
        .blossom = swaying(cell(44, 54)),
        .dark = swaying(cell(46, 54)),
    });
    pub const short = swaying(cell(48, 54));
    pub const short_gold = swaying(cell(50, 54));
    pub const tall = swaying(cell(52, 54));
    pub const broad = swaying(cell(54, 54));
    pub const pine = swaying(cell(92, 16));
    pub const birch = swaying(cell(94, 16));
    pub const willow = swaying(cell(96, 16));
    pub const pine_pair = swaying(cell(0, 144));
    pub const pine_three = swaying(cell(4, 144));
    pub const birch_pair = swaying(cell(9, 144));
    pub const pine_birch = swaying(cell(16, 144));
    pub const forest_trees = [_]u32{
        pine, birch, willow, pine_pair, pine_three, birch_pair, pine_birch,
    };
    pub const stump = cell(99, 16);
    pub const log = cell(100, 16);
    pub const brambles = [_]u32{ cell(3, 11), cell(3, 12), cell(3, 13), cell(3, 14) };

    pub const Mix = enum { meadow, poppy, buttercup, lavender };
    pub const patch_w = [4]u8{ 4, 4, 3, 2 };
    pub fn patch(mix: Mix, index: usize) u32 {
        const first_tile = [4][2]u8{ .{ 35, 46 }, .{ 48, 46 }, .{ 61, 46 }, .{ 35, 48 } };
        const x_offset = [4]u8{ 0, 4, 8, 11 };
        const base = first_tile[@backingInt(mix)];
        return swaying(cell(base[0] + x_offset[index], base[1]));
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
            var s: [n]u32 = undefined;
            for (&s, 0..) |*c, i| c.* = swaying(cell(tx + i, 48));
            break :blk s;
        };
        return .{
            .stand = &stand,
            .parted = swaying(cell(tx + n, 48)),
            .lean = swaying(cell(tx + n + 1, 48)),
            .front = .{ swaying(cell(front_tx, 50)), swaying(cell(front_tx + 1, 50)) },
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
        return swaying(anim(20 + 3 * @backingInt(k), 58, 3, 30, false));
    }
};
