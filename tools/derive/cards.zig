//! the card binder's art drawn into the menu atlas under the skill tree (the build's derive step)

// src/game/art/menu/cards.zig says where the parts sit
const std = @import("std");
const png = @import("png");
const palette_rgba = @import("image").palette;
const tile_px = @import("art").Grid.tile_px;
const Canvas = @import("cards/Canvas.zig");
const card = @import("cards/card.zig");
const folio = @import("cards/folio.zig");
const arts = @import("cards/arts.zig");

// FIXME: the card layout is spelled twice: base_rows 81, cards_rows 30, the face row of 20, the
// part rows 11 19 23 25 29 and offsets here as literals, first_ty, rows, face_per_row and the
// part sprites in src/game/art/menu/cards.zig (folio.zig's belt and pocket numbers too): the
// bake imports art/menu/cards.zig as derive.zig imports chunk and stamps, so one edit moves both
// FIXME: kind_of is the game's per card kind (src/game/player/cards/info.zig Kind, gold) again
// as 21 bare numbers, and arts.scenes relies on the Card enum's order by index: key the scenes
// by Card (an EnumArray) and take the look from info(card).look(), so a new card cannot drift
pub const base_rows = 81;
pub const cards_rows = 30;
pub const atlas_w = 960;
const kind_of = [_]usize{
    0, 4, 1, 1, 2, 1, 4, 1, 2, 1, 1, 3, 0, 3, 3, 3, 3, 4, 3, 1, 1,
};

const Atlas = struct {
    img: png.Rgba,

    fn set(self: Atlas, c: Canvas, tx: usize, ty: usize, dx: usize, dy: usize) void {
        for (0..c.h) |j| for (0..c.w) |i| {
            const v = c.px[j * c.w + i];
            const x = tx * tile_px + dx + i;
            const y = (base_rows + ty) * tile_px + dy + j;
            self.img.at(x, y).* = palette_rgba.rgba_of(v);
        };
    }
};

/// the drawn menu atlas (its rows above the cards) with the card rows drawn under them
pub fn draw(arena: std.mem.Allocator, drawn: png.Rgba) !png.Rgba {
    if (drawn.w != atlas_w or drawn.h != base_rows * tile_px) return error.BadAtlas;
    const total_h = (base_rows + cards_rows) * tile_px;
    const px = try arena.alloc(u8, atlas_w * total_h * 4);
    @memset(px, 0);
    @memcpy(px[0..drawn.px.len], drawn.px);
    const atlas: Atlas = .{ .img = .{ .w = atlas_w, .h = total_h, .px = px } };

    atlas.set(try folio.draw(arena), 0, 0, 0, 0);
    const back = try card.back(arena);
    for (arts.scenes, 0..) |_, i| {
        const face = try card.face(arena, i, kind_of[i]);
        atlas.set(face, (i % 20) * 3, 11 + i / 20 * 4, 2, 2);
        atlas.set(try card.half(arena, face), i * 2, 19, 5, 2);
        atlas.set(try card.thumb(arena, face, kind_of[i] == card.kinds - 1), i * 2, 23, 5, 1);
    }
    for (0..card.kinds) |k| {
        atlas.set(try card.edge(arena, k), k, 25, 6, 2);
        atlas.set(try card.mini(arena, k, true), k * 2, 29, 3, 1);
        atlas.set(try card.mini(arena, k, false), k * 2 + 1, 29, 3, 1);
    }
    atlas.set(back, 6, 25, 2, 2);
    atlas.set(try card.thumb(arena, back, false), 10, 25, 5, 1);
    atlas.set(try card.half(arena, back), 12, 25, 5, 2);
    atlas.set(try card.mini_back(arena), 10, 29, 3, 1);
    atlas.set(try card.mini_empty(arena), 11, 29, 3, 1);

    return atlas.img;
}
