//! px tree: the skill tree (tree_menu.py) rendered over its baked sky into the menu atlas top

const std = @import("std");
const menu_atlas = @import("menu_atlas");
const palette = @import("palette");
const png = @import("png");
const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const image = @import("image");
const art = @import("art");
const Shot = @import("raster/Shot.zig");
const fault = @import("raster/fault.zig");
const render = @import("raster/render.zig");

const sky = @backingInt(palette.Color.sky);
const mist = @backingInt(palette.Color.snow);
const menu_png = "assets/menu.png";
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
    const path = if (words.len > 1) words[1] else menu_png;
    const loose = words.len > 2 and std.mem.eql(u8, words[2], "loose");
    if (loose and std.mem.eql(u8, path, menu_png)) return error.Usage;
    const shot = try Shot.parse(arena, text, "tree");
    const fits = shot.w == menu_atlas.w and shot.h == menu_atlas.tree_h;
    if (!fits or shot.tris.len != 1) return error.BadCell;
    var problems: std.ArrayList(fault.Problem) = .empty;
    const px = try render.pixels(arena, shot, .{ .check = .{ .into = &problems } });
    if (problems.items.len != 0) {
        try out.flush();
        fault.print(problems.items, shot.parts);
        if (!loose) return error.Structure;
    }
    const img = try image.file.read_png(ctx.io, arena, path);
    const signed = try with_signs(ctx, px, shot, loose);
    var changed: usize = 0;
    for (0..menu_atlas.tree_h) |y| for (0..menu_atlas.w) |x| {
        const index = signed[y * menu_atlas.w + x];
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

const sign_px = art.Grid.tile_px;
const Sign = [sign_px * sign_px]u8;

fn sign_of(sheet: png.Rgba, nth: usize) !Sign {
    var sign: Sign = undefined;
    const left = menu_atlas.sign_column(nth) * sign_px;
    for (&sign, 0..) |*color, i| {
        const y = menu_atlas.sign_row * sign_px + i / sign_px;
        color.* = try image.palette.index_of(sheet.at(left + i % sign_px, y));
    }
    return sign;
}

// the signs on their cords, each by its highest px: `sign_<weapon>` marks the cord's end
fn with_signs(ctx: *Ctx, px: []const u8, shot: Shot, loose: bool) ![]const u8 {
    const out = try ctx.arena.dupe(u8, px);
    const sheet = try ctx.read_sheet();
    var hung: usize = 0;
    for (menu_atlas.signs, 0..) |name, nth| for (shot.marks[0]) |mark| {
        if (!std.mem.startsWith(u8, mark.key, "sign_")) continue;
        if (!std.mem.eql(u8, mark.key["sign_".len..], name)) continue;
        hung += 1;
        const sign = try sign_of(sheet, nth);
        const highest = std.mem.findNone(u8, &sign, &.{0}) orelse return error.SignEmpty;
        const left = @as(usize, @intFromFloat(@round(mark.x))) - highest % sign_px;
        const top = @as(usize, @intFromFloat(@round(mark.y))) - highest / sign_px;
        for (sign, 0..) |color, i| {
            if (color != 0) out[(top + i / sign_px) * shot.w + left + i % sign_px] = color;
        }
    };
    if (hung != menu_atlas.signs.len and !loose) return error.SignMissing;
    return out;
}

test "sky is blue above the haze, mist below, and mixes in between" {
    try std.testing.expectEqual(@as(u8, sky), sky_at(7, 0));
    try std.testing.expectEqual(@as(u8, sky), sky_at(7, haze_first - 1));
    try std.testing.expectEqual(@as(u8, mist), sky_at(7, haze_first + haze.len));
    try std.testing.expectEqual(@as(u8, mist), sky_at(0, haze_first));
    try std.testing.expectEqual(@as(u8, sky), sky_at(1, haze_first));
    try std.testing.expectEqual(sky_at(3, haze_first + 5), sky_at(7, haze_first + 5));
}

pub const commands = [_]PxCommand{
    .{
        .name = "tree",
        .args = "<tree.tri> [atlas.png [loose]]",
        .help =
        \\render the skill tree (tree_menu.py) over its sky into the menu atlas rows 0..720,
        \\the cyborg's and the pirate's signs from the sheet on it;
        \\loose: a look at a failing or half a tree, in another file than the game's
        ,
        .run = command,
    },
};
