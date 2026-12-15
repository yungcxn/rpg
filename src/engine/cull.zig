//! which sprites the view and its sun shadows reach, where a sprite stands and its y sort

const shaders_layout = @import("engine:shaders/layout.zig");

pub fn visible(sprite: shaders_layout.Sprite, cam: [2]f32, view: [2]f32) bool {
    return overlaps(sprite, .{ cam[0], cam[1], cam[0] + view[0], cam[1] + view[1] });
}

pub fn casts_in(sprite: shaders_layout.Sprite, cam: [2]f32, view: [2]f32) bool {
    const reach = shaders_layout.cast_reach;
    const right = cam[0] + view[0] + reach[0];
    const lowest = cam[1] + view[1] + reach[1];
    return overlaps(sprite, .{ cam[0] - reach[0], cam[1] - reach[1], right, lowest });
}

pub fn block_casts_in(block: shaders_layout.Sprite, cam: [2]f32, view: [2]f32) bool {
    const block_size: shaders_layout.Block = @bitCast(block.cell);
    const reach = shaders_layout.cast_reach;
    const right = block.x + @as(f32, @floatFromInt(block_size.w));
    const lowest = block.y + @as(f32, @floatFromInt(block_size.h));
    return right > cam[0] - reach[0] and lowest > cam[1] - reach[1] and
        block.x < cam[0] + view[0] + reach[0] and block.y < cam[1] + view[1] + reach[1];
}

pub fn overlaps(sprite: shaders_layout.Sprite, rect: [4]f32) bool {
    const size: shaders_layout.Size = @bitCast(sprite.size);
    const right = sprite.x + @as(f32, @floatFromInt(@as(u32, size.w) * shaders_layout.tile_px));
    return right > rect[0] and bottom(sprite) > rect[1] and
        sprite.x < rect[2] and sprite.y < rect[3];
}

pub fn is_flat(sprite: shaders_layout.Sprite) bool {
    return @as(shaders_layout.Size, @bitCast(sprite.size)).flat;
}

pub fn feet(sprite: shaders_layout.Sprite) f32 {
    const size: shaders_layout.Size = @bitCast(sprite.size);
    return bottom(sprite) - @as(f32, @floatFromInt(size.feet_up));
}

pub inline fn near(x: f32, y: f32, margin: f32, cam: [2]f32, view: [2]f32) bool {
    return near_below(x, y, margin, 0, cam, view);
}

pub inline fn near_below(
    x: f32,
    y: f32,
    margin: f32,
    below: f32,
    cam: [2]f32,
    view: [2]f32,
) bool {
    return x > cam[0] - margin and x < cam[0] + view[0] + margin and
        y > cam[1] - margin and y < cam[1] + view[1] + margin + below;
}

pub fn bottom(sprite: shaders_layout.Sprite) f32 {
    const size: shaders_layout.Size = @bitCast(sprite.size);
    return sprite.y + @as(f32, @floatFromInt(@as(u32, size.h) * shaders_layout.tile_px));
}

pub fn sort_by_bottom(sprites: []shaders_layout.Sprite) void {
    for (1..sprites.len) |i| {
        const held = sprites[i];
        var j = i;
        while (j > 0 and bottom(sprites[j - 1]) > bottom(held)) : (j -= 1) {
            sprites[j] = sprites[j - 1];
        }
        sprites[j] = held;
    }
}
