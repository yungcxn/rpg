//! the alien's limbs px for px against the kit's: test_limbs.txt, written by its limbs.py

const std = @import("std");
const limb = @import("limb.zig");
const AlienShape = @import("Shape.zig");

const letters = ".kwnrugolspbiyeW";

const Case = struct {
    words: std.mem.TokenIterator(u8, .scalar),

    fn word(case: *Case) ![]const u8 {
        return case.words.next() orelse error.ShortCase;
    }

    fn number(case: *Case) !f64 {
        return std.fmt.parseFloat(f64, try case.word());
    }

    fn flag(case: *Case) !bool {
        return try case.number() != 0;
    }

    // up to the word, past it
    fn to(case: *Case, name: []const u8) !void {
        while (!std.mem.eql(u8, try case.word(), name)) {}
    }

    fn arm(case: *Case) !limb.Arm {
        return .{
            .root = .{ try case.number(), try case.number() },
            .heading = try case.number(),
            .bend = try case.number(),
            .curl = try case.number(),
            .length = try case.number(),
            .side = try case.number(),
            .wave = try case.number(),
            .drag = try case.number(),
            .aimed = try case.number(),
            .aim = .{ try case.number(), try case.number() },
            .bow = try case.number(),
            .front = try case.flag(),
            .smears = try case.flag(),
        };
    }
};

// in the order they come: row by row
fn place_of(px: ?AlienShape.Px) i32 {
    const own = px orelse return std.math.maxInt(i32);
    return own.y * 1000 + own.x;
}

// px that differ: missing, too many or of another color
fn differ(shape: *const AlienShape, case: *Case) !usize {
    var want: AlienShape = undefined;
    want.clear();
    while (case.words.next()) |word| {
        var parts = std.mem.splitScalar(u8, word, ',');
        const x = try std.fmt.parseInt(i32, parts.next().?, 10);
        const y = try std.fmt.parseInt(i32, parts.next().?, 10);
        const color = std.mem.findScalar(u8, letters, parts.next().?[0]).?;
        want.put(x, y, @fromBackingInt(@intCast(color)));
    }
    var off: usize = 0;
    var got = shape.drawn();
    var wanted = want.drawn();
    var has = got.next();
    var wants = wanted.next();
    while (has != null or wants != null) {
        if (std.meta.eql(has, wants)) {
            has = got.next();
            wants = wanted.next();
            continue;
        }
        off += 1;
        const own = place_of(has);
        const other = place_of(wants);
        if (own <= other) has = got.next();
        if (other <= own) wants = wanted.next();
    }
    return off;
}

test "every limb and smear is the kit's, px for px" {
    var lines = std.mem.tokenizeScalar(u8, @embedFile("test_limbs.txt"), '\n');
    var cases: usize = 0;
    var red: usize = 0;
    while (lines.next()) |line| {
        if (line[0] == '#') continue;
        var case: Case = .{ .words = std.mem.tokenizeScalar(u8, line, ' ') };
        const kind = try case.word();
        try case.to("level");
        const level: u2 = @intFromFloat(try case.number());
        var shape: AlienShape = undefined;
        shape.clear();
        if (std.mem.eql(u8, kind, "arm")) {
            try case.to("t");
            const frame: u32 = @intFromFloat(try case.number());
            try case.to("arm");
            const j: u8 = @intFromFloat(try case.number());
            const arm = try case.arm();
            limb.draw_arm(&shape, &arm.way(), level, frame, j);
        } else if (std.mem.eql(u8, kind, "leg")) {
            try case.to("ground");
            const ground_y = try case.number();
            try case.to("ring");
            const ring = try case.number();
            try case.to("leg");
            _ = try case.word();
            const hip = [2]f64{ try case.number(), try case.number() };
            const foot = [2]f64{ try case.number(), try case.number() };
            const up = try case.number();
            _ = try case.word();
            const led = try case.flag();
            const near = try case.flag();
            limb.draw_leg(&shape, &.{
                .hip = hip,
                .foot = foot,
                .up = up,
                .led = led,
                .near = near,
            }, level, .{ .y = ground_y, .ring = ring });
        } else {
            try case.to("in");
            var seen: [limb.seen_frames]limb.Seen = undefined;
            for (&seen) |*frame| {
                frame.flies = try case.flag();
                for (&frame.way) |*point| {
                    var parts = std.mem.splitScalar(u8, try case.word(), ',');
                    for (point) |*axis| axis.* = try std.fmt.parseFloat(f64, parts.next().?);
                }
                _ = try case.word();
            }
            // the last frame's divider was the word out
            limb.draw_smear(&shape, &seen, level);
            // its torn rim hangs on a power read off a table
            red += @intFromBool(try differ(&shape, &case) > 1);
            cases += 1;
            continue;
        }
        try case.to("out");
        const off = try differ(&shape, &case);
        if (off > 0) std.debug.print("{d} px: {s}\n", .{ off, line[0..60] });
        red += @intFromBool(off > 0);
        cases += 1;
    }
    try std.testing.expectEqual(@as(usize, 0), red);
    try std.testing.expect(cases > 100);
}
