//! the land's map in the menu atlas, right of the binder's folio: the picture, its black, his dot

// a leaf: the bake (tool/menu.zig) lays them there, the game draws them (view/ui/land_map.zig)
const card_row = @import("card_row.zig");
pub const Place = card_row.Place;

/// tiles of the land to a side of the map's px
pub const tiles_a_px = 6;
/// the picture in px: the whole land (overworld/shrink.zig checks it)
pub const size = .{ 170, 161 };

pub const land: Place = .{
    .tx = card_row.folio.w,
    .ty = 0,
    .w = 11,
    .h = card_row.folio.h,
    .dx = 0,
    .dy = 0,
};
/// as wide as the widest view, laid twice it is as high as the highest
pub const black: Place = .{
    .tx = land.tx + land.w,
    .ty = 0,
    .w = 27,
    .h = card_row.folio.h,
    .dx = 0,
    .dy = 0,
};
/// where he stands: snow in a rim of ink, `dot_px` a side
pub const dot: Place = .{ .tx = 12, .ty = 29, .w = 1, .h = 1, .dx = 0, .dy = 0 };
pub const dot_px = 5;

/// the atlas's tile row a place starts at
pub fn top(place: Place) usize {
    return card_row.first_ty + place.ty;
}
