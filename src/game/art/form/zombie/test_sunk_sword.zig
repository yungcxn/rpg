//! the sword in his back px for px against the kit's: test_sunk_sword.txt, written by its blade.py

const std = @import("std");
const form_pack = @import("form_pack");
const sunk_sword = @import("sunk_sword.zig");
const ZombieShape = @import("Shape.zig");
const test_kit_px = @import("test_kit_px.zig");

const Case = struct {
    words: std.mem.TokenIterator(u8, .scalar),

    fn word(case: *Case) ![]const u8 {
        return case.words.next() orelse error.ShortCase;
    }

    fn number(case: *Case) !f64 {
        return std.fmt.parseFloat(f64, try case.word());
    }

    fn named(case: *Case, name: []const u8) !f64 {
        try std.testing.expectEqualStrings(name, try case.word());
        return case.number();
    }

    fn now(case: *Case) !sunk_sword.Now {
        return .{
            .level = @intFromFloat(try case.number()),
            .facing = std.meta.stringToEnum(form_pack.Facing, try case.word()).?,
            .place = .{
                .at = .{ try case.number(), try case.number() },
                .lean = try case.number(),
                .turn = try case.number(),
                .high = try case.number(),
                .dug = try case.number() != 0,
                .notch = try case.number(),
                .stood = try case.number(),
                .sheer = try case.number(),
            },
            .out = try case.named("out"),
            .hot = try case.named("hot") > 18,
            .clock = @intFromFloat(try case.named("t")),
        };
    }

    fn point(case: *Case) ![2]f64 {
        try std.testing.expectEqualStrings("point", try case.word());
        var parts = std.mem.splitScalar(u8, try case.word(), ',');
        const x = try std.fmt.parseFloat(f64, parts.next().?);
        return .{ x, try std.fmt.parseFloat(f64, parts.next().?) };
    }
};

test "sunk sword: it is the kit's px for px, its point where the kit has it" {
    const t = std.testing;
    var lines = std.mem.tokenizeScalar(u8, @embedFile("test_sunk_sword.txt"), '\n');
    var cases: usize = 0;
    var red: usize = 0;
    while (lines.next()) |line| {
        if (line[0] == '#') continue;
        cases += 1;
        var case: Case = .{ .words = std.mem.tokenizeScalar(u8, line, ' ') };
        const now = try case.now();
        const point = try case.point();
        for (point, now.point()) |want, got| try t.expectApproxEqAbs(want, got, 0.011);
        try t.expectEqualStrings("behind", try case.word());
        const behind = try test_kit_px.read(&case.words, "before");
        const before = try test_kit_px.read(&case.words, null);
        var hilt: ZombieShape = undefined;
        hilt.clear();
        now.draw_hilt(&hilt);
        var front: ZombieShape = undefined;
        front.clear();
        now.draw_front(&front);
        const over = now.hilt_before();
        const off = [2]usize{
            test_kit_px.differ(&hilt, if (over) &before else &behind),
            test_kit_px.differ(&front, if (over) &behind else &before),
        };
        if (off[0] + off[1] == 0) continue;
        red += 1;
        if (red > 12) continue;
        std.debug.print("hilt {d} front {d} px: {s}\n", .{ off[0], off[1], line[0..80] });
    }
    try t.expectEqual(@as(usize, 0), red);
    try t.expect(cases > 100);
}
