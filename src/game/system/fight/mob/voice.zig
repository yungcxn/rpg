//! what the flesh mobs sound like in play: where each is heard from, which of its takes

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const vecmath = @import("engine:vecmath.zig");
const Held = @import("engine:audio/Held.zig");
const Rng = @import("engine:Rng.zig");
const audio_sfx = @import("../../../audio/sfx.zig");
const Scene = @import("../../Scene.zig");

// the mixer's pitch steps a take wanders by: heard as another one, its beats stay in place
const wander = 5;

/// `sound` from mob `i`'s feet
pub fn say(scene: Scene, i: usize, sound: recipe.Id) void {
    scene.play_from(sound, scene.mobs.feet(i), scene.wander(wander));
}

// the held voices of the mobs, the others are the player's
const voices = 2;
const first_voice = Held.max - voices;

/// `sound` from mob `i`'s feet, through once or over and over, as long as it is said every tick:
/// cut the tick it is not; of two mobs on one voice the nearer is heard
pub fn hold(scene: Scene, i: usize, sound: recipe.Id, goes: enum { once, over }) void {
    hold_at(scene, i, scene.mobs.feet(i), .{
        .head = sound,
        .loop = if (goes == .over) sound else null,
    });
}

/// a head once, then its loop; `share` of 255 how loud
const Holds = struct {
    head: recipe.Id,
    loop: ?recipe.Id,
    pitch: i8 = 0,
    share: u8 = std.math.maxInt(u8),
};

/// as `hold`, on mob `i`'s voice from a spot on the ground: what it threw, what it rode
pub fn hold_at(scene: Scene, i: usize, at: @Vector(2, i32), what: Holds) void {
    const away = fixed.to_float(at - scene.player.feet_middle());
    const near: u32 = audio_sfx.gain_of(vecmath.len(away));
    const gain: u8 = @intCast(near * (@as(u32, what.share) + 1) >> 8);
    const voice = &scene.sounds.held[first_voice + i % voices];
    if (gain <= voice.gain) return;
    voice.* = .{
        .head = @backingInt(what.head),
        .loop = if (what.loop) |loop| @backingInt(loop) else Held.none,
        .gain = gain,
        .pan = scene.pan_at(at[0]),
        .pitch = what.pitch,
    };
}

/// one of `takes`, a pointer to an array of them, another one from tick to tick
pub fn say_one(scene: Scene, i: usize, takes: anytype) void {
    say(scene, i, one_of(scene, i, takes));
}

pub fn one_of(scene: Scene, salt: usize, takes: anytype) recipe.Id {
    return takes[Rng.hash(scene.tick, @intCast(salt)) % takes.len];
}
