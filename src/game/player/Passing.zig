//! his step through a hollow giant: which end he went in at, the ticks since

const Passing = @This();

pub const close_ticks = 16;
// nothing is seen while the camera cuts
const dark_ticks = 6;
// he walks out by himself this long
const out_ticks = 18;
pub const whole_ticks = close_ticks + dark_ticks + out_ticks;

from: u8,
ticks: u8 = 0,

/// how far the dark is drawn round him, 1 whole; null: it is let go
pub fn strength(self: Passing) ?f32 {
    if (self.ticks >= close_ticks + dark_ticks) return null;
    const share = @as(f32, @floatFromInt(self.ticks)) / close_ticks;
    return @min(1, share);
}

pub fn cuts(self: Passing) bool {
    return self.ticks == close_ticks;
}

pub fn is_through(self: Passing) bool {
    return self.ticks >= close_ticks;
}

pub fn is_over(self: Passing) bool {
    return self.ticks >= whole_ticks;
}
