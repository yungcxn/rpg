//! the zombie's plough against the kit's: its px, its streaks, its ropes, the strap over him

const std = @import("std");
const number = @import("../../base/number.zig");
const ZombieShape = @import("Shape.zig");
const ploughshare = @import("ploughshare.zig");
const ploughshare_px = @import("ploughshare_px.zig");
const test_kit_px = @import("test_kit_px.zig");

const t = std.testing;
const Words = std.mem.TokenIterator(u8, .scalar);

fn one(words: *Words) !f64 {
    return std.fmt.parseFloat(f64, words.next().?);
}

fn whole(value: f64) i32 {
    return @intFromFloat(number.half_even(value));
}

/// how it lay in a frame, px of the kit's picture
const Was = struct {
    at: [2]f64,
    lies: ploughshare.Lies,

    // where its px stand
    fn px(own: *const Was) [2]i32 {
        return .{ whole(own.at[0]), whole(own.at[1]) - whole(own.lies.lift) };
    }

    fn draw(own: *const Was, out: *ZombieShape, frame: u32) void {
        const wheel = @as(f64, @floatFromInt(frame)) * 0.1 + 0.4;
        ploughshare_px.draw(out, &own.lies, .{ .frame = frame, .wheel = wheel });
        ploughshare_px.sink(out, &own.lies);
    }
};

// the frame of the line and those before it, up to the next ':'
fn read_lies(words: *Words, level: u2, room: *[4]Was) !usize {
    var count: usize = 0;
    while (words.next()) |word| : (count += 1) {
        if (word[0] == ':') return count;
        const x = try std.fmt.parseFloat(f64, word);
        room[count] = .{
            .at = .{ x, try one(words) },
            .lies = .{
                .level = level,
                .yaw = try one(words),
                .pitch = try one(words),
                .lift = try one(words),
                .sunk = try one(words),
                .live = try one(words),
            },
        };
    }
    return error.ShortLine;
}

fn lay(got: *ZombieShape, part: *const ZombieShape, at: [2]i32, him: [2]i32) void {
    var each = part.drawn();
    while (each.next()) |px| got.put(px.x + at[0] - him[0], px.y + at[1] - him[1], px.color);
}

const Drawn = struct { him: [2]i32, across: bool };

fn draw(words: *Words, got: *ZombieShape) !Drawn {
    const level = try std.fmt.parseInt(u2, words.next().?, 10);
    const frame = try std.fmt.parseInt(u32, words.next().?, 10);
    const streaks = try std.fmt.parseInt(u32, words.next().?, 10);
    const feet = [2]f64{ try one(words), try one(words) };
    const him = [2]i32{ whole(feet[0]), whole(feet[1]) };
    const across = try one(words) != 0;
    const left = try one(words);
    _ = words.next();
    var room: [4]Was = undefined;
    const count = try read_lies(words, level, &room);
    const now = &room[0];
    var part: ZombieShape = undefined;
    if (streaks > 0) {
        var bands: ZombieShape = undefined;
        bands.clear();
        for (1..count) |ago| {
            const was = &room[count - ago];
            was.draw(&part, frame - @as(u32, @intCast(count - ago)));
            const goes = [2]i32{
                whole(was.at[0] - now.at[0]),
                whole(was.at[1] - now.at[1] - was.lies.lift),
            };
            ploughshare_px.draw_streak(&bands, &part, level, ago - 1, goes, whole(was.at[0]));
        }
        lay(got, &bands, .{ whole(now.at[0]), whole(now.at[1]) }, him);
    }
    now.draw(&part, frame);
    lay(got, &part, now.px(), him);
    var sags: [2]f64 = undefined;
    var ropes: usize = 0;
    while (words.next()) |word| : (ropes += 1) {
        if (word[0] == ':') break;
        sags[ropes] = try std.fmt.parseFloat(f64, word);
    }
    try t.expectEqual(ploughshare.strands(level), ropes);
    var told: [7]f64 = undefined;
    for (&told) |*own| own.* = try one(words);
    _ = words.next();
    const tie = now.lies.tie();
    const him_at = [3]f64{ left * told[0], 0, -told[1] };
    const tied = [3]f64{ now.at[0] - feet[0] + tie[0], now.at[1] - feet[1] + tie[1], tie[2] };
    for (sags[0..ropes], 0..) |sag, nth| {
        const rope: ploughshare_px.Rope = .{
            .strand = ploughshare.strand(nth, him_at, tied),
            .sag = sag,
            .hums = sag < 1.3 and streaks > 1,
            .frame = frame,
        };
        part.clear();
        ploughshare_px.draw_rope(&part, level, &rope);
        lay(got, &part, him, him);
    }
    if (told[2] == 0) return .{ .him = him, .across = across };
    part.clear();
    const from = [2]f64{ told[3], told[4] };
    ploughshare_px.draw_strap(&part, level, from, .{ told[5], told[6] }, across);
    var each = part.drawn();
    while (each.next()) |px| got.put(if (left < 0) -px.x else px.x, px.y, px.color);
    return .{ .him = him, .across = across };
}

test "ploughshare: plough, streaks, ropes and strap are drawn as the kit draws them" {
    var lines = std.mem.tokenizeScalar(u8, @embedFile("test_ploughshare.txt"), '\n');
    var seen: usize = 0;
    var red: usize = 0;
    while (lines.next()) |line| {
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        var got: ZombieShape = undefined;
        got.clear();
        const drawn = try draw(&words, &got);
        const want = try test_kit_px.read_round(&words, null, drawn.him);
        const off = test_kit_px.differ(&got, &want);
        seen += 1;
        // halves the kit's own rounding settles: up and down the view its rope runs on them
        const halves: usize = if (drawn.across) 2 else 9;
        if (off <= halves) continue;
        red += 1;
        std.debug.print("M {s}: {d} px off\n", .{ line[0..44], off });
    }
    try t.expect(seen > 40);
    try t.expectEqual(0, red);
}
