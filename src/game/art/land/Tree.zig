//! a tree of the land: a crown and the trunk under it, joined into one piece by the build

const Piece = @import("Piece.zig");
const land_drawn = @import("drawn.zig");

const Tree = @This();

crown: Crown,
trunk: Part,
// the crown's colours; null: as drawn
look: ?Piece.Paint = null,

/// a drawn piece and the px of the art in its tiles (left, top, width, height)
pub const Part = struct { of: Piece, box: [4]u8 };
/// over: px the crown reaches down over the trunk
pub const Crown = struct { part: Part, over: u8 };

/// how far under the crown its shade falls on the trunk
pub const shade_px = 2;

/// the joined art's width and height in px
pub fn size(tree: Tree) [2]u8 {
    const crown = tree.crown.part.box;
    const trunk = tree.trunk.box;
    return .{ @max(crown[2], trunk[2]), crown[3] + trunk[3] - tree.crown.over };
}

const crowns = struct {
    const his = crown(land_drawn.land.c_his, .{ 0, 0, 32, 29 }, 2);
    const linden = crown(land_drawn.land.c_linden, .{ 1, 6, 38, 44 }, 8);
    const oak = crown(land_drawn.land.c_oak, .{ 2, 8, 54, 40 }, 8);
    const rowan = crown(land_drawn.land.c_rowan, .{ 3, 12, 38, 36 }, 8);
    const poplar = crown(land_drawn.land.c_poplar, .{ 10, 2, 22, 62 }, 14);
    const chestnut = crown(land_drawn.land.c_chestnut, .{ 0, 6, 48, 42 }, 8);
    const shorepine = crown(land_drawn.land.c_shorepine, .{ 13, 5, 60, 28 }, 8);

    fn crown(of: Piece, box: [4]u8, over: u8) Crown {
        return .{ .part = .{ .of = of, .box = box }, .over = over };
    }
};

const trunks = struct {
    const his: Part = .{ .of = land_drawn.land.t_his, .box = .{ 0, 11, 32, 37 } };
    const stout: Part = .{ .of = land_drawn.land.t_stout, .box = .{ 11, 12, 39, 36 } };
    const thin: Part = .{ .of = land_drawn.land.t_thin, .box = .{ 13, 0, 20, 32 } };
    const red: Part = .{ .of = land_drawn.land.t_red, .box = .{ 10, 4, 25, 44 } };
    const birch: Part = .{ .of = land_drawn.land.t_birch, .box = .{ 0, 2, 16, 30 } };
};

/// every tree the build makes: a new look is a line here
pub const kinds = struct {
    pub const his: Tree = .{ .crown = crowns.his, .trunk = trunks.his };
    pub const linden: Tree = .{ .crown = crowns.linden, .trunk = trunks.his };
    pub const oak: Tree = .{ .crown = crowns.oak, .trunk = trunks.stout };
    pub const rowan: Tree = .{ .crown = crowns.rowan, .trunk = trunks.thin };
    pub const poplar: Tree = .{ .crown = crowns.poplar, .trunk = trunks.thin };
    pub const chestnut: Tree = .{ .crown = crowns.chestnut, .trunk = trunks.stout };
    pub const shorepine: Tree = .{ .crown = crowns.shorepine, .trunk = trunks.red };
    pub const his_gold = his.in(land_drawn.land.c_his_gold);
    pub const his_gold_birch = his_gold.on(trunks.birch);
    pub const his_cool = his.in(land_drawn.land.c_his_cool);
    pub const linden_birch = linden.on(trunks.birch);
    pub const linden_silver_birch = linden_birch.in(land_drawn.land.c_linden_silver);
    pub const oak_copper = oak.in(land_drawn.land.c_oak_copper);
    pub const rowan_maple = rowan.in(land_drawn.land.c_rowan_maple);
    pub const poplar_autumn = poplar.in(land_drawn.land.c_poplar_autumn);
    pub const chestnut_cool = chestnut.in(land_drawn.land.c_chestnut_cool);
    pub const shorepine_own = shorepine.in(land_drawn.land.c_shorepine_own);
};

fn in(tree: Tree, look: Piece.Paint) Tree {
    var out = tree;
    out.look = look;
    return out;
}

fn on(tree: Tree, trunk: Part) Tree {
    var out = tree;
    out.trunk = trunk;
    return out;
}
