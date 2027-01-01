//! Red Arms, the coal: a fire handed from arm to arm, bigger with each blow that lands, then thrown

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const acts = @import("../wolf/acts.zig");

pub const sheet: alien_pack.Sheet = .arms;
pub const Strips = alien_pack.Tables.Of(sheet);

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 1,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = ring, .let_go = ring_ends },
        .heavy = .{ .tap = .heavy, .hold = feeds, .let_go = bursts },
    },
};

/// the same blow with the other arm, no bigger: a chain of two would want a finisher
pub const second: combat.Move = .arm_light4;
/// light held: his legs planted round him as burning posts; let go, he stands up again
pub const ring: combat.Move = .arm_light1;
pub const ring_ends: combat.Move = .arm_light2;
/// both ways at once, with the whole blaze in his hand
pub const twin: combat.Move = .arm_light3;
/// heavy held: the fires of all who burn run to him; let go, they fall apart to all sides
pub const feeds: combat.Move = .arm_heavy1;
pub const bursts: combat.Move = .arm_heavy2;

pub const Act = enum { first, second, twin, throws, ring, ring_ends, feeds, bursts };
pub const act_of = acts.Of(Act, .init(.{
    .first = .light1,
    .second = second,
    .twin = twin,
    .throws = .heavy,
    .ring = ring,
    .ring_ends = ring_ends,
    .feeds = feeds,
    .bursts = bursts,
})).act;

/// the fire: a coal, a flame, a blaze
pub const smallest = 1;
pub const biggest = 3;

/// what he carries from move to move
pub const Coal = struct {
    size: u2 = smallest,
    /// the arm that holds it strikes next: the first or the second
    second: bool = false,
};

pub fn pressed(move: combat.Move, coal: Coal, gain: usize) combat.Move {
    if (move != .light1) return move;
    if (gain == twin_gain and coal.size == biggest) return twin;
    return if (coal.second) second else .light1;
}

/// the tick of a light on which one arm hands the fire to the other
const handed_at = 30;
const twin_handed_at = 38;

pub fn hands_at(move: combat.Move) u32 {
    return if (move == twin) twin_handed_at else handed_at;
}

/// the tick after the blow on which the fire it won is his
const fed_after = out_ticks;

/// the fire after tick `ticks` of a move, `landed`: its blow hit
pub fn moves_on(move: combat.Move, coal: Coal, landed: bool, ticks: u32, gain: usize) Coal {
    var out = coal;
    switch (act_of(move) orelse return out) {
        .first, .second => {
            if (landed and ticks == lands_at(strip_of(move).?, gain) + fed_after) {
                out.size = @min(coal.size +| 1, biggest);
            }
            if (ticks == hands_at(move)) out.second = move == .light1;
        },
        .twin => if (ticks == hands_at(move)) {
            out.second = true;
        },
        // it leaves him whole, what is left at his arm's end is a coal again
        .throws => if (ticks == throws_at(gain)) return .{},
        .bursts => if (ticks == lands_at(.burst, gain)) return .{},
        .ring, .ring_ends, .feeds => {},
    }
    return out;
}

/// a strip of his sheet and the tick in it
pub const Pose = struct { move: Strips.Move, tick: u32 };

pub fn pose(move: combat.Move, ticks: u32, gain: usize) Pose {
    if (move == ring) return after(.held_in, .held, ticks, gain);
    if (move == feeds) {
        const own = ticks_of(.feed_in, gain);
        if (ticks < own) return .{ .move = .feed_in, .tick = ticks };
        const stage = stage_of(ticks);
        const strips = [_]Strips.Move{ .feed1, .feed2, .feed3 };
        const begun = stage_ticks * @as(u32, stage - 1);
        return looped(strips[stage - 1], ticks - own - begun, gain);
    }
    const strip = strip_of(move) orelse return looped(.idle, ticks, gain);
    return after(strip, rests_in(move), ticks, gain);
}

// a strip once, then the one that follows it round and round
fn after(first: Strips.Move, then: Strips.Move, ticks: u32, gain: usize) Pose {
    const whole = ticks_of(first, gain);
    if (ticks < whole) return .{ .move = first, .tick = ticks };
    return looped(then, ticks - whole, gain);
}

fn looped(move: Strips.Move, ticks: u32, gain: usize) Pose {
    const whole = ticks_of(move, gain);
    var tick = ticks;
    // a hold goes on for a few rounds at most: cheaper than a divide
    while (tick >= whole) tick -= whole;
    return .{ .move = move, .tick = tick };
}

fn strip_of(move: combat.Move) ?Strips.Move {
    return switch (act_of(move) orelse return null) {
        .first => .light1,
        .second => .light2,
        .twin => .twin,
        .throws => .heavy,
        .ring_ends => .held_out,
        .bursts => .burst,
        .ring, .feeds => null,
    };
}

// how his arms come home after it
fn rests_in(move: combat.Move) Strips.Move {
    return switch (act_of(move) orelse return .idle) {
        .first => .light1_end,
        .second => .light2_end,
        .twin => .twin_end,
        .throws, .ring, .ring_ends, .feeds, .bursts => .idle,
    };
}

/// stages of the fed fire: the longer he holds, the farther off burning foes give theirs
pub const stages = 3;
const stage_ticks = 40;
pub const calls_from = [stages]i32{ 60, 96, 132 };

/// the stage of the held heavy at tick `ticks`, from 1
pub fn stage_of(ticks: u32) u2 {
    const own = ticks_of(.feed_in, 0);
    const held = ticks -| own;
    if (held >= 2 * stage_ticks) return 3;
    return if (held >= stage_ticks) 2 else 1;
}

/// px an arm's end gets to from his feet
pub const reach = [alien_pack.levels]i32{ 34, 42, 50 };
const arm_side = 11;
/// ticks a blow may meet from the one it lands on
const out_ticks = 4;

/// a light's blow round his feet: px ahead, behind, to each side
pub const Blow = struct { ahead: i32, back: i32, side: i32 = arm_side };

pub fn blow_at(move: combat.Move, ticks: u32, gain: usize) ?Blow {
    const both = move == twin;
    if (!lashes(move)) return null;
    const at = lands_at(strip_of(move).?, gain);
    if (ticks < at or ticks >= at + out_ticks) return null;
    return .{ .ahead = reach[gain], .back = if (both) reach[gain] else 0 };
}

/// what it reaches, his feet at `at`: an arm goes up from his shoulder, so farther up the picture
/// than down
pub fn box_of(blow: Blow, at: [2]i32, dir: SheetStrip.Dir) [4]i32 {
    const long = blow.ahead + blow.back;
    const up = if (dir == .up) blow.ahead else blow.back;
    const down = @divTrunc((if (dir == .up) blow.back else blow.ahead) * 3, 4);
    const wide = 2 * blow.side;
    return switch (dir) {
        .right => .{ at[0] - blow.back, at[1] - blow.side - 4, long, wide },
        .left => .{ at[0] - blow.ahead, at[1] - blow.side - 4, long, wide },
        .up, .down => .{ at[0] - blow.side, at[1] - up, wide, up + down },
    };
}

/// a move whose arms go for whom he strikes
pub fn lashes(move: combat.Move) bool {
    return move == .light1 or move == second or move == twin;
}

/// its blow is over: whom it met may fly off
pub fn is_over(move: combat.Move, ticks: u32, gain: usize) bool {
    return ticks >= lands_at(strip_of(move).?, gain);
}

/// the tick the fire leaves his arm
pub fn throws_at(gain: usize) u16 {
    return lands_at(.heavy, gain);
}

/// the ring: the ticks from which its posts strike, posts by level, and what one takes
pub const ring_from = 6;
pub const posts = [alien_pack.levels]u8{ 4, 5, 6 };
pub const post_damage = [alien_pack.levels]u16{ 9, 11, 13 };
/// px round his feet a post strikes at, half that up and down
pub const ring_reach = [alien_pack.levels]i32{ 36, 40, 45 };
/// ticks until the same foe may be struck again, a post strikes again
pub const struck_again = 28;
pub const post_again = 18;

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

// only the third level has a second arm to spare
const twin_gain = 2;

fn table(comptime gain: usize) Moves {
    const more = 2 * gain;
    return .{
        .light1 = lash(.light1, .light1_end, 12 + more, 1, gain),
        // never pressed: his keys name his moves
        .roll_attack = lash(.light1, .light1_end, 12 + more, 1, gain),
        .sprint_attack = lash(.light1, .light1_end, 12 + more, 1, gain),
        .arm_light1 = .{
            .windup = 0,
            .active = 1,
            .recover = 1,
            .cancel_from = 1,
            // his feet go in rounds as the ring walks
            .niche = .{ .walk = fixed.sub(0.8) },
        },
        .arm_light2 = .{
            .windup = 1,
            .active = 1,
            .recover = ticks_of(.held_out, gain) - 2,
            .chain = .light1,
            .chain_from = 20,
            .cancel_from = 6,
        },
        .arm_light3 = lash(.twin, .twin_end, 16 + more, 2, twin_gain),
        .arm_light4 = lash(.light2, .light2_end, 12 + more, 1, gain),
        .heavy = .{
            .windup = throws_at(gain),
            .active = 1,
            .recover = ticks_of(.heavy, gain) - throws_at(gain) - 1,
            .damage = 18 + more,
            .poise = 3,
            .stamina = 8,
            .chain = .light1,
            .chain_from = 48,
            .cancel_from = throws_at(gain) + 14,
        },
        .arm_heavy1 = .{ .windup = 0, .active = 1, .recover = 1, .cancel_from = 1 },
        .arm_heavy2 = .{
            .windup = lands_at(.burst, gain),
            .active = 1,
            .recover = ticks_of(.burst, gain) - lands_at(.burst, gain) - 1,
            .damage = 16 + more,
            .poise = 4,
            .chain = .light1,
            .chain_from = 56,
            .cancel_from = 40,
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
    // he strikes from where he stands, his arms go there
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
    arm_light3: Swing,
    arm_light4: Swing,
    heavy: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
};

fn lash(strip: Strips.Move, home: Strips.Move, damage: u16, poise: u8, gain: usize) Swing {
    const at = lands_at(strip, gain);
    const whole = ticks_of(strip, gain);
    return .{
        .windup = at,
        .active = out_ticks,
        .recover = whole + ticks_of(home, gain) - at - out_ticks,
        .cast = .none,
        .damage = damage,
        .poise = poise,
        .stamina = 4,
        .knock = fixed.sub(1.6),
        .chain = .light1,
        // the other arm has the fire by then
        .chain_from = whole + 3,
        .cancel_from = at + out_ticks + 2,
    };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .alien_redarms_lash1_1, .hit = .alien_redarms_hit1_1 };
pub const hit_sprays = Spray.none;

/// the strips run alike to every side (test)
fn ticks_of(strip: Strips.Move, gain: usize) u16 {
    return Strips.ticks(strip, @intCast(gain + 1), .right);
}
fn lands_at(strip: Strips.Move, gain: usize) u16 {
    return Strips.lands(strip, @intCast(gain + 1), .right).?;
}

test "a blow that lands makes the fire bigger, one that misses only hands it on" {
    const t = std.testing;
    var coal: Coal = .{};
    for ([_]bool{ false, true, true, true }, [_]u2{ 1, 2, 3, 3 }) |landed, size| {
        const move = pressed(.light1, coal, 0);
        const was = coal.second;
        try t.expectEqual(@as(combat.Move, if (was) second else .light1), move);
        for (0..60) |tick| coal = moves_on(move, coal, landed, @intCast(tick), 0);
        try t.expectEqual(size, coal.size);
        try t.expectEqual(!was, coal.second);
    }
    try t.expectEqual(twin, pressed(.light1, coal, 2));
    for (0..60) |tick| coal = moves_on(.heavy, coal, false, @intCast(tick), 0);
    try t.expectEqual(Coal{}, coal);
}

test "his strips take as long to every side and land on the same tick" {
    const t = std.testing;
    const facings = std.enums.values(@import("form_pack").Facing);
    for (std.enums.values(Strips.Move)) |move| for (1..alien_pack.levels + 1) |worn| {
        const level: u2 = @intCast(worn);
        // a move only the third level has
        if (Strips.strip(move, level, .right).count == 0) continue;
        for (facings) |facing| {
            try t.expectEqual(ticks_of(move, worn - 1), Strips.ticks(move, level, facing));
            try t.expectEqual(
                Strips.lands(move, level, .right),
                Strips.lands(move, level, facing),
            );
        }
    };
}

test "every tick of every move of his shows a frame of his sheet" {
    const t = std.testing;
    for (std.enums.values(combat.Move)) |move| for (0..alien_pack.levels) |gain| {
        if (move == twin and gain < twin_gain) continue;
        for (0..400) |tick| {
            const now = pose(move, @intCast(tick), gain);
            try t.expect(now.tick < ticks_of(now.move, gain));
        }
    };
}
