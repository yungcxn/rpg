//! the pirate's captain of the seas: keys, moves by level, what is called on which tick, harm

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const pirate_pack = @import("../../../art/form/pirate/pack.zig");
const fight_form_pirate_gun = @import("gun.zig");

pub const class: combat.Class = .{
    .kind = .form,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        // let go sooner it is raised to its end all the same: the strikes begin with it at his eye
        .light = .{
            .tap = .light1,
            .hold = looks,
            .hold_from = .light1,
            .hold_least = Glass.raises,
            .let_go = strikes,
        },
        // a tick past the first order: its system must have seen it
        .heavy = .{
            .tap = .heavy,
            .hold = steers,
            .hold_least = Held.orders[0] + 1,
            .let_go = lets_go,
        },
    },
};
/// light held: the spyglass; let go the spot is struck
pub const looks: combat.Move = .arm_light1;
pub const strikes: combat.Move = .arm_light2;
/// heavy held: she is there, a salvo a stage
pub const steers: combat.Move = .arm_heavy1;
pub const lets_go: combat.Move = .arm_heavy2;

pub const Deed = enum { none, stab, swing, butt, looks, strikes, tap, steers, lets_go };
pub const deeds = std.enums.EnumArray(combat.Move, Deed).initDefault(.none, .{
    .light1 = .stab,
    .light2 = .swing,
    .light3 = .butt,
    .arm_light1 = .looks,
    .arm_light2 = .strikes,
    .heavy = .tap,
    .arm_heavy1 = .steers,
    .arm_heavy2 = .lets_go,
});

pub const levels = 3;

/// a blow of the pole: what is called, when its points or its foot land, when the next may start
pub const Stab = struct {
    pub const calls = 12;
    pub const lands = 16;
    const next = 22;
    const all = 38;
};
pub const Swing = struct {
    pub const calls = 14;
    pub const lands = 20;
    const next = 26;
    const all = 42;
};
pub const Butt = struct {
    pub const lands = 22;
    const next = 26;
    const all = 46;
};
/// the spyglass let go: its last frames, then the swing from its frame 7 on
pub const Glass = struct {
    pub const raises = 12;
    pub const lowers = 14;
    pub const lands = Swing.lands;
    const next = Swing.next;
    const all = lowers + Swing.all - Swing.calls;
};
pub const Tap = struct {
    /// the bow is called, or the key still down goes on into the hold
    pub const calls = 10;
    pub const points = 26;
    const next = 36;
    const all = 48;
};
pub const Held = struct {
    /// the body's first frames were the press's
    const pressed = Tap.calls;
    const called = 18 - pressed;
    /// the pole is up: its fire leaps
    pub const spits = called;
    /// her first guns run out; then the guns and the width for the next salvo
    pub const readies = [levels]u16{ 16, 64, 112 };
    pub const orders = [levels]u16{ 40, 84, 134 };
    pub const order_ticks = 20;
    /// ticks after an order the pole is thrown up, the patch is read, the first gun goes off
    pub const thrown_up = 10;
    pub const reads = 8;
    pub const fires = 10;
    /// blue lit, arms come so long before the last salvo's first gun
    pub const arms_before = 26;
};
const let_ticks = 20;

/// px along his look by the tick, in between it is even
const Way = []const struct { u16, f32 };

fn way_of(deed: Deed) Way {
    return switch (deed) {
        .stab => &.{ .{ 0, 0 }, .{ 12, -3 }, .{ 16, 8 }, .{ 18, 9 } },
        .swing, .strikes => &.{ .{ 0, 0 }, .{ 10, -2 }, .{ 20, 6 }, .{ 22, 7 } },
        .butt => &.{ .{ 0, 0 }, .{ 12, 3 }, .{ 18, 4 }, .{ 22, 7 } },
        .tap => &.{ .{ 0, 0 }, .{ 10, -2 }, .{ 20, -1 }, .{ 26, 5 } },
        .steers => &.{ .{ 0, 0 }, .{ 8, 1 } },
        .lets_go => &.{ .{ 0, 0 }, .{ 10, 1 } },
        .looks, .none => &.{.{ 0, 0 }},
    };
}

fn gone_at(way: Way, ticks: u32) f32 {
    for (way[0 .. way.len - 1], way[1..]) |from, to| {
        if (ticks >= to[0]) continue;
        const passed: f32 = @floatFromInt(ticks - from[0]);
        const whole: f32 = @floatFromInt(to[0] - from[0]);
        return from[1] + (to[1] - from[1]) * passed / whole;
    }
    return way[way.len - 1][1];
}

/// px this tick of the move takes him along his look
pub fn stride(deed: Deed, ticks: u32) f32 {
    if (ticks == 0) return 0;
    const way = way_of(deed);
    return gone_at(way, ticks) - gone_at(way, ticks - 1);
}

/// what his body shows as he steers: a strip and the tick in it
pub const Shows = struct { body: pirate_pack.Move = .steer, tick: u8 = 0 };

/// the way he leans while she is there: in, round and round, out again, over the upright pole
pub const Lean = struct {
    shows: Shows = .{},
    leaves: bool = false,

    const round = 64;

    /// ticks from upright into a lean, and out of it: its first four frames
    fn in(body: pirate_pack.Move) u8 {
        return if (body == .steer_left) 10 else 8;
    }

    pub fn step(lean: *Lean, wanted: pirate_pack.Move) void {
        const shows = &lean.shows;
        if (shows.body == .steer) {
            lean.leaves = false;
            shows.* = if (wanted == .steer)
                .{ .tick = if (shows.tick + 1 < round) shows.tick + 1 else 0 }
            else
                .{ .body = wanted };
            return;
        }
        if (!lean.leaves and wanted != shows.body) {
            lean.leaves = true;
            shows.tick = @min(shows.tick, in(shows.body));
        }
        if (!lean.leaves) {
            shows.tick = if (shows.tick + 1 < round) shows.tick + 1 else in(shows.body);
        } else if (shows.tick > 0) shows.tick -= 1 else shows.* = .{};
    }

    /// the strip for a stick pushed so far along x and down the screen; the side strips are drawn
    /// as he looks right, turned over they still lean up and down the screen
    pub fn wants(stick: [2]f32, dir: SheetStrip.Dir) pirate_pack.Move {
        const look = dir.ahead();
        const ahead = stick[0] * look[0] + stick[1] * look[1];
        if (ahead != 0) return if (ahead > 0) .steer_ahead else .steer_back;
        const aside = switch (dir) {
            .right, .left => stick[1],
            .down => -stick[0],
            .up => stick[0],
        };
        if (aside == 0) return .steer;
        return if (aside < 0) .steer_left else .steer_right;
    }
};

pub const harm = struct {
    pub const stab = [levels]u16{ 9, 10, 11 };
    pub const ball = [levels]u16{ 9, 11, 12 };
    pub const swing = [levels]u16{ 9, 11, 12 };
    pub const arm = [levels]u16{ 8, 9, 10 };
    /// beaten into the ground, or under the third level's comet
    pub const beaten = [levels]u16{ 10, 12, 13 };
    /// the spyglass let go: its ball, each of its arms, the pole that calls them
    pub const glass_ball = [levels]u16{ 9, 10, 11 };
    pub const glass_arm = [levels]u16{ 0, 4, 4 };
    pub const glass_swing = [levels]u16{ 8, 8, 9 };
    pub const tap = [levels]u16{ 10, 12, 13 };
    pub const salvo = [levels]u16{ 14, 21, 35 };

    pub fn small_ball(gain: usize) u16 {
        return @divFloor(ball[gain], 2);
    }
};

const stamina = struct {
    const light = 5;
    const heavy = 10;
};

pub const moves = .{
    .light1 = lit(Stab.calls, Stab.lands, Stab.next, Stab.all, .light2),
    .light2 = lit(Swing.calls, Swing.lands, Swing.next, Swing.all, .light3),
    .light3 = lit(Butt.lands - 1, Butt.lands, Butt.next, Butt.all, .light1),
    .arm_light1 = Move{ .windup = 0, .active = 1, .recover = 1, .cancel_from = 1 },
    .arm_light2 = free: {
        var move = lit(Glass.lowers, Glass.lands, Glass.next, Glass.all, .light1);
        move.stamina = 0;
        break :free move;
    },
    .heavy = Move{
        .windup = Tap.calls,
        .active = Tap.points + 1 - Tap.calls,
        .recover = Tap.all - Tap.points - 1,
        // what the class's riposte is reckoned by; her shot takes its own level's
        .damage = harm.tap[0],
        .stamina = stamina.heavy,
        .chain = .light1,
        .chain_from = Tap.next,
        .cancel_from = Tap.next,
    },
    .arm_heavy1 = Move{ .windup = 0, .active = 6000, .recover = 1 },
    .arm_heavy2 = Move{
        .windup = 0,
        .active = 1,
        .recover = let_ticks - 1,
        .chain = .light1,
        .chain_from = let_ticks / 2,
        .cancel_from = let_ticks / 2,
    },
};
pub const raised = null;

const Move = struct {
    windup: u16,
    active: u16,
    recover: u16,
    motion: combat.Motion = .shoot,
    cast: combat.Cast = .own,
    damage: u16 = 0,
    poise: u8 = 0,
    stamina: u16 = 0,
    step: i32 = 0,
    chain: ?combat.Move = null,
    chain_heavy: combat.Move = .heavy,
    chain_from: u16 = combat.never,
    cancel_from: u16 = combat.never,
    charges: bool = false,
};

fn lit(
    comptime winds: u16,
    comptime lands: u16,
    comptime next: u16,
    comptime all: u16,
    comptime chain: combat.Move,
) Move {
    const active = lands + 1 - winds;
    return .{
        .windup = winds,
        .active = active,
        .recover = all - winds - active,
        .stamina = stamina.light,
        .chain = chain,
        .chain_from = next,
        .cancel_from = next,
    };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
// shortcut: borrowed sounds, until the captain's own are picked (pirate-sounds)
pub const sounds: Sounds = .{ .swing = .swing, .hit = .clank };
pub const hit_sprays = Spray.none;

pub const Pose = fight_form_pirate_gun.Pose;

pub fn pose(move: combat.Move, ticks: u32, dir: SheetStrip.Dir, shows: Shows) Pose {
    const looks_round = 20;
    const body: pirate_pack.Move, const tick: u32 = switch (deeds.get(move)) {
        .stab => .{ .stab, ticks },
        .swing => .{ .swing, ticks },
        .butt => .{ .butt, ticks },
        .looks => if (ticks < Glass.raises)
            .{ .glass, ticks }
        else
            .{ .glass_hold, (ticks - Glass.raises) % looks_round },
        .strikes => if (ticks < Glass.lowers)
            .{ .glass_let, ticks }
        else
            .{ .swing, ticks - Glass.lowers + Swing.calls },
        .tap => .{ .tap, ticks },
        .steers => if (ticks < Held.called)
            .{ .call, ticks + Held.pressed }
        else
            .{ shows.body, shows.tick },
        .lets_go => .{ .let, ticks },
        .none => .{ .idle, ticks },
    };
    return .{ .move = body, .tick = tick, .dir = dir };
}

const t = std.testing;

fn strip_ticks(level: usize, move: pirate_pack.Move, facing: pirate_pack.Facing) u32 {
    const strip = pirate_pack.table.strip(.scarf, @intCast(level), move, facing);
    var sum: u32 = 0;
    for (pirate_pack.table.ticks[strip.first..][0..strip.count]) |each| sum += each;
    return sum;
}

test "captain: every strip is as long as its move, at every level and side" {
    for (1..levels + 1) |level| for (std.enums.values(pirate_pack.Facing)) |facing| {
        const all = [_]struct { pirate_pack.Move, u32 }{
            .{ .stab, 38 },       .{ .swing, 42 },      .{ .butt, 46 },
            .{ .glass, 12 },      .{ .glass_let, 14 },  .{ .glass_hold, 20 },
            .{ .tap, 48 },        .{ .call, 18 },       .{ .order, Held.order_ticks },
            .{ .let, let_ticks }, .{ .steer, 64 },      .{ .steer_ahead, 64 },
            .{ .steer_back, 64 }, .{ .steer_left, 64 }, .{ .steer_right, 64 },
        };
        for (all) |one| try t.expectEqual(one[1], strip_ticks(level, one[0], facing));
        for ([_]pirate_pack.Move{ .steer_ahead, .steer_back, .steer_left, .steer_right }) |lean| {
            const strip = pirate_pack.table.strip(.scarf, @intCast(level), lean, facing);
            const first = pirate_pack.table.ticks[strip.first..][0..4];
            try t.expectEqual(Lean.in(lean), first[0] + first[1] + first[2] + first[3]);
        }
    };
}

test "captain: what is called and what lands lie on the bodies' marks" {
    const lands = @backingInt(pirate_pack.Flag.hit);
    const all = [_]struct { pirate_pack.Move, [2]u32 }{
        .{ .stab, .{ Stab.calls, Stab.lands } },
        .{ .swing, .{ Swing.calls, Swing.lands } },
        .{ .butt, .{ 8, Butt.lands } },
        .{ .tap, .{ Tap.calls, Tap.points } },
        .{ .order, .{ 0, Held.thrown_up } },
    };
    for (1..levels + 1) |level| for (std.enums.values(pirate_pack.Facing)) |facing| {
        for (all) |one| {
            const strip = pirate_pack.table.strip(.scarf, @intCast(level), one[0], facing);
            var at: u32 = 0;
            var met: usize = 0;
            for (strip.first..strip.first + strip.count) |frame| {
                if (pirate_pack.table.flags[frame] & lands != 0) {
                    try t.expectEqual(one[1][met], at);
                    met += 1;
                }
                at += pirate_pack.table.ticks[frame];
            }
            try t.expectEqual(2, met);
        }
    };
}

test "captain: his steps are the marks', to the last one" {
    const all = [_]struct { Deed, u32, f32 }{
        .{ .stab, Stab.all, 9 },     .{ .swing, Swing.all, 7 }, .{ .butt, Butt.all, 7 },
        .{ .strikes, Glass.all, 7 }, .{ .tap, Tap.all, 5 },     .{ .steers, 90, 1 },
        .{ .lets_go, let_ticks, 1 }, .{ .looks, 90, 0 },
    };
    for (all) |one| {
        var sum: f32 = 0;
        for (0..one[1]) |tick| sum += stride(one[0], @intCast(tick));
        try t.expectApproxEqAbs(one[2], sum, 1e-3);
    }
}

test "captain: he leans over the upright pole, in and out by the same frames" {
    var lean: Lean = .{};
    lean.step(.steer);
    try t.expectEqual(Shows{ .tick = 1 }, lean.shows);
    for (0..200) |_| lean.step(.steer_ahead);
    try t.expectEqual(.steer_ahead, lean.shows.body);
    try t.expect(lean.shows.tick >= 8 and lean.shows.tick < Lean.round);
    var ticks: usize = 0;
    var last = lean.shows.tick;
    while (lean.shows.body != .steer_back) : (ticks += 1) {
        lean.step(.steer_back);
        if (lean.shows.body == .steer_ahead) {
            try t.expect(lean.shows.tick <= 8);
            if (ticks > 0) try t.expectEqual(last - 1, lean.shows.tick);
        }
        last = lean.shows.tick;
    }
    try t.expectEqual(8 + 2, ticks);
    // up the screen is his left as he looks right, and the turned over strip still leans up
    for ([_]SheetStrip.Dir{ .right, .left }) |dir| {
        try t.expectEqual(.steer_left, Lean.wants(.{ 0, -1 }, dir));
    }
    try t.expectEqual(.steer_left, Lean.wants(.{ 1, 0 }, .down));
    try t.expectEqual(.steer_left, Lean.wants(.{ -1, 0 }, .up));
    try t.expectEqual(.steer_ahead, Lean.wants(.{ 0, -1 }, .up));
    try t.expectEqual(.steer_back, Lean.wants(.{ 1, 0 }, .left));
}
