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
//   shape <spec>                     print art drawn from a shape spec (see `shape` below):
//                                    faces shaded from their material's ramp by their
//                                    normal against the upper left light, patterns,
//                                    ink outline, darker seams where materials meet
//   synth <grid> <seed> <src tx ty w h>...
//                                    print the grid with every `?` filled in the style of
//                                    the source tiles: neighborhood matching (outlines and
//                                    clear pixels steer it), wraps, so full tiles tile
//   film <area> <cell_w> <cell_h> <out.png> [scale]
//                                    strips (rows of cells, px sizes): frames big, onion
//                                    skin, then 2x and 1x on grass as they play
//   grade <area> <cell_w> <cell_h> [ground] [min] [anim|props|fx]
//                                    numbers, issues and a score per strip (agent/tools/
//                                    grade.zig, limits from the user's art); exit 1 if a
//                                    strip scores below min (default 0); props: cells are
//                                    separate things, no motion checks; fx: effects, no
//                                    outline or contrast rules
//   pair <list>                      judge pictures from png strips (any png): per line
//                                    `<out.png> <left|right|none> <cw>x<ch>:<l.png>[+<r.png>]
//                                    ...`: one picture of every tab, both sides, key frames
//                                    at 2x or more, base gold, a diff row (agent/tools/
//                                    pair.zig, crew judge)
//   diff <base.png> <cand.png> <cw>x<ch> [x,y,w,h ...]
//                                    changed px per frame against the approved base; exit
//                                    1 when any lies outside the named rects (cell px)
//   compose <spec>                   print frames composed from layers, side by side, to
//                                    preview sprites as the game stacks them (body, blade,
//                                    effects); spec lines: `size W H`, `frame`, then layers
//                                    in draw order: `sheet <tx> <ty> <w> <h> <dx> <dy>
//                                    [flip]` or `grid <file> <dx> <dy> [flip]`
//   smear <w> <h> <cx> <cy> <radius> <from> <to> <thick> [peak] [lead] [bands]
//                                    print a slash smear: a crescent on the blade tip's
//                                    path from `from` to `to` degrees (clockwise from the
//                                    right), widest at `peak` (0..1, 0.7), `lead` of it
//                                    left at the blade (0.6), bands of glyphs from the rim
//                                    inward (`Wyb`)
//   blade <spec>                     print sword overlay frames side by side (for `put`);
//                                    spec lines: `size W H`, then per frame `frame hand
//                                    <x> <y> ang <deg> [len <px>] [style rusty|great|saber]
//                                    [smear <cx> <cy> <r> <from> <to> <thick>]
//                                    [streak <px>]`: a band smear (`Wyyb`, 35 % at its
//                                    tail) under the blade (`draw.blade`); a stab's streak
//                                    (`draw.streak`): an afterimage <px> behind the hand;
//                                    a frame without a hand
//                                    has no blade; `rake <cx> <cy> <r> <from> <to> <thick>
//                                    <gap> <stagger> <glyphs> [erode]`: three claw marks
//                                    (`draw.rake`, the wolf's claws; erode: the share gone
//                                    from each mark's tail, for the fading frame); `glint
//                                    <x> <y>`: a hit glint (`draw.glint`), after the rakes
//   rakespec <file.tri> <shot> <len> <radius> [toward|along <deg>] <paw>...
//                                    print a claws spec (see `blade`) from a shot's paw and
//                                    shoulder marks (`paw`, `paw_l`: `shoulder`,
//                                    `shoulder_l`): per paw three marks `len` px long, the
//                                    head at the claw tips on body frame 1, the arc turning
//                                    about the shoulder as the paw goes on to frame 2,
//                                    flattened to `radius`; a glint at contact; toward:
//                                    a lunge, from the claw tips toward <deg> (the
//                                    target; for a paw left of the middle, mirrored for
//                                    one right of it), bowed toward the middle; along:
//                                    straight, ending at the claw tips
//   pose <bvh> info | pose <bvh> strokes [min] | pose <bvh> <down|up|right|left> <from>
//        <to> <count> [inplace] | pose <bvh> <facing> keys <f1,f2,..> [inplace]
//                                    mocap pose guides (`bvh.zig`): `count` frames from
//                                    `from` to `to` (or the listed key frames, ascending)
//                                    as 48x48 stick figures (left limbs
//                                    blue, right red, spine green, right hand snow), feet
//                                    at 24,40 like the sword overlays, scaled to the
//                                    player; facing: the hips' mean over the frames;
//                                    inplace: the hips stay on the feet spot (cycles);
//                                    `# frame hand .. ang ..` lines above the grid are
//                                    blade spec lines (right hand, forearm angle);
//                                    strokes: the right hand's speed peaks over `min` body
//                                    heights per second (0.8), their frames and travel
//   rot <grid> <deg> [px py]         rotsprite turn clockwise around a pivot (center)
//   outline <grid> [selective]       1 px outline on the clear pixels around the art
//   grow <tiles high>                pad the sheet, its normals and elevation with clear
//                                    rows to that height (they must stay one size)
//   font <font.txt> <style> [redrawn.txt]
//                                    print a letter grid font as cells, one per glyph in
//                                    file order (agent/tools/font.zig: plain bold gild
//                                    cursive dark); redrawn: glyphs that replace the
//                                    style's computed shape (hand fixed bold)
//   free <w> <h>                     tile corners where a w x h tile rect is all clear
//                                    (row by row, the first 20)
//   beam                             write the beam's 1 px chunk cells (src/game/chunk.zig:
//                                    per color a flat and a steep row of rises 0..16)
//   flatnormals <tx> <ty> <w> <h>   flat normals, height 0 (no shadow), under drawn pixels
//                                    (assets/normals.png): particles, tiny art
//   shots <out.png> <x> <y> <size|WxH> <zoom> <in.ppm>...
//                                    a review strip from game shots (ctl shot): a size x
//                                    size (or W x H) crop at x, y of each frame, side by
//                                    side, zoomed (nearest; review pages want 1)
//   bladespec <file.tri> <shot> <sword|great|saber>
//                                    print a blade spec (see `blade`) from a shot's hand
//                                    marks: five phases on body frames 0 1 1 2 3, the
//                                    contact halfway to the follow through, a smear on
//                                    the slash when the blade turns 40 degrees or more;
//                                    a stab (less turn, the hand driving 3 px or more
//                                    along the blade): a streak on the extension, the
//                                    hold at its angle, kept in the overlay (the hand
//                                    slides along the grip, then the blade shortens)
//   rasterize <file.tri> <spec>      render and put many shots: spec lines
//                                    `<shot> <tx> <ty> [shift <px> <px>] [raster options]`
//   raster <file.tri> <shot> [flash] [nolines] [wide <tiles>] [cell <w> <h>]
//          [paste <mark> <grid> <ax> <ay> [turn <r90|r180|r270|flip>] [frames <i,..>]]...
//                                    print a shot's frames side by side, rendered from
//                                    posed triangles (agent/blender/export.py, see
//                                    agent/tools/raster.zig); `# mark` lines give the
//                                    marks per frame in sword overlay px (body + 16, 8);
//                                    paste: a drawn part (a head) over every frame with
//                                    the mark (or the listed ones), its px ax,ay on it,
//                                    turned as px turn does; up to 8; wide: a cell <tiles>
//                                    wide, the figure in its middle (a pose past the
//                                    export's cell keeps its outline); cell: frames cut
//                                    to a smaller cell on the same ground point (a
//                                    big export), not with wide; [tex <material>
//                                    <grid>]...: the grid (the user's pixels) laid over
//                                    the material in screen space, its colors as steps
//                                    on the rendered band (up to 8); [relief]: with
//                                    rasterize also each px's height and normal into
//                                    the elevation and normal maps (a house stamp)
//   elevate <tx> <ty> <w> <h>        derive the terrain elevation of a plateau stamp (see
//                                    `elevate`) into assets/elevation.png
// sword overlays are 3x3 tiles with the body cell at this px offset (scene.zig)
const overlay_x = 16;
const overlay_y = 8;
// the feet line in an overlay (scene.zig sword_feet_up above its bottom)
const overlay_feet = 40;
// grids: one glyph per pixel, spaces and blank lines are ignored, `#` lines are comments.
const std = @import("std");
const png = @import("png");
const palette = @import("palette");
const draw = @import("draw.zig");
const bvh = @import("bvh.zig");
const film = @import("film.zig");
const font = @import("font.zig");
const grade = @import("grade.zig");
const raster = @import("raster.zig");
const pairs = @import("pair.zig");
const chunk = @import("chunk");

const tile_px = 16;
const sheet_path = "assets/sheet.png";
const elevation_path = "assets/elevation.png";
const normals_path = "assets/normals.png";
// palette glyphs by index, then `?`: a hole for synth to fill
const glyphs = ".kwnrugolspbiyeW?";
const hole = palette.rgb.len;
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

// the image with clear rows added below up to `h` (never shrinks)
fn pad_rows(gpa: std.mem.Allocator, img: png.Rgba, h: usize) !png.Rgba {
    if (h <= img.h) return img;
    const px = try gpa.alloc(u8, img.w * h * 4);
    @memset(px, 0);
    @memcpy(px[0 .. img.w * img.h * 4], img.px[0 .. img.w * img.h * 4]);
    return .{ .w = img.w, .h = @intCast(h), .px = px };
}

test "pad_rows keeps the image and clears the new rows" {
    var px = [_]u8{ 1, 2, 3, 4 };
    const g = try pad_rows(std.testing.allocator, .{ .w = 1, .h = 1, .px = &px }, 3);
    defer std.testing.allocator.free(g.px);
    try std.testing.expectEqualSlices(u8, &.{ 1, 2, 3, 4, 0, 0, 0, 0, 0, 0, 0, 0 }, g.px);
}

// per tile: no pixel drawn
fn tile_clear(gpa: std.mem.Allocator, img: png.Rgba) ![]bool {
    const tw = img.w / tile_px;
    const th = img.h / tile_px;
    const out = try gpa.alloc(bool, tw * th);
    for (0..th) |ty| for (0..tw) |tx| {
        var empty = true;
        for (0..tile_px) |y| for (0..tile_px) |x| {
            if (try index_of(img.at(tx * tile_px + x, ty * tile_px + y)) != 0) empty = false;
        };
        out[ty * tw + tx] = empty;
    };
    return out;
}

// r: tile x, y, w, h
fn rect_clear(clear: []const bool, tw: usize, th: usize, r: [4]usize) bool {
    if (r[0] + r[2] > tw or r[1] + r[3] > th) return false;
    for (r[1]..r[1] + r[3]) |j| for (r[0]..r[0] + r[2]) |i| if (!clear[j * tw + i]) return false;
    return true;
}

test "free: a rect is clear only when every tile in it is" {
    const clear = [_]bool{ true, true, false, true, true, true };
    try std.testing.expect(rect_clear(&clear, 3, 2, .{ 0, 0, 2, 2 }));
    try std.testing.expect(!rect_clear(&clear, 3, 2, .{ 1, 0, 2, 2 }));
    try std.testing.expect(!rect_clear(&clear, 3, 2, .{ 2, 1, 2, 1 }));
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

fn rgba_of(i: u8) [4]u8 {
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

// shape specs: lines of `size W H`, then parts drawn in order:
//   <material> <pattern> <normal> rect X Y W H | poly X,Y X,Y ... | ellipse CX CY RX RY
// materials take their ramps (dark to light) from the user's art: foliage n g l s (tree
// crowns), bark/earth n w u o (trunks, cliffs)
pub const Material = enum { plaster, roof, wood, stone, leaf, metal, glass, earth, brass, ink };
const ramps = std.enums.EnumArray(Material, []const u8).init(.{
    .plaster = &.{ 5, 7, 14, 15 },
    .roof = &.{ 2, 4, 12, 14 },
    .wood = &.{ 3, 2, 5, 7 },
    .stone = &.{ 3, 11, 11, 13 },
    .leaf = &.{ 3, 6, 8, 9 },
    .metal = &.{ 1, 3, 11, 13 },
    .glass = &.{ 3, 11, 13, 15 },
    .earth = &.{ 3, 2, 5, 7 },
    .brass = &.{ 5, 7, 9, 15 },
    .ink = &.{1},
});
// ramp steps added to every face of a material: where its base color sits on the ramp
const bias = std.enums.EnumArray(Material, i32).init(.{
    .plaster = 1,
    .roof = -1,
    .wood = 0,
    .stone = 0,
    .leaf = 0,
    .metal = 0,
    .glass = 0,
    .earth = 0,
    .brass = 0,
    .ink = 0,
});

pub const Pattern = enum { none, shingles, planks_v, planks_h, bricks, stones, leaves, noise };
// normals: x right, y down, z toward the viewer; `dome` bulges like a sphere over the shape
pub const Facing = enum { front, top, left, right, slope_left, slope_right, dome };
const light = [3]f32{ -0.55, -0.65, 0.53 };

fn facing_normal(f: Facing) [3]f32 {
    return switch (f) {
        .front => .{ 0, 0.25, 1 },
        .top => .{ 0, -0.8, 0.6 },
        .left => .{ -0.85, 0, 0.5 },
        .right => .{ 0.85, 0, 0.5 },
        .slope_left => .{ -0.6, -0.5, 0.6 },
        .slope_right => .{ 0.6, -0.5, 0.6 },
        .dome => .{ 0, 0, 1 },
    };
}

fn cell_hash(x: usize, y: usize, salt: u32) u32 {
    const ux: u32 = @intCast(x);
    const uy: u32 = @intCast(y);
    var v = ux *% 0x8da6b343 ^ uy *% 0xd8163841 ^ salt *% 0xcb1ab31f;
    v = (v ^ v >> 13) *% 0x5bd1e995;
    return v ^ v >> 15;
}

// ramp steps a pattern adds at a pixel (local to the part's box)
fn pattern_offset(p: Pattern, lx: usize, ly: usize) i32 {
    return switch (p) {
        .none => 0,
        .shingles => blk: {
            const row = ly % 4;
            const course = ly / 4;
            const sx = (lx + course % 2 * 3) % 6;
            if (row == 3) break :blk -1;
            if (sx == 0 and row >= 1) break :blk -1;
            if (row == 0 and sx >= 2 and sx <= 3) break :blk 1;
            break :blk 0;
        },
        .planks_v => if (lx % 4 == 3) -1 else if (cell_hash(lx / 4, ly / 3, 3) % 9 == 0) -1 else 0,
        .planks_h => if (ly % 4 == 3) -1 else if (cell_hash(lx / 5, ly / 4, 4) % 9 == 0) -1 else 0,
        .bricks => blk: {
            if (ly % 4 == 3) break :blk -1;
            const joint = (lx + ly / 4 % 2 * 3) % 6 == 0;
            break :blk if (joint) -1 else 0;
        },
        .stones => blk: {
            const cx = lx / 5;
            const cy = ly / 4;
            const jx = (lx + cell_hash(0, cy, 5) % 3) % 5;
            const jy = ly % 4;
            _ = cx;
            if (jx == 0 or jy == 3) break :blk -1;
            if (jx == 1 and jy == 0) break :blk 1;
            break :blk 0;
        },
        .leaves => blk: {
            const v = cell_hash(lx / 2, ly / 2, 6) % 7;
            break :blk if (v == 0) -1 else if (v == 1) 1 else 0;
        },
        .noise => blk: {
            const v = cell_hash(lx / 2, ly / 2, 7) % 17;
            break :blk if (v == 0) -1 else if (v == 1) 1 else 0;
        },
    };
}

const Part = struct {
    material: Material,
    pattern: Pattern,
    facing: Facing,
    // bounding box of the part
    x0: i32,
    y0: i32,
    x1: i32,
    y1: i32,
    kind: enum { rect, poly, ellipse },
    pts: [16][2]f32 = undefined,
    n_pts: usize = 0,
};

fn inside(part: *const Part, px: f32, py: f32) bool {
    switch (part.kind) {
        .rect => {
            const x0: f32 = @floatFromInt(part.x0);
            const x1: f32 = @floatFromInt(part.x1);
            const y0: f32 = @floatFromInt(part.y0);
            const y1: f32 = @floatFromInt(part.y1);
            return px >= x0 and px < x1 and py >= y0 and py < y1;
        },
        .ellipse => {
            const cx = part.pts[0][0];
            const cy = part.pts[0][1];
            const rx = part.pts[1][0];
            const ry = part.pts[1][1];
            const dx = (px - cx) / rx;
            const dy = (py - cy) / ry;
            return dx * dx + dy * dy <= 1;
        },
        .poly => {
            var in = false;
            var j = part.n_pts - 1;
            for (0..part.n_pts) |i| {
                const a = part.pts[i];
                const b = part.pts[j];
                const crosses = (a[1] > py) != (b[1] > py);
                if (crosses and px < (b[0] - a[0]) * (py - a[1]) / (b[1] - a[1]) + a[0]) in = !in;
                j = i;
            }
            return in;
        },
    }
}

fn normal_at(part: *const Part, px: f32, py: f32) [3]f32 {
    if (part.facing != .dome) return facing_normal(part.facing);
    const cx = (@as(f32, @floatFromInt(part.x0)) + @as(f32, @floatFromInt(part.x1))) / 2;
    const cy = (@as(f32, @floatFromInt(part.y0)) + @as(f32, @floatFromInt(part.y1))) / 2;
    const rx = @max(@as(f32, @floatFromInt(part.x1 - part.x0)) / 2, 1);
    const ry = @max(@as(f32, @floatFromInt(part.y1 - part.y0)) / 2, 1);
    const nx = std.math.clamp((px - cx) / rx, -1, 1);
    const ny = std.math.clamp((py - cy) / ry, -1, 1);
    const nz = @sqrt(@max(1 - nx * nx - ny * ny, 0.05));
    return .{ nx, ny, nz };
}

fn parse_spec(text: []const u8, parts: []Part, n_parts: *usize, size: *[2]usize) !void {
    var lines = std.mem.splitScalar(u8, text, '\n');
    n_parts.* = 0;
    while (lines.next()) |raw| {
        const line = std.mem.trim(u8, raw, " \t\r");
        if (line.len == 0 or line[0] == '#') continue;
        var it = std.mem.tokenizeScalar(u8, line, ' ');
        const first = it.next().?;
        if (std.mem.eql(u8, first, "size")) {
            size[0] = try std.fmt.parseInt(usize, it.next() orelse return error.BadSpec, 10);
            size[1] = try std.fmt.parseInt(usize, it.next() orelse return error.BadSpec, 10);
            continue;
        }
        if (n_parts.* == parts.len) return error.TooManyParts;
        var part: Part = .{
            .material = std.meta.stringToEnum(Material, first) orelse return error.BadMaterial,
            .pattern = std.meta.stringToEnum(Pattern, it.next() orelse "") orelse
                return error.BadPattern,
            .facing = std.meta.stringToEnum(Facing, it.next() orelse "") orelse
                return error.BadFacing,
            .x0 = 0,
            .y0 = 0,
            .x1 = 0,
            .y1 = 0,
            .kind = .rect,
        };
        const kind = it.next() orelse return error.BadSpec;
        var nums: [32]f32 = undefined;
        var n: usize = 0;
        while (it.next()) |tok| {
            var pair = std.mem.splitScalar(u8, tok, ',');
            while (pair.next()) |v| {
                if (n == nums.len) return error.BadSpec;
                nums[n] = try std.fmt.parseFloat(f32, v);
                n += 1;
            }
        }
        if (std.mem.eql(u8, kind, "rect")) {
            if (n != 4) return error.BadSpec;
            part.kind = .rect;
            part.x0 = @intFromFloat(nums[0]);
            part.y0 = @intFromFloat(nums[1]);
            part.x1 = part.x0 + @as(i32, @intFromFloat(nums[2]));
            part.y1 = part.y0 + @as(i32, @intFromFloat(nums[3]));
        } else if (std.mem.eql(u8, kind, "ellipse")) {
            if (n != 4) return error.BadSpec;
            part.kind = .ellipse;
            part.pts[0] = .{ nums[0], nums[1] };
            part.pts[1] = .{ nums[2], nums[3] };
            part.x0 = @intFromFloat(@floor(nums[0] - nums[2]));
            part.y0 = @intFromFloat(@floor(nums[1] - nums[3]));
            part.x1 = @intFromFloat(@ceil(nums[0] + nums[2]));
            part.y1 = @intFromFloat(@ceil(nums[1] + nums[3]));
        } else if (std.mem.eql(u8, kind, "poly")) {
            if (n < 6 or n % 2 != 0 or n / 2 > 16) return error.BadSpec;
            part.kind = .poly;
            part.n_pts = n / 2;
            var minx: f32 = 1e9;
            var miny: f32 = 1e9;
            var maxx: f32 = -1e9;
            var maxy: f32 = -1e9;
            for (0..part.n_pts) |i| {
                part.pts[i] = .{ nums[2 * i], nums[2 * i + 1] };
                minx = @min(minx, nums[2 * i]);
                maxx = @max(maxx, nums[2 * i]);
                miny = @min(miny, nums[2 * i + 1]);
                maxy = @max(maxy, nums[2 * i + 1]);
            }
            part.x0 = @intFromFloat(@floor(minx));
            part.y0 = @intFromFloat(@floor(miny));
            part.x1 = @intFromFloat(@ceil(maxx));
            part.y1 = @intFromFloat(@ceil(maxy));
        } else return error.BadShape;
        parts[n_parts.*] = part;
        n_parts.* += 1;
    }
}

// draws the parts in order; each pixel remembers its part for seams and the outline
pub fn render_shapes(gpa: std.mem.Allocator, text: []const u8) !Grid {
    var parts: [64]Part = undefined;
    var n_parts: usize = 0;
    var size: [2]usize = .{ 16, 16 };
    try parse_spec(text, &parts, &n_parts, &size);
    const w = size[0];
    const h = size[1];
    const px = try gpa.alloc(u8, w * h);
    @memset(px, 0);
    const owner = try gpa.alloc(u8, w * h);
    defer gpa.free(owner);
    @memset(owner, 255);
    const ll = @sqrt(light[0] * light[0] + light[1] * light[1] + light[2] * light[2]);
    for (parts[0..n_parts], 0..) |*part, pi| {
        const ramp = ramps.get(part.material);
        for (0..h) |y| for (0..w) |x| {
            const fx = @as(f32, @floatFromInt(x)) + 0.5;
            const fy = @as(f32, @floatFromInt(y)) + 0.5;
            if (!inside(part, fx, fy)) continue;
            const n = normal_at(part, fx, fy);
            const nl = @sqrt(n[0] * n[0] + n[1] * n[1] + n[2] * n[2]);
            const b = (n[0] * light[0] + n[1] * light[1] + n[2] * light[2]) / (nl * ll);
            const steps: f32 = @floatFromInt(ramp.len - 1);
            const level = std.math.clamp(b * 0.45 + 0.3, 0, 1);
            var idx: i32 = @intFromFloat(@round(level * steps));
            const lx: usize = x -| @as(usize, @intCast(@max(part.x0, 0)));
            const ly: usize = y -| @as(usize, @intCast(@max(part.y0, 0)));
            idx += pattern_offset(part.pattern, lx, ly) + bias.get(part.material);
            idx = std.math.clamp(idx, 0, @as(i32, @intCast(ramp.len - 1)));
            px[y * w + x] = ramp[@intCast(idx)];
            owner[y * w + x] = @intCast(pi);
        };
    }
    // seams: a pixel right below or right of a different material takes its darkest step
    var out = try gpa.dupe(u8, px);
    for (0..h) |y| for (0..w) |x| {
        const i = y * w + x;
        if (owner[i] == 255) continue;
        const mine = parts[owner[i]].material;
        const above = if (y > 0) owner[i - w] else 255;
        const left = if (x > 0) owner[i - 1] else 255;
        const differs = (above != 255 and parts[above].material != mine) or
            (left != 255 and parts[left].material != mine);
        if (differs and mine != .ink) out[i] = ramps.get(mine)[0];
    };
    // outline: shape pixels touching clear become ink
    for (0..h) |y| for (0..w) |x| {
        const i = y * w + x;
        if (owner[i] == 255) continue;
        const edge = x == 0 or y == 0 or x + 1 == w or y + 1 == h or owner[i - 1] == 255 or
            owner[i + 1] == 255 or owner[i - w] == 255 or owner[i + w] == 255;
        if (edge) out[i] = 1;
    };
    gpa.free(px);
    return .{ .w = w, .h = h, .px = out };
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

const grass = 6;

fn num_u8(s: []const u8) !u8 {
    return std.math.cast(u8, try num(s)) orelse error.Usage;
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

    fn font_file(c: Ctx, path: []const u8) !font.Font {
        const text = try std.Io.Dir.cwd().readFileAlloc(c.io, path, c.arena, .unlimited);
        return font.parse(c.arena, text);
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

const blade_bands = "Wyyb";
const blade_smear_tail = 0.35;

// sword overlay frames from a blade spec (see the header), side by side
fn blades(gpa: std.mem.Allocator, text: []const u8) !Grid {
    var w: usize = 0;
    var h: usize = 0;
    var frames: std.ArrayList([]u8) = .empty;
    var bands: [blade_bands.len]u8 = undefined;
    for (blade_bands, &bands) |ch, *b| b.* = glyph_index(ch).?;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |raw| {
        const line = std.mem.trim(u8, raw, " \r\t");
        if (line.len == 0 or line[0] == '#') continue;
        var it = std.mem.tokenizeScalar(u8, line, ' ');
        const op = it.next().?;
        if (std.mem.eql(u8, op, "size")) {
            w = try num(it.next() orelse return error.Usage);
            h = try num(it.next() orelse return error.Usage);
            continue;
        }
        if (!std.mem.eql(u8, op, "frame") or w == 0) return error.Usage;
        const f = try gpa.alloc(u8, w * h);
        @memset(f, 0);
        var b: draw.Blade = .{ .hand = .{ 0, 0 }, .deg = 0 };
        var held = false;
        var behind: ?f64 = null;
        const g: draw.Grid = .{ .w = w, .h = h, .px = f };
        while (it.next()) |key| {
            if (std.mem.eql(u8, key, "hand")) {
                b.hand = .{ try float(it.next()), try float(it.next()) };
                held = true;
            } else if (std.mem.eql(u8, key, "rake")) {
                var v: [8]f64 = undefined;
                for (&v) |*x| x.* = try float(it.next());
                const names = it.next() orelse return error.Usage;
                const colors = try gpa.alloc(u8, names.len);
                for (names, colors) |ch, *c| c.* = glyph_index(ch) orelse return error.Usage;
                const erode = std.fmt.parseFloat(f64, it.peek() orelse "") catch null;
                if (erode != null) _ = it.next();
                draw.rake(g, .{
                    .erode = erode orelse 0,
                    .cx = v[0],
                    .cy = v[1],
                    .radius = v[2],
                    .from = v[3],
                    .to = v[4],
                    .thick = v[5],
                    .gap = v[6],
                    .stagger = v[7],
                    .bands = colors,
                });
            } else if (std.mem.eql(u8, key, "glint")) {
                draw.glint(g, .{ try float(it.next()), try float(it.next()) });
            } else if (std.mem.eql(u8, key, "ang")) {
                b.deg = try float(it.next());
            } else if (std.mem.eql(u8, key, "style")) {
                const name = it.next() orelse return error.Usage;
                b.style = std.meta.stringToEnum(draw.Style, name) orelse return error.Usage;
            } else if (std.mem.eql(u8, key, "len")) {
                b.len = try num(it.next() orelse return error.Usage);
            } else if (std.mem.eql(u8, key, "streak")) {
                behind = try float(it.next());
            } else if (std.mem.eql(u8, key, "smear")) {
                var v: [6]f32 = undefined;
                for (&v) |*x| x.* = @floatCast(try float(it.next()));
                const sm = try draw.smear(gpa, .{
                    .w = w,
                    .h = h,
                    .cx = v[0],
                    .cy = v[1],
                    .radius = v[2],
                    .from = v[3],
                    .to = v[4],
                    .thick = v[5],
                    .tail = blade_smear_tail,
                    .bands = &bands,
                });
                for (f, sm.px) |*d, sp| if (sp != 0) {
                    d.* = sp;
                };
            } else return error.Usage;
        }
        if (held) {
            draw.blade(g, b);
            if (behind) |px_back| draw.streak(g, b, px_back);
        }
        try frames.append(gpa, f);
    }
    const n = frames.items.len;
    if (n == 0) return error.Usage;
    const px = try gpa.alloc(u8, w * n * h);
    for (frames.items, 0..) |f, i| for (0..h) |y| {
        @memcpy(px[y * w * n + i * w ..][0..w], f[y * w ..][0..w]);
    };
    return .{ .w = w * n, .h = h, .px = px };
}

// the player is this tall from the feet, its feet stand here in a 48 px overlay
const pose_height = 29;
const pose_size = 48;
const pose_feet = [2]f64{ 24, 40 };

// the right hand's strokes, one line each: frames, peak speed, travel and the dominant
// direction in the body's axes at the start, the hips' turn
fn print_strokes(gpa: std.mem.Allocator, out: *std.Io.Writer, m: bvh.Motion, min: f64) !void {
    const hand = bvh.find(m, "RightHand") orelse return error.Usage;
    const s = try bvh.strokes(gpa, m, hand, min);
    try out.print("# from to peak frames fast speed(h/s) forward right up (h) turn(deg, +left)" ++
        " way, hips step dip (h)\n", .{});
    const ways = [3][2][]const u8{ .{ "in", "out" }, .{ "left", "right" }, .{ "down", "up" } };
    for (s) |k| {
        var axis: usize = 0;
        for (1..3) |i| if (@abs(k.travel[i]) > @abs(k.travel[axis])) {
            axis = i;
        };
        const way = ways[axis][@intFromBool(k.travel[axis] > 0)];
        const fmt = "{d} {d} {d} {d} {d}-{d} {d:.2} {d:.2} {d:.2} {d:.2} {d:.0} {s}," ++
            " {d:.2} {d:.2}\n";
        try out.print(fmt, .{
            k.from,      k.to,        k.peak,      k.to - k.from, k.fast[0], k.fast[1], k.speed,
            k.travel[0], k.travel[1], k.travel[2], k.turn,        way,       k.step,    k.dip,
        });
    }
}

// stick figure frames side by side; blade spec lines for them go to `out` first
fn pose(
    gpa: std.mem.Allocator,
    out: *std.Io.Writer,
    m: bvh.Motion,
    facing: bvh.Facing,
    frames: []const usize,
    in_place: bool,
) !Grid {
    const last = frames[frames.len - 1];
    const v = try bvh.view_of(gpa, m, frames[0], last, facing, pose_height, pose_feet);
    try out.print("# source frames", .{});
    for (frames) |f| try out.print(" {d}", .{f});
    try out.print("\n", .{});
    const w = pose_size * frames.len;
    const px = try gpa.alloc(u8, w * pose_size);
    @memset(px, 0);
    const frame = try gpa.alloc(u8, pose_size * pose_size);
    const screen = try gpa.alloc([3]f64, m.joints.len);
    const colors: bvh.Colors = .{
        .left = glyph_index('b').?,
        .right = glyph_index('r').?,
        .center = glyph_index('g').?,
        .hand = glyph_index('W').?,
    };
    const hand = bvh.find(m, "RightHand");
    const elbow = bvh.find(m, "RightForeArm");
    for (frames, 0..) |f, k| {
        const pos = try bvh.positions(gpa, m, f);
        const at = if (in_place) v.anchored(pos[0]) else v;
        for (pos, screen) |p, *s| s.* = bvh.project(at, p);
        @memset(frame, 0);
        try bvh.draw(gpa, frame, pose_size, pose_size, m, screen, colors);
        for (0..pose_size) |y| {
            const row = frame[y * pose_size ..][0..pose_size];
            @memcpy(px[y * w + k * pose_size ..][0..pose_size], row);
        }
        if (hand != null and elbow != null) {
            const hp = screen[hand.?];
            const ep = screen[elbow.?];
            const deg = std.math.atan2(hp[1] - ep[1], hp[0] - ep[0]) * 180 / std.math.pi;
            try out.print("# frame hand {d:.0} {d:.0} ang {d:.0}\n", .{ hp[0], hp[1], deg });
        }
    }
    return .{ .w = w, .h = pose_size, .px = px };
}

fn float(word: ?[]const u8) !f64 {
    return std.fmt.parseFloat(f64, word orelse return error.Usage) catch error.Usage;
}

fn compose(c: Ctx, text: []const u8) !Grid {
    var w: usize = 0;
    var h: usize = 0;
    var frames: std.ArrayList([]u8) = .empty;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |raw| {
        const line = std.mem.trim(u8, raw, " \r\t");
        if (line.len == 0 or line[0] == '#') continue;
        var words: [10][]const u8 = undefined;
        var n: usize = 0;
        var it = std.mem.tokenizeScalar(u8, line, ' ');
        while (it.next()) |word| : (n += 1) {
            if (n == words.len) return error.Usage;
            words[n] = word;
        }
        const op = words[0];
        if (std.mem.eql(u8, op, "size")) {
            w = try num(words[1]);
            h = try num(words[2]);
        } else if (std.mem.eql(u8, op, "frame")) {
            const f = try c.arena.alloc(u8, w * h);
            @memset(f, 0);
            try frames.append(c.arena, f);
        } else {
            if (frames.items.len == 0) return error.Usage;
            const sheet_layer = std.mem.eql(u8, op, "sheet");
            const at: usize = if (sheet_layer) 5 else 2;
            const g = if (sheet_layer)
                try read(c.arena, c.img, try rect_arg(words[1..5]))
            else
                try c.grid_file(words[1]);
            const dx = try std.fmt.parseInt(isize, words[at], 10);
            const dy = try std.fmt.parseInt(isize, words[at + 1], 10);
            const flip = n > at + 2 and std.mem.eql(u8, words[at + 2], "flip");
            const dst = frames.items[frames.items.len - 1];
            for (0..g.h) |y| for (0..g.w) |x| {
                const v = g.at(if (flip) g.w - 1 - x else x, y);
                const fx = @as(isize, @intCast(x)) + dx;
                const fy = @as(isize, @intCast(y)) + dy;
                if (v == 0 or fx < 0 or fy < 0 or fx >= w or fy >= h) continue;
                dst[@as(usize, @intCast(fy)) * w + @as(usize, @intCast(fx))] = v;
            };
        }
    }
    if (frames.items.len == 0) return error.Usage;
    const nf = frames.items.len;
    const px = try c.arena.alloc(u8, w * nf * h);
    for (frames.items, 0..) |f, i| for (0..h) |y| {
        @memcpy(px[y * w * nf + i * w ..][0..w], f[y * w ..][0..w]);
    };
    return .{ .w = w * nf, .h = h, .px = px };
}

const BladeWeapon = enum { sword, great, saber };
// the body frame each of the five swing phases shows (Player.swing_body)
const phase_body = [5]usize{ 0, 1, 1, 2, 3 };
const min_smear_deg = 40;

// the signed turn from `a` to `b` the short way, -180..180
fn turn(a: f32, b: f32) f32 {
    return @mod(b - a + 540, 360) - 180;
}

// a stab: the blade turns less than a smear needs while the hand drives this far along it;
// the extension gets a streak as long as the drive, the hold keeps its angle. a stab stays
// in the overlay: the hand slides along the grip, then the blade foreshortens (from the
// front it points at the viewer)
const min_stab_px = 3;
const max_stab_px = 12;
const overlay_px = 48;
const default_len = (draw.Blade{ .hand = .{ 0, 0 }, .deg = 0 }).len;

fn unit(deg: f32) [2]f32 {
    const a = deg * std.math.pi / 180;
    return .{ @cos(a), @sin(a) };
}

// px the far end `reach` px from the hand along `u` lies outside the overlay, along `u`
fn overflow(hand: [2]f32, u: [2]f32, reach: f32) f32 {
    const last = @as(f32, overlay_px) - 0.5;
    var over: f32 = 0;
    for (0..2) |i| {
        const end = hand[i] + u[i] * reach;
        if (end > last) over = @max(over, (end - last) / u[i]);
        if (end < -0.5) over = @max(over, (end + 0.5) / u[i]);
    }
    return @ceil(over);
}

fn blade_spec(out: *std.Io.Writer, hands: [4]raster.Mark, w: BladeWeapon) !void {
    const look: draw.Blade = switch (w) {
        .sword => .{ .hand = .{ 0, 0 }, .deg = 0 },
        .great => .{ .hand = .{ 0, 0 }, .deg = 0, .len = 14, .style = .great },
        .saber => .{ .hand = .{ 0, 0 }, .deg = 0, .style = .saber },
    };
    const smear_r: u32 = if (w == .great) 18 else 14;
    const thick: u32 = if (w == .great) 6 else 5;
    const aim = unit(hands[1].ang);
    const drive = (hands[1].x - hands[0].x) * aim[0] + (hands[1].y - hands[0].y) * aim[1];
    const stab = @abs(turn(hands[0].ang, hands[1].ang)) < min_smear_deg and
        drive >= min_stab_px;
    const tip: f32 = @floatCast(draw.tip(look));
    const grip: f32 = @floatCast(draw.grip(look.style));
    for (phase_body, 0..) |b, phase| {
        const h = hands[b];
        var ang = @round(h.ang);
        if (phase == 2) ang = if (stab)
            @round(hands[1].ang)
        else
            @round(h.ang + turn(h.ang, hands[2].ang) / 2);
        const u = unit(ang);
        const hand = [2]f32{ @round(h.x + overlay_x), @round(h.y + overlay_y) };
        const over = if (stab) overflow(hand, u, tip + 1) else 0;
        const slide = @min(over, grip - 1);
        const x = @round(hand[0] - u[0] * slide);
        const y = @round(hand[1] - u[1] * slide);
        const len = look.len - @as(usize, @intFromFloat(over - slide));
        try out.print("frame hand {d} {d} ang {d}", .{ x, y, ang });
        if (len != default_len) try out.print(" len {d}", .{len});
        if (look.style != .rusty) try out.print(" style {t}", .{look.style});
        const streak = @round(@min(drive, max_stab_px));
        if (phase == 1 and stab) try out.print(" streak {d}", .{streak});
        const swept = turn(hands[0].ang, h.ang);
        if (phase == 1 and @abs(swept) >= min_smear_deg) {
            const from = @round(hands[0].ang);
            try out.print(" smear {d} {d} {d} {d} {d} {d}", .{
                x, y, smear_r, from, from + @round(swept), thick,
            });
        }
        try out.writeByte('\n');
    }
}

// claw rakes driven by the paws (`rakespec`): the marks' head at the claw tips, the
// middle mark on the tip's path, which turns about the shoulder the way the paw goes on
// to the next frame, flattened to `radius`; the strike frame shows the leading share
const rake_thick = 4;
const rake_gap = 5;
const rake_stagger = 2;
const rake_claw_px = 2;
const rake_strike_share = 0.55;
const glint_ahead_px = 2;

// overlay px: the wrist and the hand's angle at contact, the wrist a frame later, the
// shoulder at contact
const Paw = struct { wrist: [2]f32, ang: f32, next: [2]f32, shoulder: [2]f32 };
// a lunge's strike shows the share at the paw (the marks grow out of it), a swipe's the
// share at the head (the paw drags them)
const RakeArc = struct {
    c: [2]f32,
    radius: f32,
    from: f32,
    to: f32,
    glint: [2]f32,
    lunge: bool = false,
};

fn paw_rake(p: Paw, len: f32, r: f32) RakeArc {
    const deg = 180.0 / std.math.pi;
    const u = unit(p.ang);
    const tip = [2]f32{ p.wrist[0] + u[0] * rake_claw_px, p.wrist[1] + u[1] * rake_claw_px };
    const out = [2]f32{ tip[0] - p.shoulder[0], tip[1] - p.shoulder[1] };
    const l = @sqrt(out[0] * out[0] + out[1] * out[1]);
    const n = [2]f32{ out[0] / l, out[1] / l };
    const d = [2]f32{ p.next[0] - p.wrist[0], p.next[1] - p.wrist[1] };
    const spin: f32 = if (n[0] * d[1] - n[1] * d[0] < 0) -1 else 1;
    const rim = r + rake_gap + rake_thick / 2.0;
    const to = std.math.atan2(n[1], n[0]) * deg + spin * rake_stagger / r * deg;
    const ahead = [2]f32{ -n[1] * spin, n[0] * spin };
    return .{
        .c = .{ tip[0] - n[0] * r, tip[1] - n[1] * r },
        .radius = rim,
        .from = to - spin * len / rim * deg,
        .to = to,
        .glint = .{ tip[0] + ahead[0] * glint_ahead_px, tip[1] + ahead[1] * glint_ahead_px },
    };
}

// a straight rake toward `deg_to`: a lunge's runs from the claw tips `len` px on (the
// marks reach the target), otherwise it ends at them (the paw came that way); bowed
// toward the body's middle `mid_x` so a pair of paws mirrors
fn paw_line(p: Paw, deg_to: f32, lunge: bool, len: f32, r: f32, mid_x: f32) RakeArc {
    const deg = 180.0 / std.math.pi;
    const a = unit(p.ang);
    const tip = [2]f32{ p.wrist[0] + a[0] * rake_claw_px, p.wrist[1] + a[1] * rake_claw_px };
    const u = unit(deg_to);
    const back: f32 = if (lunge) 0 else len;
    const tail = [2]f32{ tip[0] - u[0] * back, tip[1] - u[1] * back };
    const head = [2]f32{ tail[0] + u[0] * len, tail[1] + u[1] * len };
    const side: f32 = if ((mid_x - tip[0]) * -u[1] >= 0) 1 else -1;
    const off = @sqrt(@max(r * r - len * len / 4, 0));
    const c = [2]f32{
        (tail[0] + head[0]) / 2 - u[1] * side * off,
        (tail[1] + head[1]) / 2 + u[0] * side * off,
    };
    const from = std.math.atan2(tail[1] - c[1], tail[0] - c[0]) * deg;
    const to = from + turn(from, std.math.atan2(head[1] - c[1], head[0] - c[0]) * deg);
    return .{
        .c = c,
        .radius = r + rake_gap + rake_thick / 2.0,
        .from = from,
        .to = to,
        .glint = .{ tip[0] + u[0] * glint_ahead_px, tip[1] + u[1] * glint_ahead_px },
        .lunge = lunge,
    };
}

test "rakespec toward: from the claw tips to the target, bowed toward the middle" {
    const p: Paw = .{ .wrist = .{ 10, 20 }, .ang = 90, .next = .{ 0, 0 }, .shoulder = .{ 0, 0 } };
    const a = paw_line(p, 90, true, 12, 20, 24);
    try std.testing.expect(a.c[0] > 10 and a.to < a.from);
    try std.testing.expectApproxEqAbs(@as(f32, 10), a.glint[0], 1e-4);
    try std.testing.expectApproxEqAbs(@as(f32, 24), a.glint[1], 1e-4);
}

// a mark in overlay px (the body cell's top left at `at` in the overlay)
fn overlay_mark(ms: []const raster.Mark, key: []const u8, at: [2]f32) !raster.Mark {
    for (ms) |m| if (std.mem.eql(u8, m.key, key))
        return .{ .key = key, .x = m.x + at[0], .y = m.y + at[1], .ang = m.ang };
    return error.NoMark;
}

fn print_rake(out: *std.Io.Writer, a: RakeArc, from: f32, thick: u32, tail: []const u8) !void {
    try out.print(" rake {d:.1} {d:.1} {d:.1} {d:.0} {d:.0} {d} {d} {d} {s}", .{
        a.c[0], a.c[1], a.radius, from, a.to, thick, rake_gap, rake_stagger, tail,
    });
}

fn print_strike(out: *std.Io.Writer, a: RakeArc, from: f32, to: f32) !void {
    var part = a;
    part.to = to;
    try print_rake(out, part, from, 3, "iWWi");
}

// five overlay frames: empty wind up, the strike, contact with a glint, the fade, empty
fn rake_spec(out: *std.Io.Writer, arcs: []const RakeArc) !void {
    try out.writeAll("frame\nframe");
    for (arcs) |a| {
        const part = (a.to - a.from) * rake_strike_share;
        if (a.lunge) try print_strike(out, a, a.from, a.from + part) else {
            try print_strike(out, a, a.to - part, a.to);
        }
    }
    try out.writeAll("\nframe");
    for (arcs) |a| try print_rake(out, a, a.from, rake_thick, "iWWi");
    for (arcs) |a| try out.print(" glint {d:.1} {d:.1}", .{ a.glint[0], a.glint[1] });
    try out.writeAll("\nframe");
    for (arcs) |a| try print_rake(out, a, a.from, 3, "ii 0.5");
    try out.writeAll("\nframe\n");
}

test "rakespec: the head at the claw tips, the tail back along the swing" {
    const a = paw_rake(.{
        .wrist = .{ 10, 0 },
        .ang = 0,
        .next = .{ 10, 5 },
        .shoulder = .{ 0, 0 },
    }, 20, 20);
    // the tip at 12,0 moves down (clockwise): the tail lies above, the glint just below
    try std.testing.expectApproxEqAbs(@as(f32, -8), a.c[0], 1e-4);
    try std.testing.expect(a.to > 0 and a.from < 0);
    const span: f32 = 20.0 / 27.0 * 180.0 / std.math.pi;
    try std.testing.expectApproxEqAbs(span, a.to - a.from, 1e-3);
    try std.testing.expectEqual([2]f32{ 12, 2 }, a.glint);
}

test "bladespec: a stab streaks its extension, holds its angle, stays in the overlay" {
    const mark = struct {
        fn at(x: f32, y: f32, ang: f32) raster.Mark {
            return .{ .key = "hand", .x = x, .y = y, .ang = ang };
        }
    }.at;
    var buf: [512]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    const hands = [4]raster.Mark{
        mark(4, 21, 85), mark(7, 25, 90), mark(5, 23, 80), mark(4, 25, -90),
    };
    try blade_spec(&w, hands, .great);
    try std.testing.expectEqualStrings(
        \\frame hand 20 28 ang 85 len 14 style great
        \\frame hand 23 31 ang 90 style great streak 4
        \\frame hand 23 31 ang 90 style great
        \\frame hand 21 29 ang 80 len 13 style great
        \\frame hand 20 33 ang -90 len 14 style great
        \\
    , w.buffered());
}

test "turn takes the short way" {
    try std.testing.expectEqual(@as(f32, 20), turn(170, -170));
    try std.testing.expectEqual(@as(f32, -90), turn(0, -90));
}

// a drawn part (a head) put on the frames with its mark, anchor ax,ay on the mark; turned
// by quarter turns or flipped (the drawn pixels kept), only on the frames in `frames`
const Paste = struct {
    mark: []const u8,
    g: Grid,
    ax: f32,
    ay: f32,
    frames: u64 = std.math.maxInt(u64),
};
const max_pastes = 8;
const max_textures = 8;

// a grid of the user's pixels as a raster texture: each color a step from the grid's most
// common one, ranked by brightness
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

// the anchor point (not a pixel) of a w x h grid after `turned`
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
        const i = try num(f);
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

// a shot rendered from an export (`raster`), options: flash, nolines, wide <tiles> (the
// cell that many tiles wide, the figure in its middle), cell <w> <h> (frames cut to a
// smaller cell on the same ground point; not with wide), paste <mark> <grid> <ax> <ay>
// [turn r90|r180|r270|flip] [frames <i,j,..>] (a drawn part on the frames with the mark;
// up to `max_pastes`, later ones on top), relief (per px its height and normal as terrain:
// `rasterize` writes them into the elevation and normal maps; not with wide or cell)
fn raster_shot(c: Ctx, text: []const u8, name: []const u8, args: []const []const u8) !struct {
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
    while (i < args.len) : (i += 1) {
        if (std.mem.eql(u8, args[i], "tex")) {
            if (i + 2 >= args.len or n_textures == max_textures) return error.BadTex;
            const mat = raster.material_index(args[i + 1]) orelse return error.NoMaterial;
            textures[n_textures] = try texture_of(c.arena, mat, try c.grid_file(args[i + 2]));
            n_textures += 1;
            i += 2;
            continue;
        }
        if (std.mem.eql(u8, args[i], "flash")) opt.flash = true;
        if (std.mem.eql(u8, args[i], "nolines")) opt.lines = false;
        if (std.mem.eql(u8, args[i], "relief")) {
            opt.relief = try c.arena.alloc(raster.Relief, shot.w * shot.tris.len * shot.h);
        }
        if (std.mem.eql(u8, args[i], "wide")) {
            if (i + 1 >= args.len) return error.BadWide;
            const px_wide = try num(args[i + 1]) * tile_px;
            if (px_wide < shot.w or (px_wide - shot.w) % 2 != 0) return error.BadWide;
            opt.pad = (px_wide - shot.w) / 2;
            i += 1;
        }
        if (std.mem.eql(u8, args[i], "cell")) {
            if (i + 2 >= args.len) return error.BadCell;
            crop = .{ try num(args[i + 1]), try num(args[i + 2]) };
            i += 2;
        }
        if (std.mem.eql(u8, args[i], "paste")) {
            if (i + 4 >= args.len or n_pastes == max_pastes) return error.BadPaste;
            var pa: Paste = .{
                .mark = args[i + 1],
                .g = try c.grid_file(args[i + 2]),
                .ax = try std.fmt.parseFloat(f32, args[i + 3]),
                .ay = try std.fmt.parseFloat(f32, args[i + 4]),
            };
            i += 4;
            while (i + 2 < args.len) {
                if (std.mem.eql(u8, args[i + 1], "turn")) {
                    const t = std.meta.stringToEnum(Turn, args[i + 2]) orelse return error.BadPaste;
                    const a = turned_anchor(pa.g.w, pa.g.h, pa.ax, pa.ay, t);
                    pa.g = try turned(c.arena, pa.g, t);
                    pa.ax, pa.ay = a;
                } else if (std.mem.eql(u8, args[i + 1], "frames")) {
                    pa.frames = try frame_set(args[i + 2]);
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

// each frame cut to a w x h cell around the same ground point: centered across, bottom
// aligned (an export with a big cell feeds smaller sprite cells)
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
    // wine, rust (most common), orange, clear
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
    } else if (std.mem.eql(u8, cmd, "shape")) {
        if (a.len != 1) return usage(out);
        const text = try cwd.readFileAlloc(io, a[0], arena, .unlimited);
        try print(out, try render_shapes(arena, text));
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
    } else if (std.mem.eql(u8, cmd, "film")) {
        const g = try c.area(a, &rest);
        if (rest.len < 3) return usage(out);
        const fg: film.Grid = .{ .w = g.w, .h = g.h, .px = g.px };
        const ground = try read(arena, c.img, tiles(1, 0, 1, 1));
        const scale = if (rest.len > 3) try num(rest[3]) else 6;
        const p = try film.film(arena, fg, try num(rest[0]), try num(rest[1]), ground.px, scale);
        try cwd.writeFile(io, .{ .sub_path = rest[2], .data = try png.encode(arena, p) });
        try out.print("wrote {s} {d}x{d}\n", .{ rest[2], p.w, p.h });
    } else if (std.mem.eql(u8, cmd, "grade")) {
        const g = try c.area(a, &rest);
        if (rest.len < 2) return usage(out);
        const fg: film.Grid = .{ .w = g.w, .h = g.h, .px = g.px };
        const ground: u8 = if (rest.len > 2) try num_u8(rest[2]) else grass;
        const min: u8 = if (rest.len > 3) try num_u8(rest[3]) else 0;
        const cw = try num(rest[0]);
        const ch = try num(rest[1]);
        const mode = if (rest.len > 4)
            std.meta.stringToEnum(film.Mode, rest[4]) orelse return usage(out)
        else
            .anim;
        const lowest = try film.report(arena, out, fg, cw, ch, ground, mode);
        if (lowest < min) {
            out.flush() catch {};
            std.process.exit(1);
        }
    } else if (std.mem.eql(u8, cmd, "pair")) {
        if (a.len != 1) return usage(out);
        try pairs.runPair(io, arena, out, a[0]);
    } else if (std.mem.eql(u8, cmd, "diff")) {
        if (!try pairs.runDiff(io, arena, out, a)) {
            out.flush() catch {};
            std.process.exit(1);
        }
    } else if (std.mem.eql(u8, cmd, "compose")) {
        if (a.len != 1) return usage(out);
        const text = try cwd.readFileAlloc(io, a[0], arena, .unlimited);
        try print(out, try compose(c, text));
    } else if (std.mem.eql(u8, cmd, "smear")) {
        if (a.len < 8) return usage(out);
        var f: [10]f32 = undefined;
        for (a[0..@min(a.len, 10)], 0..) |s, i| {
            f[i] = std.fmt.parseFloat(f32, s) catch return usage(out);
        }
        var bands: std.ArrayList(u8) = .empty;
        for (if (a.len > 10) a[10] else "Wyb") |ch| {
            try bands.append(arena, glyph_index(ch) orelse return usage(out));
        }
        const g = try draw.smear(arena, .{
            .w = @intFromFloat(f[0]),
            .h = @intFromFloat(f[1]),
            .cx = f[2],
            .cy = f[3],
            .radius = f[4],
            .from = f[5],
            .to = f[6],
            .thick = f[7],
            .peak = if (a.len > 8) f[8] else 0.7,
            .lead = if (a.len > 9) f[9] else 0.6,
            .bands = bands.items,
        });
        try print(out, .{ .w = g.w, .h = g.h, .px = g.px });
    } else if (std.mem.eql(u8, cmd, "blade")) {
        if (a.len != 1) return usage(out);
        const text = try cwd.readFileAlloc(io, a[0], arena, .unlimited);
        try print(out, try blades(arena, text));
    } else if (std.mem.eql(u8, cmd, "pose")) {
        if (a.len < 2 or a.len > 6) return usage(out);
        const text = try cwd.readFileAlloc(io, a[0], arena, .unlimited);
        const m = try bvh.parse(arena, text);
        if (std.mem.eql(u8, a[1], "info")) {
            try out.print("frames {d}, {d:.4} s each, joints:", .{ m.frames, m.frame_time });
            for (m.joints) |j| try out.print(" {s}", .{j.name});
            try out.print("\n", .{});
            return;
        }
        if (std.mem.eql(u8, a[1], "strokes")) {
            const min = if (a.len > 2) try float(a[2]) else 0.8;
            return print_strokes(arena, out, m, min);
        }
        if (a.len < 4) return usage(out);
        const facing = std.meta.stringToEnum(bvh.Facing, a[1]) orelse return usage(out);
        var frames: std.ArrayList(usize) = .empty;
        const keys = std.mem.eql(u8, a[2], "keys");
        if (keys) {
            var it = std.mem.splitScalar(u8, a[3], ',');
            while (it.next()) |f| try frames.append(arena, try num(f));
        } else {
            if (a.len < 5) return usage(out);
            const from = try num(a[2]);
            const to = try num(a[3]);
            const count = try num(a[4]);
            if (count == 0 or from > to) return usage(out);
            for (0..count) |k| {
                const step = if (count == 1) 0 else (to - from) * k / (count - 1);
                try frames.append(arena, from + step);
            }
        }
        const opt: usize = if (keys) 4 else 5;
        const in_place = a.len == opt + 1 and std.mem.eql(u8, a[opt], "inplace");
        if (a.len != opt + @intFromBool(in_place)) return usage(out);
        const f = frames.items;
        if (!std.sort.isSorted(usize, f, {}, std.sort.asc(usize))) return usage(out);
        if (f[f.len - 1] >= m.frames) return usage(out);
        try print(out, try pose(arena, out, m, facing, f, in_place));
    } else if (std.mem.eql(u8, cmd, "rot")) {
        if (a.len != 2 and a.len != 4) return usage(out);
        const g = try c.grid_file(a[0]);
        const deg = std.fmt.parseFloat(f32, a[1]) catch return usage(out);
        const fw: f32 = @floatFromInt(g.w);
        const fh: f32 = @floatFromInt(g.h);
        const pivot = a.len == 4;
        const pvx = if (pivot) std.fmt.parseFloat(f32, a[2]) catch return usage(out) else fw / 2;
        const pvy = if (pivot) std.fmt.parseFloat(f32, a[3]) catch return usage(out) else fh / 2;
        const r = try draw.rotate(arena, .{ .w = g.w, .h = g.h, .px = g.px }, deg, pvx, pvy);
        try print(out, .{ .w = r.w, .h = r.h, .px = r.px });
    } else if (std.mem.eql(u8, cmd, "grow")) {
        if (a.len != 1) return usage(out);
        const h = try num(a[0]) * tile_px;
        for ([_][]const u8{ sheet_path, normals_path, elevation_path }) |path| {
            const img = try png.decode(arena, try cwd.readFileAlloc(io, path, arena, .unlimited));
            const grown = try pad_rows(arena, img, h);
            try cwd.writeFile(io, .{ .sub_path = path, .data = try png.encode(arena, grown) });
        }
        try out.print("grew the sheet, normals and elevation to {d} px high\n", .{h});
        return;
    } else if (std.mem.eql(u8, cmd, "font")) {
        if (a.len < 2) return usage(out);
        const fnt = try c.font_file(a[0]);
        const style = std.meta.stringToEnum(font.Style, a[1]) orelse return usage(out);
        const redrawn: ?font.Font = if (a.len > 2) try c.font_file(a[2]) else null;
        const g: Grid = .{
            .w = fnt.glyphs.len * tile_px,
            .h = tile_px,
            .px = try arena.alloc(u8, fnt.glyphs.len * tile_px * tile_px),
        };
        for (fnt.glyphs, 0..) |gl, i| {
            const own = if (redrawn) |r| r.find(gl.ch) else null;
            const s = if (own) |o| o.* else font.shape(gl, style, fnt.shear);
            const px = font.bake(s, style);
            for (0..tile_px) |y| {
                @memcpy(g.px[y * g.w + i * tile_px ..][0..tile_px], px[y * tile_px ..][0..tile_px]);
            }
        }
        try print_legend(out);
        try print(out, g);
        return;
    } else if (std.mem.eql(u8, cmd, "beam")) {
        if (a.len != 0) return usage(out);
        try beam_cells(c.img);
        try save(io, arena, c.img);
        try out.print("beam chunks at tile {d},{d}\n", .{ chunk.tx, chunk.ty });
    } else if (std.mem.eql(u8, cmd, "free")) {
        if (a.len != 2) return usage(out);
        const tw = c.img.w / tile_px;
        const th = c.img.h / tile_px;
        const clear = try tile_clear(arena, c.img);
        var found: usize = 0;
        for (0..th) |ty| for (0..tw) |tx| {
            if (found == 20) break;
            if (!rect_clear(clear, tw, th, .{ tx, ty, try num(a[0]), try num(a[1]) })) continue;
            try out.print("{d} {d}\n", .{ tx, ty });
            found += 1;
        };
    } else if (std.mem.eql(u8, cmd, "flatnormals")) {
        const r = try rect_arg(a);
        const bytes_n = try cwd.readFileAlloc(io, normals_path, arena, .unlimited);
        const normals = try png.decode(arena, bytes_n);
        const n = flat_normals(c.img, normals, r);
        const data = try png.encode(arena, normals);
        try cwd.writeFile(io, .{ .sub_path = normals_path, .data = data });
        try out.print("flat normals on {d} px\n", .{n});
        return;
    } else if (std.mem.eql(u8, cmd, "shots")) {
        if (a.len < 6) return usage(out);
        const at = [2]usize{ try num(a[1]), try num(a[2]) };
        const by = std.mem.indexOfScalar(u8, a[3], 'x');
        const size = if (by) |k|
            [2]usize{ try num(a[3][0..k]), try num(a[3][k + 1 ..]) }
        else
            @as([2]usize, @splat(try num(a[3])));
        const zoom = try num(a[4]);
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
        try cwd.writeFile(io, .{ .sub_path = a[0], .data = try png.encode(arena, big) });
        try out.print("wrote {s} {d}x{d}\n", .{ a[0], big.w, big.h });
        return;
    } else if (std.mem.eql(u8, cmd, "raster")) {
        if (a.len < 2) return usage(out);
        const text = try cwd.readFileAlloc(io, a[0], arena, .unlimited);
        const r = try raster_shot(c, text, a[1], a[2..]);
        for (r.shot.marks, 0..) |ms, f| for (ms) |m| {
            try out.print("# mark {s} {d} {d:.1} {d:.1} {d:.0}\n", .{
                m.key, f, m.x + overlay_x, m.y + overlay_y, m.ang,
            });
        };
        try print_legend(out);
        try print(out, r.grid);
    } else if (std.mem.eql(u8, cmd, "bladespec")) {
        if (a.len != 3) return usage(out);
        const text = try cwd.readFileAlloc(io, a[0], arena, .unlimited);
        const shot = try raster.parse(arena, text, a[1]);
        const weapon = std.meta.stringToEnum(BladeWeapon, a[2]) orelse return usage(out);
        var hands: [4]raster.Mark = undefined;
        if (shot.marks.len != hands.len) return error.NeedFourFrames;
        for (shot.marks, &hands) |ms, *hd| {
            for (ms) |m| if (std.mem.eql(u8, m.key, "hand")) {
                hd.* = m;
            };
        }
        try out.print("# {s} from {s} hand marks (`px bladespec`)\nsize 48 48\n", .{
            @tagName(weapon), a[1],
        });
        try blade_spec(out, hands, weapon);
    } else if (std.mem.eql(u8, cmd, "rakespec")) {
        if (a.len < 5) return usage(out);
        const text = try cwd.readFileAlloc(io, a[0], arena, .unlimited);
        const shot = try raster.parse(arena, text, a[1]);
        if (shot.marks.len < 3) return error.NeedThreeFrames;
        const len: f32 = @floatCast(try float(a[2]));
        const flat: f32 = @floatCast(try float(a[3]));
        const lunge = a.len > 6 and std.mem.eql(u8, a[4], "toward");
        const line = lunge or (a.len > 6 and std.mem.eql(u8, a[4], "along"));
        const target: f32 = if (line) @floatCast(try float(a[5])) else 0;
        const paws = a[if (line) 6 else 4..];
        // marks are in body px: the body cell sits centered in the overlay, on its feet
        const ox = (@as(f32, overlay_px) - @as(f32, @floatFromInt(shot.w))) / 2;
        const oy = @as(f32, overlay_feet) - @as(f32, @floatFromInt(shot.h));
        const arcs = try arena.alloc(RakeArc, paws.len);
        for (paws, arcs) |paw, *arc| {
            if (!std.mem.startsWith(u8, paw, "paw")) return usage(out);
            const shoulder = try std.mem.concat(arena, u8, &.{ "shoulder", paw[3..] });
            const w = try overlay_mark(shot.marks[1], paw, .{ ox, oy });
            const n = try overlay_mark(shot.marks[2], paw, .{ ox, oy });
            const s = try overlay_mark(shot.marks[1], shoulder, .{ ox, oy });
            const p: Paw = .{
                .wrist = .{ w.x, w.y },
                .ang = w.ang,
                .next = .{ n.x, n.y },
                .shoulder = .{ s.x, s.y },
            };
            const mid: f32 = overlay_px / 2;
            // the angle is for a paw left of the middle, mirrored for one right of it
            const aim = if (w.x > mid) 180 - target else target;
            arc.* = if (line) paw_line(p, aim, lunge, len, flat, mid) else paw_rake(p, len, flat);
        }
        try out.print("# claw rakes from {s} paw marks (`px rakespec`)\nsize 48 48\n", .{a[1]});
        try rake_spec(out, arcs);
    } else if (std.mem.eql(u8, cmd, "rasterize")) {
        if (a.len != 2) return usage(out);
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
                shift = .{ try num(opts[1]), try num(opts[2]) };
                opts = opts[3..];
            }
            const r = try raster_shot(c, text, w[0], opts);
            const x = try num(w[1]) * tile_px + shift[0];
            const y = try num(w[2]) * tile_px + shift[1];
            try write(c.img, x, y, r.grid);
            if (r.relief) |rel| {
                if (maps == null) {
                    const e = try cwd.readFileAlloc(io, elevation_path, arena, .unlimited);
                    const nm = try cwd.readFileAlloc(io, normals_path, arena, .unlimited);
                    maps = .{ try png.decode(arena, e), try png.decode(arena, nm) };
                }
                try write_relief(maps.?, x, y, r.grid.w, rel);
            }
            n += 1;
        }
        if (maps) |m| for ([_][]const u8{ elevation_path, normals_path }, m) |path, img| {
            try cwd.writeFile(io, .{ .sub_path = path, .data = try png.encode(arena, img) });
        };
        try save(io, arena, c.img);
        try out.print("rasterized {d} shots into the sheet\n", .{n});
    } else if (std.mem.eql(u8, cmd, "outline")) {
        if (a.len < 1) return usage(out);
        const g = try c.grid_file(a[0]);
        const selective = a.len > 1 and std.mem.eql(u8, a[1], "selective");
        const r = try draw.outline(arena, .{ .w = g.w, .h = g.h, .px = g.px }, selective);
        try print(out, .{ .w = r.w, .h = r.h, .px = r.px });
    } else if (std.mem.eql(u8, cmd, "elevate")) {
        const r = try rect_arg(a);
        const e = try elevate(arena, try read(arena, c.img, r));
        const lb = try cwd.readFileAlloc(io, elevation_path, arena, .unlimited);
        const map = try png.decode(arena, lb);
        if (map.w != c.img.w or map.h != c.img.h) return error.SizeMismatch;
        var raised: usize = 0;
        for (0..r.h) |y| for (0..r.w) |x| {
            const v = e.lift[y * r.w + x];
            const p = (r.y + y) * map.w + r.x + x;
            map.px[p * 4 ..][0..4].* = if (v == 0) .{ 0, 0, 0, 0 } else .{ v, 0, 0, 255 };
            raised += @intFromBool(v != 0);
        };
        const data = try png.encode(arena, map);
        try cwd.writeFile(io, .{ .sub_path = elevation_path, .data = data });
        try out.print("elevated {d} px, face height {d}\n", .{ raised, e.face });
    } else return usage(out);
}

// terrain elevation of a plateau stamp, art px each pixel stands above its ground point:
// per column the south cliff face is the lowest run of rock (ink, wine, rust, orange, red)
// with ground (grass, navy, clear) below; its pixels stand 1..L above the foot, everything
// above stands at the face height up to the north rim (an ink run with no rock above it).
// a run much longer than the stamp's usual face height (`Elevation.face`, the most common
// run) is a side wall: its lowest `face` rows are face, the rest is top. columns without a
// face between columns with faces (ramp gaps) take the nearer neighbour's face rows.
pub const Elevation = struct { lift: []u8, face: usize };

const rock_glyphs = "kwuor";
const max_ramp_gap = 40;
const min_face = 4;
const foot_jag = 4;
// gaps up to this wide between raised pixels in a row are holes left at ground level
const max_hole = 3;
const ramp_run = 2;
const min_mouth = 8;

fn is_rock(i: u8) bool {
    return i < hole and std.mem.indexOfScalar(u8, rock_glyphs, glyphs[i]) != null;
}

pub fn elevate(gpa: std.mem.Allocator, g: Grid) !Elevation {
    const lift = try gpa.alloc(u8, g.w * g.h);
    @memset(lift, 0);
    // per column: face bottom row + 1 (the foot) and face length, 0 = none
    const foot = try gpa.alloc(usize, g.w);
    defer gpa.free(foot);
    const len = try gpa.alloc(usize, g.w);
    defer gpa.free(len);
    var counts: [256]usize = @splat(0);
    for (0..g.w) |x| {
        foot[x] = 0;
        len[x] = 0;
        var y = g.h;
        while (y > 0 and !is_rock(g.at(x, y - 1))) y -= 1;
        if (y == 0) continue;
        const b = y;
        while (y > 0 and is_rock(g.at(x, y - 1))) y -= 1;
        if (b - y < min_face or y == 0) continue;
        foot[x] = b;
        len[x] = b - y;
        counts[@min(len[x], 255)] += 1;
    }
    const face = std.mem.indexOfMax(usize, &counts);
    if (counts[face] == 0) return .{ .lift = lift, .face = 0 };
    const outside = try outside_ground(gpa, g);
    defer gpa.free(outside);
    // one ground row per face: neighbour columns whose feet lie within `foot_jag` (a jagged
    // or rounded bottom outline) stand on the lowest of them, so the face pixels share the
    // feet row of their blocks and skip them, like a sprite skips its own shadow
    const ground = try gpa.dupe(usize, foot);
    defer gpa.free(ground);
    var start: usize = 0;
    for (1..g.w + 1) |x| {
        const joined = x < g.w and foot[x] != 0 and foot[x - 1] != 0 and
            @max(foot[x], foot[x - 1]) - @min(foot[x], foot[x - 1]) <= foot_jag;
        if (joined) continue;
        const lowest = std.mem.max(usize, foot[start..x]);
        @memset(ground[start..x], lowest);
        start = x;
    }
    for (0..g.w) |x| {
        var b = foot[x];
        var l = @min(len[x], face);
        var s = ground[x];
        if (b == 0) {
            const n = nearest_face(foot, x) orelse continue;
            b = foot[n];
            l = @min(len[n], face);
            s = ground[n];
        }
        const h: u8 = @intCast(@min(face, 255));
        for (b - l..b) |y| lift[y * g.w + x] = @intCast(@min(s - y, h));
        // the top, up to the outside ground
        var y = b - l;
        // (never standing on ground past the face's foot: a short face run under a full
        // height top would push the column's feet row off its face's)
        while (y > 0 and !outside[(y - 1) * g.w + x]) : (y -= 1) {
            lift[(y - 1) * g.w + x] = @intCast(@min(s - (y - 1), h));
        }
    }
    fill_holes(lift, g.w, g.h);
    try slope_ramps(gpa, g, lift, face);
    return .{ .lift = lift, .face = face };
}

// ramps: raised pixels that are no rock (no rim or face between them and the ground) next
// to unraised ground or the stamp's edge, in runs of `min_mouth` (grass tufts on a rim are
// shorter), are ramp mouths; from each the lift rises straight away from the open side to
// the face height over `ramp_run` face heights of sheet pixels
fn slope_ramps(gpa: std.mem.Allocator, g: Grid, lift: []u8, face: usize) !void {
    const open = try gpa.alloc(u4, lift.len);
    defer gpa.free(open);
    const mouth = try gpa.alloc(bool, lift.len);
    defer gpa.free(mouth);
    for (open, mouth, lift, 0..) |*o, *m, l, p| {
        o.* = if (l == 0 or is_rock(g.px[p])) 0 else open_sides(g, lift, p);
        m.* = o.* != 0;
    }
    const in_row = try gpa.alloc(bool, lift.len);
    defer gpa.free(in_row);
    const in_col = try gpa.alloc(bool, lift.len);
    defer gpa.free(in_col);
    @memset(in_row, false);
    @memset(in_col, false);
    mark_runs(mouth, in_row, g.h, g.w, g.w, 1);
    mark_runs(mouth, in_col, g.w, g.h, 1, g.w);
    const run = ramp_run * face;
    for (open, in_row, in_col, 0..) |o, r, c, p| {
        if (r and o & side_down != 0) climb(g, lift, p, .{ 0, -1 }, face, run);
        if (r and o & side_up != 0) climb(g, lift, p, .{ 0, 1 }, face, run);
        if (c and o & side_left != 0) climb(g, lift, p, .{ 1, 0 }, face, run);
        if (c and o & side_right != 0) climb(g, lift, p, .{ -1, 0 }, face, run);
    }
}

const side_left: u4 = 1;
const side_right: u4 = 2;
const side_up: u4 = 4;
const side_down: u4 = 8;

// the 4-neighbours that are unraised ground (no rock) or off the stamp
fn open_sides(g: Grid, lift: []const u8, p: usize) u4 {
    const x = p % g.w;
    const y = p / g.w;
    const flat = struct {
        fn at(gr: Grid, l: []const u8, q: usize) bool {
            return l[q] == 0 and !is_rock(gr.px[q]);
        }
    }.at;
    var o: u4 = 0;
    if (x == 0 or flat(g, lift, p - 1)) o |= side_left;
    if (x + 1 == g.w or flat(g, lift, p + 1)) o |= side_right;
    if (y == 0 or flat(g, lift, p - g.w)) o |= side_up;
    if (y + 1 == g.h or flat(g, lift, p + g.w)) o |= side_down;
    return o;
}

// from a ramp mouth straight into the plateau: the lift rises by distance up to the face
fn climb(g: Grid, lift: []u8, p: usize, dir: [2]i2, face: usize, run: usize) void {
    var x: isize = @intCast(p % g.w);
    var y: isize = @intCast(p / g.w);
    for (0..run) |d| {
        if (x < 0 or y < 0 or x >= g.w or y >= g.h) return;
        const q = @as(usize, @intCast(y)) * g.w + @as(usize, @intCast(x));
        if (lift[q] == 0 or is_rock(g.px[q])) return;
        lift[q] = @intCast(@min(lift[q], face * (d + 1) / (run + 1)));
        x += dir[0];
        y += dir[1];
    }
}

// clear pixels and the ground reached from them without crossing rock (the ground around a
// plateau; its top is walled off by its rim and cliffs). ramp gaps in the walls narrower
// than 2 * `ramp_close` stay shut: the fill first keeps `ramp_close` px away from rock, then
// grows back that far, so only the ramp itself joins the outside
const ramp_close = 16;

fn outside_ground(gpa: std.mem.Allocator, g: Grid) ![]bool {
    const n = g.w * g.h;
    // rock count prefix sums, (w + 1) x (h + 1)
    const sums = try gpa.alloc(u32, (g.w + 1) * (g.h + 1));
    defer gpa.free(sums);
    @memset(sums, 0);
    for (0..g.h) |y| for (0..g.w) |x| {
        const row = (y + 1) * (g.w + 1);
        const up = y * (g.w + 1);
        sums[row + x + 1] = @intFromBool(is_rock(g.at(x, y))) + sums[row + x] +
            sums[up + x + 1] - sums[up + x];
    };
    const dist = try gpa.alloc(u16, n);
    @memset(dist, std.math.maxInt(u16));
    var queue: std.ArrayList(usize) = .empty;
    defer queue.deinit(gpa);
    for (g.px, 0..) |i, p| if (i == 0) {
        dist[p] = 0;
        try queue.append(gpa, p);
    };
    // pass 1: away from rock; pass 2: from everything reached, back up to `ramp_close`
    for (0..2) |pass| {
        var head: usize = 0;
        while (head < queue.items.len) : (head += 1) {
            const p = queue.items[head];
            const x = p % g.w;
            const y = p / g.w;
            const next = [4]?usize{
                if (x > 0) p - 1 else null,
                if (x + 1 < g.w) p + 1 else null,
                if (y > 0) p - g.w else null,
                if (y + 1 < g.h) p + g.w else null,
            };
            for (next) |maybe| if (maybe) |q| {
                if (dist[q] != std.math.maxInt(u16) or is_rock(g.px[q])) continue;
                if (pass == 0 and near_rock(g, sums, q)) continue;
                if (pass == 1 and dist[p] >= ramp_close) continue;
                dist[q] = if (pass == 0) 0 else dist[p] + 1;
                try queue.append(gpa, q);
            };
        }
    }
    const seen = try gpa.alloc(bool, n);
    for (seen, dist) |*s, d| s.* = d != std.math.maxInt(u16);
    gpa.free(dist);
    return seen;
}

fn near_rock(g: Grid, sums: []const u32, p: usize) bool {
    const x = p % g.w;
    const y = p / g.w;
    const x0 = x -| ramp_close;
    const y0 = y -| ramp_close;
    const x1 = @min(g.w, x + ramp_close + 1);
    const y1 = @min(g.h, y + ramp_close + 1);
    const s = g.w + 1;
    return sums[y1 * s + x1] + sums[y0 * s + x0] - sums[y0 * s + x1] - sums[y1 * s + x0] > 0;
}

// a column with a face within `max_ramp_gap` on both sides: the nearer one
fn nearest_face(foot: []const usize, x: usize) ?usize {
    var left: ?usize = null;
    var right: ?usize = null;
    for (1..max_ramp_gap + 1) |d| {
        if (left == null and x >= d and foot[x - d] != 0) left = x - d;
        if (right == null and x + d < foot.len and foot[x + d] != 0) right = x + d;
    }
    const l = left orelse return null;
    const r = right orelse return null;
    return if (x - l <= r - x) l else r;
}

// every beam chunk cell: clear, then its 16 px in its color
fn beam_cells(img: png.Rgba) !void {
    const w = chunk.rises * tile_px;
    const h = chunk.colors.len * 2 * tile_px;
    const x0 = chunk.tx * tile_px;
    const y0 = chunk.ty * tile_px;
    if (x0 + w > img.w or y0 + h > img.h) return error.OutsideSheet;
    for (0..h) |y| for (0..w) |x| {
        img.at(x0 + x, y0 + y).* = rgba_of(0);
    };
    for (chunk.colors, 0..) |c, row| for (0..2) |steep| for (0..chunk.rises) |r| {
        const cx = x0 + r * tile_px;
        const cy = y0 + (2 * row + steep) * tile_px;
        for (0..chunk.len) |k| {
            const o = chunk.offset(@intCast(k), @intCast(r));
            const x, const y = if (steep == 1) .{ o, k } else .{ k, o };
            img.at(cx + x, cy + y).* = rgba_of(c);
        }
    };
}

test "beam cells: one px per step along the major axis, all in the chunk's color" {
    const w = (chunk.tx + chunk.rises) * tile_px;
    const h = (chunk.ty + chunk.colors.len * 2) * tile_px;
    const px = try std.testing.allocator.alloc(u8, w * h * 4);
    defer std.testing.allocator.free(px);
    const img: png.Rgba = .{ .w = w, .h = h, .px = px };
    try beam_cells(img);
    for (chunk.colors, 0..) |c, row| for (0..2) |steep| for (0..chunk.rises) |r| {
        const cx = (chunk.tx + r) * tile_px;
        const cy = (chunk.ty + 2 * row + steep) * tile_px;
        for (0..tile_px) |major| {
            var on: usize = 0;
            for (0..tile_px) |minor| {
                const x, const y = if (steep == 1) .{ minor, major } else .{ major, minor };
                const p = img.at(cx + x, cy + y).*;
                if (p[3] == 0) continue;
                on += 1;
                try std.testing.expectEqual(rgba_of(c), p);
            }
            try std.testing.expectEqual(@as(usize, 1), on);
        }
    };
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

// a flat normal 1 px high under every drawn sheet pixel of `r` (tiny art: computed bevels
// would tilt 1-2 px shapes); returns the count
fn flat_normals(sheet: png.Rgba, normals: png.Rgba, r: Rect) usize {
    var n: usize = 0;
    for (r.y..r.y + r.h) |y| for (r.x..r.x + r.w) |x| {
        if (sheet.at(x, y)[3] == 0) continue;
        normals.at(x, y).* = .{ 128, 128, 255, 1 };
        n += 1;
    };
    return n;
}

// a rendered relief (`raster ... relief`, w px wide) at x0, y0 of the elevation and normal
// maps: a raised px gets its lift, a drawn px its normal at full height (3: it shades the
// ground behind it from point lights), the rest of the rect is cleared
fn write_relief(
    maps: [2]png.Rgba,
    x0: usize,
    y0: usize,
    w: usize,
    rel: []const raster.Relief,
) !void {
    const elev, const norm = maps;
    const h = rel.len / w;
    if (x0 + w > elev.w or y0 + h > elev.h or elev.w != norm.w or elev.h != norm.h)
        return error.OutsideSheet;
    for (0..h) |y| for (0..w) |x| {
        const r = rel[y * w + x];
        const drawn = r.drawn;
        elev.at(x0 + x, y0 + y).* = if (r.lift == 0) @splat(0) else .{ r.lift, 0, 0, 255 };
        var rgb: [3]u8 = undefined;
        for (&rgb, r.normal) |*c, v| c.* = @intFromFloat(@round((v + 1) / 2 * 255));
        norm.at(x0 + x, y0 + y).* = if (drawn) .{ rgb[0], rgb[1], rgb[2], 255 } else @splat(0);
    };
}

test "relief: lifts into the elevation map, normals at full height, the rest cleared" {
    var e: [3 * 4]u8 = @splat(9);
    var m: [3 * 4]u8 = @splat(9);
    const maps = [2]png.Rgba{ .{ .w = 3, .h = 1, .px = &e }, .{ .w = 3, .h = 1, .px = &m } };
    const rel = [_]raster.Relief{ .{ .drawn = true, .lift = 7, .normal = .{ 0, 1, 0 } }, .{} };
    try write_relief(maps, 1, 0, 2, &rel);
    try std.testing.expectEqualSlices(u8, &.{ 9, 9, 9, 9, 7, 0, 0, 255, 0, 0, 0, 0 }, &e);
    try std.testing.expectEqualSlices(u8, &.{ 9, 9, 9, 9, 128, 255, 128, 255, 0, 0, 0, 0 }, &m);
}

test "flatnormals: only under drawn pixels" {
    var s = [_]u8{ 0, 0, 0, 0, 9, 9, 9, 255 };
    var m: [8]u8 = @splat(0);
    const sheet: png.Rgba = .{ .w = 2, .h = 1, .px = &s };
    const normals: png.Rgba = .{ .w = 2, .h = 1, .px = &m };
    const r: Rect = .{ .x = 0, .y = 0, .w = 2, .h = 1 };
    try std.testing.expectEqual(1, flat_normals(sheet, normals, r));
    try std.testing.expectEqualSlices(u8, &.{ 0, 0, 0, 0, 128, 128, 255, 1 }, &m);
}

// a size x size crop at `at` of a binary ppm (p6, 8 bit) into `strip` at column `x0`;
// outside the frame stays clear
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

fn usage(out: *std.Io.Writer) !void {
    try out.writeAll("usage: zig build px -- get|put|view|lint|turn|shape|synth (see px.zig)\n");
    return error.Usage;
}

// marks `keep` on runs of at least `min_mouth` set pixels along lines: `lines` lines of
// `len` pixels, `step` apart along a line, `stride` apart between lines
fn mark_runs(
    set: []const bool,
    keep: []bool,
    lines: usize,
    len: usize,
    stride: usize,
    step: usize,
) void {
    for (0..lines) |line| {
        var i: usize = 0;
        while (i < len) {
            const at = line * stride;
            if (!set[at + i * step]) {
                i += 1;
                continue;
            }
            var end = i;
            while (end < len and set[at + end * step]) end += 1;
            if (end - i >= min_mouth) {
                for (i..end) |j| keep[at + j * step] = true;
            }
            i = end;
        }
    }
}

fn fill_holes(lift: []u8, w: usize, h: usize) void {
    for (0..h) |y| {
        const row = lift[y * w ..][0..w];
        var x: usize = 1;
        while (x < w) : (x += 1) {
            if (row[x] != 0 or row[x - 1] == 0) continue;
            var end = x;
            while (end < w and row[end] == 0) end += 1;
            if (end < w and end - x <= max_hole) @memset(row[x..end], @min(row[x - 1], row[end]));
            x = end;
        }
    }
}

test "elevate: short zero runs between raised pixels are filled, wide gaps stay" {
    var lift = [_]u8{ 5, 0, 5, 6, 0, 0, 7, 3, 0, 0, 0, 0, 3, 0 };
    fill_holes(&lift, lift.len, 1);
    try std.testing.expectEqualSlices(
        u8,
        &.{ 5, 5, 5, 6, 6, 6, 7, 3, 0, 0, 0, 0, 3, 0 },
        &lift,
    );
}

test "elevate: a ramp gap in the face slopes from the ground up, the faces stay" {
    const gpa = std.testing.allocator;
    var line: usize = 0;
    // a 4 px face with an 8 px gap of grass (the ramp) in columns 3..10
    const g = try parse(gpa,
        \\ggggggggggggggg.
        \\kkkkkkkkkkkkkkkg
        \\llllllllllllllkg
        \\llllllllllllllkg
        \\kkkllllllllkkkkg
        \\wwwllllllllwwwkg
        \\wwwllllllllwwwkg
        \\kkkllllllllkkkkg
        \\nnnllllllllnnnng
        \\gggggggggggggggg
    , &line);
    defer gpa.free(g.px);
    const e = try elevate(gpa, g);
    defer gpa.free(e.lift);
    const face = [_]u8{ 4, 4, 4, 4, 3, 2, 1, 0 };
    for (face, 1..) |v, y| try std.testing.expectEqual(v, e.lift[y * g.w]);
    const mid = 6;
    try std.testing.expectEqual(@as(u8, 0), e.lift[7 * g.w + mid]);
    try std.testing.expect(e.lift[4 * g.w + mid] < 4);
    for (2..8) |y| try std.testing.expect(e.lift[y * g.w + mid] <= e.lift[(y - 1) * g.w + mid]);
}

test "elevate: face pixels stand above the foot, the top at face height up to the rim" {
    const gpa = std.testing.allocator;
    var line: usize = 0;
    // a 4 px face (wine) under a top (lime) walled by ink, outside grass above, ground (navy
    // shadow, green) below; the last column is outside ground only
    const g = try parse(gpa,
        \\ggggg.
        \\kkkkkg
        \\llllkg
        \\llllkg
        \\kkkkkg
        \\wwwwkg
        \\wwwwkg
        \\kkkkkg
        \\nnnnng
        \\gggggg
    , &line);
    defer gpa.free(g.px);
    const e = try elevate(gpa, g);
    defer gpa.free(e.lift);
    try std.testing.expectEqual(@as(usize, 4), e.face);
    const col = [_]u8{ 0, 4, 4, 4, 4, 3, 2, 1, 0, 0 };
    for (col, 0..) |v, y| try std.testing.expectEqual(v, e.lift[y * g.w]);
    // the east wall: its lowest face rows stand like the face, the rest like the top
    const wall = [_]u8{ 0, 4, 4, 4, 4, 3, 2, 1, 0, 0 };
    for (wall, 0..) |v, y| try std.testing.expectEqual(v, e.lift[y * g.w + 4]);
    for (0..g.h) |y| try std.testing.expectEqual(@as(u8, 0), e.lift[y * g.w + 5]);
}

test {
    _ = draw;
    _ = film;
    _ = font;
    _ = grade;
    _ = raster;
    _ = pairs;
}

test "blade spec: frames side by side, the smear under the blade, bad lines rejected" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const g = try blades(arena,
        \\# two frames
        \\size 48 48
        \\frame hand 17 26 ang -120
        \\frame hand 30 28 ang -45 smear 30 28 14 -140 -45 5
        \\frame hand 20 28 ang 0 streak 6
        \\frame rake 10 10 30 0 90 2.5 4 0 Wi
    );
    try std.testing.expectEqual(@as(usize, 192), g.w);
    var raked: usize = 0;
    for (0..48) |y| for (144..192) |x| {
        raked += @intFromBool(g.at(x, y) == glyph_index('W').?);
    };
    try std.testing.expect(raked > 10);
    try std.testing.expectEqual(glyph_index('y').?, g.at(96 + 17, 28));
    var rim: usize = 0;
    for (0..48) |y| for (48..96) |x| {
        rim += @intFromBool(g.at(x, y) == glyph_index('W').? and g.at(x - 48, y) == 0);
    };
    try std.testing.expect(rim > 10);
    try std.testing.expectError(error.Usage, blades(arena, "frame hand 1 2\n"));
    try std.testing.expectError(error.Usage, blades(arena, "size 8 8\nframe ang\n"));
}

test "glyphs cover the palette once each, then the hole" {
    try std.testing.expectEqual(palette.rgb.len + 1, glyphs.len);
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
    .{ 7, 55, 3, 1, 1, 1 }, // fence: left end, middle, right end
    .{ 4, 57, 2, 2, 2, 2 }, // well
    .{ 6, 57, 2, 2, 2, 2 }, // dish
    .{ 0, 59, 5, 4, 5, 4 }, // house
    .{ 24, 63, 16, 2, 1, 2 }, // player swing
    .{ 0, 63, 8, 2, 1, 2 }, // player hurt, hurt flash
    .{ 0, 41, 11, 1, 1, 1 }, // rogue robot
    .{ 0, 42, 3, 2, 1, 2 }, // training dummy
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
