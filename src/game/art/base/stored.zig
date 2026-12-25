//! a body of the store as a sprite standing on its feet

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

/// the store's `body` with its feet at `at`
pub fn standing(at: [2]f32, body: u16, foot: [2]i8, flip: bool) layout.Sprite {
    const box = base_sheet.bodies.bodies[body];
    const feet_x: i5 = @intCast(if (flip) -foot[0] else foot[0]);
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
    size.feet_x = feet_x;
    size.feet_up = @intCast(foot[1]);
    out.size = @bitCast(size);
    return out;
}
