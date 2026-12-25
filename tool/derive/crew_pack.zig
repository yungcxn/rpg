//! the crew pack: assets/pirate/crew's men and skull into the body store, their marks into a table

const std = @import("std");
const blob = @import("blob");
const png = @import("png");
const pack = @import("crew_pack");
const BodyPacker = @import("BodyPacker.zig");

const cell_px = pack.cell_px;

/// a level's png and its marks
pub const Source = struct { img: png.Rgba, marks: []const u8 };

const Frames = struct {
    body: std.ArrayList(u16) = .empty,
    foot: std.ArrayList([2]i8) = .empty,
    ticks: std.ArrayList(u8) = .empty,
    hand: std.ArrayList([2]i8) = .empty,
    off: std.ArrayList([2]i8) = .empty,
    angle: std.ArrayList(i16) = .empty,
    head: std.ArrayList([2]i8) = .empty,
};

/// every level's bodies into `bodies`; the table's blob
pub fn lay(
    arena: std.mem.Allocator,
    bodies: *BodyPacker,
    sources: [pack.levels]Source,
) ![]const u8 {
    var table: pack.Table = undefined;
    table.first = std.mem.zeroes(@TypeOf(table.first));
    table.count = std.mem.zeroes(@TypeOf(table.count));
    table.skull_first = std.mem.zeroes(@TypeOf(table.skull_first));
    table.skull_count = std.mem.zeroes(@TypeOf(table.skull_count));
    var frames: Frames = .{};
    for (sources, 0..) |source, row| {
        try read(arena, bodies, &table, &frames, source, row);
        try whole(&table, row);
    }
    inline for (@typeInfo(Frames).@"struct".field_names) |name| {
        @field(table, name) = @field(frames, name).items;
    }
    return blob.with_stamp(arena, table);
}

fn read(
    arena: std.mem.Allocator,
    bodies: *BodyPacker,
    table: *pack.Table,
    frames: *Frames,
    source: Source,
    row: usize,
) !void {
    // the png has a row for every move and facing in the marks' order
    var seen: usize = 0;
    var last: ?Shown = null;
    var lines = std.mem.tokenizeScalar(u8, source.marks, '\n');
    while (lines.next()) |text| {
        const line = try Line.parse(text);
        const first, const count = switch (line.shown) {
            .man => |man| .{
                &table.first[@backingInt(man[0])][row][@backingInt(man[1])],
                &table.count[@backingInt(man[0])][row][@backingInt(man[1])],
            },
            .skull => |skull| .{
                &table.skull_first[row][@backingInt(skull[0])][@backingInt(skull[1])],
                &table.skull_count[row][@backingInt(skull[0])][@backingInt(skull[1])],
            },
        };
        if (line.frame != count.*) return error.CrewFrameOrder;
        if (line.frame == 0) {
            first.* = @intCast(frames.body.items.len);
            seen += 1;
        } else if (!std.meta.eql(last, line.shown)) return error.CrewFrameOrder;
        last = line.shown;
        count.* += 1;

        const x = line.frame * cell_px;
        const y = (seen - 1) * cell_px;
        if (x + cell_px > source.img.w or y + cell_px > source.img.h) return error.CrewPngSize;
        const placed = try bodies.add(
            source.img,
            .{ .x = x, .y = y, .w = cell_px, .h = cell_px },
            .{ pack.feet[0], pack.feet[1] },
        ) orelse return error.CrewFrameEmpty;
        try frames.body.append(arena, try placed.low());
        try frames.foot.append(arena, .{ placed.feet_x, placed.feet_up });
        try frames.ticks.append(arena, line.ticks);
        try frames.hand.append(arena, line.hand);
        try frames.off.append(arena, line.off);
        try frames.angle.append(arena, line.angle);
        try frames.head.append(arena, line.head);
    }
    if (seen * cell_px != source.img.h) return error.CrewPngSize;
}

// every man of the level has all of his moves, the skull all of its own
fn whole(table: *const pack.Table, row: usize) !void {
    for (std.enums.values(pack.Man)) |man| for (std.enums.values(pack.Move)) |move| {
        const want = if (row + 1 >= man.from_level()) move.frames(man) else 0;
        const count = table.count[@backingInt(man)][row][@backingInt(move)];
        if (count != want) return error.CrewFrameMissing;
    };
    for (std.enums.values(pack.Flight)) |flight| {
        for (table.skull_count[row][@backingInt(flight)]) |count| {
            if (count != flight.frames(row + 1)) return error.CrewFrameMissing;
        }
    }
}

const Shown = union(enum) {
    man: struct { pack.Man, pack.Move },
    skull: struct { pack.Flight, pack.Facing },

    // `<man>_<move> right` or `skull_<flight> <facing>`
    fn named(name: []const u8, facing_name: []const u8) !Shown {
        const facing = std.meta.stringToEnum(pack.Facing, facing_name) orelse
            return error.CrewFacing;
        const under = std.mem.findScalar(u8, name, '_') orelse return error.CrewMove;
        if (std.mem.eql(u8, name[0..under], "skull")) {
            const flight = std.meta.stringToEnum(pack.Flight, name[under + 1 ..]) orelse
                return error.CrewMove;
            return .{ .skull = .{ flight, facing } };
        }
        const man = std.meta.stringToEnum(pack.Man, name[0..under]) orelse return error.CrewMove;
        const move = std.meta.stringToEnum(pack.Move, name[under + 1 ..]) orelse
            return error.CrewMove;
        if (facing != .right) return error.CrewFacing;
        return .{ .man = .{ man, move } };
    }
};

/// `<man>_<move> right <frame> ticks <n> hand <x,y> <angle> off <x,y> - head <x,y> [hit <word>]`,
/// the skull's with `-` for the hands and no head; `-` for a hand not seen
const Line = struct {
    shown: Shown,
    frame: usize,
    ticks: u8,
    hand: [2]i8,
    angle: i16,
    off: [2]i8,
    head: [2]i8,

    const Words = std.mem.TokenIterator(u8, .scalar);

    fn parse(text: []const u8) !Line {
        var words = std.mem.tokenizeScalar(u8, text, ' ');
        const name = words.next() orelse return error.CrewMark;
        const shown: Shown = try .named(name, words.next() orelse "");
        const man = shown == .man;
        const frame = try std.fmt.parseInt(usize, words.next() orelse "", 10);
        try expect(&words, "ticks");
        const ticks = try std.fmt.parseInt(u8, words.next() orelse "", 10);
        try expect(&words, "hand");
        const hand = try place(&words);
        const angle = words.next() orelse return error.CrewMark;
        try expect(&words, "off");
        const off = try place(&words);
        try expect(&words, "-");
        if (man) try expect(&words, "head");
        const head = if (man) try place(&words) else pack.gone;
        if (words.next()) |word| {
            if (!std.mem.eql(u8, word, "hit") or words.next() == null) return error.CrewMark;
        }
        if (man and (unseen(hand) or unseen(head))) return error.CrewMark;
        return .{
            .shown = shown,
            .frame = frame,
            .ticks = ticks,
            .hand = hand,
            .angle = if (man) try std.fmt.parseInt(i16, angle, 10) else 0,
            .off = off,
            .head = head,
        };
    }

    fn expect(words: *Words, name: []const u8) !void {
        if (!std.mem.eql(u8, words.next() orelse "", name)) return error.CrewMark;
    }

    fn unseen(at: [2]i8) bool {
        return std.mem.eql(i8, &at, &pack.gone);
    }

    fn place(words: *Words) ![2]i8 {
        const text = words.next() orelse return error.CrewMark;
        if (std.mem.eql(u8, text, "-")) return pack.gone;
        const comma = std.mem.findScalar(u8, text, ',') orelse return error.CrewMark;
        return .{
            try std.fmt.parseInt(i8, text[0..comma], 10) - pack.feet[0],
            try std.fmt.parseInt(i8, text[comma + 1 ..], 10) - pack.feet[1],
        };
    }
};

test "a line of marks: a man's fists, angle and face round his feet, the skull's with none" {
    const t = std.testing;
    const man = try Line.parse(
        "axe_chop right 3 ticks 16 hand 42,48 30 off 38,49 - head 36,45 hit heavy",
    );
    try t.expectEqual(Shown{ .man = .{ .axe, .chop } }, man.shown);
    try t.expectEqual([2]usize{ 3, 16 }, [2]usize{ man.frame, man.ticks });
    try t.expectEqual([3][2]i8{ .{ 10, -8 }, .{ 6, -7 }, .{ 4, -11 } }, [3][2]i8{
        man.hand, man.off, man.head,
    });
    try t.expectEqual(30, man.angle);
    const skull = try Line.parse("skull_bite up 0 ticks 2 hand - - off - - hit bite");
    try t.expectEqual(Shown{ .skull = .{ .bite, .up } }, skull.shown);
    try t.expectEqual(pack.gone, skull.hand);

    const rest = "0 ticks 3 hand 1,1 5 off - - head 1,1";
    try t.expectError(error.CrewMove, Line.parse("cook_walk right " ++ rest));
    try t.expectError(error.CrewFacing, Line.parse("pike_walk up " ++ rest));
    try t.expectError(error.CrewMark, Line.parse("pike_walk right 0 ticks 3 hand - - off - -"));
}

test "a frame out of order, one too few, a png a row short: refused" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const px = try gpa.alloc(u8, 6 * cell_px * 2 * cell_px * 4);
    @memset(px, 0);
    const img: png.Rgba = .{ .w = 6 * cell_px, .h = 2 * cell_px, .px = px };
    const image = @import("image");
    for (0..2) |row| for (0..6) |cell| {
        img.at(cell * cell_px + 30, row * cell_px + 50).* = image.palette.rgba_of(1);
    };
    const line = "sabre_{s} right {d} ticks 3 hand 40,49 -32 off - - head 32,40\n";
    const stand = std.fmt.comptimePrint(line ++ line, .{ "stand", 0, "stand", 1 });
    const walk = std.fmt.comptimePrint(line, .{ "walk", 0 });
    const skips = std.fmt.comptimePrint(line, .{ "walk", 1 });
    const later = std.fmt.comptimePrint(line, .{ "stand", 2 });
    try t.expectError(error.CrewFrameOrder, laid(gpa, img, stand ++ skips));
    try t.expectError(error.CrewFrameOrder, laid(gpa, img, stand ++ walk ++ later));
    try t.expectError(error.CrewPngSize, laid(gpa, img, stand));
    try t.expectError(error.CrewFrameMissing, laid(gpa, img, stand ++ walk));
}

fn laid(gpa: std.mem.Allocator, img: png.Rgba, marks: []const u8) ![]const u8 {
    var bodies: BodyPacker = .{ .arena = gpa };
    return lay(gpa, &bodies, @splat(.{ .img = img, .marks = marks }));
}
