//! small still pictures out of the palette's letters, their ink with them

const palette = @import("palette");
const number = @import("../../../base/number.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const Color = palette.Color;

const letters = ".kwnrugolspbiyeW";

// the letters of `rows`, a px of ink round them
fn Inked(comptime rows: []const []const u8) type {
    return [rows.len + 2][rows[0].len + 2]Color;
}

pub fn inked(comptime rows: []const []const u8) Inked(rows) {
    comptime {
        @setEvalBranchQuota(100_000);
        var out: Inked(rows) = @splat(@splat(.clear));
        for (rows, 1..) |row, y| for (row, 1..) |letter, x| {
            out[y][x] = @fromBackingInt(@as(u4, for (letters, 0..) |own, i| {
                if (own == letter) break i;
            } else unreachable));
        };
        edge(&out);
        return out;
    }
}

/// px laid down apart, `reach` to all sides of 0, 0, to be looked at before they are drawn
pub fn Grid(comptime reach: usize) type {
    return struct {
        cells: [2 * reach + 1][2 * reach + 1]Color,

        const Self = @This();

        /// clean, down its columns in words so narrow that a small one is not made one call either
        pub fn begin(grid: *Self) void {
            const word = 2;
            const clean: [word]Color = @splat(.clear);
            const wide = 2 * reach + 1;
            var from: usize = 0;
            while (from < wide) : (from += word) {
                const column = @min(from, wide - word);
                for (&grid.cells) |*row| row[column..][0..word].* = clean;
            }
        }

        pub fn put(grid: *Self, x: f64, y: f64, color: Color) void {
            grid.at(x, y).* = color;
        }

        pub fn at(grid: *Self, x: f64, y: f64) *Color {
            return &grid.cells[place(y)][place(x)];
        }

        fn place(px: f64) usize {
            return @intFromFloat(number.half_even(px) + reach);
        }
    };
}

/// a px of ink round all that is not ink itself; its outer px are clear
pub fn edge(cells: anytype) void {
    for (cells[0..], 0..) |*row, y| for (row, 0..) |*cell, x| {
        if (cell.* != .clear) continue;
        const near = (x > 0 and shows(row[x - 1])) or
            (x + 1 < row.len and shows(row[x + 1])) or
            (y > 0 and shows(cells[y - 1][x])) or
            (y + 1 < cells.len and shows(cells[y + 1][x]));
        if (near) cell.* = .ink;
    };
}

fn shows(color: Color) bool {
    return color != .clear and color != .ink;
}

/// the px a stamp turns about: its middle on what it is put
pub fn middle_of(cells: anytype) [2]i32 {
    return .{ (cells[0].len - 2) / 2 + 1, (cells.len - 2) / 2 + 1 };
}

/// its middle on the px of `spot`, a row at a time
pub fn put(spot: anytype, cells: anytype) void {
    put_burning(spot, spot.pen, &.{}, cells);
}

/// what of it is of the colors `glowing` goes on `burning` in place of the spot's own pen
pub fn put_burning(spot: anytype, burning: anytype, glowing: []const Color, cells: anytype) void {
    const word = Weave.word;
    const middle = middle_of(cells);
    const left = Weave.px_of(spot.at[0]) - middle[0];
    const top = Weave.px_of(spot.at[1]) - middle[1];
    for (cells, 0..) |*own, y| {
        var row: [word]u8 = @splat(0);
        row[0..own.len].* = @as(*const [own.len]u8, @ptrCast(own)).*;
        const px: @Vector(word, u8) = row;
        const at = [2]i32{ left, top + @as(i32, @intCast(y)) };
        var glows: u64 = 0;
        for (glowing) |color| glows |= are(px, color);
        const shown = ~are(px, .clear) & ~glows;
        if (shown != 0) Weave.put_row(spot.pen, at, shown, &row);
        if (glows != 0) Weave.put_row(burning, at, glows, &row);
    }
}

fn are(px: @Vector(Weave.word, u8), color: Color) u64 {
    return @bitCast(px == @as(@Vector(Weave.word, u8), @splat(@backingInt(color))));
}
