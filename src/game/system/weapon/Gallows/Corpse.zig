//! the dead one that hangs on the gallows, and its rope: it swings, thrashes, crawls by its hands

/// px: x, y on the ground as it is, not as it is seen (slant), up
at: [most]@Vector(3, f64) = @splat(@splat(0)),
before: [most]@Vector(3, f64) = @splat(@splat(0)),
/// 1 the man, 2 the woman, 3 the child
level: u2 = 1,
/// how much of its rope is out, 1: all it hangs by
reel: f64 = 1,
/// how it thrashes, 0 to 1
wild: f64 = 0,
/// where its hands go, left and right
hands: [2]?@Vector(3, f64) = .{ null, null },
/// where its neck is taken, the rest follows
pin: ?@Vector(3, f64) = null,
/// ticks it has moved
ticks: u32 = 0,

const std = @import("std");
const trig = @import("engine:trig.zig");
const hanged = @import("../../../art/form/zombie/hanged.zig");

// the rule is Hung in agent/workfiles/art/zombie/gallows.py
const Corpse = @This();
/// a px down the view is so much less of the ground
pub const slant = 0.6;
pub const falls = 0.2;
pub const keeps = 0.988;
const passes = 14;
/// a rope longer than this share of itself takes along what hangs on it
pub const gives = 1.02;
const lies_under = 0.4;
const least_up = 0.3;

const rope_most = 10;
const limbs = 9;
const most = rope_most + limbs + 12;

pub const Limb = hanged.Seen.Limb;

const Spring = struct { a: u8, b: u8, long: f64 };

/// how it is put together: rope from 0 to `neck`, its limbs, then hem and hair or the cloth's end
pub const Build = struct {
    neck: u8,
    /// px of rope between two places of it
    seg: f64,
    count: u8,
    springs: []const Spring,
    masses: []const f64,

    pub fn of(self: Build, which: Limb) usize {
        return @as(usize, self.neck) + 1 + @backingInt(which);
    }

    fn past_limbs(self: Build) usize {
        return @as(usize, self.neck) + 1 + limbs;
    }
};

const builds = [_]Build{ build(1), build(2), build(3) };

pub const ropes = hanged.ropes;
const hips = [_]f64{ 6.5, 6, 4 };
const arms = [_][2]f64{ .{ 4.6, 4.8 }, .{ 4.4, 4.8 }, .{ 3, 3.2 } };
const legs = [_][2]f64{ .{ 4.4, 4.6 }, .{ 4.4, 5 }, .{ 3, 3.6 } };

fn build(comptime level: u2) Build {
    comptime {
        const own = level - 1;
        const knot: u8 = hanged.knots[own];
        const hip = knot + 1;
        var springs: []const Spring = &.{};
        const seg = ropes[own] / @as(f64, knot);
        for (0..knot) |i| springs = springs ++ .{Spring{ .a = i, .b = i + 1, .long = seg }};
        springs = springs ++ .{Spring{ .a = knot, .b = hip, .long = hips[own] }};
        for (0..2) |side| {
            const elbow = hip + 1 + 4 * side;
            springs = springs ++ .{
                Spring{ .a = knot, .b = elbow, .long = arms[own][0] },
                Spring{ .a = elbow, .b = elbow + 1, .long = arms[own][1] },
                Spring{ .a = hip, .b = elbow + 2, .long = legs[own][0] },
                Spring{ .a = elbow + 2, .b = elbow + 3, .long = legs[own][1] },
            };
        }
        const past = hip + limbs;
        var count = past;
        switch (level) {
            2 => {
                for (0..3) |i| springs = springs ++ .{
                    Spring{ .a = hip, .b = past + i, .long = 7.2 },
                    Spring{ .a = past + i, .b = past + 3 + i, .long = 5.4 },
                };
                for (0..3) |i| springs = springs ++ .{
                    Spring{ .a = knot, .b = past + 6 + i, .long = 4 },
                    Spring{ .a = past + 6 + i, .b = past + 9 + i, .long = 5.5 },
                };
                count += 12;
            },
            3 => {
                for (0..5) |i| springs = springs ++ .{
                    Spring{ .a = if (i == 0) hip else past + i - 1, .b = past + i, .long = 3 },
                };
                count += 5;
            },
            else => {},
        }
        var masses: [count]f64 = @splat(1);
        masses[0] = 0;
        for (1..knot) |i| masses[i] = 1.4;
        masses[knot] = 0.5;
        masses[hip] = 0.35;
        masses[hip + 4] = 1.6;
        masses[hip + 8] = 1.6;
        // the hem of her dress hangs heavy, its folds do not
        const light_until = if (level == 2) past + 3 else past;
        for (light_until..count) |i| masses[i] = 1.6;
        const kept = masses;
        return .{ .neck = knot, .seg = seg, .count = count, .springs = springs, .masses = &kept };
    }
}

pub fn parts(self: *const Corpse) Build {
    return builds[self.level - 1];
}

pub fn neck(self: *const Corpse) @Vector(3, f64) {
    return self.at[self.parts().neck];
}

pub fn limb(self: *const Corpse, which: Limb) @Vector(3, f64) {
    return self.at[self.parts().of(which)];
}

/// the middle of its trunk
pub fn middle(self: *const Corpse) @Vector(3, f64) {
    return (self.neck() + self.limb(.hip)) * all(0.5);
}

/// it hangs down from `hook`, still
pub fn hang(self: *Corpse, level: u2, hook: @Vector(3, f64)) void {
    self.level = level;
    self.reel = 1;
    self.wild = 0;
    self.hands = .{ null, null };
    self.pin = null;
    self.ticks = 0;
    const own = self.parts();
    self.at[0] = hook;
    self.before[0] = hook;
    // each place under the one that holds it, a little aside so that no two lie in one
    for (own.springs, 0..) |spring, nth| {
        const aside = @as(f64, @floatFromInt(nth % 3)) - 1;
        const down: @Vector(3, f64) = .{ aside * 0.3, aside * 0.2, spring.long };
        const at_rest = self.at[spring.a] - down;
        self.at[spring.b] = at_rest;
        self.before[spring.b] = at_rest;
    }
    for (0..100) |_| self.step(hook, 0);
}

/// a jerk, px a tick; the rope feels it the less the nearer to the hook
pub fn push(self: *Corpse, way: @Vector(3, f64)) void {
    const own = self.parts();
    const long: f64 = @floatFromInt(own.neck);
    for (self.before[1..own.count], 1..) |*place, i| {
        const share = if (i < own.neck) @as(f64, @floatFromInt(i)) / long else 1;
        place.* -= way * all(share);
    }
}

/// a tick; `frame`: the clock its hands and feet twitch by
pub fn step(self: *Corpse, hook: @Vector(3, f64), frame: u32) void {
    const own = self.parts();
    for (self.at[0..own.count], self.before[0..own.count]) |*place, *old| {
        const was = place.*;
        var way = (was - old.*) * all(keeps);
        if (was[2] <= lies_under) way *= @Vector(3, f64){ 0.6, 0.6, 1 };
        place.* = was + way - @Vector(3, f64){ 0, 0, falls };
        place[2] = @max(least_up, place[2]);
        old.* = was;
    }
    if (self.level == 2) {
        const past = own.past_limbs();
        // the hem and the fold over it stand off to both sides
        self.at[past][0] -= 0.22;
        self.at[past + 2][0] += 0.22;
        self.at[past + 3][0] -= 0.2;
        self.at[past + 5][0] += 0.2;
    }
    self.reaches(own, frame);
    for (0..passes) |_| {
        self.at[0] = hook;
        for (own.springs) |spring| self.evens(own, spring);
        if (self.pin) |pin| self.at[own.neck] = pin;
    }
    self.reins(own);
    self.ticks +%= 1;
}

fn reaches(self: *Corpse, own: Build, frame: u32) void {
    for (self.hands, [_]Limb{ .hand_l, .hand_r }, 0..) |goal, which, side| {
        const hand = &self.at[own.of(which)];
        if (goal) |to| {
            const off = to - hand.*;
            const far = length_of(off);
            if (far > 0) hand.* += off * all(@min(1.5, far * 0.3) / far);
            continue;
        }
        if (self.wild == 0) continue;
        const twitch = @as(f64, @floatFromInt(frame)) * 0.55 + 2.6 * @as(f64, @floatFromInt(side));
        hand[0] += trig.cos(twitch) * 0.9 * self.wild;
        hand[2] += (0.35 + trig.sin(twitch * 1.3) * 0.9) * self.wild;
        // the foot of that side, two past its hand
        self.at[own.of(which) + 2][0] += trig.sin(twitch * 0.9) * 0.7 * self.wild;
    }
}

fn evens(self: *Corpse, own: Build, spring: Spring) void {
    const off = self.at[spring.b] - self.at[spring.a];
    const is = @max(1e-6, length_of(off));
    const is_rope = spring.b <= own.neck;
    const long = if (is_rope) spring.long * self.reel else spring.long;
    // a rope only pulls
    if (is_rope and is < long) return;
    const a = own.masses[spring.a];
    const b = own.masses[spring.b];
    const share = (is - long) / is / (a + b);
    self.at[spring.a] += off * all(share * a);
    self.at[spring.b] -= off * all(share * b);
}

// from the hook outward: no rope ever stretches, what hangs on it is taken along
fn reins(self: *Corpse, own: Build) void {
    const long = own.seg * self.reel;
    for (1..@as(usize, own.neck) + 1) |i| {
        const off = self.at[i - 1] - self.at[i];
        const is = length_of(off);
        if (is <= long * gives) continue;
        const moves = off * all(1 - long / is);
        const last: usize = if (i < own.neck) i + 1 else own.count;
        for (self.at[i..last], self.before[i..last]) |*place, *old| {
            place.* += moves;
            old.* += moves * all(0.7);
        }
    }
}

pub fn all(value: f64) @Vector(3, f64) {
    return @splat(value);
}

pub fn length_of(way: @Vector(3, f64)) f64 {
    return @sqrt(@reduce(.Add, way * way));
}

test "gallows: the dead one hangs still under the hook, its rope no longer than it is" {
    const t = std.testing;
    for (1..4) |level| {
        var corpse: Corpse = .{};
        const hook: @Vector(3, f64) = .{ 100, 90, 50 };
        corpse.hang(@intCast(level), hook);
        for (0..400) |_| corpse.step(hook, 0);
        const own = corpse.parts();
        const rope = ropes[level - 1];
        try t.expectApproxEqAbs(hook[2] - rope, corpse.neck()[2], 1);
        try t.expectApproxEqAbs(hook[0], corpse.neck()[0], 1);
        for (0..own.neck) |i| {
            try t.expect(length_of(corpse.at[i + 1] - corpse.at[i]) <= own.seg * (gives + 0.001));
        }
        for (corpse.at[own.neck + 1 .. own.count]) |place| try t.expect(place[2] < hook[2] - rope);
    }
}
