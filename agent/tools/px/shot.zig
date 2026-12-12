//! px shot commands: shot strips, rasterized frames and normals under drawn pixels

const std = @import("std");
const png = @import("png");
const palette = @import("palette");
const raster = @import("raster.zig");
const Ctx = @import("Ctx.zig");
const px_sheet = @import("sheet.zig");
const patch = @import("patch.zig");
const args = @import("args.zig");
const art = @import("art");
const image = @import("image");
const render = @import("raster/render.zig");
const Shot = @import("raster/Shot.zig");
const materials = @import("raster/materials.zig");
const structure = @import("raster/structure.zig");

// FIXME: "shot" means two things in one file: a blender kit's camera shot (raster.Shot, px
// raster, rasterize, patch) and game screenshots cut into strips (px shots, ppm_crop): the
// screenshot command its own file, the ppm reader gone with shots as png (main.zig FIXME);
// Canvas here is one more pixel buffer (move onto art.Grid) and turned_anchor repeats each
// case of Grid.turned: beside it in Grid.zig
const Canvas = struct { px: []u8, row: usize, cell_w: usize, cell_h: usize };

const Paste = struct {
    mark: []const u8,
    grid: art.Grid,
    ax: f32,
    ay: f32,
    frames: u64 = std.math.maxInt(u64),
};

const max_pastes = 8;

const max_textures = 8;

fn texture_of(gpa: std.mem.Allocator, mat: u8, grid: art.Grid) !render.Texture {
    var count: [palette.rgb.len]usize = @splat(0);
    for (grid.px) |color| if (color != 0 and color < count.len) {
        count[color] += 1;
    };
    var rank: [palette.rgb.len]i8 = @splat(0);
    for (1..count.len) |a| for (1..count.len) |b| {
        if (count[a] > 0 and count[b] > 0 and art.grade.luma[b] < art.grade.luma[a]) rank[a] += 1;
    };
    const common = rank[std.mem.indexOfMax(usize, &count)];
    const step = try gpa.alloc(i8, grid.px.len);
    for (grid.px, step) |color, *out| {
        out.* = if (color == 0 or color >= count.len) 0 else rank[color] - common;
    }
    return .{ .mat = mat, .w = grid.w, .h = grid.h, .step = step };
}

fn turned_anchor(w: usize, h: usize, ax: f32, ay: f32, t: art.Grid.Turn) [2]f32 {
    const fw: f32 = @floatFromInt(w);
    const fh: f32 = @floatFromInt(h);
    return switch (t) {
        .r90 => .{ fh - ay, ax },
        .r180 => .{ fw - ax, fh - ay },
        .r270 => .{ ay, fw - ax },
        .flip => .{ fw - ax, ay },
    };
}

fn frame_set(csv: []const u8) !u64 {
    var set: u64 = 0;
    var it = std.mem.tokenizeScalar(u8, csv, ',');
    while (it.next()) |f| {
        const i = try art.cli.number(usize, f);
        if (i >= 64) return error.BadPaste;
        set |= @as(u64, 1) << @intCast(i);
    }
    return set;
}

fn paste_part(
    canvas: Canvas,
    frame_index: usize,
    paste: Paste,
    mark: Shot.Mark,
    pad: f32,
    flash: bool,
) void {
    const origin_x: isize = @intFromFloat(@round(mark.x + pad - paste.ax));
    const origin_y: isize = @intFromFloat(@round(mark.y - paste.ay));
    for (0..paste.grid.h) |y| for (0..paste.grid.w) |x| {
        const value = paste.grid.at(x, y);
        const dest_x = origin_x + @as(isize, @intCast(x));
        const dest_y = origin_y + @as(isize, @intCast(y));
        if (value == 0 or dest_x < 0 or dest_y < 0) continue;
        if (dest_x >= canvas.cell_w or dest_y >= canvas.cell_h) continue;
        const col = frame_index * canvas.cell_w + @as(usize, @intCast(dest_x));
        const at = @as(usize, @intCast(dest_y)) * canvas.row + col;
        canvas.px[at] = if (flash and value != materials.ink) materials.snow else value;
    };
}

test "turned anchor: the chin under a head turned a quarter sits at its left edge" {
    const a = turned_anchor(16, 11, 8, 11, .r90);
    try std.testing.expectEqual([2]f32{ 0, 8 }, a);
    try std.testing.expectEqual([2]f32{ 8, 0 }, turned_anchor(16, 11, 8, 11, .r180));
    try std.testing.expectEqual([2]f32{ 11, 8 }, turned_anchor(16, 11, 8, 11, .r270));
    try std.testing.expectEqual(@as(u64, 0b1010), try frame_set("1,3"));
}

// room over the figure: the cell grows by `add` px at the top, the figure stays on its ground
fn grow_up(shot: *Shot, add: usize) void {
    const dy: f32 = @floatFromInt(add);
    for (shot.tris) |tris| for (tris) |*tri| for (&tri.v) |*vertex| {
        vertex.y += dy;
    };
    for (shot.marks) |marks| for (marks) |*mark| {
        mark.y += dy;
    };
    if (shot.ground) |*ground| ground[1] += dy;
    shot.h += add;
}

fn raster_shot(
    ctx: *Ctx,
    text: []const u8,
    name: []const u8,
    words: []const []const u8,
    check: structure.Check,
    patches: bool,
) !struct {
    shot: Shot,
    grid: art.Grid,
    relief: ?[]render.Relief = null,
} {
    var shot = try Shot.parse(ctx.arena, text, name);
    var options: render.Options = .{ .check = check };
    var pastes: [max_pastes]Paste = undefined;
    var n_pastes: usize = 0;
    var crop: ?[2]usize = null;
    var textures: [max_textures]render.Texture = undefined;
    var n_textures: usize = 0;
    var fix: ?art.Grid = null;
    var i: usize = 0;
    while (i < words.len) : (i += 1) {
        if (std.mem.eql(u8, words[i], "patch")) {
            if (i + 1 >= words.len) return error.BadPatch;
            if (patches) fix = try ctx.grid_file(words[i + 1]);
            i += 1;
            continue;
        }
        if (std.mem.eql(u8, words[i], "tex")) {
            if (i + 2 >= words.len or n_textures == max_textures) return error.BadTex;
            const mat = materials.material_index(words[i + 1]) orelse return error.NoMaterial;
            textures[n_textures] = try texture_of(ctx.arena, mat, try ctx.grid_file(words[i + 2]));
            n_textures += 1;
            i += 2;
            continue;
        }
        if (std.mem.eql(u8, words[i], "flash")) options.flash = true;
        if (std.mem.eql(u8, words[i], "nolines")) options.lines = false;
        if (std.mem.eql(u8, words[i], "relief")) {
            options.relief = try ctx.arena.alloc(render.Relief, shot.w * shot.tris.len * shot.h);
        }
        if (std.mem.eql(u8, words[i], "wide")) {
            if (i + 1 >= words.len) return error.BadWide;
            const px_wide = try art.cli.number(usize, words[i + 1]) * art.Grid.tile_px;
            if (px_wide < shot.w or (px_wide - shot.w) % 2 != 0) return error.BadWide;
            options.pad = (px_wide - shot.w) / 2;
            i += 1;
        }
        if (std.mem.eql(u8, words[i], "tall")) {
            if (i + 1 >= words.len) return error.BadTall;
            const px_tall = try art.cli.number(usize, words[i + 1]) * art.Grid.tile_px;
            if (px_tall < shot.h) return error.BadTall;
            grow_up(&shot, px_tall - shot.h);
            i += 1;
        }
        if (std.mem.eql(u8, words[i], "cell")) {
            if (i + 2 >= words.len) return error.BadCell;
            crop = .{
                try art.cli.number(usize, words[i + 1]),
                try art.cli.number(usize, words[i + 2]),
            };
            i += 2;
        }
        if (std.mem.eql(u8, words[i], "paste")) {
            if (i + 4 >= words.len or n_pastes == max_pastes) return error.BadPaste;
            var paste: Paste = .{
                .mark = words[i + 1],
                .grid = try ctx.grid_file(words[i + 2]),
                .ax = try std.fmt.parseFloat(f32, words[i + 3]),
                .ay = try std.fmt.parseFloat(f32, words[i + 4]),
            };
            i += 4;
            while (i + 2 < words.len) {
                if (std.mem.eql(u8, words[i + 1], "turn")) {
                    const way = words[i + 2];
                    const kind = std.meta.stringToEnum(
                        art.Grid.Turn,
                        way,
                    ) orelse return error.BadPaste;
                    const size = paste.grid;
                    const anchor = turned_anchor(size.w, size.h, paste.ax, paste.ay, kind);
                    paste.grid = try art.Grid.turned(ctx.arena, paste.grid, kind);
                    paste.ax, paste.ay = anchor;
                } else if (std.mem.eql(u8, words[i + 1], "frames")) {
                    paste.frames = try frame_set(words[i + 2]);
                } else break;
                i += 2;
            }
            pastes[n_pastes] = paste;
            n_pastes += 1;
        }
    }
    options.tex = textures[0..n_textures];
    const px = try render.render(ctx.arena, shot, options);
    const cell_w = shot.w + 2 * options.pad;
    const row = cell_w * shot.tris.len;
    const canvas: Canvas = .{ .px = px, .row = row, .cell_w = cell_w, .cell_h = shot.h };
    const pad: f32 = @floatFromInt(options.pad);
    for (pastes[0..n_pastes]) |paste| for (shot.marks, 0..) |frame_marks, frame| {
        for (frame_marks) |mark| {
            const on = frame < 64 and paste.frames >> @intCast(frame) & 1 == 1;
            if (!on or !std.mem.eql(u8, mark.key, paste.mark)) continue;
            paste_part(canvas, frame, paste, mark, pad, options.flash);
        }
    };
    const full: art.Grid = .{ .w = row, .h = shot.h, .px = px };
    if (crop != null and options.pad != 0) return error.BadCell;
    if (options.relief != null and (crop != null or options.pad != 0)) return error.BadRelief;
    const grid = if (crop) |crop_size| try cell_crop(ctx.arena, full, shot, crop_size) else full;
    if (fix) |hand| _ = try patch.apply(grid, hand);
    return .{ .shot = shot, .grid = grid, .relief = options.relief };
}

fn cell_crop(
    gpa: std.mem.Allocator,
    grid: art.Grid,
    shot: Shot,
    crop_size: [2]usize,
) !art.Grid {
    if (crop_size[0] > shot.w or crop_size[1] > shot.h) return error.BadCell;
    if ((shot.w - crop_size[0]) % 2 != 0) return error.BadCell;
    const frames = shot.tris.len;
    const x0 = (shot.w - crop_size[0]) / 2;
    const y0 = shot.h - crop_size[1];
    const w = crop_size[0] * frames;
    const out: art.Grid = .{ .w = w, .h = crop_size[1], .px = try gpa.alloc(u8, w * crop_size[1]) };
    for (0..frames) |f| for (0..crop_size[1]) |y| for (0..crop_size[0]) |x| {
        out.px[y * out.w + f * crop_size[0] + x] = grid.at(f * shot.w + x0 + x, y0 + y);
    };
    return out;
}

test "texture of a grid: steps by brightness around the most common color, clear is 0" {
    var px = [_]u8{ 5, 2, 5, 7, 0, 5 };
    const t = try texture_of(std.testing.allocator, 3, .{ .w = 3, .h = 2, .px = &px });
    defer std.testing.allocator.free(t.step);
    try std.testing.expectEqualSlices(i8, &.{ 0, -1, 0, 1, 0, 0 }, t.step);
}

test "cell crop: centered across, bottom aligned, per frame" {
    const gpa = std.testing.allocator;
    var px: [2 * 4 * 3]u8 = undefined;
    for (&px, 0..) |*p, i| p.* = @intCast(i);
    var tris: [2][]Shot.Tri = .{ &.{}, &.{} };
    const shot: Shot = .{ .w = 4, .h = 3, .tris = &tris, .marks = &.{} };
    const g = try cell_crop(gpa, .{ .w = 8, .h = 3, .px = &px }, shot, .{ 2, 2 });
    defer gpa.free(g.px);
    try std.testing.expectEqualSlices(u8, &.{ 9, 10, 13, 14, 17, 18, 21, 22 }, g.px);
}

fn ppm_crop(ppm: []const u8, at: [2]usize, size: [2]usize, strip: png.Rgba, x0: usize) !void {
    var fields: [4]usize = undefined;
    var i: usize = 0;
    for (&fields, 0..) |*f, k| {
        while (i < ppm.len and std.ascii.isWhitespace(ppm[i])) i += 1;
        const start = i;
        while (i < ppm.len and !std.ascii.isWhitespace(ppm[i])) i += 1;
        const word = ppm[start..i];
        if (k == 0 and !std.mem.eql(u8, word, "P6")) return error.NotPpm;
        f.* = if (k == 0) 0 else try std.fmt.parseInt(usize, word, 10);
    }
    i += 1;
    const w = fields[1];
    const h = fields[2];
    if (fields[3] != 255 or ppm.len < i + w * h * 3) return error.NotPpm;
    for (0..size[1]) |y| for (0..size[0]) |x| {
        const sx = at[0] + x;
        const sy = at[1] + y;
        const dest = strip.at(x0 + x, y);
        if (sx >= w or sy >= h) {
            dest.* = .{ 0, 0, 0, 0 };
            continue;
        }
        const src = ppm[i + (sy * w + sx) * 3 ..][0..3];
        dest.* = .{ src[0], src[1], src[2], 255 };
    };
}

test "shots: a ppm crop lands at its column, outside the frame clear" {
    const ppm = "P6\n2 2\n255\n" ++ [_]u8{ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 };
    var px: [2 * 2 * 2 * 4]u8 = undefined;
    const strip: png.Rgba = .{ .w = 4, .h = 2, .px = &px };
    try ppm_crop(ppm, .{ 1, 1 }, .{ 2, 2 }, strip, 2);
    try std.testing.expectEqualSlices(u8, &.{ 10, 11, 12, 255 }, strip.at(2, 0));
    try std.testing.expectEqualSlices(u8, &.{ 0, 0, 0, 0 }, strip.at(3, 1));
    @memset(&px, 7);
    try ppm_crop(ppm, .{ 0, 1 }, .{ 2, 1 }, strip, 0);
    try std.testing.expectEqualSlices(u8, &.{ 7, 8, 9, 255 }, strip.at(0, 0));
    try std.testing.expectEqualSlices(u8, &.{ 7, 7, 7, 7 }, strip.at(0, 1));
    const p5 = "P5\n1 1\n255\n\x00";
    try std.testing.expectError(error.NotPpm, ppm_crop(p5, .{ 0, 0 }, .{ 1, 1 }, strip, 0));
}

pub fn shots_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    const cwd = std.Io.Dir.cwd();
    if (words.len < 6) return error.Usage;
    const at = [2]usize{ try art.cli.number(usize, words[1]), try art.cli.number(usize, words[2]) };
    const by = std.mem.indexOfScalar(u8, words[3], 'x');
    const size = if (by) |k|
        [2]usize{
            try art.cli.number(usize, words[3][0..k]),
            try art.cli.number(usize, words[3][k + 1 ..]),
        }
    else
        @as([2]usize, @splat(try art.cli.number(usize, words[3])));
    const zoom = try art.cli.number(usize, words[4]);
    const frames = words[5..];
    const strip: png.Rgba = .{
        .w = @intCast(size[0] * frames.len),
        .h = @intCast(size[1]),
        .px = try arena.alloc(u8, size[0] * size[1] * frames.len * 4),
    };
    for (frames, 0..) |path, f| {
        const ppm = try cwd.readFileAlloc(io, path, arena, .unlimited);
        try ppm_crop(ppm, at, size, strip, f * size[0]);
    }
    const big: png.Rgba = .{
        .w = strip.w * @as(u32, @intCast(zoom)),
        .h = strip.h * @as(u32, @intCast(zoom)),
        .px = try arena.alloc(u8, strip.px.len * zoom * zoom),
    };
    for (0..big.h) |y| for (0..big.w) |x| {
        big.at(x, y).* = strip.at(x / zoom, y / zoom).*;
    };
    try image.file.write_png(io, arena, words[0], big);
    try out.print("wrote {s} {d}x{d}\n", .{ words[0], big.w, big.h });
    return;
}

pub fn raster_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    const cwd = std.Io.Dir.cwd();
    if (words.len < 2) return error.Usage;
    const text = try cwd.readFileAlloc(io, words[0], arena, .unlimited);
    var problems: std.ArrayList(structure.Problem) = .empty;
    const result = try raster_shot(ctx, text, words[1], words[2..], .{ .into = &problems }, true);
    for (result.shot.marks, 0..) |frame_marks, frame| for (frame_marks) |mark| {
        try out.print("# mark {s} {d} {d:.1} {d:.1} {d:.0}\n", .{
            mark.key, frame, mark.x + art.overlay.x, mark.y + art.overlay.y, mark.ang,
        });
    };
    try px_sheet.print_legend(out);
    try art.Grid.print(out, result.grid);
    if (problems.items.len == 0) return;
    try out.flush();
    structure.print(problems.items, result.shot.parts);
    return error.Structure;
}

const SpecLine = struct { shot: []const u8, x: usize, y: usize, opts: []const []const u8 };

fn spec_lines(arena: std.mem.Allocator, spec: []const u8) ![]SpecLine {
    var list: std.ArrayList(SpecLine) = .empty;
    var lines = std.mem.tokenizeScalar(u8, spec, '\n');
    while (lines.next()) |line| {
        const t = std.mem.trim(u8, line, " \r");
        if (t.len == 0 or t[0] == '#') continue;
        var fields_list: std.ArrayList([]const u8) = .empty;
        var it = std.mem.tokenizeScalar(u8, t, ' ');
        while (it.next()) |word| try fields_list.append(arena, word);
        const fields = fields_list.items;
        if (fields.len < 3) return error.BadSpecLine;
        var opts = fields[3..];
        var shift: [2]usize = .{ 0, 0 };
        if (opts.len >= 3 and std.mem.eql(u8, opts[0], "shift")) {
            shift = .{ try art.cli.number(usize, opts[1]), try art.cli.number(usize, opts[2]) };
            opts = opts[3..];
        }
        try list.append(arena, .{
            .shot = fields[0],
            .x = try art.cli.number(usize, fields[1]) * art.Grid.tile_px + shift[0],
            .y = try art.cli.number(usize, fields[2]) * art.Grid.tile_px + shift[1],
            .opts = opts,
        });
    }
    return list.items;
}

pub fn rasterize_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    const cwd = std.Io.Dir.cwd();
    if (words.len != 2) return error.Usage;
    const text = try cwd.readFileAlloc(io, words[0], arena, .unlimited);
    const spec = try cwd.readFileAlloc(io, words[1], arena, .unlimited);
    const lines = try spec_lines(arena, spec);
    var maps: ?[2]png.Rgba = null;
    for (lines) |line| {
        const result = try raster_shot(ctx, text, line.shot, line.opts, .fail, true);
        try px_sheet.write(try ctx.sheet(), line.x, line.y, result.grid);
        if (result.relief) |relief| {
            if (maps == null) {
                const elevation = try image.file.read_png(io, arena, px_sheet.elevation_path);
                const normals = try image.file.read_png(io, arena, px_sheet.normals_path);
                maps = .{ elevation, normals };
            }
            try px_sheet.write_relief(maps.?, line.x, line.y, result.grid.w, relief);
        }
    }
    if (maps) |m| for ([_][]const u8{
        px_sheet.elevation_path,
        px_sheet.normals_path,
    }, m) |path, img| {
        try image.file.write_png(io, arena, path, img);
    };
    try ctx.save_sheet();
    try out.print("rasterized {d} shots into the sheet\n", .{lines.len});
}

fn painted_later(later: []const SpecLine, grids: []const art.Grid, x: usize, y: usize) bool {
    for (later, grids) |line, grid| {
        const in_x = x >= line.x and x < line.x + grid.w;
        if (in_x and y >= line.y and y < line.y + grid.h) return true;
    }
    return false;
}

/// Run with the export the sheet was rasterized from: a re-export's tie flips would be recorded.
pub fn patch_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    const cwd = std.Io.Dir.cwd();
    if (words.len != 3) return error.Usage;
    const text = try cwd.readFileAlloc(io, words[0], arena, .unlimited);
    const spec = try cwd.readFileAlloc(io, words[1], arena, .unlimited);
    const lines = try spec_lines(arena, spec);
    const grids = try arena.alloc(art.Grid, lines.len);
    for (lines, grids) |line, *grid| {
        grid.* = (try raster_shot(ctx, text, line.shot, line.opts, .off, false)).grid;
    }
    try cwd.createDirPath(io, words[2]);
    const img = try ctx.sheet();
    var total: usize = 0;
    for (lines, grids, 0..) |line, raw, i| {
        const owned = try arena.alloc(bool, raw.px.len);
        for (0..raw.h) |y| for (0..raw.w) |x| {
            const sx = line.x + x;
            owned[y * raw.w + x] = !painted_later(lines[i + 1 ..], grids[i + 1 ..], sx, line.y + y);
        };
        const rect: args.Rect = .{ .x = line.x, .y = line.y, .w = raw.w, .h = raw.h };
        const rec = try patch.diff(arena, raw, try px_sheet.read(arena, img, rect), owned);
        if (rec.n == 0) continue;
        const path = try std.fmt.allocPrint(arena, "{s}/{s}_{d}_{d}.txt", .{
            words[2], line.shot, line.x, line.y,
        });
        var data: std.Io.Writer.Allocating = .init(arena);
        try data.writer.print("# hand fixes over {s} at px {d},{d}: {d} px, ? keeps it\n", .{
            line.shot, line.x, line.y, rec.n,
        });
        try art.Grid.print(&data.writer, rec.fix);
        try cwd.writeFile(io, .{ .sub_path = path, .data = data.written() });
        try out.print("{s} {d} px: put patch {s} on its spec line\n", .{ line.shot, rec.n, path });
        total += rec.n;
    }
    try out.print("{d} hand px recorded over {d} spec lines\n", .{ total, lines.len });
}
