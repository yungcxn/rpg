//! Plumb: his stone takes the weight out of whom it touches, down is where it hangs for them

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const acts = @import("../wolf/acts.zig");

pub const sheet: alien_pack.Sheet = .plumb;
pub const Strips = alien_pack.Tables.Of(sheet);
const levels = alien_pack.levels;

pub const class: combat.Class = .{
    .kind = .form,
    // the third from the second level on, the fourth at the last
    .lights = 4,
    .own_chains = true,
    .own_swings = true,
    // his strip says how many px a tick of it he goes
    .roll = .{ .ticks = dash_ticks, .speed = fixed.one, .stamina = 4 },
    .keys = .{
        .light = .{ .tap = .light1, .hold = circles, .let_go = lets },
        .heavy = .{ .tap = .heavy, .hold = draws, .let_go = flings },
    },
};

/// light held: the stone hangs out ahead, all that float circle it; let go, they hang where they
/// are
pub const circles: combat.Move = .arm_light1;
pub const lets: combat.Move = .arm_light2;
/// heavy again while the stone hangs out there: on along the stick, with all on it
pub const onward: combat.Move = .heavy2;
/// heavy held: they are drawn into a ring round it; let go, flung out to all sides
pub const draws: combat.Move = .arm_heavy1;
pub const flings: combat.Move = .arm_heavy2;

pub const Act = enum {
    first,
    second,
    third,
    fourth,
    circles,
    lets,
    throws,
    onward,
    draws,
    flings,
};
pub const act_of = acts.Of(Act, .init(.{
    .first = .light1,
    .second = .light2,
    .third = .light3,
    .fourth = .light4,
    .circles = circles,
    .lets = lets,
    .throws = .heavy,
    .onward = onward,
    .draws = draws,
    .flings = flings,
})).act;

/// he may act again; the rest of the strip plays out as long as he stands
pub const dash_ticks = 28;

/// ticks into each move something of it happens at
pub const lands = std.EnumArray(Act, u16).init(.{
    .first = 20,
    .second = 18,
    .third = 16,
    .fourth = 18,
    .circles = 0,
    .lets = 0,
    .throws = 30,
    .onward = 28,
    .draws = 0,
    .flings = 2,
});
const out_ticks = 4;
/// the third goes round him this long
const round_ticks = 14;
/// the stone hangs there for who falls to it, then he calls it home
const gathers = 34;
/// ticks into the throw the stone is on its way home
pub const calls_at = ticks_of(.heavy, 0) + ticks_of(.heavy_in, 0) + gathers;
/// into the second throw
pub const dropped_at = ticks_of(.heavy2, 1) + 12;

/// px round his feet the stone strikes: ahead, behind, to each side
pub const Blow = struct { ahead: i32, back: i32 = 0, side: i32 = 13 };

/// what it strikes by itself at that tick; the fourth takes from all who are near
pub fn blow_at(move: combat.Move, ticks: u32, gain: usize) ?Blow {
    const act = act_of(move) orelse return null;
    const at = lands.get(act);
    const ends = at + if (act == .third) @as(u16, round_ticks) else out_ticks;
    if (ticks < at or ticks >= ends) return null;
    return switch (act) {
        .first, .second => .{ .ahead = reach[gain] },
        .third => .{ .ahead = 44, .back = 44, .side = 20 },
        .throws => .{ .ahead = thrown[gain] + 12, .back = 12 - thrown[gain] },
        .onward => .{ .ahead = onward_px + 14, .back = 14 - thrown[gain] },
        .fourth, .circles, .lets, .draws, .flings => null,
    };
}
const reach = [levels]i32{ 41, 43, 46 };
/// px ahead of him it stops in the air
pub const thrown = [levels]i32{ 72, 50, 62 };
const onward_px = 90;
/// px round him the fourth light takes from
pub const near = [2]i32{ 88, 40 };

/// what its blows take, by the weapon's level
pub const harm = struct {
    pub const light = [levels]u16{ 7, 8, 9 };
    pub const fourth = 12;
    /// one that goes round the stone meets one that stands
    pub const circle = [levels]u16{ 6, 7, 8 };
    /// the stone where it stops
    pub const stops = [levels]u16{ 8, 10, 12 };
    /// one falls into it, and all who are there feel it: so much more each
    pub const falls = [levels]u16{ 12, 14, 16 };
    pub const falls_more = 3;
    /// the cluster strikes who stands in its way
    pub const onward = [levels]u16{ 18, 20, 22 };
    /// one is flung out, and whom it is flung into; more a stage
    pub const flung = [levels]u16{ 16, 18, 20 };
    pub const into = [levels]u16{ 14, 16, 18 };
    pub const stage_more = 5;
};

const stage_strips = [levels]Strips.Move{ .pull1, .pull2, .pull3 };

/// the stage of the held heavy at tick `ticks`, 0 as it begins
pub fn stage_of(ticks: u32, gain: usize) u2 {
    var left = ticks;
    const in = ticks_of(.pull_in, gain);
    if (left < in) return 0;
    left -= in;
    const own = ticks_of(.pull1, gain);
    for (1..gain + 1) |stage| {
        if (left < own) return @intCast(stage);
        left -= own;
    }
    return @intCast(gain + 1);
}

/// a strip of his sheet and the tick in it
pub const Pose = struct { move: Strips.Move, tick: u32 };

/// `walks`: the stick carries him along as he holds the stone out
pub fn pose(move: combat.Move, ticks: u32, gain: usize, walks: bool) Pose {
    const act = act_of(move) orelse return looped(.idle, ticks, gain);
    return switch (act) {
        .first => ended(.light1, .light1_end, ticks, gain),
        .second => ended(.light2, .light2_end, ticks, gain),
        .third => ended(.light3, .light3_end, ticks, gain),
        .fourth => ended(.light4, .light4_end, ticks, gain),
        .onward => ended(.heavy2, .heavy2_end, ticks, gain),
        .flings => ended(.fling, .fling_end, ticks, gain),
        .lets => last_of(.held_out, ticks, gain),
        .circles => holding: {
            const in = ticks_of(.held_in, gain);
            if (ticks < in) break :holding .{ .move = .held_in, .tick = ticks };
            break :holding looped(if (walks) .held_walk else .held, ticks - in, gain);
        },
        .throws => thrown_out: {
            const out = ticks_of(.heavy, gain);
            if (ticks < out) break :thrown_out .{ .move = .heavy, .tick = ticks };
            const in = out + ticks_of(.heavy_in, gain);
            if (ticks < in) break :thrown_out .{ .move = .heavy_in, .tick = ticks - out };
            if (ticks < calls_at) break :thrown_out looped(.heavy_on, ticks - in, gain);
            break :thrown_out last_of(.heavy_end, ticks - calls_at, gain);
        },
        .draws => drawing: {
            const in = ticks_of(.pull_in, gain);
            if (ticks < in) break :drawing .{ .move = .pull_in, .tick = ticks };
            var left = ticks - in;
            for (stage_strips[0 .. gain + 1]) |strip| {
                const own = ticks_of(strip, gain);
                if (left < own) break :drawing .{ .move = strip, .tick = left };
                left -= own;
            }
            break :drawing looped(.pull_on, left, gain);
        },
    };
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
    const whole = ticks_of(move, gain);
    var tick = ticks;
    // a hold goes on for a few rounds at most: cheaper than a divide
    while (tick >= whole) tick -= whole;
    return .{ .move = move, .tick = tick };
}

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

const Swing = struct {
    windup: u16,
    active: u16 = out_ticks,
    recover: u16,
    // his body is the pack's: no pose of the sheet
    motion: combat.Motion = .shoot,
    cast: combat.Cast = .none,
    damage: u16 = 0,
    poise: u8 = 0,
    knock: i32 = 0,
    stamina: u16 = 0,
    // he stands, the stone goes
    step: i32 = 0,
    chain: ?combat.Move = null,
    chain_heavy: combat.Move = .heavy,
    chain_from: u16 = combat.never,
    cancel_from: u16,
    niche: combat.Niche = .{},
};
const Moves = struct {
    light1: Swing,
    light2: Swing,
    light3: Swing,
    light4: Swing,
    roll_attack: Swing,
    sprint_attack: Swing,
    arm_light1: Swing,
    arm_light2: Swing,
    heavy: Swing,
    heavy2: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
};

// ticks into the heavy at which the key still held draws them in instead: he has just reached back
const heavy_held_at = 12;
// ticks of a way home after which a new press takes it up
const homed = 6;

fn table(comptime gain: usize) Moves {
    // what a level does not have is never reached: the rows of the next one stand there
    const third = @max(gain, 1);
    const first = light(.first, .light1, .light2, gain);
    const throw = lands.get(.throws);
    const on = lands.get(.onward);
    const fling = ticks_of(.fling, gain);
    return .{
        .light1 = first,
        // never pressed: his keys name his moves
        .roll_attack = first,
        .sprint_attack = first,
        .light2 = light(.second, .light2, if (gain > 0) .light3 else .light1, gain),
        .light3 = light(.third, .light3, if (gain > 1) .light4 else .light1, third),
        .light4 = light(.fourth, .light4, .light1, 2),
        .arm_light1 = .{
            .windup = 0,
            .active = 1,
            .recover = 1,
            .cast = .own,
            .cancel_from = 1,
            .niche = .{ .walk = fixed.sub(0.65), .drain = 1 },
        },
        .arm_light2 = .{
            .windup = 0,
            .active = 1,
            .recover = ticks_of(.held_out, gain) - 1,
            .cast = .own,
            .chain = .light1,
            .chain_from = homed,
            .cancel_from = 1,
        },
        .heavy = .{
            .windup = heavy_held_at,
            .active = throw - heavy_held_at + out_ticks,
            .recover = calls_at + ticks_of(.heavy_end, gain) - throw - out_ticks,
            .damage = harm.stops[gain],
            .poise = 2,
            .stamina = 8,
            .chain = .light1,
            .chain_heavy = if (gain > 0) onward else .heavy,
            // they are on their way by then
            .chain_from = throw + 14,
            .cancel_from = throw + 8,
        },
        .heavy2 = .{
            .windup = on,
            .recover = ticks_of(.heavy2, 1) + ticks_of(.heavy2_end, 1) - on - out_ticks,
            .damage = harm.onward[gain],
            .poise = 4,
            .stamina = 8,
            .chain = .light1,
            .chain_from = dropped_at,
            .cancel_from = on + 8,
        },
        .arm_heavy1 = .{
            .windup = 0,
            .active = 1,
            .recover = 1,
            .cast = .own,
            .cancel_from = 1,
            .niche = .{ .drain = 2 },
        },
        .arm_heavy2 = .{
            .windup = 0,
            .active = out_ticks,
            .recover = fling + ticks_of(.fling_end, gain) - out_ticks,
            .cast = .own,
            .stamina = 4,
            .chain = .light1,
            .chain_from = fling + homed,
            .cancel_from = 20,
        },
    };
}

fn light(act: Act, strip: Strips.Move, next: combat.Move, gain: usize) Swing {
    const at = lands.get(act);
    const whole = ticks_of(strip, gain);
    const active = if (act == .third) round_ticks else out_ticks;
    return .{
        .windup = at,
        .active = active,
        .recover = whole + ticks_of(.light1_end, gain) - at - active,
        .damage = harm.light[gain],
        .poise = 1,
        .stamina = 4,
        .chain = next,
        .chain_from = whole,
        .cancel_from = at + active + 2,
    };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
// shortcut: stand-ins, until his own are picked (alien-plumb-game)
pub const sounds: Sounds = .{ .swing = .swing, .hit = .boulder_hoop_clang };
pub const hit_sprays = Spray.none;

/// the strips run alike to every side (test)
pub fn ticks_of(strip: Strips.Move, gain: usize) u16 {
    return Strips.ticks(strip, @intCast(gain + 1), .right);
}

test "plumb: his strips take as long to every side" {
    const t = std.testing;
    for (std.enums.values(Strips.Move)) |move| for (1..levels + 1) |worn| {
        for (std.enums.values(@import("form_pack").Facing)) |facing| {
            const level: u2 = @intCast(worn);
            try t.expectEqual(
                Strips.ticks(move, level, .right),
                Strips.ticks(move, level, facing),
            );
        }
    };
}

test "plumb: every tick of every move of his shows a frame of his sheet" {
    const t = std.testing;
    for (std.enums.values(combat.Move)) |move| for (0..levels) |gain| {
        if (gain == 0 and (move == .light3 or move == onward)) continue;
        if (gain < 2 and move == .light4) continue;
        for (0..400) |tick| for ([_]bool{ false, true }) |walks| {
            const now = pose(move, @intCast(tick), gain, walks);
            try t.expect(now.tick < ticks_of(now.move, gain));
        };
    };
}

test "plumb: two lights, then one more a level; heavy goes on from the second level" {
    const t = std.testing;
    const rows = [levels]Moves{ moves, raised[0], raised[1] };
    for (rows, 2..) |row, count| {
        const chains = [_]?combat.Move{
            row.light1.chain, row.light2.chain, row.light3.chain, row.light4.chain,
        };
        var now: usize = 0;
        for (1..count) |next| {
            now = next;
            try t.expectEqual(combat.lights[now], chains[now - 1].?);
        }
        try t.expectEqual(combat.Move.light1, chains[now].?);
        const on: combat.Move = if (count > 2) onward else .heavy;
        try t.expectEqual(on, row.heavy.chain_heavy);
    }
}

test "plumb: a stage a level, each as long as its strip" {
    const t = std.testing;
    for (0..levels) |gain| {
        try t.expectEqual(0, stage_of(11, gain));
        try t.expectEqual(1, stage_of(12, gain));
        try t.expectEqual(gain + 1, stage_of(400, gain));
    }
}
