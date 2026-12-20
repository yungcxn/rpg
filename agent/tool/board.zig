//! board: the local server of the board and the review pages (playbooks/review.txt)

const std = @import("std");
const shell = @import("shell.zig");
const git = @import("board/git.zig");

pub const port = 47320;
const max_body = 4096;

const usage =
    \\usage: zig run agent/tool/board.zig -- <dir>
    \\  serves <dir> on 127.0.0.1 only (a path ending in / lists its subdirs); a post to
    \\  <path>/answer appends its body as one line to <path>/answers.txt for the agent
    \\  (the hook starts it on agent/); /git/log, /git/diff, /git/file and /git/search read
    \\  the work history from the repo it runs in (board/git.zig); each connection runs on
    \\  its own, so a slow git call never holds the board's poll
    \\
;

pub fn main(init: std.process.Init) !void {
    run(init) catch |err| return shell.end(err, usage);
}

fn run(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (shell.asks_help(args)) return error.Help;
    if (args.len != 2) return error.Usage;
    var dir = std.Io.Dir.cwd().openDir(io, args[1], .{}) catch |err| {
        std.debug.print("board: no dir {s} ({t})\n", .{ args[1], err });
        return error.Usage;
    };
    defer dir.close(io);

    const addr = try std.Io.net.IpAddress.parseIp4("127.0.0.1", port);
    var server = try addr.listen(io, .{ .reuse_address = true });
    std.debug.print("board: http://127.0.0.1:{d}/ serving {s}\n", .{ port, args[1] });
    var cache: git.Cache = .{};
    // never awaited: the server runs until killed, each finished task frees itself
    var group: std.Io.Group = .init;
    while (true) {
        const stream = try server.accept(io);
        group.concurrent(io, handle, .{ io, dir, stream, &cache }) catch
            handle(io, dir, stream, &cache);
    }
}

fn handle(io: std.Io, dir: std.Io.Dir, stream: std.Io.net.Stream, cache: *git.Cache) void {
    defer stream.close(io);
    serve(io, dir, stream, cache) catch |err| std.debug.print("board: {s}\n", .{@errorName(err)});
}

const Request = std.http.Server.Request;

// every reply closes the connection: one request a connection keeps the server single threaded
fn refuse(req: *Request, status: std.http.Status, text: []const u8) !void {
    return req.respond(text, .{ .status = status, .keep_alive = false });
}

fn serve(io: std.Io, dir: std.Io.Dir, stream: std.Io.net.Stream, cache: *git.Cache) !void {
    var in_buf: [8192]u8 = undefined;
    var out_buf: [8192]u8 = undefined;
    var reader = stream.reader(io, &in_buf);
    var writer = stream.writer(io, &out_buf);
    var http: std.http.Server = .init(&reader.interface, &writer.interface);
    var req = try http.receiveHead();
    var arena_state: std.heap.ArenaAllocator = .init(std.heap.page_allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();

    const target = req.head.target;
    var host: ?[]const u8 = null;
    var headers = req.iterateHeaders();
    while (headers.next()) |header| {
        if (std.ascii.eqlIgnoreCase(header.name, "host")) host = header.value;
    }
    if (!git.loopback(host, port)) return refuse(&req, .forbidden, "host");
    if (req.head.method == .GET and std.mem.startsWith(u8, target, "/git/")) {
        const reply = git.answer(io, arena, cache, target) catch |err| switch (err) {
            error.BadQuery => return refuse(&req, .bad_request, "query"),
            else => return refuse(&req, .internal_server_error, @errorName(err)),
        };
        return req.respond(reply.body, .{
            .status = reply.status,
            .keep_alive = false,
            .extra_headers = &.{
                .{ .name = "content-type", .value = reply.kind },
                .{ .name = "cache-control", .value = "no-store" },
            },
        });
    }
    if (req.head.method == .POST and std.mem.endsWith(u8, target, "/answer")) {
        const answer_dir = answer_dir_of(target) orelse return refuse(&req, .not_found, "");
        const len = req.head.content_length orelse
            return refuse(&req, .length_required, "no length");
        if (len > max_body) return refuse(&req, .payload_too_large, "too long");
        const body = try arena.alloc(u8, @intCast(len));
        try req.readerExpectNone(&.{}).readSliceAll(body);
        var sub = dir.openDir(io, answer_dir, .{}) catch return refuse(&req, .not_found, "");
        defer sub.close(io);
        try append_answer(io, sub, body);
        std.debug.print("board: answer {s}\n", .{body});
        return refuse(&req, .ok, "ok");
    }
    if (req.head.method != .GET) return refuse(&req, .method_not_allowed, "");
    const path = page_path(target) orelse return refuse(&req, .not_found, "");
    if (std.mem.endsWith(u8, path, "/")) return list(io, arena, dir, path, &req);
    return send_file(io, arena, dir, path, &req);
}

fn send_file(
    io: std.Io,
    arena: std.mem.Allocator,
    dir: std.Io.Dir,
    path: []const u8,
    req: *Request,
) !void {
    var file = dir.openFile(io, path, .{}) catch return refuse(req, .not_found, "not found");
    defer file.close(io);
    const total = try file.length(io);
    const content_type: std.http.Header = .{ .name = "content-type", .value = mime(path) };
    const no_store: std.http.Header = .{ .name = "cache-control", .value = "no-store" };
    var range_header: ?[]const u8 = null;
    var headers = req.iterateHeaders();
    while (headers.next()) |header| {
        if (std.ascii.eqlIgnoreCase(header.name, "range")) range_header = header.value;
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
            if (total > max_file) return refuse(req, .payload_too_large, "too big");
            const data = try arena.alloc(u8, @intCast(total));
            const got = try file.readPositionalAll(io, data, 0);
            return req.respond(data[0..got], .{
                .keep_alive = false,
                .extra_headers = &.{ content_type, no_store },
            });
        },
        .part => |part| {
            const data = try arena.alloc(u8, @intCast(part.end - part.start));
            const got = try file.readPositionalAll(io, data, part.start);
            const content_range = try std.fmt.allocPrint(arena, "bytes {d}-{d}/{d}", .{
                part.start, part.start + got - 1, total,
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

fn list(
    io: std.Io,
    arena: std.mem.Allocator,
    dir: std.Io.Dir,
    path: []const u8,
    req: *Request,
) !void {
    var sub = dir.openDir(io, path, .{ .iterate = true }) catch
        return refuse(req, .not_found, "not found");
    defer sub.close(io);
    var names: std.ArrayList(u8) = .empty;
    var entries = sub.iterate();
    while (try entries.next(io)) |entry| if (entry.kind == .directory) {
        try names.appendSlice(arena, entry.name);
        try names.append(arena, '\n');
    };
    try req.respond(names.items, .{ .keep_alive = false, .extra_headers = &.{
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

/// the dir a post to <path>/answer appends to: "." for /answer, never outside the served dir
fn answer_dir_of(target: []const u8) ?[]const u8 {
    const rel = page_path(target) orelse return null;
    if (std.mem.eql(u8, rel, "answer")) return ".";
    return rel[0 .. rel.len - "/answer".len];
}

fn append_answer(io: std.Io, dir: std.Io.Dir, body: []const u8) !void {
    var line: [max_body + 2]u8 = undefined;
    var n: usize = 0;
    for (body) |char| {
        line[n] = if (char == '\n' or char == '\r') ' ' else char;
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

test "only files inside the page dir" {
    const t = std.testing;
    try t.expectEqualStrings("index.html", page_path("/").?);
    try t.expectEqualStrings("img/a.png", page_path("/img/a.png?x=1").?);
    try t.expect(page_path("/../etc/passwd") == null);
    try t.expect(page_path("//etc/passwd") == null);
    try t.expect(page_path("/a%2e%2e/b") == null);
    try t.expect(page_path("x") == null);
}

test "ranges: from, bounded, suffix, past the end, junk" {
    const t = std.testing;
    const from_start = parse_range("bytes=10-", 100).part;
    try t.expectEqual(@as(u64, 10), from_start.start);
    try t.expectEqual(@as(u64, 100), from_start.end);
    const bounded = parse_range("bytes=0-9", 100).part;
    try t.expectEqual(@as(u64, 10), bounded.end);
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

test {
    _ = git;
}

test "answers go to the posted page's dir" {
    const t = std.testing;
    try t.expectEqualStrings(".", answer_dir_of("/answer").?);
    try t.expectEqualStrings("pages/x", answer_dir_of("/pages/x/answer").?);
    try t.expect(answer_dir_of("/../x/answer") == null);
}
