//! film strips of animation frames: onion skin and the frames on grass at 2x and 1x

const std = @import("std");
const png = @import("png");
const palette = @import("palette");

const Ctx = @import("Ctx.zig");
const Command = @import("Command.zig");
const sheet = @import("sheet.zig");
const args = @import("args.zig");
const art = @import("art");
const image = @import("image");

const background = [4]u8{ 90, 90, 90, 255 };

fn opaque_of(i: u8) [4]u8 {
    var p = image.palette.rgba_of(i);
    p[3] = 255;
    return p;
}
const gap_px = 2;

/// a strip's frame at column, row; the hole reads as clear
pub fn cell(
    gpa: std.mem.Allocator,
    grid: art.Grid,
    cell_x: usize,
    cell_y: usize,
    cell_w: usize,
    cell_h: usize,
) !art.Grid {
    const frame = try art.Grid.init(gpa, cell_w, cell_h);
    for (0..cell_h) |y| for (0..cell_w) |x| {
        const value = grid.px[(cell_y * cell_h + y) * grid.w + cell_x * cell_w + x];
        frame.px[y * cell_w + x] = if (value >= palette.rgb.len) 0 else value;
    };
    return frame;
}

// what shows behind a frame's clear px: the film's grey, the frame before mixed in at a quarter
// (an onion skin: a preview's blend, never art), or the grass tile repeated
const Backdrop = union(enum) { grey, onion: art.Grid, grass: []const u8 };

// a frame scaled up at x, y of the film (rgba: the onion mixes colors)
fn show(img: png.Rgba, frame: art.Grid, x: usize, y: usize, scale: usize, behind: Backdrop) void {
    for (0..frame.h * scale) |j| for (0..frame.w * scale) |i| {
        const index = j / scale * frame.w + i / scale;
        var value = background;
        switch (behind) {
            .grey => {},
            .grass => |tile| value = opaque_of(tile[(j / scale % 16) * 16 + i / scale % 16]),
            .onion => |before| if (before.px[index] != 0) {
                const under_rgb = opaque_of(before.px[index]);
                for (0..3) |channel| {
                    const mixed = @as(u16, under_rgb[channel]) + @as(u16, value[channel]) * 3;
                    value[channel] = @intCast(mixed / 4);
                }
            },
        }
        if (frame.px[index] != 0) value = opaque_of(frame.px[index]);
        if (x + i < img.w and y + j < img.h) img.at(x + i, y + j).* = value;
    };
}

pub fn film(
    gpa: std.mem.Allocator,
    grid: art.Grid,
    cell_w: usize,
    cell_h: usize,
    ground: []const u8,
    scale: usize,
) !png.Rgba {
    const columns = grid.w / cell_w;
    const rows = grid.h / cell_h;
    const band_w = columns * (cell_w * scale + gap_px);
    const strip_h = 2 * (cell_h * scale + gap_px) + cell_h * 2 + gap_px + cell_h + 3 * gap_px;
    const img: png.Rgba = .{
        .w = @intCast(band_w),
        .h = @intCast(rows * strip_h),
        .px = try gpa.alloc(u8, band_w * rows * strip_h * 4),
    };
    for (0..img.w * img.h) |index| img.px[index * 4 ..][0..4].* = .{ 40, 40, 48, 255 };
    const frames = try gpa.alloc(art.Grid, columns);
    for (0..rows) |row| {
        const origin_y = row * strip_h;
        for (frames, 0..) |*frame, column| frame.* = try cell(
            gpa,
            grid,
            column,
            row,
            cell_w,
            cell_h,
        );
        for (frames, 0..) |frame, column| {
            const before = frames[(column + columns - 1) % columns];
            const origin_x = column * (cell_w * scale + gap_px);
            show(img, frame, origin_x, origin_y, scale, .grey);
            const diff_y = origin_y + cell_h * scale + gap_px;
            show(img, frame, origin_x, diff_y, scale, .{ .onion = before });
            const zoom_y = origin_y + 2 * (cell_h * scale + gap_px);
            show(img, frame, column * cell_w * 2, zoom_y, 2, .{ .grass = ground });
            const small_y = zoom_y + cell_h * 2 + gap_px;
            show(img, frame, column * cell_w, small_y, 1, .{ .grass = ground });
        }
    }
    return img;
}

const default_scale = 6;

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    var rest: []const []const u8 = &.{};
    const grid = try ctx.area(words, &rest);
    if (rest.len < 3) return error.Usage;
    const ground = try sheet.read(ctx.arena, try ctx.sheet(), art.Rect.tiles(1, 0, 1, 1));
    const scale = if (rest.len > 3) try art.cli.number(usize, rest[3]) else default_scale;
    const cell_w = try art.cli.number(usize, rest[0]);
    const cell_h = try art.cli.number(usize, rest[1]);
    const p = try film(ctx.arena, grid, cell_w, cell_h, ground.px, scale);
    try image.file.write_png(ctx.io, ctx.arena, rest[2], p);
    try out.print("wrote {s} {d}x{d}\n", .{ rest[2], p.w, p.h });
}

pub const commands = [_]Command{
    .{
        .name = "film",
        .args = "<area> <cell_w> <cell_h> <out.png> [scale]",
        .help =
        \\strips (rows of cells, px sizes): frames big, onion skin, then 2x and 1x on grass as
        \\they play
        ,
        .run = command,
    },
};
