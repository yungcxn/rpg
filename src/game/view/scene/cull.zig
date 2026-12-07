//! which sprites the view and its sun shadows reach, and the sort key of a sprite

const art = @import("../../art/art.zig");
const world_mod = @import("../../land/world.zig");

const tile_px = art.tile_px;

pub fn visible(s: art.Sprite, cam: [2]f32, view: [2]f32) bool {
    return overlaps(s, .{ cam[0], cam[1], cam[0] + view[0], cam[1] + view[1] });
}

pub fn casts_in(s: art.Sprite, cam: [2]f32, view: [2]f32) bool {
    const r = art.cast_reach;
    const right = cam[0] + view[0] + r[0];
    return overlaps(s, .{ cam[0] - r[0], cam[1] - r[1], right, cam[1] + view[1] + r[1] });
}

pub fn block_casts_in(b: art.Sprite, cam: [2]f32, view: [2]f32) bool {
    const k: art.Block = @bitCast(b.cell);
    const r = art.cast_reach;
    const right = b.x + @as(f32, @floatFromInt(k.w));
    const bottom = b.y + @as(f32, @floatFromInt(k.h));
    return right > cam[0] - r[0] and bottom > cam[1] - r[1] and
        b.x < cam[0] + view[0] + r[0] and b.y < cam[1] + view[1] + r[1];
}

pub fn overlaps(s: art.Sprite, r: [4]f32) bool {
    const size: art.Size = @bitCast(s.size);
    const right = s.x + @as(f32, @floatFromInt(@as(u32, size.w) * tile_px));
    return right > r[0] and world_mod.bottom(s) > r[1] and s.x < r[2] and s.y < r[3];
}

pub fn is_flat(s: art.Sprite) bool {
    return @as(art.Size, @bitCast(s.size)).flat;
}

pub fn feet(s: art.Sprite) f32 {
    const size: art.Size = @bitCast(s.size);
    return world_mod.bottom(s) - @as(f32, @floatFromInt(size.feet_up));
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
