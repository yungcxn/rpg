// lane: merge a lane's worktree into the main checkout (playbooks/lanes.txt step 5). The base
// is the worktree's HEAD; files main did not touch since are copied, text merges three way
// (git merge-file, markers left), png tile by tile (16 px), golden frame captures are never
// copied but marked for rewrite. status prints the same decisions and writes nothing.
// usage (from the main checkout): zig build lane -- <status|merge> <worktree>
const std = @import("std");
const Io = std.Io;
const png = @import("png");

const tile = 16;
const base_tmp = ".zig-cache/lane-base";
const recapture_cmd = "zig run agent/tools/ctl.zig -- --launch --headless --arg --capture " ++
    "@tests/live/golden.txt";
const skipped_dirs = [_][]const u8{ "zig-out/", ".zig-cache/", "__pycache__/" };

pub const Action = enum { same, copy, delete, text, tiles, capture, conflict };

/// What to do with one changed path from its base, ours (main checkout) and lane bytes
/// (null: no file).
pub fn decide(path: []const u8, base: ?[]const u8, ours: ?[]const u8, lane: ?[]const u8) Action {
    if (std.mem.startsWith(u8, path, "tests/golden/frames/") and
        std.mem.endsWith(u8, path, ".bin")) return .capture;
    if (std.mem.startsWith(u8, path, "agent/log/lane-") and lane != null) return .copy;
    if (eql(ours, lane)) return .same;
    if (eql(ours, base)) return if (lane == null) .delete else .copy;
    const b = base orelse return .conflict;
    const m = ours orelse return .conflict;
    const l = lane orelse return .conflict;
    if (std.mem.endsWith(u8, path, ".png")) return .tiles;
    if (binary(b) or binary(m) or binary(l)) return .conflict;
    return .text;
}

fn eql(a: ?[]const u8, b: ?[]const u8) bool {
    if (a == null or b == null) return a == null and b == null;
    return std.mem.eql(u8, a.?, b.?);
}

// git's test: a nul byte in the first 8000 bytes
fn binary(bytes: []const u8) bool {
    return std.mem.indexOfScalar(u8, bytes[0..@min(bytes.len, 8000)], 0) != null;
}

pub const Tile = struct { x: u32, y: u32 };

/// Main's pixels with every tile only the lane changed taken from the lane; a tile both
/// changed differently stays main's and goes to conflicts. Sizes may differ (a grown sheet):
/// the result is the larger, missing pixels count as clear.
pub fn mergeTiles(
    gpa: std.mem.Allocator,
    base: png.Rgba,
    ours: png.Rgba,
    lane: png.Rgba,
    conflicts: *std.ArrayList(Tile),
) !png.Rgba {
    const w = @max(ours.w, lane.w);
    const h = @max(ours.h, lane.h);
    const out: png.Rgba = .{ .w = w, .h = h, .px = try gpa.alloc(u8, @as(usize, w) * h * 4) };
    for (0..h) |y| for (0..w) |x| {
        out.at(x, y).* = @bitCast(pixel(ours, x, y));
    };
    var ty: u32 = 0;
    while (ty * tile < h) : (ty += 1) {
        var tx: u32 = 0;
        while (tx * tile < w) : (tx += 1) {
            const t: Tile = .{ .x = tx, .y = ty };
            if (sameTile(lane, base, t, w, h)) continue;
            if (sameTile(ours, base, t, w, h)) {
                copyTile(out, lane, t);
            } else if (!sameTile(ours, lane, t, w, h)) {
                try conflicts.append(gpa, t);
            }
        }
    }
    return out;
}

fn pixel(img: png.Rgba, x: usize, y: usize) u32 {
    if (x >= img.w or y >= img.h) return 0;
    return @bitCast(img.at(x, y).*);
}

fn sameTile(a: png.Rgba, b: png.Rgba, t: Tile, w: u32, h: u32) bool {
    for (t.y * tile..@min(h, (t.y + 1) * tile)) |y| {
        for (t.x * tile..@min(w, (t.x + 1) * tile)) |x|
            if (pixel(a, x, y) != pixel(b, x, y)) return false;
    }
    return true;
}

fn copyTile(out: png.Rgba, src: png.Rgba, t: Tile) void {
    for (t.y * tile..@min(out.h, (t.y + 1) * tile)) |y| {
        for (t.x * tile..@min(out.w, (t.x + 1) * tile)) |x|
            out.at(x, y).* = @bitCast(pixel(src, x, y));
    }
}

const Ctx = struct {
    io: Io,
    arena: std.mem.Allocator,
    wt: []const u8,
    wt_dir: Io.Dir,
    base_rev: []const u8,
    dry: bool,
    groups: [std.enums.values(Action).len]std.ArrayList([]const u8) = @splat(.empty),
    conflicts: std.ArrayList([]const u8) = .empty,

    fn group(c: *Ctx, a: Action) *std.ArrayList([]const u8) {
        return &c.groups[@backingInt(a)];
    }
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    const merge = args.len == 3 and std.mem.eql(u8, args[1], "merge");
    if (args.len != 3 or !(merge or std.mem.eql(u8, args[1], "status"))) {
        std.debug.print("usage: zig build lane -- <status|merge> <worktree>\n", .{});
        std.process.exit(2);
    }
    const wt = args[2];
    const head = try git(arena, io, &.{ "git", "-C", wt, "rev-parse", "HEAD" });
    var c: Ctx = .{
        .io = io,
        .arena = arena,
        .wt = wt,
        .wt_dir = try Io.Dir.cwd().openDir(io, wt, .{}),
        .base_rev = std.mem.trimEnd(u8, head orelse return error.NotAWorktree, "\n"),
        .dry = !merge,
    };
    const status = try git(arena, io, &.{
        "git", "-C", wt, "status", "--porcelain=v1", "-z", "--untracked-files=all",
    });
    var it = std.mem.splitScalar(u8, status orelse return error.GitStatusFailed, 0);
    while (it.next()) |e| {
        if (e.len < 4) continue;
        try one(&c, e[3..]);
        // a rename names its old path next, gone in the lane
        if (e[0] == 'R' or e[0] == 'C') if (it.next()) |old| try one(&c, old);
    }
    try report(&c);
    if (merge and c.conflicts.items.len > 0) std.process.exit(1);
}

fn one(c: *Ctx, path: []const u8) !void {
    if (std.mem.eql(u8, path, "rpg")) return;
    inline for (skipped_dirs) |d| if (std.mem.startsWith(u8, path, d) or
        std.mem.indexOf(u8, path, "/" ++ d) != null) return;
    const spec = try std.fmt.allocPrint(c.arena, "{s}:{s}", .{ c.base_rev, path });
    const base = try git(c.arena, c.io, &.{ "git", "-C", c.wt, "cat-file", "blob", spec });
    const ours = try read(c, Io.Dir.cwd(), path);
    const lane = try read(c, c.wt_dir, path);
    var action = decide(path, base, ours, lane);
    switch (action) {
        .same, .capture => {},
        .copy => if (!c.dry) try c.wt_dir.copyFile(path, Io.Dir.cwd(), path, c.io, .{
            .make_path = true,
        }),
        .delete => if (!c.dry) try Io.Dir.cwd().deleteFile(c.io, path),
        .conflict => try conflict(c, path, if (base == null)
            "added on both sides"
        else if (ours == null or lane == null)
            "deleted on one side"
        else
            "binary, main kept"),
        .text => if (try mergeText(c, path, base.?)) |n| {
            try conflict(c, path, try std.fmt.allocPrint(c.arena, "hunks {d}, markers left", .{n}));
            action = .conflict;
        },
        .tiles => if (!try mergePng(c, path, base.?, ours.?, lane.?)) {
            action = .conflict;
        },
    }
    if (action != .conflict) try c.group(action).append(c.arena, path);
}

fn conflict(c: *Ctx, path: []const u8, why: []const u8) !void {
    try c.conflicts.append(c.arena, try std.fmt.allocPrint(c.arena, "{s}: {s}", .{ path, why }));
}

/// The conflict count, null when clean; main's file holds the result (markers on conflict).
fn mergeText(c: *Ctx, path: []const u8, base: []const u8) !?u32 {
    try Io.Dir.cwd().createDirPath(c.io, ".zig-cache");
    try Io.Dir.cwd().writeFile(c.io, .{ .sub_path = base_tmp, .data = base });
    const lane = try std.fs.path.join(c.arena, &.{ c.wt, path });
    const r = try std.process.run(c.arena, c.io, .{ .argv = &.{
        "git",  "merge-file", if (c.dry) "-p" else "-q", "-L", "main", "-L", "base", "-L",
        "lane", path,         base_tmp,                  lane,
    } });
    const code = if (r.term == .exited) r.term.exited else 255;
    if (code == 0) return null;
    // git exits with the conflict count up to 127, higher on an error
    if (code > 127) return error.MergeFileFailed;
    return code;
}

/// False when a tile conflicts (listed, main's kept) or a png is not rgba8.
fn mergePng(c: *Ctx, path: []const u8, base: []const u8, ours: []const u8, lane: []const u8) !bool {
    const a = c.arena;
    const b = png.decode(a, base) catch return conflictFalse(c, path, "png not 8 bit rgba");
    const m = png.decode(a, ours) catch return conflictFalse(c, path, "png not 8 bit rgba");
    const l = png.decode(a, lane) catch return conflictFalse(c, path, "png not 8 bit rgba");
    var tiles: std.ArrayList(Tile) = .empty;
    const out = try mergeTiles(a, b, m, l, &tiles);
    if (!c.dry) try Io.Dir.cwd().writeFile(c.io, .{
        .sub_path = path,
        .data = try png.encode(a, out),
    });
    if (tiles.items.len == 0) return true;
    var why: std.Io.Writer.Allocating = .init(a);
    try why.writer.writeAll("tiles (main kept)");
    for (tiles.items) |t| try why.writer.print(" {d},{d}", .{ t.x, t.y });
    try conflict(c, path, why.written());
    return false;
}

fn conflictFalse(c: *Ctx, path: []const u8, why: []const u8) !bool {
    try conflict(c, path, why);
    return false;
}

fn read(c: *Ctx, dir: Io.Dir, path: []const u8) !?[]const u8 {
    return dir.readFileAlloc(c.io, path, c.arena, .unlimited) catch |e| switch (e) {
        error.FileNotFound => null,
        else => e,
    };
}

/// Stdout of a git command, null when it failed.
fn git(arena: std.mem.Allocator, io: Io, argv: []const []const u8) !?[]const u8 {
    const r = try std.process.run(arena, io, .{ .argv = argv });
    return if (r.term == .exited and r.term.exited == 0) r.stdout else null;
}

fn report(c: *Ctx) !void {
    var buf: [4096]u8 = undefined;
    var fw = Io.File.stdout().writer(c.io, &buf);
    const out = &fw.interface;
    const verb = if (c.dry) "would" else "did";
    const merged = c.group(.text).items.len + c.group(.tiles).items.len;
    const rev = c.base_rev[0..@min(7, c.base_rev.len)];
    try out.print("lane {s} (base {s}, {s}): copy {d}, merge {d}, delete {d}, same {d}\n", .{
        c.wt,   rev,                        verb,                     c.group(.copy).items.len,
        merged, c.group(.delete).items.len, c.group(.same).items.len,
    });
    if (c.dry) for (std.enums.values(Action)) |a| {
        const paths = c.group(a).items;
        if (paths.len == 0 or a == .capture) continue;
        try out.print("{s}:", .{@tagName(a)});
        for (paths) |p| try out.print(" {s}", .{p});
        try out.writeAll("\n");
    };
    for (c.conflicts.items) |x| try out.print("conflict {s}\n", .{x});
    const captures = c.group(.capture).items.len;
    if (captures > 0) {
        try out.print("recapture: yes, {d} captures not copied: {s}\n", .{
            captures, recapture_cmd,
        });
    } else try out.writeAll("recapture: no\n");
    try out.flush();
}

const testing = std.testing;

test "decide: untouched main takes the lane, both sides merge by kind" {
    try testing.expectEqual(Action.copy, decide("src/a.zig", "x", "x", "y"));
    try testing.expectEqual(Action.copy, decide("src/new.zig", null, null, "y"));
    try testing.expectEqual(Action.delete, decide("src/a.zig", "x", "x", null));
    try testing.expectEqual(Action.same, decide("src/a.zig", "x", "y", "y"));
    try testing.expectEqual(Action.text, decide("agent/open.txt", "x", "y", "z"));
    try testing.expectEqual(Action.tiles, decide("assets/sheet.png", "x", "y", "z"));
    try testing.expectEqual(Action.conflict, decide("a.wav", "x\x00", "y\x00", "z\x00"));
    try testing.expectEqual(Action.conflict, decide("src/a.zig", null, "y", "z"));
    try testing.expectEqual(Action.conflict, decide("src/a.zig", "x", "y", null));
    try testing.expectEqual(Action.conflict, decide("src/a.zig", "x", null, "z"));
}

test "decide: captures never copied, lane logs always" {
    try testing.expectEqual(Action.capture, decide("tests/golden/frames/a.bin", "x", "x", "y"));
    try testing.expectEqual(Action.capture, decide("tests/golden/frames/a.bin", null, null, "y"));
    try testing.expectEqual(Action.copy, decide("agent/log/lane-a.txt", null, "y", "z"));
    try testing.expectEqual(Action.copy, decide("agent/log/lane-a.txt", null, null, "z"));
}

fn testImage(gpa: std.mem.Allocator, w: u32, h: u32) !png.Rgba {
    const img: png.Rgba = .{ .w = w, .h = h, .px = try gpa.alloc(u8, w * h * 4) };
    @memset(img.px, 0);
    return img;
}

test "mergeTiles: lane only tiles taken, both changed differently kept as main" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const base = try testImage(a, 48, 32);
    const ours = try testImage(a, 48, 32);
    const lane = try testImage(a, 48, 32);
    lane.at(3, 3).* = .{ 1, 2, 3, 255 };
    ours.at(17, 0).* = .{ 9, 9, 9, 255 };
    ours.at(33, 20).* = .{ 5, 5, 5, 255 };
    lane.at(40, 30).* = .{ 6, 6, 6, 255 };
    ours.at(20, 20).* = .{ 7, 7, 7, 255 };
    lane.at(20, 20).* = .{ 7, 7, 7, 255 };
    var conflicts: std.ArrayList(Tile) = .empty;
    const out = try mergeTiles(a, base, ours, lane, &conflicts);
    try testing.expectEqual([4]u8{ 1, 2, 3, 255 }, out.at(3, 3).*);
    try testing.expectEqual([4]u8{ 9, 9, 9, 255 }, out.at(17, 0).*);
    try testing.expectEqual([4]u8{ 5, 5, 5, 255 }, out.at(33, 20).*);
    try testing.expectEqual([4]u8{ 0, 0, 0, 0 }, out.at(40, 30).*);
    try testing.expectEqual([4]u8{ 7, 7, 7, 255 }, out.at(20, 20).*);
    try testing.expectEqualSlices(Tile, &.{.{ .x = 2, .y = 1 }}, conflicts.items);
}

test "mergeTiles: a lane that grew the sheet brings its new rows" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const base = try testImage(a, 16, 16);
    const ours = try testImage(a, 16, 16);
    ours.at(0, 0).* = .{ 4, 4, 4, 255 };
    const lane = try testImage(a, 16, 40);
    lane.at(5, 35).* = .{ 8, 8, 8, 255 };
    var conflicts: std.ArrayList(Tile) = .empty;
    const out = try mergeTiles(a, base, ours, lane, &conflicts);
    try testing.expectEqual(@as(u32, 40), out.h);
    try testing.expectEqual([4]u8{ 4, 4, 4, 255 }, out.at(0, 0).*);
    try testing.expectEqual([4]u8{ 8, 8, 8, 255 }, out.at(5, 35).*);
    try testing.expectEqual(@as(usize, 0), conflicts.items.len);
}

test {
    testing.refAllDecls(@This());
}
