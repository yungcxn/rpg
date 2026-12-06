//! the herd table: the grazers that follow a leading robot, a slot each, in robot order

const std = @import("std");
const types = @import("types.zig");
const vec = @import("vec.zig");

const Herd = @This();

pub const max = types.max;
pub const join_px = 160.0;
pub const circle_px = 40.0;
pub const placed_px = 10.0;
pub const call_ticks = 24;
pub const circle_ticks = 90;
pub const scatter_ticks = 180;
const no_slot = 255;

n: u8 = 0,
robot: [max]u8 = undefined,
lead: [max]u8 = undefined,
call: [max]u8 = @splat(0),
scatter: [max]u8 = @splat(0),
stray: [max]bool = @splat(false),
lone: [max]bool = @splat(false),
slot: [max]u8 = @splat(no_slot),

pub fn join(h: *Herd, i: usize, lead: usize) void {
    h.slot[i] = h.n;
    h.robot[h.n] = @intCast(i);
    h.lead[h.n] = @intCast(lead);
    h.n += 1;
}

pub fn call_of(h: *const Herd, i: usize) u8 {
    return if (h.slot[i] == no_slot) 0 else h.call[h.slot[i]];
}

pub fn set_call(h: *Herd, i: usize, ticks: u8) void {
    if (h.slot[i] != no_slot) h.call[h.slot[i]] = ticks;
}

pub fn tick_call(h: *Herd, i: usize) void {
    if (h.slot[i] != no_slot and h.call[h.slot[i]] > 1) h.call[h.slot[i]] -= 1;
}

pub fn scatter_of(h: *const Herd, i: usize) u8 {
    return if (h.slot[i] == no_slot) 0 else h.scatter[h.slot[i]];
}

pub fn tick_scatter(h: *Herd, i: usize) void {
    h.scatter[h.slot[i]] -= 1;
}

pub fn reset(h: *Herd, i: usize) void {
    if (h.slot[i] == no_slot) return;
    h.call[h.slot[i]] = 0;
    h.scatter[h.slot[i]] = 0;
    h.stray[h.slot[i]] = false;
    h.lone[h.slot[i]] = false;
}

pub fn set_stray(h: *Herd, i: usize, on: bool) void {
    if (h.slot[i] != no_slot) h.stray[h.slot[i]] = on;
}

pub fn is_stray(h: *const Herd, i: usize) bool {
    return h.slot[i] != no_slot and h.stray[h.slot[i]];
}

pub fn drive(h: *Herd, i: usize, ticks: u8) void {
    if (h.slot[i] != no_slot) h.scatter[h.slot[i]] = ticks;
}

pub fn release(h: *Herd, i: usize) void {
    if (h.slot[i] == no_slot) return;
    h.stray[h.slot[i]] = false;
    h.lone[h.slot[i]] = true;
}

pub fn nearest_stray(h: *const Herd, r: anytype, l: usize) ?usize {
    var pick: ?usize = null;
    var near: f32 = std.math.floatMax(f32);
    for (0..h.n) |s| {
        const j = h.robot[s];
        if (h.lead[s] != l or !h.stray[s] or !r.alive(j)) continue;
        const d = vec.distance(r.middle(j), r.middle(l));
        if (d >= near) continue;
        near = d;
        pick = j;
    }
    return pick;
}

pub fn release_others(h: *Herd, l: usize, keep: usize) void {
    for (0..h.n) |s| {
        if (h.lead[s] == l and h.stray[s] and h.robot[s] != keep) h.release(h.robot[s]);
    }
}

pub fn leader(h: *const Herd, r: anytype, i: usize) ?usize {
    if (h.slot[i] == no_slot or h.lone[h.slot[i]]) return null;
    const l = h.lead[h.slot[i]];
    return if (r.alive(l)) l else null;
}

fn member(h: *const Herd, r: anytype, s: usize, l: usize) bool {
    return h.lead[s] == l and r.alive(h.robot[s]) and h.scatter[s] == 0 and !h.lone[s];
}

pub fn busy(h: *const Herd, r: anytype, l: usize) bool {
    for (0..h.n) |s| {
        if (!h.member(r, s, l)) continue;
        if (h.call[s] > 0) return true;
        switch (r.state[h.robot[s]]) {
            .windup, .lunge, .gap, .again, .recover => return true,
            else => {},
        }
    }
    return false;
}

pub fn spot(h: *const Herd, r: anytype, l: usize, target: [2]f32) ?[2]f32 {
    var sum = [2]f32{ 0, 0 };
    var n: f32 = 0;
    for (0..h.n) |s| if (h.member(r, s, l)) {
        const m = r.middle(h.robot[s]);
        sum = .{ sum[0] + m[0], sum[1] + m[1] };
        n += 1;
    };
    if (n == 0) return null;
    const away = vec.unit(.{ target[0] - sum[0] / n, target[1] - sum[1] / n });
    return .{ target[0] + away[0] * circle_px, target[1] + away[1] * circle_px };
}

pub fn whistle(h: *Herd, r: anytype, l: usize, target: [2]f32) bool {
    var pick: ?usize = null;
    var near: f32 = std.math.floatMax(f32);
    for (0..h.n) |s| {
        const j = h.robot[s];
        if (!h.member(r, s, l) or (r.state[j] != .patrol and r.state[j] != .chase)) continue;
        const d = vec.distance(r.middle(j), target);
        if (d >= r.row(j).senses.spot or d >= near) continue;
        near = d;
        pick = s;
    }
    const s = pick orelse return false;
    h.call[s] = call_ticks + 1;
    r.state[l] = .alert;
    r.timer[l] = call_ticks;
    return true;
}

pub fn scatter_from(h: *Herd, r: anytype, l: usize) void {
    const from = r.middle(l);
    for (0..h.n) |s| if (h.member(r, s, l)) {
        const j = h.robot[s];
        const m = r.middle(j);
        r.state[j] = .patrol;
        h.call[s] = 0;
        h.scatter[s] = scatter_ticks;
        r.aim[j] = vec.unit(.{ m[0] - from[0], m[1] - from[1] });
    };
}
