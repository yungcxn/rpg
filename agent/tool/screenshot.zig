//! screenshot: the README's picture of the game standing still, retaken every 20th commit

const std = @import("std");
const shell = @import("shell.zig");

const usage =
    \\usage: zig run agent/tool/screenshot.zig -- [--due]
    \\  renders the game headless on its last build (ctl, agent/tool/screenshot/scene.txt) into
    \\  docs/screenshot.png at 3x; --due: only on every 20th commit (.githooks/post-commit), so
    \\  the picture follows the game while git grows about 26 KB a take; it goes in with the
    \\  next commit
    \\
;

// the user 2026-12-16: "every 10 commits or so"; at about 12 commits a day, one take in 1.5 days
const every = 20;
const shoot = "zig run agent/tool/ctl.zig -- --launch --headless --no-build --size 960x540 " ++
    "@agent/tool/screenshot/scene.txt";

pub fn main(init: std.process.Init) !void {
    run(init) catch |err| return shell.end(err, usage);
}

fn run(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (shell.asks_help(args)) return error.Help;
    const only_due = args.len == 2 and std.mem.eql(u8, args[1], "--due");
    if (args.len > 1 and !only_due) return error.Usage;

    if (only_due) {
        const counted = try shell.run(init.io, arena, "git rev-list --count HEAD");
        if (!counted.ok) return error.Failed;
        const commits = try std.fmt.parseInt(u32, std.mem.trim(u8, counted.out, " \n"), 10);
        if (commits % every != 0) return;
    }
    const shot = try shell.run(init.io, arena, shoot);
    if (!shot.ok) {
        std.debug.print("screenshot: {s}\n", .{shell.tail(shot.out, 5)});
        return error.Failed;
    }
}
