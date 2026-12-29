//! build step: the zombie's gallows in numbers (layout: src/game/art/form/zombie/gibbet_places.zig)

// usage: gibbet_places <out.bin> <gibbet.num.txt> <post_1.num.txt> .. <post_3.num.txt>
const std = @import("std");
const blob = @import("blob");
const zombie_gibbet = @import("zombie_gibbet");

const levels = zombie_gibbet.levels;
const Post = zombie_gibbet.Post;
const Words = std.mem.TokenIterator(u8, .scalar);

pub fn read(
    gpa: std.mem.Allocator,
    text: []const u8,
    firsts: [levels][]const u8,
) !zombie_gibbet.Blob {
    var frames: std.ArrayList([levels]Post) = .empty;
    var last: []const u8 = "";
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |line| {
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        for (0..3) |_| _ = words.next() orelse return error.ShortLine;
        const of = line[0..words.index];
        try next_is(&words, "post");
        const level = try std.fmt.parseInt(usize, words.next() orelse return error.ShortLine, 10);
        if (level < 1 or level > levels) return error.UnknownLevel;
        if (!std.mem.eql(u8, of, last)) {
            last = of;
            // a move a level has for itself has no other
            try frames.append(gpa, @splat(.{}));
        }
        frames.items[frames.items.len - 1][level - 1] = .{
            .upright = zombie_gibbet.kept(try number(&words)),
            .points = zombie_gibbet.kept_points(try number(&words)),
            .hold = zombie_gibbet.kept(try number(&words)),
            .at = .{
                zombie_gibbet.kept(try number(&words)),
                zombie_gibbet.kept(try number(&words)),
                zombie_gibbet.kept(try number(&words)),
            },
            .reel = zombie_gibbet.kept_reel(try number(&words)),
            .sag = zombie_gibbet.kept(try number(&words)),
            .side = @intFromFloat(try number(&words)),
        };
        if (words.next() != null) return error.LongLine;
    }
    var out: zombie_gibbet.Blob = .{ .frames = frames.items, .from = @splat(@splat(0)) };
    for (firsts, &out.from) |own, *from| try read_firsts(own, from);
    return out;
}

// `p<way> right 0 from <step>`
fn read_firsts(text: []const u8, from: *[zombie_gibbet.ways]i8) !void {
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |line| {
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        const name = words.next() orelse return error.ShortLine;
        const way = try std.fmt.parseInt(usize, name[1..], 10);
        if (way >= from.len) return error.UnknownWay;
        for (0..2) |_| _ = words.next() orelse return error.ShortLine;
        try next_is(&words, "from");
        from[way] = try std.fmt.parseInt(i8, words.next() orelse return error.ShortLine, 10);
    }
}

fn next_is(words: *Words, what: []const u8) !void {
    const word = words.next() orelse return error.ShortLine;
    if (!std.mem.eql(u8, word, what)) return error.UnknownLine;
}

fn number(words: *Words) !f64 {
    return std.fmt.parseFloat(f64, words.next() orelse return error.ShortLine);
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(gpa);
    if (argv.len != 3 + levels) return error.Usage;
    var texts: [1 + levels][]const u8 = undefined;
    for (&texts, argv[2..]) |*text, path| {
        text.* = try std.Io.Dir.cwd().readFileAlloc(init.io, path, gpa, .unlimited);
    }
    try blob.bake(gpa, init.io, argv[1], try read(gpa, texts[0], texts[1..].*));
}

test "gibbet places: a frame's levels go together, a way begins where its file says" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const text =
        \\idle1 down 0 post 1 66.00 128.00 13.00 -10.00 5.50 12.00 1.000 1.00 1
        \\light up 4 post 1 48.5 308.25 13.00 -10.00 5.50 12.00 1.000 1.00 -1
        \\light up 4 post 2 50 308.25 14.00 -10.00 5.50 12.00 0.720 0.00 0
    ;
    const firsts = "p0 right 0 from -13\np35 right 0 from 2\n";
    const out = try read(arena.allocator(), text, @splat(firsts));
    try t.expectEqual(2, out.frames.len);
    try t.expectEqual([3]i16{ -1000, 550, 1200 }, out.frames[0][0].at);
    try t.expectEqual(Post{}, out.frames[0][1]);
    try t.expectEqual(30825, out.frames[1][0].points);
    try t.expectEqual(-1, out.frames[1][0].side);
    try t.expectEqual(720, out.frames[1][1].reel);
    try t.expectEqual(-13, out.from[2][0]);
    try t.expectEqual(2, out.from[2][35]);
    const short = "idle1 down 0 post 1 66.00";
    try t.expectError(error.ShortLine, read(arena.allocator(), short, @splat(firsts)));
}
