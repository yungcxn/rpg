// talks to a running game over its control socket (`rpg --ctl <socket>`).
// sends each argument as one command line and prints the one reply line per command.
// retries the connect for a few seconds so it can run right after the game starts.
// usage: zig run agent/tools/ctl.zig -- <socket> <cmd> [cmd...]
const std = @import("std");
const Io = std.Io;

const connect_tries = 100;
const retry_ms = 50;

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const argv = try init.minimal.args.toSlice(init.arena.allocator());
    if (argv.len < 3) {
        std.log.err("usage: ctl <socket> <cmd> [cmd...]", .{});
        std.process.exit(2);
    }
    const stream = try connect(io, argv[1]);
    defer stream.close(io);

    var obuf: [4096]u8 = undefined;
    var stdout = Io.File.stdout().writer(io, &obuf);
    const out = &stdout.interface;
    try talk(io, stream, argv[2..], out);
    try out.flush();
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

fn talk(io: Io, stream: Io.net.Stream, cmds: []const [:0]const u8, out: *Io.Writer) !void {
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
    }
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
    try talk(t.io, stream, &.{ "state", "step 2" }, &out);
    try t.expectEqualStrings("> state\nre state\n> step 2\nre step 2\n", out.buffered());
}
