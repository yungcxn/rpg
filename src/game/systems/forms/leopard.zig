//! the leopard on the world: a thump and dust where a bound lands and pushes, its eyes at night
const Game = @import("../../Game.zig");
const lighting = @import("../../world/lighting.zig");
const bound = @import("../../player/bound.zig");
const particles = @import("../fx/particles.zig");
const engine = @import("engine");

// the eyes' light: sand, small, at the head (cell row 19 of 48 is 28 px over the feet)
const eyes_up = 28;
const eyes_radius = 6;
const eyes_color = 0xffc76e;

pub fn step(game: *Game) void {
    const player = &game.player;
    if (player.form != .leopard or player.mode != .roll) return;
    const at = player.feet_middle();
    if (player.mode_ticks == bound.first_landing) {
        game.sounds.insert(.leo_thump);
        particles.kick_up_ground(game, at, particles.behind_roll(game), 0.9, 4);
    } else if (player.mode_ticks == bound.turn_tick) {
        game.sounds.insert(.leo_bound);
        particles.kick_up_ground(game, at, particles.behind_roll(game), 0.7, 3);
    }
}

pub fn light(game: *const Game, sprite: engine.layout.Sprite) ?engine.layout.Light {
    const player = &game.player;
    if (player.form != .leopard or player.mode == .morph) return null;
    return .{
        .x = sprite.x + engine.layout.tile_px / 2,
        .y = engine.cull.bottom(sprite) - 1,
        .radius = eyes_radius,
        .color = lighting.by_night(eyes_color, game.hour()),
        .height = eyes_up,
    };
}
