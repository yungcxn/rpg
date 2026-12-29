//! who hangs on the zombie's gallows, by the pen: a man, a woman, a child, their rope and nooses

// the rule: agent/workfiles/art/zombie/gallows.py Hung.px, gallowsroom.py Line.draw; its cases:
// test_hanged.txt
const std = @import("std");
const trig = @import("engine:trig.zig");
const palette = @import("palette");
const number = @import("../../base/number.zig");
const zombie_pack = @import("pack.zig");
const ZombieShape = @import("Shape.zig");
const man = @import("hanged/man.zig");
const woman = @import("hanged/woman.zig");
const child = @import("hanged/child.zig");
pub const pen = @import("hanged/pen.zig");
pub const Seen = @import("hanged/Seen.zig");

const Color = palette.Color;
const levels = zombie_pack.levels;

/// px of rope each hangs by, places it is made of
pub const ropes = [levels]f64{ 13, 17, 23 };
pub const knots = [levels]u8{ 5, 7, 9 };

/// plain, darker, every third px of it
const hemp = [levels][3]Color{ pen.colors("sou"), pen.colors("sou"), pen.colors("uuw") };
/// px from its neck to the middle of its head
const heads_up = [levels]f64{ 4.8, 4.8, 4 };
/// from here on its mouth is open
const wakes_at = 0.45;

pub fn draw(out: *ZombieShape, level: u2, seen: *const Seen) void {
    const pictures = switch (level) {
        0, 1 => &man.heads,
        2 => &woman.heads,
        3 => &child.heads,
    };
    // what of her dress her hair falls over
    var dress: ZombieShape = undefined;
    switch (level) {
        0, 1 => man.draw(out, seen),
        2 => woman.draw(out, seen, &dress),
        3 => child.draw(out, seen),
    }
    // the head hangs to one side of the rope, the noose behind its ear
    const neck = seen.neck();
    const trunk = seen.trunk();
    const rope = seen.at[seen.knots - 1];
    const off = [2]f64{ rope[0] - neck[0], rope[1] - neck[1] };
    const gap = trig.hypot(off[0], off[1]);
    const long = if (gap == 0) 1 else gap;
    const up = [2]f64{
        number.mix(off[0] / long, -trunk.down[0], seen.leads),
        number.mix(off[1] / long, -trunk.down[1], seen.leads),
    };
    const deg = std.math.pi / 180.0;
    const angle = trig.atan2(up[0], -up[1]) + seen.faces * (24 - 18 * seen.awake) * deg;
    const far = heads_up[level - 1];
    const head = [2]f64{
        neck[0] + trig.sin(angle) * far + seen.faces * 0.6,
        neck[1] - trig.cos(angle) * far,
    };
    const degrees = number.half_even(angle / deg * (1 - 0.7 * seen.leads) / 15) * 15;
    if (level == 2) woman.hair_behind(out, seen, head, &dress);
    const picture = &pictures[@intFromBool(seen.awake > wakes_at)];
    pen.put_head(out, picture, head, degrees, seen.faces);
    if (level == 2) woman.hair_before(out, seen, head);
    knot(out, level, neck, seen.faces);
}

// the noose shut round its neck
fn knot(out: *ZombieShape, level: u2, neck: [2]f64, faces: f64) void {
    const tones = switch (level) {
        0...2 => pen.colors("so"),
        3 => pen.colors("uw"),
    };
    const x = number.half_even(neck[0]);
    const y = number.half_even(neck[1]);
    out.put_at(x - 1, y, tones[0]);
    out.put_at(x, y, tones[1]);
    out.put_at(x + 1, y, tones[0]);
    out.put_at(x - faces * 2, y - 1, tones[0]);
    out.put_at(x - faces * 2, y - 2, tones[1]);
    out.put_at(x - faces * 2, y, tones[1]);
}

/// a rope through `points`, in its line
pub fn draw_rope(out: *ZombieShape, level: u2, points: []const [2]f64) void {
    var part: ZombieShape = undefined;
    part.clear();
    pen.cord(&part, points, hemp[level - 1][0], hemp[level - 1][2]);
    pen.lay(out, &part);
}

/// the loop at the end of a rope with its knot; `open`: 0 shut, 1 wide
pub fn draw_loop(out: *ZombieShape, level: u2, points: []const [2]f64, open: f64) void {
    const tones = hemp[level - 1];
    const end = points[points.len - 1];
    const last = points[points.len - 2];
    const angle = trig.atan2(end[1] - last[1], end[0] - last[0]);
    const along = [2]f64{ trig.cos(angle), trig.sin(angle) };
    const wide = 1.4 + 2.8 * open;
    const high = 3.4;
    var part: ZombieShape = undefined;
    part.clear();
    const steps = 26;
    for (0..steps) |i| {
        const round = @as(f64, @floatFromInt(i)) / steps * std.math.tau;
        const u = 2 + high + trig.cos(round) * high;
        const v = trig.sin(round) * wide;
        part.put_at(
            end[0] + along[0] * u - along[1] * v,
            end[1] + along[1] * u + along[0] * v,
            if (i % 4 != 0) tones[0] else tones[1],
        );
    }
    for (0..3) |i| {
        const u: f64 = @floatFromInt(i);
        const x = number.half_even(end[0] + along[0] * u);
        const y = number.half_even(end[1] + along[1] * u);
        part.put_at(x, y, tones[2]);
        part.put_at(x + 1, y, tones[0]);
    }
    pen.lay(out, &part);
}

test {
    _ = woman;
    _ = @import("gibbet.zig");
    _ = @import("test_hanged.zig");
}
