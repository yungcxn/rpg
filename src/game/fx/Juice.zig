//! a blow felt on the whole screen: the hit stop freezing the hands, the shake, the impact flash

pub const leap_shake = 4;
pub const leap_shake_charged = 7;

hit_stop: u8 = 0,
shake: u8 = 0,
impact: u8 = 0,
// the screen darkened round a full charge
focus: Focus = .{},

const Focus = @import("Focus.zig");
