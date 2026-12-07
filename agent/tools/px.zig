//! px: the pixel art tool, one command table over the sheet and the art helpers

const std = @import("std");
const Ctx = @import("px/Ctx.zig");
const Sheet = @import("px/Sheet.zig");
const shot = @import("px/shot.zig");
const rake = @import("px/rake.zig");
const blade = @import("px/blade.zig");
const bladepack = @import("px/bladepack.zig");
const pose = @import("px/pose.zig");
const compose = @import("px/compose.zig");
const page = @import("px/page.zig");
const shape = @import("px/shape.zig");
const synth = @import("px/synth.zig");
const shadows = @import("px/shadows.zig");
const elevate = @import("px/elevate.zig");
const beam = @import("px/beam.zig");
const view = @import("px/view.zig");
const structure = @import("px/structure.zig");
const film = @import("px/film.zig");
const grade = @import("px/grade.zig");
const pair = @import("px/pair.zig");
const churn = @import("px/churn.zig");
const smear = @import("px/smear.zig");
const grid_ops = @import("px/grid_ops.zig");
const font = @import("px/font.zig");
const cards = @import("px/cards.zig");
const tree_buds = @import("px/tree_buds.zig");
const tree_bake = @import("px/tree_bake.zig");
const spots = @import("px/spots.zig");
const kinks = @import("px/kinks.zig");

const Command = struct {
    name: []const u8,
    args: []const u8,
    help: []const u8,
    run: *const fn (*Ctx, *std.Io.Writer, []const []const u8) anyerror!void,
};

const commands = [_]Command{
    .{
        .name = "cards",
        .args = "[atlas.png] [preview.png]",
        .help =
        \\draw the card binder's art (folio, 21 card faces, halves, thumbs, edges, the back, the
        \\hud minis) and set it into the menu atlas under the skill tree, rows 81 on
        ,
        .run = cards.command,
    },
    .{
        .name = "tree",
        .args = "<tree.tri> [atlas.png]",
        .help =
        \\render the skill tree (tree_menu.py) over its sky into the menu atlas rows 0..720
        ,
        .run = tree_bake.command,
    },
    .{
        .name = "treebuds",
        .args = "<buds.tri> [atlas.png]",
        .help =
        \\render the skill tree's buds, flowers and bursts (tree_buds.py) into the menu atlas
        ,
        .run = tree_buds.command,
    },
    .{
        .name = "get",
        .args = "<tx> <ty> <w> <h>",
        .help = "print tiles as a glyph grid (legend in the header)",
        .run = Sheet.get_command,
    },
    .{
        .name = "put",
        .args = "<tx> <ty> <grid>",
        .help = "write a grid into the sheet at a tile corner",
        .run = Sheet.put_command,
    },
    .{
        .name = "view",
        .args = "<area> <out.png> [scale] [repeat]",
        .help = "preview: scaled (4), repeated n x n (1)",
        .run = view.command,
    },
    .{
        .name = "structure",
        .args = "<png> <x y w h> <background colors> [wood c..] [leaf c..] [edge c..]",
        .help = "islands in a final image region; with wood colors: holes, poles, blunt tips",
        .run = structure.command,
    },
    .{
        .name = "lint",
        .args = "<area> [cell_w cell_h]",
        .help =
        \\orphan pixels, color use, baked ground shadows (in sprites of cell_w x cell_h tiles,
        \\default 1x2)
        ,
        .run = shadows.lint_command,
    },
    .{
        .name = "unshadow",
        .args = "<tx> <ty> <w> <h> <cell_w> <cell_h>",
        .help = "clear the baked ground shadows of those sprites",
        .run = shadows.unshadow_command,
    },
    .{
        .name = "turn",
        .args = "<grid> <r90|r180|r270|flip>",
        .help = "print the grid turned clockwise or mirrored",
        .run = grid_ops.turn_command,
    },
    .{
        .name = "shape",
        .args = "<spec>",
        .help =
        \\print art drawn from a shape spec: faces shaded from their material's ramp by their
        \\normal against the upper left light, patterns, ink outline, darker seams where
        \\materials meet
        ,
        .run = shape.command,
    },
    .{
        .name = "synth",
        .args = "<grid> <seed> <src tx ty w h>...",
        .help =
        \\print the grid with every `?` filled in the style of the source tiles: neighborhood
        \\matching (outlines and clear pixels steer it), wraps, so full tiles tile
        ,
        .run = synth.command,
    },
    .{
        .name = "film",
        .args = "<area> <cell_w> <cell_h> <out.png> [scale]",
        .help =
        \\strips (rows of cells, px sizes): frames big, onion skin, then 2x and 1x on grass as
        \\they play
        ,
        .run = film.command,
    },
    .{
        .name = "grade",
        .args = "<area> <cell_w> <cell_h> [ground] [min] [anim|props|fx]",
        .help =
        \\numbers, issues and a score per strip (agent/tools/grade.zig, limits from the user's
        \\art); exit 1 if a strip scores below min (default 0); props: cells are separate
        \\things, no motion checks; fx: effects, no outline or contrast rules
        ,
        .run = grade.command,
    },
    .{
        .name = "pair",
        .args = "<list>",
        .help =
        \\judge pictures from png strips (any png): per line `<out.png> <left|right|none>
        \\<cw>x<ch>:<l.png>[+<r.png>] ...`: one picture of every tab, both sides, key frames at
        \\2x or more, base gold, a diff row (agent/tools/pair.zig, crew judge)
        ,
        .run = pair.pair_command,
    },
    .{
        .name = "spots",
        .args = "<complaints.txt> <before dir> <after dir> <out dir>",
        .help =
        \\crop every spot the user named (agent/complaints/<asset>.txt) of strips before | after
        \\at 6x into out dir, one png per spot; prints the user's words and date
        ,
        .run = spots.command,
    },
    .{
        .name = "kinks",
        .args = "<strip.png> <cw>x<ch> [max specks]",
        .help =
        \\per frame: notches (1 px nubs and pits of the silhouette), steps (an edge out one px and
        \\straight back), specks (single ink px inside a body: noise); exit 1 over max specks (0)
        ,
        .run = kinks.command,
    },
    .{
        .name = "diff",
        .args = "<base.png> <cand.png> <cw>x<ch> [x,y,w,h ...]",
        .help =
        \\changed px per frame against the approved base; exit 1 when any lies outside the named
        \\rects (cell px)
        ,
        .run = pair.diff_command,
    },
    .{
        .name = "churn",
        .args = "<strip --cell WxH | frame.png... | sheet --rect x,y,w,h --frames N | --refs>",
        .help =
        \\changed px per frame step of a cycle (closed; colour or cover differs), min, median, max;
        \\pass or over (exit 1) against the median of the reference cycles in kb/churn-refs.txt;
        \\--rect cuts the first N blobs of a sheet region (png or gif) as aligned frames, --blobs
        \\lists them, --refs re-measures the manifest (agent/tools/churn.zig)
        ,
        .run = churn.command,
    },
    .{
        .name = "compose",
        .args = "<spec>",
        .help =
        \\print frames composed from layers, side by side, to preview sprites as the game stacks
        \\them (body, blade, effects); spec lines: `size W H`, `frame`, then layers in draw
        \\order: `sheet <tx> <ty> <w> <h> <dx> <dy> [flip]` or `grid <file> <dx> <dy> [flip]`
        ,
        .run = compose.command,
    },
    .{
        .name = "page",
        .args = "<grid dir> <out dir> [name ...]",
        .help =
        \\build the review strips s_<name>.txt of the forms kits (ram hover rail saber cannon punch
        \\mist shadow latch heal) and the cyborg levels (cannon_1..5, punch_1..5,
        \\saber_<level>_<chop|thrust>) from the rendered frames r_<name>.txt of the blender kits
        \\(frames placed on grass with a target dummy and 2d overlays); `px view` makes the png
        ,
        .run = page.command,
    },
    .{
        .name = "smear",
        .args = "<w> <h> <cx> <cy> <radius> <from> <to> <thick> [peak] [lead] [bands]",
        .help =
        \\print a slash smear: a crescent on the blade tip's path from `from` to `to` degrees
        \\(clockwise from the right), widest at `peak` (0..1, 0.7), `lead` of it left at the
        \\blade (0.6), bands of glyphs from the rim inward (`Wyb`)
        ,
        .run = smear.command,
    },
    .{
        .name = "blade",
        .args = "<spec> [level 1-3] [left right up down]",
        .help =
        \\print sword overlay frames side by side (for `put`); spec lines: `size W H`, then per
        \\frame `frame hand <x> <y> ang <deg> [len <px>] [style sword|great|saber|beam1-3] [smear
        \\<cx> <cy> <r> <from> <to> <thick>] [streak <px>]`: a weapon draws in its level's look
        \\(px/blade_looks.zig: blade, its smear along the tip's arc, a stab's band), a beam row by
        \\row (`draw.blade`); a frame without a hand has no blade; `rake <cx> <cy> <r> <from> <to>
        \\<thick> <gap> <stagger> <glyphs> [erode]`: three claw marks (`draw.rake`, the wolf's
        \\claws; erode: the share gone from each mark's tail, for the fading frame); `glint <x>
        \\<y>`: a hit glint (`draw.glint`), after the rakes
        ,
        .run = blade.blade_command,
    },
    .{
        .name = "bladepack",
        .args = "<sheet.png> <pack.png> <pack.bin> <spec>...",
        .help =
        \\the build's blade pack (kb/blade-atlas.txt): every spec of view/art/blade_pack.zig
        \\(names by facings) rendered in the blade cell, each frame's inked tiles as one box,
        \\shelf packed under the sheet; writes the pack png and the frame table blob
        ,
        .run = bladepack.command,
    },
    .{
        .name = "rakespec",
        .args = "<file.tri> <shot> <len> <radius> [toward|along <deg>] <paw>...",
        .help =
        \\print a claws spec (see `blade`) from a shot's paw and shoulder marks (`paw`,
        \\`paw_l`: `shoulder`, `shoulder_l`): per paw three marks `len` px long, the head at the
        \\claw tips on body frame 1, the arc turning about the shoulder as the paw goes on to
        \\frame 2, flattened to `radius`; a glint at contact; toward: a lunge, from the claw
        \\tips toward <deg> (the target; for a paw left of the middle, mirrored for one right of
        \\it), bowed toward the middle; along: straight, ending at the claw tips
        ,
        .run = rake.command,
    },
    .{
        .name = "pose",
        .args = "<bvh> info | <bvh> strokes [min] | <bvh> <down|up|right|left> <from> <to> " ++
            "<count> [inplace] | <bvh> <facing> keys <f1,f2,..> [inplace]",
        .help =
        \\mocap pose guides (`bvh.zig`): `count` frames from `from` to `to` (or the listed key
        \\frames, ascending) as 48x48 stick figures (left limbs blue, right red, spine green,
        \\right hand snow), feet at 24,40 like the sword overlays, scaled to the player; facing:
        \\the hips' mean over the frames; inplace: the hips stay on the feet spot (cycles); `#
        \\frame hand .. ang ..` lines above the grid are blade spec lines (right hand, forearm
        \\angle); strokes: the right hand's speed peaks over `min` body heights per second
        \\(0.8), their frames and travel
        ,
        .run = pose.command,
    },
    .{
        .name = "rot",
        .args = "<grid> <deg> [px py]",
        .help = "rotsprite turn clockwise around a pivot (center)",
        .run = grid_ops.rot_command,
    },
    .{
        .name = "outline",
        .args = "<grid> [selective]",
        .help = "1 px outline on the clear pixels around the art",
        .run = grid_ops.outline_command,
    },
    .{
        .name = "grow",
        .args = "<tiles high>",
        .help =
        \\pad the sheet, its normals and elevation with clear rows to that height (they must
        \\stay one size)
        ,
        .run = Sheet.grow_command,
    },
    .{
        .name = "font",
        .args = "<font.txt> <style> [redrawn.txt]",
        .help =
        \\print a letter grid font as cells, one per glyph in file order (agent/tools/font.zig:
        \\plain bold gild cursive dark); redrawn: glyphs that replace the style's computed shape
        \\(hand fixed bold)
        ,
        .run = font.command,
    },
    .{
        .name = "free",
        .args = "<w> <h>",
        .help = "tile corners where a w x h tile rect is all clear (row by row, the first 20)",
        .run = Sheet.free_command,
    },
    .{
        .name = "beam",
        .args = "",
        .help =
        \\write the beam's 1 px chunk cells (src/game/art/chunk.zig: per color a flat and a steep
        \\row of rises 0..16)
        ,
        .run = beam.command,
    },
    .{
        .name = "flatnormals",
        .args = "<tx> <ty> <w> <h>",
        .help =
        \\flat normals, height 0 (no shadow), under drawn pixels (assets/normals.png):
        \\particles, tiny art
        ,
        .run = Sheet.flatnormals_command,
    },
    .{
        .name = "shots",
        .args = "<out.png> <x> <y> <size|WxH> <zoom> <in.ppm>...",
        .help =
        \\a review strip from game shots (ctl shot): a size x size (or W x H) crop at x, y of
        \\each frame, side by side, zoomed (nearest; review pages want 1)
        ,
        .run = shot.shots_command,
    },
    .{
        .name = "bladespec",
        .args = "<file.tri> <shot> <sword|great|saber>",
        .help =
        \\print a blade spec (see `blade`) from a shot's hand marks: five phases on body frames
        \\0 1 1 2 3, the contact halfway to the follow through, a smear on the slash when the
        \\blade turns 40 degrees or more; a stab (less turn, the hand driving 3 px or more
        \\along the blade): a streak on the extension, the hold at its angle, kept in the
        \\overlay (the hand slides along the grip, then the blade shortens)
        ,
        .run = blade.spec_command,
    },
    .{
        .name = "rasterize",
        .args = "<file.tri> <spec>",
        .help =
        \\render and put many shots: spec lines `<shot> <tx> <ty> [shift <px> <px>] [raster
        \\options]`; patch <file> lays a recorded hand fix over the render (px patch)
        ,
        .run = shot.rasterize_command,
    },
    .{
        .name = "patch",
        .args = "<file.tri> <spec> <dir>",
        .help =
        \\record the hand fixes on the sheet: per spec line the px that differ from its render
        \\(no patch) into <dir>/<shot>_<x>_<y>.txt, ? keeps the render; run it with the export
        \\the sheet came from (a re-export's flipped ties would be recorded as fixes)
        ,
        .run = shot.patch_command,
    },
    .{
        .name = "raster",
        .args = "<file.tri> <shot> [flash] [nolines] [wide <tiles>] [cell <w> <h>] " ++
            "[paste <mark> <grid> <ax> <ay> [turn <r90|r180|r270|flip>] [frames <i,..>]]...",
        .help =
        \\print a shot's frames side by side, rendered from posed triangles
        \\(agent/blender/export.py, see agent/tools/raster.zig); `# mark` lines give the marks
        \\per frame in sword overlay px (body + 16, 8); paste: a drawn part (a head) over every
        \\frame with the mark (or the listed ones), its px ax,ay on it, turned as px turn does;
        \\up to 8; wide: a cell <tiles> wide, the figure in its middle (a pose past the export's
        \\cell keeps its outline); cell: frames cut to a smaller cell on the same ground point
        \\(a big export), not with wide; [tex <material> <grid>]...: the grid (the user's
        \\pixels) laid over the material in screen space, its colors as steps on the rendered
        \\band (up to 8); [relief]: with rasterize also each px's height and normal into the
        \\elevation and normal maps (a house stamp)
        ,
        .run = shot.raster_command,
    },
    .{
        .name = "elevate",
        .args = "<tx> <ty> <w> <h>",
        .help =
        \\derive the terrain elevation of a plateau stamp into assets/elevation.png
        ,
        .run = elevate.command,
    },
};

fn print_usage(out: *std.Io.Writer, only: ?Command) !void {
    try out.writeAll("pixel art tool for assets/sheet.png: ");
    try out.writeAll("zig build px -- [--sheet <png>] <cmd> ...\n");
    try out.writeAll("--sheet or RPG_SHEET: work on that sheet copy, the real one stays as is.\n");
    try out.writeAll("an <area> is a tile rect `<tx> <ty> <w> <h>` or a grid file.\n");
    for (commands) |cmd| {
        if (only != null and !std.mem.eql(u8, only.?.name, cmd.name)) continue;
        try out.print("\n{s} {s}\n", .{ cmd.name, cmd.args });
        var lines = std.mem.splitScalar(u8, cmd.help, '\n');
        while (lines.next()) |line| try out.print("    {s}\n", .{line});
    }
}

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(arena);
    var out_buf: [64 * 1024]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &out_buf);
    const out = &stdout.interface;
    defer out.flush() catch {};
    if (argv.len < 2) {
        try print_usage(out, null);
        return error.Usage;
    }
    const chosen = try Ctx.split_sheet(argv, init.environ_map.get("RPG_SHEET"));
    var ctx: Ctx = .{ .io = init.io, .arena = arena };
    if (chosen.sheet_path) |path| ctx.sheet_path = path;
    if (chosen.rest.len == 0) {
        try print_usage(out, null);
        return error.Usage;
    }
    for (commands) |cmd| {
        if (!std.mem.eql(u8, cmd.name, chosen.rest[0])) continue;
        cmd.run(&ctx, out, chosen.rest[1..]) catch |err| {
            if (err == error.Usage) try print_usage(out, cmd);
            return err;
        };
        return;
    }
    try print_usage(out, null);
    return error.Usage;
}

test {
    _ = main;
    _ = @import("film.zig");
    _ = @import("font.zig");
    _ = @import("grade.zig");
    _ = @import("raster.zig");
    _ = @import("pair.zig");
    _ = @import("churn.zig");
    _ = @import("gif.zig");
    _ = @import("cli.zig");
    _ = @import("image_file.zig");
    _ = @import("Grid.zig");
    _ = @import("draw.zig");
    _ = @import("palette_rgba.zig");
    _ = Ctx;
    _ = Sheet;
    _ = @import("px/args.zig");
    _ = shot;
    _ = @import("px/patch.zig");
    _ = spots;
    _ = kinks;
    _ = tree_bake;
    _ = rake;
    _ = blade;
    _ = @import("px/blade_looks.zig");
    _ = @import("px/blade_hits.zig");
    _ = @import("px/overlay.zig");
    _ = pose;
    _ = compose;
    _ = shape;
    _ = synth;
    _ = shadows;
    _ = elevate;
    _ = beam;
    _ = view;
    _ = structure;
    _ = @import("px/page/saber.zig");
    _ = @import("px/page/slash.zig");
    _ = @import("px/page/top_shot.zig");
    _ = @import("px/page/vampire_night.zig");
    _ = film;
    _ = grade;
    _ = pair;
    _ = churn;
    _ = smear;
    _ = grid_ops;
    _ = font;
}
