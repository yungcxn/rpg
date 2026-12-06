//! the tripod beam state, one row each: seen ticks, beam end, seek tile, burst and leg knocks

const types = @import("types.zig");

const Tripods = @This();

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

const no_slot = 255;
const none: Row = .{};

n: u8 = 0,
rows: [types.max]Row = @splat(.{}),
slot: [types.max]u8 = @splat(no_slot),

pub fn add(t: *Tripods, i: usize) void {
    t.slot[i] = t.n;
    t.n += 1;
}

pub fn at(t: *Tripods, i: usize) *Row {
    return &t.rows[t.slot[i]];
}

pub fn of(t: *const Tripods, i: usize) *const Row {
    return if (t.has(i)) &t.rows[t.slot[i]] else &none;
}

pub fn has(t: *const Tripods, i: usize) bool {
    return t.slot[i] != no_slot;
}
