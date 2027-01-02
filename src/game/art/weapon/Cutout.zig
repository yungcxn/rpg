//! a weapon in the hand drawn by rule: turned px round the hand, inked, then put through a pen

// centred on the hand; the rows and columns drawn in, empty at first: the px outside are stale
px: [side][side]Color = undefined,
from: [2]u8 = nothing[0],
to: [2]u8 = nothing[1],

const Cutout = @This();

const std = @import("std");
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;

pub const middle = 56;
const side = 2 * middle;
const nothing = [2][2]u8{ @splat(side), @splat(0) };

/// empty: a fresh one is left undefined and begun, its px are never copied
pub fn begin(self: *Cutout) void {
    self.from = nothing[0];
    self.to = nothing[1];
}

/// a turn in screen degrees: 0 ahead, 90 down
pub const Turn = struct {
    cos: f64,
    sin: f64,

    pub fn of(degrees: f64) Turn {
        const angle = std.math.degreesToRadians(degrees);
        return .{ .cos = trig.cos(angle), .sin = trig.sin(angle) };
    }

    /// the px of a point `along` the weapon and `across` it
    pub fn at(turn: Turn, along: f64, across: f64) [2]i32 {
        return .{
            half_even(turn.cos * along - turn.sin * across),
            half_even(turn.sin * along + turn.cos * across),
        };
    }
};

/// halves to the even side, as the clips' canvas rounds
pub fn half_even(v: f64) i32 {
    const even = if (@abs(v - @trunc(v)) == 0.5) 2 * @round(v / 2) else @round(v);
    return @intFromFloat(even);
}

/// the part of the weapon's own plane a rule can color: along it, and to either side
pub const Box = struct { from: f64, to: f64, across: f64 };

/// every px of `box` in the color `rule` gives it along and across the weapon
pub fn shape(self: *Cutout, turn: Turn, box: Box, rule: anytype) void {
    const middle_along = (box.from + box.to) / 2;
    const half_along = (box.to - box.from) / 2;
    const up_down = @abs(turn.sin) * half_along + @abs(turn.cos) * box.across;
    const middle_down = turn.sin * middle_along;
    var y: i32 = @intFromFloat(@floor(middle_down - up_down));
    const last: i32 = @intFromFloat(@ceil(middle_down + up_down));
    while (y <= last) : (y += 1) {
        const down: f64 = @floatFromInt(y);
        // the row's px whose along and whose across both lie in the box
        var left: f64 = -middle + 1;
        var right: f64 = middle - 2;
        cut(&left, &right, turn.cos, box.from - down * turn.sin, box.to - down * turn.sin);
        cut(&left, &right, -turn.sin, -box.across - down * turn.cos, box.across - down * turn.cos);
        var x = left;
        while (x <= right) : (x += 1) {
            const along = x * turn.cos + down * turn.sin;
            const across = -x * turn.sin + down * turn.cos;
            const color = rule.color(along, across);
            if (color != .clear) self.set(.{ @intFromFloat(x), y }, color);
        }
    }
}

// narrows a row to where slope * x lies between two bounds, a px more to be safe
fn cut(left: *f64, right: *f64, slope: f64, low: f64, high: f64) void {
    if (@abs(slope) < 1e-6) {
        if (low > 1e-3 or high < -1e-3) right.* = left.* - 1;
        return;
    }
    const one = low / slope;
    const other = high / slope;
    left.* = @max(left.*, @floor(@min(one, other)));
    right.* = @min(right.*, @ceil(@max(one, other)));
}

pub fn set(self: *Cutout, at: [2]i32, color: Color) void {
    const column = at[0] + middle;
    const row = at[1] + middle;
    // the rim stays free for the outline
    if (column < 1 or column >= side - 1 or row < 1 or row >= side - 1) return;
    self.widen(.{ @intCast(row), @intCast(column) }, .{ @intCast(row + 1), @intCast(column + 1) });
    self.px[@intCast(row)][@intCast(column)] = color;
}

// clears what the drawn box gains
fn widen(self: *Cutout, from: [2]u8, to: [2]u8) void {
    const wide = [4]u8{
        @min(self.from[0], from[0]), @min(self.from[1], from[1]),
        @max(self.to[0], to[0]),     @max(self.to[1], to[1]),
    };
    if (wide[0] == self.from[0] and wide[1] == self.from[1] and
        wide[2] == self.to[0] and wide[3] == self.to[1]) return;
    // down the columns: along the rows it is a call
    for (wide[1]..wide[3]) |column| {
        const drawn = column >= self.from[1] and column < self.to[1];
        const above = if (drawn) self.from[0] else wide[2];
        for (wide[0]..above) |row| self.px[row][column] = .clear;
        if (drawn) for (self.to[0]..wide[2]) |row| {
            self.px[row][column] = .clear;
        };
    }
    self.from = wide[0..2].*;
    self.to = wide[2..4].*;
}

pub fn get(self: *const Cutout, at: [2]i32) Color {
    const row = at[1] + middle;
    const column = at[0] + middle;
    const rows = row >= self.from[0] and row < self.to[0];
    const columns = column >= self.from[1] and column < self.to[1];
    return if (rows and columns) self.px[@intCast(row)][@intCast(column)] else .clear;
}

/// ink on every free px beside a drawn one
pub fn outline(self: *Cutout) void {
    if (self.from[0] >= self.to[0]) return;
    const from = self.from;
    const to = self.to;
    self.widen(.{ from[0] - 1, from[1] - 1 }, .{ to[0] + 1, to[1] + 1 });
    for (from[0]..to[0]) |row| for (from[1]..to[1]) |column| {
        const color = self.px[row][column];
        // ink laid here before is no drawn px: it lies on free ones alone, and draws no more ink
        if (color == .clear or color == .ink) continue;
        for ([4]*Color{
            &self.px[row][column + 1], &self.px[row][column - 1],
            &self.px[row + 1][column], &self.px[row - 1][column],
        }) |beside| {
            if (beside.* == .clear) beside.* = .ink;
        }
    };
}

/// what is drawn in `color` is seen through
pub fn clear_of(self: *Cutout, color: Color) void {
    for (self.from[0]..self.to[0]) |row| for (self.px[row][self.from[1]..self.to[1]]) |*px| {
        if (px.* == color) px.* = .clear;
    };
}

/// `top` over this one, its hand `off` px from this one's
pub fn lay_at(self: *Cutout, top: *const Cutout, off: [2]i32) void {
    for (top.from[0]..top.to[0]) |row| for (top.from[1]..top.to[1]) |column| {
        const color = top.px[row][column];
        if (color == .clear) continue;
        const x = @as(i32, @intCast(column)) - middle + off[0];
        const y = @as(i32, @intCast(row)) - middle + off[1];
        self.set(.{ x, y }, color);
    };
}

/// `top` over this one
pub fn lay(self: *Cutout, top: *const Cutout) void {
    if (top.from[0] >= top.to[0]) return;
    self.widen(top.from, top.to);
    for (top.from[0]..top.to[0]) |row| {
        const line = self.px[row][top.from[1]..top.to[1]];
        for (line, top.px[row][top.from[1]..top.to[1]]) |*under, color| {
            if (color != .clear) under.* = color;
        }
    }
}

/// through a pen, the hand at `at`
pub fn stamp(self: *const Cutout, pen: anytype, at: [2]f64) void {
    if (self.from[0] >= self.to[0]) return;
    for (self.from[0]..self.to[0]) |row| for (self.from[1]..self.to[1]) |column| {
        const color = self.px[row][column];
        if (color == .clear) continue;
        const x = at[0] + @as(f64, @floatFromInt(column)) - middle;
        const y = at[1] + @as(f64, @floatFromInt(row)) - middle;
        pen.put(x, y, color);
    };
}

test "a turned bar is inked all round" {
    const bar = struct {
        pub fn color(_: @This(), along: f64, across: f64) Color {
            return if (along >= 0 and along <= 10 and @abs(across) <= 1) .rust else .clear;
        }
    }{};
    for ([_]f64{ 0, 37, 90, -128 }) |degrees| {
        var cutout: Cutout = .{};
        cutout.shape(.of(degrees), .{ .from = 0, .to = 10, .across = 1 }, bar);
        try std.testing.expectEqual(Color.rust, cutout.get(Turn.of(degrees).at(5, 0)));
        cutout.outline();
        for (0..side) |row| for (0..side) |column| {
            const at = [2]i32{
                @as(i32, @intCast(column)) - middle,
                @as(i32, @intCast(row)) - middle,
            };
            if (cutout.get(at) != .rust) continue;
            for ([_][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |step| {
                try std.testing.expect(cutout.get(.{ at[0] + step[0], at[1] + step[1] }) != .clear);
            }
        };
    }
}

test "an empty one puts nothing out" {
    const Tally = struct {
        n: usize = 0,
        pub fn put(tally: *@This(), _: f64, _: f64, _: Color) void {
            tally.n += 1;
        }
    };
    var cutout: Cutout = undefined;
    cutout.begin();
    var tally: Tally = .{};
    cutout.stamp(&tally, .{ 0, 0 });
    try std.testing.expectEqual(0, tally.n);
}
