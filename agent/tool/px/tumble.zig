//! px bodies: one curled body turned head over heels, a quarter a frame: the saber's wheel

const std = @import("std");
const art = @import("art");
const cyborg_drawn = @import("cyborg_drawn");
const FormRig = @import("form/Rig.zig");
const Shot = @import("raster/Shot.zig");

const cell_px = cyborg_drawn.arm_band.cell * art.Grid.tile_px;
/// a pose of the list whose one picture is turned so
pub const prefix = "turned_";
/// the ball's middle in its cell: so high over the feet line that it rolls on the ground
const middle = [2]i32{ 24, 32 };
const quarters = 4;
const squashed = 0.75;

// from the side the picture goes round; from the front and behind the other side comes over him
const View = struct { back: bool, over: bool = false, tall: f64 = 1 };
const towards = [quarters]View{
    .{ .back = false },
    .{ .back = true, .over = true, .tall = squashed },
    .{ .back = true, .over = true },
    .{ .back = false, .tall = squashed },
};

/// `front` drawn as he faces the way of the picture, `back` its other side; null: from the side
pub const Sides = struct { front: FormRig, back: ?FormRig };

/// `sides` turned about the middle of `ball`, the first level's: his hands are where it has them
pub fn turned(arena: std.mem.Allocator, sides: Sides, ball: Sides) !FormRig {
    const front, const back = .{ sides.front, sides.back };
    var frames: std.ArrayList([]const []const u8) = .empty;
    var marks: std.ArrayList(Shot.MarkLine) = .empty;
    for (0..quarters) |quarter| {
        const view = towards[quarter];
        const from = if (back != null and view.back) back.? else front;
        const rows = from.frames[0];
        const round = if (back != null and view.back) ball.back.? else ball.front;
        const mid = middle_of(round.frames[0]);
        const out = try arena.alloc([]u8, cell_px);
        for (out, 0..) |*row, y| {
            row.* = try arena.alloc(u8, cell_px);
            for (row.*, 0..) |*px, x| {
                const spot = [2]i32{ @intCast(x), @intCast(y) };
                const off = [2]i32{ spot[0] - middle[0], spot[1] - middle[1] };
                const own = if (back == null) unturned(off, quarter) else unseen(off, view);
                px.* = at(rows, .{ mid[0] + own[0], mid[1] + own[1] });
            }
        }
        try frames.append(arena, out);
        for (from.marks) |mark| {
            if (mark.frame != 0) continue;
            const spec = from.spec;
            const off = [2]f64{
                mark.x - spec.mark_dx - float(mid[0]),
                mark.y - spec.mark_dy - float(mid[1]),
            };
            // the arm stays on its side of the screen as he goes over
            const now = if (back == null) forth(off, quarter) else [2]f64{
                if (view.back) -off[0] else off[0],
                off[1] * view.tall * @as(f64, if (view.over) -1 else 1),
            };
            var own = mark;
            own.frame = quarter;
            own.x = float(middle[0]) + now[0] + spec.mark_dx;
            own.y = float(middle[1]) + now[1] + spec.mark_dy;
            try marks.append(arena, own);
        }
    }
    return .{ .frames = frames.items, .marks = marks.items, .spec = front.spec };
}

fn float(n: i32) f64 {
    return @floatFromInt(n);
}

fn forth(off: [2]f64, quarter: usize) [2]f64 {
    return switch (quarter) {
        0 => off,
        1 => .{ -off[1], off[0] },
        2 => .{ -off[0], -off[1] },
        else => .{ off[1], -off[0] },
    };
}

fn unturned(off: [2]i32, quarter: usize) [2]i32 {
    return switch (quarter) {
        0 => off,
        1 => .{ off[1], -off[0] },
        2 => .{ -off[0], -off[1] },
        else => .{ -off[1], off[0] },
    };
}

fn unseen(off: [2]i32, view: View) [2]i32 {
    const y: i32 = @intFromFloat(@round(float(off[1]) / view.tall));
    return .{ if (view.back) -off[0] else off[0], if (view.over) -y else y };
}

fn at(rows: []const []const u8, px: [2]i32) u8 {
    if (px[0] < 0 or px[1] < 0 or px[1] >= rows.len or px[0] >= rows[0].len) return 0;
    return rows[@intCast(px[1])][@intCast(px[0])];
}

fn middle_of(rows: []const []const u8) [2]i32 {
    var low = [2]usize{ cell_px, cell_px };
    var top = [2]usize{ 0, 0 };
    for (rows, 0..) |row, y| for (row, 0..) |ink, x| {
        if (ink == 0 or ink == art.Grid.hole) continue;
        low = .{ @min(low[0], x), @min(low[1], y) };
        top = .{ @max(top[0], x), @max(top[1], y) };
    };
    return .{ @intCast((low[0] + top[0]) / 2), @intCast((low[1] + top[1]) / 2) };
}

test "a quarter takes the head ahead, two stand him on it; its px comes from there" {
    const t = std.testing;
    const head = [2]i32{ 0, -9 };
    try t.expectEqual([2]f64{ 9, 0 }, forth(.{ 0, -9 }, 1));
    try t.expectEqual(head, unturned(.{ 9, 0 }, 1));
    try t.expectEqual(head, unturned(.{ 0, 9 }, 2));
}
