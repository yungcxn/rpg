//! the zombie's candelabra as a thing: where its foot is, how it swings, where its flames were

/// px of the world as seen, the middle of its claws
foot: [2]f64 = .{ 0, 0 },
stands: lampstand.Stands = .{},
/// degrees a frame it tips
tips: f64 = 0,
/// px its foot went in this tick
went: [2]f64 = .{ 0, 0 },
/// how much brighter it burns for a moment
flare: f64 = 0,
/// where its wicks were, a frame each, oldest first
trail: [lampstand_px.traces_most]lampstand_px.Trace = @splat(@splat(.{ 0, 0 })),
traces: u8 = 0,
/// it comes round to his other side: from where, round his feet, how it goes
round: ?Round = null,
last_told: ?Told = null,

const std = @import("std");
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const number = @import("../../../art/base/number.zig");
const lampstand = @import("../../../art/form/zombie/lampstand.zig");
const lampstand_px = @import("../../../art/form/zombie/lampstand_px.zig");
const Hoop = @import("Hoop.zig");
const Told = @import("../../../art/form/zombie/lamp_places.zig").Told;

const Stand = @This();
const Dir = SheetStrip.Dir;
const deg = std.math.pi / 180.0;

const Round = struct {
    from: [2]f64,
    /// px it goes aside of the straight way, at the most
    aside: [2]f64,
    ticks: u8 = 0,
    takes: u8,
};
const turns_in = 20;
const quarter_in = 12;

/// degrees a tick a move may turn it, and what is left of one that was cut
const most_struck = 30;
const most_left = 6;
/// it is hauled up from there on, not swung
const swings_to = 35;

/// what of him it goes by on this tick
pub const Seen = struct {
    told: Told,
    /// his feet, px of the world as seen
    him: [2]f64,
    dir: Dir,
    strikes: bool,
};

/// as before its first use; the trail stays as it is, none of it counts
pub fn clear(self: *Stand) void {
    self.foot = .{ 0, 0 };
    self.stands = .{};
    self.tips = 0;
    self.went = .{ 0, 0 };
    self.flare = 0;
    self.traces = 0;
    self.round = null;
    self.last_told = null;
}

/// upright in his hands
pub fn put(self: *Stand, level: u2, seen: Seen) void {
    const left = self.stands.left;
    self.clear();
    self.stands = .{ .level = level, .way = seen.told.way, .left = left };
    if (seen.dir == .left) self.stands.faces = -1;
    self.foot = goal_of(seen);
}

fn goal_of(seen: Seen) [2]f64 {
    return .{ seen.him[0] + seen.told.at[0], seen.him[1] + seen.told.at[1] };
}

/// he looks `to` now, not `from`: it comes round after him
pub fn turns(self: *Stand, him: [2]f64, from: Dir, to: Dir) void {
    const whole = (from.way() == -to.way())[0] and (from.way() == -to.way())[1];
    // behind his back; from the front and behind round by the side of his iron hand
    const behind = [2]f64{ 0, -5 };
    const aside: [2]f64 = switch (from) {
        .down => if (whole) .{ -13, 0 } else behind,
        .up => if (whole) .{ 13, 0 } else behind,
        .left, .right => behind,
    };
    self.round = .{
        .from = .{ self.foot[0] - him[0], self.foot[1] - him[1] },
        .aside = aside,
        .takes = if (whole) turns_in else quarter_in,
    };
}

/// swept to his other side: its arms are set the other way round
pub fn swept(self: *Stand, sideways: bool) void {
    self.stands.faces = -self.stands.faces;
    // half a turn on its foot is the same
    if (!sideways) self.stands.yaw = 0;
}

pub fn step(self: *Stand, seen: Seen) void {
    const is_new = if (self.last_told) |last| !std.meta.eql(last, seen.told) else true;
    self.last_told = seen.told;
    // a frame of his is two ticks: on its first it is half way there
    const share: f64 = if (is_new) 0.5 else 1;
    self.goes(seen, share);
    self.leans(seen, share);
    self.flare *= 0.921954;
}

fn goes(self: *Stand, seen: Seen, share: f64) void {
    const was = self.foot;
    if (self.round) |*round| {
        round.ticks += 1;
        const gone = @as(f64, @floatFromInt(round.ticks)) / @as(f64, @floatFromInt(round.takes));
        const eased = gone * gone * (3 - 2 * gone);
        const aside = trig.sin(eased * std.math.pi);
        for (&self.foot, 0..) |*px, axis| {
            const off = number.mix(round.from[axis], seen.told.at[axis], eased);
            px.* = seen.him[axis] + off + round.aside[axis] * aside;
        }
        if (round.ticks >= round.takes) self.round = null;
    } else {
        const goal = goal_of(seen);
        // drawn to its place: three quarters of the way across a frame, half of it down
        const drawn = [2]f64{ 0.5, 0.292893 };
        for (&self.foot, goal, drawn) |*px, to, pulls| {
            px.* += (to - px.*) * if (seen.told.held) pulls else share;
        }
    }
    self.went = .{ self.foot[0] - was[0], self.foot[1] - was[1] };
}

fn leans(self: *Stand, seen: Seen, share: f64) void {
    const own = &self.stands;
    const told = seen.told;
    const across = seen.dir == .left or seen.dir == .right;
    const least = 8;
    const turned = number.past(told.way - own.way + 180, 360) - 180;
    if (@abs(own.tilt) < least or told.free) {
        // it leans where it leaned, told the new way
        const same = trig.cos(turned * deg);
        own.tilt *= same;
        self.tips *= same;
        own.way = told.way;
    } else own.way = number.past(own.way + turned * share, 360);

    const most: f64 = if (seen.strikes) most_struck else most_left;
    const yaws = std.math.clamp((told.yaw - own.yaw) * share, -most, most);
    own.yaw += yaws;
    if (across and own.yaw == 0 and @abs(own.tilt) < 50) {
        own.faces = if (trig.cos(own.way * deg) >= 0) 1 else -1;
    }

    if (!told.free) {
        const gives = std.math.clamp((told.tilt - own.tilt) * share, -most, most);
        own.tilt += gives;
        self.tips = 0;
        return;
    }
    if (@abs(own.tilt) > swings_to) {
        own.tilt -= if (own.tilt > 0) most_left else -most_left;
        self.tips = 0;
        return;
    }
    self.swings(told.tilt - self.dragged(seen.dir));
}

// what its foot going ahead under it does to its head, a frame of it
fn dragged(self: *const Stand, dir: Dir) f64 {
    const down: f64 = switch (dir) {
        .down => 1,
        .up => -1,
        .left, .right => 0,
    };
    return 2 * (self.went[0] * self.stands.faces * 0.5 + self.went[1] * down * 0.8);
}

// the kit's spring a frame is `tips += push - tilt * .16; tips *= .8; tilt += tips`: this is the
// half of it, so that two of them are one of those
fn swings(self: *Stand, push: f64) void {
    const own = &self.stands;
    const tips = 0.910817 * self.tips - 0.068805 * own.tilt + 0.430029 * push;
    own.tilt = 0.430030 * self.tips + 0.949520 * own.tilt + 0.315501 * push;
    self.tips = tips;
}

/// once a frame: where its flames are now, on `wheel` if that is off its trunk; `flies`: they draw
/// a way behind them
pub fn traces_on(self: *Stand, flies: bool, wheel: ?*const Hoop) void {
    if (!flies) {
        const drop = @min(self.traces, 2);
        std.mem.copyForwards(
            lampstand_px.Trace,
            self.trail[0 .. self.traces - drop],
            self.trail[drop..self.traces],
        );
        self.traces -= drop;
        return;
    }
    if (self.traces == self.trail.len) {
        std.mem.copyForwards(
            lampstand_px.Trace,
            self.trail[0 .. self.trail.len - 1],
            self.trail[1..],
        );
        self.traces -= 1;
    }
    const turned = self.stands.turned();
    for (0..lampstand.spots(self.stands.level).len) |nth| {
        const own = &self.trail[self.traces][nth];
        if (wheel) |rolling| {
            const share = @as(f64, @floatFromInt(nth)) / lampstand.candles_most;
            own.* = rolling.rim(share, Hoop.radius);
            continue;
        }
        const at = self.stands.wick(&turned, nth);
        own.* = .{ self.foot[0] + at[0], self.foot[1] + at[1] };
    }
    self.traces += 1;
}

/// how short its candles are, 0 to 1
pub fn hot(self: *const Stand) f64 {
    return 1 - self.stands.left;
}

/// the top of its shaft, px of the world as seen on the ground
pub fn head(self: *const Stand) [2]f64 {
    const top = self.stands.top();
    return .{ self.foot[0] + top[0], self.foot[1] + top[2] * 0.5 };
}

test {
    _ = @import("test_stand.zig");
}
