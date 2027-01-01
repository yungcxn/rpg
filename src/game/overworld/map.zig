//! the overworld's map: the painted land, then every interactable, mob and bed put down by hand

const std = @import("std");
const baked = @import("baked.zig");
const Builder = @import("Builder.zig");
const Source = @import("Source.zig");
const painted = @import("painted.zig");
const field = @import("field.zig");
const bake = @import("bake.zig");
const art_ground = @import("../art/ground.zig");
const prop = @import("../art/prop.zig");
const Stamp = @import("../art/base/Stamp.zig");

const blooms = art_ground.blooms;

/// tiles: agent/workfiles/art/world/places.txt has every place and why it is there
pub fn build(gpa: std.mem.Allocator, source: *const Source) !baked.Built {
    const builder = try gpa.create(Builder);
    builder.* = .{ .source = source };
    try painted.build(gpa, builder);
    his_cliffs(builder);

    const princess = [2]i32{ 520, 592 };
    builder.require_free(princess[0], princess[1] + 1);
    builder.set_low(princess[0], princess[1] + 1);
    great_tree(builder);
    farm_land(builder);
    further_out(builder);

    const spawn = [2]i32{ 510, 588 };
    builder.require_open(spawn[0], spawn[1] + 1);
    return bake.finish(builder, gpa, spawn, princess);
}

fn his_cliffs(builder: *Builder) void {
    builder.stamp(Stamp.ring, 696, 206);
    builder.stamp(Stamp.gorge, 701, 206);
    builder.stamp(Stamp.plateau_ramps, 495, 656);
    builder.stamp(Stamp.plateau_1, 376, 734);
    builder.stamp(Stamp.plateau_2, 246, 717);
    builder.stamp(Stamp.plateau_3, 606, 591);
    builder.stamp(Stamp.plateau_4, 401, 217);
    builder.stamp(Stamp.plateau_5, 412, 217);
}

// the start: under the great tree, where the three roads meet
fn great_tree(builder: *Builder) void {
    builder.dummy(500, 603);
    builder.pickup(499, 591, .lantern);
    builder.heart_piece(540, 580);
    builder.low_interactable(515, 602, .{ .sign = .east_road });
    for ([_][2]i32{ .{ 517, 612 }, .{ 498, 593 }, .{ 524, 590 }, .{ 515, 628 } }) |at| {
        builder.lamp_at(at[0], at[1]);
    }
    builder.vending(528, 602);
    builder.puddle(507, 618);
    builder.pole_with_cable(555, 613);
    builder.low_interactable(554, 615, .{ .sign = .live_cable });
    builder.car(535, 615);
    builder.pickup(498, 622, .slowheal);
    builder.pickup(548, 588, .scare_em);
    for ([_]struct { i32, i32, blooms.Kind }{
        .{ 522, 603, .hollyhock },  .{ 523, 604, .foxglove },   .{ 522, 605, .hollyhock },
        .{ 532, 600, .allium },     .{ 533, 601, .allium },     .{ 532, 602, .marguerite },
        .{ 490, 598, .coneflower }, .{ 491, 599, .marguerite }, .{ 489, 600, .coneflower },
    }) |one| builder.flower(one[0], one[1], blooms.of(one[2]));
}

fn farm_land(builder: *Builder) void {
    builder.ledge_row(572, 578, 668);
    for ([_][2]i32{ .{ 468, 621 }, .{ 474, 632 }, .{ 466, 625 }, .{ 477, 621 } }) |at| {
        builder.mob(.grazer, at[0], at[1]);
    }
    builder.mob(.collie, 470, 622);
    builder.pickup(490, 630, .ragebait);
    builder.pickup(462, 626, .ragebait);
    builder.used_2x2(494, 640, prop.objects.well, .{ .well = .well });
    for ([_][2]i32{ .{ 491, 638 }, .{ 492, 637 }, .{ 497, 639 } }) |at| {
        builder.object(at[0], at[1], .pot);
    }
    builder.fence(436, 438, 674);
    builder.fence(441, 443, 674);
    builder.low_interactable(492, 690, .{ .chest = 3 });
    for ([_][2]i32{ .{ 491, 690 }, .{ 493, 690 }, .{ 491, 691 }, .{ 493, 691 } }) |at| {
        builder.thorns(at[0], at[1]);
    }
    builder.low_interactable(492, 693, .{ .sign = .thorns });
    builder.pickup(546, 640, .apple);
    builder.pickup(550, 641, .apple);
    field.flower_field(builder, 595, 634, 602, 637, .meadow);
    field.flower_field(builder, 605, 637, 611, 640, .meadow);
    field.flower_field(builder, 596, 640, 605, 643, .meadow);
    field.flower_field(builder, 416, 714, 423, 717, .poppy);
    field.flower_field(builder, 438, 609, 443, 614, .buttercup);
    field.flower_field(builder, 636, 689, 644, 690, .lavender);
    const bushes = [_][2]i32{
        .{ 548, 659 }, .{ 549, 659 }, .{ 548, 660 }, .{ 556, 648 }, .{ 540, 672 }, .{ 562, 666 },
    };
    for (bushes) |at| builder.object(at[0], at[1], .bush);
    for ([_][2]i32{ .{ 552, 661 }, .{ 560, 652 }, .{ 543, 668 }, .{ 566, 660 } }) |at| {
        builder.object(at[0], at[1], .rock);
    }
    for ([_][2]i32{ .{ 616, 706 }, .{ 624, 710 } }) |at| builder.mob(.kite, at[0], at[1]);
    builder.mob(.pigeonhole, 482, 606);
    // what he is fed with
    for ([_][2]i32{ .{ 477, 609 }, .{ 487, 610 } }) |at| builder.object(at[0], at[1], .rock);
    builder.pickup(526, 700, .slowheal);
    for ([_][2]i32{ .{ 420, 560 }, .{ 426, 562 }, .{ 452, 566 }, .{ 560, 566 } }) |at| {
        builder.mushrooms(at[0], at[1]);
    }
    builder.mob(.banger, 802, 684);
    // the wall his blast is turned on
    builder.car(804, 684);
    for ([_]struct { i32, i32, blooms.Kind }{
        .{ 498, 642, .hollyhock }, .{ 499, 643, .hollyhock }, .{ 490, 642, .marguerite },
        .{ 638, 686, .lupin },     .{ 640, 686, .lupin },     .{ 594, 632, .marguerite },
        .{ 414, 712, .poppy },     .{ 424, 718, .poppy },     .{ 444, 611, .marguerite },
    }) |one| builder.flower(one[0], one[1], blooms.of(one[2]));
    for ([_][2]i32{
        .{ 486, 640 }, .{ 487, 641 }, .{ 488, 640 }, .{ 503, 646 }, .{ 504, 647 },
    }) |at| {
        builder.flower(at[0], at[1], art_ground.props.sunflower);
    }
}

// the black pond, the stump hill, the mast, the woods; each fight alone on open ground
fn further_out(builder: *Builder) void {
    for ([_][2]i32{ .{ 250, 350 }, .{ 257, 351 }, .{ 253, 355 } }) |at| {
        builder.mob(.crab, at[0], at[1]);
    }
    for ([_][2]i32{
        .{ 249, 369 }, .{ 250, 369 }, .{ 249, 370 }, .{ 250, 371 }, .{ 251, 370 },
    }) |at| {
        field.tall_plant(builder, at[0], at[1], .reeds);
    }
    builder.mob(.tripod, 582, 300);
    builder.pickup(583, 318, .scare_em);
    builder.used_2x2(918, 382, prop.objects.dish, .{ .dish = .dish });
    builder.mob(.ogre, 109, 377);
    builder.mob(.cobra, 210, 385);
    builder.mob(.suit, 440, 817);
    builder.mob(.demon, 880, 600);
    builder.mob(.berserker, 640, 153);
    builder.mob(.butcher, 270, 219);
    builder.mob(.lumberjack, 570, 425);
    builder.mob(.sackman, 426, 385);
    builder.mob(.headless, 470, 416);
    for ([_][2]i32{ .{ 697, 329 }, .{ 700, 329 }, .{ 698, 332 } }) |at| {
        builder.mob(.imp, at[0], at[1]);
    }
    for ([_][2]i32{ .{ 436, 268 }, .{ 433, 267 }, .{ 434, 270 } }) |at| {
        builder.mob(.wolves, at[0], at[1]);
    }
    for ([_][2]i32{ .{ 410, 710 }, .{ 407, 709 }, .{ 411, 712 } }) |at| {
        builder.mob(.vultures, at[0], at[1]);
    }
    builder.mob(.hellhound, 860, 385);
    builder.mob(.gunslinger, 925, 344);
    builder.mob(.beekeeper, 472, 574);
    builder.mob(.skeleton, 470, 212);
    builder.mob(.hag, 242, 513);
    builder.mob(.cowboy, 700, 716);
    builder.mob(.cursed, 764, 515);
    builder.mob(.mecha, 808, 474);
    // the coast: the river's mouth, behind the sea wall, the open dune, the dune by the pines
    builder.gargoyle(322, 833, &.{
        .{ .off = .{ -5, 2 }, .look = .{ .way = .right } },
        .{ .off = .{ 0, -2 }, .look = .{ .raised = true } },
        .{ .off = .{ 6, 0 } },
    });
    builder.gargoyle(575, 802, &.{
        .{ .off = .{ -5, 1 }, .look = .{ .way = .right } },
        .{ .off = .{ 6, 1 }, .look = .{ .way = .left } },
    });
    builder.gargoyle(785, 828, &.{
        .{ .off = .{ -6, -2 } },
        .{ .off = .{ 2, -4 }, .look = .{ .raised = true } },
        .{ .off = .{ 8, 0 }, .look = .{ .way = .left, .raised = true } },
        .{ .off = .{ -2, 4 }, .look = .{ .way = .right } },
    });
    builder.gargoyle(1004, 798, &.{
        .{ .off = .{ -6, -1 } },
        .{ .off = .{ 2, 3 }, .look = .{ .way = .right, .raised = true } },
        .{ .off = .{ 5, -3 }, .look = .{ .way = .left } },
    });
}
