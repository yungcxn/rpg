//! the swivel gun itself, at any angle and any seen length, its loads as bands on it

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const number = @import("../../../base/number.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const Px = @import("barrel/Px.zig");
const Plating = @import("barrel/Plating.zig");
const Bronze = @import("barrel/Bronze.zig");
const Croc = @import("barrel/Croc.zig");
const ends = @import("barrel/ends.zig");
const BarrelSum = @import("barrel/BarrelSum.zig");
const Color = palette.Color;

/// px from his hand to the mouth, by level - 1
pub const lengths = [3]f64{ 15, 27, 35 };
/// px along it where a load's band begins, by level - 1
pub const spots = [3][]const f64{ &.{8.5}, &.{ 8, 14 }, &.{ 3, 8.5, 14 } };
/// how long a new band is white, strip frames
pub const fresh_frames = 4;

// at this length it points at the eye, on its way from down to up the screen or back
const end_on = 0.27;
// past this it lies the other way round: turned over, or its handles would hang
const turned_over = -0.17;

/// `u` px along it from his sword hand, `v` across, up is minus: a point of it
pub const Gun = struct {
    level: u2,
    /// his sword hand on it, world px
    hand: [2]f64,
    /// 0 right, 90 down the screen, as player/form/pirate.zig gives it
    degrees: f64,
    /// how long it looks along itself: its width stays
    long: f64 = 1,
    /// his body is the mirrored one
    left: bool = false,
    loads: u2 = 0,
    /// the last band is under `fresh_frames` old
    fresh: bool = false,
    /// how wide level 3's jaws stand, `jaws_at`
    jaws: f64 = 0,
    /// 0 to 1.5: the match burns, the seams light up
    glow: f64 = 0,
    /// strip frames, any count
    t: u32 = 0,
    /// the world's line he stands on: nothing of it goes into the ground; null: all is drawn
    soles: ?f64 = null,
    /// level 3's tail behind his hand: off where it would lie over his coat, the gun carried
    /// before him to a side
    tail: bool = true,
    /// px of it seen behind his hand: up the field no more than hangs beside his coat
    rear: f64 = std.math.inf(f64),
    /// its handles under it: the leap to a side
    hangs: bool = false,

    pub fn length(gun: Gun) f64 {
        return lengths[gun.level - 1];
    }

    /// the last row of px over the ground
    pub fn floor(gun: Gun) f64 {
        const soles = gun.soles orelse return std.math.inf(f64);
        // on its mouth it stands in the turf, a px of it more is under the grass
        const stands = gun.degrees == 90 and gun.long == 1;
        return number.half_even(soles) + @as(f64, if (stands) 1 else 2);
    }

    fn at_eye(gun: Gun) bool {
        return gun.long < end_on;
    }

    fn laid(gun: Gun) Laid {
        const degrees = if (gun.at_eye()) 90 else gun.degrees;
        const own = if (gun.left) 180 - degrees else degrees;
        const aim = std.math.degreesToRadians(own);
        const along: [2]f64 = .{ trig.cos(aim), trig.sin(aim) };
        return .{
            .hand = .{ number.half_even(gun.hand[0]), number.half_even(gun.hand[1]) },
            .along = along,
            .side = if (along[0] < turned_over) -1 else 1,
            .mirror = if (gun.left) -1 else 1,
        };
    }
};

// how it lies as if he faced right: `side` -1 turned over
const Laid = struct { hand: [2]f64, along: [2]f64, side: f64, mirror: f64 };

/// a point of it in world px as it is drawn, `v` up is minus
pub fn point(gun: Gun, u: f64, v: f64) [2]f64 {
    const laid = gun.laid();
    const far = u * gun.long;
    const across = v * laid.side;
    return .{
        laid.hand[0] + (laid.along[0] * far - laid.along[1] * across) * laid.mirror,
        laid.hand[1] + laid.along[1] * far + laid.along[0] * across,
    };
}

pub fn mouth(gun: Gun) [2]f64 {
    return point(gun, gun.length(), 0);
}

/// what holds the jaws of level 3 open: how wide, for how many frames, frames since it began
pub const Bite = struct { wide: f64 = 1.3, held: u32, since: u32 };

/// a shot throws them open, then they fall shut; else they breathe
pub fn jaws_at(t: u32, bite: ?Bite) f64 {
    const breath = 0.12 + 0.1 * trig.sin(cyborg_ink.float(t) * 0.13);
    const shot = bite orelse return breath;
    const shut = 0.1;
    if (shot.since < shot.held) return shot.wide + (shut - shot.wide) * eased(shot.since + 1);
    const top = shot.wide + (shut - shot.wide) * eased(shot.held);
    return shut + (top - shut) * eased(shot.since - shot.held + 1);
}

// what is left of a way after so many frames, each takes 0.55 of it
fn eased(frames: u32) f64 {
    const left = comptime left: {
        var out: [12]f64 = undefined;
        for (&out, 0..) |*share, i| share.* = std.math.pow(f64, 0.45, i);
        out[out.len - 1] = 0;
        break :left out;
    };
    return left[@min(frames, left.len - 1)];
}

/// lit by the hour, but its fire, its hot seams and a new band
pub fn draw(pen: anytype, gun: Gun) void {
    var weave: Weave = undefined;
    const laid = gun.laid();
    const cut: Cut(@TypeOf(pen)) = .{
        .pen = pen,
        .laid = laid,
        .behind = if (gun.level == 3 and !gun.tail) 8 else std.math.inf(f64),
        .wide = if (gun.at_eye()) 6 else std.math.inf(f64),
    };
    const floor = gun.floor();
    switch (gun.level) {
        1 => weave_in(&weave, gun, laid, Plating.of(gun)),
        2 => weave_in(&weave, gun, laid, Bronze.of(gun)),
        else => weave_in(&weave, gun, laid, Croc.of(gun)),
    }
    weave.lay(cut.in_light(&.{}), cut, .ink, floor);
    ends.draw(pen, &weave, .{
        .level = gun.level,
        .hand = laid.hand,
        .mouth = laid.hand[1] + gun.length() * gun.long,
        .long = gun.long,
        .mirror = laid.mirror,
        .shown = seen_end(gun),
    }, floor);
}

// up and down the field it is so short that a round end of it shows
fn seen_end(gun: Gun) ends.Shown {
    if (gun.at_eye()) return .eye;
    if (gun.long < 0.4 and gun.degrees < -45) return .butt;
    return if (gun.long <= 0.44 and gun.degrees >= 45) .mouth else .none;
}

fn weave_in(weave: *Weave, gun: Gun, laid: Laid, metal: anytype) void {
    const room = metal.room();
    const along = laid.along;
    const over, const under = if (laid.side > 0)
        .{ room.over, room.under }
    else
        .{ -room.under, -room.over };
    var low: [2]f64 = @splat(0);
    var high: [2]f64 = @splat(0);
    const behind = @max(room.behind, -gun.rear / gun.long);
    for ([2]f64{ behind * gun.long, room.ahead * gun.long }) |u|
        for ([2]f64{ over, under }) |v| {
            const x = u * along[0] - v * along[1];
            const y = u * along[1] + v * along[0];
            low = .{ @min(low[0], @floor(x)), @min(low[1], @floor(y)) };
            high = .{ @max(high[0], @ceil(x)), @max(high[1], @ceil(y)) };
        };
    const left = if (laid.mirror < 0) -high[0] else low[0];
    weave.begin(
        .{ laid.hand[0] + left, laid.hand[1] + low[1] },
        .{ laid.hand[0] + left + high[0] - low[0], laid.hand[1] + high[1] },
    );
    const shortened = 1 / gun.long;
    var y = low[1];
    while (y <= high[1]) : (y += 1) {
        var x = low[0];
        while (x <= high[0]) : (x += 1) {
            const v = -x * along[1] + y * along[0];
            if (v < over or v > under) continue;
            const u = (x * along[0] + y * along[1]) * shortened;
            if (u < behind or u > room.ahead) continue;
            const px = metal.at(u, v * laid.side) orelse continue;
            weave.put(laid.hand[0] + x * laid.mirror, laid.hand[1] + y, px.color, px.glows);
        }
    }
}

// a pen that leaves out what lies `behind` his hand and what is as far as `wide` to its sides
fn Cut(comptime Pen: type) type {
    return struct {
        pen: Pen,
        laid: Laid,
        behind: f64,
        wide: f64,

        const Self = @This();

        pub fn put(self: Self, x: f64, y: f64, color: Color) void {
            const across = (x - self.laid.hand[0]) * self.laid.mirror;
            const down = y - self.laid.hand[1];
            if (@abs(across) >= self.wide) return;
            if (across * self.laid.along[0] + down * self.laid.along[1] <= -self.behind) return;
            self.pen.put(x, y, color);
        }

        pub fn in_light(self: Self, burning: []const Color) Self {
            var out = self;
            out.pen = cyborg_ink.in_light(self.pen, burning);
            return out;
        }
    };
}

/// its loads while he stands on it: a ring each round the barrel, the last one alight
pub fn collars(pen: anytype, gun: Gun) void {
    const wide = ([3]f64{ 5.2, 6.4, 7 })[gun.level - 1];
    const tones = [3][3]Color{
        .{ .snow, .snow, .sky }, .{ .sky, .blue, .navy }, .{ .red, .red, .wine },
    };
    const laid = gun.laid();
    const light = cyborg_ink.in_light(pen, &.{});
    const reach = number.half_even(wide);
    var weave: Weave = undefined;
    for (spots[gun.level - 1][0..gun.loads], tones[0..gun.loads], 0..) |spot, tone, i| {
        const alight = i + 1 == gun.loads and (gun.fresh or gun.t / 3 % 3 == 0);
        const top = number.half_even(laid.hand[1] + spot);
        weave.begin(.{ laid.hand[0] - reach, top }, .{ laid.hand[0] + reach, top + 4 });
        var x = -reach;
        while (x <= reach) : (x += 1) {
            const inner = @abs(x) < wide * 0.6;
            const own = tone[Px.lane(x, 0, wide * 0.6)];
            for (0..4) |row| {
                const shines = i == 0 and row < 2 and x < 4;
                const burns = gun.fresh or (alight and row == 0 and x < 2);
                weave.put(
                    laid.hand[0] + x * laid.mirror,
                    top + cyborg_ink.float(row + @intFromBool(inner)),
                    if (shines or burns) .snow else own,
                    burns,
                );
            }
        }
        weave.lay(light, pen, .ink, std.math.inf(f64));
    }
}

/// its own shadow on the grass where it hangs out past him: in the leap, `feet` his place there
pub fn shadow(pen: anytype, gun: Gun, feet: [2]f64) void {
    const light = cyborg_ink.in_light(pen, &.{});
    const laid = gun.laid();
    // up the field it hangs towards us beside him, upended over his shoulder he hides it
    const steep = laid.along[1] > 0 and @abs(laid.along[0]) < -turned_over;
    const along: [2]f64 = if (steep) .{ 0, 1 } else laid.along;
    const beside: f64 = if (steep) 6 else 0;
    const long = gun.length() * @as(f64, if (steep) 0.62 else 0.9);
    const thin = 0.75 / long;
    const at: [2]f64 = .{ number.half_even(feet[0] + beside), number.half_even(feet[1]) };
    const reach = @ceil(long) + 1;
    var y: f64 = -reach;
    while (y <= reach) : (y += 1) {
        var x: f64 = -reach;
        while (x <= reach) : (x += 1) {
            const v = -x * along[1] + y * along[0];
            if (@abs(v) > 3) continue;
            const u = x * along[0] + y * along[1];
            if (u < 0 or u > long) continue;
            if (v * v < 9 * trig.sin(std.math.pi * @min(1, 0.25 + u * thin)))
                light.put(at[0] + x * laid.mirror, at[1] + y, .green);
        }
    }
}

test "barrel: the guns keep the px compared with the picked strips' own drawing" {
    const t = std.testing;
    var print: BarrelSum = .{};
    const pen = &print;
    for (1..4) |level| for (0..40) |i| {
        const now: u32 = @intCast(i);
        var gun: Gun = .{
            .level = @intCast(level),
            .hand = .{ 9, -5 },
            .degrees = cyborg_ink.float(i) * 11 - 200,
            .left = i % 3 == 0,
            .loads = @intCast(i % (level + 1)),
            .fresh = i % 5 == 0,
            .jaws = jaws_at(now, if (i > 20) .{ .held = 6, .since = now - 20 } else null),
            .glow = if (i % 7 == 0) 0.6 else 0,
            .t = now,
            .soles = if (i % 2 == 0) 0 else null,
            .tail = i % 4 != 0,
            .hangs = i % 6 == 0,
        };
        draw(pen, gun);
        shadow(pen, gun, .{ 0, 0 });
        // up and down the field: the round ends, the eye's own frame
        gun.degrees = if (i % 2 == 0) 90 else -90;
        gun.long = 0.26 + cyborg_ink.float(i) * 0.02;
        draw(pen, gun);
        collars(pen, gun);
    };
    try t.expectEqual(@as(u64, 18303977008299802355), print.sum);
}

test "barrel: nothing in the ground, left is right mirrored, its mouth where it ends" {
    const t = std.testing;
    for (1..4) |level| {
        var print: BarrelSum = .{};
        var gun: Gun = .{
            .level = @intCast(level),
            .hand = .{ 10, 96 },
            .degrees = 30,
            .soles = 100,
        };
        draw(&print, gun);
        try t.expect(print.high[1] <= 102);
        const right = print;
        const end = mouth(gun);
        try t.expectApproxEqAbs(gun.length(), std.math.hypot(end[0] - 10, end[1] - 96), 1e-9);
        print = .{};
        gun.hand[0] = -10;
        gun.degrees = 150;
        gun.left = true;
        draw(&print, gun);
        try t.expectEqual(right.n, print.n);
        try t.expectApproxEqAbs(-end[0], mouth(gun)[0], 1e-9);
        try t.expectEqual(-right.high[0], print.low[0]);
    }
}

test "barrel: a bite opens the jaws at once and they fall shut" {
    const t = std.testing;
    try t.expect(jaws_at(0, null) < 0.23);
    try t.expect(jaws_at(0, .{ .held = 6, .since = 0 }) > 0.7);
    try t.expect(jaws_at(0, .{ .held = 6, .since = 5 }) > 1.2);
    try t.expectApproxEqAbs(0.1, jaws_at(0, .{ .held = 6, .since = 40 }), 1e-9);
}
