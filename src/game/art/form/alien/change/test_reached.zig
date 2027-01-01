//! the change's seam and arms px for px against the picked strip: test_reached.txt

const std = @import("std");
const limb = @import("../limb.zig");
const AlienShape = @import("../Shape.zig");
const reached = @import("reached.zig");

const letters = ".kwnrugolspbiyeW";

fn wanted(words: *std.mem.TokenIterator(u8, .scalar), shape: *AlienShape) !void {
    shape.clear();
    while (words.next()) |word| {
        var parts = std.mem.splitScalar(u8, word, ',');
        var numbers: [3]i32 = undefined;
        for (&numbers) |*own| own.* = try std.fmt.parseInt(i32, parts.next().?, 10);
        const color = std.mem.findScalar(u8, letters, parts.next().?[0]).?;
        const x, const y, const long = numbers;
        for (0..@intCast(long)) |i| {
            shape.put(x + @as(i32, @intCast(i)), y, @fromBackingInt(@intCast(color)));
        }
    }
}

// px of one that the other has not, or in another color
fn only(own: *const AlienShape, other: *const AlienShape) usize {
    var out: usize = 0;
    var each = own.drawn();
    while (each.next()) |px| {
        var there = other.drawn();
        const same = while (there.next()) |at| {
            if (std.meta.eql(at, px)) break true;
        } else false;
        out += @intFromBool(!same);
    }
    return out;
}

test "the change's seam and arms are the picked strip's, px for px" {
    var lines = std.mem.tokenizeScalar(u8, @embedFile("test_reached.txt"), '\n');
    var red: usize = 0;
    var cases: usize = 0;
    while (lines.next()) |line| {
        if (line[0] == '#') continue;
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        const goes_in = std.mem.eql(u8, words.next().?, "into");
        const t = try std.fmt.parseInt(usize, words.next().?, 10);
        const seam = std.mem.eql(u8, words.next().?, "seam");
        const frame = if (goes_in) reached.into(t, 1) else reached.back(t, 1);
        var shape: AlienShape = undefined;
        shape.clear();
        if (seam) reached.draw_seam(&shape, frame.seam.?, frame.clock) else reached.draw_arms(
            &shape,
            &frame.arms.?,
            &limb.grips[0],
            reached.side_of(.right),
            1,
            frame.clock,
        );
        var want: AlienShape = undefined;
        try wanted(&words, &want);
        const off = only(&shape, &want) + only(&want, &shape);
        if (off > 0) std.debug.print("{d} px: {s}\n", .{ off, line[0..12] });
        red += @intFromBool(off > 0);
        cases += 1;
    }
    try std.testing.expectEqual(0, red);
    try std.testing.expect(cases > 80);
}

test "at every level and side each frame has something to see, and he is whole at both ends" {
    const t = std.testing;
    for ([_]u2{ 1, 2, 3 }) |level| {
        for (0..reached.into_frames) |at| {
            const frame = reached.into(at, level);
            try t.expect(frame.seam != null or frame.him.who != .nobody);
            // nobody is there: the ring is, or an arm takes it
            if (frame.him.who == .nobody) try t.expect(frame.ring != null or frame.arms != null);
        }
        for (0..reached.back_frames) |at| {
            const frame = reached.back(at, level);
            try t.expect(frame.seam != null or frame.him.who != .nobody);
        }
        for ([_]reached.Frame{
            reached.into(0, level),
            reached.into(reached.into_frames - 1, level),
            reached.back(0, level),
            reached.back(reached.back_frames - 1, level),
        }) |frame| {
            try t.expect(frame.him.who != .nobody and frame.him.cut == null);
            try t.expectEqual(0, frame.him.gone);
        }
    }
}
