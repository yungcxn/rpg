//! what every maker of the captain's has to give: a sound that starts and ends at rest, twice alike

const std = @import("std");
const Maker = @import("engine:audio/made/machine/Maker.zig");

pub const Picked = struct { []const u8, []const f32 };

/// every maker once at least, with the numbers of a picked line
pub fn check(makers: []const Maker, picked: []const Picked) !void {
    const t = std.testing;
    for (makers) |maker| {
        errdefer std.debug.print("maker {s}\n", .{maker.name});
        const asked = for (picked) |one| {
            if (std.mem.eql(u8, one[0], maker.name)) break true;
        } else false;
        try t.expect(asked);
    }
    for (picked) |one| {
        errdefer std.debug.print("asked {s}\n", .{one[0]});
        var arena: std.heap.ArenaAllocator = .init(t.allocator);
        defer arena.deinit();
        const ask: Maker.Ask = .{ .gpa = arena.allocator(), .numbers = one[1], .seed = 7 };
        const maker = Maker.named(makers, one[0]) orelse return error.NoSuchMaker;
        const out = try maker.make(ask);
        var most: f32 = 0;
        for (out) |sample| {
            try t.expect(std.math.isFinite(sample));
            most = @max(most, @abs(sample));
        }
        try t.expect(most > 0.3 and most <= 1.001);
        try t.expect(@abs(out[0]) < 0.01 and @abs(out[out.len - 1]) < 0.01);
        try t.expectEqualSlices(f32, out, try maker.make(ask));
    }
}
