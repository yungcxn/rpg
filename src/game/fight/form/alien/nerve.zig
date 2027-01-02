//! Nerve: one nerve out of him sewn from foe to foe; what he sends down it runs through them all

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const acts = @import("../wolf/acts.zig");

pub const sheet: alien_pack.Sheet = .nerve;
pub const Strips = alien_pack.Tables.Of(sheet);
const levels = alien_pack.levels;

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 1,
    .own_chains = true,
    .own_swings = true,
    // his strip says how many px a tick of the dash goes
    .roll = .{ .ticks = dash_ticks, .speed = fixed.one, .stamina = 4 },
    .keys = .{
        .light = .{ .tap = .light1, .hold = pulls, .hold_from = .light1, .let_go = slackens },
        .heavy = .{ .tap = .heavy, .hold = feeds, .let_go = bursts },
    },
};

/// light held: no slack, who hangs far out is drawn in, he walks
pub const pulls: combat.Move = .arm_light1;
pub const slackens: combat.Move = .arm_light2;
/// heavy held: lump after lump goes in; let go, it goes off in all of them
pub const feeds: combat.Move = .arm_heavy1;
pub const bursts: combat.Move = .arm_heavy2;

pub const Act = enum { sends, pulls, slackens, tugs, feeds, bursts };
pub const act_of = acts.Of(Act, .init(.{
    .sends = .light1,
    .pulls = pulls,
    .slackens = slackens,
    .tugs = .heavy,
    .feeds = feeds,
    .bursts = bursts,
})).act;

/// he may act again; the rest of the strip plays out as long as he stands
pub const dash_ticks = 32;

/// foes it holds, by the weapon's level
pub const most = [levels]u8{ 2, 4, 6 };
/// lumps a held heavy feeds
pub const lumps = [levels]u8{ 3, 4, 5 };
/// how many foes each of them reaches
pub const lump_reaches = [_]u8{ 4, 2, 3, 2, 1 };

/// what a foe takes, by the weapon's level
pub const harm = struct {
    /// a light's pulse, run through it or leapt into it
    pub const pulse = [levels]u16{ 7, 8, 9 };
    /// the third level's, home again
    pub const home = 4;
    pub const tug = [levels]u16{ 9, 10, 11 };
    /// thrown into another, both of them
    pub const clash = 8;
    /// the burst in the first of them, more a lump; each further one has its share of a tenth
    pub const burst = [levels]u16{ 16, 18, 20 };
    pub const burst_lump = 7;
    pub const tenths = [_]u16{ 10, 6, 3, 1 };
    /// who runs into the nerve while it is fed
    pub const live = 6;
};
/// stacks of charge the burst leaves, from the first foe on
pub const charges = [_]u8{ 3, 2, 1 };

/// what he carries from move to move
pub const Carried = struct {
    /// where the stick is, and where it was as he began to tug
    stick: [2]i8 = .{ 0, 0 },
    way: [2]i8 = .{ 0, 0 },
    /// nobody hung on it as he began to: it goes out ahead of him
    bare: bool = false,
    /// somebody hangs on it: only then there is somebody to feed
    holds: bool = false,
    /// a lump has still not reached the first of them
    fills: bool = false,

    /// once a tick, before his move goes on
    pub fn step(self: *Carried, stick: [2]i8, tugs: bool) void {
        self.stick = stick;
        if (tugs) return;
        self.way = stick;
        self.bare = !self.holds;
    }

    // the way he tugs with the stick at rest: who hangs on it comes to him
    fn neutral(self: Carried, dir: SheetStrip.Dir) @Vector(2, i32) {
        return if (self.bare) dir.way() else -dir.way();
    }
};

/// lumps that have left him at tick `ticks` of feeding
pub fn lumps_at(ticks: u32, gain: usize) u8 {
    const first = ticks_of(.feed_in, gain) + lands_at(.feed, gain);
    const each = ticks_of(.feed, gain);
    var out: u8 = 0;
    while (out < lumps[gain] and ticks >= first + @as(u32, each) * out) out += 1;
    return out;
}

/// a held move may end: the nerve taut at any tick, the feeding with a lump and not into a lump;
/// the last one has to be in, one before it gets there while he winds up the burst
pub fn round_over(move: combat.Move, ticks: u32, gain: usize, carried: Carried) bool {
    if (move != feeds) return true;
    const own = ticks_of(.feed_in, gain);
    const each = ticks_of(.feed, gain);
    for (1..@as(usize, lumps[gain]) + 1) |round| {
        const ends = own + each * round;
        if (ticks < ends) return false;
        if (ticks < ends + round_ends) return true;
    }
    return !carried.fills;
}
const round_ends = 3;

/// a strip of his sheet and the tick in it
pub const Pose = struct { move: Strips.Move, tick: u32 };

/// `walked`: ticks he has walked with the nerve taut, `back`: away from whom it holds
pub const Walk = struct { walked: u32 = 0, back: bool = false };

pub fn pose(
    move: combat.Move,
    ticks: u32,
    gain: usize,
    carried: Carried,
    dir: SheetStrip.Dir,
    walk: Walk,
) Pose {
    return switch (act_of(move) orelse return looped(.idle, ticks, gain)) {
        .sends => ended(.light, .light_end, ticks, gain),
        .pulls => taut: {
            const in = ticks_of(.held_in, gain);
            if (ticks < in) break :taut .{ .move = .held_in, .tick = ticks };
            if (walk.walked == 0) break :taut looped(.held, ticks - in, gain);
            const steps = looped(.held_walk, walk.walked, gain);
            if (!walk.back) break :taut steps;
            const last = ticks_of(.held_walk, gain) - 1;
            break :taut .{ .move = .held_walk, .tick = last - steps.tick };
        },
        .slackens => last_of(.held_out, ticks, gain),
        .tugs => last_of(tug_of(carried, dir), ticks, gain),
        .feeds => feeding: {
            const in = ticks_of(.feed_in, gain);
            if (ticks < in) break :feeding .{ .move = .feed_in, .tick = ticks };
            const whole = ticks_of(.feed, gain) * @as(u32, lumps[gain]);
            if (ticks < in + whole) break :feeding looped(.feed, ticks - in, gain);
            break :feeding looped(.full, ticks - in - whole, gain);
        },
        .bursts => going: {
            const first = ticks_of(.burst, gain);
            const on = ticks_of(.burst_on, gain);
            if (ticks < first) break :going .{ .move = .burst, .tick = ticks };
            if (ticks < first + on) break :going .{ .move = .burst_on, .tick = ticks - first };
            break :going last_of(.burst_end, ticks - first - on, gain);
        },
    };
}

/// on the last lump it can hold he trembles
pub fn trembles(move: combat.Move, ticks: u32, gain: usize) bool {
    return move == feeds and ticks % 4 >= 2 and
        ticks >= ticks_of(.feed_in, gain) + ticks_of(.feed, gain) * (lumps[gain] - 1);
}

/// the way he tugs, `one` long: along the stick, with none toward him, ahead with nobody on it
pub fn tug_way(carried: Carried, dir: SheetStrip.Dir) @Vector(2, i32) {
    const stick = carried.way;
    if (stick[0] == 0 and stick[1] == 0) {
        return carried.neutral(dir) * @as(@Vector(2, i32), @splat(fixed.one));
    }
    return fixed.unit(.{ @as(i32, stick[0]) * fixed.one, @as(i32, stick[1]) * fixed.one });
}

// left is the right sheet turned over, its two sides change places
fn tug_of(carried: Carried, dir: SheetStrip.Dir) Strips.Move {
    const stick = carried.way;
    const neutral = carried.neutral(dir);
    const none = stick[0] == 0 and stick[1] == 0;
    const across: i32 = if (none) neutral[0] else stick[0];
    const down: i32 = if (none) neutral[1] else stick[1];
    if (across == 0) return if (down > 0) .tug_down else .tug_up;
    const right = (across > 0) != (dir == .left);
    return if (right) .tug_right else .tug_left;
}

fn ended(first: Strips.Move, home: Strips.Move, ticks: u32, gain: usize) Pose {
    const whole = ticks_of(first, gain);
    if (ticks < whole) return .{ .move = first, .tick = ticks };
    return last_of(home, ticks - whole, gain);
}

fn last_of(strip: Strips.Move, ticks: u32, gain: usize) Pose {
    return .{ .move = strip, .tick = @min(ticks, ticks_of(strip, gain) - 1) };
}

fn looped(move: Strips.Move, ticks: u32, gain: usize) Pose {
    // floats: the release lib takes no runtime integer divide, exact for every u32 of ticks
    const round: f64 = @floatFromInt(ticks_of(move, gain));
    const gone: f64 = @floatFromInt(ticks);
    return .{ .move = move, .tick = @intFromFloat(gone - @floor(gone / round) * round) };
}

/// the tick the light leaves him, the tug, and the first of them bursts
pub fn lands(act: Act, gain: usize) u16 {
    return switch (act) {
        .sends => lands_at(.light, gain),
        .tugs => lands_at(.tug_right, gain),
        .bursts => lands_at(.burst, gain),
        .pulls, .slackens, .feeds => 0,
    };
}

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

const Swing = struct {
    windup: u16,
    active: u16 = 1,
    recover: u16,
    // his body is the pack's: no pose of the sheet
    motion: combat.Motion = .shoot,
    cast: combat.Cast = .own,
    damage: u16 = 0,
    poise: u8 = 0,
    knock: i32 = 0,
    stamina: u16 = 0,
    step: i32 = 0,
    chain: ?combat.Move = null,
    chain_heavy: combat.Move = .heavy,
    chain_from: u16 = combat.never,
    cancel_from: u16,
    niche: combat.Niche = .{},
};
const Moves = struct {
    light1: Swing,
    roll_attack: Swing,
    sprint_attack: Swing,
    arm_light1: Swing,
    arm_light2: Swing,
    heavy: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
};

// ticks into the heavy at which the key still held makes it the current
const heavy_held_at = 12;
/// of the slack he takes up letting go before a press is his again
const slack_from = 6;

fn table(comptime gain: usize) Moves {
    const sends = lands(.sends, gain);
    const light: Swing = .{
        .windup = sends,
        .recover = ticks_of(.light, gain) + ticks_of(.light_end, gain) - sends - 1,
        .damage = harm.pulse[gain],
        .poise = 1,
        .stamina = 4,
        .chain = .light1,
        .chain_from = ticks_of(.light, gain) - 2,
        .cancel_from = sends + 4,
    };
    const tug = lands(.tugs, gain);
    const whole_burst = ticks_of(.burst, gain) + ticks_of(.burst_on, gain);
    return .{
        .light1 = light,
        // never pressed: his keys name his moves
        .roll_attack = light,
        .sprint_attack = light,
        .arm_light1 = .{
            .windup = 0,
            .recover = 1,
            .cancel_from = 1,
            .niche = .{ .turns = true, .drain = 2, .walk = fixed.sub(0.72) },
        },
        .arm_light2 = .{
            .windup = 0,
            .recover = ticks_of(.held_out, gain) - 1,
            .chain = .light1,
            .chain_from = slack_from,
            .cancel_from = 1,
        },
        .heavy = .{
            .windup = heavy_held_at,
            .recover = ticks_of(.tug_right, gain) - heavy_held_at - 1,
            .damage = harm.tug[gain],
            .poise = 2,
            .stamina = 8,
            .chain = .light1,
            .chain_from = tug + 22,
            .cancel_from = tug + 10,
        },
        .arm_heavy1 = .{
            .windup = 0,
            .recover = 1,
            .cancel_from = 1,
            .niche = .{ .turns = true, .drain = 2 },
        },
        .arm_heavy2 = .{
            .windup = lands(.bursts, gain),
            .recover = whole_burst + ticks_of(.burst_end, gain) - lands(.bursts, gain) - 1,
            .damage = harm.burst[gain],
            .poise = 4,
            .stamina = 8,
            .chain = .light1,
            .chain_from = whole_burst,
            .cancel_from = whole_burst - 8,
        },
    };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
// shortcut: stand-ins, until his own are picked (alien-nerve-game)
pub const sounds: Sounds = .{ .swing = .swing, .hit = .thud };
pub const hit_sprays = Spray.none;

/// the strips run alike to every side (test)
pub fn ticks_of(strip: Strips.Move, gain: usize) u16 {
    return Strips.ticks(strip, @intCast(gain + 1), .right);
}
fn lands_at(strip: Strips.Move, gain: usize) u16 {
    return Strips.lands(strip, @intCast(gain + 1), .right).?;
}

test "nerve: his strips take as long to every side and land on the same tick" {
    const t = std.testing;
    const facings = std.enums.values(@import("form_pack").Facing);
    for (std.enums.values(Strips.Move)) |move| for (1..levels + 1) |worn| {
        const level: u2 = @intCast(worn);
        for (facings) |facing| {
            try t.expectEqual(
                Strips.ticks(move, level, .right),
                Strips.ticks(move, level, facing),
            );
            try t.expectEqual(
                Strips.lands(move, level, .right),
                Strips.lands(move, level, facing),
            );
        }
    };
}

test "nerve: every tick of every move of his shows a frame of his sheet" {
    const t = std.testing;
    for (std.enums.values(combat.Move)) |move| for (0..levels) |gain| {
        for (std.enums.values(SheetStrip.Dir)) |dir| for (0..300) |tick| {
            const walk: Walk = .{ .walked = @intCast(tick / 2), .back = tick % 2 == 1 };
            const now = pose(move, @intCast(tick), gain, .{}, dir, walk);
            try t.expect(now.tick < ticks_of(now.move, gain));
        };
    };
}

test "nerve: he feeds 3, 4, 5 lumps and lets go between two, never before the first is in" {
    const t = std.testing;
    for (0..levels) |gain| {
        try t.expectEqual(0, lumps_at(ticks_of(.feed_in, gain), gain));
        try t.expectEqual(lumps[gain], lumps_at(400, gain));
        const first = ticks_of(.feed_in, gain) + ticks_of(.feed, gain);
        for (0..first) |tick| try t.expect(!round_over(feeds, @intCast(tick), gain, .{}));
        try t.expect(round_over(feeds, first, gain, .{}));
        try t.expectEqual(1, lumps_at(first, gain));
        try t.expect(!round_over(feeds, first + round_ends, gain, .{}));
        try t.expect(round_over(feeds, 400, gain, .{}));
        try t.expect(!round_over(feeds, 400, gain, .{ .fills = true }));
        try t.expect(round_over(pulls, 0, gain, .{}));
    }
}

test "nerve: he tugs where the stick points whatever side he looks to, toward him with none" {
    const t = std.testing;
    try t.expectEqual(Strips.Move.tug_right, tug_of(.{ .way = .{ 1, 0 } }, .right));
    try t.expectEqual(Strips.Move.tug_left, tug_of(.{ .way = .{ 1, 0 } }, .left));
    try t.expectEqual(Strips.Move.tug_right, tug_of(.{ .way = .{ 1, 1 } }, .down));
    try t.expectEqual(Strips.Move.tug_up, tug_of(.{ .way = .{ 0, -1 } }, .left));
    try t.expectEqual(Strips.Move.tug_left, tug_of(.{ .way = .{ 0, 0 } }, .right));
    try t.expectEqual(Strips.Move.tug_up, tug_of(.{ .way = .{ 0, 0 } }, .down));
    try t.expectEqual(@Vector(2, i32){ -fixed.one, 0 }, tug_way(.{}, .right));
    try t.expectEqual(Strips.Move.tug_right, tug_of(.{ .bare = true }, .right));
    try t.expectEqual(@Vector(2, i32){ fixed.one, 0 }, tug_way(.{ .bare = true }, .right));
}
