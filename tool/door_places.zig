//! build step: the numbers of the zombie's door (layout: src/game/art/form/zombie/door_places.zig)

// usage: door_places <out.bin> <doorslab_1.num.txt> .. <doorslab_3.num.txt> <doorfx_3.num.txt>
//        <doorfx_3.txt>: the last sheet's own frames, those with no fire have no numbers
const std = @import("std");
const blob = @import("blob");
const zombie_door = @import("zombie_door");

const files = zombie_door.sheets;
const Slab = zombie_door.Slab;
const Fire = zombie_door.Fire;

const Words = struct {
    words: std.mem.TokenIterator(u8, .scalar),

    fn word(self: *Words) ![]const u8 {
        return self.words.next() orelse error.ShortLine;
    }

    fn number(self: *Words) !f64 {
        return std.fmt.parseFloat(f64, try self.word());
    }

    fn pair(self: *Words, to_one: f64) ![2]i16 {
        const x = zombie_door.kept(try self.number(), to_one);
        return .{ x, zombie_door.kept(try self.number(), to_one) };
    }

    fn whether(self: *Words) !bool {
        return try self.number() != 0;
    }

    fn count(self: *Words) !u8 {
        return @intFromFloat(try self.number());
    }
};

/// the sheets one after the other; the last is no door, its frames have fires alone, `left` says
/// which it has
pub fn read(gpa: std.mem.Allocator, texts: [files][]const u8, left: []const u8) !zombie_door.Blob {
    var out: zombie_door.Blob = undefined;
    var slabs: std.ArrayList(Slab) = .empty;
    var fire_from: std.ArrayList(u16) = .empty;
    var fires: std.ArrayList(Fire) = .empty;
    for (texts[0 .. files - 1], 0..) |text, sheet| {
        out.from[sheet] = @intCast(fire_from.items.len);
        var last: []const u8 = "";
        var lines = std.mem.tokenizeScalar(u8, text, '\n');
        while (lines.next()) |line| {
            var words: Words = .{ .words = std.mem.tokenizeScalar(u8, line, ' ') };
            for (0..3) |_| _ = try words.word();
            const of = line[0..words.words.index];
            if (!std.mem.eql(u8, of, last)) {
                last = of;
                try fire_from.append(gpa, @intCast(fires.items.len));
                try slabs.append(gpa, undefined);
            }
            const what = try words.word();
            if (std.mem.eql(u8, what, "fire")) {
                try fires.append(gpa, try fire_of(&words, true));
                continue;
            }
            const slab = &slabs.items[slabs.items.len - 1];
            if (std.mem.eql(u8, what, "face")) {
                slab.front = try words.whether();
                slab.at = try words.pair(100);
                slab.along = try words.pair(10_000);
                slab.across = try words.pair(10_000);
                slab.over_him = try words.whether();
                if (words.words.next() != null) return error.LongLine;
            } else if (!std.mem.eql(u8, what, "shade")) return error.UnknownLine;
        }
    }
    out.from[files - 1] = @intCast(fire_from.items.len);
    var frames = std.mem.tokenizeScalar(u8, left, '\n');
    while (frames.next()) |frame| {
        // a picture of the sheet, no frame
        if (std.mem.startsWith(u8, frame, "body ")) continue;
        try fire_from.append(gpa, @intCast(fires.items.len));
        const of = frame[0..(std.mem.find(u8, frame, " ticks ") orelse return error.ShortLine)];
        var lines = std.mem.tokenizeScalar(u8, texts[files - 1], '\n');
        while (lines.next()) |line| {
            if (!std.mem.startsWith(u8, line, of) or line[of.len] != ' ') continue;
            var words: Words = .{ .words = std.mem.tokenizeScalar(u8, line[of.len..], ' ') };
            if (!std.mem.eql(u8, try words.word(), "fire")) return error.UnknownLine;
            try fires.append(gpa, try fire_of(&words, false));
        }
    }
    out.from[files] = @intCast(fire_from.items.len);
    try fire_from.append(gpa, @intCast(fires.items.len));
    out.slabs = slabs.items;
    out.fire_from = fire_from.items;
    out.fires = fires.items;
    return out;
}

// on the door it says which side it is on, on the ground which frames it burns
fn fire_of(words: *Words, on_door: bool) !Fire {
    var out: Fire = .{
        .at = try words.pair(10),
        .high = try words.count(),
        .seen = true,
        .over_him = false,
        .from = 0,
        .to = std.math.maxInt(u8),
    };
    if (on_door) {
        out.seen = try words.whether();
        out.over_him = try words.whether();
    } else if (words.words.peek() != null) {
        out.from = try words.count();
        out.to = try words.count();
    }
    return out;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(gpa);
    if (argv.len != 3 + files) return error.Usage;
    var texts: [files][]const u8 = undefined;
    for (&texts, argv[2..][0..files]) |*text, path| text.* = try whole(init, path);
    const left = try whole(init, argv[2 + files]);
    try blob.bake(gpa, init.io, argv[1], try read(gpa, texts, left));
}

fn whole(init: std.process.Init, path: []const u8) ![]const u8 {
    const gpa = init.arena.allocator();
    return std.Io.Dir.cwd().readFileAlloc(init.io, path, gpa, .unlimited);
}

test "door places: a frame's lines go together, its fires in one row" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const slab =
        \\idle down 0 face 1 13.45 -7.85 0.0000 -1.0000 0.9613 0.1654 1
        \\idle down 0 shade 2.5 8.9 26.5 13.0 26.5 13.0 2.5 8.9
        \\idle down 0 fire 4.0 -23.2 12 1 0
        \\idle down 1 face 0 1 2 0 -1 1 0 0
        \\idle down 1 shade 0 0 1 1 2 2 3 3
    ;
    var texts: [files][]const u8 = @splat(slab);
    texts[files - 1] = "fist down 0 fire -7 12 9\nburnt0 right 0 fire 1 2 9 3 40";
    const left =
        \\body 0 1 2 3 4
        \\fist down 0 ticks 2 at body:0,1,2
        \\crumb1 right 0 ticks 60 at body:0,1,2
        \\burnt0 right 0 ticks 112 at body:0,1,2
    ;
    const out = try read(arena.allocator(), texts, left);
    try t.expectEqual([_]u16{ 0, 2, 4, 6, 9 }, out.from);
    try t.expectEqual(6, out.slabs.len);
    try t.expectEqual([2]i16{ 1345, -785 }, out.slabs[0].at);
    try t.expectEqual([2]i16{ 9613, 1654 }, out.slabs[0].across);
    try t.expect(out.slabs[2].front and !out.slabs[3].front);
    // the crumb has none
    try t.expectEqual([_]u16{ 0, 1, 1, 2, 2, 3, 3, 4, 4, 5 }, out.fire_from[0..10].*);
    try t.expectEqual(40, out.fires[4].to);
    texts[0] = "idle down 0 face 1 13";
    try t.expectError(error.ShortLine, read(arena.allocator(), texts, left));
}
