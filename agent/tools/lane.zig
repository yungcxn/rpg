//! lane merge tool: a lane worktree into main: text three way, open.json by id, sheet by tile

const std = @import("std");
const Io = std.Io;
const png = @import("png");
const image_file = @import("art").image_file;
const work = @import("work.zig");

const tile = 16;
const scratch_dir = ".zig-cache/lane-merge";
const marker_main = "<<<<<<<" ++ " main";
const marker_lane = ">>>>>>>" ++ " lane";
const recapture_cmd = "zig run agent/tools/ctl.zig -- --launch --headless --arg --capture " ++
    "@tests/live/golden.txt";
const skipped_dirs = [_][]const u8{ "zig-out/", ".zig-cache/", "__pycache__/" };

pub const Action = enum { same, copy, delete, text, tiles, capture, conflict };

pub fn decide(path: []const u8, base: ?[]const u8, ours: ?[]const u8, lane: ?[]const u8) Action {
    if (std.mem.startsWith(u8, path, "tests/golden/frames/") and
        std.mem.endsWith(u8, path, ".bin")) return .capture;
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

fn binary(bytes: []const u8) bool {
    return std.mem.indexOfScalar(u8, bytes[0..@min(bytes.len, 8000)], 0) != null;
}

pub const Tile = struct { x: u32, y: u32 };

pub fn merge_tiles(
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
            if (same_tile(lane, base, t, w, h)) continue;
            if (same_tile(ours, base, t, w, h)) {
                copy_tile(out, lane, t);
            } else if (!same_tile(ours, lane, t, w, h)) {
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

fn same_tile(a: png.Rgba, b: png.Rgba, t: Tile, w: u32, h: u32) bool {
    for (t.y * tile..@min(h, (t.y + 1) * tile)) |y| {
        for (t.x * tile..@min(w, (t.x + 1) * tile)) |x|
            if (pixel(a, x, y) != pixel(b, x, y)) return false;
    }
    return true;
}

fn copy_tile(out: png.Rgba, src: png.Rgba, t: Tile) void {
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
    notes: std.ArrayList([]const u8) = .empty,
    touched_open: bool = false,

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
        if (e[0] == 'R' or e[0] == 'C') if (it.next()) |old| try one(&c, old);
    }
    if (merge and c.touched_open) try lint_open(&c);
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
        .text => if (std.mem.eql(u8, path, work.open_path) or
            std.mem.eql(u8, path, work.done_path))
        {
            if (!try by_key(c, path, base.?, ours.?, lane.?)) action = .conflict;
        } else switch (try text_step(c.arena, c.io, scratch_dir, base.?, ours.?, lane.?)) {
            .refused => {
                try conflict(c, path, "markers of a prior merge remain, resolve them and rerun");
                action = .conflict;
            },
            .unchanged => action = .same,
            .merged => |m| {
                if (!c.dry) try Io.Dir.cwd().writeFile(c.io, .{ .sub_path = path, .data = m.text });
                if (m.hunks > 0) {
                    const why = try std.fmt.allocPrint(c.arena, "hunks {d}, markers left", .{
                        m.hunks,
                    });
                    try conflict(c, path, why);
                    action = .conflict;
                }
            },
        },
        .tiles => if (!try merge_png(c, path, base.?, ours.?, lane.?)) {
            action = .conflict;
        },
    }
    if (action != .conflict) try c.group(action).append(c.arena, path);
}

fn note(c: *Ctx, path: []const u8, line: []const u8) !void {
    try c.notes.append(c.arena, try std.fmt.allocPrint(c.arena, "{s}: {s}", .{ path, line }));
}

fn by_key(c: *Ctx, path: []const u8, base: []const u8, ours: []const u8, lane: []const u8) !bool {
    var lines: std.ArrayList([]const u8) = .empty;
    const is_open = std.mem.eql(u8, path, work.open_path);
    const text = if (is_open)
        open_text(c.arena, base, ours, lane, &lines) catch |e| {
            const why = try std.fmt.allocPrint(c.arena, "{s}, main kept", .{@errorName(e)});
            try conflict(c, path, why);
            return false;
        }
    else
        try done_text(c.arena, base, ours, lane);
    for (lines.items) |line| try note(c, path, line);
    if (std.mem.eql(u8, text, ours)) return true;
    if (!c.dry) try Io.Dir.cwd().writeFile(c.io, .{ .sub_path = path, .data = text });
    c.touched_open = c.touched_open or is_open;
    return true;
}

fn lint_open(c: *Ctx) !void {
    var out: Io.Writer.Allocating = .init(c.arena);
    const hits = try work.lint(c.arena, c.io, Io.Dir.cwd(), null, &out.writer);
    if (hits == 0) return;
    var it = std.mem.splitScalar(u8, out.written(), '\n');
    while (it.next()) |line| if (line.len > 0) try note(c, "work lint", line);
    try conflict(c, work.open_path, "work lint is not clean after the merge, see the notes");
}

fn conflict(c: *Ctx, path: []const u8, why: []const u8) !void {
    try c.conflicts.append(c.arena, try std.fmt.allocPrint(c.arena, "{s}: {s}", .{ path, why }));
}

pub const TextStep = union(enum) {
    refused,
    unchanged,
    merged: struct { text: []const u8, hunks: u32 },
};

fn has_markers(text: []const u8) bool {
    var open = false;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        if (std.mem.startsWith(u8, line, marker_main)) open = true;
        if (open and std.mem.startsWith(u8, line, marker_lane)) return true;
    }
    return false;
}

pub fn text_step(
    arena: std.mem.Allocator,
    io: Io,
    scratch: []const u8,
    base: []const u8,
    ours: []const u8,
    lane: []const u8,
) !TextStep {
    if (has_markers(ours) and !has_markers(base)) return .refused;

    const cwd = Io.Dir.cwd();
    try cwd.createDirPath(io, scratch);
    const names = [_][]const u8{ "ours", "base", "lane" };
    const texts = [_][]const u8{ ours, base, lane };
    var paths: [3][]const u8 = undefined;
    for (names, texts, &paths) |name, text, *path| {
        path.* = try std.fs.path.join(arena, &.{ scratch, name });
        try cwd.writeFile(io, .{ .sub_path = path.*, .data = text });
    }

    const r = try std.process.run(arena, io, .{ .argv = &.{
        "git",    "merge-file", "-p",     "-L", "main", "-L", "base", "-L", "lane",
        paths[0], paths[1],     paths[2],
    } });
    const code = if (r.term == .exited) r.term.exited else 255;
    if (code > 127) return error.MergeFileFailed;
    if (code == 0 and std.mem.eql(u8, r.stdout, ours)) return .unchanged;
    return .{ .merged = .{ .text = r.stdout, .hunks = code } };
}

/// One entry's fields merged three way; hit is set when a field changed both ways (main wins).
fn merge_entry(
    base: ?work.Entry,
    m: work.Entry,
    l: work.Entry,
    hits: *std.ArrayList(Hit),
    gpa: std.mem.Allocator,
) !work.Entry {
    var out = m;
    inline for (comptime std.meta.fieldNames(work.Entry)) |name| {
        if (comptime std.mem.eql(u8, name, "id")) continue;
        const mv = @field(m, name);
        const lv = @field(l, name);
        if (!same(mv, lv)) {
            const take_lane = if (base) |b| same(mv, @field(b, name)) else false;
            const lane_moved = if (base) |b| !same(lv, @field(b, name)) else true;
            if (take_lane) {
                @field(out, name) = lv;
            } else if (lane_moved) try hits.append(gpa, .{ .id = m.id, .field = name });
        }
    }
    return out;
}

const Hit = struct { id: []const u8, field: []const u8 };

fn same(a: anytype, b: @TypeOf(a)) bool {
    const T = @TypeOf(a);
    switch (@typeInfo(T)) {
        .optional => {
            if (a == null or b == null) return a == null and b == null;
            return same(a.?, b.?);
        },
        .pointer => |p| {
            if (p.child == u8) return std.mem.eql(u8, a, b);
            if (a.len != b.len) return false;
            for (a, b) |x, y| if (!same(x, y)) return false;
            return true;
        },
        else => return a == b,
    }
}

pub const OpenMerge = struct { open: work.Open, notes: []const []const u8 };

fn find(entries: []const work.Entry, id: []const u8) ?work.Entry {
    for (entries) |e| if (std.mem.eql(u8, e.id, id)) return e;
    return null;
}

/// open.json by entry id: base, main and lane merged per entry and field (the file's rules in
/// lanes.txt step 6); the notes list what main won and what was kept against a removal.
pub fn merge_open(
    gpa: std.mem.Allocator,
    base: work.Open,
    ours: work.Open,
    lane: work.Open,
) !OpenMerge {
    var out: std.ArrayList(work.Entry) = .empty;
    var notes: std.ArrayList([]const u8) = .empty;
    var hits: std.ArrayList(Hit) = .empty;
    for (ours.entries) |m| {
        const b = find(base.entries, m.id);
        const l = find(lane.entries, m.id) orelse {
            if (b) |be| if (!same_entry(be, m)) {
                try out.append(gpa, m);
                try notes.append(gpa, try std.fmt.allocPrint(
                    gpa,
                    "{s}: removed on the lane, changed on main, kept",
                    .{m.id},
                ));
            };
            if (b == null) try out.append(gpa, m);
            continue;
        };
        try out.append(gpa, try merge_entry(b, m, l, &hits, gpa));
    }
    for (lane.entries) |l| {
        if (find(ours.entries, l.id) != null) continue;
        const b = find(base.entries, l.id) orelse {
            try out.append(gpa, l);
            continue;
        };
        if (same_entry(b, l)) continue;
        try out.append(gpa, l);
        try notes.append(gpa, try std.fmt.allocPrint(
            gpa,
            "{s}: removed on main, changed on the lane, kept",
            .{l.id},
        ));
    }
    for (hits.items) |h| try notes.append(gpa, try std.fmt.allocPrint(
        gpa,
        "{s}: {s} changed on both sides, main kept",
        .{ h.id, h.field },
    ));
    const merged = try work.sorted(gpa, .{ .entries = out.items });
    return .{ .open = merged, .notes = notes.items };
}

fn same_entry(a: work.Entry, b: work.Entry) bool {
    inline for (comptime std.meta.fieldNames(work.Entry)) |name| {
        if (!same(@field(a, name), @field(b, name))) return false;
    }
    return true;
}

fn open_text(
    gpa: std.mem.Allocator,
    base: []const u8,
    ours: []const u8,
    lane: []const u8,
    lines: *std.ArrayList([]const u8),
) ![]const u8 {
    const parse = struct {
        fn one(g: std.mem.Allocator, text: []const u8) !work.Open {
            return std.json.parseFromSliceLeaky(work.Open, g, text, .{});
        }
    }.one;
    const r = try merge_open(gpa, try parse(gpa, base), try parse(gpa, ours), try parse(gpa, lane));
    try lines.appendSlice(gpa, r.notes);
    return work.render(gpa, r.open);
}

/// done.jsonl by line: main's lines, then the lane's lines main lacks and the base never had
/// removed; the newest work.max_done stay.
fn done_text(
    gpa: std.mem.Allocator,
    base: []const u8,
    ours: []const u8,
    lane: []const u8,
) ![]const u8 {
    var out: std.ArrayList([]const u8) = .empty;
    var it = std.mem.splitScalar(u8, ours, '\n');
    while (it.next()) |line| if (line.len > 0) try out.append(gpa, line);
    var added = std.mem.splitScalar(u8, lane, '\n');
    while (added.next()) |line| {
        if (line.len == 0 or has_line(out.items, line)) continue;
        var base_lines = std.mem.splitScalar(u8, base, '\n');
        var in_base = false;
        while (base_lines.next()) |b| in_base = in_base or std.mem.eql(u8, b, line);
        if (!in_base) try out.append(gpa, line);
    }
    const from = out.items.len -| work.max_done;
    var text: Io.Writer.Allocating = .init(gpa);
    for (out.items[from..]) |line| try text.writer.print("{s}\n", .{line});
    return text.written();
}

fn has_line(lines: []const []const u8, line: []const u8) bool {
    for (lines) |l| if (std.mem.eql(u8, l, line)) return true;
    return false;
}

fn merge_png(
    c: *Ctx,
    path: []const u8,
    base: []const u8,
    ours: []const u8,
    lane: []const u8,
) !bool {
    const a = c.arena;
    const b = png.decode(a, base) catch return conflict_false(c, path, image_file.not_rgba8);
    const m = png.decode(a, ours) catch return conflict_false(c, path, image_file.not_rgba8);
    const l = png.decode(a, lane) catch return conflict_false(c, path, image_file.not_rgba8);
    var tiles: std.ArrayList(Tile) = .empty;
    const out = try merge_tiles(a, b, m, l, &tiles);
    if (!c.dry) try image_file.write_png(c.io, a, path, out);
    if (tiles.items.len == 0) return true;
    var why: std.Io.Writer.Allocating = .init(a);
    try why.writer.writeAll("tiles (main kept)");
    for (tiles.items) |t| try why.writer.print(" {d},{d}", .{ t.x, t.y });
    try conflict(c, path, why.written());
    return false;
}

fn conflict_false(c: *Ctx, path: []const u8, why: []const u8) !bool {
    try conflict(c, path, why);
    return false;
}

fn read(c: *Ctx, dir: Io.Dir, path: []const u8) !?[]const u8 {
    return dir.readFileAlloc(c.io, path, c.arena, .unlimited) catch |e| switch (e) {
        error.FileNotFound => null,
        else => e,
    };
}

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
    for (c.notes.items) |x| try out.print("conflict note {s}\n", .{x});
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
    try testing.expectEqual(Action.text, decide("agent/open.json", "x", "y", "z"));
    try testing.expectEqual(Action.tiles, decide("assets/sheet.png", "x", "y", "z"));
    try testing.expectEqual(Action.conflict, decide("a.wav", "x\x00", "y\x00", "z\x00"));
    try testing.expectEqual(Action.conflict, decide("src/a.zig", null, "y", "z"));
    try testing.expectEqual(Action.conflict, decide("src/a.zig", "x", "y", null));
    try testing.expectEqual(Action.conflict, decide("src/a.zig", "x", null, "z"));
}

test "decide: captures never copied" {
    try testing.expectEqual(Action.capture, decide("tests/golden/frames/a.bin", "x", "x", "y"));
    try testing.expectEqual(Action.capture, decide("tests/golden/frames/a.bin", null, null, "y"));
}

fn test_image(gpa: std.mem.Allocator, w: u32, h: u32) !png.Rgba {
    const img: png.Rgba = .{ .w = w, .h = h, .px = try gpa.alloc(u8, w * h * 4) };
    @memset(img.px, 0);
    return img;
}

test "merge_tiles: lane only tiles taken, both changed differently kept as main" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const base = try test_image(a, 48, 32);
    const ours = try test_image(a, 48, 32);
    const lane = try test_image(a, 48, 32);
    lane.at(3, 3).* = .{ 1, 2, 3, 255 };
    ours.at(17, 0).* = .{ 9, 9, 9, 255 };
    ours.at(33, 20).* = .{ 5, 5, 5, 255 };
    lane.at(40, 30).* = .{ 6, 6, 6, 255 };
    ours.at(20, 20).* = .{ 7, 7, 7, 255 };
    lane.at(20, 20).* = .{ 7, 7, 7, 255 };
    var conflicts: std.ArrayList(Tile) = .empty;
    const out = try merge_tiles(a, base, ours, lane, &conflicts);
    try testing.expectEqual([4]u8{ 1, 2, 3, 255 }, out.at(3, 3).*);
    try testing.expectEqual([4]u8{ 9, 9, 9, 255 }, out.at(17, 0).*);
    try testing.expectEqual([4]u8{ 5, 5, 5, 255 }, out.at(33, 20).*);
    try testing.expectEqual([4]u8{ 0, 0, 0, 0 }, out.at(40, 30).*);
    try testing.expectEqual([4]u8{ 7, 7, 7, 255 }, out.at(20, 20).*);
    try testing.expectEqualSlices(Tile, &.{.{ .x = 2, .y = 1 }}, conflicts.items);
}

test "merge_tiles: a lane that grew the sheet brings its new rows" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const base = try test_image(a, 16, 16);
    const ours = try test_image(a, 16, 16);
    ours.at(0, 0).* = .{ 4, 4, 4, 255 };
    const lane = try test_image(a, 16, 40);
    lane.at(5, 35).* = .{ 8, 8, 8, 255 };
    var conflicts: std.ArrayList(Tile) = .empty;
    const out = try merge_tiles(a, base, ours, lane, &conflicts);
    try testing.expectEqual(@as(u32, 40), out.h);
    try testing.expectEqual([4]u8{ 4, 4, 4, 255 }, out.at(0, 0).*);
    try testing.expectEqual([4]u8{ 8, 8, 8, 255 }, out.at(5, 35).*);
    try testing.expectEqual(@as(usize, 0), conflicts.items.len);
}

const Edit = enum { none, replace, insert };

const Slot = struct { main: Edit = .none, lane: Edit = .none };

const slot_gap = 4;
const slot_count_max = 6;
const case_count = 200;

fn render_side(
    out: *Io.Writer,
    slots: []const Slot,
    side: enum { base, main, lane },
) !void {
    for (slots, 0..) |slot, index| {
        const edit = switch (side) {
            .base => Edit.none,
            .main => slot.main,
            .lane => slot.lane,
        };
        const tag: u8 = if (side == .main) 'M' else 'L';
        for (0..slot_gap) |step| {
            if (step != 1) {
                try out.print("keep {d} {d}\n", .{ index, step });
                continue;
            }
            if (edit == .replace) try out.print("{c}{d}_r\n", .{ tag, index }) else {
                try out.print("pivot {d}\n", .{index});
            }
            if (edit == .insert) for (0..2) |extra| {
                try out.print("{c}{d}_i{d}\n", .{ tag, index, extra });
            };
        }
    }
}

fn render_text(arena: std.mem.Allocator, slots: []const Slot, side: anytype) ![]const u8 {
    var out: Io.Writer.Allocating = .init(arena);
    try render_side(&out.writer, slots, side);
    return out.written();
}

fn render_expected(arena: std.mem.Allocator, slots: []const Slot) ![]const u8 {
    var out: Io.Writer.Allocating = .init(arena);
    for (slots, 0..) |slot, index| {
        for (0..slot_gap) |step| {
            if (step != 1) {
                try out.writer.print("keep {d} {d}\n", .{ index, step });
                continue;
            }
            const edits = [_]Edit{ slot.main, slot.lane };
            const tags = [_]u8{ 'M', 'L' };
            var replaced = false;
            for (edits, tags) |edit, tag| if (edit == .replace) {
                try out.writer.print("{c}{d}_r\n", .{ tag, index });
                replaced = true;
            };
            if (!replaced) try out.writer.print("pivot {d}\n", .{index});
            for (edits, tags) |edit, tag| if (edit == .insert) {
                for (0..2) |extra| try out.writer.print("{c}{d}_i{d}\n", .{ tag, index, extra });
            };
        }
    }
    return out.written();
}

fn count_lines_with(text: []const u8, needle: []const u8) usize {
    var count: usize = 0;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        if (std.mem.startsWith(u8, line, needle)) count += 1;
    }
    return count;
}

fn expect_markers_flat(text: []const u8, hunks: usize) !void {
    var depth: usize = 0;
    var opened: usize = 0;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        if (std.mem.startsWith(u8, line, marker_main)) {
            try testing.expectEqual(@as(usize, 0), depth);
            depth = 1;
            opened += 1;
        } else if (std.mem.startsWith(u8, line, marker_lane)) {
            try testing.expectEqual(@as(usize, 1), depth);
            depth = 0;
        }
    }
    try testing.expectEqual(@as(usize, 0), depth);
    try testing.expectEqual(hunks, opened);
}

fn tmp_scratch(tmp: *testing.TmpDir, arena: std.mem.Allocator) ![]const u8 {
    return std.fs.path.join(arena, &.{ ".zig-cache", "tmp", &tmp.sub_path });
}

test "text_step: a rerun after a conflict is refused, after a clean merge unchanged" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    const scratch = try tmp_scratch(&tmp, a);
    const slots = [_]Slot{
        .{ .main = .insert, .lane = .insert },
        .{ .lane = .insert },
        .{ .main = .replace },
    };
    const base = try render_text(a, &slots, .base);
    const ours = try render_text(a, &slots, .main);
    const lane = try render_text(a, &slots, .lane);

    const first = try text_step(a, testing.io, scratch, base, ours, lane);
    try testing.expectEqual(@as(u32, 1), first.merged.hunks);
    try expect_markers_flat(first.merged.text, 1);
    try testing.expectEqual(@as(usize, 1), count_lines_with(first.merged.text, "L1_i0"));

    const second = try text_step(a, testing.io, scratch, base, first.merged.text, lane);
    try testing.expect(second == .refused);

    const clean_slots = [_]Slot{
        .{ .main = .insert },
        .{ .lane = .insert },
        .{ .lane = .replace },
    };
    const clean_base = try render_text(a, &clean_slots, .base);
    const clean_ours = try render_text(a, &clean_slots, .main);
    const clean_lane = try render_text(a, &clean_slots, .lane);
    const clean = try text_step(a, testing.io, scratch, clean_base, clean_ours, clean_lane);
    try testing.expectEqual(@as(u32, 0), clean.merged.hunks);
    const again = try text_step(a, testing.io, scratch, clean_base, clean.merged.text, clean_lane);
    try testing.expect(again == .unchanged);
}

test "text_step: seeded three way cases, hunks once, markers flat, disjoint equals textbook" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    const scratch = try tmp_scratch(&tmp, a);
    var prng: std.Random.DefaultPrng = .init(0x1a4e);
    const random = prng.random();

    for (0..case_count) |_| {
        var slots: [slot_count_max]Slot = undefined;
        const count = random.intRangeAtMost(usize, 1, slot_count_max);
        var overlaps: u32 = 0;
        for (slots[0..count]) |*slot| {
            slot.* = .{};
            switch (random.uintLessThan(u8, 5)) {
                0 => slot.main = random.enumValue(Edit),
                1 => slot.lane = random.enumValue(Edit),
                2 => {
                    slot.main = .insert;
                    slot.lane = .insert;
                },
                3 => {
                    slot.main = .replace;
                    slot.lane = .replace;
                },
                else => {},
            }
            if (slot.main != .none and slot.lane != .none) overlaps += 1;
        }
        const live = slots[0..count];
        const base = try render_text(a, live, .base);
        const ours = try render_text(a, live, .main);
        const lane = try render_text(a, live, .lane);

        const first = try text_step(a, testing.io, scratch, base, ours, lane);
        if (eql(ours, lane)) {
            try testing.expect(first == .unchanged);
            continue;
        }
        const text = switch (first) {
            .merged => |m| m.text,
            .unchanged => ours,
            .refused => return error.TestUnexpectedResult,
        };
        const hunks: u32 = switch (first) {
            .merged => |m| m.hunks,
            else => 0,
        };
        try expect_markers_flat(text, hunks);
        try testing.expectEqual(hunks, count_lines_with(text, marker_main));

        for (live, 0..) |slot, index| {
            if (slot.lane == .none) continue;
            const needle = try std.fmt.allocPrint(a, "L{d}_", .{index});
            const expected: usize = if (slot.lane == .insert) 2 else 1;
            try testing.expectEqual(expected, count_lines_with(text, needle));
        }

        if (overlaps == 0) {
            try testing.expectEqual(@as(u32, 0), hunks);
            try testing.expectEqualStrings(try render_expected(a, live), text);
        }

        const rerun = try text_step(a, testing.io, scratch, base, text, lane);
        if (hunks > 0) try testing.expect(rerun == .refused) else {
            try testing.expect(rerun == .unchanged);
        }
    }
}

const Pick = enum { absent, same, changed, other, removed };

fn variant(comptime T: type, index: usize) T {
    return switch (@typeInfo(T)) {
        .optional => |o| if (index == 0) null else variant(o.child, index),
        .@"enum" => @fromBackingInt(@intCast(index)),
        .int => @intCast(index),
        .pointer => |p| if (p.child == u8)
            (&[_][]const u8{ "v0", "v1", "v2" })[index]
        else
            (&[_][]const []const u8{ &.{}, &.{"n"}, &.{ "n", "m" } })[index],
        else => @compileError("no variant for " ++ @typeName(T)),
    };
}

fn probe(base: ?work.Entry, m: work.Entry, l: work.Entry) !struct {
    entry: work.Entry,
    notes: usize,
} {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const be: []const work.Entry = if (base) |b| &.{b} else &.{};
    const r = try merge_open(
        arena.allocator(),
        .{ .entries = be },
        .{ .entries = &.{m} },
        .{ .entries = &.{l} },
    );
    try testing.expectEqual(@as(usize, 1), r.open.entries.len);
    return .{ .entry = r.open.entries[0], .notes = r.notes.len };
}

const seed: work.Entry = .{ .id = "e", .title = "t", .state = .idea, .at = "2026-12-07 00:00" };
const changed: work.Entry = .{ .id = "e", .title = "changed", .state = .idea, .at = seed.at };
const other: work.Entry = .{ .id = "e", .title = "other", .state = .idea, .at = seed.at };

test "merge_open: every field, every (base present or not, main, lane) value triple walked" {
    inline for (comptime std.meta.fieldNames(work.Entry)) |name| {
        if (comptime std.mem.eql(u8, name, "id")) continue;
        for ([_]bool{ false, true }) |has_base| {
            for (0..3) |bi| for (0..3) |mi| for (0..3) |li| {
                const bv = variant(@FieldType(work.Entry, name), bi);
                const mv = variant(@FieldType(work.Entry, name), mi);
                const lv = variant(@FieldType(work.Entry, name), li);
                var b = seed;
                var m = seed;
                var l = seed;
                @field(b, name) = bv;
                @field(m, name) = mv;
                @field(l, name) = lv;
                const r = try probe(if (has_base) b else null, m, l);
                const m_eq_l = same(mv, lv);
                const take_lane = has_base and !m_eq_l and same(mv, bv);
                const expect = if (take_lane) lv else mv;
                try testing.expect(same(expect, @field(r.entry, name)));
                const both = !m_eq_l and (if (has_base) !same(mv, bv) and !same(lv, bv) else true);
                try testing.expectEqual(@as(usize, @intFromBool(both)), r.notes);
            };
        }
    }
}

test "merge_open: every (base present, main, lane) entry case walked" {
    const picks = [_]Pick{ .same, .changed, .other, .removed };
    for ([_]bool{ false, true }) |has_base| {
        for (picks) |mp| for (picks) |lp| {
            var arena: std.heap.ArenaAllocator = .init(testing.allocator);
            defer arena.deinit();
            const a = arena.allocator();
            const be: []const work.Entry = if (has_base) &.{seed} else &.{};
            const side = struct {
                fn of(p: Pick) []const work.Entry {
                    return switch (p) {
                        .same => &.{seed},
                        .changed => &.{changed},
                        .other => &.{other},
                        else => &.{},
                    };
                }
            }.of;
            const r = try merge_open(
                a,
                .{ .entries = be },
                .{ .entries = side(mp) },
                .{ .entries = side(lp) },
            );
            const m_gone = mp == .removed;
            const l_gone = lp == .removed;
            const kept = if (m_gone and l_gone) false else if (m_gone)
                !has_base or lp != .same
            else if (l_gone)
                !has_base or mp != .same
            else
                true;
            try testing.expectEqual(@as(usize, @intFromBool(kept)), r.open.entries.len);
            if (!kept) {
                try testing.expectEqual(@as(usize, 0), r.notes.len);
                continue;
            }
            const m_title = side(mp);
            const l_title = side(lp);
            const want = if (m_gone) l_title[0].title else if (l_gone) m_title[0].title else blk: {
                const mt = m_title[0].title;
                const lt = l_title[0].title;
                if (std.mem.eql(u8, mt, lt)) break :blk mt;
                if (has_base and std.mem.eql(u8, mt, seed.title)) break :blk lt;
                break :blk mt;
            };
            try testing.expectEqualStrings(want, r.open.entries[0].title);
            const note_expected = (m_gone or l_gone) and has_base or
                (!m_gone and !l_gone and !std.mem.eql(u8, m_title[0].title, l_title[0].title) and
                    (!has_base or (mp != .same and lp != .same)));
            try testing.expectEqual(@as(usize, @intFromBool(note_expected)), r.notes.len);
        };
    }
}

test "merge_open: result is sorted and renders to a lint clean pretty print" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    var late = seed;
    late.id = "late";
    late.at = "2026-12-08 00:00";
    var early = seed;
    early.id = "early";
    early.at = "2026-12-01 00:00";
    var ready = seed;
    ready.id = "ready";
    ready.state = .ready;
    const r = try merge_open(
        a,
        .{ .entries = &.{} },
        .{ .entries = &.{ late, early } },
        .{ .entries = &.{ready} },
    );
    try testing.expectEqualStrings("ready", r.open.entries[0].id);
    try testing.expectEqualStrings("early", r.open.entries[1].id);
    const text = try work.render(a, r.open);
    const again = try work.render(a, try work.sorted(a, try std.json.parseFromSliceLeaky(
        work.Open,
        a,
        text,
        .{},
    )));
    try testing.expectEqualStrings(text, again);
}

test "merge_open: a real pair, 2026-12-06 main moved entries, the lane changed its own" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const base =
        \\{"entries":[
        \\{"id":"q-freesound-token","title":"your freesound api token","state":"waits"
        \\ ,"at":"2026-12-06 00:30"
        \\ ,"notes":["needed for the first search"]},
        \\{"id":"scratch-cleanup","title":"trash finished scratch","state":"ready"
        \\ ,"at":"2026-12-05 00:00"},
        \\{"id":"cyborg-dash","title":"cyborg dash","state":"ready"
        \\ ,"at":"2026-12-06 14:00"
        \\ ,"notes":["old note"]},
        \\{"id":"combat-old3","title":"old three blades","state":"ready"
        \\ ,"at":"2026-12-06 14:00"}]}
    ;
    const ours =
        \\{"entries":[
        \\{"id":"scratch-cleanup","title":"trash finished scratch","state":"ready"
        \\ ,"at":"2026-12-05 00:00"},
        \\{"id":"cyborg-dash","title":"cyborg dash","state":"running"
        \\ ,"at":"2026-12-06 22:49"
        \\ ,"notes":["round 3"]
        \\ ,"job":"cyborg-3-4","lane":"cyborg-3"},
        \\{"id":"combat-old3","title":"old three blades","state":"running"
        \\ ,"at":"2026-12-06 22:50"
        \\ ,"job":"combat-old3-1","lane":"combat-old3"}]}
    ;
    const lane =
        \\{"entries":[
        \\{"id":"q-freesound-token","title":"your freesound api token","state":"waits"
        \\ ,"at":"2026-12-06 00:30"
        \\ ,"notes":["needed for the first search"]},
        \\{"id":"scratch-cleanup","title":"trash finished scratch","state":"ready"
        \\ ,"at":"2026-12-05 00:00"},
        \\{"id":"cyborg-dash","title":"cyborg dash","state":"ready"
        \\ ,"at":"2026-12-06 14:00"
        \\ ,"notes":["old note","lane note"]},
        \\{"id":"combat-old3","title":"old three blades","state":"ready"
        \\ ,"at":"2026-12-06 14:00"},
        \\{"id":"cyborg-sounds-idea","title":"noticed in the lane","state":"idea"
        \\ ,"at":"2026-12-07 01:00"}]}
    ;
    var lines: std.ArrayList([]const u8) = .empty;
    const text = try open_text(a, base, ours, lane, &lines);
    const out = try std.json.parseFromSliceLeaky(work.Open, a, text, .{});
    try testing.expectEqual(@as(usize, 4), out.entries.len);
    try testing.expectEqual(@as(?usize, null), find_index(out.entries, "q-freesound-token"));
    try testing.expect(find_index(out.entries, "cyborg-sounds-idea") != null);
    const dash = find(out.entries, "cyborg-dash").?;
    try testing.expectEqual(work.State.running, dash.state);
    try testing.expectEqualStrings("cyborg-3-4", dash.job.?);
    try testing.expectEqualStrings("round 3", dash.notes[0]);
    try testing.expectEqual(@as(usize, 1), lines.items.len);
    try testing.expect(std.mem.indexOf(u8, lines.items[0], "cyborg-dash: notes") != null);
    try testing.expectEqualStrings(text, try work.render(a, try work.sorted(a, out)));
}

fn find_index(entries: []const work.Entry, id: []const u8) ?usize {
    for (entries, 0..) |e, i| if (std.mem.eql(u8, e.id, id)) return i;
    return null;
}

test "done_text: union by line, a line main dropped stays dropped" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const out = try done_text(a, "a\nb\n", "b\nm\n", "a\nb\nl\n");
    try testing.expectEqualStrings("b\nm\nl\n", out);
}

test {
    testing.refAllDecls(@This());
}
