//! a sound written as code that a machine's line asks for by its name: "made <name> <number>.."

const std = @import("std");
const layered = @import("engine:audio/layered.zig");
const signal = @import("engine:audio/made/signal.zig");

const Maker = @This();

pub const Error = layered.Made.Error;

name: []const u8,
make: *const fn (Ask) Error!signal.Samples,

pub const Ask = struct {
    gpa: std.mem.Allocator,
    // the numbers after the name, in order
    numbers: []const f32 = &.{},
    seed: u32,
    // 0 the first; the seed is another one too
    take: usize = 0,
    // a held sound is asked for this long, else 0: it says itself how long it lasts
    seconds: f32 = 0,

    pub fn number(ask: Ask, index: usize, otherwise: f32) f32 {
        return if (index < ask.numbers.len) ask.numbers[index] else otherwise;
    }
};

pub fn named(makers: []const Maker, name: []const u8) ?Maker {
    for (makers) |maker| if (std.mem.eql(u8, maker.name, name)) return maker;
    return null;
}

test "a number not written is the maker's own" {
    const ask: Ask = .{ .gpa = std.testing.allocator, .numbers = &.{ 4, 0 }, .seed = 1 };
    try std.testing.expectEqual(4, ask.number(0, 9));
    try std.testing.expectEqual(0, ask.number(1, 9));
    try std.testing.expectEqual(9, ask.number(2, 9));
}
