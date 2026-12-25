//! the werewolf's night on his claws: lights that smear it, heavies that use what lies there

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const WolfStand = @import("Stand.zig");
const acts = @import("acts.zig");

pub const sheet: wolf_pack.Sheet = .night;
const Strips = wolf_pack.Of(sheet);

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 3,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = drags },
        .heavy = .{ .tap = .heavy, .hold = gathers, .let_go = throws },
    },
};

/// light held: he gallops, night runs out behind him
pub const drags: combat.Move = .arm_light1;
/// heavy held: the night runs up into his arms, let go he strikes with all of it
pub const gathers: combat.Move = .arm_heavy2;
pub const throws: combat.Move = .arm_heavy1;

pub const Act = enum { first, second, third, drags, calls, gathers, throws };
pub const act_of = acts.Of(Act, .init(.{
    .first = .light1,
    .second = .light2,
    .third = .light3,
    .drags = drags,
    .calls = .heavy,
    .gathers = gathers,
    .throws = throws,
})).act;

const lights = [_]combat.Move{ .light1, .light2, .light3 };

/// the light whose turn it is
pub fn pressed(move: combat.Move, how: WolfStand) combat.Move {
    return if (move == .light1) lights[how.turn] else move;
}

pub fn holds(_: combat.Move, _: WolfStand) bool {
    return true;
}

/// the stages he has from tick `ticks` of a move on, null: as before it
pub fn stands(move: combat.Move, _: WolfStand, _: bool, ticks: u32, gain: usize) ?u2 {
    return switch (act_of(move) orelse return null) {
        .first, .second, .third, .calls, .drags => null,
        .gathers => if (ticks == 1) 0 else stage_at(ticks, gain),
        .throws => if (ticks + 1 == ticks_of(throw_strips[0], gain)) 0 else null,
    };
}

/// the ticks a stage of the gather takes, and those he first opens his arms in
pub const stage_ticks = 18;
pub fn opens(gain: usize) u16 {
    return ticks_of(.gather, gain);
}

/// the stage reached on exactly this tick: as many as his level
pub fn stage_at(ticks: u32, gain: usize) ?u2 {
    for (1..gain + 2) |stage| {
        if (ticks == opens(gain) + stage * stage_ticks) return @intCast(stage);
    }
    return null;
}

/// a strip of his sheet and the tick in it
pub const Pose = struct { move: Strips.Move, tick: u32 };

const throw_strips = [wolf_pack.levels]Strips.Move{ .throw1, .throw2, .throw3 };
const gather_strips = [wolf_pack.levels]Strips.Move{ .gather1, .gather2, .gather3 };

pub fn pose(move: combat.Move, how: WolfStand, _: bool, ticks: u32, gain: usize) Pose {
    switch (act_of(move) orelse return .{ .move = .idle, .tick = ticks }) {
        .drags => return .{ .move = .drag, .tick = looped(ticks, ticks_of(.drag, gain)) },
        .calls => return .{ .move = .tap, .tick = ticks },
        .throws => return .{ .move = throw_strips[thrown(how.count)], .tick = ticks },
        .gathers => {
            const open = opens(gain);
            if (ticks < open) return .{ .move = .gather, .tick = ticks };
            var stage: usize = 0;
            var tick = ticks - open;
            while (stage < gain and tick >= stage_ticks) : (stage += 1) tick -= stage_ticks;
            return .{ .move = gather_strips[stage], .tick = tick };
        },
        .first, .second, .third => {},
    }
    const strip, const end = light_strips(move).?;
    const whole = ticks_of(strip, gain);
    if (ticks < whole) return .{ .move = strip, .tick = ticks };
    return .{ .move = end, .tick = ticks - whole };
}

// let go before the first stage it is that one's throw
fn thrown(count: u2) usize {
    return count -| 1;
}

fn light_strips(move: combat.Move) ?[2]Strips.Move {
    return switch (act_of(move) orelse return null) {
        .first => .{ .light1, .light1_end },
        .second => .{ .light2, .light2_end },
        .third => .{ .light3, .light3_end },
        .drags, .calls, .gathers, .throws => null,
    };
}

// a run goes on for a few dozen rounds at most: cheaper than a divide
fn looped(ticks: u32, whole: u32) u32 {
    var left = ticks;
    while (left >= whole) left -= whole;
    return left;
}

/// what he shows out of a move
pub fn stance(gait: wolf_pack.Gait, _: WolfStand) Strips.Move {
    return switch (gait) {
        inline else => |tag| @field(Strips.Move, @tagName(tag)),
    };
}

/// px ahead of his feet, px to each side of the way he looks
pub const Blow = struct { at: u16, reach: i32, side: i32 };

/// how much longer the night makes his claws, px by level
const claws_long = [3]i32{ 6, 10, 16 };
const light_reach = 24;
const light_side = 13;
const drag_reach = 18;
const throw_reach = 52;
const throw_reach_more = 5;
const throw_side = 18;
/// ticks a blow may meet from the one it lands on
const out_ticks = 4;

/// the blow whose ticks these are, null: none is out
pub fn blow_at(move: combat.Move, ticks: u32, gain: usize) ?Blow {
    const long = claws_long[gain];
    if (move == drags) return .{
        .at = 0,
        .reach = drag_reach + @divTrunc(long * 3, 5),
        .side = light_side,
    };
    const light = light_strips(move);
    if (light == null and move != throws) return null;
    const strip = if (light) |both| both[0] else throw_strips[0];
    const at = lands_at(strip, gain);
    if (ticks < at or ticks >= at + out_ticks) return null;
    if (move == throws) {
        const more = throw_reach_more * @as(i32, @intCast(gain + 1));
        return .{ .at = at, .reach = throw_reach + more, .side = throw_side };
    }
    return .{ .at = at, .reach = light_reach + long, .side = light_side };
}

/// by night his blows are a quarter quicker: every such tick they run two
pub const twice_every = 4;

/// the tick of the tap from which the claws stand up out of his night, their ticks until they
/// close, and all they stand there
pub const called_at = 14;
pub const closes_after = 22;
pub const fangs_stand = 44;
/// what their closing takes from who stands in it
pub fn closed_harm(gain: usize) u16 {
    return ([3]u16{ 26, 32, 40 })[gain];
}
/// what each stage gathered adds to the throw
pub const stage_harm = 9;

/// px round the blots the run leaves, one every `drag_every` ticks: they touch in every direction
pub const drag_blot = [3]f32{ 9, 11, 14 };
/// (he runs half as fast again as in the pictures they were picked from)
pub const drag_every = 4;

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

// a tick later than the strip's own: the pose comes home over these
const home = 8;
// the last of the three stands a moment longer
const last_rests = 4;
const run_pace = fixed.sub(2.4);

fn table(comptime gain: usize) Moves {
    const more = 2 * gain;
    return .{
        .light1 = swipe(.light1, 9 + more, 1, gain),
        .light2 = swipe(.light2, 9 + more, 1, gain),
        .light3 = blk: {
            var out = swipe(.light3, 12 + more, 2, gain);
            out.recover += last_rests;
            break :blk out;
        },
        .arm_light1 = .{
            .windup = 0,
            .active = 1,
            .recover = 1,
            .cancel_from = 1,
            .cast = .none,
            .damage = 8 + more,
            .poise = 1,
            .chain_from = 1,
            .niche = .{ .walk = run_pace, .steers = true, .drain = 6 },
        },
        // still held as the claws would be called he opens his arms instead
        .heavy = .{
            .windup = called_at,
            .active = out_ticks,
            // done by what he calls, not by a blade
            .damage = closed_harm(gain),
            .recover = ticks_of(.tap, gain) - called_at - out_ticks,
            .stamina = 9,
            .chain = .light1,
            .chain_from = ticks_of(.tap, gain) - 8,
            .cancel_from = lands_at(.tap, gain) + out_ticks,
        },
        .arm_heavy2 = .{ .windup = 0, .active = 1, .recover = 1, .cancel_from = 1 },
        .arm_heavy1 = blk: {
            const at = lands_at(.throw1, gain);
            const whole = ticks_of(.throw1, gain);
            break :blk .{
                .windup = at,
                .active = out_ticks,
                .recover = whole - at - out_ticks,
                .cast = .none,
                .damage = 16 + 2 * more,
                .poise = 3,
                .stamina = 9,
                .knock = fixed.sub(3),
                .chain = .light1,
                .chain_from = whole - 8,
                .cancel_from = at + out_ticks + 6,
            };
        },
    };
}

const Swing = struct {
    windup: u16,
    active: u16,
    recover: u16,
    // his body is the pack's: no pose of the sheet
    motion: combat.Motion = .shoot,
    cast: combat.Cast = .own,
    damage: u16 = 0,
    poise: u8 = 0,
    knock: i32 = 0,
    stamina: u16 = 0,
    // his strips say themselves how far he goes in them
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
    arm_light1: Swing,
    heavy: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
};

fn swipe(strip: Strips.Move, damage: u16, poise: u8, gain: usize) Swing {
    const at = lands_at(strip, gain);
    const whole = ticks_of(strip, gain);
    return .{
        .windup = at,
        .active = out_ticks,
        .recover = whole + home - at - out_ticks,
        .cast = .none,
        .damage = damage,
        .poise = poise,
        .stamina = 4,
        .chain = .light1,
        .chain_from = whole,
        .cancel_from = at + out_ticks + 2,
    };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{
    .swing = .wolf_night_swing_1,
    .hit = .wolf_night_rakes1_1,
    .clink = .wolf_scrape,
};
pub const hit_sprays = Spray.none;

/// the strips run alike to every side
fn ticks_of(strip: Strips.Move, gain: usize) u16 {
    return Strips.ticks(strip, @intCast(gain + 1), .right);
}
fn lands_at(strip: Strips.Move, gain: usize) u16 {
    return Strips.lands(strip, @intCast(gain + 1), .right).?;
}

test "he gathers as many stages as his level, each strip shown at its own; the throw keeps it" {
    const t = std.testing;
    for (0..wolf_pack.levels) |gain| {
        var how: WolfStand = .{ .count = 2 };
        for (0..200) |tick| {
            how.count = stands(gathers, how, false, @intCast(tick), gain) orelse how.count;
        }
        try t.expectEqual(gain + 1, how.count);
        try t.expectEqual(gather_strips[gain], pose(gathers, how, false, 200, gain).move);
        try t.expectEqual(gather_strips[0], pose(gathers, .{}, false, opens(gain), gain).move);
        try t.expectEqual(throw_strips[gain], pose(throws, how, false, 0, gain).move);
        const last = ticks_of(.throw1, gain) - 1;
        try t.expectEqual(0, stands(throws, how, false, last, gain).?);
    }
}

test "every throw runs as long as the first and lands with it, to every side" {
    const t = std.testing;
    for (0..wolf_pack.levels) |gain| for (throw_strips[0 .. gain + 1]) |strip| {
        try t.expectEqual(ticks_of(.throw1, gain), ticks_of(strip, gain));
        try t.expectEqual(lands_at(.throw1, gain), lands_at(strip, gain));
        for (std.enums.values(wolf_pack.Facing)) |facing| {
            const level: u2 = @intCast(gain + 1);
            try t.expectEqual(ticks_of(strip, gain), Strips.ticks(strip, level, facing));
        }
    };
}
