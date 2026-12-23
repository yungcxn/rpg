//! the vampire's mist step as drawn: a wide dark river, a thin red ribbon in it, two eyes ahead

// take c (kb/design/forms.txt), drawn through a pen as ink.zig's fx, eight frames

const std = @import("std");
const palette = @import("palette");
const vampire_ink = @import("ink.zig");
const trig = @import("engine:trig.zig");

const float = vampire_ink.float;

pub const frames = 8;

/// a frame of the step: the share of the body kept, the cloud's half length, its height and the
/// share of it kept (none: no cloud), how far ahead of the feet it lies
pub const Beat = struct { body: f64, cloud: ?[3]f64 = null, ahead: f64 = 0 };
pub const beats = [frames]Beat{
    .{ .body = 1 },
    .{ .body = 0.65, .cloud = .{ 7, 3, 0.7 } },
    .{ .body = 0.25, .cloud = .{ 10, 6, 0.9 }, .ahead = 1 },
    .{ .body = 0, .cloud = .{ 13, 8, 1 } },
    .{ .body = 0, .cloud = .{ 13, 8, 1 } },
    .{ .body = 0.35, .cloud = .{ 11, 7, 0.9 }, .ahead = -2 },
    .{ .body = 0.8, .cloud = .{ 8, 3, 0.7 } },
    .{ .body = 1 },
};

/// the river's colors, heart to rim: by day and at dusk
pub const cold = [3]palette.Color{ .navy, .ink, .ink };
pub const dusk = [3]palette.Color{ .purple, .ink, .navy };

/// a dark cloud `w`, `h` px round (cx, cy), its rim uneven and thinned by the dither
pub fn cloud(
    pen: anytype,
    cx: f64,
    cy: f64,
    w: f64,
    h: f64,
    keep: f64,
    frame: usize,
    colors: [3]palette.Color,
) void {
    var y = @trunc(cy - h);
    const bottom = y + @trunc(h * 2) + 2;
    const left = @trunc(cx - w);
    const right = left + @trunc(w * 2) + 2;
    while (y < bottom) : (y += 1) {
        var x = left;
        while (x < right) : (x += 1) {
            const ex = (x - cx) / w;
            const ey = (y - cy) / h;
            const swirl = trig.sin(x * 0.9 + float(frame)) * trig.cos(y * 1.3 + float(frame) * 2);
            const e = ex * ex + ey * ey + 0.18 * swirl;
            if (e > 1) continue;
            if (e > 0.6 and !pen.kept(x, y, 0.8 - 0.3 * e)) continue;
            if (keep < 1.0 and !pen.kept(x + 1, y + 2, keep)) continue;
            const zone: usize = @as(usize, @intFromBool(e >= 0.3)) + @intFromBool(e >= 0.7);
            pen.put(x, y, colors[zone]);
        }
    }
}

const ribbon_steps = 28;

/// the blood ribbon from the river's tail to its head, waving across its way
pub fn ribbon(pen: anytype, tail: [2]f64, head: [2]f64, phase: f64, thick: f64) void {
    const upright = @abs(head[1] - tail[1]) > @abs(head[0] - tail[0]);
    for (0..ribbon_steps) |k| {
        const t = float(k) / float(ribbon_steps - 1);
        const wave = trig.sin(t * 9 + phase) * 2.2;
        const x = tail[0] + (head[0] - tail[0]) * t + if (upright) wave else 0;
        const y = tail[1] + (head[1] - tail[1]) * t + if (upright) 0 else wave;
        const swell = (1 - @abs(t - 0.5) * 2) * thick;
        vampire_ink.disc(pen, x, y, 0.8 + swell, palette.Color.red, 1.0);
    }
}

/// the two eyes looking out of the river
pub fn eyes(pen: anytype, x: f64, y: f64) void {
    for ([2]f64{ x, x + 4 }) |at| vampire_ink.disc(pen, at, y, 1.3, palette.Color.red, 1.0);
    for ([2]f64{ x, x + 4 }) |at| pen.put(at, y, .snow);
}

test "the beats: the body fades out and back, never without a cloud once it is gone" {
    for (beats) |beat| try std.testing.expect(beat.body == 1 or beat.cloud != null);
    try std.testing.expectEqual(@as(f64, 1), beats[0].body);
    try std.testing.expectEqual(@as(f64, 1), beats[frames - 1].body);
}
