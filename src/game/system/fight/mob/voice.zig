//! what the flesh mobs sound like in play: where each is heard from, which of its takes

const recipe = @import("recipe");
const Rng = @import("engine:Rng.zig");
const Scene = @import("../../Scene.zig");

// the mixer's pitch steps a take wanders by: heard as another one, its beats stay in place
const wander = 5;

/// `sound` from mob `i`'s feet
pub fn say(scene: Scene, i: usize, sound: recipe.Id) void {
    scene.play_from(sound, scene.mobs.feet(i), scene.wander(wander));
}

/// one of `takes`, another one from tick to tick
pub fn say_one(scene: Scene, i: usize, takes: []const recipe.Id) void {
    say(scene, i, one_of(scene, i, takes));
}

pub fn one_of(scene: Scene, salt: usize, takes: []const recipe.Id) recipe.Id {
    return takes[Rng.hash(scene.tick, @intCast(salt)) % takes.len];
}
