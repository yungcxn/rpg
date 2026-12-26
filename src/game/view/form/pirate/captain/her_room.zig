//! what her drawing keeps from frame to frame, in no game, no view and on no stack

const std = @import("std");
const Layer = @import("../../../fight/Layer.zig");
const Ploughed = @import("Ploughed.zig");
const nested_runs = @import("nested_runs.zig");
const Sky = @import("../../../../art/form/pirate/captain/ship/Sky.zig");

/// her cloud as it was worked out; all of it 0: nothing is kept yet
pub var sky: Sky = std.mem.zeroes(Sky);
/// the furrows of her shots as they were torn
pub var ploughed: Ploughed = .{};
/// what all of the captain's is drawn on, a part at a time
pub var layer: Layer = .{};
pub var covered: nested_runs.Covered = .{};

/// at load, so its 110 pages do not fault as she comes
pub fn load() void {
    inline for (.{ &sky, &layer.px, &ploughed }) |room| {
        const bytes: []volatile u8 = std.mem.asBytes(room);
        var at: usize = 0;
        while (at < bytes.len) : (at += std.heap.page_size_min) bytes[at] = bytes[at];
    }
}

test "her room: all of it 0 is what a new sky is" {
    var fresh: Sky = undefined;
    fresh.init();
    const empty = std.mem.zeroes(Sky);
    for (&empty.high, &fresh.high) |*own, *other|
        try std.testing.expectEqual(other.look.radius, own.look.radius);
    for (&empty.low, &fresh.low) |*own, *other| for (own, other) |*a, *b|
        try std.testing.expectEqual(b.look.radius, a.look.radius);
    try std.testing.expectEqual(fresh.smoke.look.radius, empty.smoke.look.radius);
}
