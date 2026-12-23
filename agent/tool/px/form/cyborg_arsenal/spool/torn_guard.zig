//! the big foe with its guard torn: bareheaded and bent, the horn hangs down its front by a strap

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");

const float = kit.float;

// the drawn foe from its horn's top row down, from its horn's bell to the right
const left = -16;
const top = 26;
const horn_w = 26;
const horn_h = 10;
const bare = [_][]const u8{
    "...............kkkkkk...",
    "..............kuunnnnk..",
    ".............kuunnnunnk.",
    ".............kuuwnnnnnk.",
    ".............kuuuwnnnok.",
};
const strap = [2]f64{ 15, 4 };
// from its middle and over its feet: where the strap holds the horn now
const hangs_at = [2]f64{ -10, 17 };
const mouth = [2]f64{ -4, 19 };

/// `at` is the middle of its feet in the layer it is drawn in
pub fn bend(layer: Canvas, at: [2]f64, age: usize) void {
    var horn: [horn_h][horn_w]u8 = @splat(@splat(0));
    for (&horn, 0..) |*row, j| for (row, 0..) |*index, i| {
        const x = at[0] + left + float(i);
        const y = at[1] - top + float(j);
        if (j > 8 and i > 12) continue;
        const found = layer.index_at(x, y) orelse 0;
        const thin = if (i < 12) true else j < 5 or (j == 5 and i < 17);
        if (thin and i < 20) index.* = found;
        write(layer, x, y, 0);
    };
    for (bare, 4..) |row, j| for (row, 0..) |tone, i| {
        if (tone == '.') continue;
        layer.put(at[0] + left + float(i), at[1] - top + float(j), switch (tone) {
            'k' => .ink,
            'n' => .navy,
            'u' => .rust,
            'w' => .wine,
            else => .orange,
        });
    };
    wound(layer, at);
    slump(layer, at, @min(1, float(age + 1) / 5));
    const now = float(age);
    // it drops, swings through and comes to rest straight down
    const swing = 90 - 90 * @exp(-now / 6) * @cos(now * 0.5);
    const chin = [2]f64{ at[0] + mouth[0], at[1] - mouth[1] };
    layer.line(chin[0], chin[1], at[0] + hangs_at[0], at[1] - hangs_at[1], &.{.ink});
    hang(layer, .{ at[0] + hangs_at[0], at[1] - hangs_at[1] }, &horn, -swing);
}

/// nothing is written too
fn write(layer: Canvas, x: f64, y: f64, index: u8) void {
    layer.px[@as(usize, @intFromFloat(y)) * layer.w + @as(usize, @intFromFloat(x))] = index;
}

/// the place the plate was torn from
fn wound(layer: Canvas, at: [2]f64) void {
    const rows = [_][]const u8{ ".kkk", "kwrwk", "kwwrk", "kwrk.", ".kk.." };
    for (rows, 0..) |row, j| for (row, 0..) |tone, i| {
        if (tone == '.') continue;
        const x = at[0] - 2 + float(i);
        const y = at[1] - 14 + float(j);
        if ((layer.index_at(x, y) orelse 0) == 0) continue;
        layer.put(x, y, switch (tone) {
            'k' => .ink,
            'r' => .red,
            else => .wine,
        });
    };
}

/// its upper half leans over its feet, the head furthest
fn slump(layer: Canvas, at: [2]f64, part: f64) void {
    var up: f64 = 24;
    while (up > 6) : (up -= 1) {
        const lean = @round(part * (if (up > 17) @as(f64, 4) else (up - 6) / 4));
        const y = at[1] - up;
        var x = at[0] - 14;
        while (x < at[0] + 18) : (x += 1) {
            write(layer, x - lean, y, layer.index_at(x, y) orelse 0);
        }
    }
    // two rows of its knees go
    const sunk = @round(2 * part);
    var y = at[1] - 5;
    while (y > at[1] - 28) : (y -= 1) {
        var x = at[0] - 18;
        while (x < at[0] + 18) : (x += 1) {
            write(layer, x, y, layer.index_at(x, y - sunk) orelse 0);
        }
    }
}

fn hang(layer: Canvas, from: [2]f64, horn: *const [horn_h][horn_w]u8, angle: f64) void {
    const a = std.math.degreesToRadians(angle);
    const reach = 18;
    for ([2]bool{ true, false }) |rim| {
        var k: usize = 0;
        while (k < (2 * reach + 1) * (2 * reach + 1)) : (k += 1) {
            const dx = float(k % (2 * reach + 1)) - reach;
            const dy = float(k / (2 * reach + 1)) - reach;
            const i = @round(strap[0] + dx * @cos(a) + dy * @sin(a));
            const j = @round(strap[1] - dx * @sin(a) + dy * @cos(a));
            if (i < 0 or j < 0 or i >= horn_w or j >= horn_h) continue;
            const index = horn[@intFromFloat(j)][@intFromFloat(i)];
            if (index == 0) continue;
            const x = from[0] + dx;
            const y = from[1] + dy;
            if (!rim) layer.put_raw(x, y, index);
            if (rim) for ([4][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |off| {
                layer.put(x + off[0], y + off[1], .ink);
            };
        }
    }
}

/// the plate off its breast: up and away over it, then it lies there
pub fn plate(c: Canvas, x: f64, age: usize) void {
    const shapes = [_][]const []const u8{
        &.{ ".kkkk.", "kooouk", "kouuwk", ".kkkk." },
        &.{ ".kk.", "kouk", "kouk", "kouk", "kuwk", ".kk." },
    };
    const up = 1.4;
    const fall = 0.42;
    const start = 13;
    const span = (up + @sqrt(up * up + 2 * fall * @as(f64, start))) / fall;
    const now = @min(float(age), span);
    const flies = float(age) < span;
    const shape = shapes[if (flies) age / 2 % 2 else 0];
    const low = kit.ground + 1 - @max(0, start + up * now - fall * now * now / 2);
    const at = x + 4 + now * 1.6;
    for (shape, 0..) |row, j| for (row, 0..) |tone, i| {
        if (tone == '.') continue;
        c.put(at + float(i), low - float(shape.len - 1 - j), switch (tone) {
            'k' => .ink,
            'o' => .orange,
            'u' => .rust,
            else => .wine,
        });
    };
}
