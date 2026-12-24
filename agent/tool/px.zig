//! px: the pixel art tool, its commands in groups (each command file lists its own)

const std = @import("std");
const Ctx = @import("px/Ctx.zig");
const shell = @import("shell.zig");
const PxCommand = @import("px/Command.zig");
const px_sheet = @import("px/sheet.zig");
const px_shot = @import("px/shot.zig");
const screen = @import("px/screen.zig");
const rake = @import("px/rake.zig");
const px_blade = @import("px/blade.zig");
const pose = @import("px/pose.zig");
const compose = @import("px/compose.zig");
const px_page = @import("px/page.zig");
const px_shape = @import("px/shape.zig");
const px_synth = @import("px/synth.zig");
const px_shadow = @import("px/shadow.zig");
const view = @import("px/view.zig");
const structure = @import("px/structure.zig");
const film = @import("px/film.zig");
const px_grade = @import("px/grade.zig");
const pair = @import("px/pair.zig");
const diff = @import("px/diff.zig");
const churn = @import("px/churn.zig");
const px_smear = @import("px/smear.zig");
const grid_op = @import("px/grid_op.zig");
const px_font = @import("px/font.zig");
const tree_bud = @import("px/tree_bud.zig");
const tree_bake = @import("px/tree_bake.zig");
const px_spot = @import("px/spot.zig");
const kink = @import("px/kink.zig");
const kitframe = @import("px/kitframe.zig");
const arm_body = @import("px/arm_body.zig");
const px_flora = @import("px/flora.zig");

const Group = struct { title: []const u8, commands: []const PxCommand };

const groups = [_]Group{
    .{
        .title = "sheet: read, write, turn and grow regions of the sheet",
        .commands = &(px_sheet.commands ++ view.commands ++ grid_op.commands),
    },
    .{
        .title = "drawn art: art made from specs and the user's pieces",
        .commands = &(px_shape.commands ++ px_synth.commands ++ compose.commands ++
            px_smear.commands ++
            px_flora.commands ++ px_font.commands),
    },
    .{
        .title = "critic: look at, grade and compare strips",
        .commands = &(film.commands ++ px_grade.commands ++ pair.commands ++
            px_spot.commands ++
            kink.commands ++ diff.commands ++ churn.commands ++ structure.commands ++
            px_shadow.commands ++ screen.commands),
    },
    .{
        .title = "weapons: blade, claw and pose specs from shot marks",
        .commands = &(px_blade.commands ++ rake.commands ++ pose.commands),
    },
    .{
        .title = "3d raster: blender kits to px frames and review strips",
        .commands = &(px_shot.commands ++ kitframe.commands ++ arm_body.commands ++
            px_page.commands),
    },
    .{
        .title = "menu: the skill tree atlas",
        .commands = &(tree_bake.commands ++ tree_bud.commands),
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
    const chosen = try Ctx.split_sheet(argv, init.environ_map.get("RPG_SHEET"));
    var ctx: Ctx = .{ .io = init.io, .arena = arena, .environ = init.environ_map };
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
