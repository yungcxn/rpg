//! a bead of the Colony at its trade: the strip it plays and where that has it in the world

const Trade = @This();

const std = @import("std");
const form_pack = @import("form_pack");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const BeadLine = @import("../../../fight/form/alien/BeadLine.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const beast = @import("beast.zig");

const Tables = alien_pack.Tables;
pub const Beads = Tables.Of(.colonybead);

/// what a bead does; on, big_on: once more; back: home through them; miss: nobody was there;
/// grow: the others go into it; spot, spot2: on this side of the foe and beyond, last: the last
/// of them; beast: hooked to the others, once round him
pub const Phase = enum { light, on, back, miss, grow, big, big_on, spot, spot2, last, beast };

const strips = blk: {
    @setEvalBranchQuota(100_000);
    const Row = std.EnumArray(Phase, ?Beads.Move);
    var out: std.EnumArray(BeadLine.Kind, Row) = .initFill(.initFill(null));
    for (std.enums.values(BeadLine.Kind)) |kind| for (std.enums.values(Phase)) |phase| {
        const name = @tagName(kind) ++ if (phase == .light) "" else "_" ++ @tagName(phase);
        if (@hasField(Beads.Move, name)) out.getPtr(kind).set(phase, @field(Beads.Move, name));
    };
    break :blk out;
};

live: bool = false,
kind: BeadLine.Kind = .sting,
phase: Phase = .light,
/// ticks into the phase; less than 0: it waits for its turn where it hangs
ticks: i32 = 0,
level: u2 = 1,
facing: form_pack.Facing = .right,
flip: bool = false,
/// the key is still held: what had swollen shrinks back to how it hung
settles: bool = false,
/// it has left his arm: what becomes of him stops it no more
thrown: bool = false,
/// where he stood as it left, px
from: [2]f32 = .{ 0, 0 },
/// where it hung as the press came, px off his feet and its height
start: [2]f32 = .{ 0, 0 },
start_up: f32 = 0,
/// where it strikes, px on the ground, and how high
goal: [2]f32 = .{ 0, 0 },
goal_up: f32 = goal_height,
/// where it goes for from now on, a few px a tick
wants: [2]f32 = .{ 0, 0 },
/// somebody stood there as it was thrown
aimed: bool = false,
/// px that one stands nearer to him than the bead can strike: its blow reaches back so far
short: f32 = 0,
/// rounds it has left, one for each other of its kind
rounds: u3 = 0,
/// its place in the line let go
nth: u3 = 0,
/// those this stretch has struck
met: Mobs.Set = .empty,
met_dummy: bool = false,
/// blows of this phase that have fallen
blows: u8 = 0,

/// px the sheet's foe stands ahead and its middle is high
pub const goal_ahead = 46;
pub const goal_height = 9;

pub fn has(kind: BeadLine.Kind, phase: Phase, level: u2) bool {
    const move = strips.getPtrConst(kind).get(phase) orelse return false;
    return Beads.strip(move, level, .right).count > 0;
}

pub fn ticks_of(kind: BeadLine.Kind, phase: Phase, level: u2) u16 {
    const move = strips.getPtrConst(kind).get(phase) orelse return 0;
    return Beads.ticks(move, level, .right);
}

/// ticks into the phase of blow `nth`, null: it has no more
pub fn blow_at(kind: BeadLine.Kind, phase: Phase, level: u2, nth: usize) ?u16 {
    const move = strips.getPtrConst(kind).get(phase) orelse return null;
    const strip = Beads.strip(move, level, .right);
    var from: u16 = 0;
    var before: usize = 0;
    for (Tables.frames[strip.first..][0..strip.count]) |*shown| {
        if (Beads.blow(shown) != null) {
            if (before == nth) return from;
            before += 1;
        }
        from += shown.ticks;
    }
    return null;
}

pub fn begins(self: *Trade, phase: Phase) void {
    self.phase = phase;
    self.ticks = 0;
    self.blows = 0;
    self.settles = false;
    self.meets_anew();
}

pub fn meets_anew(self: *Trade) void {
    self.met = .empty;
    self.met_dummy = false;
}

/// the strip has run out
pub fn over(self: *const Trade) bool {
    if (self.phase == .beast) return self.far() > beast.length;
    return self.ticks >= ticks_of(self.kind, self.phase, self.level);
}

pub fn waits(self: *const Trade) bool {
    return self.ticks < 0 or (self.phase == .beast and self.far() < -beast.joins);
}

/// px along the beast's way
pub fn far(self: *const Trade) f32 {
    return beast.along(self.nth, @intCast(@max(0, self.ticks)));
}

/// where the bead is: its middle stands `up` px over `at`
pub const Spot = struct {
    at: [2]f32,
    up: f32,
    /// px from its middle to its edge
    size: f32,
    /// it strikes from behind the foe
    behind: bool,
    frame: *const Tables.Frame,
    flip: bool,
};

/// `feet`: where he stands now, px
pub fn spot(self: *const Trade, feet: [2]f32) Spot {
    if (self.phase == .beast) return self.on_beast();
    const move = strips.getPtrConst(self.kind).get(self.phase).?;
    const strip = Beads.strip(move, self.level, self.facing);
    const at = Tables.frame_at(strip, @intCast(@max(0, self.ticks)));
    const shown = &Tables.frames[strip.first + at];
    const rest = self.rests();
    const own = placed(shown, self.flip);
    const way = Beads.mark(shown, .way).?;
    const rise = Beads.mark(shown, .rise).?;
    const tall = Beads.mark(shown, .tall).?;
    const ahead = self.sheet_goal();
    const from = if (self.thrown) self.from else feet;
    var ground: [2]f32 = undefined;
    for (0..2) |axis| {
        const start = feet[axis] + self.start[axis] - from[axis] - rest.ground[axis];
        const goal = self.goal[axis] - from[axis] - ahead[axis];
        ground[axis] = from[axis] + own.ground[axis] + hundredths(way[0]) * start +
            hundredths(way[1]) * goal;
    }
    const up = own.up + hundredths(rise[0]) * (self.start_up - rest.up) +
        hundredths(rise[1]) * (self.goal_up - goal_height);
    return .{
        .at = ground,
        .up = @max(1, up),
        .size = @abs(whole(tall[1])) / 2,
        .behind = tall[1] < 0,
        .frame = shown,
        .flip = self.flip,
    };
}

fn on_beast(self: *const Trade) Spot {
    const along = self.far();
    const look = beast.look(along, self.facing, self.flip);
    const place = beast.place(along, self.facing);
    const name: Beads.Move = switch (self.kind) {
        inline else => |kind| if (self.nth == 0)
            @field(Beads.Move, @tagName(kind) ++ "_head")
        else
            @field(Beads.Move, @tagName(kind) ++ "_line"),
    };
    const strip = Beads.strip(name, self.level, look.facing);
    const shown = &Tables.frames[strip.first + look.frame];
    const side: f32 = if (self.flip) -1 else 1;
    var at = [2]f32{ self.from[0] + side * place[0], self.from[1] + place[1] };
    var up = beast.height(self.nth, @max(0, along));
    if (along < 0) {
        const left = -along / beast.joins;
        for (&at, self.from, self.start) |*own, from, start| {
            own.* += (from + start - own.*) * left;
        }
        up += (self.start_up - up) * left;
    }
    return .{
        .at = at,
        .up = up,
        .size = if (self.nth == 0) 12 else 6.5,
        .behind = false,
        .frame = shown,
        .flip = look.flip,
    };
}

const Placed = struct { ground: [2]f32, up: f32 };

fn placed(shown: *const Tables.Frame, flip: bool) Placed {
    const bead = Beads.mark(shown, .bead).?;
    const up = whole(Beads.mark(shown, .tall).?[0]);
    const x = if (flip) -whole(bead[0]) else whole(bead[0]);
    return .{
        .ground = .{ x, whole(bead[1]) + up },
        .up = up,
    };
}

// where the sheet has it hang before he sends it
fn rests(self: *const Trade) Placed {
    const move = strips.getPtrConst(self.kind).get(.light).?;
    const strip = Beads.strip(move, self.level, self.facing);
    return placed(&Tables.frames[strip.first], self.flip);
}

/// where the sheet's foe stands from his feet
pub fn sheet_goal(self: *const Trade) [2]f32 {
    return switch (self.facing) {
        .right => .{ if (self.flip) -goal_ahead else goal_ahead, 0 },
        .down => .{ 0, goal_ahead },
        .up => .{ 0, -goal_ahead },
    };
}

fn whole(own: i8) f32 {
    return @floatFromInt(own);
}
fn hundredths(own: i8) f32 {
    return whole(own) / 100;
}

test "colony: every trade of every bead has its strips, as long to every side, its blows in it" {
    const t = std.testing;
    for (std.enums.values(BeadLine.Kind)) |kind| for (1..alien_pack.levels + 1) |worn| {
        const level: u2 = @intCast(worn);
        for (std.enums.values(Phase)) |phase| {
            const needed = switch (phase) {
                .light, .on, .grow, .big => true,
                .big_on => kind != .vulture,
                .spot, .spot2, .last => level < 3,
                // the beast goes by the way of its beads
                .back, .miss, .beast => false,
            };
            if (needed) try t.expect(has(kind, phase, level));
            if (!has(kind, phase, level)) continue;
            const move = strips.getPtrConst(kind).get(phase).?;
            const ticks = ticks_of(kind, phase, level);
            for (std.enums.values(form_pack.Facing)) |facing| {
                try t.expectEqual(ticks, Beads.ticks(move, level, facing));
            }
            const strikes = blow_at(kind, phase, level, 0);
            if (needed and phase != .grow) try t.expect(strikes.? < ticks);
        }
    };
}

test "colony: sent at the sheet's foe a bead is where the sheet has it, another foe draws it on" {
    const t = std.testing;
    for (std.enums.values(BeadLine.Kind)) |kind| for ([_]bool{ false, true }) |flip| {
        for (std.enums.values(form_pack.Facing)) |facing| {
            var trade: Trade = .{ .live = true, .kind = kind, .level = 2, .facing = facing };
            trade.flip = flip;
            const rest = trade.rests();
            trade.start = rest.ground;
            trade.start_up = rest.up;
            trade.goal = trade.sheet_goal();
            const blow = blow_at(kind, .light, 2, 0).?;
            trade.ticks = blow;
            const sheet = trade.spot(.{ 0, 0 });
            const mark = Beads.mark(sheet.frame, .bead).?;
            const x = if (flip) -whole(mark[0]) else whole(mark[0]);
            try t.expectApproxEqAbs(x, sheet.at[0], 0.01);
            try t.expectApproxEqAbs(whole(mark[1]), sheet.at[1] - sheet.up, 0.01);
            trade.goal[0] += 5;
            const moved = trade.spot(.{ 0, 0 });
            const share = hundredths(Beads.mark(sheet.frame, .way).?[1]);
            try t.expectApproxEqAbs(sheet.at[0] + 5 * share, moved.at[0], 0.01);
        }
    };
}
