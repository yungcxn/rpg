//! who hangs on the gallows and the nooses against the kit's, px for px: test_hanged.txt

const std = @import("std");
const hanged = @import("hanged.zig");
const ZombieShape = @import("Shape.zig");
const test_kit_px = @import("test_kit_px.zig");

const Words = std.mem.TokenIterator(u8, .scalar);

fn one(words: *Words) !f64 {
    return std.fmt.parseFloat(f64, words.next().?);
}

fn places(words: *Words, room: *[40][2]f64) ![]const [2]f64 {
    var count: usize = 0;
    while (words.next()) |word| : (count += 1) {
        if (word[0] == ':') break;
        var parts = std.mem.splitScalar(u8, word, ',');
        for (&room[count]) |*own| own.* = try std.fmt.parseFloat(f64, parts.next().?);
    }
    return room[0..count];
}

test "hanged: the dead ones and the nooses are drawn as the kit draws them" {
    const t = std.testing;
    var lines = std.mem.tokenizeScalar(u8, @embedFile("test_hanged.txt"), '\n');
    var seen: [2]usize = .{ 0, 0 };
    var red: usize = 0;
    while (lines.next()) |line| {
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        const is_dead = std.mem.eql(u8, words.next().?, "dead");
        seen[@intFromBool(is_dead)] += 1;
        const level = try std.fmt.parseInt(u2, words.next().?, 10);
        var room: [40][2]f64 = undefined;
        var got: ZombieShape = undefined;
        got.clear();
        if (is_dead) {
            var own: hanged.Seen = .{
                .at = &.{},
                .knots = hanged.knots[level - 1],
                .faces = try one(&words),
                .awake = try one(&words),
                .leads = try one(&words),
                .reaches = try one(&words) > 0,
                .frame = try std.fmt.parseInt(u32, words.next().?, 10),
            };
            _ = words.next();
            own.at = try places(&words, &room);
            hanged.draw_rope(&got, level, own.at[0 .. own.knots + 1]);
            hanged.draw(&got, level, &own);
        } else {
            const open = try one(&words);
            _ = words.next();
            const points = try places(&words, &room);
            hanged.draw_rope(&got, level, points);
            if (open > 0) hanged.draw_loop(&got, level, points, open);
        }
        const want = try test_kit_px.read(&words, null);
        const off = test_kit_px.differ(&got, &want);
        // a half the kit's own rounding settles
        if (off <= 1) continue;
        red += 1;
        std.debug.print("M {s}: {d} px off\n", .{ line[0..40], off });
    }
    try t.expect(seen[0] > 20 and seen[1] > 20);
    try t.expectEqual(0, red);
}
