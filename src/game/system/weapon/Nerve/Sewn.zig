//! who hangs on the nerve, in order from him outward, the cords between them, what is torn off

const Sewn = @This();

links: [most]Link = @splat(.{}),
n: u8 = 0,
/// from him, or from the last of them, its end is free
tail: Filament = .{},
/// 0 to 1: how far its free end has grown out again
grown: f64 = 1,
/// torn off, it falls; a new one past the last takes the oldest's place
dead: [most_dead]Dead = @splat(.{}),
next_dead: u8 = 0,
/// where it leaves him, and how far round him it has slid, 0 to 1
root: @Vector(3, f64) = @splat(0),
side: f64 = 0,

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const entity_mob = @import("../../../entity/mob.zig");
const fight_form_alien_nerve = @import("../../../fight/form/alien/nerve.zig");
const nerve_pen = @import("../../../art/form/alien/nerve_pen.zig");
pub const Filament = @import("../../../art/form/alien/Filament.zig");

/// the sixth foe is the last there can be: a full chain leaps to nobody
pub const most = fight_form_alien_nerve.most[fight_form_alien_nerve.most.len - 1];
const most_dead = most + 2;
/// px over the ground a cord may be drawn, him to the first, foe to foe
pub const limits = [2]f64{ 72, 48 };
/// how far the free end leaps, from him, from a foe
pub const first_leap = 60;
const next_leap = 40;
/// frames a cord drawn too long sings before it tears
pub const sings_for = 15;
pub const dead_for = 30;
/// px a foe goes in a tick at most: farther, another stands in its place in the list
const strides = 24 * fixed.one;

pub const Link = struct {
    mob: u8 = 0,
    kind: entity_mob.Kind = .crab,
    feet: @Vector(2, i32) = .{ 0, 0 },
    /// the cord that leads to it
    rope: Filament = .{},
    /// where that one goes in
    neck: @Vector(3, f64) = @splat(0),
    /// what it has been fed, lumps
    fill: f32 = 0,
    charge: u8 = 0,
    lift: f32 = 0,
    /// frames since it hangs here
    age: u16 = 0,

    fn is_new(link: *Link) void {
        link.fill = 0;
        link.charge = 0;
        link.lift = 0;
        link.age = 0;
    }

    fn take(link: *Link, other: *const Link) void {
        link.rope.take(&other.rope);
        link.mob = other.mob;
        link.kind = other.kind;
        link.feet = other.feet;
        link.neck = other.neck;
        link.fill = other.fill;
        link.charge = other.charge;
        link.lift = other.lift;
        link.age = other.age;
    }
};

const Dead = struct {
    rope: Filament = .{},
    age: u8 = dead_for,
    /// whom it still sticks in
    mob: ?u8 = null,

    pub fn live(self: *const Dead) bool {
        return self.age < dead_for;
    }
};

/// whom it holds, from him outward
pub const Row = struct { mobs: [most]u8 = @splat(0), n: u8 };

pub fn row(self: *const Sewn) Row {
    var out: Row = .{ .n = self.n };
    for (self.links[0..self.n], out.mobs[0..self.n]) |*link, *mob| mob.* = link.mob;
    return out;
}

pub fn on(self: *Sewn) []Link {
    return self.links[0..self.n];
}

pub fn has(self: *const Sewn, mob: usize) ?usize {
    for (self.links[0..self.n], 0..) |*link, j| if (link.mob == mob) return j;
    return null;
}

/// whom the next light takes: the nearest free one the end can leap to
pub fn next(self: *const Sewn, mobs: *const Mobs, feet: @Vector(2, i32), gain: usize) ?u8 {
    if (self.n >= fight_form_alien_nerve.most[gain]) return null;
    const from = if (self.n == 0) feet else self.links[self.n - 1].feet;
    const far: i64 = fixed.one * @as(i64, if (self.n == 0) first_leap else next_leap);
    var best: ?u8 = null;
    var least: i64 = far * far + 1;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.aloft(i) or self.has(i) != null) continue;
        const squared = fixed.squared(mobs.feet(i) - from);
        if (squared >= least) continue;
        best = @intCast(i);
        least = squared;
    }
    return best;
}

/// the one its place in the list still means: another may stand there by now
pub fn is_there(link: *const Link, mobs: *const Mobs) bool {
    const i = link.mob;
    return i < mobs.n and mobs.alive(i) and mobs.kind[i] == link.kind and
        fixed.within(mobs.feet(i), link.feet, strides);
}

/// px over the ground from the one before link `j` to it, whoever it is
pub fn drawn_out(self: *const Sewn, j: usize, feet: @Vector(2, i32)) f64 {
    const before = if (j == 0) feet else self.links[j - 1].feet;
    return fixed.float_of(fixed.len(self.links[j].feet - before));
}

pub fn limit(j: usize) f64 {
    return limits[@intFromBool(j > 0)];
}

/// how far along the nerve each of them sits, px from him
pub fn ways(self: *const Sewn, out: *[most]f64) []const f64 {
    var d: f64 = 0;
    for (self.links[0..self.n], out[0..self.n]) |*link, *way| {
        d += link.rope.run();
        way.* = d;
    }
    return out[0..self.n];
}

/// where the nerve is `way` px along it from him, past its end the end
pub fn spot(self: *const Sewn, way: f64) @Vector(3, f64) {
    var left = @max(0, way);
    for (self.links[0..self.n]) |*link| for (link.rope.p[0 .. Filament.points - 1], 1..) |p, i| {
        const to = link.rope.p[i];
        const long = Filament.len(to - p);
        if (left <= long and long > 0) return p + (to - p) * Filament.splat(left / long);
        left -= long;
    };
    return if (self.n == 0) self.root else self.links[self.n - 1].neck;
}

/// its free end is in mob `i` now
pub fn sew(self: *Sewn, mobs: *const Mobs, i: u8, neck: @Vector(3, f64)) void {
    const link = &self.links[self.n];
    link.rope.take(&self.tail);
    link.rope.sings = 0;
    link.mob = i;
    link.kind = mobs.kind[i];
    link.feet = mobs.feet(i);
    link.neck = neck;
    link.is_new();
    self.n += 1;
    self.tail.gather(neck);
    self.grown = 0.1;
}

pub fn bury(self: *Sewn, rope: *const Filament, mob: ?u8) void {
    const own = &self.dead[self.next_dead];
    own.rope.take(rope);
    own.mob = mob;
    own.age = 0;
    self.next_dead = (self.next_dead + 1) % most_dead;
}

// all from link `j` on are free: what led on from them falls
fn loosens(self: *Sewn, j: usize) void {
    for (self.links[j + 1 .. self.n], self.links[j .. self.n - 1]) |*link, *before| {
        self.bury(&link.rope, before.mob);
    }
    self.bury(&self.tail, self.links[self.n - 1].mob);
    self.n = @intCast(j);
}

/// the cord to link `j` tears in its middle: where it tore
pub fn tear(self: *Sewn, j: usize) @Vector(3, f64) {
    const mob = self.links[j].mob;
    // it lies where it lay as the links from there on are let go
    const torn = &self.links[j].rope;
    self.loosens(j);
    const middle = Filament.points / 2;
    const at = torn.p[middle];
    var far: [Filament.points - middle]@Vector(3, f64) = undefined;
    for (&far, 0..) |*p, i| p.* = torn.p[Filament.points - 1 - i];
    var half: Filament = undefined;
    half.begins(20);
    half.lay(far[0 .. far.len - 1], far_points);
    const way = torn.p[Filament.points - 1] - torn.p[0];
    flies_home(&half, way, -1);
    self.bury(&half, mob);
    self.tail.begins(Filament.len(torn.p[0] - at) + 2);
    self.tail.lay(torn.p[0 .. middle + 1], Filament.points);
    flies_home(&self.tail, way, 1);
    self.grown = 0.8;
    return at;
}
const far_points = 12;

fn flies_home(rope: *Filament, way: @Vector(3, f64), side: f64) void {
    const long = @sqrt(way[0] * way[0] + way[1] * way[1]);
    const per = side * 5 / if (long == 0) 1 else long;
    const n: f64 = @floatFromInt(rope.n);
    for (6..rope.n) |i| {
        const share = @as(f64, @floatFromInt(i)) / n;
        const curls: @Vector(3, f64) = .{ way[0] * per, way[1] * per, -2.5 };
        rope.old[i] = rope.p[i] + curls * Filament.splat(share);
    }
}

const Healed = enum { shorter, knits, tore };

/// link `j` is dead: the two ends find each other, else it tears there
pub fn heal(self: *Sewn, j: usize, feet: @Vector(2, i32), at_once: bool) Healed {
    const last = self.n - 1;
    if (j == last) {
        const length = self.tail.length;
        self.bury(&self.tail, null);
        self.tail.begins(length);
        self.tail.lay(self.links[j].rope.p[0..Filament.points], Filament.points);
        self.grown = 0.8;
        self.n -= 1;
        return .shorter;
    }
    const before = if (j == 0) feet else self.links[j - 1].feet;
    const apart = fixed.float_of(fixed.len(self.links[j + 1].feet - before));
    if (apart > limit(j)) {
        const rope = &self.links[j].rope;
        self.loosens(j);
        self.tail.begins(20);
        self.tail.lay(rope.p[0..Filament.points], Filament.points);
        return .tore;
    }
    var both: [2 * Filament.points - 1]@Vector(3, f64) = undefined;
    inline for (0..Filament.points) |i| both[i] = self.links[j].rope.p[i];
    inline for (1..Filament.points) |i| {
        both[Filament.points - 1 + i] = self.links[j + 1].rope.p[i];
    }
    const length = self.links[j].rope.run() + self.links[j + 1].rope.run();
    for (j..last) |k| self.links[k].take(&self.links[k + 1]);
    const rope = &self.links[j].rope;
    rope.begins(length);
    rope.gap = if (at_once) 0 else nerve_pen.join_frames;
    rope.lay(&both, Filament.points);
    self.n -= 1;
    return .knits;
}

/// it grows out of him at `root` anew, nobody on it, nothing torn off it
pub fn begins(self: *Sewn, root: @Vector(3, f64)) void {
    self.n = 0;
    self.next_dead = 0;
    for (&self.dead) |*own| own.age = dead_for;
    self.tail.gather(root);
    self.grown = 0.1;
}

/// he lets them all go; `his` false: the nerve is no longer his
pub fn drop(self: *Sewn, his: bool) void {
    if (self.n > 0) {
        const rope = &self.links[0].rope;
        self.loosens(0);
        self.tail.begins(30);
        self.tail.lay(rope.p[0..Filament.points], Filament.points);
        self.grown = 0.6;
    }
    if (!his) self.bury(&self.tail, null);
}

test "a chain heals over one that fell, tears where the gap is too wide, and forgets a stranger" {
    const t = std.testing;
    var chain: Sewn = .{ .n = 4 };
    for (chain.on(), 0..) |*link, i| {
        const x: i32 = 40 * (@as(i32, @intCast(i)) + 1);
        link.* = .{ .mob = @intCast(i), .feet = .{ x * fixed.one, 0 } };
    }
    try t.expectEqual(Healed.tore, chain.heal(1, .{ 0, 0 }, false));
    try t.expectEqual(1, chain.n);
    chain.n = 4;
    chain.links[2].feet = .{ 70 * fixed.one, 0 };
    try t.expectEqual(Healed.knits, chain.heal(1, .{ 0, 0 }, false));
    try t.expectEqual(3, chain.n);
    try t.expectEqual(2, chain.links[1].mob);
    try t.expectEqual(nerve_pen.join_frames, chain.links[1].rope.gap);
    try t.expectEqual(Healed.shorter, chain.heal(2, .{ 0, 0 }, false));
    _ = chain.tear(1);
    try t.expectEqual(1, chain.n);
    chain.drop(false);
    try t.expectEqual(0, chain.n);
}
