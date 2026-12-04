const std = @import("std");
const png = @import("png");
const palette = @import("palette");
const grade = @import("../grade.zig");
const raster = @import("../raster.zig");
const cli = @import("../cli.zig");
const image_file = @import("../image_file.zig");
const Grid = @import("../Grid.zig");
const Ctx = @import("Ctx.zig");
const Sheet = @import("Sheet.zig");
const print_legend = Sheet.print_legend;
const write_relief = Sheet.write_relief;
const overlay = @import("overlay.zig");
const overlay_x = overlay.overlay_x;
const overlay_y = overlay.overlay_y;
const turn = overlay.turn;
const Turn = Grid.Turn;
const turned = Grid.turned;
const args = @import("args.zig");
const tile_px = args.tile_px;
const write = Sheet.write;
const save = Sheet.save;
const elevation_path = Sheet.elevation_path;
const normals_path = Sheet.normals_path;

const Paste = struct {
    mark: []const u8,
    g: Grid,
    ax: f32,
    ay: f32,
    frames: u64 = std.math.maxInt(u64),
};

const max_pastes = 8;

const max_textures = 8;

fn texture_of(gpa: std.mem.Allocator, mat: u8, g: Grid) !raster.Texture {
    var count: [palette.rgb.len]usize = @splat(0);
    for (g.px) |p| if (p != 0 and p < count.len) {
        count[p] += 1;
    };
    var rank: [palette.rgb.len]i8 = @splat(0);
    for (1..count.len) |a| for (1..count.len) |b| {
        if (count[a] > 0 and count[b] > 0 and grade.luma[b] < grade.luma[a]) rank[a] += 1;
    };
    const common = rank[std.mem.indexOfMax(usize, &count)];
    const step = try gpa.alloc(i8, g.px.len);
    for (g.px, step) |p, *s| s.* = if (p == 0 or p >= count.len) 0 else rank[p] - common;
    return .{ .mat = mat, .w = g.w, .h = g.h, .step = step };
}

fn turned_anchor(w: usize, h: usize, ax: f32, ay: f32, t: Turn) [2]f32 {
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
        const i = try cli.number(usize, f);
        if (i >= 64) return error.BadPaste;
        set |= @as(u64, 1) << @intCast(i);
    }
    return set;
}

fn paste_part(
    px: []u8,
    row: usize,
    cw: usize,
    h: usize,
    f: usize,
    pa: Paste,
    m: raster.Mark,
    pad: f32,
    flash: bool,
) void {
    const ox: isize = @intFromFloat(@round(m.x + pad - pa.ax));
    const oy: isize = @intFromFloat(@round(m.y - pa.ay));
    for (0..pa.g.h) |y| for (0..pa.g.w) |x| {
        const v = pa.g.at(x, y);
        const cx = ox + @as(isize, @intCast(x));
        const cy = oy + @as(isize, @intCast(y));
        if (v == 0 or cx < 0 or cy < 0 or cx >= cw or cy >= h) continue;
        const at = @as(usize, @intCast(cy)) * row + f * cw + @as(usize, @intCast(cx));
        px[at] = if (flash and v != 1) 15 else v;
    };
}

test "turned anchor: the chin under a head turned a quarter sits at its left edge" {
    const a = turned_anchor(16, 11, 8, 11, .r90);
    try std.testing.expectEqual([2]f32{ 0, 8 }, a);
    try std.testing.expectEqual([2]f32{ 8, 0 }, turned_anchor(16, 11, 8, 11, .r180));
    try std.testing.expectEqual([2]f32{ 11, 8 }, turned_anchor(16, 11, 8, 11, .r270));
    try std.testing.expectEqual(@as(u64, 0b1010), try frame_set("1,3"));
}

fn raster_shot(c: *Ctx, text: []const u8, name: []const u8, words: []const []const u8) !struct {
    shot: raster.Shot,
    grid: Grid,
    relief: ?[]raster.Relief = null,
} {
    const shot = try raster.parse(c.arena, text, name);
    var opt: raster.Options = .{};
    var pastes: [max_pastes]Paste = undefined;
    var n_pastes: usize = 0;
    var crop: ?[2]usize = null;
    var textures: [max_textures]raster.Texture = undefined;
    var n_textures: usize = 0;
    var i: usize = 0;
    while (i < words.len) : (i += 1) {
        if (std.mem.eql(u8, words[i], "tex")) {
            if (i + 2 >= words.len or n_textures == max_textures) return error.BadTex;
            const mat = raster.material_index(words[i + 1]) orelse return error.NoMaterial;
            textures[n_textures] = try texture_of(c.arena, mat, try c.grid_file(words[i + 2]));
            n_textures += 1;
            i += 2;
            continue;
        }
        if (std.mem.eql(u8, words[i], "flash")) opt.flash = true;
        if (std.mem.eql(u8, words[i], "nolines")) opt.lines = false;
        if (std.mem.eql(u8, words[i], "relief")) {
            opt.relief = try c.arena.alloc(raster.Relief, shot.w * shot.tris.len * shot.h);
        }
        if (std.mem.eql(u8, words[i], "wide")) {
            if (i + 1 >= words.len) return error.BadWide;
            const px_wide = try cli.number(usize, words[i + 1]) * tile_px;
            if (px_wide < shot.w or (px_wide - shot.w) % 2 != 0) return error.BadWide;
            opt.pad = (px_wide - shot.w) / 2;
            i += 1;
        }
        if (std.mem.eql(u8, words[i], "cell")) {
            if (i + 2 >= words.len) return error.BadCell;
            crop = .{ try cli.number(usize, words[i + 1]), try cli.number(usize, words[i + 2]) };
            i += 2;
        }
        if (std.mem.eql(u8, words[i], "paste")) {
            if (i + 4 >= words.len or n_pastes == max_pastes) return error.BadPaste;
            var pa: Paste = .{
                .mark = words[i + 1],
                .g = try c.grid_file(words[i + 2]),
                .ax = try std.fmt.parseFloat(f32, words[i + 3]),
                .ay = try std.fmt.parseFloat(f32, words[i + 4]),
            };
            i += 4;
            while (i + 2 < words.len) {
                if (std.mem.eql(u8, words[i + 1], "turn")) {
                    const way = words[i + 2];
                    const t = std.meta.stringToEnum(Turn, way) orelse return error.BadPaste;
                    const a = turned_anchor(pa.g.w, pa.g.h, pa.ax, pa.ay, t);
                    pa.g = try turned(c.arena, pa.g, t);
                    pa.ax, pa.ay = a;
                } else if (std.mem.eql(u8, words[i + 1], "frames")) {
                    pa.frames = try frame_set(words[i + 2]);
                } else break;
                i += 2;
            }
            pastes[n_pastes] = pa;
            n_pastes += 1;
        }
    }
    opt.tex = textures[0..n_textures];
    const px = try raster.render(c.arena, shot, opt);
    const cw = shot.w + 2 * opt.pad;
    const row = cw * shot.tris.len;
    const pad: f32 = @floatFromInt(opt.pad);
    for (pastes[0..n_pastes]) |pa| for (shot.marks, 0..) |ms, f| for (ms) |m| {
        const on = f < 64 and pa.frames >> @intCast(f) & 1 == 1;
        if (!on or !std.mem.eql(u8, m.key, pa.mark)) continue;
        paste_part(px, row, cw, shot.h, f, pa, m, pad, opt.flash);
    };
    const full: Grid = .{ .w = row, .h = shot.h, .px = px };
    if (crop != null and opt.pad != 0) return error.BadCell;
    if (opt.relief != null and (crop != null or opt.pad != 0)) return error.BadRelief;
    const grid = if (crop) |cr| try cell_crop(c.arena, full, shot, cr) else full;
    return .{ .shot = shot, .grid = grid, .relief = opt.relief };
}

fn cell_crop(gpa: std.mem.Allocator, g: Grid, shot: raster.Shot, cr: [2]usize) !Grid {
    if (cr[0] > shot.w or cr[1] > shot.h or (shot.w - cr[0]) % 2 != 0) return error.BadCell;
    const frames = shot.tris.len;
    const x0 = (shot.w - cr[0]) / 2;
    const y0 = shot.h - cr[1];
    const w = cr[0] * frames;
    const out: Grid = .{ .w = w, .h = cr[1], .px = try gpa.alloc(u8, w * cr[1]) };
    for (0..frames) |f| for (0..cr[1]) |y| for (0..cr[0]) |x| {
        out.px[y * out.w + f * cr[0] + x] = g.at(f * shot.w + x0 + x, y0 + y);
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
    var tris: [2][]raster.Tri = .{ &.{}, &.{} };
    const shot: raster.Shot = .{ .w = 4, .h = 3, .tris = &tris, .marks = &.{} };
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
        const px = strip.at(x0 + x, y);
        if (sx >= w or sy >= h) {
            px.* = .{ 0, 0, 0, 0 };
            continue;
        }
        const s = ppm[i + (sy * w + sx) * 3 ..][0..3];
        px.* = .{ s[0], s[1], s[2], 255 };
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

pub fn shots_command(c: *Ctx, out: *std.Io.Writer, a: []const []const u8) !void {
    const arena = c.arena;
    const io = c.io;
    const cwd = std.Io.Dir.cwd();
    if (a.len < 6) return args.usage(out);
    const at = [2]usize{ try cli.number(usize, a[1]), try cli.number(usize, a[2]) };
    const by = std.mem.indexOfScalar(u8, a[3], 'x');
    const size = if (by) |k|
        [2]usize{ try cli.number(usize, a[3][0..k]), try cli.number(usize, a[3][k + 1 ..]) }
    else
        @as([2]usize, @splat(try cli.number(usize, a[3])));
    const zoom = try cli.number(usize, a[4]);
    const frames = a[5..];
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
    try image_file.write_png(io, arena, a[0], big);
    try out.print("wrote {s} {d}x{d}\n", .{ a[0], big.w, big.h });
    return;
}

pub fn raster_command(c: *Ctx, out: *std.Io.Writer, a: []const []const u8) !void {
    const arena = c.arena;
    const io = c.io;
    const cwd = std.Io.Dir.cwd();
    if (a.len < 2) return args.usage(out);
    const text = try cwd.readFileAlloc(io, a[0], arena, .unlimited);
    const r = try raster_shot(c, text, a[1], a[2..]);
    for (r.shot.marks, 0..) |ms, f| for (ms) |m| {
        try out.print("# mark {s} {d} {d:.1} {d:.1} {d:.0}\n", .{
            m.key, f, m.x + overlay_x, m.y + overlay_y, m.ang,
        });
    };
    try print_legend(out);
    try Grid.print(out, r.grid);
}

pub fn rasterize_command(c: *Ctx, out: *std.Io.Writer, a: []const []const u8) !void {
    const arena = c.arena;
    const io = c.io;
    const cwd = std.Io.Dir.cwd();
    if (a.len != 2) return args.usage(out);
    const text = try cwd.readFileAlloc(io, a[0], arena, .unlimited);
    const spec = try cwd.readFileAlloc(io, a[1], arena, .unlimited);
    var lines = std.mem.tokenizeScalar(u8, spec, '\n');
    var n: usize = 0;
    var maps: ?[2]png.Rgba = null;
    while (lines.next()) |line| {
        const t = std.mem.trim(u8, line, " \r");
        if (t.len == 0 or t[0] == '#') continue;
        var words: std.ArrayList([]const u8) = .empty;
        var it = std.mem.tokenizeScalar(u8, t, ' ');
        while (it.next()) |word| try words.append(arena, word);
        const w = words.items;
        if (w.len < 3) return error.BadSpecLine;
        var opts = w[3..];
        var shift: [2]usize = .{ 0, 0 };
        if (opts.len >= 3 and std.mem.eql(u8, opts[0], "shift")) {
            shift = .{ try cli.number(usize, opts[1]), try cli.number(usize, opts[2]) };
            opts = opts[3..];
        }
        const r = try raster_shot(c, text, w[0], opts);
        const x = try cli.number(usize, w[1]) * tile_px + shift[0];
        const y = try cli.number(usize, w[2]) * tile_px + shift[1];
        try write(try c.sheet(), x, y, r.grid);
        if (r.relief) |rel| {
            if (maps == null) {
                const elevation = try image_file.read_png(io, arena, elevation_path);
                const normals = try image_file.read_png(io, arena, normals_path);
                maps = .{ elevation, normals };
            }
            try write_relief(maps.?, x, y, r.grid.w, rel);
        }
        n += 1;
    }
    if (maps) |m| for ([_][]const u8{ elevation_path, normals_path }, m) |path, img| {
        try image_file.write_png(io, arena, path, img);
    };
    try save(io, arena, try c.sheet());
    try out.print("rasterized {d} shots into the sheet\n", .{n});
}
