//! the zombie's plough as a thing: where its share is, how it trails on its rope, how it is heaved

/// px of the world as seen: where its share meets the ground
at: [2]f64 = .{ 0, 0 },
lies: ploughshare.Lies = .{},
/// px its rope hangs through
sag: f64 = rests_sag,
/// how far its wheel has rolled (level 2)
wheel: f64 = 0,
/// px it went in this tick
went: [2]f64 = .{ 0, 0 },
/// it is heaved round him, or drawn straight behind him
round: ?Round = null,
/// how it lay, a frame each, the oldest first, the last is the one shown
trail: [ploughshare_px.streaks_most + 1]Was = @splat(.{}),
traces: u8 = 0,
/// ticks it still leaves streaks
streaks: u8 = 0,

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const number = @import("../../../art/base/number.zig");
const world_grid = @import("../../../world/grid.zig");
const ploughshare = @import("../../../art/form/zombie/ploughshare.zig");
const ploughshare_px = @import("../../../art/form/zombie/ploughshare_px.zig");

// the rule: Plough.follow of agent/workfiles/art/zombie/plough.py and swing of game/furrow.py, a
// frame of theirs is two ticks
const Share = @This();

/// px the rope hangs through as nothing pulls at it
const rests_sag = 5;
const Dir = SheetStrip.Dir;
const deg = std.math.pi / 180.0;
const slant = ploughshare.slant;
const rope = ploughshare.rope;

/// px off him it lies as he has heaved it behind him
pub const behind_px = rope * 0.92;
/// px a tick the rope draws it, degrees it turns after him, nearer than this it stays as it lies
const drawn_px = 2.5;
const turned_most = 7;
const turns_past = 14;
/// px of rope behind something solid till it is dragged through
const caught_px = 18;
const wheel_px = 5;

pub const Was = struct { at: [2]f64 = .{ 0, 0 }, lies: ploughshare.Lies = .{}, wheel: f64 = 0 };

const Round = struct {
    /// px of the ground off him, and degrees round him: 0 right, 90 toward us
    far: [2]f64,
    angle: [2]f64,
    /// what its beam points past him as this begins
    off: f64,
    ticks: u8 = 0,
    takes: u8,
};

/// the way he looks in degrees
pub fn angle_of(dir: Dir) f64 {
    return switch (dir) {
        .right => 0,
        .down => 90,
        .left => 180,
        .up => 270,
    };
}

/// px of the ground
fn off_him(self: *const Share, him: [2]f64) [2]f64 {
    return .{ self.at[0] - him[0], (self.at[1] - him[1]) / slant };
}

fn turned(degrees: f64) f64 {
    return number.past(degrees + 180, 360) - 180;
}

/// it lies behind him, as he takes it up
pub fn put(self: *Share, level: u2, him: [2]f64, dir: Dir) void {
    const angle = angle_of(dir);
    // a field each: what traces does not count of the trail stays stale, all of it is a memcpy
    self.lies = .{ .level = level, .yaw = angle };
    self.sag = rests_sag;
    self.wheel = 0;
    self.went = .{ 0, 0 };
    self.round = null;
    self.traces = 0;
    self.streaks = 0;
    self.at = .{
        him[0] - behind_px * trig.cos(angle * deg),
        him[1] - behind_px * trig.sin(angle * deg) * slant,
    };
}

pub fn far_from(self: *const Share, him: [2]f64) f64 {
    const off = self.off_him(him);
    return trig.hypot(off[0], off[1]);
}

/// he turned round to `to`: past the side toward us, from the front and behind past his iron hand
pub fn heaves(self: *Share, him: [2]f64, to: Dir, takes: u8) void {
    const off = self.off_him(him);
    const from = number.past(trig.atan2(off[1], off[0]) / deg, 360);
    const ends: f64 = switch (to) {
        .right => 180,
        .left => 0,
        .down => 270,
        .up => 90,
    };
    const begins: f64 = switch (to) {
        // by 90 up to 180
        .right => if (from > 270) from - 360 else from,
        // by 90 down to 0
        .left => if (from >= 270) from - 360 else from,
        // by his left: from under him up to 270, from over him down to 90
        .down, .up => from,
    };
    self.goes_round(him, .{ begins, ends }, takes);
}

/// drawn straight behind him, by the shorter way, out to the rope's end
pub fn straightens(self: *Share, him: [2]f64, dir: Dir, takes: u8) void {
    const off = self.off_him(him);
    const from = trig.atan2(off[1], off[0]) / deg;
    const turns = turned(angle_of(dir) + 180 - from);
    const near = 4;
    if (@abs(turns) < near and @abs(self.far_from(him) - behind_px) < near) return;
    self.goes_round(him, .{ from, from + turns }, takes);
}

fn goes_round(self: *Share, him: [2]f64, angle: [2]f64, takes: u8) void {
    self.round = .{
        .far = .{ self.far_from(him), behind_px },
        .angle = angle,
        .off = turned(self.lies.yaw - angle[0] - 180),
        .takes = takes,
    };
}

/// true while it goes round him
pub fn steps_round(self: *Share, him: [2]f64) bool {
    const round = if (self.round) |*own| own else return false;
    round.ticks += 1;
    const gone = @as(f64, @floatFromInt(round.ticks)) / @as(f64, @floatFromInt(round.takes));
    const eased = gone * gone * (3 - 2 * gone);
    const angle = number.mix(round.angle[0], round.angle[1], eased);
    const far = number.mix(round.far[0], round.far[1], eased);
    self.goes(.{
        him[0] + far * trig.cos(angle * deg),
        him[1] + far * trig.sin(angle * deg) * slant,
    });
    self.lies.yaw = number.past(angle + 180 + round.off * (1 - eased), 360);
    self.streaks = 4;
    if (round.ticks >= round.takes) self.round = null;
    return true;
}

pub fn goes(self: *Share, to: [2]f64) void {
    self.went = .{ to[0] - self.at[0], to[1] - self.at[1] };
    self.at = to;
    const along = self.went[0] * trig.cos(self.lies.yaw * deg) +
        self.went[1] / slant * trig.sin(self.lies.yaw * deg);
    self.wheel = number.past(self.wheel + along / wheel_px, std.math.tau);
}

/// it slides after him at the end of its rope, round what is solid
pub fn follows(self: *Share, him: [2]f64, solid: *const world_grid.Tiles.Solid) void {
    self.lies.sunk = 0;
    self.lies.lift = 0;
    self.lies.pitch = ploughshare.slides;
    self.went = .{ 0, 0 };
    const off = self.off_him(him);
    const far = trig.hypot(off[0], off[1]);
    if (far > rope) {
        const share = @min(far - rope, drawn_px) / far;
        const by = [2]f64{ -off[0] * share, -off[1] * share * slant };
        const pulled = far > rope + caught_px;
        var to = self.at;
        for (0..2) |axis| {
            var next = to;
            next[axis] += by[axis];
            if (pulled or !blocked(next, solid)) to = next;
        }
        self.goes(to);
    }
    if (far > turns_past) {
        const points = trig.atan2(-off[1], -off[0]) / deg;
        // half of what is left a frame
        const turns = turned(points - self.lies.yaw) * 0.292893;
        const least = -turned_most;
        const next = self.lies.yaw + std.math.clamp(turns, least, turned_most);
        self.lies.yaw = number.past(next, 360);
    }
}

fn blocked(at: [2]f64, solid: *const world_grid.Tiles.Solid) bool {
    const spot = fixed.from_floats(.{ @floatCast(at[0]), @floatCast(at[1]) });
    return world_grid.Tiles.first_solid_in(solid, fixed.box_about(spot, .{ 6, 4 })) != null;
}

/// once a frame: its rope sinks or is drawn tight, its streaks go on or fade. `him`: where the
/// rope leaves him, px off his feet right, down the view and up
pub fn frames(self: *Share, feet: [2]f64, him: [3]f64) void {
    const level = self.lies.level;
    const own = self.tied(feet);
    for (0..ploughshare.strands(level)) |nth| {
        self.sag = ploughshare.hangs(level, self.sag, ploughshare.strand(nth, him, own).long);
    }
    if (self.streaks == 0) {
        self.traces = 0;
        return;
    }
    self.streaks -= 1;
    if (self.traces == self.trail.len) {
        std.mem.copyForwards(Was, self.trail[0 .. self.trail.len - 1], self.trail[1..]);
        self.traces -= 1;
    }
    self.trail[self.traces] = .{ .at = self.at, .lies = self.lies, .wheel = self.wheel };
    self.traces += 1;
}

/// where its rope is tied to it, off his feet
pub fn tied(self: *const Share, feet: [2]f64) [3]f64 {
    const tie = self.lies.tie();
    return .{ self.at[0] - feet[0] + tie[0], self.at[1] - feet[1] + tie[1], tie[2] };
}

test "share: on a loose rope it stays, at its end it slides after him, its beam to him" {
    const t = std.testing;
    const solid: world_grid.Tiles.Solid = .empty;
    for (std.enums.values(Dir)) |dir| {
        var share: Share = .{};
        var him = [2]f64{ 400, 400 };
        share.put(1, him, dir);
        const was = share.at;
        const way = dir.way();
        for (0..120) |tick| {
            him[0] += @floatFromInt(way[0]);
            him[1] += @as(f64, @floatFromInt(way[1])) * slant;
            share.follows(him, &solid);
            if (tick == 2) try t.expectEqual(was, share.at);
        }
        try t.expectApproxEqAbs(rope, share.far_from(him), 0.01);
        try t.expectApproxEqAbs(0, turned(share.lies.yaw - angle_of(dir)), 0.5);
    }
}

test "share: heaved round it ends at the rope's end behind him, whichever way he turned" {
    const t = std.testing;
    const him = [2]f64{ 400, 400 };
    const opposite = @import("../../../player/form/zombie/candelabra.zig").opposite;
    for (std.enums.values(Dir)) |dir| {
        var share: Share = .{};
        share.put(2, him, dir);
        const to = opposite(dir);
        share.heaves(him, to, 22);
        var ticks: usize = 0;
        while (share.steps_round(him)) ticks += 1;
        try t.expectEqual(22, ticks);
        var want: Share = .{};
        want.put(2, him, to);
        for (want.at, share.at) |px, got| try t.expectApproxEqAbs(px, got, 0.01);
        try t.expectApproxEqAbs(0, turned(share.lies.yaw - angle_of(to)), 0.01);
        // near him and to his side it is drawn out behind him
        share.at = .{ 405, 412 };
        share.straightens(him, to, 16);
        while (share.steps_round(him)) {}
        for (want.at, share.at) |px, got| try t.expectApproxEqAbs(px, got, 0.01);
    }
}
