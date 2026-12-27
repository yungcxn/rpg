//! px shot commands: shot strips, rasterized frames and normals under drawn pixels

const std = @import("std");
const png = @import("png");
const palette = @import("palette");
const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const px_sheet = @import("sheet.zig");
const patch = @import("patch.zig");
const px_args = @import("args.zig");
const art = @import("art");
const image = @import("image");
const render = @import("raster/render.zig");
const Shot = @import("raster/Shot.zig");
const Material = @import("raster/Material.zig");
const fault = @import("raster/fault.zig");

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

fn frame_set(csv: []const u8) !u64 {
    var set: u64 = 0;
    var words = std.mem.tokenizeScalar(u8, csv, ',');
    while (words.next()) |f| {
        const i = try art.cli.number(usize, f);
        if (i >= 64) return error.BadPaste;
        set |= @as(u64, 1) << @intCast(i);
    }
    return set;
}

// a px of a pasted part that shines: of a color that does, or the glint right beside one
fn burns(grid: art.Grid, glyphs: []const u8, x: usize, y: usize) bool {
    const own = struct {
        fn at(g: art.Grid, of: []const u8, column: usize, row: usize) bool {
            if (column >= g.w or row >= g.h) return false;
            return std.mem.indexOfScalar(u8, of, art.Grid.glyphs[g.at(column, row)]) != null;
        }
    }.at;
    if (own(grid, glyphs, x, y)) return true;
    if (grid.at(x, y) != Material.snow) return false;
    return own(grid, glyphs, x -% 1, y) or own(grid, glyphs, x + 1, y) or
        own(grid, glyphs, x, y -% 1) or own(grid, glyphs, x, y + 1);
}

test "burning: a lens and its glint shine, a white eye elsewhere does not" {
    const color = art.Grid.glyph_index;
    var px = [_]u8{ color('W').?, color('k').?, color('W').?, color('s').?, color('o').? };
    const face: art.Grid = .{ .w = 5, .h = 1, .px = &px };
    const shines = [_]bool{ false, false, true, true, false };
    for (shines, 0..) |wanted, x| try std.testing.expectEqual(wanted, burns(face, "s", x, 0));
    for (0..5) |x| try std.testing.expect(!burns(face, ".", x, 0));
}

// a pasted part on its frame's cell of the strip, clipped to the cell
fn paste_part(
    strip: art.Grid,
    cell_w: usize,
    frame_index: usize,
    paste: Paste,
    mark: Shot.Mark,
    pad: f32,
    options: render.Options,
) void {
    const origin_x: isize = @intFromFloat(@round(mark.x + pad - paste.ax));
    const origin_y: isize = @intFromFloat(@round(mark.y - paste.ay));
    for (0..paste.grid.h) |y| for (0..paste.grid.w) |x| {
        const value = paste.grid.at(x, y);
        const dest_x = origin_x + @as(isize, @intCast(x));
        const dest_y = origin_y + @as(isize, @intCast(y));
        if (value == 0 or dest_x < 0 or dest_y < 0) continue;
        if (dest_x >= cell_w or dest_y >= strip.h) continue;
        const col = frame_index * cell_w + @as(usize, @intCast(dest_x));
        const at = @as(usize, @intCast(dest_y)) * strip.w + col;
        if (options.burning) |glyphs| {
            const shines = !options.flash and burns(paste.grid, glyphs, x, y);
            strip.px[at] = if (shines) value else 0;
            continue;
        }
        strip.px[at] = if (options.flash and value != Material.ink) Material.snow else value;
    };
}

test "frame set: a paste's frames as bits" {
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
    check: fault.Check,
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
            const mat =
                Material.index_of(words[i + 1]) orelse return error.NoMaterial;
            textures[n_textures] = try texture_of(ctx.arena, mat, try ctx.grid_file(words[i + 2]));
            n_textures += 1;
            i += 2;
            continue;
        }
        if (std.mem.eql(u8, words[i], "flash")) options.flash = true;
        if (std.mem.eql(u8, words[i], "nolines")) options.lines = false;
        if (std.mem.eql(u8, words[i], "burning")) {
            if (i + 1 >= words.len) return error.BadBurning;
            options.burning = words[i + 1];
            i += 1;
        }
        if (std.mem.eql(u8, words[i], "relief")) {
            options.relief = try ctx.arena.alloc(
                render.Relief,
                shot.w * shot.tris.len * shot.h,
            );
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
                    const anchor = art.Grid.turned_point(
                        size.w,
                        size.h,
                        .{ paste.ax, paste.ay },
                        kind,
                    );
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
    const px = try render.pixels(ctx.arena, shot, options);
    const cell_w = shot.w + 2 * options.pad;
    const full: art.Grid = .{ .w = cell_w * shot.tris.len, .h = shot.h, .px = px };
    const pad: f32 = @floatFromInt(options.pad);
    for (pastes[0..n_pastes]) |paste| for (shot.marks, 0..) |frame_marks, frame| {
        for (frame_marks) |mark| {
            const on = frame < 64 and paste.frames >> @intCast(frame) & 1 == 1;
            if (!on or !std.mem.eql(u8, mark.key, paste.mark)) continue;
            paste_part(full, cell_w, frame, paste, mark, pad, options);
        }
    };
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

pub fn raster_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    const cwd = std.Io.Dir.cwd();
    if (words.len < 2) return error.Usage;
    const text = try cwd.readFileAlloc(io, words[0], arena, .unlimited);
    var problems: std.ArrayList(fault.Problem) = .empty;
    const result = try raster_shot(ctx, text, words[1], words[2..], .{ .into = &problems }, true);
    for (result.shot.marks, 0..) |frame_marks, frame| for (frame_marks) |mark| {
        try Shot.MarkLine.print(
            out,
            mark,
            frame,
            mark.x + art.overlay.x,
            mark.y + art.overlay.y,
        );
    };
    try px_sheet.print_legend(out);
    try art.Grid.print(out, result.grid);
    if (problems.items.len == 0) return;
    try out.flush();
    fault.print(problems.items, result.shot.parts);
    return error.Structure;
}

// a glow line: its shot is the light parts alone, kept where the body line's px show them, the
// shimmer `on` px in 3 beside them (kb/design/weapons.txt Ebur)
const Halo = struct { body: []const u8, on: u8 };

const SpecLine = struct {
    shot: []const u8,
    x: usize,
    y: usize,
    opts: []const []const u8,
    halo: ?Halo = null,
};

const halo_color = @backingInt(palette.Color.sand);

// the light px the body shows and the shimmer around them, its px on per 3 by the cell's x + y
// and the frame
fn halo(light: art.Grid, body: art.Grid, cell_w: usize, on: u8) void {
    const lit = struct {
        fn at(l: art.Grid, b: art.Grid, x: usize, y: usize) bool {
            return l.at(x, y) != 0 and l.at(x, y) == b.at(x, y);
        }
    }.at;
    for (0..light.h) |y| for (0..light.w) |x| {
        const out = &light.px[y * light.w + x];
        if (lit(light, body, x, y)) continue;
        out.* = 0;
        const frame = x / cell_w;
        if (body.at(x, y) != 0 or (x % cell_w + y + frame) % 3 >= on) continue;
        const left = x % cell_w > 0 and lit(light, body, x - 1, y);
        const right = (x + 1) % cell_w > 0 and lit(light, body, x + 1, y);
        const up = y > 0 and lit(light, body, x, y - 1);
        const down = y + 1 < light.h and lit(light, body, x, y + 1);
        if (left or right or up or down) out.* = halo_color;
    };
}

test "halo: the light the body shows, the shimmer beside it, nothing past the cell" {
    // two 3 px cells; the body hides the light at (2, 0)
    var light_px = [_]u8{ 0, 9, 9, 0, 9, 0 };
    var body_px = [_]u8{ 0, 9, 4, 0, 9, 0 };
    const light: art.Grid = .{ .w = 6, .h = 1, .px = &light_px };
    halo(light, .{ .w = 6, .h = 1, .px = &body_px }, 3, 3);
    const want = [_]u8{ halo_color, 9, 0, halo_color, 9, halo_color };
    try std.testing.expectEqualSlices(u8, &want, &light_px);
}

fn spec_lines(arena: std.mem.Allocator, spec: []const u8) ![]SpecLine {
    var list: std.ArrayList(SpecLine) = .empty;
    var lines = std.mem.tokenizeScalar(u8, spec, '\n');
    while (lines.next()) |line| {
        const t = std.mem.trim(u8, line, " \r");
        if (t.len == 0 or t[0] == '#') continue;
        var fields_list: std.ArrayList([]const u8) = .empty;
        var words = std.mem.tokenizeScalar(u8, t, ' ');
        while (words.next()) |word| try fields_list.append(arena, word);
        const fields = fields_list.items;
        if (fields.len < 3) return error.BadSpecLine;
        var opts = fields[3..];
        var shift: [2]usize = .{ 0, 0 };
        if (opts.len >= 3 and std.mem.eql(u8, opts[0], "shift")) {
            shift = .{ try art.cli.number(usize, opts[1]), try art.cli.number(usize, opts[2]) };
            opts = opts[3..];
        }
        var glow: ?Halo = null;
        if (opts.len >= 3 and std.mem.eql(u8, opts[0], "halo")) {
            glow = .{ .body = opts[1], .on = try art.cli.number(u8, opts[2]) };
            opts = opts[3..];
        }
        try list.append(arena, .{
            .shot = fields[0],
            .x = try art.cli.number(usize, fields[1]) * art.Grid.tile_px + shift[0],
            .y = try art.cli.number(usize, fields[2]) * art.Grid.tile_px + shift[1],
            .opts = opts,
            .halo = glow,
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
        try glow_over(ctx, lines, line, result.grid, result.shot.tris.len);
        try px_sheet.write(try ctx.read_sheet(), line.x, line.y, result.grid);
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

// a halo line's light against its body line, read off the sheet where that line put it
fn glow_over(
    ctx: *Ctx,
    lines: []const SpecLine,
    line: SpecLine,
    grid: art.Grid,
    frames: usize,
) !void {
    const glow = line.halo orelse return;
    const body_line = for (lines) |other| {
        if (std.mem.eql(u8, other.shot, glow.body)) break other;
    } else return error.NoHaloBody;
    const rect: art.Rect = .{ .x = body_line.x, .y = body_line.y, .w = grid.w, .h = grid.h };
    halo(grid, try px_sheet.read(ctx.arena, try ctx.read_sheet(), rect), grid.w / frames, glow.on);
}

fn painted_later(later: []const SpecLine, grids: []const art.Grid, x: usize, y: usize) bool {
    for (later, grids) |line, grid| {
        const in_x = x >= line.x and x < line.x + grid.w;
        if (in_x and y >= line.y and y < line.y + grid.h) return true;
    }
    return false;
}

/// run with the export the sheet was rasterized from: a re-export's tie flips would be recorded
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
        const result = try raster_shot(ctx, text, line.shot, line.opts, .off, false);
        try glow_over(ctx, lines, line, result.grid, result.shot.tris.len);
        grid.* = result.grid;
    }
    try cwd.createDirPath(io, words[2]);
    const img = try ctx.read_sheet();
    var total: usize = 0;
    for (lines, grids, 0..) |line, raw, i| {
        const owned = try arena.alloc(bool, raw.px.len);
        for (0..raw.h) |y| for (0..raw.w) |x| {
            const sx = line.x + x;
            owned[y * raw.w + x] = !painted_later(lines[i + 1 ..], grids[i + 1 ..], sx, line.y + y);
        };
        const rect: art.Rect = .{ .x = line.x, .y = line.y, .w = raw.w, .h = raw.h };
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

pub const commands = [_]PxCommand{
    .{
        .name = "rasterize",
        .args = "<file.tri> <spec>",
        .help =
        \\render and put many shots: spec lines `<shot> <tx> <ty> [shift <px> <px>] [halo
        \\<body shot> <on>] [raster options]`; patch <file> lays a recorded hand fix over the
        \\render (px patch); halo: the shot is a light mask, kept where the body line (put
        \\before it) shows it, a shimmer of <on> px in 3 beside it
        ,
        .run = rasterize_command,
    },
    .{
        .name = "patch",
        .args = "<file.tri> <spec> <dir>",
        .help =
        \\record the hand fixes on the sheet: per spec line the px that differ from its render
        \\(no patch) into <dir>/<shot>_<x>_<y>.txt, ? keeps the render; run it with the export
        \\the sheet came from (a re-export's flipped ties would be recorded as fixes)
        ,
        .run = patch_command,
    },
    .{
        .name = "raster",
        .args = "<file.tri> <shot> [flash] [nolines] [burning <glyphs>] [wide <tiles>] " ++
            "[tall <tiles>] [cell <w> <h>] [paste <mark> <grid> <ax> <ay> " ++
            "[turn <r90|r180|r270|flip>] [frames <i,..>]]...",
        .help =
        \\print a shot's frames side by side, rendered from posed triangles
        \\(agent/workfiles/blender/export.py, see agent/tool/px/raster/); `# mark` lines give
        \\the marks per frame in sword overlay px (body + 16, 8); paste: a drawn part (a head) over
        \\every frame with the mark (or the listed ones), its px ax,ay on it, turned as px turn
        \\does; up to 8; wide: a cell <tiles> wide, the figure in its middle (a pose past the
        \\export's cell keeps its outline); tall: the cell <tiles> high, the room added on top (the
        \\figure stays on its ground); cell: frames cut to a smaller cell on the same ground point
        \\(a big export), not with wide; [tex <material> <grid>]...: the grid (the user's pixels)
        \\laid over the material in screen space, its colors as steps on the rendered band (up to
        \\8); [relief]: with rasterize also each px's height and normal into the elevation and
        \\normal maps (a house stamp); burning: only the px that shine by themselves, where the
        \\picture shows them: a material's that burns (Material.zig), a pasted part's of these
        \\colors (. for none) with the glint beside them
        ,
        .run = raster_command,
    },
};
