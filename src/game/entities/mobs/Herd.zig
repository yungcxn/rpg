//! the herd table: the grazers that follow a leading mob, a slot each, in mob order

const std = @import("std");
const types = @import("types.zig");
const engine_vecmath = @import("engine:vecmath.zig");

const Herd = @This();

pub const join_px = 160.0;
pub const circle_px = 40.0;
pub const placed_px = 10.0;
pub const call_ticks = 24;
pub const circle_ticks = 90;
pub const scatter_ticks = 180;
pub const bed_ring_px = 20.0;
pub const bed_behind_px = 34.0;
pub const watch = @Vector(2, f32){ 0, 1 };

const Row = struct {
    mob: u8 = 0,
    lead: u8 = 0,
    call: u8 = 0,
    scatter: u8 = 0,
    stray: bool = false,
    lone: bool = false,
};

slots: @import("engine:data/Slots.zig").Slots(Row, types.max) = .{},

pub fn join(self: *Herd, i: usize, lead: usize) void {
    self.slots.add(i);
    self.slots.at(i).* = .{ .mob = @intCast(i), .lead = @intCast(lead) };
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
    var near: f32 = std.math.floatMax(f32);
    for (self.slots.used()) |row| {
        const j = row.mob;
        if (row.lead != lead or !row.stray) continue;
        if (!mobs.alive(j)) continue;
        const distance = engine_vecmath.distance(mobs.middle(j), mobs.middle(lead));
        if (distance >= near) continue;
        near = distance;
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
    target: @Vector(2, f32),
) ?@Vector(2, f32) {
    var sum = @Vector(2, f32){ 0, 0 };
    var count: f32 = 0;
    for (self.slots.used()) |*row| if (member(mobs, row, lead)) {
        const mid = mobs.middle(row.mob);
        sum = sum + mid;
        count += 1;
    };
    if (count == 0) return null;
    const away = engine_vecmath.unit(.{ target[0] - sum[0] / count, target[1] - sum[1] / count });
    return .{ target[0] + away[0] * circle_px, target[1] + away[1] * circle_px };
}

pub fn whistle(self: *Herd, mobs: anytype, lead: usize, target: @Vector(2, f32)) bool {
    var pick: ?*Row = null;
    var near: f32 = std.math.floatMax(f32);
    for (self.slots.used()) |*row| {
        const j = row.mob;
        if (!member(mobs, row, lead)) continue;
        if (mobs.state[j] != .patrol and mobs.state[j] != .chase) continue;
        const distance = engine_vecmath.distance(mobs.middle(j), target);
        if (distance >= mobs.spot_px(j) or distance >= near) continue;
        near = distance;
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
        mobs.aim[j] = engine_vecmath.unit(mid - from);
    };
}

// the night: the herd beds in a ring behind its leader's home, the leader at the edge watching
pub fn bed(self: *const Herd, mobs: anytype, i: usize) ?@Vector(2, f32) {
    if (mobs.row(i).herd == .leader) return mobs.home[i];
    const lead = self.leader(mobs, i) orelse return null;
    if (mobs.state[lead] != .patrol) return null;
    var place: f32 = 0;
    var count: f32 = 0;
    for (self.slots.used()) |row| {
        if (row.lead != lead or row.lone) continue;
        if (row.mob == i) place = count;
        count += 1;
    }
    const half = mobs.row(lead).size / 2;
    const ring = @Vector(2, f32){
        mobs.home[lead][0] + half - watch[0] * bed_behind_px,
        mobs.home[lead][1] + half - watch[1] * bed_behind_px,
    };
    const angle = 2 * std.math.pi * (place + 0.5) / count;
    const own = mobs.row(i).size / 2;
    return .{
        ring[0] + @cos(angle) * bed_ring_px - own,
        ring[1] + @sin(angle) * bed_ring_px - own,
    };
}
