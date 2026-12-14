//! the game's analysis time per declaration from the compiler's time report; fails past a limit

// one slow comptime decl was the whole compile twice (the texels views, kb/perf.txt
// 2026-12-06); the gate runs this so the next one fails at once
const std = @import("std");
const shell = @import("shell.zig");

const usage =
    \\usage: zig run agent/tools/decls.zig -- [--max-ms n] [--top n]
    \\  runs the rpg compile line of zig build check --verbose again alone (fresh cache dir: a
    \\  cache hit reports nothing, no binary, --time-report over --listen=-) and prints the top
    \\  slowest decls; exit 1 when one passes --max-ms (2000)
    \\
;

const cache_dir = ".zig-cache-decls";
const default_max_ms = 2000;

pub const Decl = struct { name: []const u8, file: []const u8, sema_ns: u64 };
pub const Report = struct { sema_ns: u64, decls: []Decl };

pub fn main(init: std.process.Init) !void {
    run(init) catch |err| return shell.end(err, usage);
}

fn run(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.arena.allocator();
    const args = try init.minimal.args.toSlice(gpa);
    if (shell.asks_help(args)) return error.Help;
    var max_ms: u64 = default_max_ms;
    var top: usize = 12;
    var i: usize = 1;
    while (i + 1 < args.len) : (i += 2) {
        const n = std.fmt.parseInt(u64, args[i + 1], 10) catch return error.Usage;
        if (std.mem.eql(u8, args[i], "--max-ms")) {
            max_ms = n;
        } else if (std.mem.eql(u8, args[i], "--top")) {
            top = n;
        } else return error.Usage;
    }

    const check = [_][]const u8{ "zig", "build", "check", "--verbose" };
    const verbose = try std.process.run(gpa, io, .{ .argv = &check });
    if (verbose.term != .exited or verbose.term.exited != 0) {
        std.debug.print("{s}\n", .{verbose.stderr});
        return error.BuildCheck;
    }
    const line = compile_line(verbose.stderr) orelse return error.NoCompileLine;
    const cmd = try retarget(gpa, line);

    const cwd = std.Io.Dir.cwd();
    cwd.deleteTree(io, cache_dir) catch {};
    try cwd.createDirPath(io, cache_dir);
    const msg_path = cache_dir ++ "/update_exit";
    const update_exit = [_]u8{1} ++ @as([15]u8, @splat(0));
    try cwd.writeFile(io, .{ .sub_path = msg_path, .data = &update_exit });
    var argv: std.ArrayList([]const u8) = .empty;
    try argv.appendSlice(gpa, &.{ "sh", "-c", "exec \"$@\" < " ++ msg_path, "sh" });
    try argv.appendSlice(gpa, try shell.argv(gpa, cmd));
    const r = try std.process.run(gpa, io, .{
        .argv = argv.items,
        .stdout_limit = .limited(64 << 20),
    });
    const rep = try parse(gpa, r.stdout) orelse {
        std.debug.print("no time report: {s}\n", .{r.stderr});
        return error.NoReport;
    };
    std.mem.sort(Decl, rep.decls, {}, slower);

    var buf: [4096]u8 = undefined;
    var w = std.Io.File.stdout().writerStreaming(io, &buf);
    const out = &w.interface;
    const sema_ms = rep.sema_ns / std.time.ns_per_ms;
    try out.print("sema {d} ms; slowest decls (limit {d} ms):\n", .{ sema_ms, max_ms });
    for (rep.decls[0..@min(top, rep.decls.len)]) |d| {
        try out.print("{d:>7} ms {s} {s}\n", .{ d.sema_ns / std.time.ns_per_ms, d.file, d.name });
    }
    const over = over_limit(rep.decls, max_ms);
    if (over > 0) try out.print(
        "decls: {d} over {d} ms: move that comptime to a tools/ step\n",
        .{ over, max_ms },
    );
    try out.flush();
    if (over > 0) return error.Failed;
}

fn slower(_: void, a: Decl, b: Decl) bool {
    return a.sema_ns > b.sema_ns;
}

pub fn over_limit(decls: []const Decl, max_ms: u64) usize {
    var n: usize = 0;
    for (decls) |d| n += @intFromBool(d.sema_ns > max_ms * std.time.ns_per_ms);
    return n;
}

pub fn compile_line(verbose: []const u8) ?[]const u8 {
    var lines = std.mem.splitScalar(u8, verbose, '\n');
    while (lines.next()) |l| {
        if (std.mem.indexOf(u8, l, " build-exe ") != null and
            std.mem.indexOf(u8, l, "-Mroot=src/game/main.zig") != null and
            std.mem.indexOf(u8, l, "--name rpg ") != null)
        {
            const exe = std.mem.indexOf(u8, l, " build-exe ").?;
            return l[if (std.mem.lastIndexOfScalar(u8, l[0..exe], ' ')) |sp| sp + 1 else 0..];
        }
    }
    return null;
}

/// the line with its own cache dir, no binary and the time report
pub fn retarget(gpa: std.mem.Allocator, line: []const u8) ![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    var words = std.mem.tokenizeScalar(u8, line, ' ');
    while (words.next()) |word| {
        if (std.mem.eql(u8, word, "--cache-dir")) {
            _ = words.next() orelse return error.Usage;
            try out.appendSlice(gpa, "--cache-dir " ++ cache_dir ++ " ");
            continue;
        }
        try out.appendSlice(gpa, word);
        try out.append(gpa, ' ');
    }
    try out.appendSlice(gpa, "-fno-emit-bin --time-report");
    return out.toOwnedSlice(gpa);
}

/// the time report out of a --listen=- message stream, null when there is none
pub fn parse(gpa: std.mem.Allocator, stream: []const u8) !?Report {
    var at: usize = 0;
    while (at + 8 <= stream.len) {
        const tag = std.mem.readInt(u32, stream[at..][0..4], .little);
        const len = std.mem.readInt(u32, stream[at + 4 ..][0..4], .little);
        if (at + 8 + len > stream.len) return error.Truncated;
        const body = stream[at + 8 ..][0..len];
        at += 8 + len;
        if (tag == @backingInt(std.zig.Server.Message.Tag.time_report)) return try report_of(
            gpa,
            body,
        );
    }
    return null;
}

// what follows each decl's name in a time report (std has no type: Build/abi.zig documents
// it without sema_count, lib/build-web/time_report.zig reads it by offsets)
const DeclRecord = extern struct {
    file: u32 align(1),
    sema_count: u32 align(1),
    sema_ns: u64 align(1),
    codegen_ns: u64 align(1),
    link_ns: u64 align(1),
};

comptime {
    std.debug.assert(@sizeOf(DeclRecord) == 32);
}

fn report_of(gpa: std.mem.Allocator, body: []const u8) !Report {
    const Head = std.zig.Server.Message.TimeReport;
    if (body.len < @sizeOf(Head)) return error.Truncated;
    const head: Head = std.mem.bytesToValue(Head, body[0..@sizeOf(Head)]);
    var at: usize = @sizeOf(Head) + head.llvm_pass_timings_len;
    const files = try gpa.alloc([]const u8, head.files_len);
    for (files) |*file| {
        const end = std.mem.indexOfScalarPos(u8, body, at, 0) orelse return error.Truncated;
        file.* = body[at..end];
        at = end + 1;
    }
    const decls = try gpa.alloc(Decl, head.decls_len);
    for (decls) |*decl| {
        const end = std.mem.indexOfScalarPos(u8, body, at, 0) orelse return error.Truncated;
        if (end + 1 + @sizeOf(DeclRecord) > body.len) return error.Truncated;
        const record = std.mem.bytesToValue(DeclRecord, body[end + 1 ..][0..@sizeOf(DeclRecord)]);
        decl.* = .{
            .name = body[at..end],
            .file = if (record.file < files.len) files[record.file] else "?",
            .sema_ns = record.sema_ns,
        };
        at = end + 1 + @sizeOf(DeclRecord);
    }
    return .{ .sema_ns = head.stats.cpu_ns_sema, .decls = decls };
}

test "the rpg line is found and retargeted, a report parsed, the limit counted" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const verbose = "x\ninfo(verbose): zig build-exe -Odebug -Mroot=src/game/main.zig " ++
        "--cache-dir .zig-cache " ++
        "--name rpg --listen=-\nzig build-exe -Mroot=tools/ink.zig --name ink --listen=-\n";
    const line = compile_line(verbose).?;
    try std.testing.expectEqualStrings(
        "zig build-exe -Odebug -Mroot=src/game/main.zig --cache-dir .zig-cache-decls " ++
            "--name rpg --listen=- -fno-emit-bin --time-report",
        try retarget(gpa, line),
    );

    const Head = std.zig.Server.Message.TimeReport;
    var body: std.ArrayList(u8) = .empty;
    var head = std.mem.zeroes(Head);
    head.files_len = 1;
    head.decls_len = 2;
    head.stats.cpu_ns_sema = 5 * std.time.ns_per_s;
    try body.appendSlice(gpa, std.mem.asBytes(&head));
    try body.appendSlice(gpa, "src/game/world/overworld.zig\x00");
    for ([_]struct { []const u8, u64 }{ .{ "overworld", 3 }, .{ "w", 0 } }) |case| {
        try body.appendSlice(gpa, case[0]);
        try body.append(gpa, 0);
        var record = std.mem.zeroes(DeclRecord);
        record.sema_ns = case[1] * std.time.ns_per_s;
        try body.appendSlice(gpa, std.mem.asBytes(&record));
    }
    var stream: std.ArrayList(u8) = .empty;
    var hdr: [8]u8 = undefined;
    std.mem.writeInt(u32, hdr[0..4], @backingInt(std.zig.Server.Message.Tag.time_report), .little);
    std.mem.writeInt(u32, hdr[4..8], @intCast(body.items.len), .little);
    try stream.appendSlice(gpa, &hdr);
    try stream.appendSlice(gpa, body.items);
    const rep = (try parse(gpa, stream.items)).?;
    try std.testing.expectEqual(5 * std.time.ns_per_s, rep.sema_ns);
    try std.testing.expectEqualStrings("overworld", rep.decls[0].name);
    try std.testing.expectEqualStrings("src/game/world/overworld.zig", rep.decls[0].file);
    try std.testing.expectEqual(1, over_limit(rep.decls, 2000));
    try std.testing.expectEqual(0, over_limit(rep.decls, 3000));
    try std.testing.expectEqual(null, try parse(gpa, &.{}));
}
