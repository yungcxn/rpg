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

comptime {
    std.debug.assert(spec.frame_w == cell_px);
}

fn command(ctx: *Ctx, out: *std.Io.Writer, args: []const []const u8) !void {
    if (args.len == 0 or args.len > 2) return error.Usage;
    const name = args[0];
    const render = args.len == 2;
    if (render and !std.mem.eql(u8, args[1], "render")) return error.Usage;
    const band = arm_band.named(name) orelse return error.UnknownArm;
    const names = @typeInfo(cyborg_drawn.bodies).@"struct".decl_names;
    const groups, const poses = inline for (names) |own| {
        const file = @field(cyborg_drawn.bodies, own);
        if (std.mem.eql(u8, own, name)) break .{ file.groups, file.poses };
    } else return error.UnknownArm;
    if (poses.len == 0) return error.NoPoses;
    if (!band.fits(poses)) return error.PosesPastTheBand;
    if (render) try render_poses(ctx, out, groups, poses);

    const img: png.Rgba = .{
        .w = @intCast(band.w() * art.Grid.tile_px),
        .h = @as(u32, band.h()) * art.Grid.tile_px,
        .px = try ctx.arena.alloc(u8, band.w() * art.Grid.tile_px * 4 *
            @as(usize, band.h()) * art.Grid.tile_px),
    };
    @memset(img.px, 0);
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
            try hands_row(ctx, &hands.writer, band, poses, facing, mark[1]);
        }
        try hands.writer.writeAll("    },\n");
    }
    try necks(ctx, &hands.writer, band, poses);
    try hands.writer.writeAll("};\n");
    for (std.enums.values(arm_band.Facing)) |facing| for (poses, 0..) |pose, index| {
        const rig = try rig_of(ctx, pose.name, facing);
        const first = band.spot_of(poses, index);
        for (pose.frames, first..) |frame, spot| {
            if (frame >= rig.frames.len) return error.NoSuchFrame;
            const at = band.at(facing, spot);
            for (rig.frames[frame], 0..) |row, y| for (row, 0..) |ink, x| {
                if (ink == 0 or ink == art.Grid.hole) continue;
                // a foot nearer the viewer than the cell reaches keeps its outline; to the right
                // the cell stays as in the strips the user picked
                const cut = facing != .right and y + 1 == cell_px;
                const shown = if (cut) @backingInt(palette.Color.ink) else ink;
                img.at(at[0] * cell_px + x, at[1] * cell_px + y).* = image.palette.rgba_of(shown);
            };
        }
    };
    const path = try std.fmt.allocPrint(ctx.arena, "assets/cyborg/{s}.png", .{name});
    try std.Io.Dir.cwd().createDirPath(ctx.io, "assets/cyborg");
    try image.file.write_png(ctx.io, ctx.arena, path, img);
    const table = try std.fmt.allocPrint(
        ctx.arena,
        "src/game/art/form/cyborg/hands/{s}.zig",
        .{name},
    );
    try std.Io.Dir.cwd().writeFile(ctx.io, .{ .sub_path = table, .data = hands.written() });
    try out.print("wrote {s} and {s}\n", .{ path, table });
}

fn file_name(ctx: *Ctx, pose: []const u8, facing: arm_band.Facing) ![]const u8 {
    return switch (facing) {
        .right => std.fmt.allocPrint(ctx.arena, "cy_{s}", .{pose}),
        .down, .up => std.fmt.allocPrint(ctx.arena, "cy_{s}.{t}", .{ pose, facing }),
    };
}

fn rig_of(ctx: *Ctx, pose: []const u8, facing: arm_band.Facing) !FormRig {
    const one = std.mem.cutPrefix(u8, pose, tumble.prefix) orelse return drawn(ctx, pose, facing);
    const other: ?arm_band.Facing = switch (facing) {
        .right => null,
        .down => .up,
        .up => .down,
    };
    const back = if (other) |side| try drawn(ctx, one, side) else null;
    return tumble.turned(ctx.arena, try drawn(ctx, one, facing), back);
}

fn drawn(ctx: *Ctx, pose: []const u8, facing: arm_band.Facing) !FormRig {
    const name = try file_name(ctx, pose, facing);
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
) !void {
    try out.writeAll("        &.{\n");
    var spot: usize = 0;
    for (poses, 0..) |pose, index| {
        while (spot < band.spot_of(poses, index)) : (spot += 1) {
            try out.writeAll("            .{ 0, 0 },\n");
        }
        const rig = try rig_of(ctx, pose.name, facing);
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
) !void {
    try out.writeAll("    .neck = .{\n");
    for (std.enums.values(arm_band.Facing)) |facing| {
        try hands_row(ctx, out, band, poses, facing, "neck");
    }
    try out.writeAll("    },\n    .lean = &.{\n");
    var spot: usize = 0;
    for (poses, 0..) |pose, index| {
        while (spot < band.spot_of(poses, index)) : (spot += 1) {
            try out.writeAll("        0,\n");
        }
        const rig = try rig_of(ctx, pose.name, .right);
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
) !void {
    const arena = ctx.arena;
    const cwd = std.Io.Dir.cwd();
    try cwd.createDirPath(ctx.io, kitframe.out_dir);
    var env = try ctx.environ.clone(arena);
    try env.put("ARSENAL_FACINGS", "all");
    for (groups) |group| {
        const tri = try std.fmt.allocPrint(arena, "{s}/bodies_{s}.tri", .{
            kitframe.out_dir, group,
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
                    "{s} paste neck agent/workfiles/art/cyborg/head_{t}{s}",
                    .{
                        kitframe.cyborg_wide,
                        facing,
                        if (lies) "_lies.txt 11 6" else ".txt 8 11",
                    },
                );
                // the machine arm alone has none
                const alone = std.mem.startsWith(u8, own, "arm_");
                try kitframe.raster(ctx, out, tri, .{
                    .shot = shot,
                    .file = try file_name(ctx, own, facing),
                    .options = if (alone) kitframe.cyborg_wide else head,
                });
            }
        }
    }
}

pub const commands = [_]PxCommand{
    .{
        .name = "bodies",
        .args = "<arm> [render]",
        .help =
        \\an arm of the cyborg, or his change: the poses its art file lists
        \\(src/game/art/form/cyborg/<arm>.zig) laid into assets/cyborg/<arm>.png in three
        \\facings, its hands into art/form/cyborg/hands;
        \\render: the poses rendered first by blender, after a change of the poses (one at a time:
        \\agent/scratch/cyborg4/make.sh <arm> bodies)
        ,
        .run = command,
    },
};
