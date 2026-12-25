//! a slab of the field torn up: grass on ragged earth; it turns over, falls clear of the man

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../../base/number.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const Shade = @import("Shade.zig");
const Color = palette.Color;

// px of it round its middle: 7 to each side, 3 over, 4 under
const middle = 7;
const top = 3;
const rows = 8;
const columns = 2 * middle + 1;

const gravity = 0.27;
const lies_frames = 4;
// eighths of its size it loses, one a frame; the last two are too small to see
const shrinks = 7;
/// thrown, bounced twice, lain and gone
pub const life = 65;

shape: [rows][columns]Color,
at: [2]f64,
up: f64 = 4,
speed: [2]f64,
rise: f64,
spin: f64 = 0.12,
// px beside the man it has to clear
room: f64,
side: f64,
flown: u32 = 0,
lain: u32 = 0,
lies: bool = false,
gone: u32 = 0,

const Sod = @This();

/// the slab `index` of a burst of `stage` round `at`
pub fn thrown(at: [2]f64, index: u32, stage: u2, seed: u32) Sod {
    var rolls: number.Rolls = .init(seed);
    const aim = cyborg_ink.float(index) * 2.399 + 0.4;
    const along: [2]f64 = .{ trig.cos(aim), trig.sin(aim) };
    const half = rolls.whole(3, 3 + @as(i32, stage));
    return .{
        .shape = shape_of(half, &rolls),
        .at = .{ at[0] + along[0] * 16, at[1] + along[1] * 7 },
        .speed = .{ along[0] * 2.2, along[1] * 0.9 },
        .rise = rolls.between(3, 3.4 + 0.4 * cyborg_ink.float(stage)),
        .room = rolls.between(26, 40),
        .side = if (along[0] >= 0) 1 else -1,
    };
}

fn shape_of(half: i32, rolls: *number.Rolls) [rows][columns]Color {
    var shape: [rows][columns]Color = @splat(@splat(.clear));
    var u = -half;
    while (u <= half) : (u += 1) {
        const deep = rolls.whole(1, 3);
        const column: usize = @intCast(u + middle);
        shape[top - 1][column] = if (@rem(u, 3) != 0) .lime else .green;
        if (@rem(u + half, 3) == 0 and u < half) shape[top - 2][column] = .green;
        var v: i32 = 0;
        while (v < deep + @intFromBool(@abs(u) < half)) : (v += 1) {
            const earth = v < deep and v < 2 and @rem(u + v, 5) != 0;
            shape[@intCast(v + top)][column] = if (earth) .rust else .wine;
        }
    }
    const bare = shape;
    for (&shape, 0..) |*line, y| for (line, 0..) |*color, x| {
        if (color.* != .clear) continue;
        const beside = (x > 0 and bare[y][x - 1] != .clear) or
            (x + 1 < line.len and bare[y][x + 1] != .clear) or
            (y > 0 and bare[y - 1][x] != .clear) or
            (y + 1 < bare.len and bare[y + 1][x] != .clear);
        if (beside) color.* = .ink;
    };
    return shape;
}

/// a frame on; `man`: where he stands
pub fn step(sod: *Sod, man: [2]f64) void {
    if (sod.gone > 0) {
        sod.gone += 1;
        return;
    }
    if (sod.lies) sod.lain += 1 else sod.fly();
    const off = sod.at[0] - man[0];
    const down = sod.at[1] - man[1];
    const close = down > -34 and down < 14;
    if (sod.lies) {
        if (sod.lain >= lies_frames or (close and @abs(off) < 22)) sod.gone = 1;
        return;
    }
    if (!close) return;
    // turned aside while it flies, so it lands clear of him
    if (@abs(off) > 6) sod.side = if (off > 0) 1 else -1;
    const root = @sqrt(@max(0, sod.rise * sod.rise + 2 * gravity * @max(0, sod.up)));
    const left = (sod.rise + root) * (1.0 / gravity);
    const short = sod.room - (off + sod.speed[0] * left) * sod.side;
    if (short > 0) sod.speed[0] += sod.side * @min(0.9, short / @max(2, left));
}

fn fly(sod: *Sod) void {
    sod.flown += 1;
    for (&sod.at, sod.speed) |*at, speed| at.* += speed;
    sod.up += sod.rise;
    sod.rise -= gravity;
    if (sod.up > 0 or sod.rise >= 0) return;
    sod.up = 0;
    if (sod.rise >= -1.4) {
        sod.lies = true;
        return;
    }
    sod.rise *= -0.3;
    for (&sod.speed) |*speed| speed.* *= 0.5;
    sod.spin *= 0.5;
}

pub fn over(sod: *const Sod) bool {
    return sod.gone >= shrinks;
}

/// the line of the field it is drawn at: near a man always behind him
pub fn stands_at(sod: *const Sod, man: [2]f64) f64 {
    const near = @abs(sod.at[0] - man[0]) < 26;
    return if (near) @min(sod.at[1], man[1] - 0.2) else sod.at[1];
}

pub fn draw(sod: *const Sod, on: anytype) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const turned: u32 = @intFromFloat(cyborg_ink.float(sod.flown) * sod.spin);
    const quarter: u2 = @truncate(turned);
    // down it lies on its broad side
    const shown = if (sod.lies) quarter +% (quarter & 1) else quarter;
    const low: f64 = if (sod.lies) sod.lowest(shown) else 0;
    const per_size = per_sizes[@min(sod.gone, shrinks)];
    const x = number.half_even(sod.at[0]);
    const y = number.half_even(sod.at[1]) - number.half_even(sod.up);
    var down: f64 = -8;
    while (down <= 8) : (down += 1) {
        var across: f64 = -8;
        while (across <= 8) : (across += 1) {
            const color = sod.px(
                shown,
                number.half_even(across * per_size),
                number.half_even(down * per_size) + low,
            );
            if (color != .clear) pen.put(x + across, y + down, color);
        }
    }
}

const per_sizes = sizes: {
    var out: [shrinks + 1]f64 = undefined;
    for (&out, 0..) |*size, i| size.* = 8.0 / @as(f64, 8 - i);
    break :sizes out;
};

fn px(sod: *const Sod, quarter: u2, x: f64, y: f64) Color {
    const flat: [2]f64 = switch (quarter) {
        0 => .{ x, y },
        1 => .{ y, -x },
        2 => .{ -x, -y },
        3 => .{ -y, x },
    };
    const column = flat[0] + middle;
    const row = flat[1] + top;
    if (column < 0 or row < 0) return .clear;
    if (column >= sod.shape[0].len or row >= sod.shape.len) return .clear;
    return sod.shape[@intFromFloat(row)][@intFromFloat(column)];
}

// on its back its grass is the lowest, else its longest root
fn lowest(sod: *const Sod, quarter: u2) f64 {
    if (quarter == 2) return top;
    var row = sod.shape.len;
    while (row > 0) : (row -= 1) {
        for (sod.shape[row - 1]) |color| if (color != .clear) return @floatFromInt(row - 1 - top);
    }
    return 0;
}

pub fn shadow(sod: *const Sod, pen: anytype) void {
    if (sod.lies or sod.up >= 40) return;
    var own = sod.*;
    own.at = .{ 0, 0 };
    own.up = 0;
    var shade: Shade = .{};
    own.draw(&shade);
    shade.lay(pen, sod.at);
}

test "sod: every slab falls clear of the man and is over at its time" {
    const t = std.testing;
    const man: [2]f64 = .{ 40, 60 };
    var longest: u32 = 0;
    for (0..400) |seed| for (0..8) |index| {
        var sod: Sod = .thrown(man, @intCast(index), 3, @intCast(seed));
        var steps: u32 = 0;
        while (!sod.over()) : (steps += 1) sod.step(man);
        longest = @max(longest, steps);
        try t.expect(@abs(sod.at[0] - man[0]) > 20);
    };
    try t.expectEqual(life, longest);
}
