//! one arm of the deep out of the ground: seven joints that swing after their goals, the tip last

const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const canvas = @import("canvas.zig");
const pens = @import("pens.zig");
const pit = @import("kraken/pit.zig");
const skin = @import("kraken/skin.zig");

const knots = 7;
const Joints = [skin.pieces + 1]skin.Joint;

/// its angle at the hole, then how much it bends in each seventh of its length, degrees
const Goal = struct { angle: f64, bends: [knots]f64 };

pub const Pose = enum {
    /// drawn back before a blow or a grip
    rear,
    /// drawn back beside his swing, steeper
    swing,
    /// all its length along the grass
    down,
    /// round a small one
    grab,
    /// up with it
    high,
    /// low round a big one's shins
    legs,

    // it reaches for what is before it
    fn reaches(pose: Pose) bool {
        return switch (pose) {
            .down, .grab, .legs => true,
            .rear, .swing, .high => false,
        };
    }

    fn goal(pose: Pose) Goal {
        return switch (pose) {
            .rear => .{ .angle = -110, .bends = .{ -34, -22, 14, 60, 92, 120, 140 } },
            .swing => .{ .angle = -96, .bends = .{ -22, -14, 14, 50, 80, 110, 130 } },
            .down => .{ .angle = -58, .bends = .{ 50, 12, 2, -6, -10, 12, 60 } },
            .grab => .{ .angle = -66, .bends = .{ 40, 34, 8, 30, 74, 80, 84 } },
            .high => .{ .angle = -104, .bends = .{ -24, -4, 22, 48, 76, 82, 86 } },
            .legs => .{ .angle = -72, .bends = .{ 22, 46, 40, 20, 0, -20, -20 } },
        };
    }
};

/// its hole on the ground
at: [2]f64,
/// the side it bends and strikes to; a blow up or down the field lies along the field
look: [2]f64,
length: f64,
thick: f64,
/// where in its swaying it begins
phase: f64,
/// null: it sways
pose: ?Pose = null,
/// how fast it follows: .16 at rest, .42 a blow, .3 a grip, .15 lifting
stiff: f64 = 0.16,
/// it stays up; false: it sinks
stays: bool = true,
t: u32 = 0,
// 0 to 1: how much of it is out, how wide its hole stands
out: f64 = 0,
hole: f64 = 0,
sunk: bool = false,
angle: f64 = -90,
turn: f64 = 0,
// 0 to 1: it stands with its curl turned to a side, or lies along the field it strikes up or down
along: f64 = 0,
bends: [knots]f64 = .{ 0, 0, 20, 60, 120, 200, 260 },
speeds: [knots]f64 = @splat(0),

const Kraken = @This();

/// `size` 1.08 beside his swing, .8 under the spyglass, else 1
pub fn init(at: [2]f64, look: [2]f64, level: u2, size: f64, seed: u32) Kraken {
    const l = level - 1;
    const big = ([3]f64{ 0.66, 0.84, 1.02 })[l] * size;
    var rolls: number.Rolls = .init(seed);
    return .{
        .at = at,
        .look = look,
        .length = ([3]f64{ 50, 56, 64 })[l] * big,
        .thick = ([3]f64{ 4.2, 4.7, 5.3 })[l] * big,
        .phase = rolls.unit() * 6,
    };
}

pub fn take(arm: *Kraken, pose: ?Pose, stiff: f64) void {
    arm.pose = pose;
    arm.stiff = stiff;
}

/// it lets go of all and goes back into the ground
pub fn sink(arm: *Kraken) void {
    arm.pose = null;
    arm.stays = false;
}

/// nothing of it is left, not its hole either
pub fn over(arm: *const Kraken) bool {
    return arm.sunk and arm.hole <= 0;
}

/// a strip frame
pub fn step(arm: *Kraken) void {
    defer arm.t += 1;
    if (!arm.sunk) arm.hole = @min(1, arm.hole + 0.22);
    const wanted: f64 = if (arm.stays) 1 else 0;
    arm.out += std.math.clamp((wanted - arm.out) * 0.3, -0.09, 0.085);
    const goal = if (arm.pose) |pose| pose.goal() else arm.sway();
    const reaches = if (arm.pose) |pose| pose.reaches() else false;
    const follows: f64 = if (reaches) 0.45 else 0.14;
    arm.along += (@as(f64, @floatFromInt(@intFromBool(reaches))) - arm.along) * follows;
    arm.turn = arm.turn * 0.72 + (goal.angle - arm.angle) * arm.stiff;
    arm.angle += arm.turn;
    for (&arm.bends, &arm.speeds, goal.bends, 0..) |*bend, *speed, wants, knot| {
        const j = cyborg_ink.float(knot);
        speed.* = speed.* * (0.68 + 0.02 * j) + (wants - bend.*) * arm.stiff * (1 - 0.075 * j);
        bend.* += speed.*;
    }
    if (!arm.stays and arm.out < 0.05) {
        arm.sunk = true;
        arm.hole -= 0.09;
    }
}

fn sway(arm: *const Kraken) Goal {
    const t = cyborg_ink.float(arm.t) * 0.085 + arm.phase;
    return .{ .angle = -94 + 9 * trig.sin(t), .bends = .{
        -30 + 13 * trig.sin(t + 0.6),
        -14 + 15 * trig.sin(t),
        26 + 16 * trig.sin(t - 0.7),
        52 + 18 * trig.sin(t - 1.3),
        74 + 14 * trig.sin(t - 1.9),
        104,
        138,
    } };
}

const Line = struct { forward: f64, up: f64, aim: [2]f64 };

// its middle line as from the side it bends to
fn line(arm: *const Kraken, out: *[skin.pieces + 1]Line) void {
    const n: f64 = skin.pieces;
    const piece = arm.length * arm.out / n;
    var forward: f64 = 0;
    var up: f64 = 0;
    var angle = arm.angle;
    for (out, 0..) |*own, i| {
        const share = cyborg_ink.float(i) / n;
        const lies = if (i > 6) arm.thick * (1 - share) * 0.3 else -9;
        const before = std.math.degreesToRadians(angle);
        own.* = .{
            .forward = forward,
            .up = @max(up, lies),
            .aim = .{ trig.cos(before), trig.sin(before) },
        };
        const knot = share * knots;
        const j: usize = @min(knots - 1, @as(usize, @intFromFloat(knot)));
        const on = if (j < knots - 1) knot - cyborg_ink.float(j) else 0;
        const bend = number.mix(arm.bends[j], arm.bends[@min(knots - 1, j + 1)], on);
        angle += bend / n * knots;
        const after = std.math.degreesToRadians(angle);
        forward += trig.cos(after) * piece;
        up -= trig.sin(after) * piece;
    }
}

// a blow along the field: how much of its reach it lies down the screen or up it, and how much
// nearer to us its end is; up more of the one, less of the other: else it looks as short as it
// stood, and to stand still
const Laid = struct { reach: f64, nearer: f64 };
const down_field: Laid = .{ .reach = pitch, .nearer = 0.3 };
const up_field: Laid = .{ .reach = -0.85, .nearer = -0.08 };
// how we look down on it
const pitch = 0.6;
const upright = 0.8;
const aside = 0.25;
// as it stands: how much of its curl lies across the screen, and up or down it
const curls_aside = 0.95;
const curls_along = 0.25;

fn across_field(arm: *const Kraken) bool {
    return @abs(arm.look[1]) > @abs(arm.look[0]);
}

// set in place: 5 KB
fn joints(arm: *const Kraken, out: *Joints) void {
    var lines: [skin.pieces + 1]Line = undefined;
    arm.line(&lines);
    if (!arm.across_field()) {
        for (out, &lines) |*joint, *own| joint.* = .{
            .x = own.forward,
            .y = -own.up,
            .along = own.aim,
            .side = .{ -own.aim[1], own.aim[0] },
            .bare = 0,
            .seen = 1,
            .lies = 0,
            .ground = 0,
            .near = 1,
        };
        return;
    }
    const way: f64 = if (arm.look[1] < 0) -1 else 1;
    const laid = if (way < 0) up_field else down_field;
    const laid_down = arm.along;
    const reach = laid.reach * number.mix(curls_along, 1, laid_down);
    const across = number.mix(curls_aside, aside, laid_down) * arm.curl_side();
    const tall = number.mix(1, upright, laid_down);
    const above = pitch * laid_down;
    const ahead = way * laid_down;
    for (out, &lines) |*joint, *own| {
        const lies = own.forward * reach;
        const x = own.aim[0] * across;
        const y = own.aim[0] * reach + own.aim[1];
        const long = 1 / @max(0.05, trig.hypot(x, y));
        const along: [2]f64 = .{ x * long, y * long };
        // the side it bends to: before it as it stands, under it as it lies; we look down on it
        const bends: [2]f64 = .{
            -own.aim[1] * across,
            own.aim[0] * tall - own.aim[1] * above * ahead,
        };
        const beside = bends[1] * along[0] - bends[0] * along[1];
        const bare = -own.aim[1] * tall * ahead - own.aim[0] * above;
        const whole = 1 / @max(0.05, trig.hypot(beside, bare));
        const turned: f64 = if (beside < 0) -1 else 1;
        joint.* = .{
            .x = own.forward * across,
            .y = lies - own.up,
            .along = along,
            .side = .{ -along[1] * turned, along[0] * turned },
            .bare = bare * whole,
            .seen = @abs(beside) * whole,
            .lies = @abs(own.aim[0]) * laid_down,
            .ground = lies,
            .near = 1 + laid.nearer * laid_down * own.forward / arm.length,
        };
    }
}

// struck up or down the field some curl to the left, some to the right
fn curl_side(arm: *const Kraken) f64 {
    return if (arm.phase < 3) 1 else -1;
}

fn left(arm: *const Kraken) bool {
    return arm.look[0] < 0;
}

fn world(arm: *const Kraken, joint: skin.Joint) Hold {
    return .{
        .at = .{
            arm.at[0] + if (arm.left()) -joint.x else joint.x,
            arm.at[1] + joint.ground,
        },
        .up = joint.ground - joint.y,
    };
}

/// a place of it: on the field and over the ground
pub const Hold = struct { at: [2]f64, up: f64 };

/// near its end: where its blow lands
pub fn tip(arm: *const Kraken) Hold {
    var all: Joints = undefined;
    arm.joints(&all);
    return arm.world(all[46]);
}

/// where who it holds hangs: his middle there, .75 of his height less for his feet
pub fn middle(arm: *const Kraken) Hold {
    var all: Joints = undefined;
    arm.joints(&all);
    const last = all[38..];
    var sum: skin.Joint = last[0];
    for (last[1..]) |joint| {
        sum.x += joint.x;
        sum.y += joint.y;
        sum.ground += joint.ground;
    }
    const share = 1 / cyborg_ink.float(last.len);
    sum.x *= share;
    sum.y *= share;
    sum.ground *= share;
    return arm.world(sum);
}

/// its hole and what it shades, flat on the ground
pub fn draw_under(arm: *const Kraken, pen: anytype) void {
    if (arm.over()) return;
    pit.draw(pen, arm.at, (arm.thick + 6.5) * opened(arm.hole), arm.t);
    if (arm.out <= 0.04) return;
    const shade = scraps_shape.spot(cyborg_ink.in_shade(pen), .{ arm.at[0] + 2, arm.at[1] + 2 });
    const turn: f64 = if (arm.left()) -1 else 1;
    var i: usize = 4;
    var all: Joints = undefined;
    arm.joints(&all);
    while (i < all.len) : (i += 2) {
        const joint = &all[i];
        const x = number.half_even(joint.x * turn);
        const y = number.half_even(joint.ground + (joint.ground - joint.y) * 0.12);
        var b: f64 = -1;
        while (b <= 1) : (b += 1) {
            var a: f64 = -3;
            while (a <= 3) : (a += 1) shade.put(x + a, y + b, .green);
        }
    }
}

fn opened(share: f64) f64 {
    const own = std.math.clamp(share, 0, 1);
    return own * own * (3 - 2 * own);
}

/// the arm, water lapping round its root
pub fn draw(arm: *const Kraken, on: anytype) void {
    if (arm.out <= 0.04 or arm.over()) return;
    const at: [2]f64 = .{ number.half_even(arm.at[0]), number.half_even(arm.at[1] + 1) };
    const pen = pens.mirrored(cyborg_ink.in_light(on, &.{}), at[0], arm.left());
    var own: canvas.Of(192, 150) = undefined;
    own.begin(.{ -96, -98 });
    var all: Joints = undefined;
    arm.joints(&all);
    skin.draw(&own, .{
        .joints = &all,
        .out = arm.out,
        .length = arm.length,
        .thick = arm.thick,
        .way = if (arm.left()) -1 else 1,
    });
    own.lay(pen, .{ .at = at });
    arm.lap(cyborg_ink.in_light(on, &.{}), at);
}

fn lap(arm: *const Kraken, pen: anytype, at: [2]f64) void {
    const wide = arm.thick + 3;
    const per_px = 1 / wide;
    const runs: i32 = @intCast(arm.t / 3 % 5);
    var x = -number.half_even(wide);
    while (x <= number.half_even(wide)) : (x += 1) {
        const share = x * per_px;
        const y = at[1] + number.half_even(3.2 * @sqrt(@max(0, 1 - share * share)));
        const crest = @mod(@as(i32, @intFromFloat(x)) + runs, 5) < 2;
        pen.put(at[0] + x, y, if (crest) .snow else .sky);
        pen.put(at[0] + x, y + 1, .blue);
    }
}

test "kraken: rising, striking, gripping, sinking it keeps the strips' px, then it is gone" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (1..4) |level| for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |look| {
        var arm: Kraken = .init(.{ 120.3, 90.6 }, look, @intCast(level), 1, 3);
        for (0..120) |i| {
            switch (i) {
                24 => arm.take(.rear, 0.16),
                31 => arm.take(.down, 0.42),
                40 => arm.take(.grab, 0.3),
                48 => arm.take(.high, 0.15),
                60 => arm.take(null, 0.1),
                70 => arm.sink(),
                else => {},
            }
            arm.step();
            if (i % 5 != 0) continue;
            arm.draw_under(pen);
            arm.draw(pen);
        }
        try t.expect(arm.over());
    };
    try t.expectEqual(@as(u64, 17710130570216116847), sum);
}

test "kraken: its blow lies along the way it is struck, a held one hangs high" {
    const t = std.testing;
    for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |look| {
        var arm: Kraken = .init(.{ 100, 100 }, look, 3, 1, 3);
        for (0..30) |_| arm.step();
        arm.take(.high, 0.15);
        for (0..20) |_| arm.step();
        try t.expect(arm.middle().up > 18);
        arm.take(.rear, 0.16);
        for (0..7) |_| arm.step();
        arm.take(.down, 0.42);
        for (0..4) |_| arm.step();
        const end = arm.tip();
        const ahead = (end.at[0] - 100) * look[0] + (end.at[1] - 100) * look[1];
        try t.expect(ahead > 20);
        try t.expect(end.up < 12);
    }
}

test "kraken: up and down the field it stands with its curl to a side, some left, some right" {
    const t = std.testing;
    for ([_][2]f64{ .{ 0, 1 }, .{ 0, -1 } }) |look| {
        var sides: std.EnumSet(enum { left, right }) = .empty;
        for (0..8) |seed| {
            var arm: Kraken = .init(.{ 100, 100 }, look, 3, 1, @intCast(seed));
            for (0..30) |_| arm.step();
            arm.take(.rear, 0.16);
            for (0..10) |_| arm.step();
            var all: Joints = undefined;
            arm.joints(&all);
            var low: f64 = 0;
            var high: f64 = 0;
            for (&all) |*joint| {
                low = @min(low, joint.x);
                high = @max(high, joint.x);
            }
            try t.expect(high - low > 14);
            sides.insert(if (arm.curl_side() < 0) .left else .right);
        }
        try t.expect(sides.count() == 2);
    }
}
