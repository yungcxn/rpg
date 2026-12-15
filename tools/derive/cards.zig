//! the card binder's art drawn into the menu atlas under the skill tree (the build's derive step)

// src/game/art/menu/card_rows.zig says where the parts sit
const std = @import("std");
const menu_atlas = @import("menu_atlas");
const png = @import("png");
const cards_card = @import("cards/card.zig");
const cards_folio = @import("cards/folio.zig");
const art = @import("art");
const image = @import("image");
const cards = @import("cards");
const card_rows = @import("card_rows");

const Atlas = struct {
    img: png.Rgba,

    fn set(self: Atlas, canvas: art.Grid, place: card_rows.Place) void {
        const left = place.tx * art.Grid.tile_px + place.dx;
        const top = (card_rows.first_ty + place.ty) * art.Grid.tile_px + place.dy;
        for (0..canvas.h) |j| for (0..canvas.w) |i| {
            self.img.at(left + i, top + j).* = image.palette.rgba_of(canvas.at(i, j));
        };
    }
};

/// the drawn menu atlas (its rows above the cards) with the card rows drawn under them
pub fn draw(arena: std.mem.Allocator, drawn: png.Rgba) !png.Rgba {
    const tile = art.Grid.tile_px;
    if (drawn.w != menu_atlas.w or drawn.h != card_rows.first_ty * tile) return error.BadAtlas;
    const total_h = (card_rows.first_ty + card_rows.rows) * tile;
    const px = try arena.alloc(u8, menu_atlas.w * total_h * 4);
    @memset(px, 0);
    @memcpy(px[0..drawn.px.len], drawn.px);
    const atlas: Atlas = .{ .img = .{ .w = menu_atlas.w, .h = total_h, .px = px } };

    atlas.set(try cards_folio.draw(arena), card_rows.folio);
    const back = try cards_card.back(arena);
    for (std.enums.values(cards.Id), 0..) |id, i| {
        const kind = cards.info(id).frame();
        const face = try cards_card.face(arena, id, kind);
        atlas.set(face, card_rows.face(i));
        atlas.set(try cards_card.half(arena, face), card_rows.half(i));
        atlas.set(try cards_card.thumb(arena, face, kind == .gold), card_rows.thumb(i));
    }
    for (std.enums.values(cards.Kind), 0..) |kind, k| {
        atlas.set(try cards_card.edge(arena, kind), card_rows.edge(k));
        atlas.set(try cards_card.mini(arena, kind, true), card_rows.mini(k, true));
        atlas.set(try cards_card.mini(arena, kind, false), card_rows.mini(k, false));
    }
    atlas.set(back, card_rows.back);
    atlas.set(try cards_card.thumb(arena, back, false), card_rows.back_thumb);
    atlas.set(try cards_card.half(arena, back), card_rows.back_half);
    atlas.set(try cards_card.mini_back(arena), card_rows.mini_back);
    atlas.set(try cards_card.mini_empty(arena), card_rows.mini_empty);

    return atlas.img;
}
