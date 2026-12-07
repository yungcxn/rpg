//! review: a local page server for the user's visual choices

// review: a local page for the user's visual choices (playbooks/review.txt). Serves one
// page dir on 127.0.0.1 only (a path ending in / lists its subdirs); a click on a choice
// posts to /answer, appended as one line to <dir>/answers.txt for the agent to read.
// /slots/ lists the live heavy slot status files (heavy.zig writes them to its lock dir) and
// /slots/<rpg-heavy-slot-*.log> serves that slot's output tail (Range as for any file).
// usage: zig run agent/tools/review.zig -- <page dir> [port]
const std = @import("std");
const Io = std.Io;
const heavy = @import("heavy.zig");

const default_port = 47321;
const max_body = 4096;
const slots_route = "/slots/";
const max_slot_file = 4096;
var slots_dir: []const u8 = heavy.default_dir;
var proc_root: []const u8 = "/proc";

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (args.len < 2) fail("usage: review <page dir> [port]", .{});
    const port = if (args.len > 2) try std.fmt.parseInt(u16, args[2], 10) else default_port;
    var dir = Io.Dir.cwd().openDir(io, args[1], .{}) catch fail("no dir {s}", .{args[1]});
    defer dir.close(io);
    slots_dir = init.environ_map.get(heavy.dir_env) orelse heavy.default_dir;

    const addr = try Io.net.IpAddress.parseIp4("127.0.0.1", port);
    var server = try addr.listen(io, .{ .reuse_address = true });
    std.debug.print("review: http://127.0.0.1:{d}/ serving {s}\n", .{ port, args[1] });
    while (true) {
        const stream = try server.accept(io);
        defer stream.close(io);
        serve(io, dir, stream) catch |err| std.debug.print("review: {s}\n", .{@errorName(err)});
    }
}

fn serve(io: Io, dir: Io.Dir, stream: Io.net.Stream) !void {
    var in_buf: [8192]u8 = undefined;
    var out_buf: [8192]u8 = undefined;
    var reader = stream.reader(io, &in_buf);
    var writer = stream.writer(io, &out_buf);
    var http: std.http.Server = .init(&reader.interface, &writer.interface);
    var req = try http.receiveHead();
    const close: std.http.Server.Request.RespondOptions = .{ .keep_alive = false };
    var arena_state: std.heap.ArenaAllocator = .init(std.heap.page_allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();

    const target = req.head.target;
    if (req.head.method == .POST and std.mem.eql(u8, target, "/answer")) {
        const len = req.head.content_length orelse return req.respond("no length", .{
            .status = .length_required,
            .keep_alive = false,
        });
        if (len > max_body) return req.respond("too long", .{
            .status = .payload_too_large,
            .keep_alive = false,
        });
        const body = try arena.alloc(u8, @intCast(len));
        try req.readerExpectNone(&.{}).readSliceAll(body);
        try append_answer(io, dir, body);
        std.debug.print("review: answer {s}\n", .{body});
        return req.respond("ok", close);
    }
    if (req.head.method != .GET) return req.respond("", .{
        .status = .method_not_allowed,
        .keep_alive = false,
    });
    const plain = target[0 .. std.mem.indexOfScalar(u8, target, '?') orelse target.len];
    if (std.mem.startsWith(u8, plain, slots_route)) {
        if (plain.len == slots_route.len) return slots(io, arena, &req);
        const name = slot_log_name(plain) orelse return req.respond("", .{
            .status = .not_found,
            .keep_alive = false,
        });
        var lock = Io.Dir.cwd().openDir(io, slots_dir, .{}) catch
            return req.respond("not found", .{ .status = .not_found, .keep_alive = false });
        defer lock.close(io);
        return send_file(io, arena, lock, name, &req);
    }
    const path = page_path(target) orelse return req.respond("", .{
        .status = .not_found,
        .keep_alive = false,
    });
    if (std.mem.endsWith(u8, path, "/")) return list(io, arena, dir, path, &req);
    return send_file(io, arena, dir, path, &req);
}

fn send_file(
    io: Io,
    arena: std.mem.Allocator,
    dir: Io.Dir,
    path: []const u8,
    req: *std.http.Server.Request,
) !void {
    var file = dir.openFile(io, path, .{}) catch
        return req.respond("not found", .{ .status = .not_found, .keep_alive = false });
    defer file.close(io);
    const total = try file.length(io);
    const content_type: std.http.Header = .{ .name = "content-type", .value = mime(path) };
    const no_store: std.http.Header = .{ .name = "cache-control", .value = "no-store" };
    var range_header: ?[]const u8 = null;
    var headers = req.iterateHeaders();
    while (headers.next()) |h| {
        if (std.ascii.eqlIgnoreCase(h.name, "range")) range_header = h.value;
    }
    const range = if (range_header) |value| parse_range(value, total) else .whole;
    switch (range) {
        .unsatisfiable => {
            const star = try std.fmt.allocPrint(arena, "bytes */{d}", .{total});
            return req.respond("", .{
                .status = .range_not_satisfiable,
                .keep_alive = false,
                .extra_headers = &.{ .{ .name = "content-range", .value = star }, no_store },
            });
        },
        .whole => {
            if (total > max_file) return req.respond("too big", .{
                .status = .payload_too_large,
                .keep_alive = false,
            });
            const data = try arena.alloc(u8, @intCast(total));
            const got = try file.readPositionalAll(io, data, 0);
            return req.respond(data[0..got], .{
                .keep_alive = false,
                .extra_headers = &.{ content_type, no_store },
            });
        },
        .part => |p| {
            const data = try arena.alloc(u8, @intCast(p.end - p.start));
            const got = try file.readPositionalAll(io, data, p.start);
            const content_range = try std.fmt.allocPrint(arena, "bytes {d}-{d}/{d}", .{
                p.start, p.start + got - 1, total,
            });
            return req.respond(data[0..got], .{
                .status = .partial_content,
                .keep_alive = false,
                .extra_headers = &.{
                    content_type,
                    no_store,
                    .{ .name = "content-range", .value = content_range },
                    .{ .name = "accept-ranges", .value = "bytes" },
                },
            });
        },
    }
}

const max_file = 64 << 20;
const max_part = 8 << 20;

const Range = union(enum) {
    whole,
    unsatisfiable,
    part: struct { start: u64, end: u64 },
};

fn parse_range(value: []const u8, total: u64) Range {
    const prefix = "bytes=";
    if (!std.mem.startsWith(u8, value, prefix)) return .whole;
    const spec = value[prefix.len..];
    if (std.mem.indexOfScalar(u8, spec, ',') != null) return .whole;
    const dash = std.mem.indexOfScalar(u8, spec, '-') orelse return .whole;
    const first = spec[0..dash];
    const last = spec[dash + 1 ..];
    var start: u64 = undefined;
    var end: u64 = total;
    if (first.len == 0) {
        const wanted = std.fmt.parseInt(u64, last, 10) catch return .whole;
        if (wanted == 0 or total == 0) return .unsatisfiable;
        start = total -| wanted;
    } else {
        start = std.fmt.parseInt(u64, first, 10) catch return .whole;
        if (last.len > 0) {
            const inclusive = std.fmt.parseInt(u64, last, 10) catch return .whole;
            if (inclusive < start) return .whole;
            end = @min(total, inclusive +| 1);
        }
    }
    if (start >= total) return .unsatisfiable;
    return .{ .part = .{ .start = start, .end = @min(end, start + max_part) } };
}

fn list(io: Io, arena: std.mem.Allocator, dir: Io.Dir, path: []const u8, req: anytype) !void {
    var sub = dir.openDir(io, path, .{ .iterate = true }) catch
        return req.respond("not found", .{ .status = .not_found, .keep_alive = false });
    defer sub.close(io);
    var names: std.ArrayList(u8) = .empty;
    var it = sub.iterate();
    while (try it.next(io)) |e| if (e.kind == .directory) {
        try names.appendSlice(arena, e.name);
        try names.append(arena, '\n');
    };
    try req.respond(names.items, .{ .keep_alive = false, .extra_headers = &.{
        .{ .name = "content-type", .value = "text/plain; charset=utf-8" },
        .{ .name = "cache-control", .value = "no-store" },
    } });
}

/// The file name of /slots/<name>: only rpg-heavy-slot-*.log of the lock dir, never a path.
fn slot_log_name(plain: []const u8) ?[]const u8 {
    if (!std.mem.startsWith(u8, plain, slots_route)) return null;
    const name = plain[slots_route.len..];
    if (!std.mem.startsWith(u8, name, heavy.slot_prefix)) return null;
    if (!std.mem.endsWith(u8, name, ".log")) return null;
    for (name) |c| {
        if (!std.ascii.isAlphanumeric(c) and c != '-' and c != '.') return null;
    }
    if (std.mem.indexOf(u8, name, "..") != null) return null;
    return name;
}

/// The status files of the live slots, blank line apart. A file whose pid has no /proc entry
/// (its heavy was killed) or that does not parse is skipped.
fn slots_text(
    io: Io,
    arena: std.mem.Allocator,
    lock_path: []const u8,
    proc: []const u8,
) ![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    var lock = Io.Dir.cwd().openDir(io, lock_path, .{ .iterate = true }) catch return "";
    defer lock.close(io);
    var proc_dir = Io.Dir.cwd().openDir(io, proc, .{}) catch return "";
    defer proc_dir.close(io);
    var it = lock.iterate();
    while (try it.next(io)) |e| {
        if (e.kind != .file) continue;
        if (!std.mem.startsWith(u8, e.name, heavy.slot_prefix)) continue;
        if (!std.mem.endsWith(u8, e.name, ".txt")) continue;
        var buf: [max_slot_file]u8 = undefined;
        const text = lock.readFile(io, e.name, &buf) catch continue;
        if (!std.mem.startsWith(u8, text, "pid ")) continue;
        const line = text[4 .. std.mem.indexOfScalar(u8, text, '\n') orelse text.len];
        const pid = std.fmt.parseInt(u32, line, 10) catch continue;
        var pid_buf: [16]u8 = undefined;
        const pid_name = std.fmt.bufPrint(&pid_buf, "{d}", .{pid}) catch continue;
        proc_dir.access(io, pid_name, .{}) catch continue;
        try out.appendSlice(arena, text);
        try out.append(arena, '\n');
    }
    return out.items;
}

fn slots(io: Io, arena: std.mem.Allocator, req: *std.http.Server.Request) !void {
    const text = try slots_text(io, arena, slots_dir, proc_root);
    try req.respond(text, .{ .keep_alive = false, .extra_headers = &.{
        .{ .name = "content-type", .value = "text/plain; charset=utf-8" },
        .{ .name = "cache-control", .value = "no-store" },
    } });
}

fn page_path(target: []const u8) ?[]const u8 {
    const plain = target[0 .. std.mem.indexOfScalar(u8, target, '?') orelse target.len];
    if (plain.len == 0 or plain[0] != '/') return null;
    const rel = if (plain.len == 1) "index.html" else plain[1..];
    if (rel[0] == '/' or std.mem.indexOf(u8, rel, "..") != null) return null;
    if (std.mem.indexOfScalar(u8, rel, '%') != null or std.mem.indexOfScalar(u8, rel, '\\') != null)
        return null;
    return rel;
}

fn append_answer(io: Io, dir: Io.Dir, body: []const u8) !void {
    var line: [max_body + 2]u8 = undefined;
    var n: usize = 0;
    for (body) |c| {
        line[n] = if (c == '\n' or c == '\r') ' ' else c;
        n += 1;
    }
    line[n] = '\n';
    n += 1;
    var file = dir.openFile(io, "answers.txt", .{ .mode = .write_only }) catch |err| switch (err) {
        error.FileNotFound => try dir.createFile(io, "answers.txt", .{}),
        else => return err,
    };
    defer file.close(io);
    const end = try file.length(io);
    try file.writePositionalAll(io, line[0..n], end);
}

fn mime(path: []const u8) []const u8 {
    const types = [_][2][]const u8{
        .{ ".html", "text/html; charset=utf-8" },   .{ ".css", "text/css" },
        .{ ".js", "text/javascript" },              .{ ".png", "image/png" },
        .{ ".wav", "audio/wav" },                   .{ ".txt", "text/plain; charset=utf-8" },
        .{ ".gif", "image/gif" },                   .{ ".json", "application/json" },
        .{ ".jsonl", "text/plain; charset=utf-8" }, .{ ".log", "text/plain; charset=utf-8" },
    };
    for (types) |t| if (std.mem.endsWith(u8, path, t[0])) return t[1];
    return "application/octet-stream";
}

fn fail(comptime fmt: []const u8, args: anytype) noreturn {
    std.debug.print("review: " ++ fmt ++ "\n", args);
    std.process.exit(2);
}

test "only files inside the page dir" {
    const t = std.testing;
    try t.expectEqualStrings("index.html", page_path("/").?);
    try t.expectEqualStrings("img/a.png", page_path("/img/a.png?x=1").?);
    try t.expect(page_path("/../etc/passwd") == null);
    try t.expect(page_path("//etc/passwd") == null);
    try t.expect(page_path("/a%2e%2e/b") == null);
    try t.expect(page_path("x") == null);
}

test "mime by extension" {
    try std.testing.expectEqualStrings("image/png", mime("a/b.png"));
    try std.testing.expectEqualStrings("application/octet-stream", mime("a"));
    try std.testing.expectEqualStrings("application/json", mime("agent/open.json"));
}

test "ranges: from, bounded, suffix, past the end, junk" {
    const t = std.testing;
    const p = parse_range("bytes=10-", 100).part;
    try t.expectEqual(@as(u64, 10), p.start);
    try t.expectEqual(@as(u64, 100), p.end);
    const b = parse_range("bytes=0-9", 100).part;
    try t.expectEqual(@as(u64, 10), b.end);
    const tail = parse_range("bytes=-30", 100).part;
    try t.expectEqual(@as(u64, 70), tail.start);
    const big = parse_range("bytes=-500", 100).part;
    try t.expectEqual(@as(u64, 0), big.start);
    try t.expect(parse_range("bytes=100-", 100) == .unsatisfiable);
    try t.expect(parse_range("bytes=0-", 0) == .unsatisfiable);
    try t.expect(parse_range("bytes=5-2", 100) == .whole);
    try t.expect(parse_range("items=1-2", 100) == .whole);
    try t.expect(parse_range("bytes=1-2,4-5", 100) == .whole);
    const capped = parse_range("bytes=0-", 100 << 20).part;
    try t.expectEqual(@as(u64, max_part), capped.end);
}

test "slot logs: only rpg-heavy-slot-*.log of the lock dir, never another path" {
    const t = std.testing;
    const ok = "rpg-heavy-slot-cpu3.log";
    try t.expectEqualStrings(ok, slot_log_name("/slots/" ++ ok).?);
    try t.expect(slot_log_name("/slots/rpg-heavy-slot-cpu3.txt") == null);
    try t.expect(slot_log_name("/slots/passwd") == null);
    try t.expect(slot_log_name("/slots/../etc/passwd") == null);
    try t.expect(slot_log_name("/slots/rpg-heavy-slot-../x.log") == null);
    try t.expect(slot_log_name("/slots/rpg-heavy-slot-a/b.log") == null);
    try t.expect(slot_log_name("/slots/rpg-heavy-slot-a%2fb.log") == null);
    try t.expect(slot_log_name("/slots/rpg-heavy-slot-..%2f.log") == null);
    try t.expect(slot_log_name("/slots/") == null);
}

test "the slot listing holds only files whose pid lives" {
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var arena_state: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    try tmp.dir.createDirPath(io, "lock");
    try tmp.dir.createDirPath(io, "proc/4242");
    var lock = try tmp.dir.openDir(io, "lock", .{});
    defer lock.close(io);
    const files = [_][2][]const u8{
        .{ "rpg-heavy-slot-cpu1.txt", "pid 4242\nslot cpu1\n" },
        .{ "rpg-heavy-slot-cpu2.txt", "pid 999\nslot cpu2\n" },
        .{ "rpg-heavy-slot-cpu3.txt", "" },
        .{ "rpg-heavy-slot-cpu4.txt", "junk\n" },
        .{ "rpg-heavy-slot-cpu1.log", "pid 4242\n" },
        .{ "other.txt", "pid 4242\n" },
        .{ "rpg-heavy.lock", "" },
    };
    for (files) |f| try lock.writeFile(io, .{ .sub_path = f[0], .data = f[1] });
    var buf: [std.fs.max_path_bytes]u8 = undefined;
    const lock_path = buf[0..try tmp.dir.realPathFile(io, "lock", &buf)];
    var proc_buf: [std.fs.max_path_bytes]u8 = undefined;
    const proc_path = proc_buf[0..try tmp.dir.realPathFile(io, "proc", &proc_buf)];
    const listed = try slots_text(io, arena, lock_path, proc_path);
    try std.testing.expectEqualStrings("pid 4242\nslot cpu1\n\n", listed);
    const none = try slots_text(io, arena, "/nonexistent-dir", proc_path);
    try std.testing.expectEqualStrings("", none);
}
