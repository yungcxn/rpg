//! what a weapon class's drawing reads: the runs, the player and what its hand reaches, the
// weather, the tick, the camera's cull

const art_player = @import("../../art/player.zig");
const systems_weapons = @import("../../systems/weapons.zig");
const world_weather = @import("../../world/weather.zig");
const EntitiesMobs = @import("../../entities/Mobs.zig");
const EntitiesShots = @import("../../entities/Shots.zig");
const Player = @import("../../Player.zig");
const PlayerCarry = @import("../../player/Carry.zig");
const Skilltree = @import("../../Skilltree.zig");

runs: *const systems_weapons.Runs,
player: *const Player,
shots: *const EntitiesShots,
mobs: *const EntitiesMobs,
skilltree: *const Skilltree,
carry: *const PlayerCarry,
blade_look: art_player.sword.BladeLook,
weather: world_weather.State,
tick: u32,
cam: [2]f32,
view: [2]f32,
