//! what the wide systems act on in a tick: the run's shared pieces, the clock, the placed sound out

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const vecmath = @import("engine:vecmath.zig");
const Player = @import("../Player.zig");
const Skilltree = @import("../Skilltree.zig");
const health = @import("../player/health.zig");
const Inventory = @import("../player/Inventory.zig");
const Swing = @import("../player/Swing.zig");
const Steps = @import("../player/Steps.zig");
const player_form_zombie = @import("../player/form/zombie.zig");
const Carry = @import("../player/Carry.zig");
const Lamp = @import("../player/Lamp.zig");
const Mobs = @import("../entity/Mobs.zig");
const Progress = @import("../entity/Progress.zig");
const Status = @import("../entity/Status.zig");
const Shots = @import("../entity/Shots.zig");
const Loose = @import("../entity/Loose.zig");
const Grove = @import("../entity/Grove.zig");
const Dummy = @import("../entity/Dummy.zig");
const game_fx_particle = @import("../fx/particle.zig");
const Juice = @import("../fx/Juice.zig");
const FxRing = @import("../fx/Ring.zig");
const Numbers = @import("../fx/Numbers.zig");
const Combo = @import("../fx/Combo.zig");
const Hush = @import("../world/ambience/Hush.zig");
const Kit = @import("../audio/Kit.zig");
const audio_sfx = @import("../audio/sfx.zig");
const Clouds = @import("../world/Clouds.zig");
const Wet = @import("../overworld/Wet.zig");
const weather = @import("../world/weather.zig");
const world_grid = @import("../world/grid.zig");
const Binder = @import("../card/Binder.zig");
const input_control = @import("../input/control.zig");
const Grip = @import("../player/Grip.zig");
const Worn = @import("../card/Worn.zig");
const Uses = @import("../item/Uses.zig");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const Rng = @import("engine:Rng.zig");
const panning = @import("engine:audio/panning.zig");
const Sounds = @import("engine:audio/sounds.zig").Of(recipe.Id);

const Scene = @This();

const wander_salt = 0x500;
pub const hit_wander = 16;
const cry_salt = 0x501;
const cry_wander = 5;

player: *Player,
vitals: *health.Vitals,
inventory: *Inventory,
skilltree: *const Skilltree,
cards: *Binder,
worn: *Worn,
mobs: *Mobs,
dummy: *Dummy,
statuses: *Status,
shots: *Shots,
loose: *Loose,
grove: *Grove,
progress: *Progress,
solid: *world_grid.Tiles.Solid,
clouds: *Clouds,
carrying: *Carry,
lamp: *Lamp,
grip: *?Grip,
uses: *Uses,
swing: *Swing,
steps: *Steps,
parts: *game_fx_particle.Pool,
juice: *Juice,
ring: *FxRing,
numbers: *Numbers,
combo: *Combo,
hush: *Hush,
sounds: *Sounds,
tick: u32,
hour: f32,
sky: weather.State,
wetness: Wet,
// the directions held this tick (the glowy's throw aims by them)
held: input_control.Actions,
blade_was_out: bool,

// llvm copies up to 256 bytes in place, more is a memcpy call at every hand on
comptime {
    std.debug.assert(@sizeOf(Scene) <= 256);
}

pub fn kit(scene: Scene) *const Kit {
    return scene.player.shape().kit;
}

/// `sound` where it happens, `x` in subpixels
pub fn play_at(scene: Scene, sound: recipe.Id, x: i32) void {
    scene.play_pitched(sound, x, Mixer.full, 0);
}

/// `sound` where it happens at `gain` and `pitch` (a moving thing's speed)
pub fn play_pitched(scene: Scene, sound: recipe.Id, x: i32, gain: u8, pitch: i8) void {
    scene.sounds.put(sound, gain, scene.pan_at(x), pitch);
}

/// `sound` at a spot on the ground, quieter the farther it is from the player, gone past hear_px
pub fn play_from(scene: Scene, sound: recipe.Id, at: @Vector(2, i32), pitch: i8) void {
    const away = fixed.to_float(at - scene.player.feet_middle());
    const gain = audio_sfx.gain_of(vecmath.len(away));
    if (gain > 0) scene.play_pitched(sound, at[0], gain, pitch);
}

/// the pan of a sound at `x` subpixels, heard from the player's feet
pub fn pan_at(scene: Scene, x: i32) i8 {
    return audio_sfx.pan_of(fixed.float_of(x - scene.player.feet_middle()[0]));
}

pub fn put(scene: Scene, sound: recipe.Id, gain: u8, pan: i8, pitch: i8) void {
    scene.sounds.put(sound, gain, pan, pitch);
}

pub fn cue(scene: Scene, base: recipe.Id, kit_cue: Kit.Cue, pan: i8) void {
    scene.cue_off(base, kit_cue, pan, 0);
}

pub fn hit_cue(scene: Scene, base: recipe.Id, kit_cue: Kit.Cue, pan: i8) void {
    scene.cue_off(base, kit_cue, pan, scene.wander(hit_wander));
}

fn cue_off(scene: Scene, base: recipe.Id, kit_cue: Kit.Cue, pan: i8, off: i8) void {
    const summed = @as(i16, pan) + scene.body_pan(kit_cue.pan);
    const panned: i8 =
        @intCast(std.math.clamp(summed, -panning.side, panning.side));
    const pitch: i8 = @intCast(std.math.clamp(@as(i16, kit_cue.pitch) + off, -127, 127));
    if (kit_cue.gain > 0) scene.put(kit_cue.own orelse base, kit_cue.gain, panned, pitch);
    if (kit_cue.layer_at(scene.player.chassis)) |layer| scene.put(layer, Mixer.full, panned, off);
}

/// the player is hurt, `last`: the last heart is left
pub fn cry(scene: Scene, last: bool) void {
    const voice = scene.kit();
    if (voice.cries) |own| {
        const level = player_form_zombie.body_level(scene.player) - 1;
        const take = Rng.hash(scene.tick, cry_salt) & 1;
        const cried = if (last) own.last[level] else own.blow[take][level];
        return scene.put(cried, own.gain, 0, scene.wander(cry_wander));
    }
    scene.cue(.hurt, voice.hurt, 0);
    if (last) if (voice.hurt_last) |layer| scene.put(layer, Mixer.full, 0, 0);
}

/// what he asked for he has no strength for, or it is no use now
pub fn tires(scene: Scene) void {
    const voice = scene.kit();
    const own = voice.gasps orelse return scene.cue(.tired, voice.tired, 0);
    const zombie = &scene.player.zombie;
    if (zombie.since_gasp < own.every) return;
    zombie.since_gasp = 0;
    const level = player_form_zombie.body_level(scene.player) - 1;
    const take = Rng.hash(scene.tick, cry_salt) & 1;
    scene.put(own.sounds[take][level], own.gain, 0, scene.wander(cry_wander));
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
    const roll = Rng.hash(scene.tick, salt);
    return @intCast(@as(i16, @intCast(roll % (2 * most + 1))) - most);
}
