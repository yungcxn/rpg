//! what a mob's sprite reads: the mobs, their statuses, the tick, the player, his grip on a post

const Mobs = @import("../../entity/Mobs.zig");
const Status = @import("../../entity/Status.zig");
const Player = @import("../../Player.zig");
const Grip = @import("../../player/Grip.zig");

mobs: *const Mobs,
statuses: *const Status,
tick: u32,
player: *const Player,
grip: ?Grip,
