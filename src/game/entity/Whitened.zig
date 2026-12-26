//! a body struck white: it shows as snow a moment as a blow goes in, never a flicker

const std = @import("std");
const Whitened = @This();

// ticks shown past the hit stop, which holds the tick
const shown_ticks = 2;
// one a third of a second at most: a saw's bites would flicker
const rest_ticks = 20;

/// the tick it last turned white, 0 never
at: u32 = 0,

pub fn strike(self: *Whitened, tick: u32) void {
    if (self.at == 0 or tick -% self.at >= rest_ticks) self.at = tick;
}

pub fn shows(self: Whitened, tick: u32) bool {
    return self.at != 0 and tick -% self.at <= shown_ticks;
}

test "white a moment, and a saw's bites never flicker it" {
    const t = std.testing;
    var body: Whitened = .{};
    try t.expect(!body.shows(0) and !body.shows(1));
    var turns: usize = 0;
    var was = false;
    for (1..61) |tick| {
        if (tick % 4 == 1) body.strike(@intCast(tick));
        const white = body.shows(@intCast(tick));
        turns += @intFromBool(white and !was);
        was = white;
    }
    try t.expectEqual(3, turns);
    try t.expect(!body.shows(60));
}
