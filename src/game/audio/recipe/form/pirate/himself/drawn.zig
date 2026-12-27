//! how each of his own sounds draws its chance, and how it is brought to rest

const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");

/// a sound of his change, "morph.<name>": its name is part of its chance
pub fn named(
    comptime name: []const u8,
    comptime make: fn (Maker.Ask, *Rng) Maker.Error!signal.Samples,
) Maker {
    const own = struct {
        fn made(ask: Maker.Ask) Maker.Error!signal.Samples {
            var seed = ask.seed +% @as(u32, @truncate(ask.take)) *% 7919;
            for (name) |letter| seed = seed *% 31 +% letter;
            var rng: Rng = .init(seed *% 2654435761 +% 31);
            for (0..4) |_| _ = rng.next();
            return rested(try make(ask, &rng), 0.0003, 0.012);
        }
    };
    return .{ .name = "morph." ++ name, .make = own.made };
}

/// a sound of his ways, his dash and what falls out of his coat
pub fn by_take(ask: Maker.Ask) Rng {
    const take: u32 = @truncate(ask.take);
    var rng: Rng = .init(ask.seed *% 2654435761 +% take *% 7919 +% 57);
    for (0..5) |_| _ = rng.next();
    return rng;
}

pub fn rested(out: signal.Samples, seconds_in: f32, seconds_out: f32) signal.Samples {
    signal.no_offset(out);
    signal.level(out, 0.9);
    signal.ends(out, seconds_in, seconds_out);
    return out;
}

test "another name and another take are another chance" {
    const std = @import("std");
    const first = struct {
        fn made(ask: Maker.Ask, rng: *Rng) Maker.Error!signal.Samples {
            const out = try signal.silence(ask.gpa, 0.05);
            for (out) |*sample| sample.* = signal.white(rng);
            return out;
        }
    }.made;
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const ask: Maker.Ask = .{ .gpa = arena.allocator(), .seed = 3 };
    const seep = try named("seep", first).make(ask);
    const pour = try named("pour", first).make(ask);
    try std.testing.expect(seep[800] != pour[800]);
    var again = ask;
    again.take = 1;
    const other = try named("seep", first).make(again);
    try std.testing.expect(seep[800] != other[800]);
}
