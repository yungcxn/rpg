//! his own arm off him against the kit's, joint for joint and px for px: test_loose_arm.txt

const std = @import("std");
const loose_arm = @import("loose_arm.zig");
const loose_arm_px = @import("loose_arm_px.zig");
const ZombieShape = @import("Shape.zig");
const test_kit_px = @import("test_kit_px.zig");

const Words = std.mem.TokenIterator(u8, .scalar);
const Kind = enum { lay, limb, stand, on_foe, fall };

fn numbers(comptime n: usize, words: *Words) ![n]f64 {
    var out: [n]f64 = undefined;
    var parts = std.mem.splitScalar(u8, words.next().?, ',');
    for (&out) |*own| own.* = try std.fmt.parseFloat(f64, parts.next().?);
    return out;
}

fn one(words: *Words) !f64 {
    return (try numbers(1, words))[0];
}

fn near(got: []const [3]f64, words: *Words) !void {
    for (got) |place| for (place, try numbers(3, words)) |own, want| {
        try std.testing.expectApproxEqAbs(want, own, 0.002);
    };
}

fn joints_of(level: u2, words: *Words) !loose_arm.Joints {
    var out = loose_arm.lay(level, .{ 0, 0, 0 }, 0, .{ 0, 0, 0 });
    for (out.room[0 .. @as(usize, out.bones) + 1]) |*own| own.* = try numbers(3, words);
    return out;
}

fn differ(words: *Words, joints: *const loose_arm.Joints, look: loose_arm_px.Look) !usize {
    try std.testing.expectEqualStrings(":", words.next().?);
    const want = try test_kit_px.read(words, null);
    var got: ZombieShape = undefined;
    got.clear();
    loose_arm_px.draw(&got, joints, look);
    return test_kit_px.differ(&got, &want);
}

test "loose arm: it lies, falls, hangs and stands as the kit's, px for px" {
    const t = std.testing;
    var lines = std.mem.tokenizeScalar(u8, @embedFile("test_loose_arm.txt"), '\n');
    var red: usize = 0;
    var cases: [std.enums.values(Kind).len]usize = @splat(0);
    var fall: loose_arm.Fall = undefined;
    while (lines.next()) |line| {
        if (line[0] == '#') continue;
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        const kind = std.meta.stringToEnum(Kind, words.next().?).?;
        cases[@backingInt(kind)] += 1;
        const level = try std.fmt.parseInt(u2, words.next().?, 10);
        var off: usize = 0;
        switch (kind) {
            .lay => {
                const root = try numbers(3, &words);
                const way = try one(&words);
                const got = loose_arm.lay(level, root, way, try numbers(3, &words));
                try t.expectEqualStrings(":", words.next().?);
                try near(got.all(), &words);
            },
            .limb => {
                const degrees = try one(&words);
                const side = try std.fmt.parseInt(i2, words.next().?, 10);
                var look: loose_arm_px.Look = .{
                    .level = level,
                    .hand = .{ .degrees = degrees, .side = @fromBackingInt(side) },
                    .open = try one(&words),
                    .frame = try std.fmt.parseInt(u32, words.next().?, 10),
                };
                look.spark = try std.fmt.parseInt(u32, words.next().?, 10);
                look.held = words.next().?[0] == '1';
                try t.expectEqualStrings(":", words.next().?);
                const joints = try joints_of(level, &words);
                off = try differ(&words, &joints, look);
            },
            .stand => {
                const way = try one(&words);
                const frame = try std.fmt.parseInt(u32, words.next().?, 10);
                const step = try one(&words);
                const stance: loose_arm.Stance = if (words.next().?[0] == '0') .crouched else .tall;
                const now: f64 = @floatFromInt(frame);
                const got = loose_arm.stand(level, .{ 0, 0 }, way, now, step, stance);
                try t.expectEqualStrings(":", words.next().?);
                try near(got.all(), &words);
                const to_right = @cos(way * std.math.pi / 180) >= 0;
                off = try differ(&words, &got, .{
                    .level = level,
                    .hand = .{ .degrees = 0, .side = .right },
                    .open = 1,
                    .frame = frame,
                    .walks = .{ .step = step, .to_right = to_right },
                });
            },
            .on_foe => {
                const big = words.next().?[0] == '1';
                const climbed = try one(&words);
                const got = loose_arm.on_foe(level, big, climbed, try numbers(2, &words));
                try t.expectEqualStrings(":", words.next().?);
                try near(&.{got.at}, &words);
                try t.expectApproxEqAbs(try one(&words), got.hand.degrees, 0.002);
                const side = try std.fmt.parseInt(i2, words.next().?, 10);
                try t.expectEqual(side, @backingInt(got.hand.side));
            },
            .fall => {
                const his = words.next().?[0] == '1';
                const nth = try std.fmt.parseInt(u32, words.next().?, 10);
                const now: f64 = @floatFromInt(nth);
                const first = [3]f64{ 0, 0, 12 };
                if (nth == 0) fall = .from(loose_arm.lay(level, first, 30, .{ 30, 0, -30 }));
                fall.tick(level, .{
                    .root = if (his) .{ now * 0.5, 0, 9 } else null,
                    .hand = if (his and nth < 20) null else .{ 20 + now * 0.3, 4, 6 },
                    .his = his,
                    .aside = if (nth > 30) 0.5 else 0,
                });
                try t.expectEqualStrings(":", words.next().?);
                try near(fall.now.all(), &words);
            },
        }
        if (off == 0) continue;
        red += 1;
        if (red <= 12) std.debug.print("{d} px: {s}\n", .{ off, line[0..60] });
    }
    try t.expectEqual(0, red);
    for (cases) |count| try t.expect(count > 0);
}
