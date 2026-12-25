//! the view's height and narrowest width, and the point the camera follows

const std = @import("std");
const draw = @import("engine:draw.zig");
const fixed = @import("engine:fixed.zig");

const layout = @import("engine:shader/layout.zig");
const Player = @import("../Player.zig");
const game_overworld = @import("../overworld.zig");
const GameView = @import("../View.zig");
const player_look = @import("../player/look.zig");

pub const min_view_w = draw.base_view[0];
pub const view_h = 180;

pub fn focus(the_player: *const Player, look: GameView) [2]f32 {
    var figure = player_look.sprite_at(the_player, look.draw_t);
    // it follows his feet, not what an arm swings him round
    figure.x -= the_player.arms.aside[0];
    figure.y -= the_player.arms.aside[1];
    return .{
        figure.x + layout.tile_px / 2,
        figure.y + layout.tile_px,
    };
}

/// following the player as drawn on whole art px, its lag behind: the player then stands still
/// on the screen while the lag holds (a fraction of its own would wobble it by up to 1 art px);
/// a fraction of the lag shifts the finished image, never past the map's edge; the lag steps
/// with the world's clock, so it blends at world_t: a rewind's trace holds it still
pub fn corner(the_player: *const Player, look: GameView, size: [2]f32) [2]f32 {
    const at: @Vector(2, f32) = focus(the_player, look);
    const target = @floor(at) - the_player.camera_lag.drawn(look.world_t);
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

test "a rewind's trace blends the player but holds the camera's lag still" {
    var player: Player = .init(fixed.from_px(game_overworld.built.spawn));
    player.camera_lag = .{ .was = .{ 0, 0 }, .sub = fixed.from_px(.{ 6, 0 }) };
    var look: GameView = .{};
    const size = [2]f32{ min_view_w, view_h };
    look.blend(0.2, true, true);
    const early = corner(&player, look, size);
    look.blend(0.8, true, true);
    try std.testing.expectEqual(early, corner(&player, look, size));
}
