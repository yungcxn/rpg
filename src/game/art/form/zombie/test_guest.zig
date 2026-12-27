//! who hangs out of the glass px for px against the kit's: test_guest.txt, written by its guest.py

const std = @import("std");
const guest = @import("guest.zig");
const ZombieShape = @import("Shape.zig");
const test_kit_px = @import("test_kit_px.zig");

test "guest: it hangs out of the glass as the kit draws it" {
    const t = std.testing;
    var lines = std.mem.tokenizeScalar(u8, @embedFile("test_guest.txt"), '\n');
    var cases: usize = 0;
    var red: usize = 0;
    while (lines.next()) |line| {
        if (line[0] == '#') continue;
        cases += 1;
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        try t.expectEqualStrings("guest", words.next().?);
        const level = try std.fmt.parseInt(u2, words.next().?, 10);
        const stage = try std.fmt.parseInt(u2, words.next().?, 10);
        const rounds = try std.fmt.parseFloat(f64, words.next().?);
        const way = try std.fmt.parseFloat(f64, words.next().?);
        const low = try std.fmt.parseFloat(f64, words.next().?);
        const frame = try std.fmt.parseInt(u32, words.next().?, 10);
        var look = guest.claws(level, stage, rounds, low);
        const grab = words.next().?;
        if (grab[0] != '-' or grab.len > 1) {
            var parts = std.mem.splitScalar(u8, grab, ',');
            var numbers: [4]f64 = undefined;
            for (&numbers) |*own| own.* = try std.fmt.parseFloat(f64, parts.next().?);
            look = look.holds(.near, numbers[0..3].*, numbers[3]);
        }
        try t.expectEqualStrings(":", words.next().?);
        const want = try test_kit_px.read(&words, null);
        var got: ZombieShape = undefined;
        got.clear();
        guest.draw(&got, level, look, way, low, frame);
        const off = test_kit_px.differ(&got, &want);
        if (off == 0) continue;
        red += 1;
        if (red <= 12) std.debug.print("{d} px: {s}\n", .{ off, line[0..40] });
    }
    try t.expectEqual(0, red);
    try t.expect(cases > 20);
}
