//! which sprites the view and its sun shadows reach, where a sprite stands and its y sort

const frame = @import("frame.zig");

const tile_px = frame.tile_px;

pub fn visible(s: frame.Sprite, cam: [2]f32, view: [2]f32) bool {
    return overlaps(s, .{ cam[0], cam[1], cam[0] + view[0], cam[1] + view[1] });
}

pub fn casts_in(s: frame.Sprite, cam: [2]f32, view: [2]f32) bool {
    const r = frame.cast_reach;
    const right = cam[0] + view[0] + r[0];
    return overlaps(s, .{ cam[0] - r[0], cam[1] - r[1], right, cam[1] + view[1] + r[1] });
}

pub fn block_casts_in(b: frame.Sprite, cam: [2]f32, view: [2]f32) bool {
    const k: frame.Block = @bitCast(b.cell);
    const r = frame.cast_reach;
    const right = b.x + @as(f32, @floatFromInt(k.w));
    const lowest = b.y + @as(f32, @floatFromInt(k.h));
    return right > cam[0] - r[0] and lowest > cam[1] - r[1] and
        b.x < cam[0] + view[0] + r[0] and b.y < cam[1] + view[1] + r[1];
}

pub fn overlaps(s: frame.Sprite, r: [4]f32) bool {
    const size: frame.Size = @bitCast(s.size);
    const right = s.x + @as(f32, @floatFromInt(@as(u32, size.w) * tile_px));
    return right > r[0] and bottom(s) > r[1] and s.x < r[2] and s.y < r[3];
}

pub fn is_flat(s: frame.Sprite) bool {
    return @as(frame.Size, @bitCast(s.size)).flat;
}

pub fn feet(s: frame.Sprite) f32 {
    const size: frame.Size = @bitCast(s.size);
    return bottom(s) - @as(f32, @floatFromInt(size.feet_up));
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

pub fn bottom(s: frame.Sprite) f32 {
    const size: frame.Size = @bitCast(s.size);
    return s.y + @as(f32, @floatFromInt(@as(u32, size.h) * tile_px));
}

pub fn sort_by_bottom(a: []frame.Sprite) void {
    for (1..a.len) |i| {
        const v = a[i];
        var j = i;
        while (j > 0 and bottom(a[j - 1]) > bottom(v)) : (j -= 1) a[j] = a[j - 1];
        a[j] = v;
    }
}
