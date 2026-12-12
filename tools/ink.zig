//! build step: the baked sheet's ink per tile and pixel column (layout: art/base/ink.zig)

// usage: ink <colors.bin> <ink.bin>
const std = @import("std");
const blob = @import("blob");
const ink = @import("ink_layout");

// FIXME: the colors.bin layout (u32 w_texels, u32 h, 8 pixels of 4 bits per u32) is spelled a
// third time here (header_bytes, pixels_per_word, Sheet.pixel, the test's set) after
// sheet.zig's writer and src/game/art/base/sheet.zig's blob_pixel: one texel layout file the
// writer, this tool and the game import, as ink_layout and spots_layout already are
const pixels_per_word = 8;
const header_bytes = 8;

const Sheet = struct {
    w_texels: usize,
    h: usize,
    bytes: []const u8,

    fn of(bytes: []const u8) !Sheet {
        if (bytes.len < header_bytes) return error.Short;
        const w = std.mem.readInt(u32, bytes[0..4], .little);
        const h = std.mem.readInt(u32, bytes[4..8], .little);
        if (bytes.len != header_bytes + w * h * 4) return error.Size;
        if (w * pixels_per_word % ink.tile_px != 0 or h % ink.tile_px != 0) return error.NotTiles;
        return .{ .w_texels = w, .h = h, .bytes = bytes };
    }

    fn pixel(s: Sheet, x: usize, y: usize) u8 {
        const offset = header_bytes + (y * s.w_texels + x / pixels_per_word) * 4;
        const word = std.mem.readInt(u32, s.bytes[offset..][0..4], .little);
        return @intCast(word >> @intCast(x % pixels_per_word * 4) & 0xf);
    }
};

pub fn bake(gpa: std.mem.Allocator, sheet_bytes: []const u8) ![]u8 {
    const s = try Sheet.of(sheet_bytes);
    const tiles_w = s.w_texels * pixels_per_word / ink.tile_px;
    const tiles_h = s.h / ink.tile_px;
    // FIXME: a hand made blob (header struct with the stamp, raw column bytes appended): the one
    // blob format everywhere else is with_stamp plus read; a struct with tiles and columns
    // slices would drop art/base/ink.zig's offset math and get the round trip check spots.zig has
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(gpa);
    const header: ink.Header = .{
        .stamp = blob.stamp(ink.Layout),
        .tiles_w = @intCast(tiles_w),
        .tiles_h = @intCast(tiles_h),
    };
    try blob.write(gpa, &out, header);
    std.debug.assert(out.items.len == ink.header_bytes);
    for (0..tiles_h) |ty| for (0..tiles_w) |tx| {
        var t: ink.Tile = .{
            .x0 = ink.tile_px,
            .x1 = 0,
            .y0 = ink.tile_px,
            .y1 = 0,
            .bright_w = 0,
        };
        for (0..ink.tile_px) |y| for (0..ink.tile_px) |x| {
            const p = s.pixel(tx * ink.tile_px + x, ty * ink.tile_px + y);
            const xb: u8 = @intCast(x);
            const yb: u8 = @intCast(y);
            if (p > 1) t.bright_w = @max(t.bright_w, xb + 1);
            if (p == 0) continue;
            t.x0 = @min(t.x0, xb);
            t.x1 = @max(t.x1, xb + 1);
            t.y0 = @min(t.y0, yb);
            t.y1 = @max(t.y1, yb + 1);
        };
        try blob.write(gpa, &out, t);
    };
    for (0..tiles_h) |ty| for (0..tiles_w * ink.tile_px) |x| {
        const top: u8 = for (0..ink.tile_px) |y| {
            if (s.pixel(x, ty * ink.tile_px + y) != 0) break @intCast(y);
        } else ink.none;
        try out.append(gpa, top);
    };
    return out.toOwnedSlice(gpa);
}

pub fn main(init: std.process.Init) !void {
    const argv = try init.minimal.args.toSlice(init.arena.allocator());
    if (argv.len != 3) return error.Usage;
    const gpa = init.arena.allocator();
    const cwd = std.Io.Dir.cwd();
    const sheet_bytes = try cwd.readFileAlloc(init.io, argv[1], gpa, .unlimited);
    try cwd.writeFile(init.io, .{ .sub_path = argv[2], .data = try bake(gpa, sheet_bytes) });
}

test "a tile's box, its bright width and the column tops" {
    const gpa = std.testing.allocator;
    var sheet: [header_bytes + 2 * 16 * 4]u8 = @splat(0);
    std.mem.writeInt(u32, sheet[0..4], 2, .little);
    std.mem.writeInt(u32, sheet[4..8], 16, .little);
    const set = struct {
        fn at(b: []u8, x: usize, y: usize, p: u32) void {
            const o = header_bytes + (y * 2 + x / 8) * 4;
            const w = std.mem.readInt(u32, b[o..][0..4], .little);
            std.mem.writeInt(u32, b[o..][0..4], w | p << @intCast(x % 8 * 4), .little);
        }
    }.at;
    set(&sheet, 3, 5, 1);
    set(&sheet, 9, 7, 2);
    const out = try bake(gpa, &sheet);
    defer gpa.free(out);
    const t = out[ink.header_bytes..][0..ink.tile_bytes];
    try std.testing.expectEqualSlices(u8, &.{ 3, 10, 5, 8, 10 }, t);
    const columns = out[ink.header_bytes + ink.tile_bytes ..];
    try std.testing.expectEqual(16, columns.len);
    try std.testing.expectEqual(5, columns[3]);
    try std.testing.expectEqual(7, columns[9]);
    try std.testing.expectEqual(ink.none, columns[0]);
    try std.testing.expectEqual(16, ink.tile_px);
}
