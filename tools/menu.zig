//! build step: the menu atlas png to a palette index texel file

// usage: menu <menu.png> <menu.bin>
const std = @import("std");
const sheet = @import("sheet.zig");
const image = @import("image");
const art = @import("art");
const engine_shaders_layout = @import("engine:shaders/layout.zig");

pub fn main(init: std.process.Init) !void {
    const argv = try init.minimal.args.toSlice(init.arena.allocator());
    if (argv.len != 3) return error.Usage;
    const gpa = init.gpa;
    const img = try image.file.read_png(init.io, gpa, argv[1]);
    defer gpa.free(img.px);
    const colors = sheet.pack_colors(gpa, img) catch |err| {
        std.log.err("{s}: {s}", .{ argv[1], @errorName(err) });
        return err;
    };
    defer gpa.free(colors.texels);
    try sheet.write(init.io, argv[2], engine_shaders_layout.ColorTexel, colors);
}

test "the menu atlas is in the palette and fits a sprite" {
    const gpa = std.testing.allocator;
    const bytes = @embedFile("menu_png");
    const img = try image.png.decode(gpa, bytes);
    defer gpa.free(img.px);
    const colors = try sheet.pack_colors(gpa, img);
    defer gpa.free(colors.texels);
    try std.testing.expectEqual(img.w / engine_shaders_layout.color_px, colors.w_texels);
    try std.testing.expect(img.w % art.Grid.tile_px == 0 and img.h % art.Grid.tile_px == 0);
    var seen: u16 = 0;
    for (colors.texels) |t| for (0..engine_shaders_layout.color_px) |k| {
        seen |= @as(u16, 1) << @intCast(t >> @intCast(k * engine_shaders_layout.color_bits) & 15);
    };
    try std.testing.expect(seen & 1 != 0 and @popCount(seen) > 8);
}
