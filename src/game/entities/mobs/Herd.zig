//! the herd table: the grazers that follow a leading mob, a slot each, in mob order

const std = @import("std");
const types = @import("types.zig");
const Slots = @import("engine").Slots;
const vecmath = @import("engine").vecmath;

const Herd = @This();

pub const max = types.max;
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

slots: Slots(Row, types.max) = .{},

pub fn join(h: *Herd, i: usize, lead: usize) void {
    h.slots.add(i);
    h.slots.at(i).* = .{ .mob = @intCast(i), .lead = @intCast(lead) };
}

pub fn call_of(h: *const Herd, i: usize) u8 {
    return h.slots.of(i).call;
}

pub fn set_call(h: *Herd, i: usize, ticks: u8) void {
    if (h.slots.has(i)) h.slots.at(i).call = ticks;
}

pub fn tick_call(h: *Herd, i: usize) void {
    if (h.slots.has(i) and h.slots.at(i).call > 1) h.slots.at(i).call -= 1;
}

pub fn scatter_of(h: *const Herd, i: usize) u8 {
    return h.slots.of(i).scatter;
}

pub fn tick_scatter(h: *Herd, i: usize) void {
    h.slots.at(i).scatter -= 1;
}

pub fn reset(h: *Herd, i: usize) void {
    if (!h.slots.has(i)) return;
    const row = h.slots.at(i);
    row.* = .{ .mob = row.mob, .lead = row.lead };
}

pub fn set_stray(h: *Herd, i: usize, on: bool) void {
    if (h.slots.has(i)) h.slots.at(i).stray = on;
}

pub fn is_stray(h: *const Herd, i: usize) bool {
    return h.slots.of(i).stray;
}

pub fn drive(h: *Herd, i: usize, ticks: u8) void {
    if (h.slots.has(i)) h.slots.at(i).scatter = ticks;
}

pub fn release(h: *Herd, i: usize) void {
    if (!h.slots.has(i)) return;
    h.slots.at(i).stray = false;
    h.slots.at(i).lone = true;
}

pub fn nearest_stray(h: *const Herd, r: anytype, l: usize) ?usize {
    var pick: ?usize = null;
    var near: f32 = std.math.floatMax(f32);
    for (h.slots.used()) |row| {
        const j = row.mob;
        if (row.lead != l or !row.stray or !r.alive(j)) continue;
        const d = vecmath.distance(r.middle(j), r.middle(l));
        if (d >= near) continue;
        near = d;
        pick = j;
    }
    return pick;
}

pub fn release_others(h: *Herd, l: usize, keep: usize) void {
    for (h.slots.used()) |row| {
        if (row.lead == l and row.stray and row.mob != keep) h.release(row.mob);
    }
}

pub fn leader(h: *const Herd, r: anytype, i: usize) ?usize {
    if (!h.slots.has(i) or h.slots.of(i).lone) return null;
    const l = h.slots.of(i).lead;
    return if (r.alive(l)) l else null;
}

fn member(r: anytype, row: *const Row, l: usize) bool {
    return row.lead == l and r.alive(row.mob) and row.scatter == 0 and !row.lone;
}

pub fn busy(h: *const Herd, r: anytype, l: usize) bool {
    for (h.slots.used()) |*row| {
        if (!member(r, row, l)) continue;
        if (row.call > 0) return true;
        switch (r.state[row.mob]) {
            .windup, .lunge, .gap, .again, .recover => return true,
            else => {},
        }
    }
    return false;
}

pub fn spot(h: *const Herd, r: anytype, l: usize, target: @Vector(2, f32)) ?@Vector(2, f32) {
    var sum = @Vector(2, f32){ 0, 0 };
    var n: f32 = 0;
    for (h.slots.used()) |*row| if (member(r, row, l)) {
        const m = r.middle(row.mob);
        sum = sum + m;
        n += 1;
    };
    if (n == 0) return null;
    const away = vecmath.unit(.{ target[0] - sum[0] / n, target[1] - sum[1] / n });
    return .{ target[0] + away[0] * circle_px, target[1] + away[1] * circle_px };
}

pub fn whistle(h: *Herd, r: anytype, l: usize, target: @Vector(2, f32)) bool {
    var pick: ?*Row = null;
    var near: f32 = std.math.floatMax(f32);
    for (h.slots.used()) |*row| {
        const j = row.mob;
        if (!member(r, row, l) or (r.state[j] != .patrol and r.state[j] != .chase)) continue;
        const d = vecmath.distance(r.middle(j), target);
        if (d >= r.spot_px(j) or d >= near) continue;
        near = d;
        pick = row;
    }
    const row = pick orelse return false;
    row.call = call_ticks + 1;
    r.state[l] = .alert;
    r.timer[l] = call_ticks;
    return true;
}

pub fn scatter_from(h: *Herd, r: anytype, l: usize) void {
    const from = r.middle(l);
    for (h.slots.used()) |*row| if (member(r, row, l)) {
        const j = row.mob;
        const m = r.middle(j);
        r.state[j] = .patrol;
        row.call = 0;
        row.scatter = scatter_ticks;
        r.aim[j] = vecmath.unit(m - from);
    };
}

// the night: the herd beds in a ring behind its leader's home, the leader at the edge watching
pub fn bed(h: *const Herd, r: anytype, i: usize) ?@Vector(2, f32) {
    if (r.row(i).herd == .leader) return r.home[i];
    const l = h.leader(r, i) orelse return null;
    if (r.state[l] != .patrol) return null;
    var k: f32 = 0;
    var n: f32 = 0;
    for (h.slots.used()) |row| {
        if (row.lead != l or row.lone) continue;
        if (row.mob == i) k = n;
        n += 1;
    }
    const half = r.row(l).size / 2;
    const ring = @Vector(2, f32){
        r.home[l][0] + half - watch[0] * bed_behind_px,
        r.home[l][1] + half - watch[1] * bed_behind_px,
    };
    const angle = 2 * std.math.pi * (k + 0.5) / n;
    const own = r.row(i).size / 2;
    return .{
        ring[0] + @cos(angle) * bed_ring_px - own,
        ring[1] + @sin(angle) * bed_ring_px - own,
    };
}
