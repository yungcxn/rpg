//! the card binder's rows of the menu atlas: each part's tiles and sizes in px

// a leaf: the game's sprites (art/menu/cards.zig) and the bake that draws the parts
// (tools/derive/cards.zig) both read it, so one edit moves both
pub const first_ty = 81;
pub const rows = 30;

pub const card_w = 44;
pub const card_h = 60;
pub const thumb_w = card_w / 2;
pub const thumb_h = card_h / 2;
pub const half_w = card_w / 2;
pub const mini_w = 10;
pub const mini_h = 14;
pub const edge_w = 4;
// the name plate in a card, px: a gold card's is a row taller
pub const plate_at = .{ 3, 31 };
pub const plate_size = .{ 38, 23 };
pub const gold_plate_h = plate_size[1] + 1;

pub const folio_w = 240;
pub const folio_h = 176;
pub const belt_at = .{ 15, 21 };
pub const belt_pitch = 33;
pub const slot_w = 24;
pub const slot_h = 32;
pub const pocket_at = .{ 129, 18 };
pub const pocket_pitch = .{ 52, 76 };
pub const pocket_w = 46;
pub const pocket_h = 62;

const face_per_row = 20;

/// a part's tiles in the card rows (x, y, w, h) and its art's px offset in them
pub const Place = struct { tx: usize, ty: usize, w: u8, h: u8, dx: u8, dy: u8 };

pub const folio: Place = .{
    .tx = 0,
    .ty = 0,
    .w = folio_w / 16,
    .h = folio_h / 16,
    .dx = 0,
    .dy = 0,
};

pub fn face(i: usize) Place {
    const ty = 11 + i / face_per_row * 4;
    return .{ .tx = i % face_per_row * 3, .ty = ty, .w = 3, .h = 4, .dx = 2, .dy = 2 };
}

pub fn half(i: usize) Place {
    return .{ .tx = i * 2, .ty = 19, .w = 2, .h = 4, .dx = 5, .dy = 2 };
}

pub fn thumb(i: usize) Place {
    return .{ .tx = i * 2, .ty = 23, .w = 2, .h = 2, .dx = 5, .dy = 1 };
}

pub fn edge(kind: usize) Place {
    return .{ .tx = kind, .ty = 25, .w = 1, .h = 4, .dx = 6, .dy = 2 };
}

pub const back: Place = .{ .tx = 6, .ty = 25, .w = 3, .h = 4, .dx = 2, .dy = 2 };
pub const back_thumb: Place = .{ .tx = 10, .ty = 25, .w = 2, .h = 2, .dx = 5, .dy = 1 };
pub const back_half: Place = .{ .tx = 12, .ty = 25, .w = 2, .h = 4, .dx = 5, .dy = 2 };

pub fn mini(kind: usize, lit: bool) Place {
    return .{ .tx = kind * 2 + @intFromBool(!lit), .ty = 29, .w = 1, .h = 1, .dx = 3, .dy = 1 };
}

pub const mini_back: Place = .{ .tx = 10, .ty = 29, .w = 1, .h = 1, .dx = 3, .dy = 1 };
pub const mini_empty: Place = .{ .tx = 11, .ty = 29, .w = 1, .h = 1, .dx = 3, .dy = 1 };
