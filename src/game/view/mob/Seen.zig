//! what a mob's sprite reads: the mobs, the tick, the player it faces, the grip its post holds

const EntityMobs = @import("../../entity/Mobs.zig");
const Player = @import("../../Player.zig");
const PlayerGrip = @import("../../player/Grip.zig");

mobs: *const EntityMobs,
tick: u32,
player: *const Player,
grip: ?PlayerGrip,
