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
const std = @import("std");
const png = @import("png");
const draw = @import("draw.zig");
const bvh = @import("bvh.zig");
const film = @import("film.zig");
const font = @import("font.zig");
const grade = @import("grade.zig");
const raster = @import("raster.zig");
const pairs = @import("pair.zig");
const cli = @import("cli.zig");
const image_file = @import("image_file.zig");
const Grid = @import("Grid.zig");
const palette_rgba = @import("palette_rgba.zig");
const rgba_of = palette_rgba.rgba_of;
const chunk = @import("chunk");

const Ctx = @import("px/Ctx.zig");
const Sheet = @import("px/Sheet.zig");
const args_lib = @import("px/args.zig");
const shot = @import("px/shot.zig");
const rake = @import("px/rake.zig");
const blade = @import("px/blade.zig");
const overlay = @import("px/overlay.zig");
const turn = overlay.turn;
const pose = @import("px/pose.zig");
const compose = @import("px/compose.zig");
const shape = @import("px/shape.zig");
const synth = @import("px/synth.zig");
const shadows = @import("px/shadows.zig");
const elevate = @import("px/elevate.zig");

const Turn = Grid.Turn;
const turned = Grid.turned;
const tile_px = args_lib.tile_px;
const tiles = args_lib.tiles;
const read = Sheet.read;
const write = Sheet.write;
const save = Sheet.save;
const print_legend = Sheet.print_legend;
const sheet_path = Sheet.sheet_path;
const elevation_path = Sheet.elevation_path;
const normals_path = Sheet.normals_path;
const preview_bg = [4]u8{ 90, 90, 90, 255 };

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
        const shown = if (i == 0 or i == Grid.hole) preview_bg else rgba_of(@intCast(i));
        img.at(x, y).* = shown;
    };
    return img;
}

const grass = 6;

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const io = init.io;
    const argv = try init.minimal.args.toSlice(arena);
    var obuf: [64 * 1024]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(io, &obuf);
    const out = &stdout.interface;
    defer out.flush() catch {};
    if (argv.len < 2) return args_lib.usage(out);
    const cmd = argv[1];
    const a = argv[2..];

    var c: Ctx = .{ .io = io, .arena = arena };
    var rest: []const []const u8 = &.{};

    if (std.mem.eql(u8, cmd, "get")) {
        try Sheet.get_command(&c, out, a);
    } else if (std.mem.eql(u8, cmd, "put")) {
        try Sheet.put_command(&c, out, a);
    } else if (std.mem.eql(u8, cmd, "view")) {
        const g = try c.area(a, &rest);
        if (rest.len == 0) return args_lib.usage(out);
        const scale = if (rest.len > 1) try cli.number(usize, rest[1]) else 4;
        const repeat = if (rest.len > 2) try cli.number(usize, rest[2]) else 1;
        const p = try preview(arena, g, scale, repeat);
        try image_file.write_png(io, arena, rest[0], p);
        try out.print("wrote {s} {d}x{d}\n", .{ rest[0], p.w, p.h });
    } else if (std.mem.eql(u8, cmd, "lint")) {
        try shadows.lint_command(&c, out, a);
    } else if (std.mem.eql(u8, cmd, "unshadow")) {
        try shadows.unshadow_command(&c, out, a);
    } else if (std.mem.eql(u8, cmd, "turn")) {
        if (a.len != 2) return args_lib.usage(out);
        const t = std.meta.stringToEnum(Turn, a[1]) orelse return args_lib.usage(out);
        try Grid.print(out, try turned(arena, try c.grid_file(a[0]), t));
    } else if (std.mem.eql(u8, cmd, "shape")) {
        try shape.command(&c, out, a);
    } else if (std.mem.eql(u8, cmd, "synth")) {
        try synth.command(&c, out, a);
    } else if (std.mem.eql(u8, cmd, "film")) {
        const g = try c.area(a, &rest);
        if (rest.len < 3) return args_lib.usage(out);
        const ground = try read(arena, try c.sheet(), tiles(1, 0, 1, 1));
        const scale = if (rest.len > 3) try cli.number(usize, rest[3]) else 6;
        const film_w = try cli.number(usize, rest[0]);
        const film_h = try cli.number(usize, rest[1]);
        const p = try film.film(arena, g, film_w, film_h, ground.px, scale);
        try image_file.write_png(io, arena, rest[2], p);
        try out.print("wrote {s} {d}x{d}\n", .{ rest[2], p.w, p.h });
    } else if (std.mem.eql(u8, cmd, "grade")) {
        const g = try c.area(a, &rest);
        if (rest.len < 2) return args_lib.usage(out);
        const ground: u8 = if (rest.len > 2) try cli.number(u8, rest[2]) else grass;
        const min: u8 = if (rest.len > 3) try cli.number(u8, rest[3]) else 0;
        const cw = try cli.number(usize, rest[0]);
        const ch = try cli.number(usize, rest[1]);
        const mode = if (rest.len > 4)
            std.meta.stringToEnum(film.Mode, rest[4]) orelse return args_lib.usage(out)
        else
            .anim;
        const lowest = try film.report(arena, out, g, cw, ch, ground, mode);
        if (lowest < min) {
            out.flush() catch {};
            std.process.exit(1);
        }
    } else if (std.mem.eql(u8, cmd, "pair")) {
        if (a.len != 1) return args_lib.usage(out);
        try pairs.runPair(io, arena, out, a[0]);
    } else if (std.mem.eql(u8, cmd, "diff")) {
        if (!try pairs.runDiff(io, arena, out, a)) {
            out.flush() catch {};
            std.process.exit(1);
        }
    } else if (std.mem.eql(u8, cmd, "compose")) {
        try compose.command(&c, out, a);
    } else if (std.mem.eql(u8, cmd, "smear")) {
        if (a.len < 8) return args_lib.usage(out);
        var f: [10]f32 = undefined;
        for (a[0..@min(a.len, 10)], 0..) |s, i| {
            f[i] = std.fmt.parseFloat(f32, s) catch return args_lib.usage(out);
        }
        var bands: std.ArrayList(u8) = .empty;
        for (if (a.len > 10) a[10] else "Wyb") |ch| {
            try bands.append(arena, Grid.glyph_index(ch) orelse return args_lib.usage(out));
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
        try Grid.print(out, g);
    } else if (std.mem.eql(u8, cmd, "blade")) {
        try blade.blade_command(&c, out, a);
    } else if (std.mem.eql(u8, cmd, "pose")) {
        try pose.command(&c, out, a);
    } else if (std.mem.eql(u8, cmd, "rot")) {
        if (a.len != 2 and a.len != 4) return args_lib.usage(out);
        const g = try c.grid_file(a[0]);
        const deg = std.fmt.parseFloat(f32, a[1]) catch return args_lib.usage(out);
        const fw: f32 = @floatFromInt(g.w);
        const fh: f32 = @floatFromInt(g.h);
        const pivot = a.len == 4;
        const pvx = if (pivot)
            std.fmt.parseFloat(f32, a[2]) catch return args_lib.usage(out)
        else
            fw / 2;
        const pvy = if (pivot)
            std.fmt.parseFloat(f32, a[3]) catch return args_lib.usage(out)
        else
            fh / 2;
        const r = try draw.rotate(arena, g, deg, pvx, pvy);
        try Grid.print(out, r);
    } else if (std.mem.eql(u8, cmd, "grow")) {
        try Sheet.grow_command(&c, out, a);
    } else if (std.mem.eql(u8, cmd, "font")) {
        if (a.len < 2) return args_lib.usage(out);
        const fnt = try c.font_file(a[0]);
        const style = std.meta.stringToEnum(font.Style, a[1]) orelse return args_lib.usage(out);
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
        try Grid.print(out, g);
        return;
    } else if (std.mem.eql(u8, cmd, "beam")) {
        if (a.len != 0) return args_lib.usage(out);
        try beam_cells(try c.sheet());
        try save(io, arena, try c.sheet());
        try out.print("beam chunks at tile {d},{d}\n", .{ chunk.tx, chunk.ty });
    } else if (std.mem.eql(u8, cmd, "free")) {
        try Sheet.free_command(&c, out, a);
    } else if (std.mem.eql(u8, cmd, "flatnormals")) {
        try Sheet.flatnormals_command(&c, out, a);
    } else if (std.mem.eql(u8, cmd, "shots")) {
        try shot.shots_command(&c, out, a);
    } else if (std.mem.eql(u8, cmd, "raster")) {
        try shot.raster_command(&c, out, a);
    } else if (std.mem.eql(u8, cmd, "bladespec")) {
        try blade.spec_command(&c, out, a);
    } else if (std.mem.eql(u8, cmd, "rakespec")) {
        try rake.command(&c, out, a);
    } else if (std.mem.eql(u8, cmd, "rasterize")) {
        try shot.rasterize_command(&c, out, a);
    } else if (std.mem.eql(u8, cmd, "outline")) {
        if (a.len < 1) return args_lib.usage(out);
        const g = try c.grid_file(a[0]);
        const selective = a.len > 1 and std.mem.eql(u8, a[1], "selective");
        const r = try draw.outline(arena, g, selective);
        try Grid.print(out, r);
    } else if (std.mem.eql(u8, cmd, "elevate")) {
        try elevate.command(&c, out, a);
    } else return args_lib.usage(out);
}

fn beam_cells(img: png.Rgba) !void {
    const w = chunk.rises * tile_px;
    const h = chunk.colors.len * 2 * tile_px;
    const x0 = chunk.tx * tile_px;
    const y0 = chunk.ty * tile_px;
    if (x0 + w > img.w or y0 + h > img.h) return error.OutsideSheet;
    for (0..h) |y| for (0..w) |x| {
        img.at(x0 + x, y0 + y).* = palette_rgba.rgba_of(0);
    };
    for (chunk.colors, 0..) |c, row| for (0..2) |steep| for (0..chunk.rises) |r| {
        const cx = x0 + r * tile_px;
        const cy = y0 + (2 * row + steep) * tile_px;
        for (0..chunk.len) |k| {
            const o = chunk.offset(@intCast(k), @intCast(r));
            const x, const y = if (steep == 1) .{ o, k } else .{ k, o };
            img.at(cx + x, cy + y).* = palette_rgba.rgba_of(c);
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
                try std.testing.expectEqual(palette_rgba.rgba_of(c), p);
            }
            try std.testing.expectEqual(@as(usize, 1), on);
        }
    };
}

test {
    _ = draw;
    _ = film;
    _ = font;
    _ = grade;
    _ = raster;
    _ = pairs;
    _ = cli;
    _ = image_file;
    _ = Grid;
    _ = palette_rgba;
    _ = Ctx;
    _ = Sheet;
    _ = args_lib;
    _ = shot;
    _ = rake;
    _ = blade;
    _ = overlay;
    _ = pose;
    _ = compose;
    _ = shape;
    _ = synth;
    _ = shadows;
    _ = elevate;
}

test "preview scales and repeats" {
    const gpa = std.testing.allocator;
    var px = [_]u8{ 0, 15 };
    const p = try preview(gpa, .{ .w = 2, .h = 1, .px = &px }, 2, 2);
    defer gpa.free(p.px);
    try std.testing.expectEqual(@as(u32, 8), p.w);
    try std.testing.expectEqual(preview_bg, p.at(1, 0).*);
    try std.testing.expectEqual(palette_rgba.rgba_of(15), p.at(2, 3).*);
    try std.testing.expectEqual(preview_bg, p.at(4, 0).*);
}
