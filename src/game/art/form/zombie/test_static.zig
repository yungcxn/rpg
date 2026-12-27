//! the static px for px against the kit's: test_static.txt, written by its noise.py

const std = @import("std");
const form_pack = @import("form_pack");
const static = @import("static.zig");
const zombie_runner = @import("runner.zig");
const ZombieShape = @import("Shape.zig");
const test_kit_px = @import("test_kit_px.zig");

test "static: lines, trail and the way home are the kit's" {
    const t = std.testing;
    var each = std.mem.tokenizeScalar(u8, @embedFile("test_static.txt"), '\n');
    var cases: usize = 0;
    var red: usize = 0;
    while (each.next()) |line| {
        if (line[0] == '#') continue;
        cases += 1;
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        const rule = words.next().?;
        const who: static.Who = @fromBackingInt(try std.fmt.parseInt(u2, words.next().?, 10));
        const facing = std.meta.stringToEnum(form_pack.Facing, words.next().?).?;
        const nth = try std.fmt.parseInt(u8, words.next().?, 10);
        var got: ZombieShape = undefined;
        got.clear();
        var from: ZombieShape = undefined;
        from.clear();
        if (!std.mem.eql(u8, rule, "home")) {
            const frame = zombie_runner.frame_of(
                who,
                .run,
                facing,
                nth * zombie_runner.frame_ticks,
            );
            zombie_runner.read(&from, frame, .{ 0, 0 }, false);
        }
        if (std.mem.eql(u8, rule, "lines")) {
            const frame = try std.fmt.parseInt(u32, words.next().?, 10);
            const tear = try std.fmt.parseFloat(f64, words.next().?);
            static.lines(&got, &from, frame, tear, 3 * @as(u32, @backingInt(who)));
        } else if (std.mem.eql(u8, rule, "trail")) {
            const frame = try std.fmt.parseInt(u32, words.next().?, 10);
            const gone = try std.fmt.parseFloat(f64, words.next().?);
            static.trail(&got, &from, facing, gone, frame, who);
        } else {
            const glass: [2]f64 = switch (facing) {
                .right => .{ -60, -12 },
                .down => .{ -15, -45 },
                .up => .{ -15, 20 },
            };
            static.homeward(&got, who, facing, glass, 12, nth);
        }
        try t.expectEqualStrings(":", words.next().?);
        const want = try test_kit_px.read(&words, null);
        const off = test_kit_px.differ(&got, &want);
        if (off == 0) continue;
        red += 1;
        if (red <= 12) std.debug.print("{d} px: {s}\n", .{ off, line[0..24] });
    }
    try t.expectEqual(0, red);
    try t.expect(cases > 20);
}
