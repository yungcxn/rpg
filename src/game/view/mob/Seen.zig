//! what a mob's sprite reads: the mobs, the tick, the player it faces, the grip its post holds

const Mobs = @import("../../entity/Mobs.zig");
const Player = @import("../../Player.zig");
const Grip = @import("../../player/Grip.zig");

mobs: *const Mobs,
tick: u32,
player: *const Player,
grip: ?Grip,
