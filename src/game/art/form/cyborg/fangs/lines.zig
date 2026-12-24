//! the spinner's ring, the line to a stuck fang and the furrow of what hangs on it

const std = @import("std");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const fang_blade = @import("fang_blade.zig");
const teeth = @import("teeth.zig");

/// one moment of the spinner; a strip's frame is the unit
pub const Ring = struct {
    at: [2]f64,
    // 0 for level 1
    level: usize,
    // the turns made before this one, its frame, its length, how far round he is by the clock
    turn: usize,
    age: usize,
    pace: usize,
    degrees: f64,
    slowing: bool = false,
    // the last turn: eaten as he stops
    last: bool = false,
    over: usize = 0,
    r: f64 = 21,
    ground: f64 = 56,
};

// a tap throws the ring wide, then back: 5 px, 0.72 of it left each frame
const tapped = blk: {
    @setEvalBranchQuota(100_000);
    var out: [24]f64 = undefined;
    for (&out, 0..) |*wide, age| wide.* = 5 * std.math.pow(f64, 0.72, @floatFromInt(age));
    break :blk out;
};

/// the light the two blades drag round him; `side`: behind his body, or before it
pub fn ring(pen: anytype, now: Ring, side: fang_blade.Side) void {
    const look = teeth.looks[now.level];
    const wide = if (now.slowing) 0 else tapped[@min(now.age, tapped.len - 1)];
    const r = now.r + wide + @min(3, cyborg_ink.float(now.turn));
    const span = @min(now.degrees + 50, if (now.pace < 5) @as(f64, 172) else 150);
    const eat = 0.3 * cyborg_ink.float(now.over) +
        if (now.last) 0.05 * cyborg_ink.float(now.age) else 0;
    const closed = now.level == 2 and now.pace < 5;
    // level 2: the two blades go round on two planes, a cross of rings
    const tilts: []const f64 = if (now.level == 1 and now.turn > 0) &.{ 15, -15 } else &.{5};
    const part = @min(1, cyborg_ink.float(now.age) / cyborg_ink.float(now.pace));
    for (0..2) |k| {
        // the second blade's light opens half a turn after the first
        if (k == 1 and now.degrees < 200) continue;
        const head = 90 - now.degrees + 180 * cyborg_ink.float(k);
        fang_blade.sweep(pen, .{
            .at = now.at,
            .rx = r,
            .ry = r * 0.4,
            .tilt = tilts[k % tilts.len],
            .a0 = head + span,
            .a1 = head,
            .thick = if (now.slowing) 6 else 10 - 3 * part,
            .eat = eat,
            .bands = look.bands,
            .side = side,
            .seed = k,
            .floor = now.ground + 1,
        });
        if (!closed) continue;
        for (0..4) |n| {
            const a = (head + 20 + 42 * cyborg_ink.float(n)) * std.math.pi / 180.0;
            if ((trig.sin(a) >= 0) != (side == .front)) continue;
            const root: [2]f64 = .{ trig.cos(a) * r, trig.sin(a) * r * 0.4 };
            const lean = trig.atan2(root[1] * 1.6, root[0]) * 180 / std.math.pi + 40;
            fang_blade.blade(pen, .{ now.at[0] + root[0], now.at[1] + root[1] }, lean, .{
                .len = 9 - cyborg_ink.float(n),
                .half = &.{ 2.8, 1.7, 0.5 },
                .ramp = &.{ .sand, .snow },
            });
        }
    }
}

/// the line of light from his hand to the fang in a foe; `t` in frames, `fresh`: just struck
pub fn leash(
    pen: anytype,
    from: [2]f64,
    to: [2]f64,
    slack: f64,
    t: usize,
    fresh: bool,
    look: teeth.Look,
) void {
    const long = @max(1, trig.hypot(to[0] - from[0], to[1] - from[1]));
    var d: f64 = 0;
    while (d <= long) : (d += 0.5) {
        const u = d / long;
        const x = from[0] + (to[0] - from[0]) * u;
        const y = from[1] + (to[1] - from[1]) * u + 4 * slack * u * (1 - u);
        const link = (@as(usize, @intFromFloat(d)) + t * 3) % 9;
        pen.put(x, y, if (link < 3) .snow else .pink);
        pen.put(x, y + 1, if (link < 3) look.bands[0] else .purple);
    }
    const deg = trig.atan2(from[1] - to[1], from[0] - to[0]) * 180 / std.math.pi;
    teeth.fang(pen, to, deg + 180, 0.7, 1, fresh, look);
}

const tooth_up = [_]f64{ 0.4, 0.8, 1, 1, 1, 0.95, 0.9, 0.8, 0.65, 0.5, 0.35, 0.2, 0.1 };

/// one px of the earth a dragged shell opened `age` frames ago; the level's own lies in it
pub fn furrow(
    on: anytype,
    x: f64,
    y: f64,
    age: f64,
    col: usize,
    way: f64,
    level: usize,
    seed: usize,
) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const closes = age / 38 + 0.35 * cyborg_ink.noise(col / 2, seed);
    if (closes >= 1) return;
    pen.put(x, y - 1, if (closes < 0.6) .wine else .rust);
    pen.put(x, y, if (closes < 0.75) .ink else .wine);
    if (closes < 0.8) pen.put(x, y + 1, if (col % 5 < 3) .rust else .wine);
    if (closes < 0.5 and col % 7 == 3) {
        pen.put(x, y - 2, .rust);
        pen.put(x + 1, y - 2, .orange);
    }
    if (level == 0) return;
    const glows: f64 = if (level == 1) 11 else 8;
    if (age < glows * (0.7 + 0.5 * cyborg_ink.noise(col, 4))) {
        const cold = teeth.looks[level].bands[0];
        on.put(x, y, if (age < glows * 0.4) .snow else cold);
    }
    if (level < 2 or col % 9 != 0 or age > 12) return;
    fang_blade.blade(on, .{ x, y }, -90 + 18 * way, .{
        .len = 7 * tooth_up[@intFromFloat(age)],
        .half = &.{ 1.7, 1.1, 0.5 },
        .ramp = if (age < 6) &.{ .sand, .snow } else &.{ .orange, .sand },
    });
}
