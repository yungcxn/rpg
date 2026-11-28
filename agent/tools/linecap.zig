const std = @import("std");
const Io = std.Io;

const max_cols = 100;
const skip_dirs = [_][]const u8{ ".git", ".zig-cache", "zig-out" };
const exts = [_][]const u8{ ".zig", ".zon", ".h" };

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;
    var buf: [4096]u8 = undefined;
    var fw = Io.File.stdout().writer(io, &buf);
    const out = &fw.interface;

    var hits: usize = 0;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    var any = false;
    while (args.next()) |arg| {
        any = true;
        hits += try scan(io, gpa, out, arg);
    }
    if (!any) hits += try scan(io, gpa, out, ".");

    try out.flush();
    if (hits != 0) std.process.exit(1);
}

fn scan(io: Io, gpa: std.mem.Allocator, out: *Io.Writer, path: []const u8) !usize {
    const cwd = Io.Dir.cwd();
    const st = try cwd.statFile(io, path, .{});
    if (st.kind != .directory) return check(io, gpa, out, cwd, path, path);

    var dir = try cwd.openDir(io, path, .{ .iterate = true });
    defer dir.close(io);
    var walker = try dir.walkSelectively(gpa);
    defer walker.deinit();

    var hits: usize = 0;
    while (try walker.next(io)) |e| switch (e.kind) {
        .directory => if (!isSkipped(e.basename)) try walker.enter(io, e),
        .file => if (hasExt(e.basename)) {
            const full = try std.fs.path.join(gpa, &.{ path, e.path });
            defer gpa.free(full);
            hits += try check(io, gpa, out, e.dir, e.basename, full);
        },
        else => {},
    };
    return hits;
}

fn check(
    io: Io,
    gpa: std.mem.Allocator,
    out: *Io.Writer,
    dir: Io.Dir,
    sub: []const u8,
    shown: []const u8,
) !usize {
    const data = try dir.readFileAlloc(io, sub, gpa, .unlimited);
    defer gpa.free(data);

    var hits: usize = 0;
    var it = std.mem.splitScalar(u8, data, '\n');
    var n: usize = 1;
    while (it.next()) |line| : (n += 1) {
        if (line.len <= max_cols) continue;
        const cols = std.unicode.utf8CountCodepoints(line) catch line.len;
        if (cols <= max_cols) continue;
        try out.print("{s}:{d}: {d} cols\n", .{ shown, n, cols });
        hits += 1;
    }
    return hits;
}

fn isSkipped(name: []const u8) bool {
    for (skip_dirs) |d| if (std.mem.eql(u8, name, d)) return true;
    return false;
}

fn hasExt(name: []const u8) bool {
    for (exts) |x| if (std.mem.endsWith(u8, name, x)) return true;
    return false;
}

test "line over cap is reported, codepoints not bytes" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const io = std.testing.io;
    const ok = comptime rep("ä", max_cols);
    const bad = comptime rep("a", max_cols + 1);
    try tmp.dir.writeFile(io, .{ .sub_path = "t.zig", .data = ok ++ "\n" ++ bad ++ "\n" });

    var buf: [256]u8 = undefined;
    var w: Io.Writer = .fixed(&buf);
    const hits = try check(io, std.testing.allocator, &w, tmp.dir, "t.zig", "t.zig");
    try std.testing.expectEqual(1, hits);
    try std.testing.expectEqualStrings("t.zig:2: 101 cols\n", w.buffered());
}

fn rep(comptime s: []const u8, comptime n: usize) []const u8 {
    var r: []const u8 = "";
    for (0..n) |_| r = r ++ s;
    return r;
}
