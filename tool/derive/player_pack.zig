//! the player pack: assets/player's frames into the body store, their marks into his table

const std = @import("std");
const blob = @import("blob");
const png = @import("png");
const pack = @import("player_pack");
const BodyPacker = @import("BodyPacker.zig");

/// every level's bodies into `bodies`; the table's blob
pub fn lay(
    arena: std.mem.Allocator,
    bodies: *BodyPacker,
    levels: [pack.levels]png.Rgba,
    marks: []const u8,
) ![]const u8 {
    var lines: std.ArrayList(Line) = .empty;
    var texts = std.mem.tokenizeScalar(u8, marks, '\n');
    while (texts.next()) |text| try lines.append(arena, try .parse(text));

    var table: pack.Table = undefined;
    for (&table.frame_at) |*row| @memset(row, pack.none);
    for (lines.items, 0..) |line, frame| {
        const at = &table.frame_at[line.tile[1]][line.tile[0]];
        if (at.* != pack.none) return error.PlayerTileTwice;
        at.* = @intCast(frame);
    }

    const count = lines.items.len * pack.levels;
    const body = try arena.alloc(u16, count);
    const foot = try arena.alloc([2]i8, count);
    const hand = try arena.alloc([2]i8, count);
    const off = try arena.alloc([2]i8, count);
    for (levels, 0..) |img, level| for (lines.items, 0..) |line, frame| {
        const x = line.cell[0] * pack.cell_px[0];
        const y = line.cell[1] * pack.cell_px[1];
        const inside = x + pack.cell_px[0] <= img.w and y + pack.cell_px[1] <= img.h;
        if (!inside) return error.PlayerPngSize;
        const placed = try bodies.add(
            img,
            .{ .x = x, .y = y, .w = pack.cell_px[0], .h = pack.cell_px[1] },
            .{ pack.feet[0], pack.feet[1] },
        ) orelse return error.PlayerFrameEmpty;
        const at = level * lines.items.len + frame;
        body[at] = try placed.low();
        foot[at] = .{ placed.feet_x, placed.feet_up };
        hand[at] = line.reach[level].hand;
        off[at] = line.reach[level].off;
    };
    table.body = body;
    table.foot = foot;
    table.hand = hand;
    table.off = off;
    return blob.with_stamp(arena, table);
}

/// `<clip> <facing> <frame> cell <column,row> sheet <tx,ty> [hand|off <levels> <dx,dy>]..`
const Line = struct {
    cell: [2]usize,
    tile: [2]u8,
    reach: [pack.levels]pack.Reach,

    fn parse(text: []const u8) !Line {
        var words = std.mem.tokenizeScalar(u8, text, ' ');
        // the clip, the facing and the frame are for the reader
        for (0..3) |_| _ = words.next() orelse return error.PlayerMark;
        try expect(words.next(), "cell");
        const at = try pair(usize, words.next());
        try expect(words.next(), "sheet");
        const tile = try pair(u8, words.next());
        if (tile[1] >= pack.sheet_rows) return error.PlayerTile;

        var reach: [pack.levels]pack.Reach = @splat(.{});
        while (words.next()) |which| {
            const levels = words.next() orelse return error.PlayerMark;
            const moved = try pair(i8, words.next());
            for (levels) |digit| {
                if (digit < '1' or digit >= '1' + pack.levels) return error.PlayerMark;
                const own = &reach[digit - '1'];
                if (std.mem.eql(u8, which, "hand")) {
                    own.hand = moved;
                } else if (std.mem.eql(u8, which, "off")) {
                    own.off = moved;
                } else return error.PlayerMark;
            }
        }
        return .{ .cell = at, .tile = tile, .reach = reach };
    }

    fn expect(word: ?[]const u8, name: []const u8) !void {
        if (!std.mem.eql(u8, word orelse "", name)) return error.PlayerMark;
    }

    fn pair(comptime T: type, word: ?[]const u8) ![2]T {
        const text = word orelse return error.PlayerMark;
        const comma = std.mem.findScalar(u8, text, ',') orelse return error.PlayerMark;
        return .{
            try std.fmt.parseInt(T, text[0..comma], 10),
            try std.fmt.parseInt(T, text[comma + 1 ..], 10),
        };
    }
};

test "a line of marks: his cell, the sheet's tile, the hands moved out at some levels alone" {
    const t = std.testing;
    const text = "chop up 1 cell 5,12 sheet 53,4 hand 3 -2,0 hand 45 6,-4 off 45 1,1";
    const line = try Line.parse(text);
    try t.expectEqual([2]usize{ 5, 12 }, line.cell);
    try t.expectEqual([2]u8{ 53, 4 }, line.tile);
    try t.expectEqual(pack.Reach{}, line.reach[1]);
    try t.expectEqual(pack.Reach{ .hand = .{ -2, 0 } }, line.reach[2]);
    try t.expectEqual(pack.Reach{ .hand = .{ 6, -4 }, .off = .{ 1, 1 } }, line.reach[4]);
    try t.expectError(error.PlayerMark, Line.parse("chop up 1 cell 5,12 sheet 53,4 foot 3 1,1"));
    try t.expectError(error.PlayerMark, Line.parse("chop up 1 cell 5,12 sheet 53,4 hand 6 1,1"));
}
