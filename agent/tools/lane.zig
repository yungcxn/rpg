const std = @import("std");
const Io = std.Io;
const png = @import("png");
const image_file = @import("image_file.zig");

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
        .text => switch (try text_step(c.arena, c.io, scratch_dir, base.?, ours.?, lane.?)) {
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

test {
    testing.refAllDecls(@This());
}
