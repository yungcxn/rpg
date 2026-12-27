//! the tide's canvas: a px keeps what stands nearest the eye, and the ground that stands on

colors: [rows][columns]u8,
// 1: the row is cleared for this drawing, the others hold what they held
opened: [rows]u8,
// px down the screen from its middle of the ground under each px
grounds: [rows][columns]f32,
// torn thin at its back: no edge there
thin: [rows][columns]bool,

const Water = @This();

const std = @import("std");
const Color = @import("palette").Color;
const SheetStrip = @import("engine:sheet/Strip.zig");

pub const columns = 160;
pub const rows = 176;
pub const middle = [2]i32{ columns / 2, 104 };

const ink = @backingInt(Color.ink);

/// what is left of a length that runs up or down the screen
pub const share_seen = 0.8;

pub fn begin(self: *Water) void {
    const all: *align(1) @Vector(rows, u8) = @ptrCast(&self.opened);
    all.* = @splat(0);
}

// a row is cleared as the first px comes near it: a tide fills few of them
inline fn open(self: *Water, row: usize) void {
    if (self.opened[row] != 0) return;
    self.opened[row] = 1;
    const line: *align(1) @Vector(columns, u8) = @ptrCast(&self.colors[row]);
    line.* = @splat(0);
}

fn open_beside(self: *Water, row: usize) void {
    self.open(row - 1);
    self.open(row + 1);
}

/// a px still free for what stands at its ground
pub const Spot = struct { row: usize, column: usize, ground: f32 };

/// null: covered by what is as near the eye or nearer. draw from the front to the back and ask
/// before a color is worked out: ten px lie behind each one that is seen
pub inline fn free(self: *Water, x: f64, y: f64, ground: f64) ?Spot {
    const column = whole(x) + middle[0];
    const row = whole(y) + middle[1];
    // the rim stays free for its edge
    if (column < 1 or column >= columns - 1 or row < 1 or row >= rows - 1) return null;
    const spot: Spot = .{
        .row = @intCast(row),
        .column = @intCast(column),
        .ground = @floatCast(ground),
    };
    self.open(spot.row);
    const drawn = self.colors[spot.row][spot.column] != 0;
    if (drawn and self.grounds[spot.row][spot.column] >= spot.ground) return null;
    return spot;
}

pub inline fn put(self: *Water, spot: Spot, color: Color, thin: bool) void {
    self.colors[spot.row][spot.column] = @backingInt(color);
    self.grounds[spot.row][spot.column] = spot.ground;
    self.thin[spot.row][spot.column] = thin;
}

/// halves to the even side, as the clips' canvas rounds
pub fn whole(v: f64) i32 {
    const half_up = 0x1.8p52;
    return @intFromFloat((v + half_up) - half_up);
}

/// a point `ahead` px on its way and `aside` of it, `up` px over the ground
pub const Point = struct {
    x: f64,
    y: f64,
    ground: f64,

    pub fn of(dir: SheetStrip.Dir, ahead: f64, aside: f64, up: f64) Point {
        const ground = switch (dir) {
            .right, .left => aside,
            .down => ahead * share_seen,
            .up => -ahead * share_seen,
        };
        const x = switch (dir) {
            .right => ahead,
            .left => -ahead,
            .down, .up => aside,
        };
        return .{ .x = x, .y = ground - up, .ground = ground };
    }
};

const lane = 32;

/// nothing is drawn in it
pub fn empty(self: *const Water, row: usize) bool {
    if (self.opened[row] == 0) return true;
    const line = &self.colors[row];
    var any: @Vector(lane, u8) = @splat(0);
    for (0..columns / lane) |nth| {
        any |= @as(@Vector(lane, u8), line[nth * lane ..][0..lane].*);
    }
    return @reduce(.Or, any) == 0;
}

/// the px rounding left out inside it, right of or under a drawn one
pub fn close_holes(self: *Water) void {
    for (1..rows - 1) |row| {
        if (self.empty(row)) continue;
        self.open_beside(row);
        for (1..columns - 1) |column| {
            if (self.colors[row][column] != 0) continue;
            const beside = [4][2]usize{
                .{ row, column - 1 }, .{ row - 1, column },
                .{ row, column + 1 }, .{ row + 1, column },
            };
            var drawn: u8 = 0;
            for (beside) |at| drawn += @intFromBool(self.colors[at[0]][at[1]] != 0);
            if (drawn < 3) continue;
            const from = if (self.colors[row][column - 1] != 0) beside[0] else beside[1];
            self.colors[row][column] = self.colors[from[0]][from[1]];
            self.grounds[row][column] = self.grounds[from[0]][from[1]];
            self.thin[row][column] = false;
        }
    }
}

/// ink round it, not where it is torn thin
pub fn outline(self: *Water) void {
    for (1..rows - 1) |row| {
        if (self.empty(row)) continue;
        self.open_beside(row);
        for (1..columns - 1) |column| {
            const color = self.colors[row][column];
            if (color == 0 or color == ink or self.thin[row][column]) continue;
            for ([4][2]usize{
                .{ row, column + 1 }, .{ row, column - 1 },
                .{ row + 1, column }, .{ row - 1, column },
            }) |at| {
                if (self.colors[at[0]][at[1]] != 0) continue;
                self.colors[at[0]][at[1]] = ink;
                self.grounds[at[0]][at[1]] = self.grounds[row][column];
            }
        }
    }
}

test "what stands nearer the eye covers what stands behind it, whichever came first" {
    const t = std.testing;
    var water: Water = undefined;
    water.begin();
    water.put(water.free(2.5, -3, 1).?, .navy, false);
    water.put(water.free(2, -3, 4).?, .snow, false);
    water.put(water.free(3, -3, 1).?, .sky, false);
    try t.expectEqual(null, water.free(2, -3, 4));
    const row = middle[1] - 3;
    try t.expectEqual(@backingInt(Color.snow), water.colors[row][middle[0] + 2]);
    try t.expectEqual(@backingInt(Color.sky), water.colors[row][middle[0] + 3]);
    water.outline();
    try t.expectEqual(ink, water.colors[row][middle[0] + 4]);
    try t.expectEqual(null, water.free(900, 0, 0));
}
