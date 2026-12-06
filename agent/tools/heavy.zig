//! heavy: the machine slots every heavy step holds while it runs

// heavy: the machine slots. Every heavy step (zig build, gate, blender, game runs, firefox)
// runs holding one of 8 cpu slots (a new one only while 8 GB are free); a game window also
// holds the one gpu slot. Each slot is a flock on a file in /tmp: rpg-heavy.lock is cpu slot 1
// (so `flock /tmp/rpg-heavy.lock` callers still count), rpg-heavy-2.lock to -8 the others,
// rpg-gpu.lock the gpu.
// usage: zig run agent/tools/heavy.zig -- [--gpu] <cmd> [args...]
//   waits for the first free cpu slot (a nonblocking flock over the 8 files, then a 100 ms
//   sleep and again: ten wakeups a second, no busy loop; a blocking flock cannot wait on
//   eight files at once), with --gpu then also the gpu slot (the cpu slot first, always in
//   that order, so two waiters can never hold one each and wait on the other), runs the
//   command and exits with its code (a signal: 128 + n). SIGTERM, SIGINT and SIGHUP go on to
//   the command. The slot fds close on exec (the command never keeps a slot after it ends)
//   and the command sees RPG_HEAVY_HELD (cpu, gpu): a tool run under heavy (ctl, judge)
//   takes only what it does not hold yet, so nesting never needs a second cpu slot.
//   --gpu takes a cpu slot too: the game and its build burn cpu as well.
// why: one lock made 5 lanes wait up to 40 minutes. Kept: no stress loads, one game window
// on the gpu at a time (the gpu crashed with two gpu loads, 2026-12-02).
const std = @import("std");
const Io = std.Io;
const linux = std.os.linux;

pub const cpu_slots = 8;
/// a new cpu slot waits while less memory is free (a heavy run crashed the machine, 2026-11-28)
pub const min_free_kib = 8 * 1024 * 1024;
pub const default_dir = "/tmp";
pub const dir_env = "RPG_HEAVY_DIR";
pub const held_env = "RPG_HEAVY_HELD";
const gpu_name = "rpg-gpu.lock";
/// where window_running looks (tests point it elsewhere: the user may be playing)
pub var proc_dir: []const u8 = "/proc";
const window_exe = "rpg";
const offscreen_env_line = "RPG_OFFSCREEN=";
const headless_arg = "--headless";
const poll_ms = 100;
const lock_ex_nb: i32 = 2 | 4;
const forwarded = [_]linux.SIG{ .TERM, .INT, .HUP };

/// The lock files, for tools that match a command against them (debt.zig).
pub const lock_names = [_][]const u8{
    "rpg-heavy.lock",   "rpg-heavy-2.lock", "rpg-heavy-3.lock", "rpg-heavy-4.lock",
    "rpg-heavy-5.lock", "rpg-heavy-6.lock", "rpg-heavy-7.lock", "rpg-heavy-8.lock",
    gpu_name,
};

pub const tool_path = "agent/tools/heavy.zig";

pub const Need = struct { cpu: bool = true, gpu: bool = false, first: bool = false };

/// The slots a process holds: files stay open (and flocked) until release or exit.
pub const Slots = struct {
    cpu: ?Io.File = null,
    gpu: ?Io.File = null,
    first: ?Io.File = null,
    cpu_index: usize = 0,

    pub fn holds_first(self: Slots) bool {
        return self.first != null or (self.cpu != null and self.cpu_index == 0);
    }

    pub fn release(self: *Slots, io: Io) void {
        if (self.gpu) |f| f.close(io);
        if (self.first) |f| f.close(io);
        if (self.cpu) |f| f.close(io);
        self.* = .{};
    }
};

/// What an enclosing heavy (or a tool that took the slots) already holds, from the env.
pub fn held_from(env: *const std.process.Environ.Map) Need {
    const text = env.get(held_env) orelse return .{ .cpu = false, .gpu = false };
    return .{
        .cpu = std.mem.indexOf(u8, text, "cpu") != null,
        .gpu = std.mem.indexOf(u8, text, "gpu") != null,
        .first = std.mem.indexOf(u8, text, "cpu1") != null,
    };
}

pub fn held_text(held: Need) []const u8 {
    if (held.first and held.gpu) return "cpu1,gpu";
    if (held.first) return "cpu1";
    if (held.cpu and held.gpu) return "cpu,gpu";
    if (held.cpu) return "cpu";
    if (held.gpu) return "gpu";
    return "";
}

pub fn lock_dir(env: *const std.process.Environ.Map) []const u8 {
    return env.get(dir_env) orelse default_dir;
}

fn open_slot(io: Io, dir: []const u8, name: []const u8) !Io.File {
    var buf: [std.fs.max_path_bytes]u8 = undefined;
    const path = try std.fmt.bufPrint(&buf, "{s}/{s}", .{ dir, name });
    const file = try Io.Dir.cwd().createFile(io, path, .{ .read = true, .truncate = false });
    _ = linux.fcntl(file.handle, linux.F.SETFD, linux.FD_CLOEXEC);
    return file;
}

/// One nonblocking pass over the files of a kind: the first free one, flocked, or null.
fn try_files(io: Io, dir: []const u8, names: []const []const u8) !?struct { Io.File, usize } {
    for (names, 0..) |name, i| {
        const file = try open_slot(io, dir, name);
        const rc = linux.flock(file.handle, lock_ex_nb);
        if (linux.errno(rc) == .SUCCESS) return .{ file, i };
        file.close(io);
    }
    return null;
}

/// The first free cpu slot (lowest number), or null when all are held.
pub fn try_cpu(io: Io, dir: []const u8) !?Slots {
    const got = try try_files(io, dir, lock_names[0..cpu_slots]) orelse return null;
    return .{ .cpu = got[0], .cpu_index = got[1] };
}

/// The gpu slot, or null when a window holds it.
pub fn try_gpu(io: Io, dir: []const u8) !?Io.File {
    const got = try try_files(io, dir, lock_names[cpu_slots..]) orelse return null;
    return got[0];
}

/// Waits (poll) until every needed slot is held, always in the order any cpu slot, cpu slot 1,
/// gpu: a window holds cpu slot 1 too, so it also excludes callers that only know the plain
/// flock on rpg-heavy.lock (lanes from before this tool), and no wait can close a cycle.
pub fn acquire(io: Io, dir: []const u8, need: Need) !Slots {
    var slots: Slots = .{};
    errdefer slots.release(io);
    while (need.cpu and slots.cpu == null) {
        if (window_running(io, proc_dir)) {
            try nap(io);
            continue;
        }
        if (free_kib(io) < min_free_kib) {
            try nap(io);
            continue;
        }
        if (try try_cpu(io, dir)) |got| slots = got else try nap(io);
    }
    while (need.first and !slots.holds_first()) {
        if (try try_files(io, dir, lock_names[0..1])) |got| slots.first = got[0] else try nap(io);
    }
    while (need.gpu and slots.gpu == null) {
        if (try try_gpu(io, dir)) |file| slots.gpu = file else try nap(io);
    }
    return slots;
}

/// A game window runs: a process whose argv0 is rpg, with no --headless argument and no
/// RPG_OFFSCREEN in its environment (a window of a test or the user's play: the user's play is
/// not started through heavy, so no slot shows it). Unreadable /proc entries (other users,
/// processes gone) count as no window.
pub fn window_running(io: Io, root: []const u8) bool {
    var dir = Io.Dir.cwd().openDir(io, root, .{ .iterate = true }) catch return false;
    defer dir.close(io);
    var it = dir.iterate();
    while (it.next(io) catch return false) |entry| {
        if (entry.kind != .directory) continue;
        if (!std.ascii.isDigit(entry.name[0])) continue;
        if (is_window(io, dir, entry.name)) return true;
    }
    return false;
}

fn is_window(io: Io, proc: Io.Dir, pid: []const u8) bool {
    var path_buf: [64]u8 = undefined;
    var text: [4096]u8 = undefined;
    const cmd_path = std.fmt.bufPrint(&path_buf, "{s}/cmdline", .{pid}) catch return false;
    const cmdline = proc.readFile(io, cmd_path, &text) catch return false;
    var args = std.mem.splitScalar(u8, cmdline, 0);
    const exe = args.next() orelse return false;
    if (!std.mem.eql(u8, std.fs.path.basename(exe), window_exe)) return false;
    while (args.next()) |arg| if (std.mem.eql(u8, arg, headless_arg)) return false;
    const env_path = std.fmt.bufPrint(&path_buf, "{s}/environ", .{pid}) catch return false;
    var env_text: [65536]u8 = undefined;
    const env = proc.readFile(io, env_path, &env_text) catch return true;
    var vars = std.mem.splitScalar(u8, env, 0);
    while (vars.next()) |v| if (std.mem.startsWith(u8, v, offscreen_env_line)) return false;
    return true;
}

/// MemAvailable from /proc/meminfo in KiB; unreadable counts as plenty (never blocks forever).
fn free_kib(io: Io) u64 {
    var buf: [4096]u8 = undefined;
    const text = Io.Dir.cwd().readFile(io, "/proc/meminfo", &buf) catch return std.math.maxInt(u64);
    return mem_available(text) orelse std.math.maxInt(u64);
}

pub fn mem_available(text: []const u8) ?u64 {
    const key = "MemAvailable:";
    const at = std.mem.indexOf(u8, text, key) orelse return null;
    var it = std.mem.tokenizeScalar(u8, text[at + key.len ..], ' ');
    return std.fmt.parseInt(u64, it.next() orelse return null, 10) catch null;
}

test "MemAvailable parses in KiB, a missing line is null" {
    const text = "MemTotal:       65000000 kB\nMemAvailable:   52428800 kB\n";
    try std.testing.expectEqual(@as(?u64, 52428800), mem_available(text));
    try std.testing.expectEqual(@as(?u64, null), mem_available("MemTotal: 1 kB\n"));
}

fn nap(io: Io) !void {
    try io.sleep(.fromMilliseconds(poll_ms), .awake);
}

var child_pid: std.atomic.Value(linux.pid_t) = .init(0);

fn forward(sig: linux.SIG) callconv(.c) void {
    const pid = child_pid.load(.acquire);
    if (pid > 0) _ = linux.kill(pid, sig);
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(arena);
    var at: usize = 1;
    var need: Need = .{};
    if (at < argv.len and std.mem.eql(u8, argv[at], "--gpu")) {
        need.gpu = true;
        at += 1;
    }
    if (at >= argv.len) {
        std.debug.print("usage: heavy [--gpu] <cmd> [args...]\n", .{});
        std.process.exit(2);
    }

    const held = held_from(init.environ_map);
    const dir = lock_dir(init.environ_map);
    var slots = try acquire(io, dir, .{
        .cpu = !held.cpu,
        .gpu = need.gpu and !held.gpu,
        .first = need.gpu and !held.first,
    });
    defer slots.release(io);

    var env = try init.environ_map.clone(arena);
    const now: Need = .{
        .cpu = true,
        .gpu = held.gpu or need.gpu,
        .first = held.first or slots.holds_first(),
    };
    try env.put(held_env, held_text(now));

    var child = try std.process.spawn(io, .{ .argv = argv[at..], .environ_map = &env });
    child_pid.store(child.id.?, .release);
    for (forwarded) |sig| {
        const action: linux.Sigaction = .{
            .handler = .{ .handler = forward },
            .mask = linux.sigemptyset(),
            .flags = 0,
        };
        _ = linux.sigaction(sig, &action, null);
    }
    const term = try child.wait(io);
    slots.release(io);
    switch (term) {
        .exited => |code| std.process.exit(code),
        .signal => |sig| std.process.exit(128 +% @as(u8, @truncate(@backingInt(sig)))),
        else => std.process.exit(255),
    }
}

fn tmp_dir_path(tmp: *std.testing.TmpDir, buf: []u8) ![]const u8 {
    const n = try tmp.dir.realPathFile(std.testing.io, ".", buf);
    return buf[0..n];
}

test "every free mask of the cpu slots picks the lowest free one, none when all are held" {
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var buf: [std.fs.max_path_bytes]u8 = undefined;
    const dir = try tmp_dir_path(&tmp, &buf);

    var mask: u16 = 0;
    while (mask < 1 << cpu_slots) : (mask += 1) {
        var holders: [cpu_slots]?Io.File = @splat(null);
        for (&holders, 0..) |*h, i| {
            if (mask >> @intCast(i) & 1 == 0) continue;
            h.* = (try try_files(io, dir, lock_names[i..][0..1])).?[0];
        }
        const want: ?usize = if (mask == (1 << cpu_slots) - 1) null else @ctz(~mask);
        var got = try try_cpu(io, dir);
        try std.testing.expectEqual(want, if (got) |g| g.cpu_index else null);
        if (got) |*g| g.release(io);
        for (&holders) |*h| if (h.*) |f| f.close(io);
    }
}

test "five holders: the fifth waits, a freed slot is taken, one gpu window only" {
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var buf: [std.fs.max_path_bytes]u8 = undefined;
    const dir = try tmp_dir_path(&tmp, &buf);

    var holders: [cpu_slots]Slots = undefined;
    for (&holders, 0..) |*h, i| {
        h.* = (try try_cpu(io, dir)).?;
        try std.testing.expectEqual(i, h.cpu_index);
    }
    try std.testing.expect(try try_cpu(io, dir) == null);

    holders[2].release(io);
    var fifth = (try try_cpu(io, dir)).?;
    try std.testing.expectEqual(2, fifth.cpu_index);
    try std.testing.expect(try try_cpu(io, dir) == null);
    fifth.release(io);

    var first_window = (try try_gpu(io, dir)).?;
    try std.testing.expect(try try_gpu(io, dir) == null);
    try std.testing.expect(try try_gpu(io, dir) == null);
    first_window.close(io);
    var second_window = (try try_gpu(io, dir)).?;
    second_window.close(io);
    for (&holders) |*h| h.release(io);
}

test "a waiter in acquire takes the slot the moment it frees" {
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var buf: [std.fs.max_path_bytes]u8 = undefined;
    const dir = try tmp_dir_path(&tmp, &buf);

    proc_dir = "/nonexistent";
    defer proc_dir = "/proc";
    var holders: [cpu_slots]Slots = undefined;
    for (&holders) |*h| h.* = (try try_cpu(io, dir)).?;
    const Waiter = struct {
        fn run(t_io: Io, d: []const u8, out: *usize) void {
            var s = acquire(t_io, d, .{ .gpu = true }) catch return;
            out.* = s.cpu_index + 1;
            s.release(t_io);
        }
    };
    var got: usize = 0;
    const thread = try std.Thread.spawn(.{}, Waiter.run, .{ io, dir, &got });
    try io.sleep(.fromMilliseconds(3 * poll_ms), .awake);
    try std.testing.expectEqual(0, got);
    holders[1].release(io);
    thread.join();
    try std.testing.expectEqual(2, got);
    for (&holders) |*h| h.release(io);
}

test "the slot fds close on exec and an old flock caller holds slot one" {
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var buf: [std.fs.max_path_bytes]u8 = undefined;
    const dir = try tmp_dir_path(&tmp, &buf);

    var slots = (try try_cpu(io, dir)).?;
    defer slots.release(io);
    const flags = linux.fcntl(slots.cpu.?.handle, linux.F.GETFD, 0);
    try std.testing.expect(flags & linux.FD_CLOEXEC != 0);

    const path = try std.fmt.allocPrint(std.testing.allocator, "{s}/{s}", .{ dir, lock_names[0] });
    defer std.testing.allocator.free(path);
    const old = try Io.Dir.cwd().createFile(io, path, .{ .truncate = false });
    defer old.close(io);
    try std.testing.expect(linux.errno(linux.flock(old.handle, lock_ex_nb)) != .SUCCESS);
}

test {
    std.testing.refAllDecls(@This());
}

test "a window holds cpu slot one too: an old plain flock caller and a window exclude each other" {
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var buf: [std.fs.max_path_bytes]u8 = undefined;
    const dir = try tmp_dir_path(&tmp, &buf);

    var other = (try try_cpu(io, dir)).?;
    var cpu_two = (try try_cpu(io, dir)).?;
    try std.testing.expectEqual(1, cpu_two.cpu_index);
    try std.testing.expect(try try_files(io, dir, lock_names[0..1]) == null);
    other.release(io);

    proc_dir = "/nonexistent";
    defer proc_dir = "/proc";
    var window = try acquire(io, dir, .{ .cpu = false, .gpu = true, .first = true });
    try std.testing.expect(window.holds_first());
    try std.testing.expect(try try_files(io, dir, lock_names[0..1]) == null);
    try std.testing.expect(try try_gpu(io, dir) == null);
    window.release(io);
    cpu_two.release(io);

    var plain = (try try_files(io, dir, lock_names[0..1])).?[0];
    try std.testing.expect(try try_files(io, dir, lock_names[0..1]) == null);
    plain.close(io);
}

test "a window is an rpg process without --headless and without RPG_OFFSCREEN" {
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var buf: [std.fs.max_path_bytes]u8 = undefined;
    const proc = try tmp_dir_path(&tmp, &buf);

    try std.testing.expect(!window_running(io, proc));
    const fakes = [_]struct { pid: []const u8, cmd: []const u8, env: []const u8, window: bool }{
        .{ .pid = "11", .cmd = "./rpg\x00--headless\x00", .env = "A=1\x00", .window = false },
        .{ .pid = "12", .cmd = "./rpg\x00", .env = "RPG_OFFSCREEN=1\x00", .window = false },
        .{ .pid = "13", .cmd = "zig\x00build\x00run\x00", .env = "", .window = false },
        .{ .pid = "14", .cmd = "/x/rpg-lanes/rpgx\x00", .env = "", .window = false },
        .{ .pid = "15", .cmd = "/h/rpg/./rpg\x00--ctl\x00", .env = "A=1\x00", .window = true },
    };
    for (fakes) |f| {
        try tmp.dir.createDirPath(io, f.pid);
        var sub = try tmp.dir.openDir(io, f.pid, .{});
        defer sub.close(io);
        try sub.writeFile(io, .{ .sub_path = "cmdline", .data = f.cmd });
        try sub.writeFile(io, .{ .sub_path = "environ", .data = f.env });
        try std.testing.expectEqual(f.window, window_running(io, proc));
        if (f.window) {
            try sub.writeFile(io, .{ .sub_path = "cmdline", .data = "sleep\x001\x00" });
            try std.testing.expect(!window_running(io, proc));
        }
    }
}
