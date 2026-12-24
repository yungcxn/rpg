//! the land page: assets/land.png and what the build makes of it, painted, edged and joined

const std = @import("std");
const png = @import("png");
const art = @import("art");
const image = @import("image");
const palette = @import("palette");
const pack = @import("land_pack");
const flat_normals = @import("flat_normals.zig");

const Page = struct { sheet: png.Rgba, normals: png.Rgba, elevation: png.Rgba };

const tile = art.Grid.tile_px;
// px over the ground the light pass can hold (shader/gbuf.zig): tool/sheet.zig stops there
const most_lift = 127;
// the pieces higher than that: right only as sprites, a map cell alone reads its elevation
const towers = [_][]const u8{ "tower", "pylon" };

/// the page's rows, the sheet's width: `drawn` and its heights (assets/land_elevation.png) with
/// all of land/pack.zig drawn in its place
pub fn draw(arena: std.mem.Allocator, drawn: png.Rgba, heights: png.Rgba) !Page {
    if (drawn.h != @as(u32, pack.drawn_size[1]) * tile) return error.LandPngSize;
    if (heights.w != drawn.w or heights.h != drawn.h) return error.SizeMismatch;
    const page: Page = .{
        .sheet = try with_rows(arena, drawn),
        .normals = try with_rows(arena, .{ .w = drawn.w, .h = 0, .px = &.{} }),
        .elevation = try with_rows(arena, heights),
    };
    const land = try art.Grid.of_image(arena, drawn, .{ 0, 0, drawn.w, drawn.h });
    for (pack.drawn) |piece| {
        const rect = rect_of(piece.at);
        if (piece.at.flat) flat_normals.flatten(page.sheet, page.normals, rect);
        const high = highest(heights, rect);
        if (high <= most_lift or is_tower(piece.name)) continue;
        std.log.err("land: {s} is {d} px high, the light pass holds {d}: as a map cell it would " ++
            "be lit too low (derive/land.zig towers)", .{ piece.name, high, most_lift });
        return error.HigherThanLift;
    }
    for (pack.placed) |one| {
        const rect = rect_of(one.at);
        const grid = switch (one.made) {
            .paint => |paint| try painted(arena, land, paint),
            .ground => |ground| try run_of(arena, land, pack.grounds.looks.get(ground)),
            .tree => |tree| try joined(arena, land, tree),
        };
        try put(page.sheet, grid, rect);
        if (one.at.flat) flat_normals.flatten(page.sheet, page.normals, rect);
        switch (one.made) {
            .paint => |paint| copy(heights, rect_of(paint.of), page.elevation, rect),
            .ground, .tree => {},
        }
    }
    return page;
}

fn with_rows(arena: std.mem.Allocator, top: png.Rgba) !png.Rgba {
    const h = @as(u32, pack.rows) * tile;
    const px = try arena.alloc(u8, @as(usize, top.w) * h * 4);
    @memcpy(px[0..top.px.len], top.px);
    @memset(px[top.px.len..], 0);
    return .{ .w = top.w, .h = h, .px = px };
}

fn rect_of(at: pack.Piece) art.Rect {
    return .tiles(at.tx, at.ty, at.w, at.h);
}

fn is_tower(name: []const u8) bool {
    for (towers) |tower| if (std.mem.eql(u8, tower, name)) return true;
    return false;
}

fn highest(heights: png.Rgba, rect: art.Rect) u8 {
    var most: u8 = 0;
    for (rect.y..rect.y + rect.h) |y| for (rect.x..rect.x + rect.w) |x| {
        const px = heights.at(x, y);
        if (px[3] != 0) most = @max(most, px[0]);
    };
    return most;
}

fn copy(from: png.Rgba, rect: art.Rect, to: png.Rgba, at: art.Rect) void {
    for (0..rect.h) |y| for (0..rect.w) |x| {
        to.at(at.x + x, at.y + y).* = from.at(rect.x + x, rect.y + y).*;
    };
}

fn put(sheet: png.Rgba, grid: art.Grid, rect: art.Rect) !void {
    for (0..grid.h) |y| for (0..grid.w) |x| {
        const to = sheet.at(rect.x + x, rect.y + y);
        if (to[3] != 0) return error.LandTileDrawn;
        to.* = image.palette.rgba_of(grid.at(x, y));
    };
}

fn cut(arena: std.mem.Allocator, from: art.Grid, rect: art.Rect) !art.Grid {
    const out = try art.Grid.init(arena, rect.w, rect.h);
    for (0..rect.h) |y| {
        const row = from.px[(rect.y + y) * from.w + rect.x ..][0..rect.w];
        @memcpy(out.px[y * out.w ..][0..rect.w], row);
    }
    return out;
}

// a piece in the paint's colours, all swaps at once
fn painted(arena: std.mem.Allocator, land: art.Grid, paint: pack.Piece.Paint) !art.Grid {
    const from = try cut(arena, land, rect_of(paint.of));
    var to: [palette.rgb.len]u8 = std.simd.iota(u8, palette.rgb.len);
    for (paint.swaps) |swap| to[@backingInt(swap[0])] = @backingInt(swap[1]);
    const out = try art.Grid.init(arena, from.w, from.h);
    for (out.px, from.px, 0..) |*px, color, i| {
        const kept = paint.outline and color == @backingInt(palette.Color.ink) and
            beside_empty(from, @intCast(i % from.w), @intCast(i / from.w));
        px.* = if (kept) color else to[color];
    }
    return out;
}

fn beside_empty(grid: art.Grid, x: i32, y: i32) bool {
    return grid.get(x - 1, y) == 0 or grid.get(x + 1, y) == 0 or
        grid.get(x, y - 1) == 0 or grid.get(x, y + 1) == 0;
}

// a ground's tiles in the order of grounds.zig run_tile
fn run_of(arena: std.mem.Allocator, land: art.Grid, look: pack.grounds.Look) !art.Grid {
    const run = try art.Grid.init(arena, @as(usize, look.tiles()) * tile, tile);
    var left: usize = 0;
    for (pack.grounds.edges) |shape| {
        const parts = try cut(arena, land, rect_of(shape.of));
        const fill = try painted(arena, land, look.fills[shape.fill(look.fills.len)]);
        for (parts.px, fill.px, 0..) |part, under, i| {
            run.px[i / tile * run.w + left + i % tile] = try edge_px(look.edge, part, under);
        }
        left += tile;
    }
    for ([_][]const pack.Piece.Paint{ look.fills, look.rare }) |list| {
        for ([_]bool{ false, true }) |mirrored| for (list) |paint| {
            const fill = try painted(arena, land, paint);
            for (fill.px, 0..) |color, i| {
                const x = if (mirrored) tile - 1 - i % tile else i % tile;
                run.px[i / tile * run.w + left + x] = color;
            }
            left += tile;
        };
    }
    return run;
}

fn edge_px(edge: pack.grounds.Edge, drawn: u8, under: u8) !u8 {
    const part = pack.grounds.Edge.part;
    const color: palette.Color = switch (@as(palette.Color, @fromBackingInt(@intCast(drawn)))) {
        .clear => .clear,
        part.fill, part.second => return under,
        part.border => edge.border orelse return under,
        part.outside => edge.outside,
        part.blade_foot => edge.blade_foot,
        part.blade => edge.blade,
        .ink, .wine, .red, .lime, .purple, .pink, .sky, .peach, .snow => return error.NotAnEdgePart,
    };
    return @backingInt(color);
}

// the crown over the trunk, both in the middle, the feet on the last row; the trunk is navy where
// the crown would lie `shade_px` lower, its ink stays ink
fn joined(arena: std.mem.Allocator, land: art.Grid, tree: pack.Tree) !art.Grid {
    const plain: pack.Piece.Paint = .{ .of = tree.crown.part.of, .swaps = &.{} };
    const crown_piece = try painted(arena, land, tree.look orelse plain);
    const crown = try boxed(arena, crown_piece, tree.crown.part.box);
    const trunk_piece = try cut(arena, land, rect_of(tree.trunk.of));
    const trunk = try boxed(arena, trunk_piece, tree.trunk.box);

    const w, const h = tree.size();
    const out = try art.Grid.init(
        arena,
        std.mem.alignForward(usize, w, tile),
        std.mem.alignForward(usize, h, tile),
    );
    const left = (out.w - w) / 2;
    const top = out.h - h;
    const crown_x = left + (w - crown.w) / 2;
    lay(out, trunk, left + (w - trunk.w) / 2, out.h - trunk.h);
    for (crown.px, 0..) |color, i| {
        if (color == 0) continue;
        const y = top + pack.Tree.shade_px + i / crown.w;
        const under = &out.px[y * out.w + crown_x + i % crown.w];
        if (under.* > @backingInt(palette.Color.ink)) under.* = @backingInt(palette.Color.navy);
    }
    lay(out, crown, crown_x, top);
    return out;
}

fn boxed(arena: std.mem.Allocator, piece: art.Grid, box: [4]u8) !art.Grid {
    const x, const y, const w, const h = box;
    const out = try cut(arena, piece, .{ .x = x, .y = y, .w = w, .h = h });
    const clear = std.mem.count(u8, piece.px, &.{0}) - std.mem.count(u8, out.px, &.{0});
    if (clear != piece.px.len - out.px.len) return error.TreePartOutsideItsBox;
    return out;
}

fn lay(under: art.Grid, over: art.Grid, left: usize, top: usize) void {
    for (over.px, 0..) |color, i| {
        if (color != 0) under.px[(top + i / over.w) * under.w + left + i % over.w] = color;
    }
}
