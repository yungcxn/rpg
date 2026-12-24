//! the woods' pieces: each one's cell and where its art hangs over the line its tree stands on

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const art_ground = @import("../../art/ground.zig");
const land_pack = @import("../../art/land/pack.zig");
const land_drawn = @import("../../art/land/drawn.zig");

const Tree = land_pack.Tree;
const land = land_drawn.land;
const flora = art_ground.flora;
const blooms = art_ground.blooms;
const tile = layout.tile_px;

pub const Art = enum(u8) {
    // whole trees, by their names in Tree.kinds
    his,
    linden,
    oak,
    rowan,
    poplar,
    chestnut,
    shorepine,
    his_gold,
    his_gold_birch,
    his_cool,
    linden_birch,
    linden_silver_birch,
    oak_copper,
    rowan_maple,
    poplar_autumn,
    chestnut_cool,
    shorepine_own,
    // whole trees of the sheet's first page
    pine,
    pine_pair,
    pine_three,
    birch,
    willow,
    // the crown alone, where others hide the trunk
    roof_his,
    roof_linden,
    roof_oak,
    roof_rowan,
    roof_poplar,
    roof_chestnut,
    roof_shorepine,
    roof_his_gold,
    roof_his_cool,
    roof_shorepine_own,
    // giants
    root_red,
    root_red_far,
    root_cherry,
    root_cherry_far,
    root_drowned,
    root_drowned_far,
    mid_red,
    mid_red_far,
    mid_cherry,
    mid_cherry_far,
    mid_drowned,
    mid_drowned_far,
    disc,
    band_a,
    band_b,
    // tall flowers
    sunflower,
    marguerite,
    coneflower,
    poppy,
    allium,
    hollyhock,
    foxglove,
    lupin,
    iris,
    // flat on the ground
    hatch,
    sprout,
    flower_a,
    flower_b,
    flower_c,
    litter,
    petal,
    tuft,
    tuft_green,
    meadow_a,
    meadow_b,
    meadow_c,
    poppy_a,
    poppy_b,
    poppy_c,
    buttercup_a,
    buttercup_b,
    buttercup_c,
    lavender_a,
    lavender_b,
    lavender_c,
};

// red and brown are only seen as whole trees: of a crown others cover red shards are left
const roofs = [_]struct { Art, []const Art }{
    .{ .roof_his, &.{.his} },
    .{ .roof_linden, &.{ .linden, .linden_birch, .linden_silver_birch } },
    .{ .roof_oak, &.{ .oak, .oak_copper } },
    .{ .roof_rowan, &.{ .rowan, .rowan_maple } },
    .{ .roof_poplar, &.{ .poplar, .poplar_autumn, .willow } },
    .{ .roof_chestnut, &.{ .chestnut, .chestnut_cool } },
    .{ .roof_shorepine, &.{.shorepine} },
    .{ .roof_shorepine_own, &.{.shorepine_own} },
    .{ .roof_his_gold, &.{ .his_gold, .his_gold_birch } },
    .{ .roof_his_cool, &.{.his_cool} },
    // a fir is crown down to the ground
    .{ .pine, &.{.pine} },
    .{ .pine_pair, &.{.pine_pair} },
    .{ .pine_three, &.{.pine_three} },
};

/// the crown of a whole tree as it shows among others
pub fn roof_of(comptime tree: Art) Art {
    for (roofs) |roof_and_trees| {
        for (roof_and_trees[1]) |one| if (one == tree) return roof_and_trees[0];
    }
    @compileError("no crown for " ++ @tagName(tree));
}

/// px from the line a tree stands on up to the middle of its crown, where only that is drawn
const roof_middle = 44;
/// a giant's middle again and again over its root
pub const giant_step = 48;
/// a stump's cut face: how far over the root's feet its lowest row lies
const disc_up = 26;

pub const Shape = struct {
    cell: u32,
    size: u32,
    /// px from the tree's middle to the art's left, as drawn and mirrored
    left: [2]i8,
    /// px from the line it stands on to the art's top
    top: i16,
    w: u8,
    h: u8,
    /// the rows of tiles the rim of high land takes off its foot, at least
    sunk: u8 = 0,
    /// px of a lone crown's own between it and the line
    clear: u8 = 0,
};

pub const shapes: std.EnumArray(Art, Shape) = blk: {
    @setEvalBranchQuota(2_000_000);
    var out: std.EnumArray(Art, Shape) = .initUndefined();
    for (std.enums.values(Art)) |art| out.set(art, shape_of(art));
    break :blk out;
};

/// px the widest piece reaches from its tree's middle
pub const widest = 64;
/// px the tallest piece but a giant stands over its line
pub const tallest = blk: {
    var most = 0;
    for (std.enums.values(Art)) |art| {
        const is_giant = @backingInt(art) >= @backingInt(Art.root_red);
        if (!is_giant) most = @max(most, -shapes.get(art).top);
    }
    break :blk most;
};

fn shape_of(comptime art: Art) Shape {
    const name = @tagName(art);
    return switch (art) {
        .his, .linden, .oak, .rowan, .poplar, .chestnut, .shorepine => tree_of(name),
        .his_gold, .his_gold_birch, .his_cool, .linden_birch => tree_of(name),
        .linden_silver_birch, .oak_copper, .rowan_maple => tree_of(name),
        .poplar_autumn, .chestnut_cool, .shorepine_own => tree_of(name),
        .pine => fir(flora.pine, 2, 4),
        .pine_pair => fir(flora.pine_pair, 4, 4),
        .pine_three => fir(flora.pine_three, 5, 5),
        .birch => fir(flora.birch, 2, 4),
        .willow => fir(flora.willow, 3, 4),
        .roof_his => roof(Tree.kinds.his),
        .roof_linden => roof(Tree.kinds.linden),
        .roof_oak => roof(Tree.kinds.oak),
        .roof_rowan => roof(Tree.kinds.rowan),
        .roof_poplar => roof(Tree.kinds.poplar),
        .roof_chestnut => roof(Tree.kinds.chestnut),
        .roof_shorepine => roof(Tree.kinds.shorepine),
        .roof_his_gold => roof(Tree.kinds.his_gold),
        .roof_his_cool => roof(Tree.kinds.his_cool),
        .roof_shorepine_own => roof(Tree.kinds.shorepine_own),
        .root_red, .root_red_far => giant(@field(land, name), 0),
        .root_cherry, .root_cherry_far => giant(@field(land, name), 0),
        .root_drowned, .root_drowned_far => giant(@field(land, name), 0),
        .mid_red, .mid_red_far => giant(@field(land, name), 0),
        .mid_cherry, .mid_cherry_far => giant(@field(land, name), 0),
        .mid_drowned, .mid_drowned_far => giant(@field(land, name), 0),
        .disc => giant(land.disc, disc_up),
        .band_a => giant(land.band_a, 0),
        .band_b => giant(land.band_b, 0),
        .sunflower => bloom(art_ground.props.sunflower),
        .marguerite, .coneflower, .poppy, .allium => bloom(blooms.of(@field(blooms.Kind, name))),
        .hollyhock, .foxglove, .lupin, .iris => bloom(blooms.of(@field(blooms.Kind, name))),
        .hatch => plant(art_ground.decor.tall_grass, 1, 1),
        .sprout => plant(art_ground.decor.sprout, 1, 1),
        .flower_a => plant(art_ground.decor.flowers[0], 1, 1),
        .flower_b => plant(art_ground.decor.flowers[1], 1, 1),
        .flower_c => plant(art_ground.decor.flowers[2], 1, 1),
        .litter => laid(land.litter),
        .petal => laid(land.petal),
        .tuft => laid(land.tufts),
        .tuft_green => laid(land.tuftg),
        .meadow_a => patch(.meadow, 0),
        .meadow_b => patch(.meadow, 1),
        .meadow_c => patch(.meadow, 2),
        .poppy_a => patch(.poppy, 0),
        .poppy_b => patch(.poppy, 1),
        .poppy_c => patch(.poppy, 2),
        .buttercup_a => patch(.buttercup, 0),
        .buttercup_b => patch(.buttercup, 1),
        .buttercup_c => patch(.buttercup, 2),
        .lavender_a => patch(.lavender, 0),
        .lavender_b => patch(.lavender, 1),
        .lavender_c => patch(.lavender, 2),
    };
}

fn tree_of(comptime name: []const u8) Shape {
    return whole(land_pack.sprite(land_pack.of(@field(Tree.kinds, name)), 0, 0), true);
}

// its middle over the tree's, its last row on the line
fn whole(sprite: layout.Sprite, sways: bool) Shape {
    const size: layout.Size = @bitCast(sprite.size);
    var still = size;
    still.feet_up = 0;
    const w = @as(u8, size.w) * tile;
    const h = @as(u8, size.h) * tile;
    return .{
        .cell = if (sways) cell.swaying(sprite.cell) else sprite.cell,
        .size = @bitCast(still),
        .left = @splat(-@as(i8, w / 2)),
        .top = -@as(i16, h),
        .w = w,
        .h = h,
    };
}

fn fir(comptime at: u32, comptime w: u8, comptime h: u8) Shape {
    var shape = whole(cell.sprite(0, 0, at, w, h), true);
    shape.sunk = 1;
    return shape;
}

fn roof(comptime tree: Tree) Shape {
    const box = tree.crown.part.box;
    const at = if (tree.look) |look| land_pack.of(look) else land_pack.of(tree.crown.part.of);
    var shape = whole(cell.second_page(cell.sprite(0, 0, cell.at(at.tx, at.ty), at.w, at.h)), true);
    const middle: i16 = box[0] + box[2] / 2;
    shape.left = .{ @intCast(-middle), @intCast(middle - shape.w) };
    shape.top = -roof_middle - @as(i16, box[1] + box[3] / 2);
    // the rows that hold the crown, a last one of a few px left out
    const few = 4;
    shape.sunk = at.h - (box[1] + box[3] + few) / tile;
    shape.clear = roof_middle - box[3] / 2;
    return shape;
}

fn giant(comptime of: anytype, comptime up: u8) Shape {
    var shape = whole(land_pack.sprite(land_pack.of(of), 0, 0), false);
    shape.top -= up;
    return shape;
}

fn bloom(comptime at: u32) Shape {
    return whole(cell.sprite(0, 0, at, 1, 2), true);
}

fn plant(comptime at: u32, comptime w: u8, comptime h: u8) Shape {
    return whole(cell.flat(cell.sprite(0, 0, at, w, h)), false);
}

fn laid(comptime of: land_pack.Piece) Shape {
    return whole(cell.flat(land_pack.sprite(land_pack.of(of), 0, 0)), false);
}

fn patch(comptime mix: flora.Mix, comptime index: usize) Shape {
    return plant(flora.patch(mix, index), flora.patch_w[index], 2);
}

test "every piece reaches no further than `widest`, a crown alone hangs near its own tree's" {
    const t = std.testing;
    for (std.enums.values(Art)) |art| {
        const shape = shapes.get(art);
        for (shape.left) |left| {
            try t.expect(left >= -widest and @as(i32, left) + shape.w <= widest);
        }
        try t.expect(shape.sunk * tile < shape.h);
        const bottom = shape.top + shape.h;
        const is_roof = std.mem.startsWith(u8, @tagName(art), "roof_");
        if (is_roof) try t.expect(bottom <= 0 and bottom >= std.math.minInt(i6));
    }
}
