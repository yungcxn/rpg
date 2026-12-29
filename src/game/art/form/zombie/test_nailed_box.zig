//! the box's arms, its threads and its chain against the kit's

const std = @import("std");
const number = @import("../../base/number.zig");
const ZombieShape = @import("Shape.zig");
const nailed_box = @import("nailed_box.zig");
const nailed_box_px = @import("nailed_box_px.zig");
const test_kit_px = @import("test_kit_px.zig");

const t = std.testing;
const Words = std.mem.TokenIterator(u8, .scalar);

fn one(words: *Words) !f64 {
    return std.fmt.parseFloat(f64, words.next().?);
}

fn two(words: *Words) ![2]f64 {
    const x = try one(words);
    return .{ x, try one(words) };
}

fn whole(value: f64) i32 {
    return @intFromFloat(number.half_even(value));
}

const Drawing = struct {
    level: u2,
    frame: u32,
    stands: nailed_box.Stands,
    // the box in the kit's picture, and the px its picture stands on
    at: [2]f64,
    feet: [2]i32,

    fn off(own: *const Drawing, spot: [2]f64) [2]f64 {
        return .{
            spot[0] - @as(f64, @floatFromInt(own.feet[0])),
            spot[1] - @as(f64, @floatFromInt(own.feet[1])),
        };
    }

    // the kit lays chain and threads round the box itself, not round its px
    fn round(own: *const Drawing, spot: [2]f64) [2]f64 {
        return .{ spot[0] - own.at[0], spot[1] - own.at[1] };
    }

    // an arm and what its hand leaves; false: it was the last one
    fn arm(own: *const Drawing, words: *Words, got: *ZombieShape, nth: u2) !bool {
        const mouth = own.stands.mouth(nth);
        const tip = try two(words);
        var reach: nailed_box.Reach = .{
            .level = own.level,
            .nth = nth,
            .from = own.off(.{ own.at[0] + mouth[0], own.at[1] + mouth[1] }),
            .tip = own.off(tip),
            .open = try one(words),
        };
        reach.bow = if (try one(words) < 0) .left else .up;
        var part: ZombieShape = undefined;
        part.clear();
        nailed_box_px.draw(&part, &reach, own.feet);
        got.lay(&part);
        var count: usize = 0;
        var was: [2]f64 = undefined;
        const more = while (words.next()) |word| : (count += 1) {
            if (word[0] == ',') break true;
            if (word[0] == ':') break false;
            const x = try std.fmt.parseFloat(f64, word);
            const y = try one(words);
            if (count == 0) was = .{ x, y };
        } else return error.ShortLine;
        const far = std.math.hypot(was[0] - tip[0], was[1] - tip[1]);
        if (count > 3 and far > nailed_box_px.threads_from) {
            nailed_box_px.draw_threads(got, own.level, own.round(was), own.round(tip), own.frame);
        }
        return more;
    }
};

fn draw(words: *Words, got: *ZombieShape) ![2]i32 {
    const level = try std.fmt.parseInt(u2, words.next().?, 10);
    const frame = try std.fmt.parseInt(u32, words.next().?, 10);
    const behind = try one(words) != 0;
    const side = try one(words);
    const at = try two(words);
    const jump = try one(words);
    const own: Drawing = .{
        .level = level,
        .frame = frame,
        .stands = .{
            .level = level,
            .side = side,
            .behind = behind,
            .jump = jump,
            .tilt = try one(words),
        },
        .at = at,
        .feet = .{ whole(at[0]), whole(at[1]) },
    };
    var ends: [2][2]f64 = undefined;
    for (&ends) |*end| end.* = own.round(try two(words));
    _ = words.next();
    while (words.next()) |word| {
        if (word[0] == ':') break;
        if (!try own.arm(words, got, try std.fmt.parseInt(u2, word, 10))) break;
    }
    var part: ZombieShape = undefined;
    part.clear();
    nailed_box_px.draw_chain(&part, ends[0], ends[1]);
    got.lay(&part);
    return own.feet;
}

test "nailed box: arms, threads and chain are drawn as the kit draws them" {
    var lines = std.mem.tokenizeScalar(u8, @embedFile("test_nailed_box.txt"), '\n');
    var seen: usize = 0;
    var red: usize = 0;
    while (lines.next()) |line| {
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        var got: ZombieShape = undefined;
        got.clear();
        const feet = try draw(&words, &got);
        const want = try test_kit_px.read_round(&words, null, feet);
        const off = test_kit_px.differ(&got, &want);
        seen += 1;
        // halves the kit's own rounding settles: a finger of the first level is 5.5 steps long
        if (off <= 14) continue;
        red += 1;
        std.debug.print("M {s}: {d} px off\n", .{ line[0..44], off });
    }
    try t.expect(seen > 40);
    try t.expectEqual(0, red);
}
