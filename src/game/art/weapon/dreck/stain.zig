//! filth flat on the ground: its lobes melt into one skin, its rim alone has thickness

// ported from agent/workfiles/art/weapons/dreck.py stain
const std = @import("std");
const Color = @import("palette").Color;
const grain = @import("../../base/grain.zig");
const Filth = @import("Filth.zig");
const Splash = @import("Splash.zig");

// a circle on the ground is this high for the camera
const flat = 0.42;
pub const columns = 192;
const rows = 48;
const lanes = 16;

/// `pen` puts its px on the world and shades the ground under them
pub fn draw(pen: anytype, stain: *const Splash.Stain) void {
    var skin: [rows]u192 = undefined;
    const corner = [2]f32{
        @round(stain.at[0]) - columns / 2,
        @round(stain.at[1]) - rows / 2,
    };
    const box = box_of(stain, corner);
    if (!melts(&skin, stain, corner, box)) return;
    const dry = stain.dry();
    if (dry > 0) crumbles(&skin, stain, corner, box, dry);
    const own = &Filth.matter[stain.level];
    const rot = stain.level == 2;
    const patch: Color = if (rot) .navy else .rust;
    const edge: Color = if (rot) .wine else .rust;
    for (box.from[1]..box.to[1]) |row| {
        const here = skin[row];
        const y = corner[1] + @as(f64, @floatFromInt(row));
        var left = here;
        while (left != 0) : (left &= left - 1) {
            const column = @ctz(left);
            const bit = @as(u192, 1) << @intCast(column);
            const x = corner[0] + @as(f64, @floatFromInt(column));
            const rim = skin[row + 1] & bit == 0;
            const top = skin[row - 1] & bit == 0;
            const wet = grain.soft(x * 0.5, y * 1.6, @as(i64, stain.seed) + 1) <= 0.7;
            const lit = dry == 0 and grain.soft(x, 3, stain.seed) > 0.72;
            var color: Color = if (wet) own.body else patch;
            if (top) color = if (rot) own.dark else .wine;
            if (rim) color = if (lit) own.glint else edge;
            pen.put(x, y, color);
        }
        var under = here & ~skin[row + 1];
        while (under != 0) : (under &= under - 1) {
            pen.shade(corner[0] + @as(f64, @floatFromInt(@ctz(under))), y + 1);
        }
    }
}

// where the sum of its lobes is over one: a bit a px, the rows of its box and one to either side
// alone are written; false: nothing yet
fn melts(skin: *[rows]u192, stain: *const Splash.Stain, corner: [2]f32, box: Box) bool {
    const come = stain.come();
    const least = 1 + stain.dry() * 0.14;
    skin[box.from[1] - 1] = 0;
    skin[box.to[1]] = 0;
    var any = false;
    const steps = std.simd.iota(f32, lanes);
    for (box.from[1]..box.to[1]) |row| {
        const y = corner[1] + @as(f32, @floatFromInt(row)) - stain.at[1];
        var line: u192 = 0;
        var at: usize = box.from[0] / lanes * lanes;
        while (at < box.to[0]) : (at += lanes) {
            const first = corner[0] - stain.at[0] + @as(f32, @floatFromInt(at));
            const x = steps + @as(@Vector(lanes, f32), @splat(first));
            var sum: @Vector(lanes, f32) = @splat(0);
            for (stain.lobes[0..stain.n]) |lobe| {
                if (lobe.comes > come) continue;
                const down = (y - lobe.at[1]) / flat;
                const across = x - @as(@Vector(lanes, f32), @splat(lobe.at[0]));
                const off = across * across + @as(@Vector(lanes, f32), @splat(down * down));
                const near = @abs(across) < @as(@Vector(lanes, f32), @splat(lobe.radius * 3));
                const pull = @as(@Vector(lanes, f32), @splat(lobe.radius * lobe.radius)) /
                    @max(off, @as(@Vector(lanes, f32), @splat(0.3)));
                sum += @select(f32, near, pull, @as(@Vector(lanes, f32), @splat(0)));
            }
            const bits: u16 = @bitCast(sum > @as(@Vector(lanes, f32), @splat(least)));
            line |= @as(u192, bits) << @intCast(at);
        }
        skin[row] = line;
        any = any or line != 0;
    }
    return any;
}

const Box = struct { from: [2]usize, to: [2]usize };

// the columns and rows its lobes can reach
fn box_of(stain: *const Splash.Stain, corner: [2]f32) Box {
    var low: [2]f32 = @splat(std.math.inf(f32));
    var high: [2]f32 = @splat(-std.math.inf(f32));
    for (stain.lobes[0..stain.n]) |lobe| {
        for ([2]f32{ 1.6, 1 }, 0..) |wide, axis| {
            const middle = stain.at[axis] + lobe.at[axis] - corner[axis];
            low[axis] = @min(low[axis], middle - lobe.radius * wide);
            high[axis] = @max(high[axis], middle + lobe.radius * wide);
        }
    }
    var box: Box = undefined;
    for ([2]f32{ columns, rows - 1 }, [2]f32{ 0, 1 }, 0..) |last, first, axis| {
        box.from[axis] = @intFromFloat(std.math.clamp(@floor(low[axis]), first, last));
        box.to[axis] = @intFromFloat(std.math.clamp(@ceil(high[axis]) + 1, first, last));
    }
    return box;
}

fn crumbles(
    skin: *[rows]u192,
    stain: *const Splash.Stain,
    corner: [2]f32,
    box: Box,
    dry: f64,
) void {
    for (skin[box.from[1]..box.to[1]], box.from[1]..) |*line, row| {
        var left = line.*;
        while (left != 0) : (left &= left - 1) {
            const column = @ctz(left);
            const x = corner[0] + @as(f64, @floatFromInt(column));
            const y = corner[1] + @as(f64, @floatFromInt(row));
            if (grain.soft(x, y, @as(i64, stain.seed) + 3) > dry * 0.13) continue;
            line.* &= ~(@as(u192, 1) << @intCast(column));
        }
    }
}

test "stain: a flat skin, shaded under its rim, gone as it dries" {
    const t = std.testing;
    const Tally = struct {
        n: usize = 0,
        shades: usize = 0,
        low: f64 = 0,
        high: f64 = 1e9,
        pub fn put(tally: *@This(), _: f64, y: f64, _: Color) void {
            tally.n += 1;
            tally.low = @max(tally.low, y);
            tally.high = @min(tally.high, y);
        }
        pub fn shade(tally: *@This(), _: f64, _: f64) void {
            tally.shades += 1;
        }
    };
    var splash: Splash = .{};
    splash.blot(.{ 100, 100 }, 7, 2, .right, 40);
    const stain = &splash.stains.items[0];
    var fresh: Tally = .{};
    draw(&fresh, stain);
    try t.expect(fresh.n > 40 and fresh.shades > 5);
    try t.expect(fresh.low - fresh.high < 14);
    stain.age = stain.life - 1;
    var dry: Tally = .{};
    draw(&dry, stain);
    try t.expect(dry.n < fresh.n / 2);
}
