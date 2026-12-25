//! a body of the store as a sprite standing on its feet

const std = @import("std");
const base_sheet = @import("sheet.zig");
const layout = @import("engine:shader/layout.zig");

/// the ground point a figure's feet stand on
pub fn stand(placed: layout.Sprite) [2]f32 {
    const size: layout.Size = @bitCast(placed.size);
    return .{
        placed.x + @as(f32, @floatFromInt(@as(u32, size.w) * layout.tile_px)) / 2,
        placed.y + @as(f32, @floatFromInt(@as(u32, size.h) * layout.tile_px)),
    };
}

const Across = @FieldType(layout.Size, "feet_x");
const Up = @FieldType(layout.Size, "feet_up");

/// the store's `body` with its feet at `at`: one that lies further from them than the sprite can
/// say throws its shadow from the nearest point it can
pub fn standing(at: [2]f32, body: layout.BodyId, foot: [2]i8, flip: bool) layout.Sprite {
    const box = base_sheet.bodies.bodies[body];
    const feet_x: i16 = if (flip) -@as(i16, foot[0]) else foot[0];
    const half_w = @as(f32, @floatFromInt(@as(u32, box.w) * layout.tile_px)) / 2;
    const h: f32 = @floatFromInt(@as(u32, box.h) * layout.tile_px);
    var out = layout.body_sprite(
        at[0] - @as(f32, @floatFromInt(feet_x)) - half_w,
        at[1] + @as(f32, @floatFromInt(foot[1])) - h,
        body,
        box.w,
        box.h,
    );
    var cell: layout.Cell = @bitCast(out.cell);
    cell.flip = flip;
    out.cell = @bitCast(cell);
    var size: layout.Size = @bitCast(out.size);
    size.feet_x = std.math.lossyCast(Across, feet_x);
    size.feet_up = std.math.lossyCast(Up, foot[1]);
    out.size = @bitCast(size);
    return out;
}

/// `drawn` off the ground by `px`, its feet stay down there: they throw its shadow
pub fn aloft(drawn: layout.Sprite, px: u8) layout.Sprite {
    var out = drawn;
    var size: layout.Size = @bitCast(out.size);
    size.feet_up = std.math.lossyCast(Up, @as(i16, size.feet_up) - px);
    out.size = @bitCast(size);
    return out;
}
