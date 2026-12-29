//! the zombie's candelabra against the kit's: its wicks, its px, its bands of fire, a tongue

const std = @import("std");
const ZombieShape = @import("Shape.zig");
const lampstand = @import("lampstand.zig");
const lampstand_px = @import("lampstand_px.zig");
const pen = @import("hanged/pen.zig");
const test_kit_px = @import("test_kit_px.zig");

const t = std.testing;
const Words = std.mem.TokenIterator(u8, .scalar);

fn one(words: *Words) !f64 {
    return std.fmt.parseFloat(f64, words.next().?);
}

fn numbers(comptime count: usize, word: []const u8) ![count]f64 {
    var out: [count]f64 = undefined;
    var parts = std.mem.splitScalar(u8, word, ',');
    for (&out) |*own| own.* = try std.fmt.parseFloat(f64, parts.next().?);
    return out;
}

// up to the next ':', '|' between two frames of it
fn read_trail(words: *Words, room: *[lampstand_px.traces_most]lampstand_px.Trace) !usize {
    var count: usize = 0;
    var nth: usize = 0;
    while (words.next()) |word| {
        if (word[0] == ':') return if (nth > 0) count + 1 else count;
        if (word[0] == '|') {
            count += 1;
            nth = 0;
            continue;
        }
        room[count][nth] = try numbers(2, word);
        nth += 1;
    }
    return error.ShortLine;
}

fn draw_stand(words: *Words, got: *ZombieShape) !void {
    const own: lampstand.Stands = .{
        .level = try std.fmt.parseInt(u2, words.next().?, 10),
        .faces = try one(words),
        .tilt = try one(words),
        .way = try one(words),
        .yaw = try one(words),
        .left = try one(words),
    };
    const goes: lampstand_px.Goes = .{ .foot = try one(words), .tips = try one(words) };
    _ = words.next();
    const foot = try numbers(2, words.next().?);
    _ = words.next();
    var room: [lampstand_px.traces_most]lampstand_px.Trace = undefined;
    const count = try read_trail(words, &room);
    const turned = own.turned();
    for (0..lampstand.spots(own.level).len) |nth| {
        const want = try numbers(3, words.next().?);
        for (want, own.wick(&turned, nth)) |px, seen| try t.expectApproxEqAbs(px, seen, 0.002);
    }
    _ = words.next();
    if (count > 1) lampstand_px.draw_streak(got, own.level, room[0..count], foot);
    var parts: lampstand_px.Parts = undefined;
    lampstand_px.draw(&parts, &own, goes, false);
    got.lay(&parts.back);
    got.lay(&parts.front);
    got.lay(&parts.top);
}

fn draw_tongue(words: *Words, got: *ZombieShape) !void {
    var own: lampstand_px.Tongue = .{
        .high = try one(words),
        .wide = try one(words),
        .leans = try one(words),
        .frame = try std.fmt.parseInt(u32, words.next().?, 10),
        .seed = try std.fmt.parseInt(u8, words.next().?, 10),
        .tones = undefined,
    };
    const tones = words.next().?;
    own.tones = switch (tones[0]) {
        'W' => &pen.colors("Wsr"),
        else => if (tones[2] == 'r') &pen.colors("sor") else &pen.colors("sou"),
    };
    _ = words.next();
    lampstand_px.draw_tongue(got, own, .{ 0, 0 });
}

test "lampstand: the stand, its bands of fire and a tongue are drawn as the kit draws them" {
    var lines = std.mem.tokenizeScalar(u8, @embedFile("test_lampstand.txt"), '\n');
    var seen: [2]usize = .{ 0, 0 };
    var red: usize = 0;
    while (lines.next()) |line| {
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        const is_stand = std.mem.eql(u8, words.next().?, "stand");
        seen[@intFromBool(is_stand)] += 1;
        var got: ZombieShape = undefined;
        got.clear();
        if (is_stand) try draw_stand(&words, &got) else try draw_tongue(&words, &got);
        const want = try test_kit_px.read(&words, null);
        const off = test_kit_px.differ(&got, &want);
        // a half the kit's own rounding settles
        if (off <= 2) continue;
        red += 1;
        std.debug.print("M {s}: {d} px off\n", .{ line[0..40], off });
    }
    try t.expect(seen[0] > 8 and seen[1] > 30);
    try t.expectEqual(0, red);
}
