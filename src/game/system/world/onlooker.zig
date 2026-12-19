//! the princess by the player's form: near or not, her step back and startle with their sounds

const fixed = @import("engine:fixed.zig");
const Scene = @import("../Scene.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const layout = @import("engine:shader/layout.zig");
const Onlooker = @import("../../entity/Onlooker.zig");
const reaction = @import("../../ui/dialogue/reaction.zig");
const audio_sfx = @import("../../audio/sfx.zig");
const Player = @import("../../Player.zig");
const game_overworld = @import("../../overworld.zig");

// her foot coming home, a semitone under the one stepping back
const home_pitch = -15;

// her body tile, the middle of her lower half
fn middle() @Vector(2, f32) {
    const princess = game_overworld.built.princess;
    const tile = layout.tile_px;
    return .{ princess[0] + tile / 2, princess[1] + tile * 3 / 2 };
}

pub fn near(player: *const Player) bool {
    const offset = fixed.to_float(player.feet_middle()) - middle();
    // FIXME wpx: the princess spot in float px; fix: a subpixel spot from built, fixed.within,
    //   scene.pan_at for the pan
    return @reduce(.Add, offset * offset) < Onlooker.near_px * Onlooker.near_px;
}

// a gasp as she startles, her skirt's swish and a foot as she steps back, a foot once home
pub fn step(scene: Scene, princess: *Onlooker) void {
    const was = princess.*;
    const stance = reaction.stance(.princess, scene.player.form);
    princess.step(stance, scene.player.form, near(scene.player));
    const now = princess.*;
    const spot = middle();
    const pan = audio_sfx.pan_of(spot[0] - fixed.to_float(scene.player.feet_middle())[0]);
    if (now.flinch == Onlooker.flinch_ticks) {
        scene.put(.princess_gasp, Mixer.full, pan, 0);
    }

    const steps_back = was.back == 0 and now.back > 0;
    const back_home = was.back > 0 and now.back == 0;
    if (steps_back) {
        scene.put(.princess_swish, Mixer.full, pan, 0);
        scene.put(.princess_step, Mixer.full, pan, 0);
    }
    if (back_home) scene.put(.princess_step, Mixer.full, pan, home_pitch);
}
