// build step: the menu atlas png (big art for the menu, own image beside the sheet) -> colors
// file, the same texel format as the sheet's: 4 bit palette indices, 8 pixels per u32.
// usage: menu <menu.png> <menu.bin>
const std = @import("std");
const sheet = @import("sheet.zig");

pub fn main(init: std.process.Init) !void {
    const argv = try init.minimal.args.toSlice(init.arena.allocator());
    if (argv.len != 3) return error.Usage;
    const gpa = init.gpa;
    const img = try sheet.load(init.io, gpa, argv[1]);
    defer gpa.free(img.px);
    const colors = sheet.pack_colors(gpa, img) catch |err| {
        std.log.err("{s}: {s}", .{ argv[1], @errorName(err) });
        return err;
    };
    defer gpa.free(colors.texels);
    try sheet.write(init.io, argv[2], colors);
}

test "the menu atlas is in the palette and fits a sprite" {
    const gpa = std.testing.allocator;
    const bytes = @embedFile("menu_png");
    const img = try @import("png.zig").decode(gpa, bytes);
    defer gpa.free(img.px);
    const colors = try sheet.pack_colors(gpa, img);
    defer gpa.free(colors.texels);
    try std.testing.expectEqual(img.w / 8, colors.w_texels);
    try std.testing.expect(img.w % sheet.tile_px == 0 and img.h % sheet.tile_px == 0);
    var seen: u16 = 0;
    for (colors.texels) |t| for (0..8) |k| {
        seen |= @as(u16, 1) << @intCast(t >> @intCast(k * 4) & 15);
    };
    try std.testing.expect(seen & 1 != 0 and @popCount(seen) > 8);
}
