//! px tree: the skill tree (tree_menu.py) rendered over its baked sky into the menu atlas top

const std = @import("std");
const menu_atlas = @import("menu_atlas");
const palette = @import("palette");
const png = @import("png");
const Ctx = @import("Ctx.zig");
const Command = @import("Command.zig");
const image = @import("image");
const RasterShot = @import("raster/Shot.zig");
const raster_faults = @import("raster/faults.zig");
const raster_render = @import("raster/render.zig");

const sky = @backingInt(palette.Color.sky);
const mist = @backingInt(palette.Color.snow);
const haze_first = 612;
const haze_period = 4;

const haze = [_][haze_period]u8{
    .{ mist, sky, sky, sky },    .{ sky, sky, sky, sky },     .{ sky, sky, mist, sky },
    .{ sky, sky, sky, sky },     .{ mist, sky, mist, sky },   .{ sky, mist, sky, sky },
    .{ mist, sky, mist, sky },   .{ sky, sky, sky, mist },    .{ mist, sky, mist, sky },
    .{ sky, mist, sky, mist },   .{ mist, sky, mist, sky },   .{ sky, mist, sky, mist },
    .{ mist, mist, mist, sky },  .{ sky, mist, sky, mist },   .{ mist, sky, mist, mist },
    .{ sky, mist, sky, mist },   .{ mist, mist, mist, mist }, .{ mist, mist, sky, mist },
    .{ mist, mist, mist, mist }, .{ sky, mist, mist, mist },
};

fn sky_at(x: usize, y: usize) u8 {
    if (y < haze_first) return sky;
    if (y >= haze_first + haze.len) return mist;
    return haze[y - haze_first][x % haze_period];
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) anyerror!void {
    if (words.len < 1) return error.Usage;
    const arena = ctx.arena;
    const text = try std.Io.Dir.cwd().readFileAlloc(ctx.io, words[0], arena, .unlimited);
    const path = if (words.len > 1) words[1] else "assets/menu.png";
    const shot = try RasterShot.parse(arena, text, "tree");
    const fits = shot.w == menu_atlas.w and shot.h == menu_atlas.tree_h;
    if (!fits or shot.tris.len != 1) return error.BadCell;
    var problems: std.ArrayList(raster_faults.Problem) = .empty;
    const px = try raster_render.render(arena, shot, .{ .check = .{ .into = &problems } });
    if (problems.items.len != 0) {
        try out.flush();
        raster_faults.print(problems.items, shot.parts);
        return error.Structure;
    }
    const img = try image.file.read_png(ctx.io, arena, path);
    var changed: usize = 0;
    for (0..menu_atlas.tree_h) |y| for (0..menu_atlas.w) |x| {
        const index = px[y * menu_atlas.w + x];
        const now = image.palette.rgba_of(if (index == 0) sky_at(x, y) else index);
        const was = img.at(x, y);
        if (!std.mem.eql(u8, was, &now)) changed += 1;
        was.* = now;
    };
    try image.file.write_png(ctx.io, arena, path, img);
    try out.print("wrote {s}: tree rows 0..{d}, {d} px changed\n", .{
        path, menu_atlas.tree_h, changed,
    });
}

test "sky is blue above the haze, mist below, and mixes in between" {
    try std.testing.expectEqual(@as(u8, sky), sky_at(7, 0));
    try std.testing.expectEqual(@as(u8, sky), sky_at(7, haze_first - 1));
    try std.testing.expectEqual(@as(u8, mist), sky_at(7, haze_first + haze.len));
    try std.testing.expectEqual(@as(u8, mist), sky_at(0, haze_first));
    try std.testing.expectEqual(@as(u8, sky), sky_at(1, haze_first));
    try std.testing.expectEqual(sky_at(3, haze_first + 5), sky_at(7, haze_first + 5));
}

pub const commands = [_]Command{
    .{
        .name = "tree",
        .args = "<tree.tri> [atlas.png]",
        .help =
        \\render the skill tree (tree_menu.py) over its sky into the menu atlas rows 0..720
        ,
        .run = command,
    },
};
