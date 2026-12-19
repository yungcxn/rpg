//! the view's height and narrowest width, and the point the camera follows

const engine_draw = @import("engine:draw.zig");

const engine_shader_layout = @import("engine:shader/layout.zig");
const Player = @import("../Player.zig");
const overworld = @import("../overworld.zig");
const View = @import("../View.zig");
const player_look = @import("../player/look.zig");

pub const min_view_w = engine_draw.base_view[0];
pub const view_h = 180;

pub fn focus(the_player: *const Player, look: View) [2]f32 {
    const figure = player_look.sprite_at(the_player, look.draw_t);
    return .{
        figure.x + engine_shader_layout.tile_px / 2,
        figure.y + engine_shader_layout.tile_px,
    };
}

/// following the player as drawn, on whole art px: the player drawn on whole art px then
/// stands still on the screen (a fraction would wobble it by up to 1 art px)
pub fn corner(the_player: *const Player, look: View, size: [2]f32) [2]f32 {
    const at: @Vector(2, f32) = focus(the_player, look);
    const whole: @Vector(2, i32) = @intFromFloat(@floor(at));
    const size_px: @Vector(2, f32) = size;
    const view: @Vector(2, i32) = @intFromFloat(size_px);
    const cam: @Vector(2, i32) = overworld.camera(whole, view);
    return @as(@Vector(2, f32), @floatFromInt(cam));
}
