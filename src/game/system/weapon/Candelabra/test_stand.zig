//! the candelabra's swing against the kit's, frame by frame, and how it follows him

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const form_pack = @import("form_pack");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const zombie_lamp_places = @import("../../../art/form/zombie/lamp_places.zig");
const CandelabraStand = @import("Stand.zig");

const t = std.testing;
const Body = zombie_pack.Tables.Of(.candle);

fn told(level: u2, move: Body.Move, facing: form_pack.Facing, tick: u32) zombie_lamp_places.Told {
    const strip = Body.strip(move, 1, facing);
    const first = Body.strip(.idle, 1, .down).first;
    const nth = strip.first + zombie_pack.Tables.frame_at(strip, tick) - first;
    return zombie_lamp_places.told(level, nth);
}

fn seen(level: u2, move: Body.Move, facing: form_pack.Facing, tick: u32) CandelabraStand.Seen {
    return .{
        .told = told(level, move, facing, tick),
        .him = .{ 0, 0 },
        .dir = switch (facing) {
            .right => .right,
            .down => .down,
            .up => .up,
        },
        .strikes = true,
    };
}

test "stand: pushed it swings as the kit's does" {
    // a line: level, facing, move, frame : foot x,y tilt
    var lines = std.mem.tokenizeScalar(u8, @embedFile("test_stand.txt"), '\n');
    var stand: CandelabraStand = .{};
    var ticks: u32 = 0;
    var count: usize = 0;
    while (lines.next()) |line| {
        errdefer std.debug.print("M {s}\n", .{line});
        var words = std.mem.tokenizeAny(u8, line, " ,:");
        const level = try std.fmt.parseInt(u2, words.next().?, 10);
        const facing = std.meta.stringToEnum(form_pack.Facing, words.next().?).?;
        const move = std.meta.stringToEnum(Body.Move, words.next().?).?;
        const frame = try std.fmt.parseInt(u32, words.next().?, 10);
        if (frame == 0) {
            ticks = 0;
            stand.put(level, seen(level, .idle, facing, 0));
        }
        while (ticks < 2 * (frame + 1)) : (ticks += 1) stand.step(seen(level, move, facing, ticks));
        for (stand.foot) |px| {
            try t.expectApproxEqAbs(try std.fmt.parseFloat(f64, words.next().?), px, 0.01);
        }
        const tilt = try std.fmt.parseFloat(f64, words.next().?);
        try t.expectApproxEqAbs(tilt, stand.stands.tilt, 0.01);
        count += 1;
    }
    try t.expect(count > 60);
}

test "stand: he goes, its head lags; he turns, it comes round and stands at his other side" {
    const Dir = SheetStrip.Dir;
    var stand: CandelabraStand = .{};
    var now = seen(2, .walk, .right, 0);
    stand.put(2, now);
    for (0..12) |tick| {
        now = seen(2, .walk, .right, @intCast(tick));
        now.him[0] = @floatFromInt(tick);
        stand.step(now);
    }
    try t.expect(stand.stands.tilt < -0.5);
    for ([_]Dir{ .right, .down }, [_]Dir{ .left, .up }) |from, to| {
        stand.turns(now.him, from, to);
        const goal: [2]f64 = if (to == .left) .{ -16, -2 } else .{ 5, -9 };
        now.told.at = goal;
        now.told.held = true;
        now.dir = to;
        for (0..60) |_| {
            const was = stand.foot;
            stand.step(now);
            // never a jump
            try t.expect(@abs(stand.foot[0] - was[0]) < 4 and @abs(stand.foot[1] - was[1]) < 4);
        }
        try t.expectApproxEqAbs(now.him[0] + goal[0], stand.foot[0], 0.1);
        try t.expectApproxEqAbs(now.him[1] + goal[1], stand.foot[1], 0.1);
    }
}
