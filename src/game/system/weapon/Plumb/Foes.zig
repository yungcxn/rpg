//! the foes that answer to Plumb's stone: who circles it, falls into it, hangs on it

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const foe = @import("../foe.zig");
const entity_mob = @import("../../../entity/mob.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Status = @import("../../../entity/Status.zig");
const Scene = @import("../../Scene.zig");

const Foes = @This();
pub const Set = std.StaticBitSet(entity_mob.max);

pub const Mode = enum {
    none,
    /// light held: round the stone like a moon
    circles,
    /// heavy: on its way to its place at the stone, and there
    falls,
    sticks,
    /// heavy held: in the ring that closes round it
    drawn,
};

/// so many go round it at most, the rest hang where they are
pub const most_circle = 6;
/// one that is not there by then has a wall in its way: it is let go
const gives_up = 80;

mode: [entity_mob.max]Mode = @splat(.none),
/// in a mode: for the loops
all: Set = .empty,
/// ticks in it, under 0 it waits for its turn
ticks: [entity_mob.max]i16 = @splat(0),
/// px a frame of two ticks
speed: [entity_mob.max]f32 = @splat(0),
/// its place round the stone: across and up the picture
slot: [entity_mob.max][2]f32 = @splat(.{ 0, 0 }),
/// toward the eye
near: [entity_mob.max]i8 = @splat(0),
/// its place in the circle or the ring, from the first one's angle on
nth: [entity_mob.max]u8 = @splat(0),
/// px a frame it was carried last, as it is seen
goes: [entity_mob.max][2]f32 = @splat(.{ 0, 0 }),
count: u8 = 0,
/// the circle's turn and the first one's angle
spun: f32 = 0,
first_angle: f32 = 0,

/// the stone as the foes feel it: px in the world, its height
pub const Down = struct { at: [2]f32, up: f32, radius: f32 };

pub fn joins(self: *Foes, i: usize, mode: Mode) void {
    self.mode[i] = mode;
    self.all.set(i);
    self.ticks[i] = 0;
    self.speed[i] = 0;
    self.goes[i] = .{ 0, 0 };
}

pub fn leaves(self: *Foes, i: usize) void {
    self.mode[i] = .none;
    self.all.unset(i);
    self.goes[i] = .{ 0, 0 };
}

pub fn clear(self: *Foes) void {
    var each = self.all.iterator(.{});
    while (each.next()) |i| self.leaves(i);
    self.count = 0;
}

/// px over its feet the middle of its body is
pub fn high(mobs: *const Mobs, i: usize) f32 {
    return fixed.float_of(mobs.feet(i)[1] - mobs.middle(i)[1]);
}

/// those of `mode` in the order of their angles round the stone, `angle_of` each; the first one's
/// is where the circle begins
pub fn orders(
    self: *Foes,
    mode: Mode,
    angles: *const [entity_mob.max]f32,
) void {
    var row: [entity_mob.max]u8 = undefined;
    var n: usize = 0;
    var each = self.all.iterator(.{});
    while (each.next()) |i| {
        if (self.mode[i] != mode) continue;
        var at = n;
        while (at > 0 and angles[row[at - 1]] > angles[i]) : (at -= 1) row[at] = row[at - 1];
        row[at] = @intCast(i);
        n += 1;
    }
    for (row[0..n], 0..) |i, place| self.nth[i] = @intCast(place);
    self.count = @intCast(n);
    self.spun = 0;
    if (n > 0) self.first_angle = angles[row[0]];
}

/// where the circle has mob i now
pub fn angle(self: *const Foes, i: usize) f32 {
    const share = float(self.nth[i]) / float(@max(1, self.count));
    return self.first_angle + self.spun + share * std.math.tau;
}

pub fn cos(of: f32) f32 {
    return @floatCast(trig.cos(of));
}
pub fn sin(of: f32) f32 {
    return @floatCast(trig.sin(of));
}

/// mob i a step toward the ground `at` and `up` px over it, walls stop it: px that are left
pub fn carries(
    self: *Foes,
    scene: Scene,
    i: usize,
    at: [2]f32,
    up: f32,
    step: f32,
) f32 {
    const own: Status.Carrier = .mob(i);
    const feet = fixed.to_float(scene.mobs.feet(i));
    const now = scene.statuses.lift.height(own);
    const way = [3]f32{ at[0] - feet[0], at[1] - feet[1], @max(0, up) - now };
    const left = @sqrt(way[0] * way[0] + way[1] * way[1] + way[2] * way[2]);
    const share = if (left <= step) 1 else step / left;
    const along = share * @sqrt(way[0] * way[0] + way[1] * way[1]);
    const to = fixed.from_floats(at) + scene.mobs.middle(i) - scene.mobs.feet(i);
    foe.hold(scene, i, to, fixed.from_float(along));
    scene.statuses.lift.carry(own, now + way[2] * share);
    scene.statuses.lift.slide[@backingInt(own)] = .{ 0, 0 };
    self.goes[i] = .{ 2 * way[0] * share, 2 * (way[1] - way[2]) * share };
    return left * (1 - share);
}

/// the places at the stone: each on the side it came from, the lowest lowest
pub fn places(self: *Foes, scene: Scene, down: Down) void {
    var sides: [2]u8 = .{ 0, 0 };
    var row: [entity_mob.max]u8 = undefined;
    var n: usize = 0;
    var each = self.all.iterator(.{});
    while (each.next()) |i| {
        if (self.mode[i] != .falls) continue;
        const own = scene.statuses.lift.height(.mob(i));
        var at = n;
        while (at > 0 and scene.statuses.lift.height(.mob(row[at - 1])) > own) : (at -= 1) {
            row[at] = row[at - 1];
        }
        row[at] = @intCast(i);
        n += 1;
    }
    for (row[0..n]) |i| sides[side_of(scene, i, down)] += 1;
    var taken: [2]u8 = .{ 0, 0 };
    for (row[0..n], 0..) |i, turn| {
        const side = side_of(scene, i, down);
        const rank = taken[side];
        taken[side] += 1;
        // more than three on a side stand in a row behind them
        const ring = rank / 3;
        const own = rank - 3 * ring;
        const ups: []const f32 = switch (sides[side]) {
            0, 1 => &.{ 0, 0, 0 },
            2 => &.{ -9, 10, 10 },
            else => &.{ -13, 2, 15 },
        };
        const half: f32 = @as(f32, @floatFromInt(scene.mobs.body_of(i)[2])) / 2;
        const out: f32 = if (own == 1 and sides[side] > 2) 1.35 else 1;
        const far = (down.radius * 0.8 + half * 0.85) * out * 1.45 + 14 * float(ring);
        const up = ups[own];
        const back: i8 = if (up > 5) -2 else 0;
        self.near[i] = if (up < 0) 2 else back;
        self.slot[i] = .{ if (side == 0) -far else far, up };
        self.ticks[i] = -2 * @as(i16, @intCast(turn));
    }
}

fn side_of(scene: Scene, i: usize, down: Down) usize {
    return @intFromBool(fixed.to_float(scene.mobs.feet(i))[0] >= down.at[0]);
}

/// one on its way to its place at the stone, or there; true: it has just struck it
pub fn falls(self: *Foes, scene: Scene, i: usize, down: Down) bool {
    self.ticks[i] += 1;
    if (self.ticks[i] <= 0) return false;
    const slot = self.slot[i];
    const at = [2]f32{ down.at[0] + slot[0], down.at[1] + float(self.near[i]) };
    const up = down.up + slot[1] - high(scene.mobs, i);
    if (self.mode[i] == .sticks) {
        _ = self.carries(scene, i, at, up, stick_step);
        return false;
    }
    self.speed[i] = if (self.speed[i] == 0) 0.7 else @min(7.5, self.speed[i] * 1.1136 + 0.075);
    const left = self.carries(scene, i, at, up, self.speed[i] / 2);
    if (left > 0.6) {
        if (self.ticks[i] > gives_up) self.leaves(i);
        return false;
    }
    self.mode[i] = .sticks;
    return true;
}
// as fast as the stone itself goes on
const stick_step = 9;

fn float(whole: anytype) f32 {
    return @floatFromInt(whole);
}
