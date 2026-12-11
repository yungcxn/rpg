//! the princess as drawn: facing the player or away

const vecmath = @import("engine").vecmath;
const art = @import("../../art/art.zig");
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const Sorted = @import("../Sorted.zig");

const bubble_dy = 4;

pub fn add_princess(sorted: *Sorted, game: *const Game) void {
    const spot = game.overworld.princess;
    const looker = game.princess;
    const player_at = game.player.sprite();
    const toward = [2]f32{ player_at.x - spot[0], player_at.y - spot[1] };
    const to_player = art.facing(toward);
    const len = @max(vecmath.len(toward), 1);
    const back: f32 = @floatFromInt(looker.back);
    const startle = looker.startle_px();
    const x = spot[0] - toward[0] / len * back + startle[0];
    const y = spot[1] - toward[1] / len * back + startle[1];
    const faces = if (looker.turned(.princess)) to_player.opposite() else to_player;
    sorted.add(art.sprite(x, y, art.princess.get(faces), 1, 2));

    if (game.talk == null and Game.Interact.can_talk(game)) {
        sorted.add(art.sprite(x, y + bubble_dy, art.talk_bubble, 1, 1));
    }
}
