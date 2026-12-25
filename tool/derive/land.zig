//! the land page: assets/land.png and what the build makes of it, painted, edged and joined

const std = @import("std");
const png = @import("png");
const art = @import("art");
const image = @import("image");
const palette = @import("palette");
const pack = @import("land_pack");
const flat_normals = @import("flat_normals.zig");

// the pieces of each bridge in the order they are laid
const laid = blk: {
    var out: [pack.span.all.len][]const pack.span.Laid = undefined;
    for (&out, pack.span.all) |*pieces, one| pieces.* = one.pieces();
    break :blk out;
};
const stands = blk: {
    var out: [pack.span.all.len]?pack.span.Arch.Stand = undefined;
    for (&out, pack.span.all) |*at, one| at.* = if (one.kind == .arch) one.stand() else null;
    break :blk out;
};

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
            .paint => |paint| try painted(arena, land, heights, paint),
            .ground => |ground| try run_of(arena, land, heights, pack.grounds.looks.get(ground)),
            .tree => |tree| try joined(arena, land, heights, tree),
            .water => |which| try river_of(arena, land, heights, which),
        };
        try put(page.sheet, grid, rect);
        if (one.at.flat) flat_normals.flatten(page.sheet, page.normals, rect);
        switch (one.made) {
            .paint => |paint| {
                const from = rect_of(paint.of);
                copy(heights, from, page.elevation, rect, paint.mirrored);
            },
            .ground, .tree, .water => {},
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

fn copy(from: png.Rgba, rect: art.Rect, to: png.Rgba, at: art.Rect, mirrored: bool) void {
    for (0..rect.h) |y| for (0..rect.w) |x| {
        const to_x = if (mirrored) rect.w - 1 - x else x;
        to.at(at.x + to_x, at.y + y).* = from.at(rect.x + x, rect.y + y).*;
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
fn painted(
    arena: std.mem.Allocator,
    land: art.Grid,
    heights: png.Rgba,
    paint: pack.Piece.Paint,
) !art.Grid {
    const from = try cut(arena, land, rect_of(paint.of));
    var to: [palette.rgb.len]u8 = std.simd.iota(u8, palette.rgb.len);
    for (paint.swaps) |swap| to[@backingInt(swap[0])] = @backingInt(swap[1]);
    const out = try art.Grid.init(arena, from.w, from.h);
    for (out.px, from.px, 0..) |*px, color, i| {
        const kept = paint.outline and color == @backingInt(palette.Color.ink) and
            beside_empty(from, @intCast(i % from.w), @intCast(i / from.w));
        px.* = if (kept) color else to[color];
    }
    const right, const down = paint.moved;
    for (0..out.h) |y| std.mem.rotate(u8, out.px[y * out.w ..][0..out.w], out.w - right);
    std.mem.rotate(u8, out.px, out.px.len - @as(usize, down) * out.w);
    if (paint.high) |high| {
        const fill: pack.Piece.Paint = .{ .of = high.ground, .swaps = high.swaps };
        const ground = try painted(arena, land, heights, fill);
        lay_high(out, ground, heights, rect_of(paint.of), high);
    }
    if (paint.mirrored) for (0..out.h) |y| std.mem.reverse(u8, out.px[y * out.w ..][0..out.w]);
    if (paint.behind) |behind| {
        const before = try cut(arena, land, rect_of(behind.of));
        hide(out, before, heights, paint, behind);
    }
    return out;
}

// where two pieces meet the higher px is seen
fn hide(
    out: art.Grid,
    before: art.Grid,
    heights: png.Rgba,
    paint: pack.Piece.Paint,
    behind: pack.Piece.Behind,
) void {
    const own = rect_of(paint.of);
    const other = rect_of(behind.of);
    for (behind.y..@min(out.h, behind.y + before.h)) |y| {
        for (behind.x..@min(out.w, behind.x + before.w)) |x| {
            const at = [2]usize{ x - behind.x, y - behind.y };
            if (before.px[at[1] * before.w + at[0]] == 0) continue;
            const own_x = if (paint.mirrored) out.w - 1 - x else x;
            const high = heights.at(other.x + at[0], other.y + at[1])[0];
            if (high > heights.at(own.x + own_x, own.y + y)[0]) out.px[y * out.w + x] = 0;
        }
    }
}

// the high land's ground in the clear px that are its own
fn lay_high(
    piece: art.Grid,
    ground: art.Grid,
    heights: png.Rgba,
    rect: art.Rect,
    high: pack.Piece.High,
) void {
    for (0..piece.h) |y| {
        const row = piece.px[y * piece.w ..][0..piece.w];
        const rock_end = if (std.mem.lastIndexOfNone(u8, row, &.{0})) |last| last + 1 else 0;
        for (row, 0..) |*px, x| {
            const is_high = switch (high.where) {
                .given => heights.at(rect.x + x, rect.y + y)[3] != 0,
                .right_of_rock => x >= rock_end,
            };
            if (px.* == 0 and is_high) px.* = ground.at(x % ground.w, y % ground.h);
        }
    }
}

fn beside_empty(grid: art.Grid, x: i32, y: i32) bool {
    return grid.get(x - 1, y) == 0 or grid.get(x + 1, y) == 0 or
        grid.get(x, y - 1) == 0 or grid.get(x, y + 1) == 0;
}

// a ground's tiles in the order of grounds.zig run_tile
fn run_of(
    arena: std.mem.Allocator,
    land: art.Grid,
    heights: png.Rgba,
    look: pack.grounds.Look,
) !art.Grid {
    const run = try art.Grid.init(arena, @as(usize, look.tiles()) * tile, tile);
    var left: usize = 0;
    for (pack.grounds.edges) |shape| {
        const parts = try cut(arena, land, rect_of(shape.of));
        const fill = try painted(arena, land, heights, look.fills[shape.fill(look.fills.len)]);
        for (parts.px, fill.px, 0..) |part, under, i| {
            run.px[i / tile * run.w + left + i % tile] = try edge_px(look.edge, part, under);
        }
        left += tile;
    }
    for ([_][]const pack.Piece.Paint{ look.fills, look.rare }) |list| {
        for ([_]bool{ false, true }) |mirrored| for (list) |paint| {
            const fill = try painted(arena, land, heights, paint);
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
fn joined(
    arena: std.mem.Allocator,
    land: art.Grid,
    heights: png.Rgba,
    tree: pack.Tree,
) !art.Grid {
    const plain: pack.Piece.Paint = .{ .of = tree.crown.part.of, .swaps = &.{} };
    const crown_piece = try painted(arena, land, heights, tree.look orelse plain);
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

// a px of a bridge's river: what the build finds of the bridge there
const River = struct {
    // the image in it, and ten times how high what it shows stands: the lowest is seen
    image: palette.Color = .clear,
    near: i32 = std.math.maxInt(i32),
    // a piece stands here, a piece's shade falls here
    stands: bool = false,
    cast: bool = false,
};

// a bridge's image and shade, a frame beside the other; the river's other px stay clear
// (agent/workfiles/art/world/bridge.txt "water", bridge.py class Land)
fn river_of(arena: std.mem.Allocator, land: art.Grid, heights: png.Rgba, which: usize) !art.Grid {
    const bridge = pack.span.all[which];
    const ground = try ground_of(arena, land, heights, bridge.water);
    const river = try arena.alloc(River, ground.px.len);
    @memset(river, .{});
    for (laid[which]) |one| try throw(arena, land, heights, bridge, one, ground, river);

    const out = try art.Grid.init(arena, bridge.frames() * @as(usize, ground.w), ground.h);
    for (0..bridge.frames()) |frame| for (ground.px, river, 0..) |under, px, i| {
        if (!is_water(under)) continue;
        const x = i % ground.w;
        const y = i / ground.w;
        const at: InWater = .{
            .x = @intCast(x),
            .y = @intCast(y),
            .far = @as(i32, @intCast(y)) - first_row(bridge, stands[which]),
            .frame = @intCast(frame),
            .frames = bridge.frames(),
        };
        const from = std.math.clamp(at.x + at.wave(), 0, @as(i32, @intCast(ground.w)) - 1);
        const shown = river[y * ground.w + @as(usize, @intCast(from))].image;
        const map_x = at.x + @as(i32, bridge.water.x) * tile;
        const way: ?Way = if (stands[which]) |stand| .at(bridge.kind.arch, stand, map_x) else null;
        const is_shaded = switch (bridge.shade()) {
            .way => way.?.shades(at.far),
            .cast => px.cast and !px.stands,
        };
        const hole = if (bridge.image()) |of| of.hole else 0;
        const is_dark = hole > 0 and way.?.is_in_hole(hole, at.far);
        // in the opening itself the dark lies still: through an image its dashes would blink
        const is_opening = is_dark and at.far <= 0;
        const is_image = shown != .clear and !at.is_open() and !is_opening;
        const dimmed = if (is_shaded) @backingInt(palette.ramps[under].down) else under;
        const open = if (is_dark) in_hole(under, at) else dimmed;
        const color = if (is_image) @backingInt(shown) else open;
        // in shade every px is the picture's: a shadow on the map's own would show through it
        const is_drawn = color != under or is_shaded or is_dark;
        if (is_drawn) out.px[y * out.w + frame * ground.w + x] = color;
    };
    return out;
}

// the px of the map's river tiles, clear where it lies at none of a tile's corners
fn ground_of(
    arena: std.mem.Allocator,
    land: art.Grid,
    heights: png.Rgba,
    water: pack.span.Water,
) !art.Grid {
    const run = try run_of(arena, land, heights, pack.grounds.looks.get(.pool));
    const out = try art.Grid.init(
        arena,
        @as(usize, water.wide()) * tile,
        @as(usize, water.high()) * tile,
    );
    for (0..water.high()) |y| for (0..water.wide()) |x| {
        const map = [2]u32{ @intCast(water.x + x), @intCast(water.y + y) };
        const at = pack.grounds.run_tile(.pool, map[0], map[1], water.corners(x, y)) orelse
            continue;
        const part = try cut(arena, run, .tiles(at, 0, 1, 1));
        lay(out, part, x * tile, y * tile);
    };
    return out;
}

// the dark under a round arch: the river's dashes light on it, further out the ripples' lines
fn in_hole(under: u8, at: InWater) u8 {
    const is_dash = under == @backingInt(palette.Color.blue);
    const is_light = if (at.far > 0) at.is_line() else is_dash;
    return @backingInt(if (is_light) palette.Color.blue else palette.Color.navy);
}

fn is_water(color: u8) bool {
    return color == @backingInt(palette.Color.blue) or color == @backingInt(palette.Color.sky);
}

// one piece's image and shade into the river
fn throw(
    arena: std.mem.Allocator,
    land: art.Grid,
    heights: png.Rgba,
    bridge: pack.span.Bridge,
    one: pack.span.Laid,
    ground: art.Grid,
    river: []River,
) !void {
    const rect = rect_of(one.paint.of);
    const drawn = try cut(arena, land, rect);
    const piece = try painted(arena, land, heights, .{
        .of = one.paint.of,
        .swaps = one.paint.swaps,
    });
    var part: art.Rect = .{ .x = 0, .y = 0, .w = rect.w, .h = rect.h };
    if (one.cut) |strip| part = if (strip.along)
        .tiles(strip.first, 0, strip.count, one.paint.of.h)
    else
        .tiles(0, strip.first, one.paint.of.w, strip.count);

    const left = one.x - @as(i32, bridge.water.x) * tile;
    const top = one.y - @as(i32, bridge.water.y) * tile;
    const is_mirrored = one.mirrored != one.paint.mirrored;
    const is_flat = one.paint.of.flat;
    for (0..part.h) |j| for (0..part.w) |i| {
        const from_x = part.x + if (is_mirrored) part.w - 1 - i else i;
        const from_y = part.y + j;
        const color: palette.Color = @fromBackingInt(@intCast(piece.at(from_x, from_y)));
        const high: i32 = heights.at(rect.x + from_x, rect.y + from_y)[0];
        if (color == .clear or high == 0) continue;
        const x = left + @as(i32, @intCast(i));
        const y = top + @as(i32, @intCast(j));
        switch (bridge.shade()) {
            .way => {},
            .cast => |by| if (by.flats or !is_flat) {
                if (try px_at(river, ground, x, y)) |to| to.stands = true;
                if (try px_at(river, ground, x + by.x, y + by.y)) |to| to.cast = true;
            },
        }
        const seen = bridge.image() orelse continue;
        const own: palette.Color = @fromBackingInt(@intCast(drawn.at(from_x, from_y)));
        const is_dry = !is_flat and std.mem.indexOfScalar(palette.Color, seen.dry, own) != null;
        if (color == .ink or is_dry) continue;
        // twice: a slope leaves no gap between its px
        for ([_]i32{ 0, 1 }) |up| {
            const to = try px_at(river, ground, x, y + 2 * high + seen.down - up) orelse continue;
            const near = 10 * high + 6 * up;
            if (near > to.near or (near == to.near and is_flat)) continue;
            to.near = near;
            // of what he walks on the river sees the dark underside
            to.image = if (is_flat) .navy else dim(color);
        }
    };
}

// null: over dry land, or north of the picture, where the bridge itself lies over it
fn px_at(river: []River, ground: art.Grid, x: i32, y: i32) !?*River {
    if (y < 0) return null;
    const in_x: usize = @intCast(std.math.clamp(x, 0, @as(i32, @intCast(ground.w)) - 1));
    const in_y: usize = @intCast(@min(y, @as(i32, @intCast(ground.h)) - 1));
    if (!is_water(ground.at(in_x, in_y))) return null;
    if (in_x != x or in_y != y) {
        std.log.err("land: a bridge's image or shade ends {d},{d} px outside its picture of " ++
            "{d} x {d}: it needs more tiles (art/land/span.zig water)", .{
            x, y, ground.w, ground.h,
        });
        return error.RiverTooSmall;
    }
    return &river[in_y * ground.w + in_x];
}

/// a colour seen in the water
fn dim(color: palette.Color) palette.Color {
    return switch (color) {
        .clear, .ink, .navy, .red, .rust, .orange => |same| same,
        .wine, .green, .purple, .blue => .navy,
        .lime => .green,
        .sand => .orange,
        .pink => .purple,
        .peach => .pink,
        .sky => .blue,
        .snow => .sky,
    };
}

// the row of the picture where the bridge's south side stands in the river
fn first_row(bridge: pack.span.Bridge, stand: ?pack.span.Arch.Stand) i32 {
    const row = switch (bridge.kind) {
        .arch => |arch| stand.?.point[1] + arch.deck.south,
        .planks => |runs| row: {
            var top = runs[0].y0;
            for (runs[1..]) |run| top = @min(top, run.y0);
            break :row @as(i32, bridge.box.y) * tile + top - 4;
        },
    };
    return row - @as(i32, bridge.water.y) * tile;
}

// the way over a column of the river
const Way = struct {
    deck: pack.span.Deck,
    // px from its nearer end, and from the round of its hole's middle
    in: i32,
    aside: i32,

    fn at(arch: pack.span.Arch, stand: pack.span.Arch.Stand, x: i32) Way {
        const in = @min(x - stand.west, stand.east - x);
        const half = @divExact(arch.east - arch.west, 2);
        return .{ .deck = arch.deck, .in = in, .aside = @max(0, half - in) };
    }

    // `far`: rows south of its south side
    fn shades(way: Way, far: i32) bool {
        const north = way.deck.north - way.deck.south;
        const high = way.deck.high(@floatFromInt(way.in));
        return way.in > 6 and far > north and @as(f32, @floatFromInt(far)) < high * 0.22;
    }

    fn is_in_hole(way: Way, hole: i32, far: i32) bool {
        const aside = @as(f32, @floatFromInt(way.aside)) + 0.5;
        const under: f32 = @floatFromInt(@max(0, far));
        const radius: f32 = @floatFromInt(hole);
        return far > -way.deck.south and std.math.hypot(aside, under) < radius;
    }
};

// a px of the picture in a frame; the frames go round without a jump
const InWater = struct {
    x: i32,
    y: i32,
    // rows south of the bridge: there the ripples pull its image apart
    far: i32,
    frame: i32,
    frames: i32,

    /// px a row is moved
    fn wave(at: InWater) i32 {
        const turn = @as(f32, @floatFromInt(at.frame)) * std.math.tau /
            @as(f32, @floatFromInt(at.frames));
        const most = std.math.clamp(@as(f32, @floatFromInt(at.far + 8)) / 20, 0, 1);
        return @intFromFloat(
            @round(1.4 * @sin(@as(f32, @floatFromInt(at.y)) * 0.55 + turn) * most),
        );
    }

    /// a row without an image, two rows further south each frame
    fn is_line(at: InWater) bool {
        return @mod(3 * at.y + 2 * at.frame, 2 * at.frames) == 0;
    }

    /// no image here: the river shows
    fn is_open(at: InWater) bool {
        const aside = 2 * @min(at.frame, at.frames - at.frame);
        const dash = @mod(5 * at.y + 3 * @divFloor(at.x + aside, 9), 11);
        const part = std.math.clamp(@as(f32, @floatFromInt(at.far)) / 60, 0, 1);
        return at.is_line() or @as(f32, @floatFromInt(dash)) < 1 + 4 * part;
    }
};
