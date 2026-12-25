//! the pirate pack: assets/pirate's frames into the body store, their marks into his table

const std = @import("std");
const blob = @import("blob");
const png = @import("png");
const pack = @import("pirate_pack");
const BodyPacker = @import("BodyPacker.zig");

const cell_px = pack.cell_px;

/// one png and its marks, for one hat at one level
pub const Source = struct { hat: pack.Hat, level: usize, img: png.Rgba, marks: []const u8 };

/// the hat and the level a file `<hat>_<level>` is named after
pub fn named(path: []const u8) ?struct { pack.Hat, usize } {
    const name = std.fs.path.stem(path);
    const under = std.mem.lastIndexOfScalar(u8, name, '_') orelse return null;
    const hat = std.meta.stringToEnum(pack.Hat, name[0..under]) orelse return null;
    const level = std.fmt.parseInt(usize, name[under + 1 ..], 10) catch return null;
    return if (level >= 1 and level <= pack.levels) .{ hat, level } else null;
}

/// what the swap shows beside him (assets/pirate/swap): the loose hats a level, the water
pub const Loose = struct { img: png.Rgba, marks: []const u8 };
pub const Swap = struct { hats: [pack.levels]Loose, pool: Loose };

const Frames = struct {
    body: std.ArrayList(u16) = .empty,
    foot: std.ArrayList([2]i8) = .empty,
    ticks: std.ArrayList(u8) = .empty,
    hand: std.ArrayList([2]i8) = .empty,
    off: std.ArrayList([2]i8) = .empty,
    angle: std.ArrayList(i16) = .empty,
    off_angle: std.ArrayList(i16) = .empty,
    long: std.ArrayList(u8) = .empty,
    off_long: std.ArrayList(u8) = .empty,
    flags: std.ArrayList(u8) = .empty,
};

/// every source's bodies into `bodies`; the table's blob
pub fn lay(
    arena: std.mem.Allocator,
    bodies: *BodyPacker,
    sources: []const Source,
    swap: Swap,
) ![]const u8 {
    if (sources.len != pack.hats * pack.levels) return error.PirateSetMissing;
    var table: pack.Table = undefined;
    table.first = std.mem.zeroes(@TypeOf(table.first));
    table.count = std.mem.zeroes(@TypeOf(table.count));
    var frames: Frames = .{};
    for (sources) |source| try read(arena, bodies, &table, &frames, source);
    inline for (@typeInfo(Frames).@"struct".field_names) |name| {
        @field(table, name) = @field(frames, name).items;
    }
    for (swap.hats, 0..) |hats, level| try read_hats(bodies, &table, hats, level);
    try read_pool(bodies, &table, swap.pool);
    return blob.with_stamp(arena, table);
}

fn read(
    arena: std.mem.Allocator,
    bodies: *BodyPacker,
    table: *pack.Table,
    frames: *Frames,
    source: Source,
) !void {
    const hat = @backingInt(source.hat);
    const firsts = &table.first[hat][source.level - 1];
    const counts = &table.count[hat][source.level - 1];
    // the png has a row for every facing of the marks' moves in order, clear where one has none
    var seen: usize = 0;
    var last: ?pack.Move = null;
    var lines = std.mem.tokenizeScalar(u8, source.marks, '\n');
    while (lines.next()) |text| {
        const line = try Line.parse(text);
        const move = @backingInt(line.move);
        const facing = @backingInt(line.facing);
        const count = &counts[move][facing];
        if (line.frame != count.*) return error.PirateFrameOrder;
        if (line.frame == 0) {
            firsts[move][facing] = @intCast(frames.body.items.len);
        } else if (firsts[move][facing] + line.frame != frames.body.items.len) {
            return error.PirateFrameOrder;
        }
        count.* += 1;
        if (last != line.move) seen += 1;
        last = line.move;

        const x = line.frame * cell_px;
        const y = ((seen - 1) * pack.facings + facing) * cell_px;
        if (x + cell_px > source.img.w or y + cell_px > source.img.h) return error.PiratePngSize;
        const placed = try bodies.add(
            source.img,
            .{ .x = x, .y = y, .w = cell_px, .h = cell_px },
            .{ pack.feet[0], pack.feet[1] },
        ) orelse return error.PirateFrameEmpty;
        try frames.body.append(arena, try placed.low());
        try frames.foot.append(arena, .{ placed.feet_x, placed.feet_up });
        try frames.ticks.append(arena, line.ticks);
        try frames.hand.append(arena, line.hands[0].at);
        try frames.off.append(arena, line.hands[1].at);
        try frames.angle.append(arena, line.hands[0].angle);
        try frames.off_angle.append(arena, line.hands[1].angle);
        try frames.long.append(arena, line.hands[0].long);
        try frames.off_long.append(arena, line.hands[1].long);
        try frames.flags.append(arena, line.flags());
    }
    if (seen * pack.facings * cell_px != source.img.h) return error.PiratePngSize;
}

// `<hat> <facing> <frame> <old|new> at <x,y>`, or at - under water: where the middle of the
// cell's picture lies in his cell; a row a hat and facing
fn read_hats(bodies: *BodyPacker, table: *pack.Table, source: Loose, level: usize) !void {
    var lines = std.mem.tokenizeScalar(u8, source.marks, '\n');
    var count: usize = 0;
    while (lines.next()) |text| : (count += 1) {
        var words = std.mem.tokenizeScalar(u8, text, ' ');
        const hat = std.meta.stringToEnum(pack.Hat, words.next() orelse "") orelse
            return error.PirateMark;
        const facing = std.meta.stringToEnum(pack.Facing, words.next() orelse "") orelse
            return error.PirateFacing;
        const frame = try std.fmt.parseInt(usize, words.next() orelse "", 10);
        const row = @as(usize, @backingInt(hat)) * pack.facings + @backingInt(facing);
        if (count % pack.loose_frames != frame) return error.PirateFrameOrder;
        try Line.expect(&words, if (frame < pack.swap_turn) "old" else "new");
        try Line.expect(&words, "at");
        const at = words.next() orelse return error.PirateMark;
        const places = &table.hat[@backingInt(hat)][level][@backingInt(facing)];
        const feet = &table.hat_foot[@backingInt(hat)][level][@backingInt(facing)];
        places[frame] = pack.no_body;
        feet[frame] = .{ 0, 0 };
        if (std.mem.eql(u8, at, "-")) continue;
        places[frame], feet[frame] = try beside(
            bodies,
            source.img,
            .{ frame, row },
            try Line.hand_at(at),
        );
    }
    if (count != pack.hats * pack.facings * pack.loose_frames) return error.PirateFrameOrder;
}

// `place <facing> <x,y>`: where the water's middle lies in his cell; its frames are the first row,
// his fist the second's first cell, over the hat's brim at the hand of every frame
fn read_pool(bodies: *BodyPacker, table: *pack.Table, source: Loose) !void {
    var lines = std.mem.tokenizeScalar(u8, source.marks, '\n');
    for (0..pack.facings) |_| {
        var words = std.mem.tokenizeScalar(u8, lines.next() orelse "", ' ');
        try Line.expect(&words, "place");
        const facing = std.meta.stringToEnum(pack.Facing, words.next() orelse "") orelse
            return error.PirateFacing;
        const at = try Line.hand_at(words.next() orelse "");
        const row = @backingInt(facing);
        table.pool_at[row] = at;
        for (0..pack.pool_frames) |frame| {
            table.pool[row][frame], table.pool_foot[row][frame] =
                try beside(bodies, source.img, .{ frame, 0 }, at);
        }

        const swap = table.strip(.tricorn, 1, .swap, facing);
        if (swap.count <= pack.loose_frames) return error.PirateSwapMissing;
        for (0..pack.loose_frames) |frame| {
            var hand = table.hand[swap.first + frame];
            if (std.mem.eql(i8, &hand, &pack.gone)) return error.PirateFistMissing;
            hand[0] += @intFromBool(facing == .up);
            table.fist[row][frame], table.fist_foot[row][frame] =
                try beside(bodies, source.img, .{ 0, 1 }, hand);
        }
    }
}

// the picture in cell `cell` (column, row) with its middle `at` px from his feet, as standing there
fn beside(
    bodies: *BodyPacker,
    img: png.Rgba,
    cell: [2]usize,
    at: [2]i8,
) !struct { u16, [2]i8 } {
    const x = cell[0] * cell_px;
    const y = cell[1] * cell_px;
    if (x + cell_px > img.w or y + cell_px > img.h) return error.PiratePngSize;
    const middle = cell_px / 2;
    const placed = try bodies.add(
        img,
        .{ .x = x, .y = y, .w = cell_px, .h = cell_px },
        .{ middle - @as(i32, at[0]), middle - @as(i32, at[1]) },
    ) orelse return error.PirateFrameEmpty;
    return .{ try placed.low(), .{ placed.feet_x, placed.feet_up } };
}

/// `<move> <facing> <frame> ticks <n> hand <x,y> <angle> [behind] [long <n>] off (as hand)
/// [hit <words>]`; `-` for a hand not seen and for an empty one's angle
const Line = struct {
    move: pack.Move,
    facing: pack.Facing,
    frame: usize,
    ticks: u8,
    hands: [2]Held,
    hit: bool,

    const Held = struct { at: [2]i8, angle: i16, behind: bool, long: u8 };
    const Words = std.mem.TokenIterator(u8, .scalar);

    fn parse(text: []const u8) !Line {
        var words = std.mem.tokenizeScalar(u8, text, ' ');
        const move = std.meta.stringToEnum(pack.Move, words.next() orelse "") orelse
            return error.PirateMove;
        const facing = std.meta.stringToEnum(pack.Facing, words.next() orelse "") orelse
            return error.PirateFacing;
        const frame = try std.fmt.parseInt(usize, words.next() orelse "", 10);
        try expect(&words, "ticks");
        const ticks = try std.fmt.parseInt(u8, words.next() orelse "", 10);
        try expect(&words, "hand");
        const hand = try held(&words);
        try expect(&words, "off");
        const off = try held(&words);
        const hit = words.next();
        if (hit) |word| if (!std.mem.eql(u8, word, "hit")) return error.PirateMark;
        return .{
            .move = move,
            .facing = facing,
            .frame = frame,
            .ticks = ticks,
            .hands = .{ hand, off },
            .hit = hit != null,
        };
    }

    fn expect(words: *Words, name: []const u8) !void {
        if (!std.mem.eql(u8, words.next() orelse "", name)) return error.PirateMark;
    }

    fn held(words: *Words) !Held {
        const at = words.next() orelse return error.PirateMark;
        const angle = words.next() orelse return error.PirateMark;
        const behind = std.mem.eql(u8, words.peek() orelse "", "behind");
        if (behind) _ = words.next();
        const shortened = std.mem.eql(u8, words.peek() orelse "", "long");
        if (shortened) _ = words.next();
        return .{
            .at = if (std.mem.eql(u8, at, "-")) pack.gone else try hand_at(at),
            .angle = if (std.mem.eql(u8, angle, "-"))
                pack.empty
            else
                try std.fmt.parseInt(i16, angle, 10),
            .behind = behind,
            .long = if (shortened) try std.fmt.parseInt(u8, words.next() orelse "", 10) else 100,
        };
    }

    fn hand_at(text: []const u8) ![2]i8 {
        const comma = std.mem.findScalar(u8, text, ',') orelse return error.PirateMark;
        return .{
            try std.fmt.parseInt(i8, text[0..comma], 10) - pack.feet[0],
            try std.fmt.parseInt(i8, text[comma + 1 ..], 10) - pack.feet[1],
        };
    }

    fn flags(line: Line) u8 {
        var out: u8 = 0;
        if (line.hands[0].behind) out |= @backingInt(pack.Flag.behind);
        if (line.hands[1].behind) out |= @backingInt(pack.Flag.off_behind);
        if (line.hit) out |= @backingInt(pack.Flag.hit);
        return out;
    }
};

test "a line of marks: hands round his feet, a hidden hand, what lies behind him, a hit" {
    const t = std.testing;
    const text = "light1 up 3 ticks 2 hand 46,47 -62 behind long 30 off - - hit shot at 2";
    const line = try Line.parse(text);
    try t.expectEqual(.light1, line.move);
    try t.expectEqual(.up, line.facing);
    try t.expectEqual([2]usize{ 3, 2 }, [2]usize{ line.frame, line.ticks });
    try t.expectEqual([2]i8{ 14, -9 }, line.hands[0].at);
    try t.expectEqual(-62, line.hands[0].angle);
    try t.expectEqual(pack.gone, line.hands[1].at);
    try t.expectEqual(pack.empty, line.hands[1].angle);
    try t.expectEqual([2]u8{ 30, 100 }, [2]u8{ line.hands[0].long, line.hands[1].long });
    try t.expectEqual(1 | 4, line.flags());
    try t.expectError(error.PirateMove, Line.parse("fly up 0 ticks 2 hand - - off - -"));
    try t.expectError(error.PirateMark, Line.parse("idle up 0 ticks 2 hand - - off - - lands"));
}

test "a source is named by its hat and level" {
    const t = std.testing;
    try t.expectEqual(pack.Hat.navy, named("assets/pirate/navy_2.png").?[0]);
    try t.expectEqual(2, named("assets/pirate/navy_2.png").?[1]);
    try t.expect(named("navy_4.png") == null and named("crew_1.png") == null);
}
