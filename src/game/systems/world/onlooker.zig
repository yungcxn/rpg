//! the princess by the player's form: near or not, her step back and startle with their sounds

const Game = @import("../../Game.zig");
const engine = @import("engine");
const Onlooker = @import("../../entities/Onlooker.zig");
const sfx = @import("../../audio/sfx.zig");
const game_sound = @import("../audio/sound.zig");
const overworld = @import("../../world/overworld.zig");

// her foot coming home, a semitone under the one stepping back
const home_pitch = -15;

// her body tile, the middle of her lower half
fn middle() @Vector(2, f32) {
    const princess = overworld.baked.princess;
    const tile = engine.layout.tile_px;
    return .{ princess[0] + tile / 2, princess[1] + tile * 3 / 2 };
}

pub fn near(game: *const Game) bool {
    const offset = game.player.feet_middle() - middle();
    return @reduce(.Add, offset * offset) < Onlooker.near_px * Onlooker.near_px;
}

// a gasp as she startles, her skirt's swish and a foot as she steps back, a foot once home
pub fn step(game: *Game) void {
    const was = game.princess;
    game.princess.step(.princess, game.player.form, near(game));
    const now = game.princess;
    const spot = middle();
    const pan = sfx.pan_of(spot[0] - game.player.feet_middle()[0]);
    if (now.flinch == Onlooker.flinch_ticks) {
        game_sound.put(game, .princess_gasp, engine.Mixer.full, pan, 0);
    }

    const steps_back = was.back == 0 and now.back > 0;
    const back_home = was.back > 0 and now.back == 0;
    if (steps_back) {
        game_sound.put(game, .princess_swish, engine.Mixer.full, pan, 0);
        game_sound.put(game, .princess_step, engine.Mixer.full, pan, 0);
    }
    if (back_home) game_sound.put(game, .princess_step, engine.Mixer.full, pan, home_pitch);
}
