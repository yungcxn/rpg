//! where the player's feet came down: what he stirs or presses there stays there

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");

const Trace = @This();

const steps = 10;

pub const Print = struct {
    tick: u32 = 0,
    at: [2]f32 = .{ 0, 0 },
    dir: SheetStrip.Dir = .down,
    foot: u1 = 0,
};

// the last ones, by `prints` in turn
print: [steps]Print = @splat(.{}),
prints: u32 = 0,

pub fn tread(trace: *Trace, print: Print) void {
    trace.print[trace.prints % steps] = print;
    trace.prints +%= 1;
}

test "the last steps are kept, the oldest goes first" {
    var trace: Trace = .{};
    for (1..steps + 3) |i| trace.tread(.{ .tick = @intCast(i) });
    try std.testing.expectEqual(steps + 1, trace.print[0].tick);
    try std.testing.expectEqual(3, trace.print[2].tick);
}
