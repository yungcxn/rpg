//! the map of the whole land, black around it, and the dot where he stands

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const card_row = @import("../../art/menu/card_row.zig");
const map_page = @import("../../art/menu/map_page.zig");
const menu_card = @import("../../art/menu/card.zig");

pub const max_sprites = 4;
const blink_ticks = 16;

/// `ticks` since it opened, `feet` in the land's subpixels
pub fn draw(
    out: *[max_sprites]layout.Sprite,
    ticks: u8,
    feet: @Vector(2, i32),
    view: [2]f32,
) usize {
    const x = @floor((view[0] - map_page.size[0]) / 2);
    const y = @floor((view[1] - map_page.size[1]) / 2);
    out[0] = menu_card.part(0, 0, map_page.black);
    out[1] = menu_card.part(0, view[1] - map_page.black.h * layout.tile_px, map_page.black);
    out[2] = menu_card.part(x, y, map_page.land);
    if (ticks / blink_ticks % 2 != 0) return 3;
    const at = px_of(feet);
    const half = map_page.dot_px / 2;
    out[3] = menu_card.part(x + at[0] - half, y + at[1] - half, map_page.dot);
    return max_sprites;
}

// the px of the picture that holds his tile
fn px_of(feet: @Vector(2, i32)) @Vector(2, f32) {
    const side: @Vector(2, i32) = @splat(map_page.tiles_a_px * layout.tile_px);
    return @floatFromInt(@divFloor(fixed.px(feet), side));
}

test "the black fills every view, the dot lies on the px of his tile and blinks" {
    const t = std.testing;
    const feet = fixed.from_px(.{ 540 * layout.tile_px + 7, 105 * layout.tile_px + 9 });
    var out: [max_sprites]layout.Sprite = undefined;
    const widest = [2]f32{ layout.max_view[0], layout.max_view[1] };
    for ([_][2]f32{ .{ 320, 160 }, .{ 320, 180 }, widest }) |view| {
        try t.expectEqual(max_sprites, draw(&out, 0, feet, view));
        const high = map_page.black.h * layout.tile_px;
        try t.expect(@as(u16, map_page.black.w) * layout.tile_px >= view[0]);
        try t.expect(out[0].y <= 0 and out[1].y <= high and out[1].y + high == view[1]);
        try t.expectEqual(540 / map_page.tiles_a_px, out[3].x + map_page.dot_px / 2 - out[2].x);
        try t.expectEqual(105 / map_page.tiles_a_px, out[3].y + map_page.dot_px / 2 - out[2].y);
    }
    try t.expectEqual(max_sprites - 1, draw(&out, blink_ticks, feet, .{ 320, 180 }));
}

test "the bake lays the picture, the black and the dot where the game looks for them" {
    const t = std.testing;
    for ([_]card_row.Place{ map_page.land, map_page.black, map_page.dot }) |place| {
        try t.expect(menu_card.area_filled(place));
    }
}
