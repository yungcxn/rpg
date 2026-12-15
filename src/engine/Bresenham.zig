//! the px of a bresenham line from one px to another, both ends included, one at a time

const std = @import("std");

const Bresenham = @This();

pen: [2]i32,
to: [2]i32,
dx: i32,
dy: i32,
sx: i32,
sy: i32,
err: i32,
done: bool = false,

pub fn init(from: [2]i32, to: [2]i32) Bresenham {
    const dx: i32 = @intCast(@abs(to[0] - from[0]));
    const dy: i32 = -@as(i32, @intCast(@abs(to[1] - from[1])));
    return .{
        .pen = from,
        .to = to,
        .dx = dx,
        .dy = dy,
        .sx = if (from[0] < to[0]) 1 else -1,
        .sy = if (from[1] < to[1]) 1 else -1,
        .err = dx + dy,
    };
}

pub fn next(line: *Bresenham) ?[2]i32 {
    if (line.done) return null;
    const point = line.pen;
    if (point[0] == line.to[0] and point[1] == line.to[1]) {
        line.done = true;
        return point;
    }

    const doubled_err = 2 * line.err;
    if (doubled_err >= line.dy) {
        line.err += line.dy;
        line.pen[0] += line.sx;
    }
    if (doubled_err <= line.dx) {
        line.err += line.dx;
        line.pen[1] += line.sy;
    }
    return point;
}

test "a line runs from end to end one px a step, a diagonal step where both axes move" {
    var line: Bresenham = .init(.{ 0, 0 }, .{ 3, -1 });
    const want = [_][2]i32{ .{ 0, 0 }, .{ 1, 0 }, .{ 2, -1 }, .{ 3, -1 } };
    for (want) |point| try std.testing.expectEqual(point, line.next().?);
    try std.testing.expectEqual(null, line.next());
    var lone: Bresenham = .init(.{ 5, 5 }, .{ 5, 5 });
    try std.testing.expectEqual([2]i32{ 5, 5 }, lone.next().?);
    try std.testing.expectEqual(null, lone.next());
}
