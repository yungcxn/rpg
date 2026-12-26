//! what hangs on the anchor and runs off it: a weed, threads of water, the pool it stands in

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const soft = @import("../gun/piece/soft.zig");
const forged = @import("forged.zig");
const discs = @import("forged/discs.zig");
const Color = palette.Color;

/// right over the anchor. `lag`: px a frame its crown goes, half of it, late, -6 to 6: what hangs
/// swings after it; `t`: strip frames, any count
pub fn hangs(pen: anytype, anchor: forged.Anchor, lag: f64, t: u32) void {
    switch (anchor.level) {
        2 => weed(pen, anchor, lag, t),
        3 => threads(pen, anchor, lag, t),
        else => {},
    }
}

// green for itself, not the ground's
fn weed(pen: anytype, anchor: forged.Anchor, lag: f64, t: u32) void {
    const stock = discs.measures[1].stock * 0.8;
    const steep = @abs(trig.sin(std.math.degreesToRadians(anchor.turn.pitch)));
    const at = forged.point(anchor, 6, -stock * steep, -stock * (1 - steep));
    const top = at[1] - at[2];
    var weave: Weave = undefined;
    weave.begin(.{ at[0] - 36, top - 2 }, .{ at[0] + 36, top + 12 });
    const falls = 1 - @min(0.7, @abs(lag) * 0.16);
    for (0..10) |j| {
        const down = cyborg_ink.float(j);
        const k = down * 0.1;
        const y = top + down * falls;
        if (y > at[1] + 1) break;
        const sways = trig.sin(cyborg_ink.float(t) * 0.11 + down * 0.5) * 1.3 * k;
        const x = number.half_even(at[0] - lag * k * k * 5 + sways);
        weave.put(x, y, if (j % 3 != 0) .green else .navy, false);
        if (j % 3 == 1) weave.put(if (j % 2 == 1) x + 1 else x - 1, y, .green, false);
    }
    const light = cyborg_ink.in_light(pen, &.{});
    weave.lay(light, light, .ink, Weave.no_floor);
}

const drips = [_][3]f64{
    .{ 9, 0, -9 }, .{ 9, 0, 9 }, .{ 17, 13, 0 }, .{ 17, -13, 0 }, .{ 17, 2, 1 },
};

fn threads(on: anytype, anchor: forged.Anchor, lag: f64, t: u32) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const now: i32 = @intCast(t);
    for (drips, 0..) |place, i| {
        const own: i32 = @intCast(i);
        const at = forged.point(anchor, place[0], place[1], place[2]);
        const up = number.half_even(at[2]);
        for (0..number.count_of(up)) |row| {
            const j = cyborg_ink.float(row);
            const from = cyborg_ink.float(t) * 1.6 - cyborg_ink.float(i) * 5.3;
            const run = cyborg_ink.wrap(j - from, 11);
            if (run >= 6.5 - j * 0.1) continue;
            const crest = @mod(@as(i32, @intCast(row)) - now * 2 + own, 5) < 1;
            const thread: Color = if (row % 3 != 0) .sky else .blue;
            const x = at[0] - lag * number.power(1.5, j * (1.0 / 56.0)) * 8;
            const y = number.half_even(at[1] - up + j);
            pen.put(number.half_even(x), y, if (crest) .snow else thread);
        }
        // a ring where it falls
        const ring = (t + i * 3) % 8;
        if (up <= 2 or ring >= 3) continue;
        const x = number.half_even(at[0] - lag * number.power(1.5, up * (1.0 / 56.0)) * 8);
        const y = number.half_even(at[1] + 1);
        const out = cyborg_ink.float(ring) + 1;
        pen.put(x - out, y, .snow);
        pen.put(x + out, y, .snow);
        pen.put(x, y - 1, .snow);
    }
}

/// levels 2 and 3, flat on the grass under its crown: `full` 0 to 1, .06 more a frame it stands
pub fn puddle(on: anytype, crown: [2]f64, level: u2, full: f64, t: u32) void {
    if (full <= 0.05) return;
    const pen = cyborg_ink.in_light(on, &.{});
    const at: [2]f64 = .{ number.half_even(crown[0]), number.half_even(crown[1]) + 1 };
    const per = 1 / (full * @as(f64, if (level == 2) 11 else 16));
    const runs: i32 = @intCast(t / 8);
    const slow: i32 = @intCast(t / 10);
    // the row before and this one, by turns
    var rows: [2]Outs = undefined;
    far_out(&rows[1], at, -11, per);
    var b: i32 = -10;
    while (b <= 10) : (b += 1) {
        const own: usize = @intCast(b & 1);
        far_out(&rows[own], at, b, per);
        for (&rows[own], &rows[own ^ 1], 0..) |out, out_over, column| {
            if (out >= 1) continue;
            const a = @as(i32, @intCast(column)) - pool_half;
            const deep: Color = if (level == 3 and out < 0.6) .ink else .navy;
            var color = if (number.noise(@divFloor(a - slow, 5), b, 4) > 0.6) .blue else deep;
            if (number.noise(@divFloor(a + runs, 4), b, 3) > 0.93) color = .snow;
            // its far rim is lit
            if (out_over > 0.95) color = .sky;
            pen.put(at[0] + cyborg_ink.float(a), at[1] + cyborg_ink.float(b), color);
        }
    }
}

const pool_half = 26;
const Outs = [2 * pool_half + 1]f64;

// how far out of the pool each px of a row of it is, 1 its rim
fn far_out(row: *Outs, at: [2]f64, b: i32, per: f64) void {
    const down = cyborg_ink.float(b);
    var rim: soft.Row = .init(at[1] + down, 11);
    for (row, 0..) |*out, column| {
        const across = cyborg_ink.float(column) - pool_half;
        const torn = (rim.at(at[0] + across) - 0.5) * 0.7;
        out.* = trig.hypot(across, down * 2.5) * per + torn;
    }
}

test "wet: it keeps the px compared with the picked strips' own drawing, the first is dry" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (1..4) |level| for (0..20) |i| {
        const step = cyborg_ink.float(i);
        const anchor: forged.Anchor = .{
            .level = @intCast(level),
            .at = .{ 40, 60 },
            .up = 26,
            .turn = .{ .yaw = step * 18, .pitch = step * 4 - 90 },
        };
        hangs(pen, anchor, step * 0.6 - 6, @intCast(i));
        if (level > 1) puddle(pen, .{ 40, 60 }, anchor.level, step * 0.05, @intCast(i * 5));
        if (level == 1) try t.expectEqual(@as(u64, 0), sum);
    };
    try t.expectEqual(@as(u64, 4791181896337327480), sum);
}
