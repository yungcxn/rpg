//! the nerve's px over the view: each its color and the ground it hangs over, its outline, depth

const std = @import("std");
const palette = @import("palette");
const layout = @import("engine:shader/layout.zig");

pub const columns = layout.max_art[0];
pub const rows = layout.max_art[1];
const Bits = @Int(.unsigned, columns);

/// palette indices, 0 nothing; a row outside its span is stale
letters: [rows][columns]u8,
/// `Depth` of each px
depths: [rows][columns]i16,
/// which rope drew it and how late: a later one wins
turns: [rows][columns]u16,
spans: [rows]Span,
/// px of the ground a cord hangs over; a row not in `shaded` is stale
shade: [rows]Bits,
shaded: std.StaticBitSet(rows),
/// the world's px at its top left
corner: [2]i32,

const NerveCanvas = @This();
const Span = struct { from: u16 = columns, to: u16 = 0 };

/// a ground row of the canvas and whether it stands a little behind or before what stands there
pub const Depth = struct {
    pub const Side = enum(u2) { behind, level, before };

    pub fn of(row: i32, side: Side) i16 {
        return @intCast(std.math.clamp(row, -far, far) * 4 + @backingInt(side));
    }
    const far = 4000;

    /// rows from the canvas' top
    pub fn key(depth: i16) f32 {
        const nudge = [_]f32{ -0.6, 0, 0.6, 0 };
        return @as(f32, @floatFromInt(depth >> 2)) + nudge[@intCast(depth & 3)];
    }
};

pub fn begin(self: *NerveCanvas, cam: [2]f32) void {
    self.corner = .{ @intFromFloat(@floor(cam[0])), @intFromFloat(@floor(cam[1])) };
    for (&self.spans) |*span| span.* = .{};
    self.shaded = .empty;
}

pub const Px = struct { x: i32, y: i32, ground: i32, turn: u16 };

pub fn put(self: *NerveCanvas, px: Px, color: palette.Color) void {
    const x = px.x - self.corner[0];
    const y = px.y - self.corner[1];
    if (x < 0 or x >= columns or y < 0 or y >= rows) return;
    const column: usize = @intCast(x);
    const row: usize = @intCast(y);
    const span = &self.spans[row];
    if (span.from > span.to) self.letters[row] = @splat(0);
    span.from = @min(span.from, @as(u16, @intCast(column)));
    span.to = @max(span.to, @as(u16, @intCast(column)));
    const letter = &self.letters[row][column];
    if (letter.* != 0 and self.turns[row][column] > px.turn) return;
    letter.* = @backingInt(color);
    self.turns[row][column] = px.turn;
    self.depths[row][column] = Depth.of(px.ground - self.corner[1], .level);
}

pub fn shades(self: *NerveCanvas, x: i32, y: i32) void {
    const column = x - self.corner[0];
    const row = y - self.corner[1];
    if (column < 0 or column >= columns or row < 0 or row >= rows) return;
    const own = &self.shade[@intCast(row)];
    if (!self.shaded.isSet(@intCast(row))) own.* = 0;
    self.shaded.set(@intCast(row));
    own.* |= @as(Bits, 1) << @intCast(column);
}

/// the nearest px drawn beside a px of the line says how deep it stands, in this order
const beside = [_][2]i32{
    .{ -1, -1 }, .{ -1, 0 }, .{ -1, 1 }, .{ 0, -1 }, .{ 0, 1 }, .{ 1, -1 }, .{ 1, 0 }, .{ 1, 1 },
};

/// a line of ink round all that is drawn
pub fn outline(self: *NerveCanvas) void {
    const ink = @backingInt(palette.Color.ink);
    const nothing: @Vector(columns, u8) = @splat(0);
    const dark: @Vector(columns, u8) = @splat(ink);
    var drawn: [rows + 2]Bits = undefined;
    // what is dark as the line itself needs none
    var lit: [rows + 2]Bits = undefined;
    for ([_]usize{ 0, rows + 1 }) |past| {
        drawn[past] = 0;
        lit[past] = 0;
    }
    for (&self.spans, 0..) |span, row| {
        if (span.from > span.to) {
            drawn[row + 1] = 0;
            lit[row + 1] = 0;
            continue;
        }
        const own: @Vector(columns, u8) = self.letters[row];
        drawn[row + 1] = @bitCast(own != nothing);
        lit[row + 1] = drawn[row + 1] & @as(Bits, @bitCast(own != dark));
    }
    for (0..rows) |row| {
        const own = drawn[row + 1];
        const round = lit[row + 1] << 1 | lit[row + 1] >> 1 | lit[row] | lit[row + 2];
        var line = round & ~own;
        if (line == 0) continue;
        const span = &self.spans[row];
        if (span.from > span.to) self.letters[row] = @splat(0);
        span.from = @min(span.from, @ctz(line));
        span.to = @max(span.to, @as(u16, columns - 1) - @clz(line));
        while (line != 0) : (line &= line - 1) {
            const column: usize = @ctz(line);
            self.letters[row][column] = ink;
            for (beside) |off| {
                const x = @as(i32, @intCast(column)) + off[0];
                const y = @as(i32, @intCast(row)) + off[1];
                if (x < 0 or x >= columns or y < 0 or y >= rows) continue;
                if (drawn[@intCast(y + 1)] >> @intCast(x) & 1 == 0) continue;
                self.depths[row][column] = self.depths[@intCast(y)][@intCast(x)];
                break;
            }
        }
    }
}

/// him: his feet, the side his px go to from picture row `turns_at` of the world up, and below it
pub const Him = struct { at: [2]f64, above: Depth.Side, below: Depth.Side, turns_at: f64 };

/// what hangs beside him goes behind him or before him, never over his face
pub fn beside_him(self: *NerveCanvas, him: Him) void {
    const ground: i32 = @intFromFloat(@round(him.at[1]));
    const under = @as(i32, @intFromFloat(@ceil(him.at[1] + 9))) - self.corner[1];
    const area = self.columns_near(him.at[0], 15) orelse return;
    for (0..rows) |row| {
        if (self.spans[row].from > self.spans[row].to) continue;
        const y: f64 = @floatFromInt(@as(i32, @intCast(row)) + self.corner[1]);
        const side = if (y > him.turns_at) him.below else him.above;
        const own = Depth.of(ground - self.corner[1], side);
        for (self.depths[row][area[0]..area[1]]) |*depth| {
            if (depth.* >> 2 < under) depth.* = own;
        }
    }
}

/// nor over a foe's: it goes in at its back
/// `tall`: px of it no cord may cross, 0 for one that is not on it
pub fn behind_foe(self: *NerveCanvas, feet: [2]f64, tall: f64) void {
    const area = self.columns_near(feet[0], 12) orelse return;
    const y = feet[1] - @as(f64, @floatFromInt(self.corner[1]));
    const from: i16 = @intFromFloat(std.math.clamp(@ceil(y - 1), -4000, 4000));
    const past: i16 = @intFromFloat(std.math.clamp(@ceil(y + 7), -4000, 4000));
    const back: i16 = @as(i16, @intFromFloat(@round(std.math.clamp(y, -4000, 4000)))) - 1;
    // no px hangs higher over its ground
    const first: usize = @intCast(std.math.clamp(from - highest, 0, rows));
    const last: usize = @intCast(std.math.clamp(past + 8, 0, rows));
    const head: i16 = @intFromFloat(std.math.clamp(y - tall, -4000, 4000));
    for (first..@max(first, last)) |row| {
        if (self.spans[row].from > self.spans[row].to) continue;
        const on_it = tall > 0 and row >= head and row < from;
        for (self.depths[row][area[0]..area[1]]) |*depth| {
            const ground = depth.* >> 2;
            if (ground >= from and (on_it or ground < past)) depth.* = back * 4 + (depth.* & 3);
        }
    }
}
const highest = 70;

// the columns less than `near` px from `x`
fn columns_near(self: *const NerveCanvas, x: f64, near: f64) ?[2]usize {
    const at = x - @as(f64, @floatFromInt(self.corner[0]));
    if (at < -near or at > columns + near) return null;
    const from: usize = @intFromFloat(@max(0, @floor(at - near) + 1));
    const past: usize = @intFromFloat(@min(columns, @ceil(at + near)));
    return if (from < past) .{ from, past } else null;
}

test "nerve canvas: a px has its line round it, as deep as itself; the later turn wins" {
    const t = std.testing;
    const canvas = try t.allocator.create(NerveCanvas);
    defer t.allocator.destroy(canvas);
    canvas.begin(.{ 100, 50 });
    canvas.put(.{ .x = 110, .y = 60, .ground = 70, .turn = 3 }, .snow);
    canvas.put(.{ .x = 110, .y = 60, .ground = 75, .turn = 2 }, .pink);
    canvas.put(.{ .x = 90, .y = 60, .ground = 75, .turn = 2 }, .pink);
    canvas.outline();
    try t.expectEqual(@backingInt(palette.Color.snow), canvas.letters[10][10]);
    for ([_][2]usize{ .{ 9, 10 }, .{ 11, 10 }, .{ 10, 9 }, .{ 10, 11 } }) |at| {
        try t.expectEqual(@backingInt(palette.Color.ink), canvas.letters[at[0]][at[1]]);
        try t.expectEqual(20, Depth.key(canvas.depths[at[0]][at[1]]));
    }
    canvas.behind_foe(.{ 112, 70 }, 0);
    try t.expectEqual(19, Depth.key(canvas.depths[10][10]));
    canvas.beside_him(.{ .at = .{ 112, 66 }, .above = .before, .below = .behind, .turns_at = 200 });
    try t.expectEqual(16.6, Depth.key(canvas.depths[10][10]));
}
