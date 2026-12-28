//! the px of a drawn body in world px, holes and clear ones passed by

const std = @import("std");
const palette = @import("palette");
const layout = @import("engine:shader/layout.zig");
const base_sheet = @import("sheet.zig");

const BodyPx = @This();

left: usize,
top: usize,
w: usize,
h: usize,
flip: bool,
corner: [2]f64,
x: usize = 0,
y: usize = 0,

const Px = struct { x: f64, y: f64, color: palette.Color };

pub fn of(body: layout.Sprite) BodyPx {
    const cells: layout.Cell = @bitCast(body.cell);
    const size: layout.Size = @bitCast(body.size);
    return .{
        .left = @as(usize, cells.tx) * layout.tile_px,
        .top = @as(usize, cells.ty) * layout.tile_px,
        .w = @as(usize, size.w) * layout.tile_px,
        .h = @as(usize, size.h) * layout.tile_px,
        .flip = cells.flip,
        .corner = .{ @floor(body.x), @floor(body.y) },
    };
}

pub fn next(self: *BodyPx) ?Px {
    while (self.y < self.h) {
        const x = self.x;
        const y = self.y;
        self.x += 1;
        if (self.x == self.w) {
            self.x = 0;
            self.y += 1;
        }
        const color = self.at(x, y);
        if (color == .clear) continue;
        return .{
            .x = self.corner[0] + @as(f64, @floatFromInt(x)),
            .y = self.corner[1] + @as(f64, @floatFromInt(y)),
            .color = color,
        };
    }
    return null;
}

/// the px as it is seen, turned over or not, from the body's own upper left
pub fn at(self: *const BodyPx, x: usize, y: usize) palette.Color {
    const across = if (self.flip) self.w - 1 - x else x;
    return @fromBackingInt(@intCast(base_sheet.pixel(self.left + across, self.top + y)));
}

/// all of it as it is seen, rows of px, 0 clear: at comptime far cheaper than `at` a px at a time
pub fn picture(comptime self: BodyPx) [self.h]@Vector(self.w, u4) {
    @setEvalBranchQuota(100_000);
    var out = base_sheet.block(self.w, self.h, self.left, self.top);
    if (self.flip) for (&out) |*row| {
        row.* = std.simd.reverseOrder(row.*);
    };
    return out;
}

/// a bit a px of a `picture` row, the first px the lowest: set where it is not clear
pub fn shown(row: anytype) @Int(.unsigned, @typeInfo(@TypeOf(row)).vector.len) {
    return @bitCast(row != @as(@TypeOf(row), @splat(0)));
}

test "body px: a flipped body is the other one mirrored, every px once" {
    const t = std.testing;
    const cell = @import("engine:sheet/cell.zig");
    inline for (.{ false, true }) |turned| {
        const body: BodyPx = comptime body: {
            var own: layout.Cell = @bitCast(cell.at(4, 2));
            own.flip = turned;
            break :body .of(cell.sprite(3, 5, @bitCast(own), 2, 3));
        };
        const whole = comptime body.picture();
        for (whole, 0..) |row, y| for (@as([body.w]u4, row), 0..) |px, x|
            try t.expectEqual(@backingInt(body.at(x, y)), px);
    }
    var sheet_cell: layout.Cell = @bitCast(cell.at(0, 0));
    var plain: BodyPx = .of(cell.sprite(3, 5, @bitCast(sheet_cell), 2, 2));
    sheet_cell.flip = true;
    const flipped: BodyPx = .of(cell.sprite(3, 5, @bitCast(sheet_cell), 2, 2));
    var n: usize = 0;
    while (plain.next()) |px| : (n += 1) {
        const x: usize = @intFromFloat(px.x - 3);
        const y: usize = @intFromFloat(px.y - 5);
        try t.expectEqual(px.color, flipped.at(plain.w - 1 - x, y));
    }
    try t.expect(n > 0);
}
