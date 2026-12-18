//! the player's carrying: the held and the thrown object, lift and throw poses, apples lying about
const item = @import("../item.zig");
const engine_fixed = @import("engine:fixed.zig");

/// in subpixels (engine/fixed.zig), z the height over the ground
pub const Shot = struct {
    obj: u16,
    pos: engine_fixed.Vec,
    vel: engine_fixed.Vec,
    z: i32,
    vz: i32,
};

/// pos: the top left in subpixels
pub const Drop = struct {
    pos: engine_fixed.Vec = .{ 0, 0 },
    item: item.Id = .apple,
    alive: bool = false,

    pub fn live(self: Drop) bool {
        return self.alive;
    }
};

pub const max_drops = 8;
pub const lift_ticks = 16;
pub const throw_ticks = 12;

pub const Hold = struct { lift: u8 = 0, throw: u8 = 0 };

held: ?u16 = null,
shot: ?Shot = null,
hold: Hold = .{},
drops: @import("engine:data/Pool.zig").Pool(Drop, max_drops) = .{},
