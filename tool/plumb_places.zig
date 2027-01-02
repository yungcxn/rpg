//! build step: Plumb's stone and splinters in numbers (src/game/art/form/alien/plumb_places.zig)

// usage: plumb_places <out.bin> <plumb_1.num.txt> .. <plumb_3.num.txt>
const std = @import("std");
const blob = @import("blob");
const alien_plumb = @import("alien_plumb");

const levels = alien_plumb.levels;
const Line = enum { stone, cord, glow, tie, needle, smear, streak, px };
// as form_pack has them
const Facing = enum { down, up, right };

const Words = struct {
    words: std.mem.TokenIterator(u8, .scalar),

    fn word(self: *Words) ![]const u8 {
        return self.words.next() orelse error.ShortLine;
    }

    fn scaled(self: *Words, comptime scale: f64) !i16 {
        return alien_plumb.kept(try std.fmt.parseFloat(f64, try self.word()), scale);
    }

    fn pair(self: *Words) ![2]i16 {
        const x = try self.scaled(10);
        return .{ x, try self.scaled(10) };
    }

    fn whole(self: *Words) !u8 {
        return std.fmt.parseInt(u8, try self.word(), 10);
    }

    fn skip(self: *Words, count: usize) !void {
        for (0..count) |_| _ = try self.word();
    }
};

const Rows = struct {
    clips: std.ArrayList(alien_plumb.Clip) = .empty,
    stones: std.ArrayList(alien_plumb.Stone) = .empty,
    lists: std.ArrayList(alien_plumb.Lists) = .empty,
    needles: std.ArrayList(alien_plumb.Needle) = .empty,
    glows: std.ArrayList(alien_plumb.Glow) = .empty,
    ties: std.ArrayList(alien_plumb.Tie) = .empty,

    fn opens(self: *Rows, gpa: std.mem.Allocator, of: [3][]const u8, level: u8) !void {
        const facing = std.meta.stringToEnum(Facing, of[1]) orelse return error.UnknownFacing;
        if (std.mem.eql(u8, of[2], "0")) {
            var clip: alien_plumb.Clip = .{
                .move = @splat(0),
                .level = level,
                .facing = @backingInt(facing),
                .first = @intCast(self.stones.items.len),
                .count = 0,
            };
            if (of[0].len >= clip.move.len) return error.LongName;
            @memcpy(clip.move[0..of[0].len], of[0]);
            try self.clips.append(gpa, clip);
        }
        if (self.clips.items.len == 0) return error.FrameOrder;
        const clip = &self.clips.items[self.clips.items.len - 1];
        if (try std.fmt.parseInt(u16, of[2], 10) != clip.count) return error.FrameOrder;
        clip.count += 1;
        try self.closes(gpa);
    }

    fn closes(self: *Rows, gpa: std.mem.Allocator) !void {
        try self.lists.append(gpa, .{
            .needles = @intCast(self.needles.items.len),
            .glows = @intCast(self.glows.items.len),
            .ties = @intCast(self.ties.items.len),
        });
    }

    fn read(self: *Rows, gpa: std.mem.Allocator, text: []const u8, level: u8) !void {
        var last: []const u8 = "";
        var lines = std.mem.tokenizeScalar(u8, text, '\n');
        while (lines.next()) |line| {
            var words: Words = .{ .words = std.mem.tokenizeScalar(u8, line, ' ') };
            const of = [3][]const u8{ try words.word(), try words.word(), try words.word() };
            const frame = line[0..words.words.index];
            const what = std.meta.stringToEnum(Line, try words.word()) orelse
                return error.UnknownLine;
            if (!std.mem.eql(u8, frame, last)) {
                // a frame opens with its stone
                if (what != .stone) return error.UnknownLine;
                last = frame;
                try self.opens(gpa, of, level);
            }
            try self.add(gpa, what, &words);
        }
    }

    fn add(self: *Rows, gpa: std.mem.Allocator, what: Line, words: *Words) !void {
        const first = self.lists.items[self.lists.items.len - 1];
        const stone = if (what == .stone) null else &self.stones.items[self.stones.items.len - 1];
        switch (what) {
            .stone => {
                const own: alien_plumb.Stone = .{
                    .at = try words.pair(),
                    .up = try words.scaled(10),
                    .angle = try words.scaled(10),
                    .gap = try words.scaled(100),
                    .squash = try words.scaled(100),
                    .lights = try words.whole() != 0,
                    .before = try words.whole() != 0,
                    .hand = undefined,
                    .sag = undefined,
                    .swings = false,
                };
                try self.stones.append(gpa, own);
            },
            .cord => {
                stone.?.hand = try words.pair();
                try words.skip(2);
                stone.?.sag = try words.scaled(10);
            },
            .glow => try self.glows.append(gpa, .{
                .from = try words.pair(),
                .to = try words.pair(),
                .out = try words.whole(),
            }),
            .tie => try self.ties.append(gpa, .{
                .from = try words.pair(),
                .to = try words.pair(),
            }),
            .needle => {
                const nth = try words.whole();
                if (nth != self.needles.items.len - first.needles) return error.NeedleOrder;
                try self.needles.append(gpa, .{
                    .at = try words.pair(),
                    .angle = try words.scaled(10),
                    .long = try words.scaled(10),
                    .broad = try words.scaled(10),
                    .spin = try words.scaled(10),
                    .before = try words.whole() != 0,
                    .streaks = false,
                });
            },
            .smear => stone.?.swings = true,
            .streak => {
                const nth = first.needles + try words.whole();
                if (nth >= self.needles.items.len) return error.NeedleOrder;
                self.needles.items[nth].streaks = true;
            },
            .px => {},
        }
    }

    fn blobbed(self: *const Rows) alien_plumb.Blob {
        return .{
            .clips = self.clips.items,
            .stones = self.stones.items,
            .lists = self.lists.items,
            .needles = self.needles.items,
            .glows = self.glows.items,
            .ties = self.ties.items,
        };
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(gpa);
    if (argv.len != 2 + levels) return error.Usage;
    var rows: Rows = .{};
    for (argv[2..], 1..) |path, level| {
        const text = try std.Io.Dir.cwd().readFileAlloc(init.io, path, gpa, .unlimited);
        try rows.read(gpa, text, @intCast(level));
    }
    try rows.closes(gpa);
    try blob.bake(gpa, init.io, argv[1], rows.blobbed());
}

test "plumb places: a frame's lines go together, what comes before its stone is refused" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var rows: Rows = .{};
    try rows.read(gpa,
        \\idle down 0 stone -19.999 0.001 51.221 260.78 1.8 1.00 0 1 60 2
        \\idle down 0 cord -13 -7.811 -18.237 -40.362 3
        \\idle down 0 glow -0.5 -32 -0.5 -23 2
        \\idle down 0 needle 0 -15 -26 314 8 3.4 116.00 0
        \\idle down 0 needle 1 -17 -17 292 13 4 324.00 1
        \\idle down 0 streak 1 1 2 3 4 5 6 7 8
        \\idle down 1 stone -19.999 0.001 51.331 260.831 1.8 1.00 1 0 61 2
        \\idle down 1 cord -13 -7.722 -18.246 -40.471 3
        \\idle down 1 smear 1 2 3 4
        \\idle down 1 px 808
    , 2);
    try rows.closes(gpa);
    const out = rows.blobbed();
    try t.expectEqual(1, out.clips.len);
    try t.expectEqual(2, out.clips[0].count);
    try t.expectEqual([2]i16{ -130, -78 }, out.stones[0].hand);
    try t.expect(out.stones[0].before and !out.stones[0].swings and out.stones[1].swings);
    try t.expect(!out.needles[0].streaks and out.needles[1].streaks);
    try t.expectEqual(2, out.lists[1].needles);
    try t.expectEqual(1, out.lists[2].glows);
    try t.expectError(error.UnknownLine, rows.read(gpa, "idle down 0 cord 1 2 3 4 5", 1));
}
