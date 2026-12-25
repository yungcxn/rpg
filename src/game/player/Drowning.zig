//! the flood has him: held where it caught him, then under, then back on the last dry ground he had

const Drowning = @This();

pub const held_ticks = 40;
const under_ticks = 28;
// nothing is seen while the camera cuts
const dark_ticks = 14;
const goes_dark = held_ticks + 4;
pub const comes_up = held_ticks + under_ticks;
pub const whole_ticks = comes_up + dark_ticks;

/// where he is held
at: @Vector(2, i32),
ticks: u8 = 0,

/// how far the dark is drawn round him, 1 whole; null: it is let go
pub fn strength(self: Drowning) ?f32 {
    if (self.ticks >= whole_ticks) return null;
    const since: f32 = @floatFromInt(self.ticks -| goes_dark);
    return @min(1, since / (comes_up - goes_dark));
}

pub fn goes_under(self: Drowning) bool {
    return self.ticks == held_ticks;
}

/// nothing of him is seen
pub fn is_under(self: Drowning) bool {
    return self.ticks > held_ticks and self.ticks <= comes_up;
}

pub fn cuts(self: Drowning) bool {
    return self.ticks == comes_up;
}

pub fn is_over(self: Drowning) bool {
    return self.ticks >= whole_ticks;
}
