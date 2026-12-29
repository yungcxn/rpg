//! what a class's drawing reads: the runs, the player and its hand's reach, weather, tick, cull

const art_player = @import("../../art/player.zig");
const system_weapon = @import("../../system/weapon.zig");
const weather = @import("../../world/weather.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Shots = @import("../../entity/Shots.zig");
const Status = @import("../../entity/Status.zig");
const Player = @import("../../Player.zig");
const Carry = @import("../../player/Carry.zig");
const Wet = @import("../../overworld/Wet.zig");
const Skilltree = @import("../../Skilltree.zig");

runs: *const system_weapon.Runs,
player: *const Player,
shots: *const Shots,
mobs: *const Mobs,
statuses: *const Status,
skilltree: *const Skilltree,
carry: *const Carry,
blade_look: art_player.sword.BladeLook,
sky: weather.State,
wet: Wet,
tick: u32,
cam: [2]f32,
view: [2]f32,
