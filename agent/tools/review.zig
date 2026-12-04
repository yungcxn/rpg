// review: a local page for the user's visual choices (playbooks/review.txt). Serves one
// page dir on 127.0.0.1 only (a path ending in / lists its subdirs); a click on a choice
// posts to /answer, appended as one line to <dir>/answers.txt for the agent to read.
// usage: zig run agent/tools/review.zig -- <page dir> [port]
const std = @import("std");
const Io = std.Io;

const default_port = 47321;
const max_body = 4096;

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (args.len < 2) fail("usage: review <page dir> [port]", .{});
    const port = if (args.len > 2) try std.fmt.parseInt(u16, args[2], 10) else default_port;
    var dir = Io.Dir.cwd().openDir(io, args[1], .{}) catch fail("no dir {s}", .{args[1]});
    defer dir.close(io);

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
    const path = page_path(target) orelse return req.respond("", .{
        .status = .not_found,
        .keep_alive = false,
    });
    if (std.mem.endsWith(u8, path, "/")) return list(io, arena, dir, path, &req);
    const data = dir.readFileAlloc(io, path, arena, .limited(64 << 20)) catch
        return req.respond("not found", .{ .status = .not_found, .keep_alive = false });
    try req.respond(data, .{ .keep_alive = false, .extra_headers = &.{
        .{ .name = "content-type", .value = mime(path) },
        .{ .name = "cache-control", .value = "no-store" },
    } });
}

// a dir's subdirs, one name a line (the board reads agent/crew/ this way)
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

// the file a GET asks for, inside the page dir only (no "..", no absolute, no query)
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
        .{ ".html", "text/html; charset=utf-8" }, .{ ".css", "text/css" },
        .{ ".js", "text/javascript" },            .{ ".png", "image/png" },
        .{ ".wav", "audio/wav" },                 .{ ".txt", "text/plain; charset=utf-8" },
        .{ ".gif", "image/gif" },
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
}
