//! film strips of animation frames: onion skin and the frames on grass at 2x and 1x

const std = @import("std");
const palette = @import("palette");

const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const px_sheet = @import("sheet.zig");
const view = @import("view.zig");
const art = @import("art");
const image = @import("image");

// the film's frame backdrop and the gaps between frames: palette colors like every px
const backdrop = @backingInt(palette.Color.navy);
const gap = @backingInt(palette.Color.ink);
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

// what shows behind a frame's clear px: the backdrop, the frame before on a checker of its own
// colors (the onion skin), or the grass tile repeated
const Backdrop = union(enum) { plain, onion: art.Grid, grass: []const u8 };

// a frame scaled up at x, y of the film
fn show(out: art.Grid, frame: art.Grid, x: usize, y: usize, scale: usize, behind: Backdrop) void {
    for (0..frame.h * scale) |j| for (0..frame.w * scale) |i| {
        const frame_x = i / scale;
        const frame_y = j / scale;
        const index = frame_y * frame.w + frame_x;
        var color: u8 = backdrop;
        switch (behind) {
            .plain => {},
            .grass => |tile| color = tile[(frame_y % 16) * 16 + frame_x % 16],
            .onion => |before| if ((frame_x + frame_y) % 2 == 0 and before.px[index] != 0) {
                color = before.px[index];
            },
        }
        if (frame.px[index] != 0) color = frame.px[index];
        if (x + i < out.w and y + j < out.h) out.px[(y + j) * out.w + x + i] = color;
    };
}

pub fn strips(
    gpa: std.mem.Allocator,
    grid: art.Grid,
    cell_w: usize,
    cell_h: usize,
    ground: []const u8,
    scale: usize,
) !art.Grid {
    const columns = grid.w / cell_w;
    const rows = grid.h / cell_h;
    const band_w = columns * (cell_w * scale + gap_px);
    const strip_h = 2 * (cell_h * scale + gap_px) + cell_h * 2 + gap_px + cell_h + 3 * gap_px;
    const out = try art.Grid.init(gpa, band_w, rows * strip_h);
    @memset(out.px, gap);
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
            show(out, frame, origin_x, origin_y, scale, .plain);
            const onion_y = origin_y + cell_h * scale + gap_px;
            show(out, frame, origin_x, onion_y, scale, .{ .onion = before });
            const zoom_y = origin_y + 2 * (cell_h * scale + gap_px);
            show(out, frame, column * cell_w * 2, zoom_y, 2, .{ .grass = ground });
            const small_y = zoom_y + cell_h * 2 + gap_px;
            show(out, frame, column * cell_w, small_y, 1, .{ .grass = ground });
        }
    }
    return out;
}

const default_scale = 6;

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    var rest: []const []const u8 = &.{};
    const grid = try ctx.area(words, &rest);
    if (rest.len < 3) return error.Usage;
    const ground = try px_sheet.read(ctx.arena, try ctx.read_sheet(), art.Rect.tiles(1, 0, 1, 1));
    const scale = if (rest.len > 3) try art.cli.number(usize, rest[3]) else default_scale;
    const cell_w = try art.cli.number(usize, rest[0]);
    const cell_h = try art.cli.number(usize, rest[1]);
    const strip = try strips(ctx.arena, grid, cell_w, cell_h, ground.px, scale);
    const preview = try view.preview(ctx.arena, strip, 1, 1);
    try image.file.write_png(ctx.io, ctx.arena, rest[2], preview);
    try out.print("wrote {s} {d}x{d}\n", .{ rest[2], preview.w, preview.h });
}

test "film: the onion skin is the frame before on a checker, the rest the backdrop" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var line: usize = 0;
    const strip = try art.Grid.parse(gpa,
        \\rr..
        \\rr..
    , &line);
    const grass: [16 * 16]u8 = @splat(@backingInt(palette.Color.green));
    const out = try strips(gpa, strip, 2, 2, &grass, 1);
    const onion_y = 2 + gap_px;
    const second_x = 2 + gap_px;
    const red = @backingInt(palette.Color.red);
    try std.testing.expectEqual(red, out.at(second_x, onion_y));
    try std.testing.expectEqual(backdrop, out.at(second_x + 1, onion_y));
    try std.testing.expectEqual(red, out.at(second_x + 1, onion_y + 1));
    try std.testing.expectEqual(backdrop, out.at(second_x, 0));
    try std.testing.expectEqual(gap, out.at(2, 0));
}

pub const commands = [_]PxCommand{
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
