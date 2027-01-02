//! the metal on a foe as drawn px by px, against the cases of the picked scenes' own code

// test_plating.txt: `mob 0 kind=<name> px ..` a foe as it stands, then `settle <level> ..` on it
const std = @import("std");
const AlienShape = @import("Shape.zig");
const plating = @import("plating.zig");
const palette = @import("palette");

const cases = @embedFile("test_plating.txt");
const letters = "-kwnrugolspbiyeW";

fn value(line: []const u8, comptime key: []const u8) []const u8 {
    const from = std.mem.indexOf(u8, line, " " ++ key ++ "=").? + key.len + 2;
    return line[from..std.mem.indexOfScalarPos(u8, line, from, ' ').?];
}

/// `own` holds the px of the line, counted; `other`: how many of them are not so there
fn walk(line: []const u8, own: ?*AlienShape, other: ?*const AlienShape) ![2]usize {
    var parts = std.mem.splitScalar(u8, line[std.mem.indexOf(u8, line, " px ").? + 4 ..], ',');
    const left = try std.fmt.parseInt(i32, parts.next().?, 10);
    var y = try std.fmt.parseInt(i32, parts.next().?, 10);
    _ = parts.next();
    var out = [2]usize{ 0, 0 };
    var rows = std.mem.splitScalar(u8, parts.next().?, '/');
    while (rows.next()) |row| : (y += 1) for (row, 0..) |letter, column| {
        if (letter == '.') continue;
        const x = left + @as(i32, @intCast(column));
        const at: u4 = @intCast(std.mem.indexOfScalar(u8, letters, letter).?);
        const color: palette.Color = @fromBackingInt(at);
        if (own) |shape| shape.put(x, y, color);
        out[0] += 1;
        if (other) |shape| out[1] += @intFromBool(shape.at(x, y) != color);
    };
    return out;
}

fn px_of(shape: *const AlienShape) usize {
    var count: usize = 0;
    var each = shape.drawn();
    while (each.next()) |_| count += 1;
    return count;
}

test "shard metal: it climbs each foe and stands up on it as the scenes draw it" {
    const t = std.testing;
    var foe: AlienShape = undefined;
    var shape: AlienShape = undefined;
    var lines = std.mem.tokenizeScalar(u8, cases, '\n');
    var count: usize = 0;
    while (lines.next()) |line| {
        if (std.mem.startsWith(u8, line, "mob ")) {
            foe.clear();
            _ = try walk(line, &foe, null);
            continue;
        }
        const level = try std.fmt.parseInt(u2, line["settle ".len..][0..1], 10);
        const clock = try std.fmt.parseFloat(f64, value(line, "t"));
        const cast: plating.Cast = .of(&foe, clock);
        const covered = try std.fmt.parseFloat(f64, value(line, "k"));
        shape.clear();
        if (value(line, "up")[0] == '1') plating.raised(&shape, &cast, level, 1.1);
        plating.settled(&shape, &cast, covered);
        const wanted, const wrong = try walk(line, null, &shape);
        const more = px_of(&shape) -| (wanted - wrong);
        errdefer std.debug.print("{s}: {d} of {d} px off, {d} more\n", .{
            line[0..48], wrong, wanted, more,
        });
        // plates at one angle come in another order there, and the next ones stand elsewhere
        const most = if (value(line, "up")[0] == '1') wanted / 8 else 0;
        try t.expect(wrong <= most and more <= most);
        count += 1;
    }
    try t.expect(count > 20);
}

test "shard metal: whole on the foe as it begins to slip, nothing of it is left at the end" {
    const t = std.testing;
    var foe: AlienShape = undefined;
    foe.clear();
    _ = try walk(cases[0..std.mem.indexOfScalar(u8, cases, '\n').?], &foe, null);
    const cast: plating.Cast = .of(&foe, 0);
    var shape: AlienShape = undefined;
    var loose: AlienShape = undefined;
    for ([_]f64{ -1, 1 }) |side| for (0..13) |frame| {
        shape.clear();
        loose.clear();
        plating.slides(&shape, &loose, &cast, .{
            .side = side,
            .hand = .{ side * 30, -14 },
            .gone = @as(f64, @floatFromInt(frame)) / 12,
            .big = false,
        });
        if (frame == 0) try t.expectEqual(px_of(&foe), px_of(&shape));
        if (frame == 9) try t.expect(px_of(&shape) > 40);
        if (frame == 12) try t.expectEqual(0, px_of(&shape));
    };
}
