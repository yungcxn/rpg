//! a wet thing as the px it covers: discs, cords and drips melt together, then painted as one

// ported from agent/workfiles/art/weapons/dreck.py disc, cord, drip, wet: the filth the user picked
const std = @import("std");
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;
const Cutout = @import("../Cutout.zig");
const grain = @import("../../base/grain.zig");

const Filth = @This();

/// a bit a column, about the same middle as a cutout's; empty rows are stale
rows: [side]u128 = undefined,
from: u8 = side,
to: u8 = 0,

const middle = Cutout.middle;
const side = 2 * middle;

/// what a level's filth is made of: dried mud, wet rust, black rot
pub const Matter = struct {
    dark: Color,
    body: Color,
    // a few px of its upper edge
    glint: Color,
    patch: Color,
    // the light on what is wet, a px here and there
    wet: ?Color,
};
pub const matter = [3]Matter{
    .{ .dark = .ink, .body = .wine, .glint = .rust, .patch = .wine, .wet = null },
    .{ .dark = .ink, .body = .wine, .glint = .orange, .patch = .ink, .wet = .sand },
    .{ .dark = .ink, .body = .ink, .glint = .lime, .patch = .wine, .wet = .snow },
};
// how rare a glint and a patch are
const glint_over = [3]f64{ 0.63, 0.74, 0.63 };
const patch_over = [3]f64{ 0.62, 0.56, 0.7 };

pub fn begin(self: *Filth) void {
    self.from = side;
    self.to = 0;
}

pub fn empty(self: *const Filth) bool {
    return self.from >= self.to;
}

// columns `left` to `right` of a row, both in
fn span(self: *Filth, y: i32, left: i32, right: i32) void {
    const row = y + middle;
    const first = @max(1, left + middle);
    const last = @min(side - 2, right + middle);
    if (row < 1 or row >= side - 1 or first > last) return;
    const at: u8 = @intCast(row);
    self.open(at);
    const long: u7 = @intCast(last - first + 1);
    self.rows[at] |= ((@as(u128, 1) << long) - 1) << @as(u7, @intCast(first));
}

// clears what the drawn rows gain
fn open(self: *Filth, row: u8) void {
    if (self.empty()) {
        self.rows[row] = 0;
        self.from = row;
        self.to = row + 1;
    }
    while (self.from > row) {
        self.from -= 1;
        self.rows[self.from] = 0;
    }
    while (self.to <= row) : (self.to += 1) self.rows[self.to] = 0;
}

fn row_at(self: *const Filth, row: usize) u128 {
    return if (row >= self.from and row < self.to) self.rows[row] else 0;
}

/// `tall` times as high as it is wide
pub fn disc(self: *Filth, x: f64, y: f64, radius: f64, tall: f64) void {
    if (radius < 0.8) {
        const column = Cutout.half_even(x);
        return self.span(Cutout.half_even(y), column, column);
    }
    const high = radius * tall;
    var down = @ceil(y - high);
    while (down <= y + high) : (down += 1) {
        const off = (down - y) / tall;
        const half = @sqrt(@max(0, radius * radius - off * off));
        const left: i32 = @intFromFloat(@ceil(x - half));
        const right: i32 = @intFromFloat(@floor(x + half));
        self.span(@intFromFloat(down), left, right);
    }
}

/// a round thing along a path, `wide.at(0..1)` its half width there
pub fn cord(self: *Filth, path: []const [2]f64, wide: anytype) void {
    const parts: f64 = @floatFromInt(path.len - 1);
    for (path[0 .. path.len - 1], path[1..], 0..) |here, next, i| {
        const long = trig.hypot(next[0] - here[0], next[1] - here[1]);
        const steps = @max(1, @ceil(long));
        var step: f64 = 0;
        while (step < steps) : (step += 1) {
            const share = step / steps;
            const along = (@as(f64, @floatFromInt(i)) + share) / parts;
            const x = std.math.lerp(here[0], next[0], share);
            const y = std.math.lerp(here[1], next[1], share);
            self.disc(x, y, wide.at(along), 1);
        }
    }
}

/// it hangs: thin where it is stretched, round and heavy at its end
pub fn drip(self: *Filth, x: f64, y: f64, long: f64, radius: f64, sway: f64) void {
    if (long < 1) return;
    var path: [9][2]f64 = undefined;
    for (&path, 0..) |*point, i| {
        const share = @as(f64, @floatFromInt(i)) / 8;
        point.* = .{ x + sway * share * share, y + long * share };
    }
    self.cord(&path, Neck{ .radius = radius });
    self.disc(x + sway, y + long, radius * @min(1, 0.5 + long / 12), 1.25);
}

const Neck = struct {
    radius: f64,

    pub fn at(neck: Neck, share: f64) f64 {
        return if (share < 0.8) @max(0.5, neck.radius * 0.6 * (1 - share * 3)) else 0.7;
    }
};

/// its px in the filth of `level`; `origin` px from where its grain is fixed to its middle
pub fn paint(self: *const Filth, out: *Cutout, level: u2, seed: i64, origin: [2]i32) void {
    if (self.empty()) return;
    const own = &matter[level];
    for (self.from..self.to) |row| {
        const here = self.rows[row];
        const over = self.row_at(row - 1);
        const second = self.row_at(row -| 2);
        const low = ~(self.row_at(row + 1) & self.row_at(row + 2));
        var left = here;
        while (left != 0) : (left &= left - 1) {
            const column: u7 = @intCast(@ctz(left));
            const bit = @as(u128, 1) << column;
            const at = [2]i32{ @as(i32, column) - middle, @as(i32, @intCast(row)) - middle };
            const x = at[0] + origin[0];
            const across: f64 = @floatFromInt(x);
            const down: f64 = @floatFromInt(at[1] + origin[1]);
            const top = over & bit == 0;
            const color = color: {
                const free = top and over & (bit >> 1) == 0;
                if (free and grain.soft(across, down, seed) > glint_over[level]) {
                    break :color own.glint;
                }
                if (own.wet) |wet| {
                    const under_top = !top and second & bit == 0;
                    if (under_top and grain.at(@divFloor(x, 2), 8, seed) > 0.9) break :color wet;
                }
                if (low & bit != 0) break :color own.dark;
                const patched = grain.soft(across, down, seed + 1) > patch_over[level];
                break :color if (patched) own.patch else own.body;
            };
            out.set(at, color);
        }
    }
}

test "filth: what overlaps is one, its px stay on the canvas, an empty one paints nothing" {
    const t = std.testing;
    var filth: Filth = .{};
    var cutout: Cutout = .{};
    filth.paint(&cutout, 0, 1, .{ 0, 0 });
    try t.expectEqual(Color.clear, cutout.get(.{ 0, 0 }));
    filth.disc(0, 0, 3, 1);
    filth.disc(1, 0, 3, 1);
    try t.expectEqual(8, @popCount(filth.rows[middle]));
    filth.disc(400, -400, 5, 1);
    filth.disc(0, 54, 6, 1);
    filth.drip(0, 0, 9, 1.4, 0);
    filth.paint(&cutout, 2, 1, .{ 0, 0 });
    try t.expect(cutout.get(.{ 0, 0 }) != .clear);
    try t.expect(cutout.get(.{ 0, 9 }) != .clear);
    try t.expectEqual(Color.clear, cutout.get(.{ 20, 0 }));
}
