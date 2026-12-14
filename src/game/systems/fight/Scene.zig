//! what the wide systems (weapons, scrolls, fight) act on in one tick: the run's shared pieces,
// the clock read once, and the sound out placed from the player; Game.zig builds it each tick

const std = @import("std");
const Player = @import("../../Player.zig");
const Skilltree = @import("../../Skilltree.zig");
const player_health = @import("../../player/health.zig");
const PlayerInventory = @import("../../player/Inventory.zig");
const EntitiesMobs = @import("../../entities/Mobs.zig");
const EntitiesProgress = @import("../../entities/Progress.zig");
const EntitiesStatus = @import("../../entities/Status.zig");
const EntitiesShots = @import("../../entities/Shots.zig");
const EntitiesDummy = @import("../../entities/Dummy.zig");
const fx_particles = @import("../../fx/particles.zig");
const FxJuice = @import("../../fx/Juice.zig");
const FxRing = @import("../../fx/Ring.zig");
const AudioHush = @import("../../audio/Hush.zig");
const audio_kit = @import("../../audio/kit.zig");
const audio_sfx = @import("../../audio/sfx.zig");
const WorldClouds = @import("../../world/Clouds.zig");
const world_weather = @import("../../world/weather.zig");
const world_overworld_grid = @import("../../world/overworld/grid.zig");
const FightEdge = @import("../../fight/Edge.zig");
const CardsBinder = @import("../../cards/Binder.zig");
const input_controls = @import("../../input/controls.zig");
const carry = @import("carry.zig");
const hits = @import("hits.zig");
const Grip = @import("Grip.zig");
const CardsWorn = @import("../cards/Worn.zig");
const WorldUses = @import("../world/Uses.zig");
const audio_player_sounds = @import("../audio/player_sounds.zig");
const recipes = @import("recipes");
const engine = @import("engine");
const Sounds = @import("engine").Sounds(recipes.Id);

const Scene = @This();

const wander_salt = 0x500;

player: *Player,
vitals: *player_health.Vitals,
inventory: *PlayerInventory,
skilltree: *const Skilltree,
cards: *CardsBinder,
worn: *CardsWorn,
mobs: *EntitiesMobs,
dummy: *EntitiesDummy,
statuses: *EntitiesStatus,
shots: *EntitiesShots,
progress: *EntitiesProgress,
solid: *world_overworld_grid.Tiles.Solid,
clouds: *WorldClouds,
carrying: *carry.State,
grip: *?Grip,
uses: *WorldUses,
swing: *hits.Swing,
edge: *FightEdge,
steps: *audio_player_sounds.Steps,
parts: *fx_particles.Pool,
juice: *FxJuice,
ring: *FxRing,
hush: *AudioHush,
sounds: *Sounds,
tick: u32,
hour: f32,
weather: world_weather.State,
// the directions held this tick (the glowy's throw aims by them)
held: input_controls.Actions,
blade_was_out: bool,

/// the player's form's sound kit
pub fn kit(scene: Scene) *const audio_kit.Kit {
    return scene.player.shape().kit;
}

pub fn play_at(scene: Scene, sound: recipes.Id, x: f32) void {
    scene.play_pitched(sound, x, engine.Mixer.full, 0);
}

/// `sound` where it happens at `gain` and `pitch` (a moving thing's speed)
pub fn play_pitched(scene: Scene, sound: recipes.Id, x: f32, gain: u8, pitch: i8) void {
    scene.sounds.put(sound, gain, audio_sfx.pan_of(x - scene.player.feet_middle()[0]), pitch);
}

pub fn put(scene: Scene, sound: recipes.Id, gain: u8, pan: i8, pitch: i8) void {
    scene.sounds.put(sound, gain, pan, pitch);
}

pub fn cue(scene: Scene, base: recipes.Id, kit_cue: audio_kit.Cue, pan: i8) void {
    scene.cue_off(base, kit_cue, pan, 0);
}

pub fn hit_cue(scene: Scene, base: recipes.Id, kit_cue: audio_kit.Cue, pan: i8) void {
    scene.cue_off(base, kit_cue, pan, scene.wander(audio_player_sounds.hit_wander));
}

fn cue_off(scene: Scene, base: recipes.Id, kit_cue: audio_kit.Cue, pan: i8, off: i8) void {
    const summed = @as(i16, pan) + scene.body_pan(kit_cue.pan);
    const panned: i8 = @intCast(std.math.clamp(summed, -engine.pan.side, engine.pan.side));
    const pitch: i8 = @intCast(std.math.clamp(@as(i16, kit_cue.pitch) + off, -127, 127));
    if (kit_cue.gain > 0) scene.put(kit_cue.own orelse base, kit_cue.gain, panned, pitch);
    if (kit_cue.layer) |layer| scene.put(layer, engine.Mixer.full, panned, off);
}

/// a body sound's pan by the way the player faces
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
    const roll = engine.Rng.hash(scene.tick, salt);
    return @intCast(@as(i16, @intCast(roll % (2 * most + 1))) - most);
}
