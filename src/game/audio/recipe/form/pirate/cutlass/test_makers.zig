//! what every sound of the cutlass written as code must hold, asked with the numbers of its lines

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");

/// `numbers`: a row for each of the makers, in their order
pub fn sound_right(makers: []const Maker, numbers: []const []const f32) !void {
    const t = std.testing;
    try t.expectEqual(makers.len, numbers.len);
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    for (makers, numbers) |maker, row| {
        errdefer std.debug.print("the maker {s}\n", .{maker.name});
        _ = arena.reset(.retain_capacity);
        const ask: Maker.Ask = .{ .gpa = arena.allocator(), .numbers = row, .seed = 77 };
        const once = try maker.make(ask);
        try t.expectEqualSlices(f32, once, try maker.make(ask));
        try t.expect(once.len > signal.samples_in(0.03) and once.len < signal.samples_in(3));

        var most: f32 = 0;
        for (once) |sample| {
            try t.expect(std.math.isFinite(sample));
            most = @max(most, @abs(sample));
        }
        try t.expectApproxEqAbs(0.9, most, 1e-4);
        try t.expect(@abs(once[once.len - 1]) < 0.01);

        var other = ask;
        other.seed += 1;
        try t.expect(!std.mem.eql(f32, once, try maker.make(other)));
    }
}
