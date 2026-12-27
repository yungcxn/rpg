//! a sound of his ship as a line asks for it, "ship.<name>": each name draws its own chance

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const rested = @import("rested.zig");

pub const Make = fn (ask: Maker.Ask, seed: u32) Maker.Error!signal.Samples;

pub fn named(comptime name: []const u8, comptime make: Make) Maker {
    const own = struct {
        fn made(ask: Maker.Ask) Maker.Error!signal.Samples {
            var seed = ask.seed;
            for (name) |letter| seed = seed *% 31 +% letter;
            return make(ask, seed);
        }
    };
    return .{ .name = "ship." ++ name, .make = own.made };
}

/// how long it lasts: as long as it is held, else its first number says so
pub fn seconds_of(ask: Maker.Ask) f32 {
    return if (ask.seconds > 0) ask.seconds else ask.number(0, 0) / 1000;
}

pub fn count_of(number: f32) usize {
    return @intFromFloat(number);
}

pub fn float(count: usize) f32 {
    return @floatFromInt(count);
}

/// where along a row of `count` its nth stands, 0 the first, 1 the last
pub fn along(nth: usize, count: usize) f32 {
    return float(nth) / float(@max(count - 1, 1));
}

/// for the tests of the makers a hold asks for: as long as it is held, the same twice
pub fn check_held(makers: []const Maker, picked: []const rested.Picked) !void {
    const t = std.testing;
    const held = 2;
    for (picked) |one| {
        errdefer std.debug.print("held {s}\n", .{one[0]});
        var arena: std.heap.ArenaAllocator = .init(t.allocator);
        defer arena.deinit();
        const ask: Maker.Ask = .{
            .gpa = arena.allocator(),
            .numbers = one[1],
            .seed = 7,
            .seconds = held,
        };
        const maker = Maker.named(makers, one[0]) orelse return error.NoSuchMaker;
        const out = try maker.make(ask);
        var most: f32 = 0;
        for (out) |sample| {
            try t.expect(std.math.isFinite(sample));
            most = @max(most, @abs(sample));
        }
        try t.expect(most > 0.3 and most < 4);
        try t.expectEqual(signal.samples_in(held), out.len);
        try t.expectEqualSlices(f32, out, try maker.make(ask));
    }
}

test "two names draw two chances out of one seed" {
    const drawn = struct {
        fn first(ask: Maker.Ask, seed: u32) Maker.Error!signal.Samples {
            const out = try signal.silence(ask.gpa, 1.0 / @as(f32, signal.rate));
            out[0] = float(seed % 1000);
            return out;
        }
    };
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const ask: Maker.Ask = .{ .gpa = arena.allocator(), .seed = 1 };
    const one = try named("lids", drawn.first).make(ask);
    const other = try named("feet", drawn.first).make(ask);
    try t.expect(one[0] != other[0]);
    try t.expectEqualStrings("ship.lids", named("lids", drawn.first).name);
}
