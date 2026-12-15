//! the card binder's art drawn into the menu atlas under the skill tree (the build's derive step)

// src/game/art/menu/card_row.zig says where the parts sit
const std = @import("std");
const menu_atlas = @import("menu_atlas");
const png = @import("png");
const card_card = @import("card/card.zig");
const card_folio = @import("card/folio.zig");
const art = @import("art");
const image = @import("image");
const card = @import("card");
const card_row = @import("card_row");

const Atlas = struct {
    img: png.Rgba,

    fn set(self: Atlas, canvas: art.Grid, place: card_row.Place) void {
        const left = place.tx * art.Grid.tile_px + place.dx;
        const top = (card_row.first_ty + place.ty) * art.Grid.tile_px + place.dy;
        for (0..canvas.h) |j| for (0..canvas.w) |i| {
            self.img.at(left + i, top + j).* = image.palette.rgba_of(canvas.at(i, j));
        };
    }
};

/// the drawn menu atlas (its rows above the cards) with the card rows drawn under them
pub fn draw(arena: std.mem.Allocator, drawn: png.Rgba) !png.Rgba {
    const tile = art.Grid.tile_px;
    if (drawn.w != menu_atlas.w or drawn.h != card_row.first_ty * tile) return error.BadAtlas;
    const total_h = (card_row.first_ty + card_row.rows) * tile;
    const px = try arena.alloc(u8, menu_atlas.w * total_h * 4);
    @memset(px, 0);
    @memcpy(px[0..drawn.px.len], drawn.px);
    const atlas: Atlas = .{ .img = .{ .w = menu_atlas.w, .h = total_h, .px = px } };

    atlas.set(try card_folio.draw(arena), card_row.folio);
    const back = try card_card.back(arena);
    for (std.enums.values(card.Id), 0..) |id, i| {
        const kind = card.info(id).frame();
        const face = try card_card.face(arena, id, kind);
        atlas.set(face, card_row.face(i));
        atlas.set(try card_card.half(arena, face), card_row.half(i));
        atlas.set(try card_card.thumb(arena, face, kind == .gold), card_row.thumb(i));
    }
    for (std.enums.values(card.Kind), 0..) |kind, k| {
        atlas.set(try card_card.edge(arena, kind), card_row.edge(k));
        atlas.set(try card_card.mini(arena, kind, true), card_row.mini(k, true));
        atlas.set(try card_card.mini(arena, kind, false), card_row.mini(k, false));
    }
    atlas.set(back, card_row.back);
    atlas.set(try card_card.thumb(arena, back, false), card_row.back_thumb);
    atlas.set(try card_card.half(arena, back), card_row.back_half);
    atlas.set(try card_card.mini_back(arena), card_row.mini_back);
    atlas.set(try card_card.mini_empty(arena), card_row.mini_empty);

    return atlas.img;
}
