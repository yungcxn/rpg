//! the herd table: the grazers that follow a leading mob, a slot each, in mob order

const std = @import("std");
const entity_mob = @import("../mob.zig");
const fixed = @import("engine:fixed.zig");

const Herd = @This();

// lengths in subpixels (engine/fixed.zig)
pub const join_reach = fixed.sub(160);
pub const circle = fixed.sub(40);
pub const placed = fixed.sub(10);
pub const call_ticks = 24;
pub const circle_ticks = 90;
pub const scatter_ticks = 180;
// the beds round the ring keep apart up to so many; a grazer more stays out
pub const most = 15;
pub const bed_ring = fixed.sub(20);
pub const bed_behind = fixed.sub(34);
pub const watch = @Vector(2, i32){ 0, fixed.one };

const Row = struct {
    mob: u8 = 0,
    lead: u8 = 0,
    call: u8 = 0,
    scatter: u8 = 0,
    stray: bool = false,
    lone: bool = false,
};

slots: @import("engine:data/slots.zig").Of(Row, entity_mob.max) = .{},

pub fn join(self: *Herd, i: usize, lead: usize) void {
    self.slots.add(i);
    self.slots.at(i).* = .{ .mob = @intCast(i), .lead = @intCast(lead) };
}

pub fn full(self: *const Herd, lead: usize) bool {
    var count: usize = 0;
    for (self.slots.used()) |row| count += @intFromBool(row.lead == lead);
    return count == most;
}

pub fn call_of(self: *const Herd, i: usize) u8 {
    return self.slots.of(i).call;
}

pub fn set_call(self: *Herd, i: usize, ticks: u8) void {
    if (self.slots.has(i)) self.slots.at(i).call = ticks;
}

pub fn tick_call(self: *Herd, i: usize) void {
    if (self.slots.has(i) and self.slots.at(i).call > 1) self.slots.at(i).call -= 1;
}

pub fn scatter_of(self: *const Herd, i: usize) u8 {
    return self.slots.of(i).scatter;
}

pub fn tick_scatter(self: *Herd, i: usize) void {
    self.slots.at(i).scatter -= 1;
}

pub fn reset(self: *Herd, i: usize) void {
    if (!self.slots.has(i)) return;
    const row = self.slots.at(i);
    row.* = .{ .mob = row.mob, .lead = row.lead };
}

pub fn set_stray(self: *Herd, i: usize, on: bool) void {
    if (self.slots.has(i)) self.slots.at(i).stray = on;
}

pub fn is_stray(self: *const Herd, i: usize) bool {
    return self.slots.of(i).stray;
}

pub fn drive(self: *Herd, i: usize, ticks: u8) void {
    if (self.slots.has(i)) self.slots.at(i).scatter = ticks;
}

pub fn release(self: *Herd, i: usize) void {
    if (!self.slots.has(i)) return;
    self.slots.at(i).stray = false;
    self.slots.at(i).lone = true;
}

pub fn nearest_stray(self: *const Herd, mobs: anytype, lead: usize) ?usize {
    var pick: ?usize = null;
    var near: i64 = std.math.maxInt(i64);
    for (self.slots.used()) |row| {
        const j = row.mob;
        if (row.lead != lead or !row.stray) continue;
        if (!mobs.alive(j)) continue;
        const squared = fixed.squared(mobs.middle(j) - mobs.middle(lead));
        if (squared >= near) continue;
        near = squared;
        pick = j;
    }
    return pick;
}

pub fn release_others(self: *Herd, lead: usize, keep: usize) void {
    for (self.slots.used()) |row| {
        if (row.lead == lead and row.stray and row.mob != keep) self.release(row.mob);
    }
}

pub fn leader(self: *const Herd, mobs: anytype, i: usize) ?usize {
    if (!self.slots.has(i) or self.slots.of(i).lone) return null;
    const lead = self.slots.of(i).lead;
    return if (mobs.alive(lead)) lead else null;
}

/// a live grazer still follows `lead`
pub fn any(self: *const Herd, mobs: anytype, lead: usize) bool {
    for (self.slots.used()) |row| {
        if (row.lead == lead and !row.lone and mobs.alive(row.mob)) return true;
    }
    return false;
}

fn member(mobs: anytype, row: *const Row, lead: usize) bool {
    const ours = row.lead == lead and mobs.alive(row.mob);
    return ours and row.scatter == 0 and !row.lone;
}

pub fn busy(self: *const Herd, mobs: anytype, lead: usize) bool {
    for (self.slots.used()) |*row| {
        if (!member(mobs, row, lead)) continue;
        if (row.call > 0) return true;
        switch (mobs.state[row.mob]) {
            .windup, .lunge, .gap, .again, .recover => return true,
            else => {},
        }
    }
    return false;
}

pub fn spot(
    self: *const Herd,
    mobs: anytype,
    lead: usize,
    target: @Vector(2, i32),
) ?@Vector(2, i32) {
    var sum: @Vector(2, i32) = .{ 0, 0 };
    var count: i32 = 0;
    for (self.slots.used()) |*row| if (member(mobs, row, lead)) {
        sum += mobs.middle(row.mob);
        count += 1;
    };
    if (count == 0) return null;
    // the way from the members' middle, scaled by their count: no divide
    const away = fixed.unit(target * @as(@Vector(2, i32), @splat(count)) - sum);
    return target + fixed.scale(away, circle);
}

pub fn whistle(self: *Herd, mobs: anytype, lead: usize, target: @Vector(2, i32)) bool {
    var pick: ?*Row = null;
    var near: i64 = std.math.maxInt(i64);
    for (self.slots.used()) |*row| {
        const j = row.mob;
        if (!member(mobs, row, lead)) continue;
        if (mobs.state[j] != .patrol and mobs.state[j] != .chase) continue;
        const squared = fixed.squared(mobs.middle(j) - target);
        const reach = mobs.spot_reach(j);
        if (squared >= @as(i64, reach) * reach or squared >= near) continue;
        near = squared;
        pick = row;
    }
    const row = pick orelse return false;
    row.call = call_ticks + 1;
    mobs.state[lead] = .alert;
    mobs.timer[lead] = call_ticks;
    return true;
}

pub fn scatter_from(self: *Herd, mobs: anytype, lead: usize) void {
    const from = mobs.middle(lead);
    for (self.slots.used()) |*row| if (member(mobs, row, lead)) {
        const j = row.mob;
        const mid = mobs.middle(j);
        mobs.state[j] = .patrol;
        row.call = 0;
        row.scatter = scatter_ticks;
        mobs.aim[j] = fixed.unit(mid - from);
    };
}

// the night: the herd beds in a ring behind its leader's home, the leader at the edge watching
pub fn bed(self: *const Herd, mobs: anytype, i: usize) ?@Vector(2, i32) {
    if (mobs.row(i).herd == .leader) return mobs.home[i];
    const lead = self.leader(mobs, i) orelse return null;
    if (mobs.state[lead] != .patrol) return null;
    var place: usize = 0;
    var count: usize = 0;
    for (self.slots.used()) |row| {
        if (row.lead != lead or row.lone) continue;
        if (row.mob == i) place = count;
        count += 1;
    }
    const ring = mobs.home_middle(lead) - fixed.scale(watch, bed_behind);
    const own = mobs.home_middle(i) - mobs.home[i];
    return ring + bed_spots[count][place] - own;
}

// a herd of `count` beds evenly round the ring, place k at (k + 1/2) / count of the turn
const bed_spots = blk: {
    @setEvalBranchQuota(10 * most * most);
    var out: [most + 1][most]@Vector(2, i32) = @splat(@splat(.{ 0, 0 }));
    for (1..most + 1) |count| for (0..count) |place| {
        const share = (@as(f64, @floatFromInt(place)) + 0.5) / @as(f64, @floatFromInt(count));
        const angle = 2 * std.math.pi * share;
        const ring: f64 = @floatFromInt(bed_ring);
        const way = @Vector(2, f64){ @cos(angle), @sin(angle) };
        out[count][place] = @intFromFloat(@round(way * @as(@Vector(2, f64), @splat(ring))));
    };
    break :blk out;
};
