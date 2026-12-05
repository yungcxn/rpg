// talks to the game over its control socket (`rpg --ctl <socket>`).
// sends each argument as one command line and prints the one reply line per command.
// `@file` sends a scenario file line by line (blank lines and `#` comments skipped).
// retries the connect for a few seconds so it can run right after the game starts.
// usage:
//   zig run agent/tools/ctl.zig -- <socket> <cmd|@file>...
//       talk to a running game, exit 1 if any reply is a `fail` or `err`
//   zig run agent/tools/ctl.zig -- --launch [--float] [--size WxH]
//       [--arg <game arg>]... <cmd|@file>...
//       start ./rpg (window title `rpg-test`) with its own socket and log, run the commands,
//       quit it, then check its exit code and the vulkan validation log; exit 1 on any
//       problem. --float: a visible test window at 1280x720 (or --size), centered on the
//       leftmost monitor (xrandr; the game places itself there too, any window manager),
//       never taking the focus (rpg --quiet-window; on i3 also floated there, the focus
//       handed back to the window that had it).
//       --headless: no window at all, the game renders on lavapipe (mesa's cpu vulkan,
//       `lavapipe_icd`) at 320x180 with few threads; `golden` checks are on there.
//       slots (heavy.zig): a run waits for a free cpu slot, one with a window (not
//       --headless) for the gpu slot too, unless an enclosing heavy holds them already.
const std = @import("std");
const Io = std.Io;
const heavy = @import("heavy.zig");

const connect_tries = 100;
const retry_ms = 50;
const lock_path = "/tmp/" ++ heavy.lock_names[0];
const game_exe = "./rpg";
const test_title = "rpg-test";
const i3_mark = "mark --add rpg-prev";
const i3_place = "[title=\"^" ++ test_title ++ "$\"] floating enable, resize set {s}, {s}";
const i3_center = "move position center";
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
    var headless = false;
    var env: ?std.process.Environ.Map = null;
    var size: []const u8 = "1280 720";
    var game_args: std.ArrayList([]const u8) = .empty;
    var i: usize = 2;
    while (i < argv.len) : (i += 1) {
        if (std.mem.eql(u8, argv[i], "--float")) {
            float = true;
        } else if (std.mem.eql(u8, argv[i], "--headless")) {
            headless = true;
            var e = try init.environ_map.clone(arena);
            try e.put("VK_DRIVER_FILES", lavapipe_icd);
            try e.put("LP_NUM_THREADS", lavapipe_threads);
            env = e;
            try game_args.appendSlice(arena, &headless_args);
        } else if (std.mem.eql(u8, argv[i], "--size") and i + 1 < argv.len) {
            i += 1;
            size = try std.mem.replaceOwned(u8, arena, argv[i], "x", " ");
            // the game opens at this size: the window manager may not resize it
            const x = std.mem.indexOfScalar(u8, argv[i], 'x') orelse return error.BadSize;
            try game_args.appendSlice(arena, &.{ "--width", argv[i][0..x] });
            try game_args.appendSlice(arena, &.{ "--height", argv[i][x + 1 ..] });
        } else if (std.mem.eql(u8, argv[i], "--arg") and i + 1 < argv.len) {
            i += 1;
            try game_args.append(arena, argv[i]);
        } else break;
    }
    const cmds = try commands(io, arena, argv[i..]);
    // a slot per run (tools/heavy.zig): headless a cpu one, a window the gpu one too; what an
    // enclosing heavy holds is not taken twice; held until this process exits
    const held = heavy.held_from(init.environ_map);
    _ = try heavy.acquire(io, heavy.lock_dir(init.environ_map), .{
        .cpu = !held.cpu,
        .gpu = !headless and !held.gpu,
        .first = !headless and !held.first,
    });
    if (float) try game_args.append(arena, "--quiet-window");
    const where = if (leftmost(io, arena)) |m|
        try std.fmt.allocPrint(arena, "move position {d} px {d} px", .{
            m[0] + @divTrunc(m[2] - try size_part(size, 0), 2),
            m[1] + @divTrunc(m[3] - try size_part(size, 1), 2),
        })
    else
        i3_center;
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

// x, y, w, h of the active monitor with the smallest x (xrandr --listactivemonitors lines
// like ` 1: +DP-2 1920/527x1080/296+0+0  DP-2`), null without xrandr
fn leftmost(io: Io, arena: std.mem.Allocator) ?[4]i32 {
    const r = std.process.run(arena, io, .{ .argv = &.{ "xrandr", "--listactivemonitors" } }) catch
        return null;
    return parse_leftmost(r.stdout);
}

fn parse_leftmost(text: []const u8) ?[4]i32 {
    var best: ?[4]i32 = null;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        while (words.next()) |w| {
            const m = parse_geometry(w) orelse continue;
            if (best == null or m[0] < best.?[0]) best = m;
        }
    }
    return best;
}

// `W/mmxH/mm+X+Y` to x, y, w, h
fn parse_geometry(w: []const u8) ?[4]i32 {
    const x_at = std.mem.indexOfScalar(u8, w, 'x') orelse return null;
    const plus = std.mem.indexOfScalar(u8, w, '+') orelse return null;
    const plus2 = std.mem.indexOfScalarPos(u8, w, plus + 1, '+') orelse return null;
    const slash1 = std.mem.indexOfScalar(u8, w[0..x_at], '/') orelse return null;
    const slash2 = std.mem.indexOfScalarPos(u8, w, x_at, '/') orelse return null;
    const width = std.fmt.parseInt(i32, w[0..slash1], 10) catch return null;
    const height = std.fmt.parseInt(i32, w[x_at + 1 .. slash2], 10) catch return null;
    const x = std.fmt.parseInt(i32, w[plus + 1 .. plus2], 10) catch return null;
    const y = std.fmt.parseInt(i32, w[plus2 + 1 ..], 10) catch return null;
    return .{ x, y, width, height };
}

// the w (0) or h (1) of a "W H" size
fn size_part(size: []const u8, i: usize) !i32 {
    var it = std.mem.tokenizeScalar(u8, size, ' ');
    if (i == 1) _ = it.next();
    return std.fmt.parseInt(i32, it.next() orelse return error.BadSize, 10);
}

test "the fd of the lock file closes on exec" {
    const io = std.testing.io;
    const linux = std.os.linux;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const f = try tmp.dir.createFile(io, "x.lock", .{});
    defer f.close(io);
    var buf: [std.fs.max_path_bytes]u8 = undefined;
    const link = try std.fmt.bufPrintSentinel(&buf, "/proc/self/fd/{d}", .{f.handle}, 0);
    var target: [std.fs.max_path_bytes]u8 = undefined;
    const n = linux.readlink(link, &target, target.len);
    _ = linux.fcntl(f.handle, linux.F.SETFD, 0);
    try std.testing.expectEqual(0, linux.fcntl(f.handle, linux.F.GETFD, 0));
    lock_fds_cloexec(target[0..n]);
    try std.testing.expectEqual(linux.FD_CLOEXEC, linux.fcntl(f.handle, linux.F.GETFD, 0));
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

// an i3 command; no i3 (another window manager): nothing happens
fn i3_run(io: Io, arena: std.mem.Allocator, cmd: []const u8) void {
    _ = std.process.run(arena, io, .{ .argv = &.{ "i3-msg", "-q", cmd } }) catch {};
}

// flock leaves the lock's fd open in everything it starts: the game would keep the lock minutes
// after the run. close-on-exec on those fds; this process still holds the lock until it exits.
fn lock_fds_cloexec(target: []const u8) void {
    const linux = std.os.linux;
    var buf: [std.fs.max_path_bytes]u8 = undefined;
    for (0..1024) |fd| {
        const link = std.fmt.bufPrintSentinel(&buf, "/proc/self/fd/{d}", .{fd}, 0) catch return;
        var out: [std.fs.max_path_bytes]u8 = undefined;
        const n: isize = @bitCast(linux.readlink(link, &out, out.len));
        if (n <= 0 or !std.mem.eql(u8, out[0..@intCast(n)], target)) continue;
        _ = linux.fcntl(@intCast(fd), linux.F.SETFD, linux.FD_CLOEXEC);
    }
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
    lock_fds_cloexec(lock_path);
    var child = try std.process.spawn(io, .{
        .argv = argv.items,
        .stdout = .{ .file = log },
        .stderr = .{ .file = log },
        .environ_map = env,
    });
    // a run that fails after the start (no connect, a broken talk) never leaves its game open
    errdefer child.kill(io);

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
