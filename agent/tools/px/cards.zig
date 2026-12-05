// card art for the binder: the folio, the 21 card faces (generic ink bodies, the perk's effect
// in color), halves, thumbs, edges, the lattice back and the hud minis, drawn in code and set
// into the menu atlas under the skill tree (src/game/art/card_parts.zig says where)
const std = @import("std");
const png = @import("png");
const Ctx = @import("Ctx.zig");
const image_file = @import("../image_file.zig");
const palette_rgba = @import("../palette_rgba.zig");
const Canvas = @import("cards/Canvas.zig");
const card = @import("cards/card.zig");
const folio = @import("cards/folio.zig");
const arts = @import("cards/arts.zig");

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
            const x = tx * 16 + dx + i;
            const y = (base_rows + ty) * 16 + dy + j;
            self.img.at(x, y).* = palette_rgba.rgba_of(v);
        };
    }
};

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) anyerror!void {
    const path = if (words.len > 0) words[0] else "assets/menu.png";
    const preview = if (words.len > 1) words[1] else null;
    const arena = ctx.arena;
    const old = try image_file.read_png(ctx.io, arena, path);
    if (old.w != atlas_w or old.h < base_rows * 16) return error.BadAtlas;
    const total_h = (base_rows + cards_rows) * 16;
    const px = try arena.alloc(u8, atlas_w * total_h * 4);
    @memset(px, 0);
    @memcpy(px[0 .. atlas_w * base_rows * 16 * 4], old.px[0 .. atlas_w * base_rows * 16 * 4]);
    const atlas: Atlas = .{ .img = .{ .w = atlas_w, .h = total_h, .px = px } };

    atlas.set(try folio.draw(arena), 0, 0, 0, 0);
    const back = try card.back(arena);
    for (arts.scenes, 0..) |_, i| {
        const face = try card.face(arena, i, kind_of[i]);
        atlas.set(face, (i % 20) * 3, 11 + i / 20 * 4, 2, 2);
        atlas.set(try card.half(arena, face), i * 2, 19, 5, 2);
        atlas.set(try card.thumb(arena, face), i * 2, 23, 5, 1);
    }
    for (0..card.kinds) |k| {
        atlas.set(try card.edge(arena, k), k, 25, 6, 2);
        atlas.set(try card.mini(arena, k, true), k * 2, 29, 3, 1);
        atlas.set(try card.mini(arena, k, false), k * 2 + 1, 29, 3, 1);
    }
    atlas.set(back, 6, 25, 2, 2);
    atlas.set(try card.thumb(arena, back), 10, 25, 5, 1);
    atlas.set(try card.half(arena, back), 12, 25, 5, 2);
    atlas.set(try card.mini_back(arena), 10, 29, 3, 1);
    atlas.set(try card.mini_empty(arena), 11, 29, 3, 1);

    try image_file.write_png(ctx.io, arena, path, atlas.img);
    try out.print("wrote {s}: {d} card rows from tile row {d}\n", .{ path, cards_rows, base_rows });
    if (preview) |pp| try write_preview(ctx, atlas.img, pp);
}

fn write_preview(ctx: *Ctx, img: png.Rgba, path: []const u8) !void {
    const arena = ctx.arena;
    const scale = 2;
    const crop_y = base_rows * 16;
    const pw = atlas_w * scale;
    const ph = cards_rows * 16 * scale;
    const px = try arena.alloc(u8, pw * ph * 4);
    for (0..ph) |y| for (0..pw) |x| {
        const src = img.at(x / scale, crop_y + y / scale).*;
        const bg: [4]u8 = .{ 0x4d, 0x25, 0x36, 255 };
        const out = if (src[3] == 0) bg else src;
        @memcpy(px[(y * pw + x) * 4 ..][0..4], &out);
    };
    const shot: png.Rgba = .{ .w = @intCast(pw), .h = @intCast(ph), .px = px };
    try image_file.write_png(ctx.io, arena, path, shot);
}
