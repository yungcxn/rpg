//! the menu spots of the nodes: tools/spots.zig parses menu_spots.txt, the game reads its blob

const std = @import("std");
const blob = @import("blob");
const nodes = @import("nodes.zig");

const Node = nodes.Node;

pub const Spot = struct {
    x: u16,
    y: u16,
    twig: []const [2]u16,
};

pub const Spots = std.EnumArray(Node, Spot);

pub const spots: Spots = blk: {
    @setEvalBranchQuota(100_000);
    break :blk blob.read(Spots, @embedFile("spots"), null) catch |e|
        @compileError("spots.bin: " ++ @errorName(e) ++ ", rebuild tools/spots.zig");
};

/// tools/spots.zig runs it natively (at comptime it cost 0.56 s of every game compile)
pub fn parse(gpa: std.mem.Allocator, text: []const u8) !Spots {
    var out: Spots = .initUndefined();
    var seen: std.EnumSet(Node) = .empty;
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |line| {
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        const name = words.next() orelse fail("{s}", .{line});
        const node = std.meta.stringToEnum(Node, name) orelse fail("{s}", .{line});
        _ = words.next() orelse fail("{s}", .{line});
        const x = number(words.next() orelse fail("{s}", .{line}), line);
        const y = number(words.next() orelse fail("{s}", .{line}), line);
        var twig: std.ArrayList([2]u16) = .empty;
        while (words.next()) |pair| {
            const comma = std.mem.indexOfScalar(u8, pair, ',') orelse fail("{s}", .{line});
            const at = .{ number(pair[0..comma], line), number(pair[comma + 1 ..], line) };
            try twig.append(gpa, at);
        }
        if (seen.contains(node)) fail("two spots for {s}", .{line});
        seen.insert(node);
        out.set(node, .{ .x = x, .y = y, .twig = twig.items });
    }
    if (seen.count() != std.enums.values(Node).len) fail("a node has no spot", .{});
    return out;
}

fn number(word: []const u8, line: []const u8) u16 {
    return std.fmt.parseInt(u16, word, 10) catch fail("{s}", .{line});
}

/// a broken spots file: the spots tool's run fails with the message, so the build does
fn fail(comptime fmt: []const u8, args: anytype) noreturn {
    std.debug.print("menu_spots.txt: " ++ fmt ++ "\n", args);
    std.process.exit(1);
}
