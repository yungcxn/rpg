//! what a class's drawing reads: the runs, the player and its hand's reach, weather, tick, cull

const art_player = @import("../../art/player.zig");
const system_weapon = @import("../../system/weapon.zig");
const world_weather = @import("../../world/weather.zig");
const EntityMobs = @import("../../entity/Mobs.zig");
const EntityShots = @import("../../entity/Shots.zig");
const EntityStatus = @import("../../entity/Status.zig");
const Player = @import("../../Player.zig");
const PlayerCarry = @import("../../player/Carry.zig");
const Skilltree = @import("../../Skilltree.zig");

runs: *const system_weapon.Runs,
player: *const Player,
shots: *const EntityShots,
mobs: *const EntityMobs,
statuses: *const EntityStatus,
skilltree: *const Skilltree,
carry: *const PlayerCarry,
blade_look: art_player.sword.BladeLook,
weather: world_weather.State,
tick: u32,
cam: [2]f32,
view: [2]f32,
