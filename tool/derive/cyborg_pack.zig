//! the cyborg pack: his bodies of levels 2 and 3 into the store, a table from the sheet's tiles

const std = @import("std");
const art = @import("art");
const blob = @import("blob");
const png = @import("png");
const image = @import("image");
const palette = @import("palette");
const pack = @import("cyborg_pack");
const cyborg_band = @import("cyborg_band");
const BodyPacker = @import("BodyPacker.zig");
const afterimage = @import("afterimage.zig");

const arm_band = pack.arm_band;
const tile_px = art.Grid.tile_px;
const cell_px = arm_band.cell * tile_px;

/// a png of assets/cyborg/worn
pub const Source = struct {
    level: usize,
    /// null: the drawn band
    band: ?arm_band.Band,
    /// only what shines by itself of the picture of the same name
    burning: bool,
    img: png.Rgba,

    /// `<arm>_<level>.png`, `base_<level>.png`, either with `_burning` after the level
    pub fn named(path: []const u8, img: png.Rgba) !Source {
        const whole = std.fs.path.stem(path);
        const stem = std.mem.cutSuffix(u8, whole, "_burning") orelse whole;
        const burning = stem.len < whole.len;
        const under = std.mem.findScalar(u8, stem, '_') orelse return error.CyborgPngName;
        const level = try std.fmt.parseInt(usize, stem[under + 1 ..], 10);
        if (level < pack.first or level > pack.levels) return error.CyborgPngName;
        const name = stem[0..under];
        if (std.mem.eql(u8, name, "base")) return .{
            .level = level,
            .band = null,
            .burning = burning,
            .img = img,
        };
        const band = arm_band.named(name) orelse return error.CyborgPngName;
        return .{ .level = level, .band = band, .burning = burning, .img = img };
    }

    fn is_of(burning: Source, source: Source) bool {
        return burning.burning and burning.level == source.level and
            std.meta.eql(burning.band, source.band);
    }
};

// the drawn band's blocks of tiles from the left (art/form/cyborg_band.zig)
const blocks = [_]arm_band.Facing{ .down, .up, .right };

// the drawn band (art/form/cyborg.zig): in a facing's block of tiles where each strip starts, its
// frames and their tiles; idle, walk, dash, hurt, its flash
const strips = [_][3]u8{
    .{ 0, 2, 2 },
    .{ 4, 6, 2 },
    .{ cyborg_band.dash_tx, 4, cyborg_band.dash_w },
    .{ 28, 1, 2 },
    .{ 30, 1, 2 },
};

const Frame = struct {
    key: u16,
    level: usize,
    placed: BodyPacker.Placed,
    burning: ?BodyPacker.Placed = null,
    mouths: pack.Mouths = @splat(pack.shut),

    fn before(_: void, a: Frame, b: Frame) bool {
        return if (a.level != b.level) a.level < b.level else a.key < b.key;
    }
};

/// the table's blob
pub fn lay(
    arena: std.mem.Allocator,
    bodies: *BodyPacker,
    sources: []const Source,
) ![]const u8 {
    var frames: std.ArrayList(Frame) = .empty;
    for (sources) |source| {
        if (source.burning) continue;
        const burning = for (sources) |other| {
            if (other.is_of(source)) break other.img;
        } else return error.CyborgBurningMissing;
        if (source.band) |band| {
            try lay_band(arena, bodies, &frames, source, burning, band);
            continue;
        }
        if (source.level == images_of) try lay_images(arena, bodies, &frames, source);
        for (blocks, 0..) |facing, block| for (strips) |strip| {
            const from, const count, const wide = strip;
            for (0..count) |frame| {
                const tx = block * cyborg_band.facing_tiles + from + frame * wide;
                const cell: art.Rect = .{
                    .x = tx * tile_px,
                    .y = 0,
                    .w = @as(usize, wide) * tile_px,
                    .h = cell_px,
                };
                const own: Frame = .{
                    .key = pack.key(.{ @intCast(tx), cyborg_band.band_row }),
                    .level = source.level,
                    .placed = try placed_in(bodies, source.img, cell) orelse
                        return error.CyborgFrameEmpty,
                    .burning = try placed_in(bodies, burning, cell),
                    .mouths = try mouths_in(burning, cell, facing, source.level),
                };
                try frames.append(arena, own);
            }
        };
    }
    return table_of(arena, frames.items);
}

fn lay_band(
    arena: std.mem.Allocator,
    bodies: *BodyPacker,
    frames: *std.ArrayList(Frame),
    source: Source,
    burning: png.Rgba,
    band: arm_band.Band,
) !void {
    for (std.enums.values(arm_band.Facing)) |facing| for (0..band.room()) |spot| {
        const at = band.at(facing, spot);
        const cell: art.Rect = .{
            .x = at[0] * cell_px,
            .y = at[1] * cell_px,
            .w = cell_px,
            .h = cell_px,
        };
        // the cells no pose fills
        const placed = try placed_in(bodies, source.img, cell) orelse continue;
        try frames.append(arena, .{
            .key = pack.key(band.tile_of(facing, spot)),
            .level = source.level,
            .placed = placed,
            .burning = try placed_in(bodies, burning, cell),
            .mouths = try mouths_in(burning, cell, facing, source.level),
        });
    };
}

// level 3 has level 2's outline, but so much of him is ink that his own would be black blots
const images_of = 2;

// his dash's afterimages at both levels, by the tiles the sheet has level 1's at
fn lay_images(
    arena: std.mem.Allocator,
    bodies: *BodyPacker,
    frames: *std.ArrayList(Frame),
    source: Source,
) !void {
    const side = afterimage.side;
    const px = try arena.alloc(u8, side * side * 4);
    const shaded: png.Rgba = .{ .w = side, .h = side, .px = px };
    for (0..cyborg_band.afterimage_ages) |age| {
        for (std.enums.values(afterimage.Facing)) |facing| {
            const from = [2]usize{ afterimage.lean_tx(facing) * tile_px, 0 };
            const own = try afterimage.Image.of(arena, source.img, from, facing, age) orelse
                return error.CyborgFrameEmpty;
            for (0..side) |y| for (0..side) |x| {
                shaded.at(x, y).* = own.at(x, y) orelse @splat(0);
            };
            const cell: art.Rect = .{ .x = 0, .y = 0, .w = side, .h = side };
            const placed = try placed_in(bodies, shaded, cell) orelse
                return error.CyborgFrameEmpty;
            const tx = afterimage.image_tx(age, facing);
            const key = pack.key(.{ @intCast(tx), cyborg_band.afterimage_row });
            for (pack.first..pack.levels + 1) |level| {
                try frames.append(arena, .{ .key = key, .level = level, .placed = placed });
            }
        }
    }
}

// a cell of the sheet stands on the middle of its lower edge
fn placed_in(bodies: *BodyPacker, img: png.Rgba, cell: art.Rect) !?BodyPacker.Placed {
    if (cell.x + cell.w > img.w or cell.y + cell.h > img.h) return error.CyborgPngSize;
    return bodies.add(img, cell, .{ @intCast(cell.w / 2), @intCast(cell.h) });
}

// the slots, the chest and the lens lie lower or before him
const mouth_low = 14;

/// the fires high on his back: px that touch are one mouth, at its middle column and top row
fn mouths_in(
    burning: png.Rgba,
    cell: art.Rect,
    facing: arm_band.Facing,
    level: usize,
) !pack.Mouths {
    var out: pack.Mouths = @splat(pack.shut);
    const pipes = level - 1;
    const middle: i32 = @intCast(cell.w / 2);
    var taken: [cell_px][cell_px]bool = @splat(@splat(false));
    var found: usize = 0;
    // from the top down: the first of a mouth is its top row
    for (0..cell.h - mouth_low + 1) |y| for (0..cell.w) |x| {
        const ahead = @as(i32, @intCast(x)) - middle;
        const behind = if (facing == .up) ahead > 0 else ahead < 0;
        if (!behind or taken[y][x] or !try is_fire(burning, cell, x, y)) continue;
        var sum: usize = 0;
        var count: usize = 0;
        var queue: [cell_px * cell_px][2]usize = undefined;
        queue[0] = .{ x, y };
        taken[y][x] = true;
        var last: usize = 1;
        while (count < last) : (count += 1) {
            const at = queue[count];
            sum += at[0];
            for (at[1] -| 1..@min(at[1] + 2, cell.h - mouth_low + 1)) |to_y| {
                for (at[0] -| 1..@min(at[0] + 2, cell.w)) |to_x| {
                    if (taken[to_y][to_x] or !try is_fire(burning, cell, to_x, to_y)) continue;
                    taken[to_y][to_x] = true;
                    queue[last] = .{ to_x, to_y };
                    last += 1;
                }
            }
        }
        if (found == pipes) continue;
        out[found] = .{
            @intCast(@as(i32, @intCast((sum + count / 2) / count)) - middle),
            @intCast(@as(i32, @intCast(y)) - @as(i32, @intCast(cell.h))),
        };
        found += 1;
    };
    return out;
}

fn is_fire(img: png.Rgba, cell: art.Rect, x: usize, y: usize) !bool {
    const px = img.at(cell.x + x, cell.y + y);
    if (px[3] == 0) return false;
    const color: palette.Color = @fromBackingInt(@intCast(try image.palette.index_of(px)));
    return color == .orange or color == .peach or color == .red;
}

fn table_of(arena: std.mem.Allocator, frames: []Frame) ![]const u8 {
    std.mem.sort(Frame, frames, {}, Frame.before);
    if (frames.len == 0 or frames.len % pack.drawn != 0) return error.CyborgFrameMissing;
    const count = frames.len / pack.drawn;
    const tile = try arena.alloc(u16, count);
    const body = try arena.alloc(u32, frames.len);
    const foot = try arena.alloc([2]i8, frames.len);
    const burning = try arena.alloc(u32, frames.len);
    const burning_foot = try arena.alloc([2]i8, frames.len);
    const mouths = try arena.alloc(pack.Mouths, frames.len);
    for (frames, 0..) |frame, i| {
        if (frame.level != pack.first + i / count) return error.CyborgFrameMissing;
        if (i < count) {
            tile[i] = frame.key;
            if (i > 0 and tile[i - 1] == frame.key) return error.CyborgTileTwice;
        } else if (tile[i % count] != frame.key) return error.CyborgFrameMissing;
        body[i] = frame.placed.body;
        foot[i] = .{ frame.placed.feet_x, frame.placed.feet_up };
        burning[i] = if (frame.burning) |own| own.body else pack.Table.cold;
        burning_foot[i] = if (frame.burning) |own| .{ own.feet_x, own.feet_up } else .{ 0, 0 };
        mouths[i] = frame.mouths;
    }
    const table: pack.Table = .{
        .tile = tile,
        .body = body,
        .foot = foot,
        .burning = burning,
        .burning_foot = burning_foot,
        .mouths = mouths,
    };
    return blob.with_stamp(arena, table);
}

test "a png's name says its band and level" {
    const t = std.testing;
    const img: png.Rgba = undefined;
    const staff = try Source.named("assets/cyborg/worn/staff_3.png", img);
    try t.expectEqual(3, staff.level);
    try t.expectEqual(arm_band.bands.get(.staff), staff.band.?);
    try t.expectEqual(null, (try Source.named("base_2.png", img)).band);
    const burning = try Source.named("staff_3_burning.png", img);
    try t.expect(burning.is_of(staff) and !staff.is_of(burning));
    try t.expect(!burning.is_of(try Source.named("staff_2.png", img)));
    try t.expectError(error.CyborgPngName, Source.named("staff_1.png", img));
    try t.expectError(error.CyborgPngName, Source.named("spoon_2.png", img));
}
