//! the dents in his door px for px against the kit's: test_door_dents.txt, written by its dent.py

const std = @import("std");
const door_dents = @import("door_dents.zig");
const ZombieShape = @import("Shape.zig");
const test_kit_px = @import("test_kit_px.zig");

test "door dents: they are the kit's px for px" {
    const t = std.testing;
    var lines = std.mem.tokenizeScalar(u8, @embedFile("test_door_dents.txt"), '\n');
    var cases: usize = 0;
    var red: usize = 0;
    while (lines.next()) |line| {
        if (line[0] == '#') continue;
        cases += 1;
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        const level = try std.fmt.parseInt(u2, words.next().?, 10);
        try t.expectEqualStrings("dents", words.next().?);
        const count = try std.fmt.parseInt(usize, words.next().?, 10);
        try t.expectEqualStrings("face", words.next().?);
        // which side it is: both are dented alike
        _ = words.next();
        var numbers: [6]f64 = undefined;
        for (&numbers) |*own| own.* = try std.fmt.parseFloat(f64, words.next().?);
        try t.expectEqualStrings("px", words.next().?);
        const want = try test_kit_px.read(&words, null);
        var got: ZombieShape = undefined;
        got.clear();
        door_dents.draw(&got, level, count, .{
            .at = numbers[0..2].*,
            .along = numbers[2..4].*,
            .across = numbers[4..6].*,
        });
        const off = test_kit_px.differ(&got, &want);
        if (off == 0) continue;
        red += 1;
        if (red <= 12) std.debug.print("{d} px: {s}\n", .{ off, line[0..70] });
    }
    try t.expectEqual(@as(usize, 0), red);
    try t.expect(cases > 50);
}
