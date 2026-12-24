//! what the map keeps of a tile for the woods: whose stand it is, what may grow or stand there

const shader_hash = @import("engine:shader/hash.zig");
const layout = @import("engine:shader/layout.zig");

/// a byte: the build bakes one a tile, a list of trees is kept nowhere
pub const Seed = packed struct(u8) {
    stand: Stand = .mixed,
    use: Use = .bare,

    /// its crown hangs over open ground
    pub fn is_whole_tree(seed: Seed) bool {
        return seed.use == .front or seed.use == .loose;
    }

    pub fn is(seed: Seed, use: Use) bool {
        return seed.use == use;
    }
};

/// trees that grow together. a grove is of one kind, the others are a region's mix
pub const Stand = enum(u4) {
    mixed,
    river,
    rowan,
    pine,
    shore,
    night,
    grove_his,
    grove_linden,
    grove_oak,
    grove_rowan,
    grove_chestnut,
    grove_shorepine,
    drowned,
    red,
    sakura,

    pub fn is_giant(stand: Stand) bool {
        return switch (stand) {
            .drowned, .red, .sakura => true,
            .mixed, .river, .rowan, .pine, .shore, .night => false,
            .grove_his, .grove_linden, .grove_oak => false,
            .grove_rowan, .grove_chestnut, .grove_shorepine => false,
        };
    }
};

/// in this order: nothing, ground for small plants, wood no tree of its own stands on, then what
/// stands: first what only other trees see from the side, then what throws shade on open ground
pub const Use = enum(u4) {
    bare,
    grass,
    lawn,
    heather,
    moss,
    wood,
    // the crown of a tree inside a wood
    roof,
    // high land begins on the next tile south: its line cuts the crowns
    rim,
    // the same where that line ends or steps up: a crown whole, just over the line
    rim_end,
    // a roof with open ground beside it
    roof_side,
    // a wood's southern edge: the whole tree
    front,
    loose,
    // a tall flower on open ground: he walks through it
    bloom,
    giant,
    giant_far,
    // a giant alone inside its wood; in no giants' stand: a part of the great tree
    trunk,

    pub const first_standing: Use = .roof;
    pub const first_open: Use = .roof_side;

    pub fn grows_plants(use: Use) bool {
        return use != .bare and @backingInt(use) < @backingInt(Use.wood);
    }

    pub fn stands(use: Use) bool {
        return @backingInt(use) >= @backingInt(first_standing);
    }
};

/// a patch of tall flowers has at most one of these to itself, tiles
pub const patch_w = 8;
pub const patch_h = 6;

pub fn patch_of(x: u32, y: u32) u32 {
    return x / patch_w | y / patch_h << 8;
}

/// the hash all of a tile's growth comes from
pub fn hash_of(x: u32, y: u32) u32 {
    return shader_hash.scramble(x | y << 16);
}

// px from crown to crown in a row: his crown is 32 wide, so two always overlap
const roof_gap = 26;

/// px the row's crowns are moved east: every other row stands in the gaps of the last, not quite
pub fn roof_shift(y: u32) u32 {
    return (y & 1) * (roof_gap / 2) + (hash_of(0xfff, y) & 7);
}

/// px from the tile's west to the crown whose middle falls in it; null: none does
pub fn roof_middle(x: u32, shift: u32) ?u32 {
    const west = x * layout.tile_px + roof_gap - shift;
    const past = west % roof_gap;
    const next = if (past == 0) 0 else roof_gap - past;
    return if (next < layout.tile_px) next else null;
}
