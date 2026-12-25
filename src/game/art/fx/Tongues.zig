//! tongues grown into one fire: white at the root, red at the tips, licks that tear off, inked

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../base/number.zig");

const Color = palette.Color;
const Tongues = @This();

/// how hot each px is, 0 none; stale outside its row's span
heat: [rows][columns]f32 = undefined,
spans: [rows]Span = @splat(.{}),

const columns = 96;
const rows = 88;
/// the px of the grid the fire stands on
const root = [2]i32{ columns / 2, 60 };
const Span = struct { from: i32 = columns, to: i32 = -1 };

/// a tongue stands at a px round the fire's middle, `high` and half `wide` px
pub const Tongue = struct { x: f64, y: f64, high: f64, wide: f64, seed: f64 };

const lowest = 1.5;
// a tongue's lowest two rows, of its width
const feet_wide = [2]f64{ 0.45, 0.8 };
const torn_from = 7;
const torn_share = 0.55;
const torn_young = 0.3;

pub fn begin(self: *Tongues) void {
    for (&self.spans) |*span| span.* = .{};
}

/// as it stands in frame `t` of the drawing (two ticks)
pub fn grow(self: *Tongues, tongue: Tongue, t: f64) void {
    const high = tongue.high;
    if (high < lowest) return;
    const sunk: f64 = if (tongue.wide > 2) 1 else 0;
    const foot = number.half_even(tongue.y) + sunk;
    var up: f64 = 0;
    while (up <= high) : (up += 1) {
        const share = up / high;
        const tapered = number.power(0.75, 1 - share);
        const belly = 0.72 + 0.5 * trig.sin(@min(1, share * 2.6) * std.math.pi * 0.5 + 0.3);
        const pinched = if (up < feet_wide.len) feet_wide[@intFromFloat(up)] else 1;
        const half = tongue.wide * tapered * belly * pinched;
        const lean = trig.sin(sway(tongue, t) - share * 3.4) * share * (1.2 + high * 0.13);
        const middle = tongue.x + lean - 0.9 * share * share;
        var across = @floor(middle - half);
        while (across <= @ceil(middle + half)) : (across += 1) {
            const off = @abs(across - middle) / @max(0.5, half);
            if (off > 1) continue;
            const hot = (1 - off * 0.62) * (1 - share * 0.8);
            if (self.px(across, foot - up)) |own| own.* = @max(own.*, @as(f32, @floatCast(hot)));
        }
    }
    self.tear(tongue, t);
}

// a lick torn off the tip, on its way up
fn tear(self: *Tongues, tongue: Tongue, t: f64) void {
    const turn = t * 0.11 + tongue.seed * 0.37;
    const age = turn - @floor(turn);
    if (tongue.high <= torn_from or age >= torn_share) return;
    const x = number.half_even(tongue.x + trig.sin(sway(tongue, t) - 3.4) * 2 - age * 3);
    const y = number.half_even(tongue.y - tongue.high - 1 - age * 9);
    if (age < torn_young) {
        self.spark(x, y, 0.3);
        self.spark(x, y - 1, 0.1);
    } else self.spark(x, y, 0.1);
}

fn sway(tongue: Tongue, t: f64) f64 {
    return t * 0.75 + tongue.seed * 2.1;
}

fn spark(self: *Tongues, x: f64, y: f64, hot: f32) void {
    const own = self.px(x, y) orelse return;
    if (own.* == 0) own.* = hot;
}

fn px(self: *Tongues, x: f64, y: f64) ?*f32 {
    const column = root[0] + @as(i32, @intFromFloat(x));
    const row = root[1] + @as(i32, @intFromFloat(y));
    // the outer px are the ink's
    if (column < 1 or column >= columns - 1 or row < 1 or row >= rows - 1) return null;
    const line = &self.heat[@intCast(row)];
    const span = &self.spans[@intCast(row)];
    if (span.from > span.to) line.* = @splat(0);
    span.from = @min(span.from, column);
    span.to = @max(span.to, column);
    return &line[@intCast(column)];
}

/// the fire on the world, its middle at `at`
pub fn draw(self: *const Tongues, pen: anytype, at: [2]f64) void {
    for (1..rows - 1) |row| {
        var span: Span = .{};
        for (self.spans[row - 1 .. row + 2]) |near| {
            if (near.from > near.to) continue;
            span = .{ .from = @min(span.from, near.from - 1), .to = @max(span.to, near.to + 1) };
        }
        var column = span.from;
        while (column <= span.to) : (column += 1) {
            const y: i32 = @intCast(row);
            const color = self.color_at(column, y) orelse continue;
            pen.put(
                at[0] + @as(f64, @floatFromInt(column - root[0])),
                at[1] + @as(f64, @floatFromInt(y - root[1])),
                color,
            );
        }
    }
}

fn color_at(self: *const Tongues, column: i32, row: i32) ?Color {
    const hot = self.heat_at(column, row);
    if (hot > 0.74) return .snow;
    if (hot > 0.5) return .sand;
    if (hot > 0.27) return .orange;
    if (hot > 0) return .red;
    const beside = self.heat_at(column - 1, row) + self.heat_at(column + 1, row);
    const over = self.heat_at(column, row - 1) + self.heat_at(column, row + 1);
    return if (beside + over > 0) .ink else null;
}

fn heat_at(self: *const Tongues, column: i32, row: i32) f32 {
    const span = self.spans[@intCast(row)];
    return if (column < span.from or column > span.to)
        0
    else
        self.heat[@intCast(row)][@intCast(column)];
}

const TestPen = struct {
    seen: *std.EnumArray(Color, u32),
    top: *f64,

    pub fn put(pen: TestPen, _: f64, y: f64, shown: Color) void {
        pen.seen.getPtr(shown).* += 1;
        pen.top.* = @min(pen.top.*, y);
    }
};

test "a tongue: hot at its root, inked round, as high as asked; none too low to be one" {
    const t = std.testing;
    var tongues: Tongues = .{};
    var seen: std.EnumArray(Color, u32) = .initFill(0);
    var top: f64 = 0;
    const pen: TestPen = .{ .seen = &seen, .top = &top };
    tongues.grow(.{ .x = 0, .y = 0, .high = 1.4, .wide = 3, .seed = 1 }, 3);
    tongues.draw(pen, .{ 0, 0 });
    for (seen.values) |count| try t.expectEqual(0, count);

    tongues.grow(.{ .x = 0, .y = 0, .high = 12, .wide = 3, .seed = 1 }, 9);
    tongues.draw(pen, .{ 0, 0 });
    for ([_]Color{ .snow, .sand, .orange, .red, .ink }) |shown| try t.expect(seen.get(shown) > 0);
    try t.expect(top <= -12 and top >= -24);
    // past the grid nothing is drawn and nothing breaks
    tongues.grow(.{ .x = 47, .y = -50, .high = 40, .wide = 9, .seed = 2 }, 1);
    tongues.draw(pen, .{ 0, 0 });
}
