//! the princess, the onlooker, as drawn: facing the player or away

const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const Sorted = @import("../Sorted.zig");
const art_hud = @import("../../art/hud.zig");
const art_onlooker = @import("../../art/onlooker.zig");
const engine = @import("engine");
const interact = @import("../../systems/world/interact.zig");
const player_look = @import("../../player/look.zig");

const bubble_dy = 4;

pub fn add_princess(sorted: *Sorted, game: *const Game) void {
    const spot = overworld.baked.princess;
    const looker = game.princess;
    const player_at = player_look.sprite(&game.player);
    const toward = [2]f32{ player_at.x - spot[0], player_at.y - spot[1] };
    const to_player = engine.Strip.facing(toward);
    const len = @max(engine.vecmath.len(toward), 1);
    const back: f32 = @floatFromInt(looker.back);
    const startle = looker.startle_px();
    const x = spot[0] - toward[0] / len * back + startle[0];
    const y = spot[1] - toward[1] / len * back + startle[1];
    const faces = if (looker.turned(.princess)) to_player.opposite() else to_player;
    sorted.add(engine.cell.sprite(x, y, art_onlooker.princess.get(faces), 1, 2));

    if (game.talk == null and interact.can_talk(&game.player)) {
        sorted.add(engine.cell.sprite(x, y + bubble_dy, art_hud.talk_bubble, 1, 1));
    }
}
