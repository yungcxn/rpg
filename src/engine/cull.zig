//! which sprites the view and its sun shadows reach, where a sprite stands and its y sort

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const sun = @import("engine:shader/sun.zig");

// in the art image: the view from the camera's whole px on, one px wider and taller
pub fn visible(sprite: layout.Sprite, cam: [2]f32, view: [2]f32) bool {
    const at = layout.art_origin(cam);
    return overlaps(sprite, .{ at[0], at[1], at[0] + view[0] + 1, at[1] + view[1] + 1 });
}

// a flat sprite's shadow is flat_cast as long as a standing one's of its height
pub const flat_reach = [2]f32{
    layout.cast_reach[0] * sun.flat_cast,
    layout.cast_reach[1] * sun.flat_cast,
};

/// a standing sprite or its shadow may reach the view
pub fn casts_in(sprite: layout.Sprite, cam: [2]f32, view: [2]f32) bool {
    return reaches(sprite, cam, view, layout.cast_reach);
}

pub fn flat_casts_in(sprite: layout.Sprite, cam: [2]f32, view: [2]f32) bool {
    return reaches(sprite, cam, view, flat_reach);
}

fn reaches(sprite: layout.Sprite, cam: [2]f32, view: [2]f32, reach: [2]f32) bool {
    const right = cam[0] + view[0] + reach[0];
    const lowest = cam[1] + view[1] + reach[1];
    return overlaps(sprite, .{ cam[0] - reach[0], cam[1] - reach[1], right, lowest });
}

/// the run of `sorted` (by bottom, none taller than `tallest` px) that casts_in may pass
pub fn band(
    sorted: []const layout.Sprite,
    cam: [2]f32,
    view: [2]f32,
    reach: [2]f32,
    tallest: f32,
) []const layout.Sprite {
    const Sprite = layout.Sprite;
    const first = std.sort.partitionPoint(Sprite, sorted, cam[1] - reach[1], at_or_above);
    const lowest = cam[1] + view[1] + reach[1] + tallest;
    const after = sorted[first..];
    return after[0..std.sort.partitionPoint(Sprite, after, lowest, above)];
}

/// where in `points` (by y) those with a y from `top` to `last` start and end: a px more each
/// side, so a caller's own test decides the edges
pub fn rows(points: []const [2]f32, top: f32, last: f32) [2]usize {
    const from = std.sort.partitionPoint([2]f32, points, top - 1, point_above);
    return .{ from, from + std.sort.partitionPoint([2]f32, points[from..], last + 1, point_above) };
}

fn point_above(y: f32, point: [2]f32) bool {
    return point[1] < y;
}

fn at_or_above(y: f32, sprite: layout.Sprite) bool {
    return bottom(sprite) <= y;
}

fn above(y: f32, sprite: layout.Sprite) bool {
    return bottom(sprite) < y;
}

pub fn block_casts_in(block: layout.Sprite, cam: [2]f32, view: [2]f32) bool {
    const block_size: layout.Block = @bitCast(block.cell);
    const reach = layout.cast_reach;
    const right = block.x + @as(f32, @floatFromInt(block_size.w));
    const lowest = block.y + @as(f32, @floatFromInt(block_size.h));
    return right > cam[0] - reach[0] and lowest > cam[1] - reach[1] and
        block.x < cam[0] + view[0] + reach[0] and block.y < cam[1] + view[1] + reach[1];
}

pub fn overlaps(sprite: layout.Sprite, rect: [4]f32) bool {
    const size: layout.Size = @bitCast(sprite.size);
    const right = sprite.x + @as(f32, @floatFromInt(@as(u32, size.w) * layout.tile_px));
    return right > rect[0] and bottom(sprite) > rect[1] and
        sprite.x < rect[2] and sprite.y < rect[3];
}

pub fn is_flat(sprite: layout.Sprite) bool {
    return @as(layout.Size, @bitCast(sprite.size)).flat;
}

pub fn feet(sprite: layout.Sprite) f32 {
    const size: layout.Size = @bitCast(sprite.size);
    return bottom(sprite) - @as(f32, @floatFromInt(size.feet_up));
}

pub inline fn near(x: f32, y: f32, margin: f32, cam: [2]f32, view: [2]f32) bool {
    return x > cam[0] - margin and x < cam[0] + view[0] + margin and
        y > cam[1] - margin and y < cam[1] + view[1] + margin;
}

pub fn bottom(sprite: layout.Sprite) f32 {
    const size: layout.Size = @bitCast(sprite.size);
    return sprite.y + @as(f32, @floatFromInt(@as(u32, size.h) * layout.tile_px));
}

pub fn sort_by_bottom(sprites: []layout.Sprite) void {
    std.sort.block(layout.Sprite, sprites, {}, stands_higher);
}

fn stands_higher(_: void, a: layout.Sprite, b: layout.Sprite) bool {
    return bottom(a) < bottom(b);
}

test "visible: a sprite in the art image's margin column counts, one past it does not" {
    const view = [2]f32{ 320, 180 };
    const cam = [2]f32{ 100.5, 40 };
    const size: u32 = @bitCast(layout.Size{});
    const margin: layout.Sprite = .{ .x = 420.7, .y = 50, .cell = 0, .size = size };
    try std.testing.expect(visible(margin, cam, view));
    var past = margin;
    past.x = 421;
    try std.testing.expect(!visible(past, cam, view));
}

test "band holds every sprite casts_in passes and walks no further than the tallest" {
    var sprites: [400]layout.Sprite = undefined;
    for (&sprites, 0..) |*sprite, i| {
        const size: layout.Size = .{ .w = 1, .h = @intCast(1 + i % 5) };
        const y: f32 = @floatFromInt(i * 7 % 2000);
        sprite.* = .{ .x = @floatFromInt(i * 13 % 900), .y = y, .cell = 0, .size = @bitCast(size) };
    }
    sort_by_bottom(&sprites);
    const tallest = 5 * layout.tile_px;
    for ([_][2]f32{ .{ 0, -500 }, .{ 100, 0 }, .{ 300, 700 }, .{ 0, 1900 }, .{ 0, 3000 } }) |cam| {
        const view = [2]f32{ 427, 240 };
        const kept = band(&sprites, cam, view, layout.cast_reach, tallest);
        const start = kept.ptr - @as([*]const layout.Sprite, &sprites);
        for (sprites, 0..) |sprite, i| {
            const inside = i >= start and i < start + kept.len;
            if (casts_in(sprite, cam, view)) try std.testing.expect(inside);
        }
        try std.testing.expect(kept.len < sprites.len / 2);
    }
}
