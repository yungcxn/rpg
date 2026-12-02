// talks to the game over its control socket (`rpg --ctl <socket>`).
// sends each argument as one command line and prints the one reply line per command.
// `@file` sends a scenario file line by line (blank lines and `#` comments skipped).
// retries the connect for a few seconds so it can run right after the game starts.
// usage:
//   zig run agent/tools/ctl.zig -- <socket> <cmd|@file>...
//       talk to a running game, exit 1 if any reply is a `fail` or `err`
//   zig run agent/tools/ctl.zig -- --launch [--float [--visible]] [--size WxH]
//       [--arg <game arg>]... <cmd|@file>...
//       start ./rpg (window title `rpg-test`) with its own socket and log, run the commands,
//       quit it, then check its exit code and the vulkan validation log; exit 1 on any
//       problem. --float floats the window on i3 at 1280x720 (or --size) and keeps it in
//       the background: on the hidden workspace `rpg-tests`, focus back on the window that
//       had it (the user keeps working). --visible keeps it centered on screen instead.
//       --headless: no window at all, the game renders on lavapipe (mesa's cpu vulkan,
//       `lavapipe_icd`) at 320x180 with few threads; `golden` checks are on there.
const std = @import("std");
const Io = std.Io;

const connect_tries = 100;
const retry_ms = 50;
const game_exe = "./rpg";
const test_title = "rpg-test";
const i3_mark = "mark --add rpg-prev";
const i3_place = "[title=\"^" ++ test_title ++ "$\"] floating enable, resize set {s}, {s}";
const i3_hide = "move container to workspace rpg-tests";
const i3_show = "move position center";
const i3_refocus = "[con_mark=\"rpg-prev\"] focus; unmark rpg-prev";
const lavapipe_icd = "/usr/share/vulkan/icd.d/lvp_icd.json";
// lavapipe threads per run: parallel runs stay light (no stress loads on this machine)
const lavapipe_threads = "2";
const headless_args = [_][]const u8{ "--headless", "--width", "320", "--height", "180" };
const validation_marks = [_][]const u8{ "VUID", "SYNC-HAZARD", "spirv-val" };

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(arena);
    if (argv.len < 3) {
        std.log.err("usage: ctl <socket> <cmd|@file>... | ctl --launch [--float] " ++
            "[--arg <game arg>]... <cmd|@file>...", .{});
        std.process.exit(2);
    }
    var obuf: [4096]u8 = undefined;
    var stdout = Io.File.stdout().writer(io, &obuf);
    const out = &stdout.interface;
    defer out.flush() catch {};

    if (!std.mem.eql(u8, argv[1], "--launch")) {
        const cmds = try commands(io, arena, argv[2..]);
        const stream = try connect(io, argv[1]);
        defer stream.close(io);
        const failed = try talk(io, stream, cmds, out);
        try out.flush();
        if (failed) std.process.exit(1);
        return;
    }

    var float = false;
    var visible = false;
    var env: ?std.process.Environ.Map = null;
    var size: []const u8 = "1280 720";
    var game_args: std.ArrayList([]const u8) = .empty;
    var i: usize = 2;
    while (i < argv.len) : (i += 1) {
        if (std.mem.eql(u8, argv[i], "--float")) {
            float = true;
        } else if (std.mem.eql(u8, argv[i], "--headless")) {
            var e = try init.environ_map.clone(arena);
            try e.put("VK_DRIVER_FILES", lavapipe_icd);
            try e.put("LP_NUM_THREADS", lavapipe_threads);
            env = e;
            try game_args.appendSlice(arena, &headless_args);
        } else if (std.mem.eql(u8, argv[i], "--visible")) {
            visible = true;
        } else if (std.mem.eql(u8, argv[i], "--size") and i + 1 < argv.len) {
            i += 1;
            size = try std.mem.replaceOwned(u8, arena, argv[i], "x", " ");
            // the game opens at this size: i3 never resizes a window on a hidden workspace
            const x = std.mem.indexOfScalar(u8, argv[i], 'x') orelse return error.BadSize;
            try game_args.appendSlice(arena, &.{ "--width", argv[i][0..x] });
            try game_args.appendSlice(arena, &.{ "--height", argv[i][x + 1 ..] });
        } else if (std.mem.eql(u8, argv[i], "--arg") and i + 1 < argv.len) {
            i += 1;
            try game_args.append(arena, argv[i]);
        } else break;
    }
    const cmds = try commands(io, arena, argv[i..]);
    const where = if (visible) i3_show else i3_hide;
    const float_cmd: ?[]const u8 =
        if (float) try std.fmt.allocPrint(arena, i3_place, .{ size, where }) else null;
    const env_ptr: ?*const std.process.Environ.Map = if (env) |*e| e else null;
    const ok = try launch(io, arena, float_cmd, env_ptr, game_args.items, cmds, out);
    try out.flush();
    if (!ok) std.process.exit(1);
}

fn commands(io: Io, arena: std.mem.Allocator, args: []const [:0]const u8) ![]const []const u8 {
    var cmds: std.ArrayList([]const u8) = .empty;
    for (args) |arg| {
        if (arg.len > 1 and arg[0] == '@') {
            const text = try Io.Dir.cwd().readFileAlloc(io, arg[1..], arena, .unlimited);
            var lines = std.mem.splitScalar(u8, text, '\n');
            while (lines.next()) |raw| if (script_command(raw)) |c| try cmds.append(arena, c);
        } else try cmds.append(arena, arg);
    }
    return cmds.items;
}

// an i3 command; no i3 (another window manager): nothing happens
fn i3_run(io: Io, arena: std.mem.Allocator, cmd: []const u8) void {
    _ = std.process.run(arena, io, .{ .argv = &.{ "i3-msg", "-q", cmd } }) catch {};
}

// one full live run, true if every reply passed, the game exited 0 and validation was clean
fn launch(
    io: Io,
    arena: std.mem.Allocator,
    float_cmd: ?[]const u8,
    env: ?*const std.process.Environ.Map,
    game_args: []const []const u8,
    cmds: []const []const u8,
    out: *Io.Writer,
) !bool {
    // the binary matches the tree: a bless from a stale ./rpg writes old art into goldens
    const build = try std.process.run(arena, io, .{ .argv = &.{ "zig", "build", "install" } });
    if (build.term != .exited or build.term.exited != 0) {
        try out.print("zig build install failed:\n{s}\n", .{build.stderr});
        return false;
    }
    const pid = std.os.linux.getpid();
    const sock = try std.fmt.allocPrint(arena, "/tmp/rpg-live-{d}.sock", .{pid});
    const log_path = try std.fmt.allocPrint(arena, "/tmp/rpg-live-{d}.log", .{pid});
    const log = try Io.Dir.cwd().createFile(io, log_path, .{});
    defer log.close(io);

    // remember who had the focus, to give it back once the window is placed
    if (float_cmd != null) i3_run(io, arena, i3_mark);
    var argv: std.ArrayList([]const u8) = .empty;
    // paused from the start: a script's ticks never depend on when its first line arrives
    try argv.appendSlice(arena, &.{ game_exe, "--ctl", sock, "--title", test_title, "--paused" });
    try argv.appendSlice(arena, game_args);
    var child = try std.process.spawn(io, .{
        .argv = argv.items,
        .stdout = .{ .file = log },
        .stderr = .{ .file = log },
        .environ_map = env,
    });

    const stream = try connect(io, sock);
    if (float_cmd) |f| {
        i3_run(io, arena, f);
        i3_run(io, arena, i3_refocus);
    }
    var failed = try talk(io, stream, cmds, out);
    if (cmds.len == 0 or !std.mem.eql(u8, cmds[cmds.len - 1], "quit"))
        failed = try talk(io, stream, &.{"quit"}, out) or failed;
    stream.close(io);

    const term = try child.wait(io);
    const text = try Io.Dir.cwd().readFileAlloc(io, log_path, arena, .unlimited);
    var marks: usize = 0;
    for (validation_marks) |m| marks += std.mem.count(u8, text, m);
    const exited_ok = term.success();
    try out.print("live: failed={d} exit_ok={d} validation={d} log={s}\n", .{
        @intFromBool(failed),
        @intFromBool(exited_ok),
        marks,
        log_path,
    });
    return !failed and exited_ok and marks == 0;
}

// same rule as the game's `control.script_command`: trimmed, no blanks, no `#` comments
fn script_command(raw: []const u8) ?[]const u8 {
    const line = std.mem.trim(u8, raw, " \t\r");
    if (line.len == 0 or line[0] == '#') return null;
    return line;
}

fn connect(io: Io, path: []const u8) !Io.net.Stream {
    const addr = try Io.net.UnixAddress.init(path);
    var tries: usize = 0;
    while (true) : (tries += 1) {
        if (addr.connect(io)) |s| return s else |err| {
            if (tries + 1 == connect_tries) return err;
            try io.sleep(.fromMilliseconds(retry_ms), .awake);
        }
    }
}

// true if any reply was a failure
fn talk(io: Io, stream: Io.net.Stream, cmds: []const []const u8, out: *Io.Writer) !bool {
    var failed = false;
    var wbuf: [512]u8 = undefined;
    var rbuf: [4096]u8 = undefined;
    var w = stream.writer(io, &wbuf);
    var r = stream.reader(io, &rbuf);
    for (cmds) |cmd| {
        try w.interface.print("{s}\n", .{cmd});
        try w.interface.flush();
        const reply = try r.interface.takeDelimiterExclusive('\n');
        r.interface.toss(1);
        try out.print("> {s}\n{s}\n", .{ cmd, reply });
        if (std.mem.startsWith(u8, reply, "fail") or std.mem.startsWith(u8, reply, "err"))
            failed = true;
    }
    return failed;
}

test "talk sends lines and pairs replies" {
    const t = std.testing;
    var tmp = t.tmpDir(.{});
    defer tmp.cleanup();
    var pbuf: [Io.Dir.max_path_bytes]u8 = undefined;
    const n = try tmp.dir.realPath(t.io, &pbuf);
    const path = try std.fmt.allocPrint(t.allocator, "{s}/s", .{pbuf[0..n]});
    defer t.allocator.free(path);

    const addr = try Io.net.UnixAddress.init(path);
    var server = try addr.listen(t.io, .{});
    defer server.deinit(t.io);

    const Echo = struct {
        fn run(io: Io, srv: *Io.net.Server) !void {
            const conn = try srv.accept(io);
            defer conn.close(io);
            var rb: [256]u8 = undefined;
            var wb: [256]u8 = undefined;
            var rr = conn.reader(io, &rb);
            var ww = conn.writer(io, &wb);
            for (0..2) |_| {
                const line = try rr.interface.takeDelimiterExclusive('\n');
                rr.interface.toss(1);
                try ww.interface.print("re {s}\n", .{line});
                try ww.interface.flush();
            }
        }
    };
    var echo = try std.Thread.spawn(.{}, Echo.run, .{ t.io, &server });
    defer echo.join();

    const stream = try connect(t.io, path);
    defer stream.close(t.io);
    var obuf: [256]u8 = undefined;
    var out: Io.Writer = .fixed(&obuf);
    try t.expect(!try talk(t.io, stream, &.{ "state", "step 2" }, &out));
    try t.expectEqualStrings("> state\nre state\n> step 2\nre step 2\n", out.buffered());
}
