//! what the wide systems act on in a tick: the run's shared pieces, the clock, the placed sound out

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const Player = @import("../Player.zig");
const Skilltree = @import("../Skilltree.zig");
const player_health = @import("../player/health.zig");
const PlayerInventory = @import("../player/Inventory.zig");
const PlayerSwing = @import("../player/Swing.zig");
const PlayerSteps = @import("../player/Steps.zig");
const PlayerCarry = @import("../player/Carry.zig");
const EntityMobs = @import("../entity/Mobs.zig");
const EntityProgress = @import("../entity/Progress.zig");
const EntityStatus = @import("../entity/Status.zig");
const EntityShots = @import("../entity/Shots.zig");
const EntityDummy = @import("../entity/Dummy.zig");
const fx_particle = @import("../fx/particle.zig");
const FxJuice = @import("../fx/Juice.zig");
const FxRing = @import("../fx/Ring.zig");
const FxNumbers = @import("../fx/Numbers.zig");
const FxCombo = @import("../fx/Combo.zig");
const WorldAmbienceHush = @import("../world/ambience/Hush.zig");
const audio_kit = @import("../audio/kit.zig");
const audio_sfx = @import("../audio/sfx.zig");
const WorldClouds = @import("../world/Clouds.zig");
const world_weather = @import("../world/weather.zig");
const world_grid = @import("../world/grid.zig");
const FightEdge = @import("../fight/Edge.zig");
const CardBinder = @import("../card/Binder.zig");
const input_control = @import("../input/control.zig");
const PlayerGrip = @import("../player/Grip.zig");
const CardWorn = @import("../card/Worn.zig");
const ItemUses = @import("../item/Uses.zig");
const recipe = @import("recipe");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const EngineRng = @import("engine:Rng.zig");
const engine_audio_panning = @import("engine:audio/panning.zig");
const Sounds = @import("engine:audio/Sounds.zig").Sounds(recipe.Id);

const Scene = @This();

const wander_salt = 0x500;
pub const hit_wander = 16;

player: *Player,
vitals: *player_health.Vitals,
inventory: *PlayerInventory,
skilltree: *const Skilltree,
cards: *CardBinder,
worn: *CardWorn,
mobs: *EntityMobs,
dummy: *EntityDummy,
statuses: *EntityStatus,
shots: *EntityShots,
progress: *EntityProgress,
solid: *world_grid.Tiles.Solid,
clouds: *WorldClouds,
carrying: *PlayerCarry,
grip: *?PlayerGrip,
uses: *ItemUses,
swing: *PlayerSwing,
edge: *FightEdge,
steps: *PlayerSteps,
parts: *fx_particle.Pool,
juice: *FxJuice,
ring: *FxRing,
numbers: *FxNumbers,
combo: *FxCombo,
hush: *WorldAmbienceHush,
sounds: *Sounds,
tick: u32,
hour: f32,
weather: world_weather.State,
// the directions held this tick (the glowy's throw aims by them)
held: input_control.Actions,
blade_was_out: bool,

pub fn kit(scene: Scene) *const audio_kit.Kit {
    return scene.player.shape().kit;
}

/// `sound` where it happens, `x` in subpixels
pub fn play_at(scene: Scene, sound: recipe.Id, x: i32) void {
    scene.play_pitched(sound, x, EngineAudioMixer.full, 0);
}

/// `sound` where it happens at `gain` and `pitch` (a moving thing's speed)
pub fn play_pitched(scene: Scene, sound: recipe.Id, x: i32, gain: u8, pitch: i8) void {
    scene.sounds.put(sound, gain, scene.pan_at(x), pitch);
}

/// the pan of a sound at `x` subpixels, heard from the player's feet
pub fn pan_at(scene: Scene, x: i32) i8 {
    return audio_sfx.pan_of(engine_fixed.float_of(x - scene.player.feet_middle()[0]));
}

pub fn put(scene: Scene, sound: recipe.Id, gain: u8, pan: i8, pitch: i8) void {
    scene.sounds.put(sound, gain, pan, pitch);
}

pub fn cue(scene: Scene, base: recipe.Id, kit_cue: audio_kit.Cue, pan: i8) void {
    scene.cue_off(base, kit_cue, pan, 0);
}

pub fn hit_cue(scene: Scene, base: recipe.Id, kit_cue: audio_kit.Cue, pan: i8) void {
    scene.cue_off(base, kit_cue, pan, scene.wander(hit_wander));
}

fn cue_off(scene: Scene, base: recipe.Id, kit_cue: audio_kit.Cue, pan: i8, off: i8) void {
    const summed = @as(i16, pan) + scene.body_pan(kit_cue.pan);
    const panned: i8 =
        @intCast(std.math.clamp(summed, -engine_audio_panning.side, engine_audio_panning.side));
    const pitch: i8 = @intCast(std.math.clamp(@as(i16, kit_cue.pitch) + off, -127, 127));
    if (kit_cue.gain > 0) scene.put(kit_cue.own orelse base, kit_cue.gain, panned, pitch);
    if (kit_cue.layer) |layer| scene.put(layer, EngineAudioMixer.full, panned, off);
}

pub fn body_pan(scene: Scene, pan: i8) i8 {
    return switch (scene.player.dir) {
        .up => pan,
        .down => -pan,
        .left, .right => 0,
    };
}

/// a pitch offset within `most` either way, new for each sound of the tick
pub fn wander(scene: Scene, comptime most: u8) i8 {
    const salt = wander_salt +% @as(u32, @intCast(scene.sounds.count()));
    const roll = EngineRng.hash(scene.tick, salt);
    return @intCast(@as(i16, @intCast(roll % (2 * most + 1))) - most);
}
