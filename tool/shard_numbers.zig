//! build step: what the Shard's hand holds in every frame, his sheets' texts into one blob of rows

// usage: shard_numbers <out.bin> <sheet>_<level>.num.txt..; a line there:
// <move> <facing> <frame> then  shape <x y> <angle> <length> <hot> <seen>  |  reach <px> <wide>  |
// stands <y>  |  closes <share>  |  parts <share>  |  px ..  |
// swim <lean sink drag away> <hand x y> <head x y>; written by
// agent/workfiles/art/alien/game.py, the numbers are said in game/shard_moves.py
const std = @import("std");
const blob = @import("blob");
const shard_rows = @import("shard_rows");

const Words = std.mem.TokenIterator(u8, .scalar);
const facings = [_][]const u8{ "down", "up", "right" };

const Lists = struct {
    clips: std.ArrayList(shard_rows.Clip) = .empty,
    frames: std.ArrayList(shard_rows.Frame) = .empty,
    swims: std.ArrayList(shard_rows.Swim) = .empty,

    fn read(
        lists: *Lists,
        gpa: std.mem.Allocator,
        text: []const u8,
        sheet: u8,
        level: u8,
    ) !void {
        var lines = std.mem.tokenizeScalar(u8, text, '\n');
        while (lines.next()) |line| {
            var words = std.mem.tokenizeScalar(u8, line, ' ');
            try lists.take(gpa, &words, sheet, level);
        }
    }

    fn take(
        lists: *Lists,
        gpa: std.mem.Allocator,
        words: *Words,
        sheet: u8,
        level: u8,
    ) !void {
        const move = words.next() orelse return error.ShardLine;
        const facing = for (facings, 0..) |name, i| {
            if (std.mem.eql(u8, name, words.peek() orelse return error.ShardLine)) break i;
        } else return error.ShardFacing;
        _ = words.next();
        const at = try std.fmt.parseInt(u8, words.next() orelse return error.ShardLine, 10);
        const frame = try lists.frame_of(gpa, move, sheet, level, @intCast(facing), at);
        const what = words.next() orelse return error.ShardLine;
        if (std.mem.eql(u8, what, "shape")) {
            frame.hand = .{ try whole(i8, words, 1), try whole(i8, words, 1) };
            frame.angle = try whole(i16, words, 1);
            frame.length = try whole(u16, words, 10);
            frame.hot = try whole(u8, words, 1);
            frame.seen = try whole(u8, words, 100);
        } else if (std.mem.eql(u8, what, "reach")) {
            frame.reach = try whole(i8, words, 1);
            frame.wide = try whole(u8, words, 1);
        } else if (std.mem.eql(u8, what, "stands")) {
            frame.stands = try whole(i8, words, 1);
        } else if (std.mem.eql(u8, what, "closes")) {
            frame.closes = try whole(u8, words, 100);
        } else if (std.mem.eql(u8, what, "parts")) {
            frame.parts = try whole(u8, words, 100);
        } else if (std.mem.eql(u8, what, "swim")) {
            const clip = &lists.clips.items[lists.clips.items.len - 1];
            if (clip.swims == shard_rows.none) clip.swims = @intCast(lists.swims.items.len);
            while (lists.swims.items.len < clip.swims + at) {
                try lists.swims.append(gpa, shard_rows.still);
            }
            var swim: shard_rows.Swim = undefined;
            const values: *[@sizeOf(shard_rows.Swim) / 2]i16 = @ptrCast(&swim);
            for (values) |*value| value.* = try whole(i16, words, 100);
            try lists.swims.append(gpa, swim);
        } else if (!std.mem.eql(u8, what, "px")) return error.ShardWord;
    }

    // the frame `at` of a move, its clip begun with the first of them
    fn frame_of(
        lists: *Lists,
        gpa: std.mem.Allocator,
        move: []const u8,
        sheet: u8,
        level: u8,
        facing: u8,
        at: u8,
    ) !*shard_rows.Frame {
        var name: [shard_rows.name_bytes]u8 = @splat(0);
        if (move.len >= name.len) return error.ShardName;
        @memcpy(name[0..move.len], move);
        const clips = lists.clips.items;
        const goes_on = clips.len > 0 and clips[clips.len - 1].facing == facing and
            clips[clips.len - 1].level == level and clips[clips.len - 1].sheet == sheet and
            std.mem.eql(u8, &clips[clips.len - 1].move, &name);
        if (!goes_on) try lists.clips.append(gpa, .{
            .move = name,
            .sheet = sheet,
            .level = level,
            .facing = facing,
            .count = 0,
            .first = @intCast(lists.frames.items.len),
            .swims = shard_rows.none,
        });
        const clip = &lists.clips.items[lists.clips.items.len - 1];
        // a frame with nothing to say has no line
        while (clip.count <= at) : (clip.count += 1) try lists.frames.append(gpa, .{});
        return &lists.frames.items[clip.first + at];
    }

    fn bytes(lists: *const Lists, gpa: std.mem.Allocator) ![]const u8 {
        var out: std.ArrayList(u8) = .empty;
        const head: shard_rows.Header = .{
            .stamp = blob.stamp(shard_rows.Header) ^ blob.stamp(shard_rows.Clip) *% 3 ^
                blob.stamp(shard_rows.Frame) *% 5 ^ blob.stamp(shard_rows.Swim) *% 7,
            .clips = @intCast(lists.clips.items.len),
            .frames = @intCast(lists.frames.items.len),
            .swims = @intCast(lists.swims.items.len),
        };
        try out.appendSlice(gpa, std.mem.asBytes(&head));
        try out.appendSlice(gpa, std.mem.sliceAsBytes(lists.clips.items));
        try out.appendSlice(gpa, std.mem.sliceAsBytes(lists.frames.items));
        try out.appendSlice(gpa, std.mem.sliceAsBytes(lists.swims.items));
        return out.items;
    }
};

fn whole(comptime T: type, words: *Words, scale: f64) !T {
    const value = try std.fmt.parseFloat(f64, words.next() orelse return error.ShardLine);
    const scaled = @round(value * scale);
    if (scaled < std.math.minInt(T) or scaled > std.math.maxInt(T)) return error.ShardNumber;
    return @intFromFloat(scaled);
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (args.len < 3) return error.Usage;
    var lists: Lists = .{};
    for (args[2..]) |path| {
        const text = try std.Io.Dir.cwd().readFileAlloc(io, path, arena, .unlimited);
        const name = std.mem.cutSuffix(u8, std.fs.path.basename(path), ".num.txt") orelse
            return error.Usage;
        const level = try std.fmt.parseInt(u8, name[name.len - 1 ..], 10);
        const sheet = for (shard_rows.sheets, 0..) |sheet, i| {
            if (std.mem.eql(u8, sheet, name[0 .. name.len - 2])) break i;
        } else return error.Usage;
        lists.read(arena, text, @intCast(sheet), level) catch |err| {
            std.log.err("shard_numbers: {s}: {t}", .{ path, err });
            return err;
        };
    }
    const data = try lists.bytes(arena);
    try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = args[1], .data = data });
}

test "lines of a move become its frames, one without a line says nothing" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    var lists: Lists = .{};
    try lists.read(arena.allocator(),
        \\heavy right 0 shape 13 -17 223 44.6 1 1.00
        \\heavy right 0 px 347 176
        \\heavy right 0 swim 0.5 0 0 0 0 0 -6 -36
        \\heavy right 2 reach 53 14
    , 1, 3);
    try t.expectEqual(1, lists.clips.items.len);
    try t.expectEqual(3, lists.clips.items[0].count);
    try t.expectEqual(446, lists.frames.items[0].length);
    try t.expectEqual(shard_rows.Frame{}, lists.frames.items[1]);
    try t.expectEqual(53, lists.frames.items[2].reach);
    try t.expectEqual(50, lists.swims.items[0].lean);
}
