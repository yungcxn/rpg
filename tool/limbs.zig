//! build step: the numbers of the alien's limbs, his texts of them into one blob of rows

// usage: limbs <out.bin> <sheet>_<level>.num.txt..; a line there: <move> <facing> <frame> then
// arm <j> <13 numbers> <front> <smears> | leg <j> <hip> <foot> <up> <over> <led> <near> |
// ground <y> <ring> | face <x> <y> | fire <arm> | px <count> (what the frame came to, not read)
const std = @import("std");
const blob = @import("blob");
const rows = @import("limb_rows");

const Facing = enum { down, up, right };

const Lists = struct {
    clips: std.ArrayList(rows.Clip) = .empty,
    frames: std.ArrayList(rows.Frame) = .empty,
    arms: std.ArrayList(rows.Arm) = .empty,
    legs: std.ArrayList(rows.Leg) = .empty,

    fn read(lists: *Lists, arena: std.mem.Allocator, text: []const u8, level: u8) !void {
        var lines = std.mem.tokenizeScalar(u8, text, '\n');
        const base = lists.clips.items.len;
        while (lines.next()) |line| {
            var words = std.mem.tokenizeScalar(u8, line, ' ');
            try lists.take(arena, &words, level, base);
        }
    }

    fn take(
        lists: *Lists,
        arena: std.mem.Allocator,
        words: *Words,
        level: u8,
        base: usize,
    ) !void {
        const move = words.next() orelse return error.LimbLine;
        const facing = std.meta.stringToEnum(Facing, words.next() orelse "") orelse
            return error.LimbLine;
        const at = try std.fmt.parseInt(u16, words.next() orelse "", 10);
        if (at == 0 and !lists.goes_on(base, move, facing)) {
            var clip: rows.Clip = .{
                .move = @splat(0),
                .first = @intCast(lists.frames.items.len),
                .count = 0,
                .level = level,
                .facing = @backingInt(facing),
            };
            if (move.len > rows.name_bytes) return error.LimbName;
            @memcpy(clip.move[0..move.len], move);
            try lists.clips.append(arena, clip);
        }
        if (!lists.goes_on(base, move, facing)) return error.LimbOrder;
        const clip = &lists.clips.items[lists.clips.items.len - 1];
        if (at == clip.count) {
            clip.count += 1;
            try lists.frames.append(arena, .{
                .first_arm = @intCast(lists.arms.items.len),
                .first_leg = @intCast(lists.legs.items.len),
                .ground = 0,
                .ring = 0,
                .face = @splat(rows.no_face),
                .arms = 0,
                .legs = 0,
                .fire = rows.no_fire,
            });
        }
        if (at + 1 != clip.count) return error.LimbOrder;
        const frame = &lists.frames.items[lists.frames.items.len - 1];
        const Kind = enum { arm, leg, ground, face, fire, px };
        switch (std.meta.stringToEnum(Kind, words.next() orelse "") orelse return error.LimbLine) {
            .arm => {
                if (try whole(words) != frame.arms) return error.LimbOrder;
                frame.arms += 1;
                try lists.arms.append(arena, try arm_of(words));
            },
            .leg => {
                if (try whole(words) != frame.legs) return error.LimbOrder;
                frame.legs += 1;
                try lists.legs.append(arena, .{
                    .hip = .{ try scaled(words, 100), try scaled(words, 10) },
                    .foot = .{ try scaled(words, 10), try scaled(words, 10) },
                    .up = try scaled(words, 10),
                    .flags = .{
                        .over = try whole(words) == 1,
                        .led = try whole(words) == 1,
                        .near = try whole(words) == 1,
                    },
                });
            },
            .ground => {
                frame.ground = try scaled(words, 10);
                frame.ring = try scaled(words, 100);
            },
            .face => frame.face = .{ try scaled(words, 10), try scaled(words, 10) },
            .fire => frame.fire = @intCast(try whole(words)),
            .px => return,
        }
        if (words.next() != null) return error.LimbLine;
    }

    fn goes_on(lists: *const Lists, base: usize, move: []const u8, facing: Facing) bool {
        if (lists.clips.items.len == base) return false;
        const clip = &lists.clips.items[lists.clips.items.len - 1];
        const same = std.mem.eql(u8, std.mem.sliceTo(&clip.move, 0), move);
        return same and clip.facing == @backingInt(facing);
    }

    // where he stands his legs are the same for a hundred frames: kept once
    fn share_legs(lists: *Lists) void {
        var kept: usize = 0;
        var last: ?rows.Frame = null;
        for (lists.frames.items) |*frame| {
            const own = lists.legs.items[frame.first_leg..][0..frame.legs];
            if (last) |before| {
                const old = lists.legs.items[before.first_leg..][0..before.legs];
                if (std.mem.eql(u8, std.mem.sliceAsBytes(old), std.mem.sliceAsBytes(own))) {
                    frame.first_leg = before.first_leg;
                    continue;
                }
            }
            std.mem.copyForwards(rows.Leg, lists.legs.items[kept..][0..own.len], own);
            frame.first_leg = @intCast(kept);
            kept += own.len;
            last = frame.*;
        }
        lists.legs.shrinkRetainingCapacity(kept);
    }

    fn bytes(lists: *const Lists, arena: std.mem.Allocator) ![]const u8 {
        const head: rows.Header = .{
            .stamp = blob.stamp(rows.Header),
            .clips = @intCast(lists.clips.items.len),
            .frames = @intCast(lists.frames.items.len),
            .arms = @intCast(lists.arms.items.len),
            .legs = @intCast(lists.legs.items.len),
        };
        return std.mem.concat(arena, u8, &.{
            std.mem.asBytes(&head),
            std.mem.sliceAsBytes(lists.clips.items),
            std.mem.sliceAsBytes(lists.frames.items),
            std.mem.sliceAsBytes(lists.arms.items),
            std.mem.sliceAsBytes(lists.legs.items),
        });
    }
};

const Words = std.mem.TokenIterator(u8, .scalar);

fn arm_of(words: *Words) !rows.Arm {
    const root = [2]i16{ try scaled(words, 10), try scaled(words, 10) };
    const heading = try scaled(words, 10);
    const bend = try scaled(words, 10);
    const curl = try scaled(words, 10);
    const length = try scaled(words, 10);
    const side = try scaled(words, 1);
    return .{
        .root = root,
        .heading = heading,
        .bend = bend,
        .curl = curl,
        .length = length,
        .wave = try scaled(words, 100),
        .drag = try scaled(words, 10),
        .aimed = try scaled(words, 100),
        .aim = .{ try scaled(words, 10), try scaled(words, 10) },
        .bow = try scaled(words, 10),
        .flags = .{
            .left = side < 0,
            .front = try whole(words) == 1,
            .smears = try whole(words) == 1,
        },
    };
}

fn scaled(words: *Words, comptime scale: f64) !i16 {
    const value = try std.fmt.parseFloat(f64, words.next() orelse return error.LimbLine);
    const out = @round(value * scale);
    if (@abs(out) >= std.math.maxInt(i16)) return error.LimbTooFar;
    return @intFromFloat(out);
}

fn whole(words: *Words) !i64 {
    return std.fmt.parseInt(i64, words.next() orelse return error.LimbLine, 10);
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
        lists.read(arena, text, level) catch |err| {
            std.log.err("limbs: {s}: {t}", .{ path, err });
            return err;
        };
    }
    lists.share_legs();
    const data = try lists.bytes(arena);
    try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = args[1], .data = data });
}

test "a frame's numbers become its rows, legs that stand still are kept once" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    var lists: Lists = .{};
    try lists.read(arena.allocator(),
        \\idle down 0 arm 0 -4.0 14.0 118.0 4.5 138.3 19.0 -1.0 0.14 0.0 0.97 1.0 -2.5 0.0 1 0
        \\idle down 0 leg 0 -3.60 -13.5 -10.0 -2.0 0.0 1 0 1
        \\idle down 0 ground 0.5 0.25
        \\idle down 0 face 1.0 -25.0
        \\idle down 0 fire 1
        \\idle down 0 px 760
        \\idle down 1 leg 0 -3.60 -13.5 -10.0 -2.0 0.0 1 0 1
        \\idle up 0 leg 0 -3.60 -13.5 -10.0 -2.5 0.0 1 0 1
    , 2);
    lists.share_legs();
    try t.expectEqual(@as(usize, 2), lists.clips.items.len);
    try t.expectEqual(@as(u16, 2), lists.clips.items[0].count);
    try t.expectEqual(@as(usize, 2), lists.legs.items.len);
    try t.expectEqual(@as(u32, 0), lists.frames.items[1].first_leg);
    try t.expectEqual([2]i16{ -100, -25 }, lists.legs.items[1].foot);
    const arm = lists.arms.items[0];
    try t.expectEqual(@as(i16, 1383), arm.curl);
    try t.expectEqual(@as(i16, 14), arm.wave);
    try t.expect(arm.flags.left and arm.flags.front and !arm.flags.smears);
    try t.expectEqual(@as(u8, 1), lists.frames.items[0].fire);
    try t.expectEqual(rows.no_fire, lists.frames.items[1].fire);

    const gap = lists.read(arena.allocator(), "idle down 3 fire 1", 1);
    try t.expectError(error.LimbOrder, gap);
}
