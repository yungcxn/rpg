//! film strips of animation frames: onion skin and the frames on grass at 2x and 1x
// FIXME: two things: the film strip render (px film) and the grade report (px grade only): the
// report goes to px/grade.zig, which already calls it

const std = @import("std");
const png = @import("png");
const palette = @import("palette");

const Ctx = @import("Ctx.zig");
const Sheet = @import("Sheet.zig");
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

fn cell(
    gpa: std.mem.Allocator,
    grid: art.Grid,
    cell_x: usize,
    cell_y: usize,
    cell_w: usize,
    cell_h: usize,
) ![]u8 {
    const px = try gpa.alloc(u8, cell_w * cell_h);
    for (0..cell_h) |y| for (0..cell_w) |x| {
        const value = grid.px[(cell_y * cell_h + y) * grid.w + cell_x * cell_w + x];
        px[y * cell_w + x] = if (value >= palette.rgb.len) 0 else value;
    };
    return px;
}

// FIXME: a seventh canvas (tools/FIXME.txt: one Grid with its drawing ops); blit takes nine
// args with two optional layers as modes, and cell() copies the previous frame again for
// every column: cut each cell once per row
const Canvas = struct {
    img: png.Rgba,

    fn put(self: Canvas, x: usize, y: usize, value: [4]u8) void {
        if (x < self.img.w and y < self.img.h) self.img.at(x, y).* = value;
    }

    fn blit(
        self: Canvas,
        px: []const u8,
        under: ?[]const u8,
        ground: ?[]const u8,
        cell_w: usize,
        cell_h: usize,
        origin_x: usize,
        origin_y: usize,
        scale: usize,
    ) void {
        for (0..cell_h * scale) |y| for (0..cell_w * scale) |x| {
            const index = y / scale * cell_w + x / scale;
            var value = background;
            if (ground) |ground_px| {
                value = opaque_of(ground_px[(y / scale % 16) * 16 + x / scale % 16]);
            }
            if (under) |under_px| if (under_px[index] != 0) {
                const under_rgb = opaque_of(under_px[index]);
                for (0..3) |channel| {
                    const mixed = @as(u16, under_rgb[channel]) + @as(u16, value[channel]) * 3;
                    value[channel] = @intCast(mixed / 4);
                }
            };
            if (px[index] != 0) value = opaque_of(px[index]);
            self.put(origin_x + x, origin_y + y, value);
        };
    }
};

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
    const canvas: Canvas = .{ .img = img };
    for (0..img.w * img.h) |index| img.px[index * 4 ..][0..4].* = .{ 40, 40, 48, 255 };
    for (0..rows) |row| {
        const origin_y = row * strip_h;
        for (0..columns) |column| {
            const current = try cell(gpa, grid, column, row, cell_w, cell_h);
            const before = (column + columns - 1) % columns;
            const previous = try cell(gpa, grid, before, row, cell_w, cell_h);
            const origin_x = column * (cell_w * scale + gap_px);
            canvas.blit(current, null, null, cell_w, cell_h, origin_x, origin_y, scale);
            const diff_y = origin_y + cell_h * scale + gap_px;
            canvas.blit(current, previous, null, cell_w, cell_h, origin_x, diff_y, scale);
            const zoom_y = origin_y + 2 * (cell_h * scale + gap_px);
            canvas.blit(current, null, ground, cell_w, cell_h, column * cell_w * 2, zoom_y, 2);
            const small_y = zoom_y + cell_h * 2 + gap_px;
            canvas.blit(current, null, ground, cell_w, cell_h, column * cell_w, small_y, 1);
        }
    }
    return img;
}

pub const Mode = enum { anim, props, fx };

fn report_issue(out: *std.Io.Writer, issue: art.grade.Issue) !void {
    try out.print("  -{d:<2} frame {d}: {s} ({d:.2})\n", .{
        issue.cost, issue.frame, issue.what, issue.value,
    });
}

pub fn report(
    gpa: std.mem.Allocator,
    out: *std.Io.Writer,
    grid: art.Grid,
    cell_w: usize,
    cell_h: usize,
    ground: u8,
    mode: Mode,
) !u8 {
    const limits: art.grade.Limits = if (mode == .fx) art.grade.fx_limits else .{};
    const columns = grid.w / cell_w;
    const rows = grid.h / cell_h;
    var lowest: u8 = 100;
    for (0..rows) |row| {
        var frames: std.ArrayList(art.grade.Frame) = .empty;
        var changes: std.ArrayList(art.grade.Change) = .empty;
        var issues: std.ArrayList(art.grade.Issue) = .empty;
        var previous: ?[]u8 = null;
        try out.print("strip {d}\n", .{row});
        for (0..columns) |column| {
            const px = try cell(gpa, grid, column, row, cell_w, cell_h);
            const img: art.Grid = .{ .w = cell_w, .h = cell_h, .px = px };
            const frame_grade = art.grade.frame(img);
            if (frame_grade.area == 0) continue;
            const still = try art.grade.still(gpa, img, ground);
            try out.print(
                "  f{d} px={d} colors={d} orphans={d} specks={d} edge_dark={d}/{d} " ++
                    "pillow={d:.2} lit={d:.2} contrast={d:.2} clusters={d} solid={d:.2} " ++
                    "jag={d} box={d},{d}..{d},{d} com={d:.1},{d:.1}",
                .{
                    column,
                    still.pixels,
                    still.colors,
                    still.orphans,
                    still.specks,
                    still.edge_dark,
                    still.edge,
                    still.pillow,
                    still.lit,
                    still.contrast,
                    still.clusters,
                    still.solidity,
                    still.jaggies,
                    frame_grade.left,
                    frame_grade.top,
                    frame_grade.right,
                    frame_grade.foot,
                    frame_grade.cx,
                    frame_grade.cy,
                },
            );
            if (previous) |previous_px| {
                const change = art.grade.change(
                    .{ .w = cell_w, .h = cell_h, .px = previous_px },
                    img,
                );
                try out.print(" change={d:.2} thirds={d:.2}/{d:.2}/{d:.2}", .{
                    change.ratio, change.thirds[0], change.thirds[1], change.thirds[2],
                });
                try changes.append(gpa, change);
            }
            try out.writeByte('\n');
            try art.grade.issues_still(gpa, still, limits, column, &issues);
            try frames.append(gpa, frame_grade);
            previous = px;
        }
        if (mode == .anim) {
            try art.grade.issues_motion(gpa, frames.items, changes.items, limits, &issues);
        }
        for (issues.items) |issue| try report_issue(out, issue);
        const score = art.grade.score(issues.items);
        try out.print("  score {d}\n", .{score});
        lowest = @min(lowest, score);
    }
    return lowest;
}

const default_scale = 6;

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    var rest: []const []const u8 = &.{};
    const grid = try ctx.area(words, &rest);
    if (rest.len < 3) return error.Usage;
    const ground = try Sheet.read(ctx.arena, try ctx.sheet(), args.tiles(1, 0, 1, 1));
    const scale = if (rest.len > 3) try art.cli.number(usize, rest[3]) else default_scale;
    const cell_w = try art.cli.number(usize, rest[0]);
    const cell_h = try art.cli.number(usize, rest[1]);
    const p = try film(ctx.arena, grid, cell_w, cell_h, ground.px, scale);
    try image.file.write_png(ctx.io, ctx.arena, rest[2], p);
    try out.print("wrote {s} {d}x{d}\n", .{ rest[2], p.w, p.h });
}
