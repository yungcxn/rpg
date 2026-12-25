//! where the sakura wood's petals lie in drifts: deep at the giants' feet, loose heaps between

const std = @import("std");
const shader_hash = @import("engine:shader/hash.zig");
const ease = @import("engine:ease.zig");
const Source = @import("Source.zig");
const world_grid = @import("../world/grid.zig");
const land_pack = @import("../art/land/pack.zig");

// tiles round a tile a giant's drift reaches it from
const reach = 9;
// a drift reaches further along the root than before it
const across_share = 0.72;
// tiles from the root's line, by the noise's 0 .. 1
const deep_from = [2]f32{ 0.4, 2.8 };
const heap_from = [2]f32{ 1.2, 5.6 };
// between the giants the noise's highest places hold a heap
const loose_over = 0.62;
// clear of every root, where light comes down
const glade_over = 0.66;
const glade_from = 3.6;

pub fn at(source: *const Source, x: usize, y: usize) land_pack.grounds.Ground {
    const lies = noise(x, y);
    const root = from_root(source, x, y);
    if (root < ease.lerp(deep_from[0], deep_from[1], lies)) return .heaps_deep;
    if (root < ease.lerp(heap_from[0], heap_from[1], lies) or lies > loose_over) return .heaps;
    return if (root > glade_from and light(x, y) > glade_over) .lawn else .grass;
}

// tiles to the nearest giant's root line, the one its feet stand on
fn from_root(source: *const Source, x: usize, y: usize) f32 {
    var nearest: f32 = reach;
    for (y -| reach..@min(y + 4, world_grid.h - 1)) |row| {
        for (x -| reach..@min(x + reach, world_grid.w)) |column| {
            if (source.kind[row][column] != .trunk) continue;
            if (source.kind[row + 1][column] == .trunk) continue;
            const off = [2]f32{ away(x, column) * across_share, away(y, row + 1) };
            nearest = @min(nearest, @sqrt(off[0] * off[0] + off[1] * off[1]));
        }
    }
    return nearest;
}

fn away(a: usize, b: usize) f32 {
    return @abs(@as(f32, @floatFromInt(a)) - @as(f32, @floatFromInt(b)));
}

// 0 .. 1: wide swells, and smaller ones on them so no border runs straight
fn noise(x: usize, y: usize) f32 {
    return 0.68 * swell(x, y, .{ 9, 7 }) + 0.32 * swell(x + 500, y, .{ 3, 3 });
}

fn light(x: usize, y: usize) f32 {
    return 0.82 * swell(x + 900, y, .{ 11, 7 }) + 0.18 * swell(x + 700, y, .{ 3, 2 });
}

// a knot every so many tiles
fn swell(x: usize, y: usize, of: [2]usize) f32 {
    const along = ease.smoothstep(share(x % of[0], of[0]));
    const down = ease.smoothstep(share(y % of[1], of[1]));
    const left: u32 = @intCast(x / of[0]);
    const top: u32 = @intCast(y / of[1]);
    const upper = ease.lerp(knot(left, top), knot(left + 1, top), along);
    const lower = ease.lerp(knot(left, top + 1), knot(left + 1, top + 1), along);
    return ease.lerp(upper, lower, down);
}

fn share(part: usize, whole: usize) f32 {
    return @as(f32, @floatFromInt(part)) / @as(f32, @floatFromInt(whole));
}

fn knot(x: u32, y: u32) f32 {
    return @as(f32, @floatFromInt(shader_hash.scramble(x ^ y << 12 ^ 0x5A0000) & 0xff)) / 255;
}

test "deep before a root, none far off but where the noise is high" {
    const t = std.testing;
    const source = try t.allocator.create(Source);
    defer t.allocator.destroy(source);
    source.* = .{ .kind = @splat(@splat(.petals)), .high = @splat(@splat(0)) };
    for (20..25) |x| source.kind[20][x] = .trunk;
    try t.expectEqual(.heaps_deep, at(source, 22, 21));
    var bare: usize = 0;
    for (40..80) |y| for (40..80) |x| {
        bare += @intFromBool(at(source, x, y) == .grass);
    };
    try t.expect(bare > 800 and bare < 1500);
}
