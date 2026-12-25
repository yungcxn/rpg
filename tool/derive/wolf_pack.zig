//! the werewolf's pack: assets/wolf's pictures into the body store, their marks into his tables

const std = @import("std");
const blob = @import("blob");
const png = @import("png");
const pack = @import("wolf_pack");
const BodyPacker = @import("BodyPacker.zig");

/// one png and its marks, for one sheet at one level
pub const Source = struct { sheet: pack.Sheet, level: usize, img: png.Rgba, marks: []const u8 };

/// the sheet and the level a file `<sheet>_<level>` is named after
pub fn named(path: []const u8) ?struct { pack.Sheet, usize } {
    const name = std.fs.path.stem(path);
    const under = std.mem.lastIndexOfScalar(u8, name, '_') orelse return null;
    const sheet = std.meta.stringToEnum(pack.Sheet, name[0..under]) orelse return null;
    const level = std.fmt.parseInt(usize, name[under + 1 ..], 10) catch return null;
    return if (level >= 1 and level <= pack.levels) .{ sheet, level } else null;
}

pub const Files = struct { clips: []const u8, frames: []const u8 };

const Clip = struct { first: usize = 0, count: usize = 0 };
const no_clips: [pack.levels][pack.facings]Clip = @splat(@splat(.{}));

/// what is read so far of one sheet, over its levels
const Names = struct {
    moves: std.StringArrayHashMapUnmanaged([pack.levels][pack.facings]Clip) = .empty,
    layers: std.StringArrayHashMapUnmanaged(void) = .empty,
};

const Lists = struct {
    frames: std.ArrayList(pack.Frame) = .empty,
    pieces: std.ArrayList(pack.Piece) = .empty,
    holes: std.ArrayList(u8) = .empty,
};

/// every source's pictures into `bodies`; the two files of his tables
pub fn lay(arena: std.mem.Allocator, bodies: *BodyPacker, sources: []const Source) !Files {
    var by_sheet: [pack.sheets]Names = @splat(.{});
    var lists: Lists = .{};
    for (std.enums.values(pack.Sheet)) |sheet| for (1..pack.levels + 1) |level| {
        const source = for (sources) |source| {
            if (source.sheet == sheet and source.level == level) break source;
        } else return error.WolfSheetMissing;
        try read(arena, bodies, &by_sheet[@backingInt(sheet)], &lists, source);
    };
    return .{
        .clips = try write_clips(arena, by_sheet, lists.frames.items),
        .frames = try write_frames(arena, lists),
    };
}

fn write_clips(
    arena: std.mem.Allocator,
    by_sheet: [pack.sheets]Names,
    frames: []const pack.Frame,
) ![]const u8 {
    var clips: pack.Clips = undefined;
    var moves: std.ArrayList(pack.Name) = .empty;
    var first: std.ArrayList(u16) = .empty;
    var count: std.ArrayList(u8) = .empty;
    var ticks: std.ArrayList(u16) = .empty;
    var lands: std.ArrayList(u16) = .empty;
    var leaps: std.ArrayList(u16) = .empty;
    clips.layers = std.mem.zeroes(@TypeOf(clips.layers));
    for (by_sheet, 0..) |names, sheet| {
        clips.move_from[sheet] = @intCast(moves.items.len);
        for (names.moves.keys(), names.moves.values()) |name, by_level| {
            try moves.append(arena, try fitted(name));
            for (by_level) |by_facing| for (by_facing) |clip| {
                try first.append(arena, std.math.cast(u16, clip.first) orelse
                    return error.WolfTooManyFrames);
                try count.append(arena, @intCast(clip.count));
                const timing: Timing = .of(frames[clip.first..][0..clip.count]);
                try ticks.append(arena, timing.ticks);
                try lands.append(arena, timing.lands);
                try leaps.append(arena, timing.leaps);
            };
        }
        for (names.layers.keys(), 0..) |name, i| clips.layers[sheet][i] = try fitted(name);
        clips.layer_count[sheet] = @intCast(names.layers.count());
    }
    clips.move_from[pack.sheets] = @intCast(moves.items.len);
    clips.moves = moves.items;
    clips.first = first.items;
    clips.count = count.items;
    clips.ticks = ticks.items;
    clips.lands = lands.items;
    clips.leaps = leaps.items;
    return blob.with_stamp(arena, clips);
}

const Timing = struct {
    ticks: u16 = 0,
    lands: u16 = pack.never,
    leaps: u16 = pack.never,

    fn of(frames: []const pack.Frame) Timing {
        var out: Timing = .{};
        for (frames) |frame| {
            if (frame.hit and out.lands == pack.never) out.lands = out.ticks;
            if (frame.lift > 0 and out.leaps == pack.never) out.leaps = out.ticks;
            out.ticks += frame.ticks;
        }
        return out;
    }
};

fn write_frames(arena: std.mem.Allocator, lists: Lists) ![]const u8 {
    const header: pack.Header = .{
        .stamp = pack.stamp,
        .frames = @intCast(lists.frames.items.len),
        .pieces = @intCast(lists.pieces.items.len),
        .holes = @intCast(lists.holes.items.len),
    };
    return std.mem.concat(arena, u8, &.{
        std.mem.asBytes(&header),
        std.mem.sliceAsBytes(lists.frames.items),
        std.mem.sliceAsBytes(lists.pieces.items),
        lists.holes.items,
    });
}

fn fitted(name: []const u8) !pack.Name {
    if (name.len >= pack.name_bytes) return error.WolfNameTooLong;
    var out: pack.Name = @splat(0);
    @memcpy(out[0..name.len], name);
    return out;
}

const Picture = struct { x: usize, y: usize, w: usize, h: usize };

// `body <i> <x> <y> <w> <h>`: picture i of the png; then `<move> <facing> <frame> ..` (Line)
fn read(
    arena: std.mem.Allocator,
    bodies: *BodyPacker,
    names: *Names,
    lists: *Lists,
    source: Source,
) !void {
    const feet = source.sheet.feet();
    var pictures: std.ArrayList(Picture) = .empty;
    var lines = std.mem.tokenizeScalar(u8, source.marks, '\n');
    while (lines.next()) |text| {
        var words = std.mem.tokenizeScalar(u8, text, ' ');
        const name = words.next() orelse return error.WolfMark;
        if (std.mem.eql(u8, name, "body")) {
            var numbers: [5]usize = undefined;
            for (&numbers) |*n| n.* = try std.fmt.parseInt(usize, words.next() orelse "", 10);
            const i, const x, const y, const w, const h = numbers;
            if (i != pictures.items.len) return error.WolfPictureOrder;
            if (x + w > source.img.w or y + h > source.img.h) return error.WolfPngSize;
            try pictures.append(arena, .{ .x = x, .y = y, .w = w, .h = h });
            continue;
        }

        const facing = std.meta.stringToEnum(pack.Facing, words.next() orelse "") orelse
            return error.WolfFacing;
        const index = try std.fmt.parseInt(usize, words.next() orelse "", 10);
        const entry = try names.moves.getOrPutValue(arena, name, no_clips);
        const clip = &entry.value_ptr[source.level - 1][@backingInt(facing)];
        if (index != clip.count) return error.WolfFrameOrder;
        if (index == 0) clip.first = lists.frames.items.len;
        if (clip.first + index != lists.frames.items.len) return error.WolfFrameOrder;
        clip.count += 1;

        var line: Line = try .parse(&words, feet);
        line.frame.first_piece = @intCast(lists.pieces.items.len);
        while (words.next()) |word| {
            const layer, const picture, const at = try piece_of(word);
            const known = try names.layers.getOrPut(arena, layer);
            if (known.index >= pack.most_layers) return error.WolfTooManyLayers;
            const drawn = pictures.items[picture];
            line.frame.pieces += 1;
            if (std.mem.eql(u8, layer, pack.hole)) {
                try lists.pieces.append(arena, .{
                    .body = @intCast(lists.holes.items.len),
                    .foot = .{ @intCast(at[0] - feet[0]), @intCast(at[1] - feet[1]) },
                    .layer = @intCast(known.index),
                });
                try write_hole(arena, &lists.holes, source.img, drawn);
                continue;
            }
            const placed = try bodies.add_far(
                source.img,
                .{ .x = drawn.x, .y = drawn.y, .w = drawn.w, .h = drawn.h },
                .{ feet[0] - at[0], feet[1] - at[1] },
            ) orelse return error.WolfPictureEmpty;
            try lists.pieces.append(arena, .{
                .body = placed.body,
                .foot = .{ placed.feet_x, placed.feet_up },
                .layer = @intCast(known.index),
            });
        }
        try lists.frames.append(arena, line.frame);
    }
}

fn write_hole(
    arena: std.mem.Allocator,
    holes: *std.ArrayList(u8),
    img: png.Rgba,
    drawn: Picture,
) !void {
    try holes.appendSlice(arena, &.{ @intCast(drawn.w), @intCast(drawn.h) });
    const bits = try holes.addManyAsSlice(arena, (drawn.w * drawn.h + 7) / 8);
    @memset(bits, 0);
    for (0..drawn.h) |y| for (0..drawn.w) |x| {
        const alpha = img.px[((drawn.y + y) * img.w + drawn.x + x) * 4 + 3];
        const bit = y * drawn.w + x;
        if (alpha > 0) bits[bit / 8] |= @as(u8, 1) << @intCast(bit % 8);
    };
}

// `<layer>:<picture>,<x>,<y>`: the picture's top left px in the cell
fn piece_of(word: []const u8) !struct { []const u8, usize, [2]i32 } {
    const colon = std.mem.indexOfScalar(u8, word, ':') orelse return error.WolfMark;
    var numbers = std.mem.splitScalar(u8, word[colon + 1 ..], ',');
    const picture = try std.fmt.parseInt(usize, numbers.next() orelse "", 10);
    const x = try std.fmt.parseInt(i32, numbers.next() orelse "", 10);
    const y = try std.fmt.parseInt(i32, numbers.next() orelse "", 10);
    return .{ word[0..colon], picture, .{ x, y } };
}

/// `ticks <n> rh <x,y> lh .. mouth .. nape .. tail .. [lift <px>] [go <px>] [hit <word>] at`: what
/// stands before a frame's pieces; a frame that shows nothing ends before the `at`
const Line = struct {
    frame: pack.Frame,

    const Words = std.mem.TokenIterator(u8, .scalar);
    const mark_words = [pack.marks][]const u8{ "rh", "lh", "mouth", "nape", "tail" };

    fn parse(words: *Words, feet: [2]i32) !Line {
        var frame = std.mem.zeroes(pack.Frame);
        while (words.next()) |word| {
            if (std.mem.eql(u8, word, "at")) break;
            const value = words.next() orelse return error.WolfMark;
            if (std.mem.eql(u8, word, "ticks")) {
                frame.ticks = try std.fmt.parseInt(u8, value, 10);
            } else if (std.mem.eql(u8, word, "lift")) {
                frame.lift = try std.fmt.parseInt(u8, value, 10);
            } else if (std.mem.eql(u8, word, "go")) {
                frame.go = @intFromFloat(@round(10 * try std.fmt.parseFloat(f64, value)));
            } else if (std.mem.eql(u8, word, "hit")) {
                frame.hit = true;
            } else for (mark_words, &frame.marks) |mark, *at| {
                if (!std.mem.eql(u8, word, mark)) continue;
                const comma = std.mem.indexOfScalar(u8, value, ',') orelse return error.WolfMark;
                at.* = .{
                    @intCast(try std.fmt.parseInt(i32, value[0..comma], 10) - feet[0]),
                    @intCast(try std.fmt.parseInt(i32, value[comma + 1 ..], 10) - feet[1]),
                };
                break;
            } else return error.WolfMark;
        }
        if (frame.ticks == 0) return error.WolfMark;
        return .{ .frame = frame };
    }
};

test "a line of marks: ticks, his marks round his feet, the way ahead, a hit, and its pieces" {
    const t = std.testing;
    const text = "ticks 3 rh 58,89 lh 73,86 mouth 65,82 nape 64,75 tail 64,84 lift 4 go -0.3 " ++
        "hit light1 at smear:355,43,68";
    var words = std.mem.tokenizeScalar(u8, text, ' ');
    const frame = (try Line.parse(&words, .{ 64, 88 })).frame;
    try t.expectEqual([2]u8{ 3, 4 }, [2]u8{ frame.ticks, frame.lift });
    try t.expect(frame.hit and frame.go == -3);
    try t.expectEqual([2]i8{ -6, 1 }, frame.mark(.right_hand));
    try t.expectEqual([2]i8{ 0, -4 }, frame.mark(.tail));
    const layer, const picture, const at = try piece_of(words.next().?);
    try t.expectEqualStrings("smear", layer);
    try t.expectEqual(355, picture);
    try t.expectEqual([2]i32{ 43, 68 }, at);

    for ([_][]const u8{ "ticks 3 paw 1,2 at", "rh 1,2 at", "ticks 3 rh 12 at" }) |wrong| {
        var bad = std.mem.tokenizeScalar(u8, wrong, ' ');
        try t.expectError(error.WolfMark, Line.parse(&bad, .{ 64, 88 }));
    }
}

test "a source is named by its sheet and level" {
    const t = std.testing;
    try t.expectEqual(pack.Sheet.howl, named("assets/wolf/howl_2.png").?[0]);
    try t.expectEqual(2, named("assets/wolf/howl_2.png").?[1]);
    try t.expect(named("howl_4.png") == null and named("mane_1.png") == null);
}

test "a clip's length, the tick its first blow lands, the tick he leaves the ground" {
    const t = std.testing;
    var frames: [3]pack.Frame = @splat(std.mem.zeroes(pack.Frame));
    for (&frames, [_]u8{ 4, 2, 6 }) |*frame, ticks| frame.ticks = ticks;
    try t.expectEqual(Timing{ .ticks = 12 }, Timing.of(&frames));
    frames[1].hit = true;
    frames[2].lift = 3;
    frames[2].hit = true;
    try t.expectEqual(Timing{ .ticks = 12, .lands = 4, .leaps = 6 }, Timing.of(&frames));
}
