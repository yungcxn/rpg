//! talks to the game over its control socket, one command line and one reply each

const std = @import("std");
const shell = @import("shell.zig");

const connect_tries = 100;
const retry_ms = 50;
const game_exe = "./rpg";
const test_title = "rpg-test";
const i3_mark = "mark --add rpg-prev";
const i3_place = "[title=\"^" ++ test_title ++ "$\"] floating enable, resize set {d} {d}, {s}";
const i3_center = "move position center";
const i3_refocus = "[con_mark=\"rpg-prev\"] focus; unmark rpg-prev";
const lavapipe_icd = "/usr/share/vulkan/icd.d/lvp_icd.json";
const lavapipe_threads = "2";
const headless_args = [_][]const u8{ "--headless", "--width", "320", "--height", "180" };
const offscreen_env = "RPG_OFFSCREEN";

const usage =
    \\usage:
    \\  zig run agent/tools/ctl.zig -- <socket> <cmd|@file>...
    \\      talk to a running game, exit 1 if any reply is a `fail` or `err`
    \\  zig run agent/tools/ctl.zig -- --launch [--float|--headless] [--offscreen] [--size WxH]
    \\      [--no-build] [--stay] [--sound <file>] [--arg <game arg>]... <cmd|@file>...
    \\      build (zig build install, unless --no-build: the caller built ./rpg, as gate and perf
    \\      do), start ./rpg (window title `rpg-test`) with its own socket and log under
    \\      .zig-cache, run the commands, quit it, then check its exit code and the vulkan
    \\      validation log; exit 1 on any problem, the log kept then (deleted on a clean run)
    \\      --float: a visible test window at 1280x720 (or --size), centered on the
    \\      leftmost monitor (xrandr; the game places itself there too, any window manager),
    \\      never taking the focus (rpg --quiet-window; on i3 also floated there, the focus
    \\      handed back to the window that had it)
    \\      --headless: no window at all, the game renders on lavapipe (mesa's cpu vulkan,
    \\      `lavapipe_icd`) at 320x180 with few threads; `golden` checks are on there
    \\      --offscreen: no window either, but the real gpu (RPG_OFFSCREEN: the renderer draws
    \\      into its own images, no surface or swap chain) at 1280x720 or --size; `golden`
    \\      checks stay off (they hold on lavapipe only); VK_DRIVER_FILES in the environment
    \\      still picks the driver
    \\      the game's sound never reaches the device (the user 2026-12-13: never on the
    \\      desktop): it goes into a raw s16 stereo file (rpg --sound-file), deleted after the
    \\      run; --sound <file> keeps it there to listen to (zig build loud) or cut for a page
    \\      --stay: the game keeps running at .zig-cache/rpg-stay.sock after the commands (no
    \\      quit, no exit or log check); drive it with `ctl <that socket> <cmd>...`, a rebuild
    \\      (zig build install) swaps its library in (hot reload), `quit` ends it; without
    \\      --stay the game runs --no-watch: a build beside the script never swaps its library
    \\      halfway, only a `reload` line does
    \\general:
    \\  sends each argument as one command line and prints the one reply line per command
    \\  `@file` sends a scenario file line by line (blank lines and `#` comments skipped)
    \\  retries the connect for a few seconds so it can run right after the game starts
    \\
;

const validation_marks = [_][]const u8{ "VUID", "SYNC-HAZARD", "spirv-val" };

pub fn main(init: std.process.Init) !void {
    run(init) catch |err| return shell.end(err, usage);
}

fn run(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(arena);
    if (shell.asks_help(argv)) return error.Help;
    if (argv.len < 3) return error.Usage;
    var obuf: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &obuf);
    const out = &stdout.interface;
    defer out.flush() catch {};

    if (!std.mem.eql(u8, argv[1], "--launch")) {
        const cmds = try commands(io, arena, argv[2..]);
        const stream = try connect(io, argv[1]);
        defer stream.close(io);
        if (try talk(io, stream, cmds, out)) return error.Failed;
        return;
    }

    var float = false;
    var build = true;
    var stay = false;
    var sound: ?[]const u8 = null;
    var env: ?std.process.Environ.Map = null;
    var size: [2]i32 = .{ 1280, 720 };
    var game_args: std.ArrayList([]const u8) = .empty;
    var i: usize = 2;
    while (i < argv.len) : (i += 1) {
        if (std.mem.eql(u8, argv[i], "--float")) {
            float = true;
        } else if (std.mem.eql(u8, argv[i], "--no-build")) {
            build = false;
        } else if (std.mem.eql(u8, argv[i], "--stay")) {
            stay = true;
        } else if (std.mem.eql(u8, argv[i], "--headless")) {
            var environ = try init.environ_map.clone(arena);
            try environ.put("VK_DRIVER_FILES", lavapipe_icd);
            try environ.put("LP_NUM_THREADS", lavapipe_threads);
            env = environ;
            try game_args.appendSlice(arena, &headless_args);
        } else if (std.mem.eql(u8, argv[i], "--offscreen")) {
            var environ = if (env) |existing| existing else try init.environ_map.clone(arena);
            try environ.put(offscreen_env, "1");
            env = environ;
        } else if (std.mem.eql(u8, argv[i], "--size") and i + 1 < argv.len) {
            i += 1;
            size = try shell.size(i32, argv[i]);
            const x = std.mem.indexOfScalar(u8, argv[i], 'x').?;
            try game_args.appendSlice(arena, &.{ "--width", argv[i][0..x] });
            try game_args.appendSlice(arena, &.{ "--height", argv[i][x + 1 ..] });
        } else if (std.mem.eql(u8, argv[i], "--sound") and i + 1 < argv.len) {
            i += 1;
            sound = argv[i];
        } else if (std.mem.eql(u8, argv[i], "--arg") and i + 1 < argv.len) {
            i += 1;
            try game_args.append(arena, argv[i]);
        } else break;
    }
    const cmds = try commands(io, arena, argv[i..]);
    if (float) try game_args.append(arena, "--quiet-window");
    const where = if (leftmost(io, arena)) |monitor|
        try std.fmt.allocPrint(arena, "move position {d} px {d} px", .{
            monitor[0] + @divTrunc(monitor[2] - size[0], 2),
            monitor[1] + @divTrunc(monitor[3] - size[1], 2),
        })
    else
        i3_center;
    const float_cmd: ?[]const u8 =
        if (float) try std.fmt.allocPrint(arena, i3_place, .{ size[0], size[1], where }) else null;
    const env_ptr: ?*const std.process.Environ.Map = if (env) |*environ| environ else null;
    if (build) {
        const built = try std.process.run(arena, io, .{ .argv = &.{ "zig", "build", "install" } });
        if (built.term != .exited or built.term.exited != 0) {
            try out.print("zig build install failed:\n{s}\n", .{built.stderr});
            return error.Failed;
        }
    }
    if (float) if (try stale_test_game(io, arena)) |pid| {
        try out.print("a stale {s} game runs (pid {d}): a second window hangs in " ++
            "glfwCreateWindow; stop it first\n", .{ test_title, pid });
        return error.Failed;
    };
    const how: Launch = .{ .float_cmd = float_cmd, .env = env_ptr, .stay = stay, .sound = sound };
    if (!try launch(io, arena, how, game_args.items, cmds, out)) return error.Failed;
}

fn commands(io: std.Io, arena: std.mem.Allocator, args: []const [:0]const u8) ![]const []const u8 {
    var cmds: std.ArrayList([]const u8) = .empty;
    for (args) |arg| {
        if (arg.len > 1 and arg[0] == '@') {
            const text = try std.Io.Dir.cwd().readFileAlloc(io, arg[1..], arena, .unlimited);
            var lines = std.mem.splitScalar(u8, text, '\n');
            while (lines.next()) |raw| {
                if (script_command(raw)) |command| try cmds.append(arena, command);
            }
        } else try cmds.append(arena, arg);
    }
    return cmds.items;
}

fn leftmost(io: std.Io, arena: std.mem.Allocator) ?[4]i32 {
    const argv: []const []const u8 = &.{ "xrandr", "--listactivemonitors" };
    const result = std.process.run(arena, io, .{ .argv = argv }) catch return null;
    return parse_leftmost(result.stdout);
}

fn parse_leftmost(text: []const u8) ?[4]i32 {
    var best: ?[4]i32 = null;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        while (words.next()) |word| {
            const monitor = parse_geometry(word) orelse continue;
            if (best == null or monitor[0] < best.?[0]) best = monitor;
        }
    }
    return best;
}

fn parse_geometry(word: []const u8) ?[4]i32 {
    const x_at = std.mem.indexOfScalar(u8, word, 'x') orelse return null;
    const plus = std.mem.indexOfScalar(u8, word, '+') orelse return null;
    const plus2 = std.mem.indexOfScalarPos(u8, word, plus + 1, '+') orelse return null;
    const slash1 = std.mem.indexOfScalar(u8, word[0..x_at], '/') orelse return null;
    const slash2 = std.mem.indexOfScalarPos(u8, word, x_at, '/') orelse return null;
    const width = std.fmt.parseInt(i32, word[0..slash1], 10) catch return null;
    const height = std.fmt.parseInt(i32, word[x_at + 1 .. slash2], 10) catch return null;
    const x = std.fmt.parseInt(i32, word[plus + 1 .. plus2], 10) catch return null;
    const y = std.fmt.parseInt(i32, word[plus2 + 1 ..], 10) catch return null;
    return .{ x, y, width, height };
}

test "the leftmost monitor from xrandr" {
    const text =
        \\Monitors: 3
        \\ 0: +*DP-0 2560/597x1440/336+1920+0  DP-0
        \\ 1: +HDMI-1 1920/527x1080/296+4480+0  HDMI-1
        \\ 2: +DP-2 1920/527x1080/296+0+180  DP-2
    ;
    try std.testing.expectEqual([4]i32{ 0, 180, 1920, 1080 }, parse_leftmost(text).?);
    try std.testing.expect(parse_leftmost("no monitors") == null);
}

fn i3_run(io: std.Io, arena: std.mem.Allocator, cmd: []const u8) void {
    _ = std.process.run(arena, io, .{ .argv = &.{ "i3-msg", "-q", cmd } }) catch {};
}

const Launch = struct {
    float_cmd: ?[]const u8,
    env: ?*const std.process.Environ.Map,
    stay: bool,
    // where the game's sound goes and stays; null: a file of the launch's own, deleted after
    sound: ?[]const u8,
};
const stay_sock = ".zig-cache/rpg-stay.sock";
const stay_log = ".zig-cache/rpg-stay.log";
const stay_sound = ".zig-cache/rpg-stay.raw";

fn launch(
    io: std.Io,
    arena: std.mem.Allocator,
    how: Launch,
    game_args: []const []const u8,
    cmds: []const []const u8,
    out: *std.Io.Writer,
) !bool {
    const float_cmd = how.float_cmd;
    const pid = std.os.linux.getpid();
    const sock = if (how.stay)
        stay_sock
    else
        try std.fmt.allocPrint(arena, ".zig-cache/rpg-live-{d}.sock", .{pid});
    const log_path = if (how.stay)
        stay_log
    else
        try std.fmt.allocPrint(arena, ".zig-cache/rpg-live-{d}.log", .{pid});
    const sound_path = how.sound orelse if (how.stay)
        stay_sound
    else
        try std.fmt.allocPrint(arena, ".zig-cache/rpg-live-{d}.raw", .{pid});
    const cwd = std.Io.Dir.cwd();
    try cwd.createDirPath(io, ".zig-cache");
    if (how.stay) if (cwd.access(io, sock, .{})) |_| {
        try out.print("{s} exists: a staying game runs (ctl {s} quit), or a stale file " ++
            "left by a crash (delete it)\n", .{ sock, sock });
        return false;
    } else |_| {};
    const log = try cwd.createFile(io, log_path, .{});
    defer log.close(io);
    defer if (!how.stay) cwd.deleteFile(io, sock) catch {};

    if (float_cmd != null) i3_run(io, arena, i3_mark);
    var argv: std.ArrayList([]const u8) = .empty;
    try argv.appendSlice(arena, &.{ game_exe, "--ctl", sock, "--title", test_title, "--paused" });
    try argv.appendSlice(arena, &.{ "--sound-file", sound_path });
    if (!how.stay) try argv.append(arena, "--no-watch");
    try argv.appendSlice(arena, game_args);
    var child = try std.process.spawn(io, .{
        .argv = argv.items,
        .stdout = .{ .file = log },
        .stderr = .{ .file = log },
        .environ_map = how.env,
    });
    errdefer child.kill(io);

    const stream = try connect(io, sock);
    if (float_cmd) |window_command| {
        i3_run(io, arena, window_command);
        i3_run(io, arena, i3_refocus);
    }
    var failed = try talk(io, stream, cmds, out);
    if (how.stay) {
        stream.close(io);
        try out.print("live: stays socket={s} log={s} sound={s} failed={d} (ctl {s} quit ends " ++
            "it)\n", .{ sock, log_path, sound_path, @intFromBool(failed), sock });
        return !failed;
    }
    if (cmds.len == 0 or !std.mem.eql(u8, cmds[cmds.len - 1], "quit"))
        failed = try talk(io, stream, &.{"quit"}, out) or failed;
    stream.close(io);

    const term = try child.wait(io);
    if (how.sound == null) cwd.deleteFile(io, sound_path) catch {};
    const text = try cwd.readFileAlloc(io, log_path, arena, .unlimited);
    var marks: usize = 0;
    for (validation_marks) |mark| marks += std.mem.count(u8, text, mark);
    const exited_ok = term.success();
    try out.print("live: failed={d} exit_ok={d} validation={d} log={s}\n", .{
        @intFromBool(failed),
        @intFromBool(exited_ok),
        marks,
        log_path,
    });
    const ok = !failed and exited_ok and marks == 0;
    if (ok) cwd.deleteFile(io, log_path) catch {};
    return ok;
}

// another ./rpg with the test title, left by a run that did not quit
fn stale_test_game(io: std.Io, gpa: std.mem.Allocator) !?i32 {
    var proc = try std.Io.Dir.openDirAbsolute(io, "/proc", .{ .iterate = true });
    defer proc.close(io);
    var entries = proc.iterate();
    while (try entries.next(io)) |entry| {
        const pid = std.fmt.parseInt(i32, entry.name, 10) catch continue;
        const path = try std.fmt.allocPrint(gpa, "{s}/cmdline", .{entry.name});
        const cmdline = proc.readFileAlloc(io, path, gpa, .limited(4096)) catch continue;
        if (is_test_game(cmdline)) return pid;
    }
    return null;
}

fn is_test_game(cmdline: []const u8) bool {
    var words = std.mem.splitScalar(u8, cmdline, 0);
    const exe = words.next() orelse return false;
    if (!std.mem.endsWith(u8, exe, "rpg")) return false;
    while (words.next()) |word| if (std.mem.eql(u8, word, "--title")) {
        return std.mem.eql(u8, words.next() orelse "", test_title);
    };
    return false;
}

test "a test game is ./rpg titled rpg-test" {
    try std.testing.expect(is_test_game("./rpg\x00--ctl\x00s\x00--title\x00rpg-test\x00"));
    try std.testing.expect(!is_test_game("./rpg\x00--title\x00rpg\x00"));
    try std.testing.expect(!is_test_game("vim\x00--title\x00rpg-test\x00"));
}

fn script_command(raw: []const u8) ?[]const u8 {
    const line = std.mem.trim(u8, raw, " \t\r");
    if (line.len == 0 or line[0] == '#') return null;
    return line;
}

fn connect(io: std.Io, path: []const u8) !std.Io.net.Stream {
    const addr = try std.Io.net.UnixAddress.init(path);
    var tries: usize = 0;
    while (true) : (tries += 1) {
        if (addr.connect(io)) |stream| return stream else |err| {
            if (tries + 1 == connect_tries) return err;
            try io.sleep(.fromMilliseconds(retry_ms), .awake);
        }
    }
}

fn talk(
    io: std.Io,
    stream: std.Io.net.Stream,
    cmds: []const []const u8,
    out: *std.Io.Writer,
) !bool {
    var failed = false;
    var wbuf: [512]u8 = undefined;
    var rbuf: [4096]u8 = undefined;
    var writer = stream.writer(io, &wbuf);
    var reader = stream.reader(io, &rbuf);
    for (cmds) |cmd| {
        try writer.interface.print("{s}\n", .{cmd});
        try writer.interface.flush();
        const reply = try reader.interface.takeDelimiterExclusive('\n');
        reader.interface.toss(1);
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
    var pbuf: [std.Io.Dir.max_path_bytes]u8 = undefined;
    const real_path = try tmp.dir.realPath(t.io, &pbuf);
    const path = try std.fmt.allocPrint(t.allocator, "{s}/s", .{pbuf[0..real_path]});
    defer t.allocator.free(path);

    const addr = try std.Io.net.UnixAddress.init(path);
    var server = try addr.listen(t.io, .{});
    defer server.deinit(t.io);

    const Echo = struct {
        fn run(io: std.Io, srv: *std.Io.net.Server) !void {
            const conn = try srv.accept(io);
            defer conn.close(io);
            var rb: [256]u8 = undefined;
            var wb: [256]u8 = undefined;
            var reader = conn.reader(io, &rb);
            var writer = conn.writer(io, &wb);
            for (0..2) |_| {
                const line = try reader.interface.takeDelimiterExclusive('\n');
                reader.interface.toss(1);
                try writer.interface.print("re {s}\n", .{line});
                try writer.interface.flush();
            }
        }
    };
    var echo = try std.Thread.spawn(.{}, Echo.run, .{ t.io, &server });
    defer echo.join();

    const stream = try connect(t.io, path);
    defer stream.close(t.io);
    var obuf: [256]u8 = undefined;
    var out: std.Io.Writer = .fixed(&obuf);
    try t.expect(!try talk(t.io, stream, &.{ "state", "step 2" }, &out));
    try t.expectEqualStrings("> state\nre state\n> step 2\nre step 2\n", out.buffered());
}
