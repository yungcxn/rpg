//! the overworld's map: every stamp, road, field, house and interactable placed, then baked

const std = @import("std");
const types = @import("types.zig");
const Builder = @import("Builder.zig");
const roads = @import("roads.zig");
const fields = @import("fields.zig");
const bake = @import("bake.zig");
const art_ground = @import("../art/ground.zig");
const art_props = @import("../art/props.zig");
const art_base_stamps = @import("../art/base/stamps.zig");

pub fn build(gpa: std.mem.Allocator) !types.Overworld {
    var builder: Builder = .{};

    fields.forest(&builder);

    roads.way(&builder, 0, 30, 9, 32);
    roads.way(&builder, 10, 30, 24, 33);
    roads.way(&builder, 25, 31, 47, 33);
    roads.way(&builder, 48, 30, 72, 33);
    roads.way(&builder, 69, 20, 72, 29);
    roads.way(&builder, 70, 0, 72, 19);
    roads.way(&builder, 30, 34, 31, 53);
    roads.way(&builder, 32, 52, 50, 53);
    builder.area(12, 8, 20, 14, .sand);

    builder.stamp(art_base_stamps.pond, 50, 12);
    builder.stamp(art_base_stamps.ring, 58, 42);
    builder.stamp(art_base_stamps.gorge, 63, 42);
    builder.stamp(art_base_stamps.plateau_ramps, 6, 40);
    builder.stamp(art_base_stamps.plateau_1, 38, 38);
    builder.stamp(art_base_stamps.plateau_2, 54, 50);
    builder.stamp(art_base_stamps.plateau_3, 78, 6);
    builder.stamp(art_base_stamps.plateau_4, 37, 4);
    builder.stamp(art_base_stamps.plateau_5, 80, 44);

    for ([_][2]i32{
        .{ 31, 5 }, .{ 44, 22 }, .{ 36, 46 }, .{ 86, 34 }, .{ 66, 22 }, .{ 26, 36 },
    }) |t| builder.tree(t[0], t[1]);

    fields.ramp_tree(&builder, 22, 20, .blossom);
    fields.ramp_tree(&builder, 62, 6, .dark);
    fields.ramp_tree(&builder, 89, 28, .gold);
    fields.ramp_tree(&builder, 74, 54, .autumn);
    fields.rooted(&builder, 58, 23, art_ground.flora.tall, 2, 5);
    fields.rooted(&builder, 14, 25, art_ground.flora.short, 2, 3);
    fields.rooted(&builder, 19, 53, art_ground.flora.broad, 3, 5);
    fields.rooted(&builder, 6, 16, art_ground.flora.broad, 3, 5);
    fields.rooted(&builder, 46, 11, art_ground.flora.willow, 3, 4);
    builder.tree(9, 19);
    fields.ramp_tree(&builder, 4, 22, .dark);
    fields.rooted(&builder, 10, 24, art_ground.flora.short_gold, 2, 3);
    fields.ramp_tree(&builder, 88, 13, .dark);
    builder.tree(80, 15);
    fields.rooted(&builder, 86, 30, art_ground.flora.short_gold, 2, 3);
    fields.flower_field(&builder, 32, 34, 39, 37, .meadow);
    fields.flower_field(&builder, 54, 7, 60, 10, .meadow);
    fields.flower_field(&builder, 38, 54, 47, 57, .meadow);
    fields.flower_field(&builder, 72, 38, 79, 41, .poppy);
    fields.flower_field(&builder, 37, 14, 42, 19, .buttercup);
    fields.flower_field(&builder, 24, 20, 28, 21, .lavender);
    fields.tall_field(&builder, 73, 24, 80, 29, .wheat);
    for ([_][2]i32{
        .{ 49, 12 }, .{ 49, 13 }, .{ 49, 14 }, .{ 49, 16 }, .{ 49, 17 }, .{ 50, 18 },
        .{ 51, 18 }, .{ 52, 18 }, .{ 53, 13 }, .{ 53, 14 },
    }) |t| fields.tall_plant(&builder, t[0], t[1], .reeds);
    for ([_][2]i32{
        .{ 44, 4 },  .{ 45, 5 },  .{ 47, 4 },  .{ 4, 28 }, .{ 5, 29 }, .{ 4, 33 },
        .{ 90, 26 }, .{ 91, 27 }, .{ 90, 29 },
    }) |t| fields.tall_plant(&builder, t[0], t[1], .foxglove);

    for ([_][2]i32{
        .{ 36, 26 }, .{ 37, 27 }, .{ 38, 26 }, .{ 56, 34 }, .{ 57, 35 }, .{ 63, 20 },
        .{ 64, 20 }, .{ 68, 20 }, .{ 18, 34 }, .{ 19, 35 }, .{ 48, 56 }, .{ 49, 57 },
    }) |f| builder.flower(f[0], f[1], art_ground.props.sunflower);

    for ([_]struct { i32, i32, art_ground.blooms.Kind }{
        .{ 40, 34, .hollyhock },  .{ 41, 35, .foxglove },   .{ 40, 36, .hollyhock },
        .{ 55, 5, .lupin },       .{ 56, 6, .lupin },       .{ 54, 6, .allium },
        .{ 54, 11, .iris },       .{ 55, 12, .iris },       .{ 36, 54, .allium },
        .{ 37, 55, .allium },     .{ 36, 56, .marguerite }, .{ 80, 38, .poppy },
        .{ 81, 39, .poppy },      .{ 80, 40, .poppy },      .{ 43, 16, .marguerite },
        .{ 44, 17, .marguerite }, .{ 43, 18, .coneflower }, .{ 23, 18, .hollyhock },
        .{ 27, 18, .hollyhock },  .{ 31, 19, .coneflower }, .{ 32, 20, .coneflower },
        .{ 79, 21, .marguerite }, .{ 80, 22, .coneflower },
    }) |f| builder.flower(f[0], f[1], art_ground.blooms.of(f[2]));

    const princess = [2]i32{ 46, 28 };
    builder.require_free(princess[0], princess[1] + 1);
    builder.set_low(princess[0], princess[1] + 1);

    for ([_]i32{ 16, 29, 52, 64 }) |x| builder.lamp_at(x, 34);
    builder.low_interactable(43, 34, .{ .sign = .east_road });
    builder.vending(58, 34);
    builder.pole_with_cable(61, 27);
    builder.low_interactable(60, 29, .{ .sign = .live_cable });
    builder.car(24, 26);
    builder.low_interactable(15, 22, .{ .chest = 3 });
    builder.thorns(14, 22);
    builder.thorns(16, 22);
    builder.thorns(14, 23);
    builder.thorns(16, 23);
    builder.low_interactable(15, 24, .{ .sign = .thorns });
    builder.mushrooms(37, 13);
    builder.mushrooms(21, 24);
    builder.mushrooms(60, 23);
    builder.mushrooms(55, 19);

    builder.house(art_props.houses.b, 25, 17, .locked_door);
    builder.house(art_props.houses.c, 85, 24, .locked_door);
    builder.house(art_props.houses.a, 33, 16, .locked_door);
    builder.house(art_props.houses.barn, 66, 19, .locked_door);
    builder.fence(20, 22, 18);
    builder.fence(28, 30, 18);
    builder.object(21, 16, .pot);
    builder.object(29, 17, .pot);
    builder.object(30, 17, .pot);
    builder.used_2x2(19, 19, art_props.objects.well, .{ .well = .well });
    const bushes = [_][2]i32{
        .{ 12, 26 }, .{ 13, 26 }, .{ 12, 27 }, .{ 20, 29 }, .{ 33, 26 }, .{ 48, 26 },
    };
    for (bushes) |p| builder.object(p[0], p[1], .bush);
    const rocks = [_][2]i32{ .{ 27, 28 }, .{ 22, 28 }, .{ 56, 22 }, .{ 63, 34 } };
    for (rocks) |p| builder.object(p[0], p[1], .rock);
    builder.ledge_row(60, 66, 36);
    builder.puddle(33, 18);
    builder.bridge(50, 15);
    builder.used_2x2(74, 20, art_props.objects.dish, .{ .dish = .dish });

    builder.dummy(44, 28);
    for ([_][2]i32{ .{ 20, 24 }, .{ 26, 35 }, .{ 18, 28 }, .{ 29, 24 } }) |r| {
        builder.mob(.grazer, r[0], r[1]);
    }
    for ([_][2]i32{ .{ 24, 28 }, .{ 56, 13 }, .{ 56, 17 } }) |r| builder.mob(.crab, r[0], r[1]);
    builder.mob(.collie, 22, 25);
    builder.mob(.banger, 86, 30);
    builder.mob(.tripod, 51, 52);
    builder.mob(.pigeonhole, 25, 19);
    for ([_][2]i32{ .{ 79, 27 }, .{ 26, 8 } }) |r| builder.mob(.kite, r[0], r[1]);

    builder.pickup(37, 30, .lantern);
    builder.heart_piece(43, 29);
    builder.pickup(36, 47, .apple);
    builder.pickup(39, 49, .apple);
    // the held consumables: bait at the grazers' meadow edge, the slow heal near the crabs and
    // on the way south, flares on the way to the tripod and by the dish
    builder.pickup(32, 30, .ragebait);
    builder.pickup(31, 22, .ragebait);
    builder.pickup(57, 15, .slowheal);
    builder.pickup(41, 34, .slowheal);
    builder.pickup(47, 47, .scare_em);
    builder.pickup(76, 23, .scare_em);

    fields.undergrowth(&builder);

    const spawn = [2]i32{ 40, 29 };
    builder.require_free(spawn[0], spawn[1] + 1);
    return bake.finish(&builder, gpa, spawn, princess);
}
