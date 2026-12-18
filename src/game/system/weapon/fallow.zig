//! Fallow, the scythe: poison in its cuts, the hook's drag, the way back (kb/design/weapons.txt)

const EntityStatus = @import("../../entity/Status.zig");
const engine_fixed = @import("engine:fixed.zig");
const fight_combat = @import("../../fight/combat.zig");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const fx_particle = @import("../fx/particle.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");

// px the hook drags a struck mob toward the player
pub const hook = engine_fixed.sub(10);
// the whirl's later turns reap again, each a step higher as it winds up (Mixer.pitch_unit)
const turn_pitch = 16;
const turn_gain = EngineAudioMixer.full * 4 / 5;

/// a cut landed on mob i: its poison spurts out, the killing cut's too, and a poison stack up
/// to the level (one more on a weak mob, none on an immune one); the hook also drags it in
pub fn cut(_: *@This(), context: Context, blow: Blow) void {
    if (blow.taken == 0) return;
    const scene = context.scene;
    const i = blow.mob;
    const from = blow.from;
    const gain = scene.skilltree.blade_gain(.fallow);
    const most = EntityStatus.max_of(scene.mobs.kind[i], .poison, 1 + @as(u3, gain));
    if (most > 0) fx_particle.poison_spurts(scene.parts, scene.mobs, i, from, gain);
    if (!scene.mobs.alive(i)) return;
    if (scene.statuses.inflict(i, .poison, most, 1)) {
        scene.play_at(.poison_hiss, scene.mobs.middle_px(i)[0]);
    }
    if (scene.player.move == .light3) {
        scene.mobs.pull(i, engine_fixed.from_floats(scene.player.feet_middle()), hook);
    }
}

/// the spin whirls a turn more a level (set outside the spin, never mid whirl); each new turn
/// of the whirling spin reaps again; level 3: the heavy's own press carries on into the dash
/// back as its chain opens
pub fn step(_: *@This(), context: Context, _: ?[4]f32) void {
    const scene = context.scene;
    const player = scene.player;
    if (context.held != .fallow) return;
    const spinning = player.mode == .attack and player.move == .charged;
    if (!spinning) player.niche.whirl_levels = scene.skilltree.blade_gain(.fallow);
    if (player.mode != .attack) return;
    if (fight_combat.whirl_turn(player.spec(), player.mode_ticks)) |turn| {
        const pitch: i8 = @intCast(turn_pitch * turn);
        scene.play_pitched(.fallow_reap, player.feet_middle()[0], turn_gain, pitch);
    }
    if (scene.skilltree.blade_gain(.fallow) < 2) return;
    if (player.move != .heavy or player.mode_ticks != player.spec().chain_from) return;
    player.buffered = .heavy;
    player.buffer_age = 0;
}
