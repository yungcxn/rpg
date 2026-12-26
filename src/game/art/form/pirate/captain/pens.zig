//! pens round a pen: what he does facing left is what he does facing right turned over

const std = @import("std");
const palette = @import("palette");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const Color = palette.Color;

/// `pen` turned over about the whole px `about` where he looks left
pub fn mirrored(pen: anytype, about: f64, left: bool) Mirrored(@TypeOf(pen)) {
    return .{
        .pen = pen,
        .from = if (left) 2 * about else 0,
        .way = if (left) -1 else 1,
    };
}

fn Mirrored(comptime Pen: type) type {
    return struct {
        pen: Pen,
        from: f64,
        way: f64,

        const Self = @This();

        pub fn put(self: Self, x: f64, y: f64, color: Color) void {
            self.pen.put(self.from + x * self.way, y, color);
        }

        /// as Weave.put_row asks, of a pen that takes rows itself
        pub const put_row = if (std.meta.hasMethod(Pen, "put_row")) put_turned else {};

        fn put_turned(self: Self, at: [2]i32, mask: u64, row: *const [Weave.word]u8) void {
            const from = Weave.px_of(self.from);
            if (self.way > 0) return self.pen.put_row(.{ from + at[0], at[1] }, mask, row);
            const last = from - at[0] - (Weave.word - 1);
            const own: @Vector(Weave.word, u8) = row.*;
            const turned_over: [Weave.word]u8 = std.simd.reverseOrder(own);
            self.pen.put_row(.{ last, at[1] }, @bitReverse(mask), &turned_over);
        }

        pub fn in_light(self: Self, burning: []const Color) Self {
            return .{
                .pen = cyborg_ink.in_light(self.pen, burning),
                .from = self.from,
                .way = self.way,
            };
        }
    };
}

/// `pen` for a drawing without the ink round it
pub fn inkless(pen: anytype) Inkless(@TypeOf(pen)) {
    return .{ .pen = pen };
}

fn Inkless(comptime Pen: type) type {
    return struct {
        pen: Pen,

        pub fn put(self: @This(), x: f64, y: f64, color: Color) void {
            if (color != .ink) self.pen.put(x, y, color);
        }
    };
}

/// px along `look` and `across` it, as a step on the field: down the screen for right and left
pub fn turned(look: [2]f64, along: f64, across: f64) [2]f64 {
    if (@abs(look[0]) >= @abs(look[1]))
        return .{ if (look[0] < 0) -along else along, across };
    return .{ across, if (look[1] < 0) -along else along };
}

test "pens: left is right turned over about its px, an inkless one leaves the ink out" {
    const Tally = struct {
        x: f64 = 0,
        count: usize = 0,
        pub fn put(tally: *@This(), x: f64, _: f64, _: Color) void {
            tally.x += x;
            tally.count += 1;
        }
    };
    var tally: Tally = .{};
    mirrored(&tally, 10, true).put(13, 0, .red);
    mirrored(&tally, 10, false).put(13, 0, .red);
    inkless(&tally).put(100, 0, .ink);
    try std.testing.expectEqual(Tally{ .x = 20, .count = 2 }, tally);
}
