//! the cutlass in his hand, by level: a brass basket; a notched back; a gold fuller and a hook

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const Slanted = @import("Slanted.zig");
const Spine = @import("cutlass_blade/Spine.zig");
const hilt = @import("cutlass_blade/hilt.zig");
const Color = palette.Color;

/// px from his hand to the point, by level - 1
pub const lengths = Spine.lengths;
/// as short as it looks at most, coming at the view
pub const shortest = 0.45;
/// how far a swing's lower half opens to the view: in a blow, in the throw and pulled out
pub const low = 0.28;
pub const low_throw = 1;

pub const Held = struct {
    level: u2,
    /// his sword hand, world px
    hand: [2]f64,
    /// 0 right, 90 down the screen
    degrees: f64,
    /// how long it looks along itself; looking right the marks have none: `seen`
    long: f64 = 1,
    /// his body is the mirrored one
    left: bool = false,
    /// the edge looks the other way round: the second and third light, pulled out of the turf
    turned: bool = false,
    /// the skull's gold in it: caught out of the air
    golden: bool = false,
    /// strip frames, any count
    t: u32 = 0,
    /// the last row of px over the ground, a world line; null: all is drawn
    floor: ?f64 = null,

    fn laid(blade: Held) Laid {
        const own = if (blade.left) 180 - blade.degrees else blade.degrees;
        // the strips draw no finer turn than this
        const aim = std.math.degreesToRadians(number.half_even(own * (1.0 / 1.5)) * 1.5);
        return .{
            .hand = .{ number.half_even(blade.hand[0]), number.half_even(blade.hand[1]) },
            .along = .{ trig.cos(aim), trig.sin(aim) },
            .side = if (blade.turned) -1 else 1,
            .mirror = if (blade.left) -1 else 1,
            .long = number.half_even(@max(shortest, blade.long) * 20) * (1.0 / 20.0),
        };
    }
};

const Laid = struct { hand: [2]f64, along: [2]f64, side: f64, mirror: f64, long: f64 };

/// looking to a side: how long it looks, out of the angle the marks give; `opens`: `low`,
/// `low_throw`
pub fn seen(degrees: f64, opens: f64) f64 {
    const aim = std.math.degreesToRadians(degrees);
    const down = trig.sin(aim);
    if (down <= 0) return 1;
    return @max(shortest, 1 / trig.hypot(trig.cos(aim), down / opens));
}

/// `far` 0 his hand, 1 the point: a place on the straight line between them, world px
pub fn point(blade: Held, far: f64) [2]f64 {
    const own = if (blade.left) 180 - blade.degrees else blade.degrees;
    const aim = std.math.degreesToRadians(own);
    const long = lengths[blade.level - 1] * @max(shortest, blade.long) * far;
    const mirror: f64 = if (blade.left) -1 else 1;
    return .{
        blade.hand[0] + trig.cos(aim) * long * mirror,
        blade.hand[1] + trig.sin(aim) * long,
    };
}

/// lit by the hour, but the light that runs in its gold
pub fn draw(pen: anytype, blade: Held) void {
    const laid = blade.laid();
    const spine = &Spine.of[blade.level - 1];
    const along = laid.along;
    const over = @min(-hilt.wide, spine.over);
    const under = @max(hilt.wide, spine.under);
    const ahead = (lengths[blade.level - 1] + 4) * laid.long;
    var from: [2]f64 = @splat(0);
    var to: [2]f64 = @splat(0);
    for ([2]f64{ -hilt.behind, ahead }) |u| for ([2]f64{ over, under }) |v| {
        const x = u * along[0] - v * laid.side * along[1];
        const y = u * along[1] + v * laid.side * along[0];
        from = .{ @min(from[0], @floor(x)), @min(from[1], @floor(y)) };
        to = .{ @max(to[0], @ceil(x)), @max(to[1], @ceil(y)) };
    };
    const left = if (laid.mirror < 0) -to[0] else from[0];
    var weave: Weave = undefined;
    weave.begin(
        .{ laid.hand[0] + left, laid.hand[1] + from[1] },
        .{ laid.hand[0] + left + to[0] - from[0], laid.hand[1] + to[1] },
    );

    const metal: Metal = .{ .level = blade.level, .golden = blade.golden, .flows = flow(blade.t) };
    const shortened = 1 / laid.long;
    const lies: Slanted = .{
        .along = along,
        .ends = .{ -hilt.behind, ahead },
        .sides = if (laid.side > 0) .{ over, under } else .{ -under, -over },
    };
    var y = from[1];
    while (y <= to[1]) : (y += 1) {
        const span = lies.row(y, .{ .from = from[0], .to = to[0] });
        var x = span.from;
        while (x <= span.to) : (x += 1) {
            const v = (y * along[0] - x * along[1]) * laid.side;
            if (v < over or v > under) continue;
            const flat = x * along[0] + y * along[1];
            if (flat < -hilt.behind or flat > ahead) continue;
            const u = if (flat < 0) flat else flat * shortened;
            const px = metal.at(spine, u, v) orelse continue;
            weave.put(laid.hand[0] + x * laid.mirror, laid.hand[1] + y, px.color, px.glows);
        }
    }
    const light = cyborg_ink.in_light(pen, &.{});
    weave.lay(light, pen, .ink, blade.floor orelse std.math.inf(f64));
}

// where the light in the gold is now, in shares of the blade
fn flow(t: u32) f64 {
    return cyborg_ink.float(t % 46) * (1.0 / 40.0);
}

const Metal = struct {
    level: u2,
    golden: bool,
    flows: f64,

    const Px = struct { color: Color, glows: bool = false };

    fn at(metal: Metal, spine: *const Spine, u: f64, v: f64) ?Px {
        if (u < 2.8 or (metal.level == 3 and u < 6 and @abs(v) > 4)) {
            if (hilt.at(metal.level, u, v)) |color| return .{ .color = color };
            if (u < 1) return null;
        }
        const near = spine.at(u, v) orelse return null;
        const w = near.across;
        const k = near.sample.share;
        const back = -near.sample.back + if (w < 0) near.sample.notch else 0;
        const edge = near.sample.edge;
        return switch (metal.level) {
            1 => .{ .color = plain(w, back, edge) },
            2 => .{ .color = notched(w, k, edge) },
            else => metal.gilded(w, k, back, edge),
        };
    }

    fn plain(w: f64, back: f64, edge: f64) Color {
        if (w > edge - 1.2) return .snow;
        return if (w > back + 1.1) .sky else .blue;
    }

    fn notched(w: f64, k: f64, edge: f64) Color {
        if (w > edge - 1.4) return .snow;
        if (@abs(w + 0.3) < 0.75 and k > 0.1 and k < 0.74) return .red;
        return if (w > -0.6) .sky else .blue;
    }

    fn gilded(metal: Metal, w: f64, k: f64, back: f64, edge: f64) Px {
        if (w > edge - 1.5) return .{ .color = .snow };
        if (@abs(w + 0.3) < 0.8 + 0.9 * k and k > 0.07 and k < 0.84) {
            const lit = @abs(k - metal.flows) < 0.05 or @abs(k - metal.flows + 0.5) < 0.03;
            if (metal.golden or lit) return .{ .color = .snow, .glows = true };
            return .{ .color = if (w < -0.1) .sand else .orange };
        }
        if (w > 0.8) return .{ .color = .sky };
        return .{ .color = if (w < back + 1.5) .navy else .blue };
    }
};

test "blade: it keeps the px compared with the picked strips' own drawing" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (1..4) |level| for (0..60) |i| draw(pen, .{
        .level = @intCast(level),
        .hand = .{ 9, -7 },
        .degrees = cyborg_ink.float(i) * 7 - 200,
        .long = 1 - cyborg_ink.float(i % 12) * 0.05,
        .left = i % 3 == 0,
        .turned = i % 2 == 0,
        .golden = i % 7 == 0,
        .t = @intCast(i),
        .floor = if (i % 5 == 0) 1 else null,
    });
    try std.testing.expectEqual(@as(u64, 15038209974891089421), sum);
}

test "blade: what comes at the view looks short, what stands or lies in the picture whole" {
    const t = std.testing;
    for ([_]f64{ -180, -90, -62, 0, 180 }) |degrees| {
        try t.expectApproxEqAbs(1, seen(degrees, low), 1e-6);
    }
    try t.expectEqual(shortest, seen(90, low));
    try t.expectApproxEqAbs(1, seen(90, low_throw), 1e-6);
    // the strip's own swing at 45 degrees
    const half = @sqrt(0.5);
    const turned = std.math.radiansToDegrees(std.math.atan2(@as(f64, low), 1));
    try t.expectApproxEqAbs(std.math.hypot(low * half, half), seen(turned, low), 1e-4);
}
