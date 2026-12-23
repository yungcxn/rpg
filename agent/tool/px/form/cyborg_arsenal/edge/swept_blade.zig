//! the blade smeared along its own swing, from the fist to the tip; it hangs on as the moon

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cutout = @import("cutout.zig");

const float = kit.float;
/// the grass line: a blade that goes on under it is in the earth
pub const floor = kit.ground - 1;

pub const Swing = struct {
    // his fist, the middle of the swing
    hand: [2]f64,
    // degrees, from where the blade came to where it is
    from: f64,
    to: f64,
    // px from the fist to the rim
    reach: f64,
    // px the moon is wide where it is fattest
    thick: f64,
    // before him on the grass a round swing is seen this flat
    flat: f64 = 0.3,
    // and this tall over him
    rise: f64 = 1,
    // px from its middle the light begins: a swing round his body leaves him free
    root: f64 = 4,
    side: Side = .all,
    // 0: the blade still moves, one body from the fist to the tip
    age: usize,
    life: usize,
    // the share of the swing already gone at its tail
    tail: f64 = 0,
    // the blade is stuck and the light hangs on it: frames since the last bite
    held: ?usize = null,
    // only its first horn: too short a piece for more
    single: bool = false,
    seed: usize = 1,
};

pub const Side = enum { all, front, back };

// one horn of it: how far out it runs (a share of the reach) at its tail and at the blade, where
// it starts along the swing, how wide it is
const Horn = struct { tail: f64, front: f64, starts: f64 = 0, wide: f64 = 1 };

// by level: one | a second one crosses it | a claw of three
const horns = [3][]const Horn{
    &.{.{ .tail = 1, .front = 1 }},
    &.{
        .{ .tail = 1, .front = 1 },
        .{ .tail = 1.26, .front = 0.84, .starts = 0.16, .wide = 0.5 },
    },
    &.{
        .{ .tail = 1.08, .front = 1 },
        .{ .tail = 0.82, .front = 0.86, .starts = 0.2, .wide = 0.62 },
        .{ .tail = 0.56, .front = 0.74, .starts = 0.38, .wide = 0.5 },
    },
};

const belly = 0.66;

fn width(share: f64) f64 {
    const u = if (share < belly) share / belly / 2 else 0.5 + (share - belly) / (1 - belly) / 2;
    return std.math.pow(f64, @sin(u * std.math.pi), 1.1);
}

pub fn draw(c: Canvas, layer: Canvas, level: usize, swing: Swing) void {
    if (swing.age >= swing.life) return;
    paint(layer, level, swing, floor);
    kit.lay(c, layer, cutout.ramps[level][3], floor);
}

/// on a layer others draw on too: its edge comes when that one is laid
pub fn paint(layer: Canvas, level: usize, swing: Swing, lowest: f64) void {
    const span = swing.to - swing.from;
    const way: f64 = if (span < 0) -1 else 1;
    for (0..layer.h) |y| {
        if (float(y) > lowest) break;
        const dy = float(y) - swing.hand[1];
        switch (swing.side) {
            .all => {},
            .front => if (dy < 0) continue,
            .back => if (dy >= 0) continue,
        }
        for (0..layer.w) |x| {
            const dx = float(x) - swing.hand[0];
            const high = dy / if (dy > 0) swing.flat else swing.rise;
            const far = std.math.hypot(dx, high);
            const angle = std.math.radiansToDegrees(std.math.atan2(high, dx));
            const along = @mod((angle - swing.from) * way + 20, 360) - 20;
            const share = along / @abs(span);
            if (share < 0 or share > 1) continue;
            const tone = tone_at(level, swing, share, far) orelse continue;
            layer.put(float(x), float(y), tone);
        }
    }
}

fn tone_at(level: usize, swing: Swing, share: f64, far: f64) ?kit.Color {
    const ramp = cutout.ramps[level];
    const old = float(swing.age) / float(@max(1, swing.life - 1));
    // it is eaten from the tail, slow at first
    const eaten = swing.tail + if (swing.age < 2) 0 else (1 - swing.tail) * old * old;
    // each bite lights it again
    const dimmed = if (swing.held) |held| 0.2 * float(@min(held, 3)) else old;
    var found: ?kit.Color = null;
    for (horns[level][0..if (swing.single) 1 else horns[level].len]) |horn| {
        const starts = @max(horn.starts, eaten);
        if (share < starts) continue;
        const own = (share - horn.starts) / (1 - horn.starts);
        const rim = swing.reach * (horn.tail + (horn.front - horn.tail) * own);
        var wide = swing.thick * horn.wide * width(own);
        // the eaten end is a point again
        if (eaten > 0) wide = @min(wide, (share - eaten) * swing.reach * 1.1);
        const moves = swing.age == 0 and swing.held == null;
        if (moves) wide = @max(wide, (rim - swing.root) * std.math.pow(f64, own, 1.8));
        const deep = rim - far;
        if (wide < 0.8 or deep < 0 or deep > wide) continue;
        const tone = if (moves) moving(ramp, swing, own, deep) else hung(ramp, dimmed, deep, wide);
        if (tone == ramp[0]) return tone;
        found = found orelse tone;
    }
    return found;
}

// streaks that lie along the swing, each fades out behind the blade at its own place
fn moving(ramp: [4]kit.Color, swing: Swing, own: f64, deep: f64) kit.Color {
    if (deep < 1.2) return ramp[0];
    const lane: usize = @intFromFloat(deep / 1.5);
    const reaches = 0.3 + 0.5 * kit.noise(lane + swing.seed, 9);
    if (own > reaches + 0.25) return ramp[0];
    return if (own > reaches) ramp[1] else ramp[2];
}

fn hung(ramp: [4]kit.Color, old: f64, deep: f64, wide: f64) kit.Color {
    const white = @max(0, 0.62 - 0.8 * old);
    if (deep < 1 or deep < wide * white) return ramp[0];
    return if (deep < wide * (white + 0.36)) ramp[1] else ramp[2];
}
