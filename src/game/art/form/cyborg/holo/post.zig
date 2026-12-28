//! a post of the wall of light: his forearm rammed into the turf, a lens in its wrist

const palette = @import("palette");
const Color = palette.Color;

/// px from its middle to its side
pub const half_wide = 5;

// 1 the lens' rim, 2 its light, 3 a slot's heart, 4 a slot's edge, ivy: v dark, l light
const picture = [_][]const u8{
    "...kkkkk...",
    "..kppuunk..",
    ".kppkkkunk.",
    ".kpk121knk.",
    ".kuk222knk.",
    ".kuk121knk.",
    ".kuukkknnk.",
    "..kuuunnk..",
    ".kkkkkkkkk.",
    "kpepppuuunk",
    "kppuuuuunnk",
    "kkkkkkkkkkk",
    ".kppuuunnk.",
    ".kpkkkkknk.",
    ".kuk434knk.",
    ".kukkkkknk.",
    ".kpuuuunnk.",
    ".kpkkkkknk.",
    ".kuk434knk.",
    ".kukkkkknk.",
    ".kpuuuunnk.",
    ".kpkkkkknk.",
    ".kuk434knk.",
    ".kukkkkknk.",
    ".kpuuuunnk.",
    ".kkkkkkkkk.",
    "..kpuunnk..",
    "..kpuunnk..",
    "..kuuunnk..",
    "..kpuunnk..",
    "..kpuunnk..",
    ".kkkkkkkkk.",
    "kpeppuuunnk",
    "kppuuuuunnk",
    "kpuuuuunnnk",
    "kkkkkkkkkkk",
    ".kwrwwrwwk.",
    "..kkwkkwk..",
};
const ivy = [_]struct { row: u8, column: u8, light: bool }{
    .{ .row = 36, .column = 0, .light = false }, .{ .row = 35, .column = 1, .light = true },
    .{ .row = 34, .column = 0, .light = false }, .{ .row = 34, .column = 2, .light = false },
    .{ .row = 33, .column = 1, .light = true },  .{ .row = 32, .column = 2, .light = false },
    .{ .row = 31, .column = 3, .light = true },  .{ .row = 30, .column = 2, .light = false },
    .{ .row = 29, .column = 3, .light = false }, .{ .row = 28, .column = 4, .light = true },
    .{ .row = 27, .column = 3, .light = false }, .{ .row = 26, .column = 4, .light = false },
    .{ .row = 25, .column = 5, .light = true },  .{ .row = 24, .column = 4, .light = false },
    .{ .row = 36, .column = 3, .light = true },  .{ .row = 35, .column = 4, .light = false },
};

/// `knows` 0 to 1: its lens turns from red to yellow, the slots fill from the ground up; `grown`
/// ivy has climbed it
pub const How = struct { knows: f64, clock: u32, grown: bool };

/// `foot` the middle of where it goes into the ground
pub fn draw(pen: anytype, foot: [2]f64, how: How) void {
    const steel = pen.in_light(&.{});
    const top = foot[1] - picture.len + 2;
    const known = how.knows > 0.5;
    // a slot's heart dims now and then
    const idles: Color = if (how.clock / 40 % 3 != 0) .sand else .orange;
    for (picture, 0..) |line, row| for (line, 0..) |mark, column| {
        const x = foot[0] - half_wide + @as(f64, @floatFromInt(column));
        const y = top + @as(f64, @floatFromInt(row));
        // the lowest slot fills first
        const filled = how.knows * picture.len > @as(f64, @floatFromInt(picture.len - row));
        switch (mark) {
            '1' => pen.put(x, y, if (known) .orange else .wine),
            '2' => pen.put(x, y, if (known) .sand else .red),
            '3' => pen.put(x, y, if (filled) .snow else idles),
            '4' => pen.put(x, y, if (filled) .sand else .orange),
            else => if (steel_of(mark)) |color| steel.put(x, y, color),
        }
    };
    if (!how.grown) return;
    for (ivy) |leaf| {
        const x = foot[0] - half_wide + @as(f64, @floatFromInt(leaf.column));
        const y = top + @as(f64, @floatFromInt(leaf.row));
        steel.put(x, y, if (leaf.light) .lime else .green);
        steel.put(x + 1, y, .green);
    }
}

fn steel_of(mark: u8) ?Color {
    return switch (mark) {
        'k' => .ink,
        'n' => .navy,
        'u' => .purple,
        'p' => .pink,
        'e' => .peach,
        'w' => .wine,
        'r' => .rust,
        else => null,
    };
}

test "every row of a post is as wide as it stands, its marks all have a color" {
    const t = @import("std").testing;
    for (picture) |line| {
        try t.expectEqual(2 * half_wide + 1, line.len);
        for (line) |mark| if (mark != '.' and (mark < '1' or mark > '4')) {
            try t.expect(steel_of(mark) != null);
        };
    }
}
