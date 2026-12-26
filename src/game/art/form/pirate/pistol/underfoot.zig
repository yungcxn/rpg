//! the ground's own shade under what flies low over it

const palette = @import("palette");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Weave = @import("../flag/Cloth/Weave.zig");

/// what flies higher throws none
pub const highest = 40;
/// a coin so
pub const highest_coin = 30;

// how much shorter each row is at both its ends, from the one over its line down
const insets = [4]i32{ 1, 0, 1, 3 };
const green: [Weave.word]u8 = @splat(@backingInt(palette.Color.green));

/// under a thing `half` whole px wide to each side, 31 at most, flat; its green is the ground's
pub fn oval(on: anytype, at: [2]f64, half: f64) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const x = Weave.px_of(at[0]);
    const y = Weave.px_of(at[1]);
    for (insets, 0..) |inset, row| {
        const reach: i32 = @as(i32, @intFromFloat(half)) - inset;
        if (reach < 0) continue;
        const shown = ~@as(u64, 0) >> @intCast(Weave.word - 1 - 2 * reach);
        Weave.put_row(pen, .{ x - reach, y + @as(i32, @intCast(row)) - 1 }, shown, &green);
    }
}

test "underfoot: four rows, broad in the middle, green alone" {
    const t = @import("std").testing;
    const Rows = struct {
        n: *[4]usize,
        pub fn put(on: @This(), _: f64, y: f64, color: palette.Color) void {
            if (color == .green) on.n[@intFromFloat(y - 9)] += 1;
        }
    };
    var n: [4]usize = @splat(0);
    oval(Rows{ .n = &n }, .{ 4, 10 }, 6);
    try t.expectEqual([4]usize{ 11, 13, 11, 7 }, n);
}
