//! the irons against the kit's: every 14th tick of agent/workfiles/art/zombie/game/iron.py

const std = @import("std");
const Hung = @import("Hung.zig");
const Links = @import("Links.zig");

const t = std.testing;

fn numbers(comptime n: usize, text: []const u8, between: u8) ![n]f64 {
    var out: [n]f64 = undefined;
    var parts = std.mem.tokenizeScalar(u8, text, between);
    for (&out) |*own| own.* = try std.fmt.parseFloat(f64, parts.next().?);
    return out;
}

fn far(a: [3]f64, b: [3]f64) f64 {
    return Links.length_of(.{ a[0] - b[0], a[1] - b[1], a[2] - b[2] });
}

const Part = struct {
    throws: ?Hung.Throw = null,
    turns: bool = false,
    drags: bool = false,
    n: u32,
};
const parts_of_it = [_]Part{
    .{ .throws = .jerk, .n = 26 },    .{ .throws = .jerk_back, .n = 26 },
    .{ .throws = .slam, .n = 24 },    .{ .turns = true, .n = 40 },
    .{ .throws = .let_fly, .n = 20 }, .{ .throws = .takes_him, .n = 20 },
    .{ .drags = true, .n = 40 },
};

const Case = struct {
    hung: Hung = .{},
    him: Hung.Him,

    // he stands there, his hand and foot beside him
    fn at(way: [2]f64) Case {
        return .{ .him = .{
            .feet = .{ 88, 60 },
            .way = way,
            .wrist = .{ 90, 60.9, 6 },
            .ankle = .{ 89, 59.2, 2 },
        } };
    }

    fn goes(case: *Case) void {
        const px = 1.6;
        const off = [2]f64{ case.him.way[0] * px, case.him.way[1] * px * Links.slant };
        for (0..2) |i| {
            case.him.feet[i] += off[i];
            case.him.wrist[i] += off[i];
            case.him.ankle[i] += off[i];
            // the kit's hand goes once a frame, two ticks of it
            case.him.hand_goes[i] = off[i] / 2;
        }
    }
};

test "irons: thrown, turned with, dragged: iron and chain are where the kit has them" {
    var lines = std.mem.tokenizeScalar(u8, @embedFile("test_irons.txt"), '\n');
    for (1..4) |level| for ([_][2]f64{ .{ 1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |way| {
        var case: Case = .at(way);
        case.hung.lay(@intCast(level), &case.him);
        var tick: u32 = 0;
        for (parts_of_it) |part| {
            if (part.throws) |what| case.hung.throw(&case.him, what);
            for (0..2 * part.n) |own| {
                const share = @as(f64, @floatFromInt(own / 2)) / @as(f64, @floatFromInt(part.n));
                if (part.turns) case.hung.turns(share);
                case.him.hand_goes = .{ 0, 0, 0 };
                if (part.drags and own % 2 == 0) case.goes();
                _ = case.hung.step(&case.him);
                tick += 1;
                if (tick % 14 == 0) try is_as(&case.hung, lines.next().?, tick);
            }
            if (part.turns) case.hung.lets_go();
        }
    };
    try t.expectEqual(null, lines.next());
}

fn is_as(hung: *const Hung, line: []const u8, tick: u32) !void {
    const near = 0.05;
    var parts = std.mem.splitSequence(u8, line, " : ");
    var head = std.mem.tokenizeScalar(u8, parts.next().?, ' ');
    errdefer std.debug.print("M {s}\n", .{line[0..24]});
    try t.expectEqual(hung.load.level, try std.fmt.parseInt(u2, head.next().?, 10));
    _ = head.next();
    _ = head.next();
    try t.expectEqual(tick, try std.fmt.parseInt(u32, head.next().?, 10));
    const want = try numbers(6, parts.next().?, ' ');
    try t.expect(far(hung.load.at, want[0..3].*) < near);
    try t.expect(far(hung.load.way, want[3..6].*) < near);
    var links = std.mem.tokenizeScalar(u8, parts.next().?, ' ');
    for (hung.of()) |*chain| {
        var nth: usize = 0;
        while (nth <= chain.links) : (nth += 4) {
            const place = try numbers(3, links.next().?, ',');
            try t.expect(far(chain.points[nth], place) < near);
        }
    }
}
