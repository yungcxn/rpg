//! It Holds On: his own far arm in his other hand; it takes hold of one, climbs him, comes home

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const hp = @import("../../hp.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const acts = @import("../wolf/acts.zig");

pub const Strips = zombie_pack.Tables.Of(.arm);
pub const Limb = zombie_pack.Tables.Of(.limb);
const levels = zombie_pack.levels;

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 1,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = drags, .hold_least = drags_least, .let_go = lets_go },
        .heavy = .{ .tap = .heavy },
    },
};

/// light held on a small one it has: he takes the loose end and drags him; let go, the first
/// level's lets loose, the second's goes half round, the last one's goes over him
pub const drags: combat.Move = .arm_light1;
pub const lets_go: combat.Move = .arm_light2;
/// light while it hangs on somebody: what is left to strike with
pub const shoulders: combat.Move = .arm_light3;
pub const butts: combat.Move = .arm_light4;
/// heavy, once a small one is in its hand: up over his head, down
pub const smashes: combat.Move = .arm_heavy1;
/// heavy while it is out of his reach: he holds out his hand, it lets go and comes
pub const calls: combat.Move = .arm_heavy2;

pub const Act = enum {
    reaches,
    drags,
    lets_go,
    shoulders,
    butts,
    takes,
    smashes,
    calls,
};
pub const act_of = acts.Of(Act, .init(.{
    .reaches = .light1,
    .drags = drags,
    .lets_go = lets_go,
    .shoulders = shoulders,
    .butts = butts,
    .takes = .heavy,
    .smashes = smashes,
    .calls = calls,
})).act;

/// where it holds on: a foot, the belt, the throat
pub const climbs_most = [levels]u2{ 1, 2, 2 };
/// ticks it takes from one to the next
pub const climb_ticks = 16;
/// stacks of slow of who carries it, by how high it is
pub fn slows(climbed: u2) u3 {
    return if (climbed == 0) 1 else 2;
}

const wind_ticks = ticks_of(.wind1);
/// its hand is out ahead and shuts on who is there
pub const meets_at = wind_ticks + Strips.lands(.light, 1, .right).?;
pub const meets_till = meets_at + 6;
/// the key still held by then drags whom it has just got hold of
const grips_at = meets_at + 2;
pub const reach_ticks = wind_ticks + ticks_of(.light);
pub const bumps_at = Strips.lands(.shoulder, 1, .right).?;

/// ticks a small one reels as it takes hold of him, as he is struck while it has him
pub const grip_ticks = 16;
pub const reels_for = 26;
/// px from his feet
pub const bump_reach = 17;

pub fn damage_of(move: combat.Move, comptime gain: usize) u16 {
    const own = if (gain == 0) moves else raised[gain - 1];
    return if (move == butts) own.arm_light4.damage else own.arm_light3.damage;
}

const drag_in_ticks = ticks_of(.drag_in);
const drags_least = drag_in_ticks + 6;
/// who is dragged is hurt every so often
pub const drag_every = 24;
pub const drag_harm = hp.half_heart / 2;
/// ran down by who is dragged
pub const swept_harm = 10;

/// let go: the first one only lies there
pub const dropped_harm = 12;
/// swung round, those it meets and the one in the hand
pub const sling = struct {
    pub const begins = ticks_of(.sling_in);
    pub const frames = 13;
    pub const ends = begins + 2 * frames;
    pub const harm = 20;
    /// px of the ground it reaches, degrees to a side of the arm
    pub const reach = 58;
    pub const wide = 32;
};
/// brought down behind him
pub const hurl = struct {
    pub const lands_at = Strips.lands(.hurl, 1, .right).?;
    /// he looks after him
    pub const over_at = ticks_of(.hurl);
    pub const harm = 32;
    pub const beside_harm = 20;
    pub const beside = 34;
};

const haul_ticks = ticks_of(.haul);
const down_ticks = ticks_of(.down);
const lift_ticks = ticks_of(.lift);
const lands_in = Strips.lands(.down, 1, .right).?;
/// times it comes down
pub const smashes_most = [levels]u2{ 1, 1, 2 };

const Smash = struct {
    /// which of them, the first is 0
    nth: u1,
    /// ticks since it began to come down
    tick: u32,
};

/// which of them it is at, those before it are down
pub fn round_of(ticks: u32) u1 {
    return @intFromBool(ticks >= first_ends);
}

/// null: it goes up, or is spent
pub fn smash_of(ticks: u32, gain: usize) ?Smash {
    const begins = [_]u32{ haul_ticks, haul_ticks + down_ticks + lift_ticks };
    for (begins[0..smashes_most[gain]], 0..) |from, nth| {
        if (ticks >= from and ticks < from + down_ticks) {
            return .{ .nth = @intCast(nth), .tick = ticks - from };
        }
    }
    return null;
}
pub const smash_lands = lands_in;
/// the first is down: he lifts it once more
pub const first_ends = haul_ticks + down_ticks;

/// px from where it comes down he still steps to be over the weakest
pub const steps_most = 26;

/// as hard as it hung high
pub fn smash_damage(gain: usize, climbed: u2) u16 {
    return ([levels]u16{ 24, 26, 26 })[gain] + 7 * @as(u16, climbed);
}
/// who is brought down on somebody softer than on the ground
pub fn held_damage(gain: usize, climbed: u2, on_somebody: bool) u16 {
    const full = smash_damage(gain, climbed);
    return if (on_somebody) full * 2 / 3 else full;
}
/// from the second level on who stands beside it is thrown: px of the ground
pub const beside = [levels]f32{ 0, 32, 40 };
pub const beside_damage = 12;

/// ticks of the call till it lets go
pub const calls_at = 6;
const stoop_ticks = 10;

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

const Blow = struct {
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
    // his strips say how far he goes
    step: i32 = 0,
    chain: ?combat.Move = null,
    chain_heavy: combat.Move = .heavy,
    chain_from: u16 = combat.never,
    cancel_from: u16,
    niche: combat.Niche = .{},
};
const Moves = struct {
    light1: Blow,
    roll_attack: Blow,
    sprint_attack: Blow,
    arm_light1: Blow,
    arm_light2: Blow,
    arm_light3: Blow,
    arm_light4: Blow,
    heavy: Blow,
    arm_heavy1: Blow,
    arm_heavy2: Blow,
};

fn table(comptime gain: usize) Moves {
    const reach: Blow = .{
        .windup = grips_at,
        .recover = reach_ticks + ticks_of(.light_end1) - grips_at - 1,
        .damage = 8 + gain,
        .poise = 1,
        .stamina = 4,
        .chain = .light1,
        .chain_from = reach_ticks + 2,
        .cancel_from = meets_till + 4,
    };
    const smash_ticks = haul_ticks + down_ticks + ticks_of(.down_end1) +
        if (smashes_most[gain] > 1) lift_ticks + down_ticks else 0;
    return .{
        .light1 = reach,
        // never pressed: his keys name his moves
        .roll_attack = reach,
        .sprint_attack = reach,
        .arm_light1 = .{
            .windup = 0,
            .recover = 1,
            .cancel_from = 1,
            .niche = .{ .drain = 1, .walk = fixed.sub(20.0 / 24.0) },
        },
        .arm_light2 = .{
            .windup = 0,
            .recover = let_go_ticks[gain] - 1,
            .stamina = 5,
            .chain = .light1,
            .chain_from = let_go_ticks[gain] - 6,
            .cancel_from = let_go_ticks[gain] - 10,
        },
        .arm_light3 = bump(14 + 2 * gain),
        .arm_light4 = bump(18 + 2 * gain),
        .heavy = .{
            .windup = grips_at,
            .recover = reach_ticks + ticks_of(.light_end1) - grips_at - 1,
            .damage = 8 + gain,
            .poise = 1,
            .stamina = 5,
            .chain = .light1,
            .chain_from = reach_ticks + 2,
            .cancel_from = meets_till + 4,
        },
        .arm_heavy1 = .{
            .windup = haul_ticks,
            .recover = smash_ticks - haul_ticks - 1,
            .damage = smash_damage(gain, 0),
            .stamina = 5,
            .chain = .light1,
            .chain_from = smash_ticks - 8,
            .cancel_from = smash_ticks - ticks_of(.down_end1) - 6,
        },
        .arm_heavy2 = .{
            .windup = calls_at,
            .recover = stoop_ticks + ticks_of(.light_end0) - calls_at - 1,
            .chain = .light1,
            .chain_from = stoop_ticks,
            .cancel_from = calls_at + 1,
        },
    };
}

fn bump(comptime damage: u16) Blow {
    return .{
        // the key still held by then goes on into the drag
        .windup = 10,
        .recover = ticks_of(.shoulder) - 11,
        .damage = damage,
        .poise = 2,
        .stamina = 4,
        .chain = .light1,
        .chain_from = bumps_at + 8,
        .cancel_from = bumps_at + 6,
    };
}

const let_go_ticks = [levels]u16{
    ticks_of(.drag_end),
    sling.ends + ticks_of(.sling_end2),
    ticks_of(.hurl) + ticks_of(.hurl_end2),
};

/// what his hand has: nothing, an arm of the first level, one of the others
pub const Hand = enum { empty, short, long };

/// what a picture of him needs to know besides the tick
pub const State = struct {
    gain: u2,
    hand: Hand,
    /// ticks he has walked as he drags
    walks: u32 = 0,
};

/// a strip of his and one of the arm's on the same tick, null: it is not in his hand. it has let
/// go of him on the way when it takes hold of one: its streak goes on
pub const Pose = struct { move: Strips.Move, limb: ?Limb.Move, tick: u32 };

pub fn pose(move: combat.Move, ticks: u32, state: State) Pose {
    return switch (act_of(move) orelse return named(.idle, state.hand, 0)) {
        .reaches, .takes => {
            if (ticks < wind_ticks) return named(.wind, state.hand, ticks);
            if (ticks < reach_ticks) return .{
                .move = .light,
                .limb = .light,
                .tick = ticks - wind_ticks,
            };
            return last_of(named(.light_end, state.hand, ticks - reach_ticks));
        },
        .shoulders => last_of(.{ .move = .shoulder, .limb = null, .tick = ticks }),
        .butts => last_of(.{ .move = .head, .limb = null, .tick = ticks }),
        .drags => {
            if (ticks < drag_in_ticks) return .{ .move = .drag_in, .limb = null, .tick = ticks };
            const walked = state.walks % ticks_of(.dragwalk);
            return .{ .move = .dragwalk, .limb = null, .tick = walked };
        },
        .lets_go => goes_round(ticks, state.gain),
        .smashes => smashing(ticks, state),
        .calls => {
            if (ticks < stoop_ticks) return .{ .move = .haul, .limb = null, .tick = ticks };
            return last_of(.{ .move = .light_end0, .limb = null, .tick = ticks - stoop_ticks });
        },
    };
}

fn goes_round(ticks: u32, gain: u2) Pose {
    switch (gain) {
        0 => return last_of(.{ .move = .drag_end, .limb = null, .tick = ticks }),
        1 => {
            if (ticks < sling.begins) return .{
                .move = .sling_in,
                .limb = .sling_in,
                .tick = ticks,
            };
            if (ticks < sling.ends) return .{
                .move = .turn,
                .limb = .turn,
                .tick = ticks - sling.begins,
            };
            const spent = ticks - sling.ends;
            return last_of(.{ .move = .sling_end2, .limb = .sling_end, .tick = spent });
        },
        2, 3 => {
            const over = ticks_of(.hurl);
            if (ticks < over) return .{ .move = .hurl, .limb = .hurl, .tick = ticks };
            return last_of(.{ .move = .hurl_end2, .limb = .hurl_end, .tick = ticks - over });
        },
    }
}

/// his feet as he goes round: two frames of the strip, each three of the arm's long
pub fn turn_tick(ticks: u32) u32 {
    return if (ticks / 2 % 6 >= 3) 2 else 0;
}

fn smashing(ticks: u32, state: State) Pose {
    if (ticks < haul_ticks) return .{ .move = .haul, .limb = .haul, .tick = ticks };
    if (smash_of(ticks, state.gain)) |smash| {
        return .{ .move = .down, .limb = .down, .tick = smash.tick };
    }
    const first = haul_ticks + down_ticks;
    const twice = smashes_most[state.gain] > 1;
    if (twice and ticks < first + lift_ticks) {
        return .{ .move = .lift, .limb = .lift, .tick = ticks - first };
    }
    const spent = first + if (twice) lift_ticks + down_ticks else 0;
    return last_of(named(.down_end, state.hand, ticks - spent));
}

/// strips there is one of for each thing in his hand
pub const Named = enum { idle, walk, land_end, hurt, light_end, take, wind, down_end };

pub fn named(what: Named, hand: Hand, tick: u32) Pose {
    const limb: Limb.Move = switch (what) {
        inline else => |own| @field(Limb.Move, @tagName(own)),
    };
    const move: Strips.Move = switch (what) {
        .idle => pick(hand, .idle0, .idle1, .idle2),
        .walk => pick(hand, .walk0, .walk1, .walk2),
        .land_end => pick(hand, .land_end0, .land_end1, .land_end2),
        .hurt => pick(hand, .hurt0, .hurt1, .hurt2),
        .light_end => pick(hand, .light_end0, .light_end1, .light_end2),
        // with an empty hand he does none of these
        .take => pick(hand, .idle0, .take1, .take2),
        .wind => pick(hand, .idle0, .wind1, .wind2),
        .down_end => pick(hand, .light_end0, .down_end1, .down_end2),
    };
    return .{ .move = move, .limb = if (hand == .empty) null else limb, .tick = tick };
}

fn pick(hand: Hand, empty: Strips.Move, short: Strips.Move, long: Strips.Move) Strips.Move {
    return switch (hand) {
        .empty => empty,
        .short => short,
        .long => long,
    };
}

fn last_of(own: Pose) Pose {
    var out = own;
    out.tick = @min(own.tick, ticks_of(own.move) - 1);
    return out;
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
// shortcut: stand-ins, until his own are picked (zombie-sounds)
pub const sounds: Sounds = .{ .swing = .swing, .hit = .thud };
pub const hit_sprays = Spray.none;

/// the strips run alike at every level and to every side (test)
pub fn ticks_of(strip: Strips.Move) u16 {
    return Strips.ticks(strip, 1, .right);
}

test "arm: his strips take as long at every level and to every side, the arm's with them" {
    const t = std.testing;
    const facings = std.enums.values(@import("form_pack").Facing);
    for (std.enums.values(Strips.Move)) |move| for (1..levels + 1) |level| for (facings) |facing| {
        try t.expectEqual(ticks_of(move), Strips.ticks(move, @intCast(level), facing));
        const name = @tagName(move);
        const bare = std.mem.trimEnd(u8, name, "012");
        const limb = std.meta.stringToEnum(Limb.Move, bare) orelse continue;
        const long = Limb.ticks(limb, @intCast(level), facing);
        if (move == .turn) {
            if (long > 0) try t.expectEqual(2 * sling.frames, long);
        } else if (long > 0) try t.expectEqual(ticks_of(move), long);
    };
}

test "arm: every tick of every move shows a frame of his, and of the arm's where he has it" {
    const t = std.testing;
    const facings = std.enums.values(@import("form_pack").Facing);
    for (std.enums.values(combat.Move)) |move| for (0..levels) |gain| for (0..400) |tick| {
        for (std.enums.values(Hand)) |hand| {
            const state: State = .{ .gain = @intCast(gain), .hand = hand, .walks = 7 };
            const now = pose(move, @intCast(tick), state);
            const long = if (now.move == .turn) 2 * sling.frames else ticks_of(now.move);
            try t.expect(now.tick < long);
            const limb = now.limb orelse continue;
            for (facings) |facing| {
                try t.expect(Limb.strip(limb, @intCast(gain + 1), facing).count > 0);
            }
        }
    };
}

test "arm: it comes down once, at the last level twice" {
    const t = std.testing;
    for (smashes_most, 0..) |most, gain| {
        var lands: usize = 0;
        for (0..300) |tick| {
            const smash = smash_of(@intCast(tick), gain) orelse continue;
            lands += @intFromBool(smash.tick == smash_lands);
        }
        try t.expectEqual(most, lands);
    }
}
