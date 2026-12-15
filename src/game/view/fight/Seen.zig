//! what a weapon class's drawing reads: the runs, the player and what its hand reaches, the
// weather, the tick, the camera's cull

const art_player = @import("../../art/player.zig");
const system_weapon = @import("../../system/weapon.zig");
const world_weather = @import("../../world/weather.zig");
const EntityMobs = @import("../../entity/Mobs.zig");
const EntityShots = @import("../../entity/Shots.zig");
const Player = @import("../../Player.zig");
const PlayerCarry = @import("../../player/Carry.zig");
const Skilltree = @import("../../Skilltree.zig");

runs: *const system_weapon.Runs,
player: *const Player,
shots: *const EntityShots,
mobs: *const EntityMobs,
skilltree: *const Skilltree,
carry: *const PlayerCarry,
blade_look: art_player.sword.BladeLook,
weather: world_weather.State,
tick: u32,
cam: [2]f32,
view: [2]f32,
