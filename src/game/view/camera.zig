//! the view's height and narrowest width, and the point the camera follows

const engine = @import("engine");
const Player = @import("../Player.zig");
const View = @import("../View.zig");
const player_look = @import("../player/look.zig");

pub const min_view_w = engine.frame.base_view[0];
pub const view_h = 180;

pub fn focus(the_player: *const Player, look: View) [2]f32 {
    const figure = player_look.sprite_at(the_player, look.draw_t);
    return .{ figure.x + engine.layout.tile_px / 2, figure.y + engine.layout.tile_px };
}
