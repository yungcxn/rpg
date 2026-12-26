//! one take of a mob's sound: its dice, how far gone he is, which of a row it is

const Deed = @This();

const std = @import("std");
const layered = @import("engine:audio/layered.zig");
const signal = @import("engine:audio/made/signal.zig");

seed: u32 = 1,
// cracks in him by now: 0 whole, 3 undone
gone: usize = 0,
nth: usize = 0,
// seconds it has, where a rule of his says how long
lasts: f32 = 0,

/// `voice` called with an allocator and `take`, at `share` of its loudness beside his others
pub fn made(
    comptime voice: anytype,
    comptime seconds: f32,
    comptime share: f32,
    comptime take: Deed,
) layered.Made {
    const Call = struct {
        fn make(gpa: std.mem.Allocator) layered.Made.Error!signal.Samples {
            return signal.scaled(try voice(gpa, take), share);
        }
    };
    return .of(seconds, Call.make, .{});
}
