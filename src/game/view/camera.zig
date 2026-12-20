//! the view's height and narrowest width, and the point the camera follows

const draw = @import("engine:draw.zig");

const layout = @import("engine:shader/layout.zig");
const Player = @import("../Player.zig");
const game_overworld = @import("../overworld.zig");
const GameView = @import("../View.zig");
const player_look = @import("../player/look.zig");

pub const min_view_w = draw.base_view[0];
pub const view_h = 180;

pub fn focus(the_player: *const Player, look: GameView) [2]f32 {
    const figure = player_look.sprite_at(the_player, look.draw_t);
    return .{
        figure.x + layout.tile_px / 2,
        figure.y + layout.tile_px,
    };
}

/// following the player as drawn on whole art px, its lag behind: the player then stands still
/// on the screen while the lag holds (a fraction of its own would wobble it by up to 1 art px);
/// a fraction of the lag shifts the finished image, never past the map's edge
pub fn corner(the_player: *const Player, look: GameView, size: [2]f32) [2]f32 {
    const at: @Vector(2, f32) = focus(the_player, look);
    const target = @floor(at) - the_player.camera_lag.drawn(look.draw_t);
    const whole: @Vector(2, i32) = @intFromFloat(@floor(target));
    const size_px: @Vector(2, f32) = size;
    const view: @Vector(2, i32) = @intFromFloat(size_px);
    const one_px: @Vector(2, i32) = @splat(1);
    const cam: @Vector(2, i32) = game_overworld.camera(whole, view);
    const next: @Vector(2, i32) = game_overworld.camera(whole + one_px, view);
    const free = next - cam == one_px;
    const fraction = @select(f32, free, target - @floor(target), @as(@Vector(2, f32), @splat(0)));
    return @as(@Vector(2, f32), @floatFromInt(cam)) + fraction;
}
