//! px: the pixel art tool, its commands in groups (each command file lists its own)

const std = @import("std");
const PxCtx = @import("px/Ctx.zig");
const shell = @import("shell.zig");
const PxCommand = @import("px/Command.zig");
const px_sheet = @import("px/sheet.zig");
const px_shot = @import("px/shot.zig");
const px_screens = @import("px/screens.zig");
const px_rake = @import("px/rake.zig");
const px_blade = @import("px/blade.zig");
const px_pose = @import("px/pose.zig");
const px_compose = @import("px/compose.zig");
const px_page = @import("px/page.zig");
const px_shape = @import("px/shape.zig");
const px_synth = @import("px/synth.zig");
const px_shadows = @import("px/shadows.zig");
const px_view = @import("px/view.zig");
const px_structure = @import("px/structure.zig");
const px_film = @import("px/film.zig");
const px_grade = @import("px/grade.zig");
const px_pair = @import("px/pair.zig");
const px_diff = @import("px/diff.zig");
const px_churn = @import("px/churn.zig");
const px_smear = @import("px/smear.zig");
const px_grid_ops = @import("px/grid_ops.zig");
const px_font = @import("px/font.zig");
const px_tree_buds = @import("px/tree_buds.zig");
const px_tree_bake = @import("px/tree_bake.zig");
const px_spots = @import("px/spots.zig");
const px_kinks = @import("px/kinks.zig");
const px_kitframes = @import("px/kitframes.zig");
const px_flora = @import("px/flora.zig");

const Group = struct { title: []const u8, commands: []const PxCommand };

const groups = [_]Group{
    .{
        .title = "sheet: read, write, turn and grow regions of the sheet",
        .commands = &(px_sheet.commands ++ px_view.commands ++ px_grid_ops.commands),
    },
    .{
        .title = "drawn art: art made from specs and the user's pieces",
        .commands = &(px_shape.commands ++ px_synth.commands ++ px_compose.commands ++
            px_smear.commands ++
            px_flora.commands ++ px_font.commands),
    },
    .{
        .title = "critic: look at, grade and compare strips",
        .commands = &(px_film.commands ++ px_grade.commands ++ px_pair.commands ++
            px_spots.commands ++
            px_kinks.commands ++ px_diff.commands ++ px_churn.commands ++ px_structure.commands ++
            px_shadows.commands ++ px_screens.commands),
    },
    .{
        .title = "weapons: blade, claw and pose specs from shot marks",
        .commands = &(px_blade.commands ++ px_rake.commands ++ px_pose.commands),
    },
    .{
        .title = "3d raster: blender kits to px frames and review strips",
        .commands = &(px_shot.commands ++ px_kitframes.commands ++ px_page.commands),
    },
    .{
        .title = "menu: the skill tree atlas",
        .commands = &(px_tree_bake.commands ++ px_tree_buds.commands),
    },
};

fn print_usage(out: *std.Io.Writer, only: ?PxCommand) !void {
    try out.writeAll("pixel art tool for assets/sheet.png: ");
    try out.writeAll("zig build px -- [--sheet <png>] <cmd> ...\n");
    try out.writeAll("--sheet or RPG_SHEET: work on that sheet copy, the real one stays as is.\n");
    try out.writeAll("an <area> is a tile rect `<tx> <ty> <w> <h>` or a grid file.\n");
    for (groups) |group| {
        if (only == null) try out.print("\n== {s}\n", .{group.title});
        for (group.commands) |cmd| {
            if (only != null and !std.mem.eql(u8, only.?.name, cmd.name)) continue;
            try out.print("\n{s} {s}\n", .{ cmd.name, cmd.args });
            var lines = std.mem.splitScalar(u8, cmd.help, '\n');
            while (lines.next()) |line| try out.print("    {s}\n", .{line});
        }
    }
}

// the help is the command groups' own, printed before a usage error returns
pub fn main(init: std.process.Init) !void {
    run(init) catch |err| return shell.end(err, "");
}

fn run(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(arena);
    var out_buf: [64 * 1024]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(init.io, &out_buf);
    const out = &stdout.interface;
    defer out.flush() catch {};
    if (argv.len < 2 or shell.asks_help(argv[1..2])) {
        try print_usage(out, null);
        return if (argv.len < 2) error.Usage else {};
    }
    const chosen = try PxCtx.split_sheet(argv, init.environ_map.get("RPG_SHEET"));
    var ctx: PxCtx = .{ .io = init.io, .arena = arena, .environ = init.environ_map };
    if (chosen.sheet_path) |path| ctx.sheet_path = path;
    if (chosen.rest.len == 0) {
        try print_usage(out, null);
        return error.Usage;
    }
    for (groups) |group| for (group.commands) |cmd| {
        if (!std.mem.eql(u8, cmd.name, chosen.rest[0])) continue;
        cmd.run(&ctx, out, chosen.rest[1..]) catch |err| {
            if (err == error.Usage) try print_usage(out, cmd);
            return err;
        };
        return;
    };
    try print_usage(out, null);
    return error.Usage;
}

// every command file through its import, and main (the table reaches each command's run)
test {
    _ = main;
    std.testing.refAllDecls(@This());
}
