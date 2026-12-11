//! checks src/game imports run one way: art below the systems, Game above them, view and dev on top

const std = @import("std");
const Io = std.Io;

const root = "src/game";

// kb/design.txt game folders: a file imports only its own rank or below
const ranks = [_]struct { []const u8, u8 }{
    .{ "art", 0 },
    .{ "player", 1 },
    .{ "fight", 1 },
    .{ "machines", 1 },
    .{ "land", 1 },
    .{ "audio", 1 },
    .{ "ui", 1 },
    .{ "Game", 2 },
    .{ "Game.zig", 2 },
    .{ "view", 3 },
    .{ "dev", 3 },
    .{ "main.zig", 4 },
    .{ "sim.zig", 4 },
};

// FIXME: the exemptions hide two misplaced files: a leaf every rank calls is rank 0 by nature;
// move exhaustive.zig and perf.zig out of dev/ (rank 3) to a rank 0 folder and drop the list
// leaves every layer may call: the exhaustive walks' optimized only guard, the perf laps
const anyone = [_][]const u8{ "dev/exhaustive.zig", "dev/perf.zig" };

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;
    var buf: [4096]u8 = undefined;
    var fw = Io.File.stdout().writer(io, &buf);
    const out = &fw.interface;

    var dir = try Io.Dir.cwd().openDir(io, root, .{ .iterate = true });
    defer dir.close(io);
    var walker = try dir.walk(gpa);
    defer walker.deinit();
    var hits: usize = 0;
    while (try walker.next(io)) |e| {
        if (e.kind != .file or !std.mem.endsWith(u8, e.basename, ".zig")) continue;
        const data = try dir.readFileAlloc(io, e.path, gpa, .unlimited);
        defer gpa.free(data);
        hits += try check(gpa, out, e.path, data);
    }
    try out.flush();
    if (hits != 0) std.process.exit(1);
}

fn check(gpa: std.mem.Allocator, out: *Io.Writer, path: []const u8, data: []const u8) !usize {
    const from = rank_of(path) orelse {
        try out.print("{s}/{s}: no rank (layers.zig ranks)\n", .{ root, path });
        return 1;
    };
    var hits: usize = 0;
    var rest = data;
    const open = "@import(\"";
    while (std.mem.indexOf(u8, rest, open)) |i| {
        rest = rest[i + open.len ..];
        const end = std.mem.indexOfScalar(u8, rest, '"') orelse break;
        const name = rest[0..end];
        if (!std.mem.endsWith(u8, name, ".zig")) continue;
        const dir = std.fs.path.dirname(path) orelse "";
        const target = try std.fs.path.resolvePosix(gpa, &.{ dir, name });
        defer gpa.free(target);
        if (is_anyone(target)) continue;
        const to = rank_of(target) orelse continue;
        if (to <= from) continue;
        try out.print("{s}/{s}: imports {s} above its rank\n", .{ root, path, target });
        hits += 1;
    }
    return hits;
}

fn rank_of(path: []const u8) ?u8 {
    const top = path[0 .. std.mem.indexOfScalar(u8, path, '/') orelse path.len];
    for (ranks) |r| if (std.mem.eql(u8, r[0], top)) return r[1];
    return null;
}

fn is_anyone(path: []const u8) bool {
    for (anyone) |a| if (std.mem.eql(u8, a, path)) return true;
    return false;
}

test "ranks: a system may import art and its peers, never Game or view" {
    const t = std.testing;
    var w: Io.Writer.Allocating = .init(t.allocator);
    defer w.deinit();
    const ok = "const a = @import(\"../art/art.zig\");\nconst l = @import(\"../land/world.zig\");";
    try t.expectEqual(@as(usize, 0), try check(t.allocator, &w.writer, "player/items.zig", ok));
    const up = "const g = @import(\"../Game.zig\");\nconst s = @import(\"../view/scene.zig\");";
    try t.expectEqual(@as(usize, 2), try check(t.allocator, &w.writer, "player/items.zig", up));
    const leaf = "const e = @import(\"../dev/exhaustive.zig\");";
    try t.expectEqual(@as(usize, 0), try check(t.allocator, &w.writer, "player/pad.zig", leaf));
    try t.expectEqual(@as(usize, 0), try check(t.allocator, &w.writer, "Game/Hits.zig", ok));
    const base = "const c = @import(\"../fight/combat.zig\");";
    try t.expectEqual(@as(usize, 1), try check(t.allocator, &w.writer, "art/bodies.zig", base));
}
