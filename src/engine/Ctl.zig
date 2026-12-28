//! control socket for scripted play: one client, polled once per frame, a reply line per command

const std = @import("std");
const builtin = @import("builtin");
const c = std.c;

const Ctl = @This();

pub const max_line = 256;

// windows has no dev mode: the release still names Ctl, every socket call is compiled out
const windows = builtin.os.tag == .windows;
const Fd = if (windows) i32 else c.fd_t;

listener: Fd,
client: Fd = -1,
path: [:0]const u8,
in: [1024]u8 = undefined,
in_len: usize = 0,
line: [max_line]u8 = undefined,

pub fn init(path: [:0]const u8) error{ PathTooLong, SocketFailed }!Ctl {
    if (windows) return error.SocketFailed;
    var addr: c.sockaddr.un = .{ .family = c.AF.UNIX, .path = @splat(0) };
    if (path.len >= addr.path.len) return error.PathTooLong;
    @memcpy(addr.path[0..path.len], path);
    _ = c.unlink(path);

    const listener = c.socket(c.AF.UNIX, c.SOCK.STREAM | c.SOCK.NONBLOCK | c.SOCK.CLOEXEC, 0);
    if (listener < 0) return error.SocketFailed;
    errdefer _ = c.close(listener);
    if (c.bind(listener, @ptrCast(&addr), @sizeOf(c.sockaddr.un)) != 0) return error.SocketFailed;
    if (c.listen(listener, 1) != 0) return error.SocketFailed;
    return .{ .listener = listener, .path = path };
}

pub fn deinit(self: *Ctl) void {
    if (windows) return;
    self.drop_client();
    _ = c.close(self.listener);
    _ = c.unlink(self.path);
}

// the next complete command line without its newline, or null if none is pending
pub fn next(self: *Ctl) ?[]const u8 {
    if (windows) return null;
    if (self.client < 0) {
        const client = c.accept4(self.listener, null, null, c.SOCK.NONBLOCK | c.SOCK.CLOEXEC);
        if (client < 0) return null;
        self.client = client;
        self.in_len = 0;
    }
    if (self.take_line()) |line| return line;
    if (self.in_len == self.in.len) {
        self.reply("err line too long");
        self.in_len = 0;
    }

    const free = self.in[self.in_len..];
    const received = c.recv(self.client, free.ptr, free.len, 0);
    if (received == 0) {
        self.drop_client();
        return null;
    }
    if (received < 0) return null;
    self.in_len += @intCast(received);
    return self.take_line();
}

pub fn reply(self: *Ctl, text: []const u8) void {
    if (windows) return;
    if (self.client < 0) return;
    for ([_][]const u8{ text, "\n" }) |part| {
        var sent: usize = 0;
        while (sent < part.len) {
            const count = c.send(self.client, part[sent..].ptr, part.len - sent, c.MSG.NOSIGNAL);
            if (count <= 0) return self.drop_client();
            sent += @intCast(count);
        }
    }
}

fn take_line(self: *Ctl) ?[]const u8 {
    const newline = std.mem.indexOfScalar(u8, self.in[0..self.in_len], '\n') orelse return null;
    const raw = std.mem.trimEnd(u8, self.in[0..newline], "\r");
    const length = @min(raw.len, max_line);
    @memcpy(self.line[0..length], raw[0..length]);

    const rest = self.in_len - (newline + 1);
    std.mem.copyForwards(u8, self.in[0..rest], self.in[newline + 1 .. self.in_len]);
    self.in_len = rest;
    return self.line[0..length];
}

fn drop_client(self: *Ctl) void {
    if (windows) return;
    if (self.client >= 0) _ = c.close(self.client);
    self.client = -1;
    self.in_len = 0;
}

test "lines in, replies out" {
    const t = std.testing;
    var tmp = t.tmpDir(.{});
    defer tmp.cleanup();
    var path_buf: [std.Io.Dir.max_path_bytes]u8 = undefined;
    const dir_len = try tmp.dir.realPath(t.io, &path_buf);
    const path = try std.fmt.allocPrintSentinel(
        t.allocator,
        "{s}/ctl.sock",
        .{path_buf[0..dir_len]},
        0,
    );
    defer t.allocator.free(path);

    var ctl = try Ctl.init(path);
    defer ctl.deinit();
    try t.expect(ctl.next() == null);

    const address = try std.Io.net.UnixAddress.init(path);
    const stream = try address.connect(t.io);
    defer stream.close(t.io);
    var wbuf: [64]u8 = undefined;
    var w = stream.writer(t.io, &wbuf);
    try w.interface.writeAll("state\nstep 3\r\npart");
    try w.interface.flush();

    var got: ?[]const u8 = null;
    for (0..1000) |_| {
        got = ctl.next();
        if (got != null) break;
    }
    try t.expectEqualStrings("state", got.?);
    try t.expectEqualStrings("step 3", ctl.next().?);
    try t.expect(ctl.next() == null);

    ctl.reply("ok 1");
    var rbuf: [64]u8 = undefined;
    var r = stream.reader(t.io, &rbuf);
    try t.expectEqualStrings("ok 1", try r.interface.takeDelimiterExclusive('\n'));
}
