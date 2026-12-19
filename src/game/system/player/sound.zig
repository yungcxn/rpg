//! the player's own body sounds: footfalls, turns, growls, breath (audio/recipe/player.zig)

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const recipe = @import("recipe");
const fx_particle = @import("../fx/particle.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_class = @import("../../fight/class.zig");
const audio_kit = @import("../../audio/kit.zig");
const player_form_human = @import("../../player/form/human.zig");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const EngineRng = @import("engine:Rng.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const Scene = @import("../Scene.zig");
const player_look = @import("../../player/look.zig");
const player_health = @import("../../player/health.zig");
const test_util = @import("../test_util.zig");
const overworld = @import("../../overworld.zig");
const world_ground = @import("../../world/ground.zig");

const growl_salt = 0x600;
const step_pan = 6;
const foot_b_pitch = 6;
const turn_gain = 170;
const settle_gain = 140;
const pivot_gain = 90;
const charge_step_gain = 150;
const growl_every = 30;
const growl_rise = 10;
pub const growl_top = 40;
const growl_gain = 200;
const idle_growl_odds = 6;
const idle_growl_gain = 110;
const idle_growl_pitch = -20;
const pant_every = 18;
pub const step_wander = 5;
pub const step_quiet = 6;
pub const winded_ticks = 3 * engine_shader_layout.ticks_per_second;
pub const winded_after = 3 * engine_shader_layout.ticks_per_second;

// the ground a step sounds on: water first, then wet ground (boards stay dry), else the surface
fn ground_of(surface: world_ground.Surface, wet: bool, shallow: bool) audio_kit.Ground {
    if (shallow) return .shallow;
    if (wet and surface != .wood) return .wet;
    return switch (surface) {
        inline else => |tag| @field(audio_kit.Ground, @tagName(tag)),
    };
}

pub fn step_sound(scene: Scene, foot: u1, scale: u8) void {
    scene.steps.at = scene.tick;
    scene.steps.next = ~foot;
    const tile = overworld.tile_index(engine_fixed.to_float(scene.player.feet_middle()));
    const wet = scene.vitals.wetness > player_health.wet_ground;
    const ground = ground_of(
        overworld.baked.surface[tile],
        wet,
        overworld.baked.shallow[tile],
    );
    const cue = scene.kit().step.get(ground);
    const off: i16 = scene.wander(step_wander);
    const pan = scene.body_pan(if (foot == 0) -step_pan else step_pan);
    const pitch: i8 = @intCast(std.math.clamp(cue.pitch + off, -127, 127));
    const gain: u8 = @intCast(@as(u16, cue.gain) * scale / EngineAudioMixer.full);
    if (gain > 0) {
        const sound = cue.own orelse player_form_human.steps.get(ground)[foot];
        scene.put(sound, gain, pan, pitch);
    }
    const low = @as(i16, foot) * foot_b_pitch;
    if (cue.layer) |layer| scene.put(layer, scale, pan, @intCast(off - low));
}

/// `growl` over and over while the charge is held, rising: a form's, or the held cat's
pub fn charge_growl(scene: Scene, voice: ?recipe.Id) void {
    const player = scene.player;
    const growl = voice orelse return;
    if (player.mode != .attack or player.move != .charge) return;
    const held = player.mode_ticks - fight_class.spec(
        player.fighter(),
        player.charge_from,
    ).windup;
    if (held % growl_every != 0) return;
    const pitch: i8 = @intCast(@min(held / growl_every * growl_rise, growl_top));
    scene.put(growl, growl_gain, 0, pitch);
}

// a blade's held charge comes full: a small ring (the view glints its tip)
pub fn charge_ready(scene: Scene) void {
    if (scene.player.charge_full_for() == 0) scene.sounds.insert(.blade_ready);
}

pub fn breathe(scene: Scene, ran: u16) void {
    const voice = scene.kit();
    if (scene.player.mode != .idle) {
        scene.vitals.winded = 0;
        return;
    }
    if (voice.pants_after_run and ran >= winded_after) scene.vitals.winded = winded_ticks;
    if (scene.vitals.winded > 0) {
        scene.vitals.winded -= 1;
        if (scene.vitals.winded % pant_every == 0) scene.cue(.tired, voice.tired, 0);
        return;
    }
    const ticks = scene.player.mode_ticks;
    const per = scene.player.shape().idle_ticks;
    if (ticks == 0 or ticks % per != 0) return;
    const out = ticks / per % 2 == 1;
    const growls = !out and EngineRng.hash(scene.tick, growl_salt) % idle_growl_odds == 0;
    if (growls) if (voice.growl) |growl| {
        return scene.put(growl, idle_growl_gain, 0, idle_growl_pitch);
    };
    if (voice.breath[@intFromBool(out)]) |breath| {
        scene.put(breath, EngineAudioMixer.full, 0, 0);
    }
}

pub fn footfalls(scene: Scene, frame: u32, strode: bool, was_facing: EngineSheetStrip.Dir) void {
    const voice = scene.kit();
    const moving = scene.player.mode == .walk or scene.player.mode == .run;
    const now = player_look.frame(scene.player);
    const contacts = scene.player.shape().look.steps;
    // a striding move's frame 0 is its stance, the run's frames follow it (Reach's run)
    const striding = scene.player.mode == .attack and player_look.pose(scene.player).strides;
    const stride = if (striding) now -% 1 else now;
    const footfall = ((moving and strode) or striding) and now != frame and
        (stride == contacts[0] or stride == contacts[1]);
    const quiet = scene.tick -% scene.steps.at >= step_quiet;
    const pivots = !footfall and quiet and moving and strode and scene.player.dir != was_facing;
    if (pivots) {
        step_sound(scene, scene.steps.next, turn_gain);
        if (voice.pivot) |pivot| {
            const pan = scene.body_pan(0);
            scene.put(pivot, pivot_gain, pan, scene.wander(step_wander));
        }
    }
    const settles = !footfall and quiet and strode and !moving and scene.player.mode == .idle;
    if (settles) step_sound(scene, scene.steps.next, settle_gain);
    if (scene.player.charge_footfall()) |foot| {
        step_sound(scene, foot, charge_step_gain);
        const player = scene.player;
        const feet = engine_fixed.to_float(player.feet_middle());
        const at = fx_particle.dust_at(player.feet(), feet, player.dir, foot == 1);
        const back = engine_fixed.to_float(player.prev_pos - player.pos);
        fx_particle.kick_up_ground(
            scene.parts,
            scene.vitals.wetness,
            at,
            std.math.atan2(back[1], back[0]),
            0.4,
            1,
        );
    }
    if (footfall) {
        const second = stride == contacts[1];
        step_sound(scene, @intFromBool(second), EngineAudioMixer.full);
        const player = scene.player;
        const feet = engine_fixed.to_float(player.feet_middle());
        const foot = fx_particle.dust_at(player.feet(), feet, player.dir, second);
        const back = scene.player.dir.angle() + std.math.pi;
        const motes: usize = if (scene.player.mode == .walk) 1 else 2;
        fx_particle.kick_up_ground(scene.parts, scene.vitals.wetness, foot, back, 0.6, motes);
    }
}

test "step dust kicks from the side the foot is on, mirrored for walking down" {
    const feet = [4]i32{ 0, 0, 4, 4 };
    const middle = @Vector(2, f32){ 10, 2 };
    try std.testing.expectEqual(@as(f32, 8), fx_particle.dust_at(feet, middle, .up, false)[0]);
    try std.testing.expectEqual(@as(f32, 12), fx_particle.dust_at(feet, middle, .up, true)[0]);
    try std.testing.expectEqual(@as(f32, 12), fx_particle.dust_at(feet, middle, .down, false)[0]);
    try std.testing.expectEqual(@as(f32, 8), fx_particle.dust_at(feet, middle, .down, true)[0]);
}

test "a blade's charge rings once, on the tick it comes full; a scroll's hold never" {
    const Game = @import("../../Game.zig");
    const t = std.testing;
    var game = Game.init();
    var rang_at: ?u32 = null;
    for (0..fight_combat.charge_full + 20) |_| {
        game.step(test_util.press(.heavy));
        if (!game.sounds.contains(.blade_ready)) continue;
        try t.expectEqual(@as(?u32, null), rang_at);
        rang_at = game.player.mode_ticks;
    }
    try t.expectEqual(@as(?u32, fight_combat.charge_full), rang_at);

    var scroll = Game.init();
    scroll.player.weapon = .fire;
    for (0..fight_combat.charge_full + 20) |_| {
        scroll.step(test_util.press(.attack));
        try t.expect(!scroll.sounds.contains(.blade_ready));
    }
}

test "ground: water first, then wet ground (boards stay dry), else the surface" {
    try std.testing.expectEqual(audio_kit.Ground.shallow, ground_of(.path, true, true));
    try std.testing.expectEqual(audio_kit.Ground.wet, ground_of(.grass, true, false));
    try std.testing.expectEqual(audio_kit.Ground.wood, ground_of(.wood, true, false));
    try std.testing.expectEqual(audio_kit.Ground.sand, ground_of(.sand, false, false));
}
