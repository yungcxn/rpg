//! tests: the Colony's sinews px for px as the picked scenes draw them

const std = @import("std");
const AlienShape = @import("Shape.zig");
const sinew = @import("sinew.zig");

// agent/scratch/alien/colony_game/pen.py writes it: the rule, its numbers, then x,y,letter a px
const lines = @embedFile("test_sinew.txt");
const letters = ".kwnrugolspbiyeW";
const Kind = enum { cord, knots, strand };

test "colony sinews: cords of each level, knots and the thread lie as in the picked scenes" {
    const t = std.testing;
    var shape: AlienShape = undefined;
    var under: AlienShape = undefined;
    var each = std.mem.tokenizeScalar(u8, lines, '\n');
    var checked: usize = 0;
    while (each.next()) |line| {
        errdefer std.debug.print("{s}\n", .{line[0..@min(60, line.len)]});
        const split = std.mem.find(u8, line, " :").?;
        var words = std.mem.tokenizeScalar(u8, line[0..split], ' ');
        const kind = std.meta.stringToEnum(Kind, words.next().?).?;
        var own: [8]f64 = @splat(0);
        var n: usize = 0;
        while (words.next()) |word| : (n += 1) own[n] = try std.fmt.parseFloat(f64, word);
        shape.clear();
        // the numbers of the file are heights, the longest lie past the picture from his feet on
        const origin = [2]f64{ 0, if (kind == .cord and own[4] < 0) 60 else 0 };
        switch (kind) {
            .cord => {
                const a = [2]f64{ 0, 0 };
                const b = [2]f64{ own[3] - own[1], own[2] - own[4] };
                const clock: u32 = @intFromFloat(own[5]);
                sinew.cord(&shape, @intFromFloat(own[0]), a, b, origin, clock);
            },
            .knots => sinew.knots(
                &shape,
                &under,
                .{ own[1], -own[2] },
                .{ own[1], -own[2] },
                own[3],
                own[4],
                @intFromFloat(own[5]),
                @intFromFloat(own[6]),
            ),
            .strand => sinew.strand(
                &shape,
                .{ 0, 0 },
                origin,
                @intFromFloat(own[1]),
                @intFromFloat(own[0]),
            ),
        }
        var wanted = std.mem.tokenizeScalar(u8, line[split + 2 ..], ' ');
        var count: usize = 0;
        while (wanted.next()) |px| : (count += 1) {
            var parts = std.mem.splitScalar(u8, px, ',');
            const x = try std.fmt.parseInt(i32, parts.next().?, 10);
            const y = try std.fmt.parseInt(i32, parts.next().?, 10);
            const color = std.mem.findScalar(u8, letters, parts.next().?[0]).?;
            var all = shape.drawn();
            const found = while (all.next()) |got| {
                if (got.x == x and got.y == y - @as(i32, @intFromFloat(origin[1]))) break got;
            } else return error.NoPx;
            try t.expectEqual(color, @backingInt(found.color));
        }
        var all = shape.drawn();
        var drawn: usize = 0;
        while (all.next()) |_| drawn += 1;
        try t.expectEqual(count, drawn);
        checked += 1;
    }
    try t.expect(checked > 20);
}
