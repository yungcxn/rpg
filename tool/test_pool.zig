//! build step: a test binary's tests over many processes, the slowest first; silent when green

const std = @import("std");
const Message = std.zig.Server.Message;

const usage =
    \\usage: test_pool <test binary> --times=<file> [--only=<part of a name>[,<another>]..]
    \\       [--limit=<seconds>] [--workers=<n>] [--green=<file>]
    \\  each process is the binary itself under the protocol zig build speaks to it, so a crash
    \\  ends one test. --times: the last run's time a test, read for the order and written again.
    \\  --only: the tests with one of these in their name, what they print shown, their times too
    \\  --limit: a test still running after that many seconds is ended and failed (120)
    \\  --workers: at most so many processes, for tests that take every core themselves
    \\  --green: the hashes of the binaries that passed whole; one of them again runs nothing. Only
    \\  for tests that read no file: the binary is all they depend on
    \\
;

// a process more has to save at least this much
const worker_least_ns = 200 * std.time.ns_per_ms;
// a test nobody has timed yet
const unknown_ns = 50 * std.time.ns_per_ms;

const Test = struct {
    name: []const u8,
    index: u32,
    ns: u64,

    fn slower(_: void, a: Test, b: Test) bool {
        return a.ns > b.ns;
    }
};

const Pool = struct {
    io: std.Io,
    gpa: std.mem.Allocator,
    binary: []const u8,
    tests: []Test,
    shows_all: bool,
    limit: std.Io.Timeout,
    next: std.atomic.Value(usize) = .init(0),
    lock: std.Io.Mutex = .init,
    out: *std.Io.Writer,
    passed: usize = 0,
    skipped: usize = 0,
    failed: usize = 0,

    fn take(pool: *Pool) ?*Test {
        const at = pool.next.fetchAdd(1, .monotonic);
        return if (at < pool.tests.len) &pool.tests[at] else null;
    }

    fn told(pool: *Pool, name: []const u8, how: []const u8, printed: []const u8) !void {
        try pool.out.print("{s}: {s}\n", .{ name, how });
        const text = std.mem.trim(u8, printed, "\n");
        if (text.len > 0) try pool.out.print("{s}\n", .{text});
    }

    fn count(
        pool: *Pool,
        one: *const Test,
        flags: Message.TestResults.Flags,
        printed: []const u8,
    ) !void {
        pool.lock.lockUncancelable(pool.io);
        defer pool.lock.unlock(pool.io);
        if (broken(flags)) |how| {
            pool.failed += 1;
            return pool.told(one.name, how, printed);
        }
        switch (flags.status) {
            .pass => pool.passed += 1,
            .skip => pool.skipped += 1,
            .fail => unreachable,
        }
        if (!pool.shows_all) return;
        var how_buf: [64]u8 = undefined;
        const seconds = @as(f64, @floatFromInt(one.ns)) / std.time.ns_per_s;
        const how = try std.fmt.bufPrint(&how_buf, "{t}, {d:.2} s", .{ flags.status, seconds });
        try pool.told(one.name, how, printed);
    }

    fn broken(flags: Message.TestResults.Flags) ?[]const u8 {
        if (flags.status == .fail) return "failed";
        if (flags.leak_count > 0) return "leaked memory";
        return if (flags.log_err_count > 0) "logged an error" else null;
    }

    fn ended(
        pool: *Pool,
        one: *const Test,
        how: []const u8,
        printed: []const u8,
    ) !void {
        pool.lock.lockUncancelable(pool.io);
        defer pool.lock.unlock(pool.io);
        pool.failed += 1;
        try pool.told(one.name, how, printed);
    }
};

// one process of the test binary, spoken to over its stdin and stdout
const Worker = struct {
    io: std.Io,
    child: std.process.Child,
    reader_buf: std.Io.File.MultiReader.Buffer(2),
    reader: std.Io.File.MultiReader,
    stdin_buf: [256]u8,
    stdin: std.Io.File.Writer,

    fn start(worker: *Worker, io: std.Io, gpa: std.mem.Allocator, binary: []const u8) !void {
        worker.io = io;
        worker.child = try std.process.spawn(io, .{
            .argv = &.{ binary, "--listen=-", "--cache-dir=.zig-cache", "--seed=0x1" },
            .stdin = .pipe,
            .stdout = .pipe,
            .stderr = .pipe,
        });
        const pipes = [_]std.Io.File{ worker.child.stdout.?, worker.child.stderr.? };
        worker.reader.init(gpa, io, worker.reader_buf.toStreams(), &pipes);
        worker.stdin = worker.child.stdin.?.writerStreaming(io, &worker.stdin_buf);
    }

    fn client(worker: *Worker) std.zig.Client {
        return .{ .in = worker.reader.reader(0), .out = &worker.stdin.interface };
    }

    fn receive(worker: *Worker, tag: Message.Tag, until: std.Io.Timeout) ![]const u8 {
        var spoken = worker.client();
        while (true) {
            const header = try spoken.receiveMessageWithMultiReader(&worker.reader, until);
            const body = try spoken.in.take(header.bytes_len);
            if (header.tag == tag) return body;
        }
    }

    fn run(worker: *Worker, index: u32, limit: std.Io.Timeout) !Message.TestResults.Flags {
        try worker.client().serveRunTest(index);
        const body = try worker.receive(.test_results, limit.toDeadline(worker.io));
        return std.mem.bytesToValue(Message.TestResults, body).flags;
    }

    fn printed(worker: *Worker) *std.Io.Reader {
        return worker.reader.reader(1);
    }

    // what a test printed may come after its result: until nothing has for a while
    fn hear_out(worker: *Worker) !void {
        const quiet: std.Io.Timeout = .{ .duration = .{
            .raw = .fromMilliseconds(30),
            .clock = .awake,
        } };
        while (worker.reader.fill(64, quiet)) |_| {} else |err| switch (err) {
            error.Timeout, error.EndOfStream => {},
            else => return err,
        }
    }

    // after a crash: all it still had to say, and how it ended
    fn end(worker: *Worker) !std.process.Child.Term {
        while (worker.reader.fill(64, .none)) |_| {} else |err| switch (err) {
            error.EndOfStream => {},
            else => return err,
        }
        return worker.child.wait(worker.io);
    }

    fn stop(worker: *Worker) void {
        worker.child.kill(worker.io);
        worker.reader.deinit();
    }
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    var binary: ?[]const u8 = null;
    var times_path: ?[]const u8 = null;
    var only: []const u8 = "";
    var limit_s: u32 = 120;
    var most: usize = std.math.maxInt(usize);
    var green_path: ?[]const u8 = null;
    for (args[1..]) |arg| {
        if (std.mem.cutPrefix(u8, arg, "--times=")) |path| {
            times_path = path;
        } else if (std.mem.cutPrefix(u8, arg, "--only=")) |parts| {
            only = parts;
        } else if (std.mem.cutPrefix(u8, arg, "--limit=")) |seconds| {
            limit_s = try std.fmt.parseInt(u32, seconds, 10);
        } else if (std.mem.cutPrefix(u8, arg, "--workers=")) |count| {
            most = try std.fmt.parseInt(usize, count, 10);
        } else if (std.mem.cutPrefix(u8, arg, "--green=")) |path| {
            green_path = path;
        } else if (binary == null) {
            binary = arg;
        } else return error.Usage;
    }
    if (binary == null or times_path == null) {
        std.debug.print("{s}", .{usage});
        return error.Usage;
    }

    const cwd = std.Io.Dir.cwd();
    var green: Green = .{};
    if (green_path) |path| {
        green = try .read(io, arena, cwd, path, binary.?);
        if (green.holds()) return;
    }
    const known = cwd.readFileAlloc(io, times_path.?, arena, .unlimited) catch "";
    var times = try read_times(arena, known);
    const tests = try list(io, init.gpa, arena, binary.?, only, times);
    if (tests.len == 0 and only.len > 0) {
        std.debug.print("no test has \"{s}\" in its name\n", .{only});
        return error.NoTest;
    }
    std.mem.sort(Test, tests, {}, Test.slower);

    var out_buf: [4096]u8 = undefined;
    var stderr = std.Io.File.stderr().writerStreaming(io, &out_buf);
    var pool: Pool = .{
        .io = io,
        .gpa = init.gpa,
        .binary = binary.?,
        .tests = tests,
        .shows_all = only.len > 0,
        .limit = .{ .duration = .{ .raw = .fromSeconds(limit_s), .clock = .awake } },
        .out = &stderr.interface,
    };
    const count = workers(tests, @min(most, try std.Thread.getCpuCount()));
    const threads = try arena.alloc(std.Thread, count);
    const results = try arena.alloc(anyerror!void, count);
    for (threads, results) |*thread, *result|
        thread.* = try std.Thread.spawn(.{}, work, .{ &pool, result });
    for (threads) |thread| thread.join();
    for (results) |result| try result;

    if (pool.failed > 0 or pool.shows_all) try pool.out.print(
        "{d} passed, {d} skipped, {d} failed\n",
        .{ pool.passed, pool.skipped, pool.failed },
    );
    try pool.out.flush();
    for (tests) |one| try times.put(arena, one.name, one.ns);
    try write_times(io, cwd, times_path.?, times);
    if (pool.failed > 0) std.process.exit(1);
    if (green_path) |path| if (only.len == 0) try green.write(io, arena, cwd, path);
}

// the binaries that passed whole, a hash a line, the newest first
const Green = struct {
    known: []const u8 = "",
    own: [hex_len]u8 = undefined,

    const hex_len = 2 * std.crypto.hash.Blake3.digest_length;
    const kept_most = 32;

    fn read(
        io: std.Io,
        arena: std.mem.Allocator,
        dir: std.Io.Dir,
        path: []const u8,
        binary: []const u8,
    ) !Green {
        const bytes = try dir.readFileAlloc(io, binary, arena, .unlimited);
        var digest: [std.crypto.hash.Blake3.digest_length]u8 = undefined;
        std.crypto.hash.Blake3.hash(bytes, &digest, .{});
        return .{
            .known = dir.readFileAlloc(io, path, arena, .unlimited) catch "",
            .own = std.fmt.bytesToHex(digest, .lower),
        };
    }

    fn holds(green: *const Green) bool {
        var lines = std.mem.tokenizeScalar(u8, green.known, '\n');
        while (lines.next()) |line| if (std.mem.eql(u8, line, &green.own)) return true;
        return false;
    }

    fn write(
        green: *const Green,
        io: std.Io,
        arena: std.mem.Allocator,
        dir: std.Io.Dir,
        path: []const u8,
    ) !void {
        try dir.createDirPath(io, std.fs.path.dirname(path) orelse ".");
        const older = green.known[0..@min(green.known.len, (kept_most - 1) * (hex_len + 1))];
        const text = try std.mem.concat(arena, u8, &.{ &green.own, "\n", older });
        try dir.writeFile(io, .{ .sub_path = path, .data = text });
    }
};

fn work(pool: *Pool, result: *anyerror!void) void {
    result.* = run_tests(pool);
}

fn run_tests(pool: *Pool) !void {
    var one = pool.take() orelse return;
    while (true) {
        var worker: Worker = undefined;
        try worker.start(pool.io, pool.gpa, pool.binary);
        defer worker.stop();
        while (true) {
            const start = std.Io.Clock.awake.now(pool.io);
            const flags = worker.run(one.index, pool.limit) catch |err| switch (err) {
                error.EndOfStream, error.WriteFailed, error.Timeout => {
                    one.ns = @intCast(start.untilNow(pool.io, .awake).nanoseconds);
                    var how_buf: [64]u8 = undefined;
                    const how = if (err == error.Timeout)
                        "never ended, stopped"
                    else
                        try std.fmt.bufPrint(&how_buf, "crashed, {any}", .{try worker.end()});
                    try pool.ended(one, how, worker.printed().buffered());
                    one = pool.take() orelse return;
                    break;
                },
                else => return err,
            };
            one.ns = @intCast(start.untilNow(pool.io, .awake).nanoseconds);
            if (pool.shows_all or flags.status == .fail) try worker.hear_out();
            try pool.count(one, flags, worker.printed().buffered());
            worker.printed().tossBuffered();
            one = pool.take() orelse return;
        }
    }
}

// as many processes as the tests keep busy: a file of quick tests has one
fn workers(tests: []const Test, cpus: usize) usize {
    var total: u64 = 0;
    for (tests) |one| total += one.ns;
    const wanted: usize = @intCast(total / worker_least_ns + 1);
    return @min(wanted, cpus, tests.len);
}

fn list(
    io: std.Io,
    gpa: std.mem.Allocator,
    arena: std.mem.Allocator,
    binary: []const u8,
    only: []const u8,
    times: Times,
) ![]Test {
    var worker: Worker = undefined;
    try worker.start(io, gpa, binary);
    defer worker.stop();
    try worker.client().serveBodylessMessage(.query_test_metadata);
    var body: std.Io.Reader = .fixed(try worker.receive(.test_metadata, .none));
    const head = try body.takeStruct(Message.TestMetadata, .little);
    const names = try body.readSliceEndianAlloc(arena, u32, head.tests_len, .little);
    // the panic messages expected, none here
    try body.discardAll(head.tests_len * @sizeOf(u32));
    const text = try arena.dupe(u8, try body.take(head.string_bytes_len));
    var tests: std.ArrayList(Test) = .empty;
    for (names, 0..) |at, index| {
        const name = std.mem.sliceTo(text[at..], 0);
        if (!named(name, only)) continue;
        try tests.append(arena, .{
            .name = name,
            .index = @intCast(index),
            .ns = times.get(name) orelse unknown_ns,
        });
    }
    return tests.items;
}

fn named(name: []const u8, only: []const u8) bool {
    if (only.len == 0) return true;
    var parts = std.mem.tokenizeScalar(u8, only, ',');
    while (parts.next()) |part| if (std.mem.indexOf(u8, name, part) != null) return true;
    return false;
}

const Times = std.StringArrayHashMapUnmanaged(u64);

// a line a test: its microseconds, a tab, its name
fn read_times(arena: std.mem.Allocator, text: []const u8) !Times {
    var times: Times = .empty;
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |line| {
        const micros, const name = std.mem.cutScalar(u8, line, '\t') orelse continue;
        const us = std.fmt.parseInt(u64, micros, 10) catch continue;
        try times.put(arena, name, us * std.time.ns_per_us);
    }
    return times;
}

fn write_times(io: std.Io, cwd: std.Io.Dir, path: []const u8, times: Times) !void {
    try cwd.createDirPath(io, std.fs.path.dirname(path) orelse ".");
    const file = try cwd.createFile(io, path, .{});
    defer file.close(io);
    var buf: [4096]u8 = undefined;
    var writer = file.writerStreaming(io, &buf);
    for (times.keys(), times.values()) |name, ns|
        try writer.interface.print("{d}\t{s}\n", .{ ns / std.time.ns_per_us, name });
    try writer.interface.flush();
}

test "a test is named by any of the parts, by all without one" {
    try std.testing.expect(named("a.test.iron: held", ""));
    try std.testing.expect(named("a.test.iron: held", "saber: ,iron: "));
    try std.testing.expect(!named("a.test.iron: held", "saber: ,moon"));
}

test "quick tests share one process, slow ones have each their own, never more than cpus" {
    const quick: [40]Test = @splat(.{ .name = "q", .index = 0, .ns = std.time.ns_per_ms });
    try std.testing.expectEqual(1, workers(&quick, 20));
    const slow: [40]Test = @splat(.{ .name = "s", .index = 0, .ns = std.time.ns_per_s });
    try std.testing.expectEqual(20, workers(&slow, 20));
    try std.testing.expectEqual(3, workers(slow[0..3], 20));
    try std.testing.expectEqual(0, workers(&.{}, 20));
}

test "times are read as written, a broken line left out" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const times = try read_times(arena, "1500\ta.test.one: tab\nbroken\n x\ty\n7\tb\n");
    try std.testing.expectEqual(2, times.count());
    try std.testing.expectEqual(1500 * std.time.ns_per_us, times.get("a.test.one: tab").?);

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    try write_times(std.testing.io, tmp.dir, "times/game.txt", times);
    const text = try tmp.dir.readFileAlloc(std.testing.io, "times/game.txt", arena, .unlimited);
    try std.testing.expectEqualStrings("1500\ta.test.one: tab\n7\tb\n", text);
}

test "a binary that passed is known until a byte of it changes" {
    const t = std.testing;
    var tmp = t.tmpDir(.{});
    defer tmp.cleanup();
    var arena_state = std.heap.ArenaAllocator.init(t.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    for (0..2 * Green.kept_most) |i| {
        const binary = [_]u8{ 'a', @intCast(i) };
        try tmp.dir.writeFile(t.io, .{ .sub_path = "bin", .data = &binary });
        const fresh = try Green.read(t.io, arena, tmp.dir, "green", "bin");
        try t.expect(!fresh.holds());
        try fresh.write(t.io, arena, tmp.dir, "green");
        const again = try Green.read(t.io, arena, tmp.dir, "green", "bin");
        try t.expect(again.holds());
        try t.expect(again.known.len <= Green.kept_most * (Green.hex_len + 1));
    }
}
