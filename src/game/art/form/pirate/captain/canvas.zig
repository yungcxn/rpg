//! a drawing made apart, no bigger than it needs, then laid out, with ink round it or without

const std = @import("std");
const palette = @import("palette");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Color = palette.Color;

/// where a canvas is laid: its 0, 0 on the whole px `at`
pub const Lay = struct {
    at: [2]f64 = .{ 0, 0 },
    /// ink round all of it but round its own ink
    ink: bool = false,
    /// nothing under this line of the world
    floor: f64 = std.math.inf(f64),
};

/// all of `rows` 0: every other one, then the rest, as in one run they would become a memset call;
/// not inline: of a known length it would be unrolled and joined to that run again
pub noinline fn clear(comptime Row: type, rows: []Row) void {
    for (0..2) |first| {
        var row = first;
        while (row < rows.len) : (row += 2) rows[row] = std.mem.zeroes(Row);
    }
}

/// `width` a whole number of words of 64
pub fn Of(comptime width: usize, comptime height: usize) type {
    return struct {
        // a px not filled is stale
        px: [height][width]Color,
        filled: Bits,
        // the filled ones that are no ink
        solid: Bits,
        // the px of 0, 0
        corner: [2]i32,

        const Self = @This();
        const words = @divExact(width, 64);
        const Bits = [height][words]u64;

        pub fn begin(canvas: *Self, corner: [2]i32) void {
            clear([words]u64, &canvas.filled);
            clear([words]u64, &canvas.solid);
            canvas.corner = corner;
        }

        /// with the px of the point `at` in its middle
        pub fn begin_round(canvas: *Self, at: [2]f64) void {
            const half = [2]i32{ width / 2, height / 2 };
            canvas.begin(.{ whole(at[0]) - half[0], whole(at[1]) - half[1] });
        }

        const Place = struct { x: usize, y: usize };

        fn place(canvas: *const Self, x: i32, y: i32) ?Place {
            const column = x - canvas.corner[0];
            const row = y - canvas.corner[1];
            if (column < 0 or column >= width or row < 0 or row >= height) return null;
            return .{ .x = @intCast(column), .y = @intCast(row) };
        }

        pub fn get(canvas: *const Self, x: i32, y: i32) ?Color {
            const at = canvas.place(x, y) orelse return null;
            const filled = canvas.filled[at.y][at.x / 64] >> @intCast(at.x % 64) & 1 == 1;
            return if (filled) canvas.px[at.y][at.x] else null;
        }

        /// over what is there
        pub fn put(canvas: *Self, x: i32, y: i32, color: Color) void {
            const at = canvas.place(x, y) orelse return;
            const bit = @as(u64, 1) << @intCast(at.x % 64);
            canvas.px[at.y][at.x] = color;
            canvas.filled[at.y][at.x / 64] |= bit;
            const solid = &canvas.solid[at.y][at.x / 64];
            solid.* = if (color == .ink) solid.* & ~bit else solid.* | bit;
        }

        /// only where nothing is yet
        pub fn put_under(canvas: *Self, x: i32, y: i32, color: Color) void {
            if (canvas.get(x, y) == null) canvas.put(x, y, color);
        }

        /// a pen on it round the px `at`
        pub fn pen(canvas: *Self, at: [2]f64) Pen {
            return .{ .canvas = canvas, .at = .{ whole(at[0]), whole(at[1]) } };
        }

        pub const Pen = struct {
            canvas: *Self,
            at: [2]i32,

            pub fn put(self: Pen, x: f64, y: f64, color: Color) void {
                self.canvas.put(self.at[0] + whole(x), self.at[1] + whole(y), color);
            }
        };

        /// which of the 64 px from `x` on along row `y` are still empty, `x` the lowest bit
        pub fn empty(canvas: *const Self, x: i32, y: i32) u64 {
            const row = y - canvas.corner[1];
            if (row < 0 or row >= height) return 0;
            const filled = &canvas.filled[@intCast(row)];
            const column = x - canvas.corner[0];
            const word = @divFloor(column, 64);
            const past: u6 = @intCast(@mod(column, 64));
            const low = if (word >= 0 and word < words) ~filled[@intCast(word)] else 0;
            const high = if (word >= -1 and word + 1 < words) ~filled[@intCast(word + 1)] else 0;
            return low >> past | high << 1 << (63 - past);
        }

        /// those of 64 px from `x` on along row `y` that are in `shown`, over what is there
        pub fn put_row(canvas: *Self, x: i32, y: i32, shown: u64, given: *const [64]u8) void {
            const row = y - canvas.corner[1];
            const column = x - canvas.corner[0];
            if (row < 0 or row >= height or column <= -64 or column >= width) return;
            // over a side of it: shifted in, what is past it falls away
            const start: i32 = std.math.clamp(column, 0, @as(i32, width - 64));
            var colors: @Vector(64, u8) = given.*;
            var bits = shown;
            if (start != column) {
                var wide: [3 * 64]u8 = @splat(0);
                wide[64..128].* = given.*;
                colors = wide[@intCast(64 + start - column)..][0..64].*;
                const past: u6 = @intCast(@abs(start - column));
                bits = if (start > column) shown >> past else shown << past;
            }
            if (bits == 0) return;
            const down: usize = @intCast(row);
            const at: usize = @intCast(start);
            const line: *[width]u8 = @ptrCast(&canvas.px[down]);
            const px = line[at..][0..64];
            const is_shown: @Vector(64, bool) = @bitCast(bits);
            px.* = @select(u8, is_shown, colors, @as(@Vector(64, u8), px.*));
            const ink: @Vector(64, u8) = @splat(@backingInt(Color.ink));
            const inked = bits & @as(u64, @bitCast(colors == ink));
            const word = at / 64;
            const past: u6 = @intCast(at % 64);
            const filled = &canvas.filled[down];
            const solid = &canvas.solid[down];
            filled[word] |= bits << past;
            solid[word] = (solid[word] | bits << past) & ~(inked << past);
            if (past == 0) return;
            const rest = 63 - past;
            filled[word + 1] |= bits >> 1 >> rest;
            solid[word + 1] = (solid[word + 1] | bits >> 1 >> rest) & ~(inked >> 1 >> rest);
        }

        /// the 64 px from `x` on along row `y`, all of them on the canvas, and which are filled
        pub fn window(canvas: *Self, x: i32, y: i32) struct { px: *[64]u8, filled: u64 } {
            const line: *[width]u8 = @ptrCast(&canvas.px[@intCast(y - canvas.corner[1])]);
            const px = line[@intCast(x - canvas.corner[0])..][0..64];
            return .{ .px = px, .filled = ~canvas.empty(x, y) };
        }

        pub fn lay(canvas: *const Self, on: anytype, how: Lay) void {
            if (comptime !std.meta.hasMethod(@TypeOf(on), "put_row")) return canvas.lay_px(on, how);
            const left = whole(how.at[0]) + canvas.corner[0];
            const top = whole(how.at[1]) + canvas.corner[1];
            const ink: @Vector(64, u8) = @splat(@backingInt(Color.ink));
            for (&canvas.filled, &canvas.px, 0..) |*filled, *line, y| {
                const down = top + @as(i32, @intCast(y));
                if (cyborg_ink.float(down) > how.floor) break;
                const bytes: *const [words][64]u8 = @ptrCast(line);
                for (filled, bytes, 0..) |own, *px, i| {
                    const shown = if (how.ink) own | canvas.beside(y, i) else own;
                    if (shown == 0) continue;
                    const is_own: @Vector(64, bool) = @bitCast(own);
                    const row: [64]u8 = @select(u8, is_own, @as(@Vector(64, u8), px.*), ink);
                    on.put_row(.{ left + @as(i32, @intCast(i * 64)), down }, shown, &row);
                }
            }
        }

        fn lay_px(canvas: *const Self, on: anytype, how: Lay) void {
            const left = how.at[0] + cyborg_ink.float(canvas.corner[0]);
            const top = how.at[1] + cyborg_ink.float(canvas.corner[1]);
            for (&canvas.filled, &canvas.px, 0..) |*filled, *line, y| {
                const down = top + cyborg_ink.float(y);
                if (down > how.floor) break;
                for (filled, 0..) |own, i| {
                    var bits = own;
                    if (how.ink) bits |= canvas.beside(y, i);
                    while (bits != 0) : (bits &= bits - 1) {
                        const bit = @ctz(bits);
                        const x = i * 64 + bit;
                        const color = if (own >> @intCast(bit) & 1 == 0) .ink else line[x];
                        on.put(left + cyborg_ink.float(x), down, color);
                    }
                }
            }
        }

        // the px of a word that touch a solid one
        fn beside(canvas: *const Self, y: usize, i: usize) u64 {
            const own = &canvas.solid[y];
            var near = own[i] << 1 | own[i] >> 1;
            if (i > 0) near |= own[i - 1] >> 63;
            if (i + 1 < words) near |= own[i + 1] << 63;
            if (y > 0) near |= canvas.solid[y - 1][i];
            if (y + 1 < height) near |= canvas.solid[y + 1][i];
            return near;
        }
    };
}

fn whole(value: f64) i32 {
    return @intFromFloat(number.half_even(value));
}

test "canvas: a row's empty px are found from any place on, none past its ends, and filled" {
    const t = std.testing;
    const red: [64]u8 = @splat(@backingInt(Color.red));
    var canvas: Of(320, 40) = undefined;
    for ([_]i32{ -90, -30, -10, 0, 27, 54, 270, 309, 400 }) |x| {
        canvas.begin(.{ -10, -5 });
        canvas.put(60, 0, .sky);
        canvas.put_under(60, 0, .blue);
        const found = canvas.empty(x, 0);
        for (0..64) |bit| {
            const at = x + @as(i32, @intCast(bit));
            const is_empty = at >= -10 and at < 310 and at != 60;
            try t.expectEqual(is_empty, found >> @intCast(bit) & 1 == 1);
        }
        canvas.put_row(x, 0, found, &red);
        try t.expectEqual(0, canvas.empty(x, 0));
        try t.expectEqual(.sky, canvas.get(60, 0).?);
        if (x == 270) try t.expectEqual(null, canvas.get(269, 0));
        if (x == 270) try t.expectEqual(.red, canvas.get(309, 0).?);
    }
    try t.expectEqual(0, canvas.empty(0, 400));
}

test "canvas: ink goes round all but ink, over the seam of two words, not under the floor" {
    const t = std.testing;
    const Tally = struct {
        ink: usize = 0,
        red: usize = 0,
        pub fn put(tally: *@This(), _: f64, _: f64, color: Color) void {
            if (color == .ink) tally.ink += 1 else tally.red += 1;
        }
    };
    var canvas: Of(128, 8) = undefined;
    for ([_]f64{ 20, 63, 64 }) |x| {
        canvas.begin(.{ 0, 0 });
        const pen = canvas.pen(.{ x, 4 });
        pen.put(0.4, -0.4, .red);
        var free: Tally = .{};
        canvas.lay(&free, .{ .ink = true });
        try t.expectEqual(Tally{ .ink = 4, .red = 1 }, free);
        var cut: Tally = .{};
        canvas.lay(&cut, .{ .at = .{ 0, 10 }, .ink = true, .floor = 14 });
        try t.expectEqual(Tally{ .ink = 3, .red = 1 }, cut);
        pen.put(0, 0, .ink);
        var bare: Tally = .{};
        canvas.lay(&bare, .{ .ink = true });
        try t.expectEqual(Tally{ .ink = 1 }, bare);
    }
}
