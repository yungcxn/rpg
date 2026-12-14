//! the player's carrying: the object in the hands, the one thrown, the lift and throw poses, the
// apples lying about

const engine = @import("engine");
const items = @import("../items.zig");

pub const Shot = struct {
    obj: usize,
    pos: @Vector(2, f32),
    vel: @Vector(2, f32),
    z: f32,
    vz: f32,
};

pub const Drop = struct {
    pos: @Vector(2, f32) = .{ 0, 0 },
    item: items.Id = .apple,
    alive: bool = false,

    pub fn live(self: Drop) bool {
        return self.alive;
    }
};

pub const max_drops = 8;
pub const lift_ticks = 16;
pub const throw_ticks = 12;

pub const Hold = struct { lift: u8 = 0, throw: u8 = 0 };

held: ?usize = null,
shot: ?Shot = null,
hold: Hold = .{},
drops: engine.Pool(Drop, max_drops) = .{},
