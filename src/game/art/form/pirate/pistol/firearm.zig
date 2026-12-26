//! his pistols, by level: a plain flintlock; two barrels; a gold bell under a beast's jaws

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const Color = palette.Color;

/// what he carries in his hand, by level; `coat`: what he draws out of his coat in the whirl
pub const Kind = enum { flintlock, twin, beast, coat_flintlock, coat_bell };

pub fn carried(level: u2) Kind {
    return ([3]Kind{ .flintlock, .twin, .beast })[level - 1];
}

/// the whirl's: at level 2 the two barrels he carries anyway
pub fn of_coat(level: u2) Kind {
    return ([3]Kind{ .coat_flintlock, .twin, .coat_bell })[level - 1];
}

/// px from his hand to the mouth
pub fn length(kind: Kind) f64 {
    return switch (kind) {
        .flintlock, .coat_flintlock => 9,
        .twin => 12,
        .beast => 14,
        .coat_bell => 11,
    };
}

/// strip frames the jaws are shut and the hammer is down after a shot
pub const bite_frames = 5;
// over this it lies in the picture: nothing of it is pressed together
const whole = 0.97;

pub const Held = struct {
    kind: Kind,
    /// the hand it is in, world px
    hand: [2]f64,
    /// 0 right, 90 down the screen
    degrees: f64,
    /// how long it looks along itself: the marks' off_long, 1 looking right
    long: f64 = 1,
    /// his body is the mirrored one
    left: bool = false,
    /// under `bite_frames` since it fired
    bites: bool = false,

    fn aim(gun: Held) f64 {
        const own = if (gun.left) 180 - gun.degrees else gun.degrees;
        return std.math.degreesToRadians(own);
    }

    // px from his hand to the mouth as they are drawn
    fn seen(gun: Held) f64 {
        const long = length(gun.kind);
        return if (gun.long > whole) long else @max(6, long * gun.long);
    }
};

/// where its fire breaks out, world px
pub fn mouth(gun: Held) [2]f64 {
    const long = gun.seen();
    const mirror: f64 = if (gun.left) -1 else 1;
    return .{
        gun.hand[0] + trig.cos(gun.aim()) * long * mirror,
        gun.hand[1] + trig.sin(gun.aim()) * long,
    };
}

const reach = 21;

/// lit by the hour
pub fn draw(pen: anytype, gun: Held) void {
    const hand: [2]f64 = .{ number.half_even(gun.hand[0]), number.half_even(gun.hand[1]) };
    const along: [2]f64 = .{ trig.cos(gun.aim()), trig.sin(gun.aim()) };
    const light = cyborg_ink.in_light(pen, &.{});
    const mirror: f64 = if (gun.left) -1 else 1;
    const box: f64 = switch (gun.kind) {
        .flintlock, .coat_flintlock => 11,
        .twin => 14,
        .beast => 16,
        .coat_bell => 13,
    };
    var weave: Weave = undefined;
    weave.begin(.{ hand[0] - box, hand[1] - box }, .{ hand[0] + box, hand[1] + box });
    var y = -box;
    while (y <= box) : (y += 1) {
        var x = -box;
        while (x <= box) : (x += 1) {
            const u = x * along[0] + y * along[1];
            const v = y * along[0] - x * along[1];
            const color = at(gun.kind, u, v, gun.bites) orelse continue;
            weave.put(hand[0] + x * mirror, hand[1] + y, color, false);
        }
    }
    if (gun.long > whole) return weave.lay(light, light, .ink, std.math.inf(f64));

    // tipped to the eye or away: its grip and its mouth whole, what lies between pressed together
    const all: Full = .{ .weave = &weave, .hand = hand, .mirror = mirror };
    var short: Weave = undefined;
    short.begin(.{ hand[0] - reach, hand[1] - reach }, .{ hand[0] + reach, hand[1] + reach });
    const long = length(gun.kind);
    const shown = gun.seen();
    const pressed = (long - 6) / @max(0.01, shown - 6);
    y = -reach + 1;
    while (y < reach) : (y += 1) {
        var x: f64 = -reach + 1;
        while (x < reach) : (x += 1) {
            const u = x * along[0] + y * along[1];
            const v = y * along[0] - x * along[1];
            const w = whole_way(u, shown, long, pressed);
            const from: [2]f64 = .{
                @floor(w * along[0] - v * along[1] + 0.5),
                @floor(w * along[1] + v * along[0] + 0.5),
            };
            const color = all.at(from) orelse continue;
            short.put(hand[0] + x * mirror, hand[1] + y, color, false);
        }
    }
    short.lay(light, light, .ink, std.math.inf(f64));
}

// how far along the whole one a place `u` along the shown one is
fn whole_way(u: f64, shown: f64, long: f64, pressed: f64) f64 {
    if (u < 3) return u;
    return if (u > shown - 3) u + long - shown else 3 + (u - 3) * pressed;
}

// the whole one with its ink, px by px round his hand
const Full = struct {
    weave: *const Weave,
    hand: [2]f64,
    mirror: f64,

    fn at(full: Full, place: [2]f64) ?Color {
        const weave = full.weave;
        const column = Weave.px_of(full.hand[0] + place[0] * full.mirror) - weave.corner[0] + 1;
        const row = Weave.px_of(full.hand[1] + place[1]) - weave.corner[1] + 1;
        if (column < 1 or row < 1) return null;
        if (column > weave.size[0] or row > weave.size[1]) return null;
        const x: usize = @intCast(column);
        const y: usize = @intCast(row);
        if (weave.px[y][x] != 0) return @fromBackingInt(@intCast(weave.px[y][x]));
        // ink has no second line of ink round it
        for ([4]u8{
            weave.px[y][x - 1], weave.px[y][x + 1], weave.px[y - 1][x], weave.px[y + 1][x],
        }) |near| if (near != 0 and near != @backingInt(Color.ink)) return .ink;
        return null;
    }
};

// `u` px along it from his hand, `v` across, up is minus
fn at(kind: Kind, u: f64, v: f64, bites: bool) ?Color {
    return switch (kind) {
        .flintlock => flintlock(u, v),
        .twin => twin(u, v),
        .beast => beast(u, v, bites),
        .coat_flintlock => of_belt(u, v, false),
        .coat_bell => of_belt(u, v, true),
    };
}

fn butt(u: f64, v: f64, long: f64, thick: f64) ?Color {
    const across = v + u * 0.9;
    return if (u > -long and across > -1 and across < thick) .rust else null;
}

fn flintlock(u: f64, v: f64) ?Color {
    if (u < 0) return butt(u, v, 2.6, 1.7);
    if (u >= 1 and u < 3.2 and v > -2.5 and v < -0.8) return .sand;
    if (u > 9 or @abs(v) > 1.2) return null;
    if (u <= 2) return .rust;
    return if (v < 0) .sky else .blue;
}

fn twin(u: f64, v: f64) ?Color {
    if (u < 0) {
        if (u > -4.6 and u < -2.8 and v > 1.8 and v < 4.2) return .sand;
        return butt(u, v, 3.6, 1.7);
    }
    if (u >= 1 and u < 3.6 and v > -4 and v < -2) return if (u > 2) .sand else .orange;
    if (u > 12 or v < -2.5 or v > 2.2) return null;
    const ring = @trunc(u) == 4 or @trunc(u) == 9;
    if (ring) return if (v < 0) .sand else .orange;
    if (v >= -0.5 and v < 0.4 and u > 4) return .ink;
    if (u < 3) return .rust;
    if (v < -1.4) return .snow;
    return if (v < 1.2) .sky else .blue;
}

fn beast(u: f64, v: f64, bites: bool) ?Color {
    if (u < 0) {
        if (u > -5.2 and u < -3.2 and v > 2.2 and v < 5) return .sand;
        return butt(u, v, 4.4, 2.3);
    }
    if (u < 6.2 and v > -6.4 and v < -1.6) return head(u, v + 4, bites);
    const wide = 1.8 + @max(0, u - 10) * 0.55;
    if (u > 14 or @abs(v) > wide) return null;
    if (u > 14 - 1.6) return if (v < -1) .snow else .sand;
    const gold = u > 9 or @trunc(u) == 3 or @trunc(u) == 6;
    if (gold) return if (v < -0.4) .sand else .orange;
    return if (v < 0) .blue else .navy;
}

// the hammer: a beast's head, its jaws fall shut on the shot
fn head(u: f64, h: f64, bites: bool) ?Color {
    const jaws: f64 = if (bites) 0.7 + 1.2 * 0.6 else 0.7;
    if (u > 2.4 and @abs(h) < jaws) return if (bites) .red else .ink;
    if (@abs(u - 2.4) < 0.6 and h < -0.6) return .red;
    if (u < 1 and h < -1.2) return null;
    if (u >= 5.8 - @abs(h) * 0.3) return null;
    return if (h < 0) .sand else .orange;
}

fn of_belt(u: f64, v: f64, bell: bool) ?Color {
    if (u < 0) return if (v < 4) butt(u, v, 2.6, 1.7) else null;
    if (u >= 1 and u < 3 and v > -2.4 and v < -0.8) return .sand;
    const long: f64 = if (bell) 11 else 9;
    const wide = 1.1 + if (bell) @max(0, u - 7) * 0.55 else 0;
    if (u > long or @abs(v) > wide + 0.1) return null;
    if (bell and u > 5) return if (v < 0) .sand else .orange;
    if (u <= 2.5 and v >= 0) return .rust;
    return if (v < 0) .sky else .blue;
}

test "firearm: every pistol keeps the px compared with the picked strips' own drawing" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (std.enums.values(Kind)) |kind| for (0..48) |i| draw(pen, .{
        .kind = kind,
        .hand = .{ -8, -8 },
        .degrees = cyborg_ink.float(i) * 8 - 190,
        .long = if (i % 2 == 0) 1 else 0.3 + cyborg_ink.float(i) * 0.012,
        .left = i % 3 == 0,
        .bites = i % 4 == 0,
    });
    try std.testing.expectEqual(@as(u64, 12919775853687463169), sum);
}

test "firearm: its fire breaks out where the drawn barrel ends" {
    const t = std.testing;
    const whole_one: Held = .{ .kind = .beast, .hand = .{ 10, 20 }, .degrees = 0 };
    try t.expectApproxEqAbs(24, mouth(whole_one)[0], 1e-9);
    var tipped = whole_one;
    tipped.degrees = 90;
    tipped.long = 0.5;
    try t.expectApproxEqAbs(27, mouth(tipped)[1], 1e-9);
    tipped.long = 0.3;
    try t.expectApproxEqAbs(26, mouth(tipped)[1], 1e-9);
    tipped = .{ .kind = .beast, .hand = .{ 10, 20 }, .degrees = 180, .left = true };
    try t.expectApproxEqAbs(-4, mouth(tipped)[0], 1e-9);
}
