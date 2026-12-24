//! which trees a stand is of and which small plants a ground bears, as tables a hash picks from

const std = @import("std");
const piece = @import("piece.zig");
const plot = @import("plot.zig");

const Art = piece.Art;
const Stand = plot.Stand;

/// a hash's top bits pick one of these
pub const picks = 32;
pub const Mix = [picks]Art;

const Share = struct { Art, u8 };

fn mix(comptime shares: []const Share) Mix {
    var out: Mix = undefined;
    var n: usize = 0;
    for (shares) |share| for (0..share[1]) |_| {
        out[n] = share[0];
        n += 1;
    };
    if (n != picks) @compileError("a mix's shares add up to 32");
    return out;
}

/// a wood's trees (the user 2026-12-23: by region, never one pot; the table: kb/design/world.txt)
pub const wood: std.EnumArray(Stand, Mix) = .init(.{
    .mixed = mix(&.{
        .{ .his, 8 },   .{ .linden, 8 },   .{ .oak, 4 },
        .{ .rowan, 4 }, .{ .chestnut, 4 }, .{ .poplar, 4 },
    }),
    .river = mix(&.{ .{ .poplar, 18 }, .{ .willow, 4 }, .{ .his, 5 }, .{ .linden_birch, 5 } }),
    .rowan = mix(&.{
        .{ .rowan, 21 }, .{ .his, 5 }, .{ .linden_birch, 5 }, .{ .rowan_maple, 1 },
    }),
    .pine = mix(&.{
        .{ .pine, 20 },     .{ .pine_pair, 4 },    .{ .pine_three, 2 },
        .{ .shorepine, 4 }, .{ .linden_birch, 2 },
    }),
    .shore = mix(&.{ .{ .shorepine, 16 }, .{ .his, 7 }, .{ .oak, 4 }, .{ .linden_birch, 5 } }),
    .night = mix(&.{.{ .his_cool, 32 }}),
    .grove_his = mix(&.{ .{ .his, 30 }, .{ .his_gold, 2 } }),
    .grove_linden = mix(&.{ .{ .linden, 17 }, .{ .linden_birch, 15 } }),
    .grove_oak = mix(&.{ .{ .oak, 31 }, .{ .oak_copper, 1 } }),
    .grove_rowan = mix(&.{ .{ .rowan, 31 }, .{ .rowan_maple, 1 } }),
    .grove_chestnut = mix(&.{ .{ .chestnut, 30 }, .{ .chestnut_cool, 2 } }),
    .grove_shorepine = mix(&.{ .{ .shorepine, 29 }, .{ .shorepine_own, 3 } }),
    .drowned = mix(&.{.{ .his_cool, 32 }}),
    .red = mix(&.{.{ .his, 32 }}),
    .sakura = mix(&.{.{ .his, 32 }}),
});

/// a tree alone on open ground shows the rarer looks too
pub const loose: std.EnumArray(Stand, Mix) = blk: {
    const grove = mix(&.{
        .{ .his, 8 },         .{ .linden, 5 },         .{ .oak, 4 },   .{ .rowan, 5 },
        .{ .chestnut, 4 },    .{ .his_gold_birch, 2 }, .{ .birch, 2 }, .{ .chestnut_cool, 1 },
        .{ .rowan_maple, 1 },
    });
    var out: std.EnumArray(Stand, Mix) = .initFill(grove);
    out.set(.river, mix(&.{
        .{ .poplar, 14 },       .{ .willow, 9 }, .{ .birch, 5 }, .{ .linden_silver_birch, 3 },
        .{ .poplar_autumn, 1 },
    }));
    out.set(.rowan, mix(&.{
        .{ .rowan, 19 }, .{ .birch, 6 }, .{ .his, 4 }, .{ .rowan_maple, 2 }, .{ .his_gold, 1 },
    }));
    out.set(.pine, mix(&.{
        .{ .pine, 14 }, .{ .pine_pair, 6 }, .{ .birch, 5 }, .{ .shorepine, 5 }, .{ .rowan, 2 },
    }));
    out.set(.shore, mix(&.{
        .{ .shorepine, 17 },          .{ .birch, 8 }, .{ .shorepine_own, 3 },
        .{ .linden_silver_birch, 2 }, .{ .rowan, 2 },
    }));
    break :blk out;
};

pub const roofs: std.EnumArray(Stand, Mix) = blk: {
    @setEvalBranchQuota(100_000);
    var out = wood;
    for (std.enums.values(Stand)) |stand| for (wood.get(stand), 0..) |art, i| {
        out.getPtr(stand)[i] = piece.roof_of(art);
    };
    // slim crowns alone leave gaps: inside, round ones stand between them
    out.set(.river, mix(&.{ .{ .roof_poplar, 14 }, .{ .roof_his, 8 }, .{ .roof_linden, 10 } }));
    break :blk out;
};

/// the tall flowers of a region: a patch is of one kind
pub fn blooms(stand: Stand) *const [8]Art {
    return switch (stand) {
        .river => &.{ .iris, .iris, .iris, .marguerite, .foxglove, .iris, .poppy, .sunflower },
        .rowan, .pine => &.{
            .foxglove, .lupin, .foxglove, .coneflower, .marguerite, .lupin, .hollyhock, .allium,
        },
        .shore => &.{
            .allium, .marguerite, .lupin, .allium, .coneflower, .marguerite, .poppy, .hollyhock,
        },
        .mixed, .night, .grove_his, .grove_linden, .grove_oak, .grove_rowan => gardens,
        .grove_chestnut, .grove_shorepine, .drowned, .red, .sakura => gardens,
    };
}

const gardens: *const [8]Art = &.{
    .sunflower, .sunflower, .marguerite, .poppy, .coneflower, .hollyhock, .foxglove, .allium,
};

/// one cluster's plants: a few kinds that stand together
pub const Bed = struct { of: [4]Art, least: u8, more: u8 };

const flowers: Bed = .{
    .of = .{ .flower_a, .flower_b, .flower_c, .flower_a },
    .least = 2,
    .more = 3,
};
const grasses: Bed = .{ .of = .{ .hatch, .hatch, .hatch, .sprout }, .least = 4, .more = 7 };
const tufts: Bed = .{ .of = .{ .tuft, .tuft_green, .tuft_green, .sprout }, .least = 2, .more = 3 };
const fallen: Bed = .{ .of = .{ .petal, .petal, .petal, .tuft_green }, .least = 3, .more = 5 };
const leaves: Bed = .{ .of = .{ .litter, .tuft_green, .litter, .tuft }, .least = 2, .more = 2 };

fn field(comptime of: [4]Art) Bed {
    return .{ .of = of, .least = 1, .more = 2 };
}

const meadow = field(.{ .meadow_a, .meadow_b, .meadow_c, .meadow_a });
const poppies = field(.{ .poppy_a, .poppy_b, .poppy_c, .poppy_b });
const buttercups = field(.{ .buttercup_a, .buttercup_b, .buttercup_c, .buttercup_a });
const lavender = field(.{ .lavender_a, .lavender_b, .lavender_c, .lavender_b });

/// what grows on a ground; the giants' woods have the same ground, each its own plants
pub fn beds(use: plot.Use, stand: Stand) *const [8]Bed {
    return switch (use) {
        .lawn => &.{ grasses, grasses, grasses, grasses, flowers, flowers, poppies, meadow },
        .grass => &.{ flowers, flowers, tufts, tufts, tufts, buttercups, leaves, flowers },
        .heather => &.{ lavender, lavender, tufts, tufts, lavender, tufts, flowers, tufts },
        .moss => in_giant_wood(stand),
        .bare, .wood, .roof, .rim, .rim_end, .roof_side => unreachable,
        .front, .loose, .bloom, .giant, .giant_far, .trunk => unreachable,
    };
}

fn in_giant_wood(stand: Stand) *const [8]Bed {
    if (stand == .sakura) return &.{
        fallen, fallen, fallen, fallen, fallen, tufts, tufts, fallen,
    };
    if (stand == .red) return &.{ tufts, tufts, leaves, leaves, tufts, leaves, tufts, flowers };
    return &.{ tufts, tufts, tufts, tufts, flowers, tufts, leaves, tufts };
}
