//! one dead arm of the hedge: rooted in the turf, its hand swings after where it wants to be

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const Scratch = @import("../../cyborg/Scratch.zig");
const Color = palette.Color;

/// px off the middle of the hedge, y down: where it grows out of the ground
root: [2]f64,
sleeve: Sleeve,
/// the side its thumb is on, 1 or -1
side: f64,
/// its own beat among the others
beat: f64,

at: Hand,
speed: Hand = .{ .x = 0, .y = 0, .angle = 0, .curl = 0, .elbow = 0 },
wants: Hand,
/// how hard it is drawn there a frame, and how much of its speed stays
pull: f64 = 0.3,
keep: f64 = 0.6,
/// px the hand wanders, how far its fingers open and shut by themselves
sway: f64 = 0,
grope: f64 = 0,
shivers: bool = false,
/// px it is drawn before what stands where it stands
before: f32 = 0,

const Arm = @This();

pub const Sleeve = enum { rag, coat, shirt };

/// px off the root, degrees (0 right, 90 down), 0 open to 1 a fist, the way the elbow goes -1 to 1
pub const Hand = struct { x: f64, y: f64, angle: f64, curl: f64, elbow: f64 };

/// frames its wandering takes to come round
pub const round = 150;
// upper and lower arm, px each; how far the hand can be from the root
const bone = 10.5;
const longest = 21;

pub fn tick(arm: *Arm) void {
    inline for (@typeInfo(Hand).@"struct".field_names) |name| {
        const at = &@field(arm.at, name);
        const speed = &@field(arm.speed, name);
        speed.* = (speed.* + (@field(arm.wants, name) - at.*) * arm.pull) * arm.keep;
        at.* += speed.*;
    }
}

/// there at once, at rest
pub fn jumps(arm: *Arm) void {
    arm.at = arm.wants;
    arm.speed = .{ .x = 0, .y = 0, .angle = 0, .curl = 0, .elbow = 0 };
}

fn turn_of(frame: u32) f64 {
    return std.math.tau * @as(f64, @floatFromInt(frame % round)) / round;
}

fn wrist(arm: *const Arm, frame: u32) [2]f64 {
    const far = trig.hypot(arm.at.x, arm.at.y);
    const share = if (far <= longest) 1 else longest / far;
    const now = turn_of(frame);
    const shiver: f64 = if (arm.shivers and frame % 2 == 1) 1 else 0;
    return .{
        arm.at.x * share + arm.sway * trig.sin(now * 4 + arm.beat) + shiver,
        arm.at.y * share + arm.sway * 0.6 * trig.sin(now * 3 + arm.beat * 2),
    };
}

/// the elbow between the root and `hand`
fn elbow_of(hand: [2]f64, bend: f64) [2]f64 {
    const over = 3 * @max(0, 1 - trig.hypot(hand[0], hand[1]) / 3);
    const to = [2]f64{ hand[0], hand[1] + over };
    const long = @max(0.1, trig.hypot(to[0], to[1]));
    const far = std.math.clamp(long, 0.1, 2 * bone - 0.1);
    const along = far / 2;
    const out = @sqrt(@max(0, bone * bone - along * along)) * bend;
    return .{
        to[0] / long * along - to[1] / long * out,
        to[1] / long * along + to[0] / long * out,
    };
}

const reach_px = longest + 14;

/// `middle`: the hedge's on the world
pub fn draw(arm: *const Arm, pen: anytype, scratch: *Scratch, middle: [2]f64, frame: u32) void {
    const hand = arm.wrist(frame);
    const elbow = elbow_of(hand, arm.at.elbow);
    const opens = 0.5 + 0.5 * trig.sin(turn_of(frame) * 6 + arm.beat * 3);
    const curl = std.math.clamp(arm.at.curl + arm.grope * opens, 0, 1);
    const foot = [2]f64{
        number.half_even(middle[0] + arm.root[0]),
        number.half_even(middle[1] + arm.root[1]),
    };
    scratch.begin(.{ -reach_px, -reach_px }, .{ 2 * reach_px + 1, 2 * reach_px + 1 });
    const on: Placed(@TypeOf(pen)) = .{ .pen = pen, .foot = foot };
    switch (arm.sleeve) {
        .rag => {
            lane(scratch, elbow, hand, 2.4, &.{ .snow, .sky });
            lay(scratch, on);
            lane(scratch, own_root, elbow, 2.6, &.{ .snow, .sky });
            const torn = mix(own_root, elbow, 0.55);
            lane(scratch, own_root, torn, 4, &.{ .wine, .wine, .ink });
            lay(scratch, on);
        },
        .coat, .shirt => {
            const cloth: []const Color = switch (arm.sleeve) {
                .coat => &.{ .navy, .ink, .ink },
                .shirt, .rag => &.{ .wine, .wine, .ink },
            };
            lane(scratch, elbow, hand, 2.4, &.{ .snow, .sky });
            lay(scratch, on);
            const lower = trig.hypot(hand[0] - elbow[0], hand[1] - elbow[1]);
            const long = if (lower == 0) 1 else lower;
            const hem = mix(elbow, hand, @min(0.45, 4 / long));
            const cuff = mix(elbow, hand, @min(0.62, 5.5 / long));
            lane(scratch, own_root, elbow, 4.4, cloth);
            lane(scratch, elbow, hem, 4, cloth);
            lane(scratch, hem, cuff, 4.6, &.{ .sand, .sand });
            lay(scratch, on);
        },
    }
    claw(scratch, hand, arm.at.angle, curl, arm.side);
    lay(scratch, on);
}

const own_root = [2]f64{ 0, 1 };

fn Placed(comptime Pen: type) type {
    return struct {
        pen: Pen,
        foot: [2]f64,

        pub fn put(placed: @This(), x: f64, y: f64, color: Color) void {
            placed.pen.put(placed.foot[0] + x, placed.foot[1] + y, color);
        }
    };
}

fn lay(scratch: *Scratch, on: anytype) void {
    scratch.lay_but(.ink, on, .ink, reach_px);
}

/// the torn turf it grows out of
pub fn hole(arm: *const Arm, pen: anytype, middle: [2]f64) void {
    const x = number.half_even(middle[0] + arm.root[0]);
    const y = number.half_even(middle[1] + arm.root[1] + 1);
    for (hole_px) |px| pen.put(x + px.x, y + px.y, px.color);
}

const HolePx = struct { x: f64, y: f64, color: Color };
const hole_px = blk: {
    var out: []const HolePx = &.{};
    for (0..5) |row| for (0..11) |column| {
        const x = @as(f64, @floatFromInt(column)) - 5;
        const y = @as(f64, @floatFromInt(row)) - 2;
        const far = (x / 4.6) * (x / 4.6) + (y / 1.8) * (y / 1.8);
        if (far >= 1.15) continue;
        out = out ++ .{HolePx{ .x = x, .y = y, .color = if (far < 0.7) .ink else .wine }};
    };
    break :blk out[0..out.len].*;
};

fn mix(a: [2]f64, b: [2]f64, share: f64) [2]f64 {
    return .{ number.mix(a[0], b[0], share), number.mix(a[1], b[1], share) };
}

/// a limb `wide` px across, `tones` from its lit side to the dark one
fn lane(scratch: *Scratch, a: [2]f64, b: [2]f64, wide: f64, tones: []const Color) void {
    const way = [2]f64{ b[0] - a[0], b[1] - a[1] };
    const long = trig.hypot(way[0], way[1]);
    const steps = @max(1, number.count_of(long * 2));
    const each = if (long == 0) 1 else long;
    var across = [2]f64{ -way[1] / each, way[0] / each };
    if (across[1] + across[0] * 0.6 < 0) across = .{ -across[0], -across[1] };
    const count: f64 = @floatFromInt(tones.len);
    for (tones, 0..) |tone, j| {
        const off = (@as(f64, @floatFromInt(j)) + 0.5) * wide / count - wide / 2;
        for (0..steps + 1) |step| {
            const at = mix(a, b, @as(f64, @floatFromInt(step)) / @as(f64, @floatFromInt(steps)));
            scratch.put(
                @floor(at[0] + across[0] * off + 0.5),
                @floor(at[1] + across[1] * off + 0.5),
                tone,
            );
        }
    }
}

fn stroke(scratch: *Scratch, a: [2]f64, b: [2]f64, color: Color) void {
    const steps = @max(1, number.count_of(trig.hypot(b[0] - a[0], b[1] - a[1]) * 2));
    for (0..steps + 1) |step| {
        const at = mix(a, b, @as(f64, @floatFromInt(step)) / @as(f64, @floatFromInt(steps)));
        scratch.put(at[0], at[1], color);
    }
}

fn polar(from: [2]f64, angle: f64, far: f64) [2]f64 {
    return .{ from[0] + trig.cos(angle) * far, from[1] + trig.sin(angle) * far };
}

/// three long fingers of bone, dark between them, and a thumb
fn claw(scratch: *Scratch, at: [2]f64, degrees: f64, curl: f64, side: f64) void {
    const aim = std.math.degreesToRadians(degrees);
    const palm: Palm = .{ .at = at, .along = .{ trig.cos(aim), trig.sin(aim) }, .side = side };
    for ([_]f64{ 0, 0.5, 1, 1.5, 2 }) |i| {
        const half: f64 = if (i > 0.6) 2 else 1.6;
        stroke(scratch, palm.point(i, -half), palm.point(i, half), .snow);
    }
    for ([_]f64{ -2, 0, 2 }, [_]f64{ 3.4, 4.6, 3.6 }) |j, whole| {
        const long = whole * (1 - 0.62 * curl);
        const first = aim + j * 0.13 * side + side * 0.5 * curl;
        const knuckle = palm.point(2, j);
        const middle = polar(knuckle, first, long * 0.55);
        stroke(scratch, knuckle, middle, .snow);
        const tip = polar(middle, first + side * (0.9 * curl + 0.28), long * 0.5);
        stroke(scratch, middle, tip, if (j < 2) .snow else .sky);
    }
    if (curl > 0.55) stroke(scratch, palm.point(2, -2), palm.point(2, 2), .sky);
    const thumb = aim + side * std.math.degreesToRadians(number.mix(60, 85, curl));
    const base = palm.point(0.4, 2);
    stroke(scratch, base, polar(base, thumb, 2.6), .sky);
}

const Palm = struct {
    at: [2]f64,
    along: [2]f64,
    side: f64,

    fn point(palm: Palm, i: f64, j: f64) [2]f64 {
        return .{
            palm.at[0] + palm.along[0] * i - palm.along[1] * palm.side * j,
            palm.at[1] + palm.along[1] * i + palm.along[0] * palm.side * j,
        };
    }
};

test "an arm goes after its hand and comes to rest there, a jump is there at once" {
    const t = std.testing;
    const there: Hand = .{ .x = 8, .y = -19, .angle = -65, .curl = 0.1, .elbow = 1 };
    var arm: Arm = .{
        .root = .{ -29, -14 },
        .sleeve = .coat,
        .side = 1,
        .beat = 5.6,
        .at = .{ .x = -19, .y = -8, .angle = 175, .curl = 0.3, .elbow = 1 },
        .wants = there,
    };
    arm.tick();
    try t.expect(arm.at.x > -19 and arm.at.x < 8);
    for (0..60) |_| arm.tick();
    try t.expectApproxEqAbs(there.angle, arm.at.angle, 0.01);
    arm.wants.x = -3;
    arm.jumps();
    try t.expectEqual(arm.wants, arm.at);
    arm.tick();
    try t.expectEqual(arm.wants, arm.at);
}
