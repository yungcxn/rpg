//! what the use key works on where it stands: signs, chests, vending, wells, dishes, doors
const Vec2 = @import("engine").vec.Vec2;

const tile_px = @import("engine").frame.tile_px;

pub const max = 32;

// FIXME: each interactable carries one untyped u8 arg meaning another thing per kind (a sign's
// text index, a chest's apple count, the well's and door's text, a house's text): a union of
// the kind with its own typed field (sign: Sign, chest: apples), so the map cannot hand a sign
// a count (ui/dialogue.zig signs FIXME)
pub const Interactable = enum(u8) { sign, chest, vending, well, dish, door };

pub fn foot(kind: Interactable, pos: Vec2) [4]f32 {
    return switch (kind) {
        .sign, .chest, .door => .{ pos[0], pos[1], tile_px, tile_px },
        .vending => .{ pos[0], pos[1] + tile_px, tile_px, tile_px },
        .well, .dish => .{ pos[0], pos[1] + tile_px, 2 * tile_px, tile_px },
    };
}
