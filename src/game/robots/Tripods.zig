//! the tripod beam state, one row each: seen ticks, beam end, seek tile, burst and leg knocks

const Slots = @import("Slots.zig").Slots;

pub const Row = struct {
    count: u8 = 0,
    lost: u8 = 0,
    beam: [2]f32 = .{ 0, 0 },
    goal: u16 = 0,
    step: u16 = 0,
    spent: bool = false,
    legs: u8 = 0,
    leg_clock: u8 = 0,
};

pub const Tripods = Slots(Row);
