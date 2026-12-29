//! build step: the zombie's own arm in numbers (layout: src/game/art/form/zombie/limb_places.zig)

// usage: limb_places <out.bin> <limb_1.num.txt> .. <limb_3.num.txt>
const std = @import("std");
const blob = @import("blob");
const zombie_limb = @import("zombie_limb");

const levels = zombie_limb.levels;
const Held = zombie_limb.Held;

/// a level's frames one after the other
pub fn read(gpa: std.mem.Allocator, texts: [levels][]const u8) !zombie_limb.Blob {
    var out: zombie_limb.Blob = undefined;
    var held: std.ArrayList(Held) = .empty;
    for (texts, 0..) |text, sheet| {
        out.from[sheet] = @intCast(held.items.len);
        var lines = std.mem.tokenizeScalar(u8, text, '\n');
        while (lines.next()) |line| try held.append(gpa, try frame(line));
    }
    out.from[levels] = @intCast(held.items.len);
    out.held = held.items;
    return out;
}

fn frame(line: []const u8) !Held {
    var words = std.mem.tokenizeScalar(u8, line, ' ');
    for (0..3) |_| _ = words.next() orelse return error.ShortLine;
    if (!std.mem.eql(u8, words.next() orelse return error.ShortLine, "limb")) {
        return error.UnknownLine;
    }
    var own: Held = .{
        .over_him = try number(&words) != 0,
        .degrees = zombie_limb.kept_degrees(try number(&words)),
        .to_right = try number(&words) > 0,
        .open = @intCast(zombie_limb.kept(try number(&words))),
        .joints = 0,
        .places = @splat(@splat(0)),
    };
    while (words.next()) |word| : (own.joints += 1) {
        if (own.joints == own.places.len) return error.LongLine;
        var parts = std.mem.splitScalar(u8, word, ',');
        for (&own.places[own.joints]) |*axis| {
            const part = parts.next() orelse return error.ShortLine;
            axis.* = zombie_limb.kept(try std.fmt.parseFloat(f64, part));
        }
    }
    if (own.joints < 2) return error.ShortLine;
    return own;
}

fn number(words: *std.mem.TokenIterator(u8, .scalar)) !f64 {
    return std.fmt.parseFloat(f64, words.next() orelse return error.ShortLine);
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(gpa);
    if (argv.len != 2 + levels) return error.Usage;
    var texts: [levels][]const u8 = undefined;
    for (&texts, argv[2..]) |*text, path| {
        text.* = try std.Io.Dir.cwd().readFileAlloc(init.io, path, gpa, .unlimited);
    }
    try blob.bake(gpa, init.io, argv[1], try read(gpa, texts));
}

test "limb places: a line is a frame, its joints from his hand on" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const text =
        \\idle down 0 limb 1 84.9 1 0.95 0.00,0.00,0.00 -3.17,2.44,8.57 -7.92,6.08,14.11
        \\idle down 1 limb 0 -185.3 -1 0.15 0.00,0.00,0.00 1.00,2.00,3.00
    ;
    var texts: [levels][]const u8 = @splat(text);
    const out = try read(arena.allocator(), texts);
    try t.expectEqual([_]u16{ 0, 2, 4, 6 }, out.from);
    try t.expect(out.held[0].over_him and out.held[0].to_right);
    try t.expectEqual(849, out.held[0].degrees);
    try t.expectEqual(3, out.held[0].joints);
    try t.expectEqual([3]i16{ -317, 244, 857 }, out.held[0].places[1]);
    try t.expect(!out.held[1].over_him and !out.held[1].to_right);
    try t.expectEqual(15, out.held[1].open);
    texts[1] = "idle down 0 limb 1 84.9 1 0.95 0,0,0";
    try t.expectError(error.ShortLine, read(arena.allocator(), texts));
}
