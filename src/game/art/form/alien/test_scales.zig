//! the Shard's scales as drawn px by px, against the cases of the picked scenes' own code

// test_scales.txt: a line a case, `<rule> <level> <key>=<value>.. px <x>,<y>,<wide>,<rows by />`
const std = @import("std");
const palette = @import("palette");
const form_pack = @import("form_pack");
const AlienShape = @import("Shape.zig");
const scales = @import("scales.zig");
const shoal = @import("shoal.zig");
const tail_blow = @import("tail_blow.zig");

const cases = @embedFile("test_scales.txt");

const Case = struct {
    level: u2,
    words: []const u8,
    px: []const u8,

    fn text(own: Case, key: []const u8) []const u8 {
        var words = std.mem.tokenizeScalar(u8, own.words, ' ');
        while (words.next()) |word| {
            const middle = std.mem.indexOfScalar(u8, word, '=') orelse continue;
            if (std.mem.eql(u8, word[0..middle], key)) return word[middle + 1 ..];
        }
        unreachable;
    }

    fn value(own: Case, key: []const u8) f64 {
        return std.fmt.parseFloat(f64, own.text(key)) catch unreachable;
    }

    fn facing(own: Case) form_pack.Facing {
        return std.meta.stringToEnum(form_pack.Facing, own.text("facing")).?;
    }

    /// how many px of `shape` are not as the case has them
    fn off(own: Case, shape: *const AlienShape) !usize {
        var parts = std.mem.splitScalar(u8, own.px, ',');
        const left = try std.fmt.parseInt(i32, parts.next().?, 10);
        const top = try std.fmt.parseInt(i32, parts.next().?, 10);
        _ = parts.next();
        var wanted: usize = 0;
        var met: usize = 0;
        var wrong: usize = 0;
        var rows = std.mem.splitScalar(u8, parts.next().?, '/');
        var y = top;
        while (rows.next()) |row| : (y += 1) for (row, 0..) |letter, column| {
            if (letter == '.') continue;
            wanted += 1;
            const shown = shape.at(left + @as(i32, @intCast(column)), y);
            if (shown != .clear) met += 1;
            if (shown != color_of(letter)) wrong += 1;
        };
        var all: usize = 0;
        var each = shape.drawn();
        while (each.next()) |_| all += 1;
        return wrong + all - met;
    }
};

fn color_of(letter: u8) palette.Color {
    return switch (letter) {
        'k' => .ink,
        'n' => .navy,
        'b' => .blue,
        'y' => .sky,
        'W' => .snow,
        'g' => .green,
        else => unreachable,
    };
}

/// every case of `rule`; how many px it may miss in one of them
fn holds(
    comptime rule: []const u8,
    most: usize,
    comptime draw: fn (Case, *AlienShape, *AlienShape) anyerror!void,
) !void {
    var shape: AlienShape = undefined;
    var other: AlienShape = undefined;
    var lines = std.mem.tokenizeScalar(u8, cases, '\n');
    var count: usize = 0;
    var worst: usize = 0;
    while (lines.next()) |line| {
        if (!std.mem.startsWith(u8, line, rule ++ " ")) continue;
        const px_at = std.mem.indexOf(u8, line, " px ").?;
        const own: Case = .{
            .level = try std.fmt.parseInt(u2, line[rule.len + 1 ..][0..1], 10),
            .words = line[rule.len + 3 .. px_at],
            .px = line[px_at + 4 ..],
        };
        shape.clear();
        other.clear();
        try draw(own, &shape, &other);
        const off = try own.off(&shape);
        if (off > most) std.debug.print("{s}: {s} off {d}\n", .{ rule, own.words, off });
        worst = @max(worst, off);
        count += 1;
    }
    try std.testing.expect(count > 3);
    try std.testing.expect(worst <= most);
}

test "shard pen: one scale as the scenes draw it" {
    try holds("scale", 0, struct {
        fn draw(own: Case, shape: *AlienShape, _: *AlienShape) !void {
            scales.scale(shape, .{
                .at = .{ own.value("x"), own.value("y") },
                .angle = own.value("angle"),
                .long = own.value("length"),
                .turn = own.value("turn"),
                .wide = own.value("width"),
            });
            shape.outline(.ink);
        }
    }.draw);
}

test "shard pen: the smear of a blow" {
    try holds("smear", 48, struct {
        fn draw(own: Case, shape: *AlienShape, other: *AlienShape) !void {
            var way: [scales.smear_places]scales.Blade = undefined;
            var count: usize = 0;
            var places = std.mem.splitScalar(u8, own.text("way"), ';');
            while (places.next()) |place| : (count += 1) {
                var values: [5]f64 = undefined;
                var words = std.mem.splitScalar(u8, place, ',');
                for (&values) |*value| value.* = try std.fmt.parseFloat(f64, words.next().?);
                way[count] = .{
                    .root = values[0..2].*,
                    .angle = values[2],
                    .long = values[3],
                    .strikes = values[4] > 0,
                };
            }
            const down = own.facing() == .down;
            const from = own.value("from");
            scales.smear(shape, other, way[0..count], own.level, from, own.value("t"), down);
        }
    }.draw);
}

test "shard pen: a shape in reserve swims round him" {
    try holds("school", 60, struct {
        fn draw(own: Case, shape: *AlienShape, _: *AlienShape) !void {
            const school: scales.School = .{
                .place = own.value("j") * std.math.pi,
                .clock = own.value("t"),
                .level = own.level,
            };
            try std.testing.expectEqual(own.value("before") > 0, school.before());
            scales.school(shape, school);
        }
    }.draw);
}

test "shard pen: the loose scales of the last level swim round him" {
    try holds("swim", 0, struct {
        fn draw(own: Case, shape: *AlienShape, other: *AlienShape) !void {
            const pose: shoal.Pose = .{
                .lean = own.value("lean"),
                .sink = own.value("sink"),
                .drag = own.value("drag"),
                .away = own.value("away"),
                .hand = .{ own.value("handx"), own.value("handy") },
                .head = .{ own.value("headx"), own.value("heady") },
            };
            const before = std.mem.eql(u8, own.text("lay"), "over");
            const under, const over = if (before) .{ other, shape } else .{ shape, other };
            shoal.swim(under, over, own.facing(), &pose, own.value("t"));
        }
    }.draw);
}

test "shard pen: the blow behind him goes the way the scenes have it" {
    const t = std.testing;
    var lines = std.mem.tokenizeScalar(u8, cases, '\n');
    var count: usize = 0;
    while (lines.next()) |line| {
        if (!std.mem.startsWith(u8, line, "behind ")) continue;
        const own: Case = .{ .level = 3, .words = line[9..], .px = "" };
        const frame: usize = @intFromFloat(own.value("i"));
        const facing = own.facing();
        const far = tail_blow.strikes_far.get(facing);
        const now = tail_blow.place(frame, facing, .{ 10, -8 }, far);
        var at = std.mem.splitScalar(u8, own.text("at"), ',');
        for (now.at) |value| {
            const wanted = try std.fmt.parseFloat(f64, at.next().?);
            try t.expectApproxEqAbs(wanted, value, 0.06);
        }
        try t.expectApproxEqAbs(own.value("closed"), now.there, 0.006);
        if (own.value("strikes") > 0) try t.expect(frame >= tail_blow.strikes_at);
        count += 1;
    }
    try t.expectEqual(3 * tail_blow.frames, count);
}

test "shard pen: the scales that fly after the blow behind him" {
    try holds("streak", 6, struct {
        fn draw(own: Case, shape: *AlienShape, _: *AlienShape) !void {
            const frame: usize = @intFromFloat(own.value("i"));
            const facing = own.facing();
            const far = tail_blow.strikes_far.get(facing);
            const now = tail_blow.place(frame, facing, .{ 10, -8 }, far);
            tail_blow.streak(shape, frame, facing, now.at);
        }
    }.draw);
}
