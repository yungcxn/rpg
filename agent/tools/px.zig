// pixel art tool for assets/sheet.png. run from the repo root: zig build px -- <cmd> ...
// an <area> is either a tile rect `<tx> <ty> <w> <h>` or a grid file.
//   get <tx> <ty> <w> <h>            print tiles as a glyph grid (legend in the header)
//   put <tx> <ty> <grid>             write a grid into the sheet at a tile corner
//   view <area> <out.png> [scale] [repeat]   preview: scaled (4), repeated n x n (1)
//   lint <area> [cell_w cell_h]      orphan pixels, color use, baked ground shadows (in
//                                    sprites of cell_w x cell_h tiles, default 1x2)
//   unshadow <tx> <ty> <w> <h> <cell_w> <cell_h>
//                                    clear the baked ground shadows of those sprites
//   turn <grid> <r90|r180|r270|flip> print the grid turned clockwise or mirrored
//   synth <grid> <seed> <src tx ty w h>...
//                                    print the grid with every `?` filled in the style of
//                                    the source tiles: neighborhood matching (outlines and
//                                    clear pixels steer it), wraps, so full tiles tile
// grids: one glyph per pixel, spaces and blank lines are ignored, `#` lines are comments.
const std = @import("std");
const png = @import("png");
const palette = @import("palette");

const tile_px = 16;
const sheet_path = "assets/sheet.png";
// palette glyphs by index, then `?`: a hole for synth to fill
const glyphs = ".kwnrugolspbiyeW?";
const hole = 16;
const preview_bg = [4]u8{ 90, 90, 90, 255 };
const max_orphans_listed = 24;

pub const Rect = struct { x: usize, y: usize, w: usize, h: usize };

// palette indices (or `hole`) of a pixel rect, row major
pub const Grid = struct {
    w: usize,
    h: usize,
    px: []u8,

    pub fn at(g: Grid, x: usize, y: usize) u8 {
        return g.px[y * g.w + x];
    }

    pub fn wrap(g: Grid, x: isize, y: isize) u8 {
        const wx: usize = @intCast(@mod(x, @as(isize, @intCast(g.w))));
        const wy: usize = @intCast(@mod(y, @as(isize, @intCast(g.h))));
        return g.px[wy * g.w + wx];
    }
};

pub fn glyph_index(c: u8) ?u8 {
    const i = std.mem.indexOfScalar(u8, glyphs, c) orelse return null;
    return @intCast(i);
}

fn tiles(tx: usize, ty: usize, w: usize, h: usize) Rect {
    return .{ .x = tx * tile_px, .y = ty * tile_px, .w = w * tile_px, .h = h * tile_px };
}

pub fn read(gpa: std.mem.Allocator, img: png.Rgba, r: Rect) !Grid {
    if (r.x + r.w > img.w or r.y + r.h > img.h) return error.OutsideSheet;
    const px = try gpa.alloc(u8, r.w * r.h);
    for (0..r.h) |y| for (0..r.w) |x| {
        px[y * r.w + x] = try index_of(img.at(r.x + x, r.y + y));
    };
    return .{ .w = r.w, .h = r.h, .px = px };
}

pub fn write(img: png.Rgba, x0: usize, y0: usize, g: Grid) !void {
    if (x0 + g.w > img.w or y0 + g.h > img.h) return error.OutsideSheet;
    if (std.mem.indexOfScalar(u8, g.px, hole) != null) return error.UnfilledHole;
    for (0..g.h) |y| for (0..g.w) |x| {
        img.at(x0 + x, y0 + y).* = rgba_of(@intCast(g.at(x, y)));
    };
}

fn index_of(p: *const [4]u8) !u8 {
    if (p[3] == 0) return 0;
    const c = @as(u32, p[0]) << 16 | @as(u32, p[1]) << 8 | p[2];
    for (palette.rgb[1..], 1..) |v, i| if (v == c and p[3] == 255) return @intCast(i);
    return error.ColorNotInPalette;
}

fn rgba_of(i: u4) [4]u8 {
    if (i == 0) return .{ 0, 0, 0, 0 };
    const c = palette.rgb[i];
    return .{ @truncate(c >> 16), @truncate(c >> 8), @truncate(c), 255 };
}

// on error `bad_line` holds the 1 based text line at fault
pub fn parse(gpa: std.mem.Allocator, text: []const u8, bad_line: *usize) !Grid {
    var px: std.ArrayList(u8) = .empty;
    errdefer px.deinit(gpa);
    var w: usize = 0;
    var h: usize = 0;
    var lines = std.mem.splitScalar(u8, text, '\n');
    bad_line.* = 0;
    while (lines.next()) |raw| {
        bad_line.* += 1;
        const line = std.mem.trimEnd(u8, raw, "\r");
        if (line.len > 0 and line[0] == '#') continue;
        var n: usize = 0;
        for (line) |c| {
            if (c == ' ') continue;
            const i = glyph_index(c) orelse return error.BadGlyph;
            try px.append(gpa, i);
            n += 1;
        }
        if (n == 0) continue;
        if (w == 0) w = n;
        if (n != w) return error.RaggedGrid;
        h += 1;
    }
    if (w == 0) return error.EmptyGrid;
    return .{ .w = w, .h = h, .px = try px.toOwnedSlice(gpa) };
}

pub fn print(out: *std.Io.Writer, g: Grid) !void {
    for (0..g.h) |y| {
        if (y > 0 and y % tile_px == 0) try out.writeByte('\n');
        for (0..g.w) |x| {
            if (x > 0 and x % tile_px == 0) try out.writeByte(' ');
            try out.writeByte(glyphs[g.at(x, y)]);
        }
        try out.writeByte('\n');
    }
}

fn print_legend(out: *std.Io.Writer) !void {
    try out.writeAll("# legend");
    inline for (comptime std.enums.values(palette.Color), 0..) |c, i| {
        try out.print(" {c}={s}", .{ glyphs[i], @tagName(c) });
    }
    try out.writeAll(" ?=hole\n");
}

// pixels with no 8-neighbor of the same color inside the grid
pub fn orphans(g: Grid, out: []usize) usize {
    var n: usize = 0;
    for (0..g.h) |y| for (0..g.w) |x| {
        const c = g.at(x, y);
        if (c == 0 or c == hole) continue;
        var alone = true;
        for (0..3) |dy| for (0..3) |dx| {
            if (dx == 1 and dy == 1) continue;
            const nx = x + dx;
            const ny = y + dy;
            if (nx < 1 or ny < 1 or nx > g.w or ny > g.h) continue;
            if (g.at(nx - 1, ny - 1) == c) alone = false;
        };
        if (alone) {
            if (n < out.len) out[n] = y * g.w + x;
            n += 1;
        }
    };
    return n;
}

const navy = 3;
// rows at the bottom of a sprite where a baked ground shadow sits
const ground_rows = 5;

// baked ground shadows in sprites of `cw` x `ch` px: navy areas (8 connected) that touch a
// clear pixel and reach into the sprite's bottom rows; marks them in `mask` (grid sized),
// returns the count. navy enclosed by other colors (bark shading) stays
pub fn ground_shadows(gpa: std.mem.Allocator, g: Grid, cw: usize, ch: usize, mask: []bool) !usize {
    @memset(mask, false);
    const seen = try gpa.alloc(bool, g.px.len);
    defer gpa.free(seen);
    @memset(seen, false);
    const pending = try gpa.alloc(usize, g.px.len);
    defer gpa.free(pending);
    const area = try gpa.alloc(usize, g.px.len);
    defer gpa.free(area);
    var n: usize = 0;
    for (0..g.h) |y| for (0..g.w) |x| {
        const start = y * g.w + x;
        if (seen[start] or g.px[start] != navy) continue;
        // the sprite this pixel belongs to
        const x0 = x / cw * cw;
        const y0 = y / ch * ch;
        var top: usize = 1;
        pending[0] = start;
        seen[start] = true;
        var len: usize = 0;
        var touches_clear = false;
        var lowest: usize = 0;
        while (top > 0) {
            top -= 1;
            const i = pending[top];
            area[len] = i;
            len += 1;
            const px = i % g.w;
            const py = i / g.w;
            lowest = @max(lowest, py - y0);
            for (0..3) |dy| for (0..3) |dx| {
                if (dx == 1 and dy == 1) continue;
                if (px + dx < x0 + 1 or py + dy < y0 + 1) continue;
                if (px + dx > x0 + cw or py + dy > y0 + ch) continue;
                const q = (py + dy - 1) * g.w + px + dx - 1;
                if (g.px[q] == 0 and (dx == 1 or dy == 1)) touches_clear = true;
                if (g.px[q] == navy and !seen[q]) {
                    seen[q] = true;
                    pending[top] = q;
                    top += 1;
                }
            };
        }
        if (!touches_clear or lowest + ground_rows < ch) continue;
        for (area[0..len]) |i| mask[i] = true;
        n += len;
    };
    return n;
}

const radius = 2;
const fix_passes = 3;

// weight of a neighbor mismatch: the ring next to the pixel counts double
fn weight(dx: isize, dy: isize) u32 {
    return if (@max(@abs(dx), @abs(dy)) == 1) 2 else 1;
}

const Candidate = struct { src: usize, x: usize, y: usize };

// non-parametric texture synthesis (efros-leung, multi pass): every hole takes the color of
// the source pixel whose neighborhood matches best, ties picked at random. the target wraps,
// sources do not.
pub fn synth(gpa: std.mem.Allocator, dst: Grid, srcs: []const Grid, seed: u64) !void {
    var cands: std.ArrayList(Candidate) = .empty;
    defer cands.deinit(gpa);
    for (srcs, 0..) |s, si| {
        if (s.w <= 2 * radius or s.h <= 2 * radius) continue;
        for (radius..s.h - radius) |y| for (radius..s.w - radius) |x| {
            if (s.at(x, y) != 0) try cands.append(gpa, .{ .src = si, .x = x, .y = y });
        };
    }
    if (cands.items.len == 0) return error.NoSourcePixels;

    const fill = try gpa.alloc(bool, dst.px.len);
    defer gpa.free(fill);
    const known = try gpa.alloc(bool, dst.px.len);
    defer gpa.free(known);
    for (dst.px, fill, known) |p, *f, *k| {
        f.* = p == hole;
        k.* = p != hole;
    }
    var prng: std.Random.DefaultPrng = .init(seed);
    const rand = prng.random();

    for (0..1 + fix_passes) |pass| {
        for (0..dst.h) |y| for (0..dst.w) |x| {
            const i = y * dst.w + x;
            if (!fill[i]) continue;
            dst.px[i] = best_match(dst, known, x, y, srcs, cands.items, rand);
            if (pass == 0) known[i] = true;
        };
    }
}

fn best_match(
    dst: Grid,
    known: []const bool,
    x: usize,
    y: usize,
    srcs: []const Grid,
    cands: []const Candidate,
    rand: std.Random,
) u8 {
    var best: u32 = std.math.maxInt(u32);
    var ties: u32 = 0;
    var pick: u8 = 0;
    for (cands) |c| {
        const s = srcs[c.src];
        var d: u32 = 0;
        var dy: isize = -radius;
        while (dy <= radius) : (dy += 1) {
            var dx: isize = -radius;
            while (dx <= radius) : (dx += 1) {
                if (dx == 0 and dy == 0) continue;
                const tx: isize = @as(isize, @intCast(x)) + dx;
                const ty: isize = @as(isize, @intCast(y)) + dy;
                const kx: usize = @intCast(@mod(tx, @as(isize, @intCast(dst.w))));
                const ky: usize = @intCast(@mod(ty, @as(isize, @intCast(dst.h))));
                if (!known[ky * dst.w + kx]) continue;
                const sx: usize = @intCast(@as(isize, @intCast(c.x)) + dx);
                const sy: usize = @intCast(@as(isize, @intCast(c.y)) + dy);
                if (dst.wrap(tx, ty) != s.at(sx, sy)) d += weight(dx, dy);
            }
        }
        if (d < best) {
            best = d;
            ties = 1;
            pick = s.at(c.x, c.y);
        } else if (d == best) {
            ties += 1;
            if (rand.uintLessThan(u32, ties) == 0) pick = s.at(c.x, c.y);
        }
    }
    return pick;
}

pub const Turn = enum { r90, r180, r270, flip };

pub fn turned(gpa: std.mem.Allocator, g: Grid, t: Turn) !Grid {
    const quarter = t == .r90 or t == .r270;
    const w = if (quarter) g.h else g.w;
    const h = if (quarter) g.w else g.h;
    const px = try gpa.alloc(u8, g.px.len);
    for (0..h) |y| for (0..w) |x| {
        px[y * w + x] = switch (t) {
            .r90 => g.at(y, g.h - 1 - x),
            .r180 => g.at(g.w - 1 - x, g.h - 1 - y),
            .r270 => g.at(g.w - 1 - y, x),
            .flip => g.at(g.w - 1 - x, y),
        };
    };
    return .{ .w = w, .h = h, .px = px };
}

pub fn preview(gpa: std.mem.Allocator, g: Grid, scale: usize, repeat: usize) !png.Rgba {
    const w = g.w * repeat * scale;
    const h = g.h * repeat * scale;
    const img: png.Rgba = .{
        .w = @intCast(w),
        .h = @intCast(h),
        .px = try gpa.alloc(u8, w * h * 4),
    };
    for (0..h) |y| for (0..w) |x| {
        const i = g.at(x / scale % g.w, y / scale % g.h);
        img.at(x, y).* = if (i == 0 or i == hole) preview_bg else rgba_of(@intCast(i));
    };
    return img;
}

fn num(s: []const u8) !usize {
    return std.fmt.parseInt(usize, s, 10) catch {
        std.log.err("not a number: {s}", .{s});
        return error.Usage;
    };
}

fn rect_arg(a: []const []const u8) !Rect {
    if (a.len < 4) return error.Usage;
    return tiles(try num(a[0]), try num(a[1]), try num(a[2]), try num(a[3]));
}

const Ctx = struct {
    io: std.Io,
    arena: std.mem.Allocator,
    img: png.Rgba,

    fn grid_file(c: Ctx, path: []const u8) !Grid {
        const text = try std.Io.Dir.cwd().readFileAlloc(c.io, path, c.arena, .unlimited);
        var line: usize = 0;
        return parse(c.arena, text, &line) catch |err| {
            std.log.err("{s} line {d}: {s}", .{ path, line, @errorName(err) });
            return err;
        };
    }

    // an <area> argument: a tile rect of the sheet or a grid file; returns the args after it
    fn area(c: Ctx, a: []const []const u8, rest: *[]const []const u8) !Grid {
        if (a.len == 0) return error.Usage;
        _ = std.fmt.parseInt(usize, a[0], 10) catch {
            rest.* = a[1..];
            return c.grid_file(a[0]);
        };
        rest.* = a[@min(4, a.len)..];
        return read(c.arena, c.img, try rect_arg(a));
    }
};

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const io = init.io;
    const argv = try init.minimal.args.toSlice(arena);
    var obuf: [64 * 1024]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(io, &obuf);
    const out = &stdout.interface;
    defer out.flush() catch {};
    if (argv.len < 2) return usage(out);
    const cmd = argv[1];
    const a = argv[2..];

    const cwd = std.Io.Dir.cwd();
    const bytes = try cwd.readFileAlloc(io, sheet_path, arena, .unlimited);
    const c: Ctx = .{ .io = io, .arena = arena, .img = try png.decode(arena, bytes) };
    var rest: []const []const u8 = &.{};

    if (std.mem.eql(u8, cmd, "get")) {
        const r = try rect_arg(a);
        try out.print("# get {s} {s} {s} {s}\n", .{ a[0], a[1], a[2], a[3] });
        try print_legend(out);
        try print(out, try read(arena, c.img, r));
    } else if (std.mem.eql(u8, cmd, "put")) {
        if (a.len != 3) return usage(out);
        const g = try c.grid_file(a[2]);
        try write(c.img, try num(a[0]) * tile_px, try num(a[1]) * tile_px, g);
        try save(io, arena, c.img);
        try out.print("put {d}x{d} px at tile {s},{s}\n", .{ g.w, g.h, a[0], a[1] });
    } else if (std.mem.eql(u8, cmd, "view")) {
        const g = try c.area(a, &rest);
        if (rest.len == 0) return usage(out);
        const scale = if (rest.len > 1) try num(rest[1]) else 4;
        const repeat = if (rest.len > 2) try num(rest[2]) else 1;
        const p = try preview(arena, g, scale, repeat);
        try cwd.writeFile(io, .{ .sub_path = rest[0], .data = try png.encode(arena, p) });
        try out.print("wrote {s} {d}x{d}\n", .{ rest[0], p.w, p.h });
    } else if (std.mem.eql(u8, cmd, "lint")) {
        const g = try c.area(a, &rest);
        const cw = if (rest.len > 0) try num(rest[0]) * tile_px else tile_px;
        const ch = if (rest.len > 1) try num(rest[1]) * tile_px else 2 * tile_px;
        try lint(arena, out, g, cw, ch);
    } else if (std.mem.eql(u8, cmd, "unshadow")) {
        if (a.len != 6) return usage(out);
        const r = try rect_arg(a);
        const g = try read(arena, c.img, r);
        const mask = try arena.alloc(bool, g.px.len);
        const cw = try num(a[4]) * tile_px;
        const n = try ground_shadows(arena, g, cw, try num(a[5]) * tile_px, mask);
        for (g.px, mask) |*p, m| if (m) {
            p.* = 0;
        };
        try write(c.img, r.x, r.y, g);
        try save(io, arena, c.img);
        try out.print("cleared {d} ground shadow px\n", .{n});
    } else if (std.mem.eql(u8, cmd, "turn")) {
        if (a.len != 2) return usage(out);
        const t = std.meta.stringToEnum(Turn, a[1]) orelse return usage(out);
        try print(out, try turned(arena, try c.grid_file(a[0]), t));
    } else if (std.mem.eql(u8, cmd, "synth")) {
        if (a.len < 6 or (a.len - 2) % 4 != 0) return usage(out);
        const g = try c.grid_file(a[0]);
        var srcs: std.ArrayList(Grid) = .empty;
        var k: usize = 2;
        while (k < a.len) : (k += 4) {
            try srcs.append(arena, try read(arena, c.img, try rect_arg(a[k..])));
        }
        try synth(arena, g, srcs.items, try num(a[1]));
        try print(out, g);
    } else return usage(out);
}

fn save(io: std.Io, gpa: std.mem.Allocator, img: png.Rgba) !void {
    const data = try png.encode(gpa, img);
    try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = sheet_path, .data = data });
}

fn lint(gpa: std.mem.Allocator, out: *std.Io.Writer, g: Grid, cw: usize, ch: usize) !void {
    var listed: [max_orphans_listed]usize = undefined;
    const n = orphans(g, &listed);
    try out.print("orphans {d}", .{n});
    for (listed[0..@min(n, listed.len)]) |i| try out.print(" {d},{d}", .{ i % g.w, i / g.w });
    try out.writeAll("\ncolors");
    var count: [glyphs.len]usize = @splat(0);
    for (g.px) |p| count[p] += 1;
    for (count, 0..) |c, i| if (c > 0) try out.print(" {c}={d}", .{ glyphs[i], c });
    const mask = try gpa.alloc(bool, g.px.len);
    defer gpa.free(mask);
    const fits = g.w % cw == 0 and g.h % ch == 0;
    const shadows = if (fits) try ground_shadows(gpa, g, cw, ch, mask) else 0;
    try out.print("\nground shadow px {d}\n", .{shadows});
}

fn usage(out: *std.Io.Writer) !void {
    try out.writeAll("usage: zig build px -- get|put|view|lint|turn|synth (agent/tools/px.zig)\n");
    return error.Usage;
}

test "glyphs cover the palette once each, then the hole" {
    try std.testing.expectEqual(@as(usize, 17), glyphs.len);
    for (glyphs, 0..) |c, i| try std.testing.expectEqual(@as(?u8, @intCast(i)), glyph_index(c));
    try std.testing.expectEqual(@as(?u8, hole), glyph_index('?'));
}

test "parse ignores spaces and comments, rejects ragged rows" {
    const gpa = std.testing.allocator;
    var line: usize = 0;
    const g = try parse(gpa, "# c\nkk ..\n\nlW s.\n", &line);
    defer gpa.free(g.px);
    try std.testing.expectEqual(@as(usize, 4), g.w);
    try std.testing.expectEqual(@as(usize, 2), g.h);
    try std.testing.expectEqual(@as(u8, 15), g.at(1, 1));
    try std.testing.expectError(error.RaggedGrid, parse(gpa, "kk\nk\n", &line));
    try std.testing.expectEqual(@as(usize, 2), line);
    try std.testing.expectError(error.BadGlyph, parse(gpa, "kZ\n", &line));
}

test "ground shadows: navy touching clear at the bottom goes, enclosed navy stays" {
    const gpa = std.testing.allocator;
    var line: usize = 0;
    // a 6x8 sprite: bark with an enclosed navy pixel, a navy blob at the feet
    const g = try parse(gpa,
        \\..kk..
        \\.kuuk.
        \\.kunk.
        \\.kuuk.
        \\.kuuk.
        \\.kuuk.
        \\nkkkkn
        \\.nnnn.
    , &line);
    defer gpa.free(g.px);
    var mask: [6 * 8]bool = undefined;
    try std.testing.expectEqual(@as(usize, 6), try ground_shadows(gpa, g, 6, 8, &mask));
    try std.testing.expect(!mask[2 * 6 + 3]);
    try std.testing.expect(mask[7 * 6 + 1] and mask[6 * 6]);
}

// sprite regions of `src/game/art.zig` (tx, ty, w, h, sprite w, sprite h in tiles); keep in
// sync when sprites are added: dynamic sun shadows replace painted ones
const sprite_regions = [_][6]usize{
    .{ 0, 33, 4, 2, 1, 2 }, // princess
    .{ 0, 35, 5, 2, 1, 2 }, // player idle
    .{ 0, 37, 24, 2, 1, 2 }, // player walk
    .{ 0, 39, 36, 2, 1, 2 }, // player rolls
    .{ 0, 11, 3, 2, 1, 2 }, // sunflower
    .{ 4, 11, 4, 4, 2, 4 }, // tree, forest
    .{ 0, 46, 5, 1, 1, 1 }, // grass tufts, sprout, flowers
    .{ 0, 47, 3, 1, 1, 1 }, // lantern, apple, lantern in hand
    .{ 4, 47, 1, 1, 1, 1 }, // soda
    .{ 0, 50, 8, 1, 1, 1 }, // sign, chests, thorns, mushrooms, firefly, cable
    .{ 0, 51, 1, 3, 1, 3 }, // streetlamp
    .{ 1, 51, 1, 2, 1, 2 }, // vending machine
    .{ 2, 51, 1, 4, 1, 4 }, // power pole
    .{ 3, 51, 3, 2, 3, 2 }, // car
    .{ 0, 55, 3, 1, 1, 1 }, // pot, rock, bush
    .{ 7, 55, 2, 1, 1, 1 }, // fence, post
    .{ 4, 57, 2, 2, 2, 2 }, // well
    .{ 6, 57, 2, 2, 2, 2 }, // dish
    .{ 8, 57, 3, 2, 3, 2 }, // house
};

test "sprites carry no baked ground shadows" {
    const gpa = std.testing.allocator;
    const img = try png.decode(gpa, @embedFile("sheet_png"));
    defer gpa.free(img.px);
    for (sprite_regions) |r| {
        const g = try read(gpa, img, tiles(r[0], r[1], r[2], r[3]));
        defer gpa.free(g.px);
        const mask = try gpa.alloc(bool, g.px.len);
        defer gpa.free(mask);
        const n = try ground_shadows(gpa, g, r[4] * tile_px, r[5] * tile_px, mask);
        if (n != 0) std.debug.print("baked shadow at tiles {d},{d}: {d} px\n", .{ r[0], r[1], n });
        try std.testing.expectEqual(@as(usize, 0), n);
    }
}

test "orphans: a lone pixel counts, a diagonal pair does not" {
    var px = [_]u8{
        1, 0, 0, 0,
        0, 0, 0, 0,
        0, 0, 2, 0,
        0, 0, 0, 2,
    };
    var buf: [4]usize = undefined;
    try std.testing.expectEqual(@as(usize, 1), orphans(.{ .w = 4, .h = 4, .px = &px }, &buf));
    try std.testing.expectEqual(@as(usize, 0), buf[0]);
}

test "synth continues a stripe pattern seamlessly and keeps fixed pixels" {
    const gpa = std.testing.allocator;
    // source: vertical stripes, two columns lime, two columns green
    var src_px: [12 * 12]u8 = undefined;
    for (&src_px, 0..) |*p, i| p.* = if (i % 12 % 4 < 2) 8 else 6;
    const src: Grid = .{ .w = 12, .h = 12, .px = &src_px };
    var dst_px: [8 * 8]u8 = @splat(hole);
    dst_px[0] = 8;
    dst_px[1] = 8;
    const dst: Grid = .{ .w = 8, .h = 8, .px = &dst_px };
    try synth(gpa, dst, &.{src}, 7);
    for (0..8) |y| for (0..8) |x| {
        const want: u8 = if (x % 4 < 2) 8 else 6;
        try std.testing.expectEqual(want, dst.at(x, y));
    };
}

test "synth fills only holes and is deterministic per seed" {
    const gpa = std.testing.allocator;
    var src_px: [10 * 10]u8 = undefined;
    for (&src_px, 0..) |*p, i| p.* = @intCast(1 + (i * 7 + i / 10 * 3) % 5);
    const src: Grid = .{ .w = 10, .h = 10, .px = &src_px };
    var a: [6 * 6]u8 = @splat(hole);
    a[7] = 0;
    var b = a;
    try synth(gpa, .{ .w = 6, .h = 6, .px = &a }, &.{src}, 3);
    try synth(gpa, .{ .w = 6, .h = 6, .px = &b }, &.{src}, 3);
    try std.testing.expectEqualSlices(u8, &a, &b);
    try std.testing.expectEqual(@as(u8, 0), a[7]);
    try std.testing.expect(std.mem.indexOfScalar(u8, &a, hole) == null);
}

test "turn: quarter turns compose, flip mirrors" {
    const gpa = std.testing.allocator;
    // 3 wide, 2 high: k at top left, W at bottom right
    var px = [_]u8{ 1, 0, 0, 0, 0, 15 };
    const g: Grid = .{ .w = 3, .h = 2, .px = &px };
    const r = try turned(gpa, g, .r90);
    defer gpa.free(r.px);
    try std.testing.expectEqual(@as(usize, 2), r.w);
    try std.testing.expectEqual(@as(u8, 1), r.at(1, 0));
    try std.testing.expectEqual(@as(u8, 15), r.at(0, 2));
    const back = try turned(gpa, r, .r270);
    defer gpa.free(back.px);
    try std.testing.expectEqualSlices(u8, g.px, back.px);
    const f = try turned(gpa, g, .flip);
    defer gpa.free(f.px);
    try std.testing.expectEqual(@as(u8, 1), f.at(2, 0));
}

test "preview scales and repeats" {
    const gpa = std.testing.allocator;
    var px = [_]u8{ 0, 15 };
    const p = try preview(gpa, .{ .w = 2, .h = 1, .px = &px }, 2, 2);
    defer gpa.free(p.px);
    try std.testing.expectEqual(@as(u32, 8), p.w);
    try std.testing.expectEqual(preview_bg, p.at(1, 0).*);
    try std.testing.expectEqual(rgba_of(15), p.at(2, 3).*);
    try std.testing.expectEqual(preview_bg, p.at(4, 0).*);
}
