//! the menu spots of the nodes, read at comptime from menu_spots.txt

const std = @import("std");
const nodes = @import("nodes.zig");

const Node = nodes.Node;

pub const Spot = struct {
    x: u16,
    y: u16,
    twig: []const [2]u16,
};

pub const spots = parse(@embedFile("menu_spots"));

fn parse(comptime text: []const u8) std.EnumArray(Node, Spot) {
    @setEvalBranchQuota(1_000_000);
    var out: std.EnumArray(Node, Spot) = .initUndefined();
    var seen: std.EnumSet(Node) = .empty;
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |line| {
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        const node = std.meta.stringToEnum(Node, words.next().?) orelse @compileError(line);
        _ = words.next().?;
        const x = std.fmt.parseInt(u16, words.next().?, 10) catch @compileError(line);
        const y = std.fmt.parseInt(u16, words.next().?, 10) catch @compileError(line);
        var twig: []const [2]u16 = &.{};
        while (words.next()) |pair| {
            const comma = std.mem.indexOfScalar(u8, pair, ',').?;
            const px = std.fmt.parseInt(u16, pair[0..comma], 10) catch @compileError(line);
            const py = std.fmt.parseInt(u16, pair[comma + 1 ..], 10) catch @compileError(line);
            twig = twig ++ [1][2]u16{.{ px, py }};
        }
        if (seen.contains(node)) @compileError("two spots for " ++ line);
        seen.insert(node);
        out.set(node, .{ .x = x, .y = y, .twig = twig });
    }
    if (seen.count() != std.enums.values(Node).len) @compileError("a node has no spot");
    return out;
}

test "every node has a spot inside the atlas, on its twig's end" {
    const art = @import("../art.zig");
    for (std.enums.values(Node)) |node| {
        const s = spots.get(node);
        try std.testing.expect(s.x < art.menu.w * 8 and s.y < art.menu.h);
        try std.testing.expect(s.twig.len >= 2);
        const end = s.twig[s.twig.len - 1];
        try std.testing.expectEqual([2]u16{ s.x, s.y }, end);
    }
}
