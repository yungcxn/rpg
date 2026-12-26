//! his blade kicked out of the turf: it turns high over him and comes down into his raised hand

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Apart = @import("Apart.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const cutlass_blade = @import("cutlass_blade.zig");
const Spine = @import("cutlass_blade/Spine.zig");
const sweep = @import("sweep.zig");

const FlungBlade = @This();

level: u2,
/// his feet, now
feet: [2]f64,
/// how it stood: its hilt from his feet, `up` minus, a mirrored him as if not; its angle
stood: [2]f64,
degrees: f64 = 99,
/// his raised hand from his feet as he catches it, a mirrored him as if not
hand: [2]f64 = .{ 9, -17 },
/// strip frames in the air, from the hip 3 a ball + 5, in the whirl 4 a beat + 8
frames: u32,
left: bool = false,

const caught_at = 305;
// px its middle is up at most, by level - 1
const heights = [3]f64{ 40, 44, 48 };
// its circle as the eye sees it
const flats = [3]f64{ 0.86, 0.84, 0.66 };
// degrees its point's way shows behind it
const rim = 105;

/// the ground under it, flat: a thin long shade whatever way it turns
pub fn shade(loose: *const FlungBlade, on: anytype, age: u32) void {
    if (age + 1 >= loose.frames) return;
    const pen = cyborg_ink.in_light(on, &.{});
    const share = cyborg_ink.float(age + 1) / cyborg_ink.float(loose.frames);
    const mirror: f64 = if (loose.left) -1 else 1;
    const middle = number.half_even(loose.feet[0] + loose.across(share) * mirror);
    const y = number.half_even(loose.feet[1] + 1);
    const half = cutlass_blade.lengths[loose.level - 1] * 0.5;
    for ([3]f64{ -1, 0, 1 }) |down| {
        var x = -number.half_even(half);
        while (x <= half) : (x += 1) {
            if (@abs(x) + 3 * @abs(down) < half) pen.put(middle + x, y + down, .green);
        }
    }
}

// px its middle is from him, a mirrored him as if not
fn across(loose: *const FlungBlade, share: f64) f64 {
    const half = cutlass_blade.lengths[loose.level - 1] * 0.5;
    const flat = flats[loose.level - 1];
    const from = loose.stood[0] + seen(loose.degrees, flat)[0] * half;
    const over_him = number.mix(from, 0, smooth((share - 0.28) * 3));
    const to = loose.hand[0] + seen(caught_at, flat)[0] * half;
    return number.mix(over_him, to, smooth((share - 0.5) * 2.5));
}

/// once round, twice when it has the time; it shines gold, over all
pub fn draw(loose: *const FlungBlade, pen: anytype, age: u32, t: u32) void {
    const steps = age + 1;
    if (steps >= loose.frames) return;
    const share = cyborg_ink.float(steps) / cyborg_ink.float(loose.frames);
    const half = cutlass_blade.lengths[loose.level - 1] * 0.5;
    const flat = flats[loose.level - 1];
    const around: f64 = if (loose.frames > 14) 2 else 1;
    const turned = loose.degrees +
        (caught_at - loose.degrees + 360 * around) * eased(share);

    const start = seen(loose.degrees, flat);
    const end = seen(caught_at, flat);
    const rises = number.mix(
        -loose.stood[1] - start[1] * half,
        heights[loose.level - 1],
        out(@min(1, share * 3.6)),
    );
    const lands = -loose.hand[1] - end[1] * half;
    const falls = number.power(1.5, @max(0, (share - 0.74) * (1.0 / 0.26)));
    const x = loose.across(share);
    const mirror: f64 = if (loose.left) -1 else 1;
    const middle: scraps_shape.Spot(@TypeOf(pen)) = .{ .pen = pen, .at = .{
        number.half_even(loose.feet[0] + x * mirror),
        number.half_even(loose.feet[1] - 1) - number.half_even(number.mix(rises, lands, falls)),
    } };
    loose.way(middle, turned, half, flat);

    const along = seen(turned, flat);
    const degrees = std.math.radiansToDegrees(trig.atan2(along[1], along[0]));
    cutlass_blade.draw(pen, .{
        .level = loose.level,
        .hand = .{
            middle.at[0] + number.half_even(-along[0] * half) * mirror,
            middle.at[1] + number.half_even(-along[1] * half),
        },
        .degrees = if (loose.left) 180 - degrees else degrees,
        .long = trig.hypot(along[0], along[1]),
        .left = loose.left,
        .golden = true,
        .t = t,
    });
}

// the way its point went: 2 px thick at the point, then 1, torn at its end
fn way(loose: *const FlungBlade, middle: anytype, turned: f64, half: f64, flat: f64) void {
    const spine = &Spine.of[loose.level - 1];
    const point = spine.samples[spine.count - 1].at;
    const tones = &sweep.tones[loose.level - 1];
    const mirror: f64 = if (loose.left) -1 else 1;
    var apart: Apart = undefined;
    const shape = apart.begin(middle.at, 52);
    const back: u32 = @intFromFloat(number.half_even(@min(rim, turned - loose.degrees)));
    for (0..back) |past| {
        const j = cyborg_ink.float(back - past);
        const along = seen(turned - j, flat);
        const long = trig.hypot(along[0], along[1]);
        const per = 1 / long;
        const e = j * (1.0 / @as(f64, rim));
        const whole = @trunc(turned - j);
        const seventeenth = whole - 17 * @floor(whole / 17);
        if (e > 0.62 and seventeenth < (e - 0.55) * 24) continue;
        const ahead = point[0] * long;
        const px = [2]f64{
            -along[0] * half + (ahead * along[0] - point[1] * along[1]) * per,
            -along[1] * half + (ahead * along[1] + point[1] * along[0]) * per,
        };
        const tone = @as(usize, @intFromBool(e >= 0.3)) + @intFromBool(e >= 0.6);
        shape.put(number.half_even(px[0]) * mirror, px[1], tones[tone]);
        if (e >= 0.55) continue;
        const inner = tones[if (e < 0.3) 1 else 2];
        shape.put(number.half_even(px[0] * 0.94) * mirror, px[1] * 0.94, inner);
    }
    apart.lay(middle.pen);
}

fn seen(degrees: f64, flat: f64) [2]f64 {
    const aim = std.math.degreesToRadians(degrees);
    return .{ trig.cos(aim), trig.sin(aim) * flat };
}

fn out(share: f64) f64 {
    const left_of = 1 - share;
    return 1 - left_of * left_of * left_of;
}

fn smooth(share: f64) f64 {
    const k = std.math.clamp(share, 0, 1);
    return k * k * (3 - 2 * k);
}

// how far round it is: as fast as the kick only after its first frames
fn eased(share: f64) f64 {
    const steps = 1024;
    const table = comptime table: {
        @setEvalBranchQuota(100_000);
        var all: [steps + 2]f64 = undefined;
        for (&all, 0..) |*value, i| {
            const k = @as(f64, i) / steps;
            value.* = (k - 0.05 * (1 - @exp(-12 * k))) / 0.95;
        }
        break :table all;
    };
    const place = share * steps;
    const cell: usize = @intFromFloat(place);
    return number.mix(table[cell], table[cell + 1], place - cyborg_ink.float(cell));
}

test "loose: every frame of it keeps the px compared with the picked strips' own drawing" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (1..4) |level| for ([_]bool{ false, true }) |left| for ([_]u32{ 8, 17 }) |frames| {
        const loose: FlungBlade = .{
            .level = @intCast(level),
            .feet = .{ 60.4, 70.2 },
            .stood = .{ -11, -13 - 2.5 * cyborg_ink.float(level) },
            .frames = frames,
            .left = left,
        };
        for (0..frames) |age| loose.draw(pen, @intCast(age), @intCast(age));
    };
    try std.testing.expectEqual(@as(u64, 17072691103106162068), sum);
}

test "loose: it ends with its hilt in his hand, over its height it never goes" {
    const t = std.testing;
    try t.expectApproxEqAbs(1, eased(1), 1e-2);
    const Box = struct {
        near: *f64,
        top: *f64,
        pub fn put(self: @This(), x: f64, y: f64, _: palette.Color) void {
            self.near.* = @min(self.near.*, @abs(x - 9) + @abs(y + 17));
            self.top.* = @min(self.top.*, y);
        }
    };
    for (1..4) |level| {
        const loose: FlungBlade = .{
            .level = @intCast(level),
            .feet = .{ 0, 0 },
            .stood = .{ -11, -18 },
            .frames = 26,
        };
        var near: f64 = 99;
        var top: f64 = 0;
        for (0..25) |age| {
            near = 99;
            loose.draw(Box{ .near = &near, .top = &top }, @intCast(age), 0);
        }
        try t.expect(near < 9);
        try t.expect(-top < heights[level - 1] + cutlass_blade.lengths[level - 1] * 0.5 + 12);
        near = 99;
        loose.draw(Box{ .near = &near, .top = &top }, 25, 0);
        try t.expectEqual(99, near);
    }
}
