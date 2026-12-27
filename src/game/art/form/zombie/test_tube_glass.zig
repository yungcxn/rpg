//! what its glass shows px for px against the kit's: test_tube_glass.txt, written by its glass.py

const std = @import("std");
const tube_glass = @import("tube_glass.zig");
const ZombieShape = @import("Shape.zig");
const test_kit_px = @import("test_kit_px.zig");

test "tube glass: it shows the kit's px" {
    const t = std.testing;
    var lines = std.mem.tokenizeScalar(u8, @embedFile("test_tube_glass.txt"), '\n');
    var cases: usize = 0;
    var red: usize = 0;
    while (lines.next()) |line| {
        if (line[0] == '#') continue;
        cases += 1;
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        try t.expectEqualStrings("glass", words.next().?);
        const level = try std.fmt.parseInt(u2, words.next().?, 10);
        const shows = std.meta.stringToEnum(tube_glass.Shows, words.next().?).?;
        const frame = try std.fmt.parseInt(u32, words.next().?, 10);
        var numbers: [6]f64 = undefined;
        for (&numbers) |*own| own.* = try std.fmt.parseFloat(f64, words.next().?);
        try t.expectEqualStrings(":", words.next().?);
        const want = try test_kit_px.read(&words, null);
        var got: ZombieShape = undefined;
        got.clear();
        const pane: tube_glass.Pane = .{
            .at = numbers[0..2].*,
            .up = numbers[2..4].*,
            .across = numbers[4..6].*,
        };
        tube_glass.draw(&got, level, pane, shows, frame);
        const off = test_kit_px.differ(&got, &want);
        if (off == 0) continue;
        red += 1;
        if (red <= 12) std.debug.print("{d} px: {s}\n", .{ off, line[0..60] });
    }
    try t.expectEqual(0, red);
    try t.expect(cases > 30);
}
