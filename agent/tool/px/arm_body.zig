//! px bodies: an arm's poses in three facings laid into assets/cyborg/<arm>.png, as the game reads

const std = @import("std");
const art = @import("art");
const png = @import("png");
const image = @import("image");
const palette = @import("palette");
const cyborg_drawn = @import("cyborg_drawn");
const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const Env = @import("form/Env.zig");
const FormRig = @import("form/Rig.zig");
const kitframe = @import("kitframe.zig");
const tumble = @import("tumble.zig");

const arm_band = cyborg_drawn.arm_band;
const cell_px = arm_band.cell * art.Grid.tile_px;
const spec = Env.cyborg_spec;
/// the body's levels (blender cyborg/rig.py CYBORG_LEVEL); 2 and 3 beside the first one's png
const levels = 3;
const levels_dir = "agent/workfiles/art/cyborg/levels";

comptime {
    std.debug.assert(spec.frame_w == cell_px);
}

/// a picture of him: the level worn; `burning`: only what shines by itself
const Look = struct {
    level: u8,
    burning: bool = false,

    // the colors of a pasted head that burn: at level 3 the lens is lit
    fn head(look: Look) []const u8 {
        return if (look.level == levels) "s" else ".";
    }
};

fn command(ctx: *Ctx, out: *std.Io.Writer, args: []const []const u8) !void {
    if (args.len == 0 or args.len > 3) return error.Usage;
    const name = args[0];
    var render = false;
    var level: u8 = 1;
    for (args[1..]) |word| {
        if (std.mem.eql(u8, word, "render")) render = true else {
            level = try art.cli.number(u8, word);
            if (level < 1 or level > levels) return error.Usage;
        }
    }
    const band = arm_band.named(name) orelse return error.UnknownArm;
    const names = @typeInfo(cyborg_drawn.bodies).@"struct".decl_names;
    const groups, const poses = inline for (names) |own| {
        const file = @field(cyborg_drawn.bodies, own);
        if (std.mem.eql(u8, own, name)) break .{ file.groups, file.poses };
    } else return error.UnknownArm;
    if (poses.len == 0) return error.NoPoses;
    if (!band.fits(poses)) return error.PosesPastTheBand;
    if (render) try render_poses(ctx, out, groups, poses, level);

    var hands: std.Io.Writer.Allocating = .init(ctx.arena);
    try hands.writer.print("//! the {s}'s hands in its bodies' cells: written by zig " ++
        "build px -- bodies {s}\n\nconst Hands = @import(\"../Hands.zig\");\n\n" ++
        "pub const hands: Hands = .{{\n", .{ name, name });
    const marks = [_][2][]const u8{
        .{ "fist", "fist" },
        .{ "wrist", "hand" },
        .{ "other", "hand_l" },
        .{ "shoulder", "paul" },
    };
    // only a body without its arm is asked where the drawn one hangs
    const bare = std.mem.startsWith(u8, poses[0].name, "bare_");
    for (marks[0..if (bare) marks.len else marks.len - 1]) |mark| {
        try hands.writer.print("    .{s} = .{{\n", .{mark[0]});
        for (std.enums.values(arm_band.Facing)) |facing| {
            try hands_row(ctx, &hands.writer, band, poses, facing, mark[1], level);
        }
        try hands.writer.writeAll("    },\n");
    }
    try necks(ctx, &hands.writer, band, poses, level);
    try hands.writer.writeAll("};\n");
    const path = if (level == 1)
        try std.fmt.allocPrint(ctx.arena, "assets/cyborg/{s}.png", .{name})
    else
        try std.fmt.allocPrint(ctx.arena, levels_dir ++ "/{s}_{d}.png", .{ name, level });
    try std.Io.Dir.cwd().createDirPath(ctx.io, std.fs.path.dirname(path).?);
    try lay(ctx, band, poses, .{ .level = level }, path);
    if (level > 1) {
        const burning = levels_dir ++ "/{s}_{d}_burning.png";
        const beside = try std.fmt.allocPrint(ctx.arena, burning, .{ name, level });
        try lay(ctx, band, poses, .{ .level = level, .burning = true }, beside);
    }
    const table = try std.fmt.allocPrint(
        ctx.arena,
        "src/game/art/form/cyborg/hands/{s}.zig",
        .{name},
    );
    // the levels stand on the same bones: one table for all of them
    if (level > 1) {
        const first = try std.Io.Dir.cwd().readFileAlloc(ctx.io, table, ctx.arena, .unlimited);
        if (!std.mem.eql(u8, first, hands.written())) {
            try out.print("wrote {s}; its hands are not where {s} has them\n", .{ path, table });
            return error.HandsMoved;
        }
        return out.print("wrote {s}, hands as at level 1\n", .{path});
    }
    try std.Io.Dir.cwd().writeFile(ctx.io, .{ .sub_path = table, .data = hands.written() });
    try out.print("wrote {s} and {s}\n", .{ path, table });
}

// the poses' cells of a look as a png on the band's own
fn lay(
    ctx: *Ctx,
    band: arm_band.Band,
    poses: []const arm_band.Pose,
    look: Look,
    path: []const u8,
) !void {
    const img: png.Rgba = .{
        .w = @intCast(band.w() * art.Grid.tile_px),
        .h = @as(u32, band.h()) * art.Grid.tile_px,
        .px = try ctx.arena.alloc(u8, band.w() * art.Grid.tile_px * 4 *
            @as(usize, band.h()) * art.Grid.tile_px),
    };
    @memset(img.px, 0);
    for (std.enums.values(arm_band.Facing)) |facing| for (poses, 0..) |pose, index| {
        const rig = try rig_of(ctx, pose.name, facing, look);
        const first = band.spot_of(poses, index);
        for (pose.frames, first..) |frame, spot| {
            if (frame >= rig.frames.len) return error.NoSuchFrame;
            const at = band.at(facing, spot);
            for (rig.frames[frame], 0..) |row, y| for (row, 0..) |ink, x| {
                if (ink == 0 or ink == art.Grid.hole) continue;
                // a foot nearer the viewer than the cell reaches keeps its outline; to the right
                // the cell stays as in the strips the user picked
                const cut = facing != .right and y + 1 == cell_px;
                if (cut and look.burning) continue;
                const shown = if (cut) @backingInt(palette.Color.ink) else ink;
                img.at(at[0] * cell_px + x, at[1] * cell_px + y).* = image.palette.rgba_of(shown);
            };
        }
    };
    try image.file.write_png(ctx.io, ctx.arena, path, img);
}

fn file_name(ctx: *Ctx, pose: []const u8, facing: arm_band.Facing, look: Look) ![]const u8 {
    const own = if (look.level == 1) "cy" else try std.fmt.allocPrint(ctx.arena, "cy{d}{s}", .{
        look.level,
        if (look.burning) "_burning" else "",
    });
    return switch (facing) {
        .right => std.fmt.allocPrint(ctx.arena, "{s}_{s}", .{ own, pose }),
        .down, .up => std.fmt.allocPrint(ctx.arena, "{s}_{s}.{t}", .{ own, pose, facing }),
    };
}

fn rig_of(ctx: *Ctx, pose: []const u8, facing: arm_band.Facing, look: Look) !FormRig {
    const one = std.mem.cutPrefix(u8, pose, tumble.prefix) orelse
        return drawn(ctx, pose, facing, look);
    const other: ?arm_band.Facing = switch (facing) {
        .right => null,
        .down => .up,
        .up => .down,
    };
    var sides: [2]tumble.Sides = undefined;
    for (&sides, [_]Look{ look, .{ .level = 1 } }) |*of, own| of.* = .{
        .front = try drawn(ctx, one, facing, own),
        .back = if (other) |side| try drawn(ctx, one, side, own) else null,
    };
    return tumble.turned(ctx.arena, sides[0], sides[1]);
}

fn drawn(ctx: *Ctx, pose: []const u8, facing: arm_band.Facing, look: Look) !FormRig {
    const name = try file_name(ctx, pose, facing, look);
    const path = try std.fmt.allocPrint(ctx.arena, "{s}/r_{s}.txt", .{ kitframe.out_dir, name });
    const text = std.Io.Dir.cwd().readFileAlloc(ctx.io, path, ctx.arena, .unlimited) catch |err| {
        std.log.err("{s}: {t} (px bodies <arm> render)", .{ path, err });
        return err;
    };
    return .load(ctx.arena, text, spec);
}

// a mark's points in a facing's row of cells, the cells no pose fills 0, 0
fn hands_row(
    ctx: *Ctx,
    out: *std.Io.Writer,
    band: arm_band.Band,
    poses: []const arm_band.Pose,
    facing: arm_band.Facing,
    mark: []const u8,
    level: u8,
) !void {
    try out.writeAll("        &.{\n");
    var spot: usize = 0;
    for (poses, 0..) |pose, index| {
        while (spot < band.spot_of(poses, index)) : (spot += 1) {
            try out.writeAll("            .{ 0, 0 },\n");
        }
        const rig = try rig_of(ctx, pose.name, facing, .{ .level = level });
        for (pose.frames) |frame| {
            // as the strips round it: half up on the canvas
            const at = rig.mark(mark, frame, 0, 0);
            const x: i8 = @intFromFloat(@floor(at.x + 0.5));
            const y: i8 = @intFromFloat(@floor(at.y + 0.5));
            try out.print("            .{{ {d}, {d} }},\n", .{ x, y });
            spot += 1;
        }
    }
    try out.writeAll("        },\n");
}

// where the neck sits a facing, and how far he leans: from the front and behind that is not seen,
// it is the lean of the same frame seen from the side
fn necks(
    ctx: *Ctx,
    out: *std.Io.Writer,
    band: arm_band.Band,
    poses: []const arm_band.Pose,
    level: u8,
) !void {
    try out.writeAll("    .neck = .{\n");
    for (std.enums.values(arm_band.Facing)) |facing| {
        try hands_row(ctx, out, band, poses, facing, "neck", level);
    }
    try out.writeAll("    },\n    .lean = &.{\n");
    var spot: usize = 0;
    for (poses, 0..) |pose, index| {
        while (spot < band.spot_of(poses, index)) : (spot += 1) {
            try out.writeAll("        0,\n");
        }
        const rig = try rig_of(ctx, pose.name, .right, .{ .level = level });
        for (pose.frames) |frame| {
            const lean = @mod(rig.mark("neck", frame, 0, 0).angle + 90 + 180, 360) - 180;
            try out.print("        {d},\n", .{@as(i16, @intFromFloat(@round(lean)))});
            spot += 1;
        }
    }
    try out.writeAll("    },\n");
}

fn render_poses(
    ctx: *Ctx,
    out: *std.Io.Writer,
    groups: []const []const u8,
    poses: []const arm_band.Pose,
    level: u8,
) !void {
    const arena = ctx.arena;
    const cwd = std.Io.Dir.cwd();
    try cwd.createDirPath(ctx.io, kitframe.out_dir);
    var env = try ctx.environ.clone(arena);
    try env.put("ARSENAL_FACINGS", "all");
    try env.put("CYBORG_LEVEL", try std.fmt.allocPrint(arena, "{d}", .{level}));
    for (groups) |group| {
        const tri = try std.fmt.allocPrint(arena, "{s}/bodies_{s}_{d}.tri", .{
            kitframe.out_dir, group, level,
        });
        const script = try std.fmt.allocPrint(arena, "cyborg/arsenal/{s}.py", .{group});
        defer cwd.deleteFile(ctx.io, tri) catch {};
        try kitframe.export_shots(ctx, &env, script, tri);
        const text = try cwd.readFileAlloc(ctx.io, tri, arena, .unlimited);
        for (poses) |pose| {
            const own = std.mem.cutPrefix(u8, pose.name, tumble.prefix) orelse pose.name;
            const line = try std.fmt.allocPrint(arena, "frame {s} ", .{own});
            if (std.mem.indexOf(u8, text, line) == null) continue;
            for (std.enums.values(arm_band.Facing)) |facing| {
                const shot = switch (facing) {
                    .right => own,
                    .down, .up => try std.fmt.allocPrint(arena, "{s}.{t}", .{ own, facing }),
                };
                // seen from the side one on his back looks up; else his face is as when he stands
                const lies = facing == .right and std.mem.endsWith(u8, pose.name, "_lies");
                const head = try std.fmt.allocPrint(
                    arena,
                    "{s} paste neck agent/workfiles/art/cyborg/head_{t}{s}{s}",
                    .{
                        kitframe.cyborg_wide,
                        facing,
                        if (level == levels) "_3" else "",
                        if (lies) "_lies.txt 11 6" else ".txt 8 11",
                    },
                );
                // the machine arm alone has none
                const alone = std.mem.startsWith(u8, own, "arm_");
                const options = if (alone) kitframe.cyborg_wide else head;
                try kitframe.raster(ctx, out, tri, .{
                    .shot = shot,
                    .file = try file_name(ctx, own, facing, .{ .level = level }),
                    .options = options,
                });
                if (level == 1) continue;
                const burning: Look = .{ .level = level, .burning = true };
                try kitframe.raster(ctx, out, tri, .{
                    .shot = shot,
                    .file = try file_name(ctx, own, facing, burning),
                    .options = try std.fmt.allocPrint(
                        arena,
                        "{s} burning {s}",
                        .{ options, burning.head() },
                    ),
                });
            }
        }
    }
}

pub const commands = [_]PxCommand{
    .{
        .name = "bodies",
        .args = "<arm> [render] [level]",
        .help =
        \\an arm of the cyborg, or his change: the poses its art file lists
        \\(src/game/art/form/cyborg/<arm>.zig) laid into assets/cyborg/<arm>.png in three
        \\facings, its hands into art/form/cyborg/hands;
        \\render: the poses rendered first by blender, after a change of the poses (one at a time:
        \\agent/scratch/cyborg4/make.sh <arm> bodies)
        \\level: 2 or 3, into agent/workfiles/art/cyborg/levels/<arm>_<level>.png,
        \\<arm>_<level>_burning.png beside it: only what shines by itself
        ,
        .run = command,
    },
};
