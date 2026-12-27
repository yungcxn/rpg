//! a machine sound's line: its name, what holds for all of it, then its layers in words

const std = @import("std");

const Line = @This();

pub const blank = " \t\n";
pub const levels = 3;
/// what a loop's end shares with its start: no loop is shorter
pub const seam_ms = 120;

// `seconds` until 60 db down, `share` of it beside the dry sound, darker than `hz`
pub const Room = struct { seconds: f32, share: f32, hz: f32 };
pub const Echo = struct { ms: f32, again: f32, share: f32 };

// as written: a `!` ends the great one of its kind
label: []const u8,
layers: []const u8,
// 0: it ends by itself
loop_ms: f32 = 0,
db: f32 = 0,
semitones: f32 = 0,
// semitones a level goes down where the words write no level out
size: f32 = 3,
// 0 from one point, 1 the widest (audio/Width.zig)
wide: f32 = 0.45,
drive: f32 = 0,
// how far loud and quiet are drawn together, 1 all the way
glue: f32 = 0.3,
high_pass: f32 = 45,
low_pass: f32 = 0,
crush_hz: f32 = 0,
// a note: never another take
tuned: bool = false,
room: ?Room = null,
echo: ?Echo = null,

const Option = enum {
    db,
    st,
    size,
    wide,
    drive,
    glue,
    hp,
    lp,
    crush,
    tuned,
    room,
    echo,
    loop,
    until,
    gl,
    bend,
};

pub fn parse(text: []const u8) error{BadLine}!Line {
    const equals = std.mem.find(u8, text, " = ") orelse return error.BadLine;
    var head = std.mem.tokenizeAny(u8, text[0..equals], blank);
    var label = head.next() orelse return error.BadLine;
    const held = std.mem.eql(u8, label, "hold");
    if (held) label = head.next() orelse return error.BadLine;

    var line: Line = .{
        .label = label,
        .layers = std.mem.trim(u8, text[equals + 3 ..], blank),
        .db = if (held) -9 else 0,
    };
    while (head.next()) |word| {
        switch (std.meta.stringToEnum(Option, word) orelse return error.BadLine) {
            .db => line.db = try number(&head),
            .st => line.semitones = try number(&head),
            .size => line.size = try number(&head),
            .wide => line.wide = try number(&head),
            .drive => line.drive = try number(&head),
            .glue => line.glue = try number(&head),
            .hp => line.high_pass = try number(&head),
            .lp => line.low_pass = try number(&head),
            .crush => line.crush_hz = try number(&head),
            .loop => line.loop_ms = try number(&head),
            .tuned => line.tuned = true,
            .room => line.room = .{
                .seconds = try number(&head),
                .share = try number(&head),
                .hz = try number(&head),
            },
            .echo => line.echo = .{
                .ms = try number(&head),
                .again = try number(&head),
                .share = try number(&head),
            },
            // how a game plays a hold: what ends it, its loudness and its pitch on the way there
            .until, .gl, .bend => _ = head.next() orelse return error.BadLine,
        }
    }
    if (held != (line.loop_ms > 0) or line.layers.len == 0) return error.BadLine;
    if (held and line.loop_ms <= seam_ms) return error.BadLine;
    if (line.wide < 0 or line.wide > 1) return error.BadLine;
    return line;
}

fn number(words: *std.mem.TokenIterator(u8, .any)) error{BadLine}!f32 {
    const word = words.next() orelse return error.BadLine;
    return std.fmt.parseFloat(f32, word) catch error.BadLine;
}

/// the label as part of an id: "last!" is last_great, a hold ends in _hold
pub fn name(comptime line: Line) []const u8 {
    comptime {
        var out: []const u8 = "";
        for (line.label) |letter| out = out ++ switch (letter) {
            '!' => "_great",
            ':' => "_",
            else => .{letter},
        };
        return out ++ if (line.loop_ms > 0) "_hold" else "";
    }
}

/// a sound named by the words "@other" or "@other st 3": that one bent by semitones
const Other = struct { label: []const u8, semitones: f32 };

pub fn other(line: Line) error{BadLine}!?Other {
    if (line.layers[0] != '@') return null;
    var words = std.mem.tokenizeAny(u8, line.layers[1..], blank);
    const label = words.next() orelse return error.BadLine;
    const bend = words.next() orelse return .{ .label = label, .semitones = 0 };
    if (!std.mem.eql(u8, bend, "st")) return error.BadLine;
    const semitones = try number(&words);
    return if (words.next() == null) .{ .label = label, .semitones = semitones } else error.BadLine;
}

fn writes_levels(line: Line) bool {
    return std.mem.findScalar(u8, line.layers, '[') != null;
}

// a sound written as code takes its size from its numbers alone
fn grows(line: Line) bool {
    var asks = line.made();
    return !writes_levels(line) and asks.next() == null;
}

/// semitones level `level` lies off as made: where no level is written out the machine still
/// grows, deeper and longer
pub fn bent_by(line: Line, level: usize) f32 {
    const steps: f32 = @floatFromInt(level);
    return line.semitones + if (grows(line)) line.size * (1 - steps) else 0;
}

/// false: every level is the same sound, sample for sample
pub fn varies(line: Line) bool {
    if (writes_levels(line)) return true;
    if (grows(line) and line.size != 0 and line.loop_ms == 0) return true;
    var each: Layers = .init(line.layers, 0);
    while (each.parts.next()) |part| if (Layers.gate_of(part) != null) return true;
    return false;
}

/// the names of the sounds written as code its layers ask for, whatever their level
pub fn made(line: Line) Asks {
    return .{ .parts = std.mem.splitSequence(u8, line.layers, " + ") };
}

const Asks = struct {
    parts: std.mem.SplitIterator(u8, .sequence),

    pub fn next(self: *Asks) ?[]const u8 {
        while (self.parts.next()) |whole| {
            const part = std.mem.trim(u8, whole, blank);
            const plain = if (Layers.gate_of(part) == null) part else part[2..];
            var words = std.mem.tokenizeAny(u8, plain, blank);
            const source = words.next() orelse continue;
            if (std.mem.eql(u8, source, "made")) return words.next() orelse "";
        }
        return null;
    }
};

/// the words of one level with each "[x|y|z]" picked: x at level 0, the last where it names fewer
pub fn words_at(
    line: Line,
    gpa: std.mem.Allocator,
    level: usize,
) (std.mem.Allocator.Error || error{BadLine})![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    var rest = line.layers;
    while (std.mem.findScalar(u8, rest, '[')) |open| {
        try out.appendSlice(gpa, rest[0..open]);
        const close = std.mem.findScalar(u8, rest, ']') orelse return error.BadLine;
        if (close < open) return error.BadLine;
        var each = std.mem.splitScalar(u8, rest[open + 1 .. close], '|');
        var pick = each.first();
        for (0..level) |_| pick = each.next() orelse pick;
        try out.appendSlice(gpa, pick);
        rest = rest[close + 1 ..];
    }
    try out.appendSlice(gpa, rest);
    return out.items;
}

/// the layers of `words` that sound at a level: "2+ " before one from level 2 on, "2= " only there
pub const Layers = struct {
    parts: std.mem.SplitIterator(u8, .sequence),
    level: usize,

    const Gate = struct { level: usize, only: bool };

    pub fn init(words: []const u8, level: usize) Layers {
        return .{ .parts = std.mem.splitSequence(u8, words, " + "), .level = level };
    }

    pub fn next(self: *Layers) ?[]const u8 {
        while (self.parts.next()) |whole| {
            const part = std.mem.trim(u8, whole, blank);
            const gate = gate_of(whole) orelse return part;
            const sounds = if (gate.only) self.level == gate.level else self.level >= gate.level;
            if (sounds) return part[2..];
        }
        return null;
    }

    fn gate_of(whole: []const u8) ?Gate {
        const part = std.mem.trim(u8, whole, blank);
        if (part.len < 3 or part[0] < '1' or part[0] > '0' + levels) return null;
        if (part[1] != '+' and part[1] != '=') return null;
        return .{ .level = part[0] - '1', .only = part[1] == '=' };
    }
};

test "a line: its label, its options, its layers; a hold is one that loops" {
    const t = std.testing;
    const line: Line = try .parse("last! db 4 room .7 .18 4200 wide .2 = noise d 9\n + tri 90 d 4");
    try t.expectEqualStrings("last!", line.label);
    try t.expectEqual(4, line.db);
    try t.expectEqual(Room{ .seconds = 0.7, .share = 0.18, .hz = 4200 }, line.room.?);
    try t.expectEqual(0.2, line.wide);
    var each: Layers = .init(line.layers, 0);
    try t.expectEqualStrings("noise d 9", each.next().?);
    try t.expectEqualStrings("tri 90 d 4", each.next().?);
    try t.expectEqual(null, each.next());

    const hold: Line = try .parse("hold blow until sets,out loop 1080 bend 0>5 = noise");
    try t.expectEqual(1080, hold.loop_ms);
    try t.expectEqual(-9, hold.db);
}

test "a line is refused: no layers, an unknown word, a number missing, a loop that is no hold" {
    for ([_][]const u8{
        "hit1 db 0",
        "hit1 db 0 = ",
        "hit1 loud 3 = noise d 20",
        "hit1 db = noise d 20",
        "hit1 db loud = noise d 20",
        "hit1 wide 2 = noise d 20",
        "hit1 loop 900 = noise d 20",
        "hold spin until stop = noise d 20",
        "hold spin loop 90 = noise d 20",
    }) |text| try std.testing.expectError(error.BadLine, parse(text));
}

test "another sound bent: its label and semitones, anything after them refused" {
    const t = std.testing;
    const bent: Line = try .parse("let1 db -3 = @let3 st 5");
    try t.expectEqualStrings("let3", (try bent.other()).?.label);
    try t.expectEqual(5, (try bent.other()).?.semitones);
    try t.expectEqual(0, (try (try parse("hit2 = @hit1")).other()).?.semitones);
    try t.expectEqual(null, try (try parse("hit2 = noise d 9")).other());
    try t.expectError(error.BadLine, (try parse("hit2 = @hit1 st 5 db -2")).other());
    try t.expectError(error.BadLine, (try parse("hit2 = @hit1 up 5")).other());
}

test "levels: a pick each, layers that join later, else three semitones a level" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const written: Line = try .parse("hit1 = tri [90|80]>40 d 9 + 2+ arc 9 + 1= saw 7");
    for ([_][]const []const u8{
        &.{ "tri 90>40 d 9", " saw 7" },
        &.{ "tri 80>40 d 9", " arc 9" },
        &.{ "tri 80>40 d 9", " arc 9" },
    }, 0..) |wanted, level| {
        var each: Layers = .init(try written.words_at(gpa, level), level);
        for (wanted) |part| try t.expectEqualStrings(part, each.next().?);
        try t.expectEqual(null, each.next());
        try t.expectEqual(0, written.bent_by(level));
    }
    try t.expectError(error.BadLine, (try parse("hit1 = tri [90|80 d 9")).words_at(gpa, 0));

    const grown: Line = try .parse("hit1 st 1 = tri 90 d 9");
    for ([_]f32{ 4, 1, -2 }, 0..) |bent, level| try t.expectEqual(bent, grown.bent_by(level));
}

test "a line whose levels are all the same says so: no size, or a loop without words for levels" {
    const Row = struct { bool, []const u8 };
    for ([_]Row{
        .{ true, "hit1 = tri 90 d 9" },
        .{ false, "load1 size 0 = tri 90 d 9" },
        .{ true, "load1 size 0 = tri 90 d 9 + 3+ saw 40 1 0" },
        .{ false, "hold spin loop 900 = tri 90" },
        .{ true, "hold spin loop 900 = tri [90|80|70]" },
        .{ false, "hit1 = made shot 1.6 + noise d 9" },
        .{ true, "hit1 = made shot [1.6|2|3]" },
    }) |row| try std.testing.expectEqual(row[0], (try parse(row[1])).varies());
}

test "a line names every sound written as code it asks for, behind a level's sign too" {
    const t = std.testing;
    const line: Line = try .parse(
        "hit1 = made shot 2 + noise d 9\n + 3+made pour 9 + 2+ made toss",
    );
    var asks = line.made();
    for ([_][]const u8{ "shot", "pour", "toss" }) |asked|
        try t.expectEqualStrings(asked, asks.next().?);
    try t.expectEqual(null, asks.next());
    for (0..levels) |level| try t.expectEqual(0, line.bent_by(level));
}
