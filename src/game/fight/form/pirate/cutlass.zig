//! the pirate's cutlass and pistols: keys, moves by level, the volley's beats, what a blow takes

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
    .own_hit_look = true,
    .keys = .{
        // its system ends the hold, the running cut first
        .light = .{
            .tap = .light1,
            .hold = holds,
            .hold_from = .light1,
            .hold_least = combat.never,
            .let_go = lets_go,
        },
        .heavy = .{ .tap = .heavy },
    },
};
/// light held: cut after cut, shot after shot; let go it is the way home of its last cut
pub const holds: combat.Move = .arm_light1;
pub const lets_go: combat.Move = .arm_light2;
/// from the second level on, a foe behind him
pub const about: combat.Move = .arm_light3;
/// no key starts these: the volley from the hip or both ways out of his coat, then the blade back
/// in his hand, out of the turf or out of the air
pub const hip: combat.Move = .arm_heavy1;
pub const whirl: combat.Move = .arm_heavy2;
pub const pull: combat.Move = .arm_heavy3;
pub const catches: combat.Move = .arm_heavy4;

pub const Deed = enum {
    none,
    light1,
    light2,
    light3,
    holds,
    lets_go,
    about,
    throw,
    volley,
    pull,
    catches,
};
pub const deeds = std.enums.EnumArray(combat.Move, Deed).initDefault(.none, .{
    .light1 = .light1,
    .light2 = .light2,
    .light3 = .light3,
    .arm_light1 = .holds,
    .arm_light2 = .lets_go,
    .arm_light3 = .about,
    .heavy = .throw,
    .arm_heavy1 = .volley,
    .arm_heavy2 = .volley,
    .arm_heavy3 = .pull,
    .arm_heavy4 = .catches,
});

pub const levels = 3;

/// px of his blade
const long = [levels]f32{ 21, 30, 43 };
/// the first a light meets stands no farther ahead
pub const reach = [levels]f32{ 57, 65, 75 };
/// so many foes a light meets, the ones behind the first are the ball's
pub const lined = [levels]u8{ 1, 2, 3 };
/// px ahead the third light throws one, the others stand closer
pub const throws_px = blades(26);
pub const cuts_px = blades(-6);
/// a ball that meets nobody goes into the turf so far ahead
pub const misses_px = 112;
pub const honest_misses_px = 96;

fn blades(comptime more: f32) [levels]f32 {
    var out: [levels]f32 = undefined;
    for (&out, long) |*px, blade| px.* = blade + more;
    return out;
}

/// ticks from a light's first to its last foe, each the next
pub const behind_wait = 2;
/// a cut lands so long after its shot
const cut_after = 4;
/// ticks after a cut from which on the next press goes
const next_after = 4;

pub const Light = struct {
    pub const shot = 12;
    pub const cut = shot + cut_after;
    pub const over = 24;
};
pub const Third = struct {
    pub const shot = 18;
    pub const cut = shot + cut_after;
    pub const over = 38;
};
pub const About = struct {
    pub const cut = 16;
    pub const shot = 34;
    /// the ball is in him
    pub const met = 36;
    pub const ticks = 50;
    /// a turn round counts so long
    pub const turned_for = 12;
};
pub const Held = struct {
    /// one round of its strip; it is come into on the first shot
    pub const round = 74;
    pub const from = 10;

    pub fn at(ticks: u32) u32 {
        return (ticks + from) % round;
    }
};
const home_ticks = 12;

pub const Throw = struct {
    /// the blade's point is in the turf
    pub const stuck = 10;
    /// the coin leaves his thumb: from here on nothing is taken back
    pub const thrown = 16;
    /// the palm it falls to is open
    pub const palm = 34;
    pub const known = 38;
};
pub const Pull = struct {
    pub const out = 6;
    pub const ticks = 18;
};
pub const Catch = struct {
    /// it is in his hand and goes on into a cut, over so many ticks later
    pub const caught = 6;
    pub const cut = caught + 4;
    pub const over = 18;
    pub const ticks = 28;
};

pub const Kind = enum { flick, third, slash, shot };
/// one blow of a light, in the ticks of its strip; no `shot`: the blade alone, no `cut`: the ball
pub const Stroke = struct {
    kind: Kind,
    shot: ?u32 = null,
    cut: ?u32 = null,
    /// ticks of its wind up, px back in it and px on with the blow
    winds: u32,
    on: f32 = 0,

    pub fn lands(stroke: Stroke) u32 {
        return stroke.cut orelse About.met;
    }

    // the last px he goes on after the blow, 1 over so many ticks
    const trails = 8;

    fn way(stroke: Stroke, ticks: u32) f32 {
        const cut = stroke.cut orelse return 0;
        const strikes = cut - cut_after;
        return -2 * past(ticks, strikes - stroke.winds, strikes) +
            stroke.on * past(ticks, strikes, cut) + past(ticks, cut, cut + trails);
    }
};

const light1 = [_]Stroke{.{ .kind = .flick, .shot = 12, .cut = 16, .winds = 12, .on = 6 }};
const light2 = [_]Stroke{.{ .kind = .flick, .shot = 12, .cut = 16, .winds = 12, .on = 5 }};
const light3 = [_]Stroke{.{ .kind = .third, .shot = 18, .cut = 22, .winds = 18, .on = 8 }};
const held = [_]Stroke{
    .{ .kind = .flick, .shot = 10, .cut = 14, .winds = 10, .on = 9 },
    .{ .kind = .flick, .shot = 28, .cut = 32, .winds = 10, .on = 9 },
    .{ .kind = .third, .shot = 54, .cut = 58, .winds = 18, .on = 8 },
};
const turned = [_]Stroke{
    .{ .kind = .slash, .cut = About.cut, .winds = 12, .on = 5 },
    .{ .kind = .shot, .shot = About.shot, .winds = 0 },
};

pub fn strokes(move: combat.Move) []const Stroke {
    return switch (deeds.get(move)) {
        .light1 => &light1,
        .light2 => &light2,
        .light3 => &light3,
        .holds => &held,
        .about => &turned,
        .none, .lets_go, .throw, .volley, .pull, .catches => &.{},
    };
}

/// ticks into the strip his strokes are told in
pub fn strip_tick(move: combat.Move, ticks: u32) u32 {
    return if (move == holds) Held.at(ticks) else ticks;
}

/// px this tick of the move takes him along his look
pub fn stride(move: combat.Move, ticks: u32) f32 {
    // on from the blade he put in the turf, and back to it
    if (move == .heavy) return beside_px * step_of(ticks, Throw.stuck + 2, Throw.thrown);
    // a move out of another is first seen on its tick 1
    if (move == pull) return -beside_px * step_of(ticks, 1, Pull.out);
    var sum: f32 = 0;
    const now = strip_tick(move, ticks);
    if (now == 0) return 0;
    for (strokes(move)) |stroke| sum += stroke.way(now) - stroke.way(now - 1);
    return sum;
}

const beside_px = 5;

fn step_of(ticks: u32, from: u32, to: u32) f32 {
    return past(ticks, from, to) - if (ticks == 0) 0 else past(ticks - 1, from, to);
}

// 0 to 1: how far tick `ticks` is from tick `from` to the end of the one before `to`
fn past(ticks: u32, from: u32, to: u32) f32 {
    if (ticks < from) return 0;
    const gone: f32 = @floatFromInt(ticks + 1 - from);
    return @min(1, gone / @as(f32, @floatFromInt(to - from)));
}

/// the held light is between two cuts: here it may end. how many of the round are done
pub fn between_cuts(ticks: u32) ?u8 {
    const now = Held.at(ticks);
    if (now < held[0].shot.?) return 0;
    for (held, 1..) |stroke, done| {
        if (now < stroke.cut.? + next_after) return null;
        if (done == held.len or now < held[done].shot.?) return @intCast(done);
    }
    unreachable;
}

/// the volley, in ticks from the known face on
pub const Beats = struct {
    whirls: bool,
    /// shot under the skull at marked foes; else one ball a foe
    wild: bool,

    /// from this ball on a beat is half as long
    const quick_from = 6;
    /// the last of the smoke, or his coat falling shut
    pub const smoke = 4;
    /// under the skull his hands are empty: nothing goes back under the coat
    pub const empty = 2;
    pub const shuts = 8;

    /// the coin leaves his palm
    pub fn leaves(beats: Beats) u32 {
        return if (beats.whirls) 4 else 6;
    }

    /// he kicks the blade up out of the turf, under the skull alone
    pub fn kicks(beats: Beats) u32 {
        return if (beats.whirls) 10 else beats.first();
    }

    pub fn first(beats: Beats) u32 {
        return if (beats.whirls or beats.wild) 14 else 10;
    }

    pub fn quick(ball: usize) bool {
        return ball >= quick_from;
    }

    /// from ball `ball` or the pair it opens to the next
    pub fn after(beats: Beats, ball: usize) u32 {
        const whole: u32 = if (beats.wild and !beats.whirls) 6 else 8;
        return if (quick(ball)) whole / 2 else whole;
    }

    /// from the last beat's shot until the arms come down: a whirl's strip ends on it sooner
    pub fn settles(beats: Beats, ball: usize) u32 {
        const whole = beats.after(ball);
        return if (beats.whirls and !quick(ball)) whole - 2 else whole;
    }

    pub fn hands(beats: Beats, gain: usize) usize {
        return if (beats.whirls and gain > 0) 2 else 1;
    }

    /// balls each of `count` marked foes takes
    pub fn rounds(beats: Beats, gain: usize, count: usize) usize {
        if (!beats.wild) return 1;
        if (beats.whirls and gain > 0) return if (count < 2) 6 else 3;
        return @max(2, 5 -| count);
    }

    /// until the last arms are down, if every ball is shot
    pub fn all(beats: Beats, gain: usize, balls: usize) u32 {
        var sum = beats.first();
        const step = beats.hands(gain);
        var ball: usize = 0;
        while (ball + step < balls) : (ball += step) sum += beats.after(ball);
        return sum + beats.settles(ball);
    }
};

/// what his body shows that no move says, and whether his blade is off his hand
pub const Shows = struct {
    body: pirate_pack.Move = .coin_known,
    tick: u8 = 0,
    /// let go after the second cut of the round: another way home
    second: bool = false,
    away: bool = false,
};

pub const harm = struct {
    pub const light = [levels]u16{ 8, 10, 12 };
    pub const third = [levels]u16{ 12, 14, 15 };
    /// a ball each; two of the skull's, the fewest a foe takes, are more than one of the bones'
    pub const bones = [levels]u16{ 23, 27, 32 };
    pub const skull = [levels]u16{ 12, 15, 17 };
    pub const honest = [levels]u16{ 10, 12, 14 };

    comptime {
        for (bones, skull) |once, each| std.debug.assert(2 * each > once);
    }
};

pub const stamina = struct {
    pub const light = 5;
    pub const third = 6;
    pub const heavy = 10;
};

pub const moves = .{
    .light1 = lit(Light.cut, Light.over + home_ticks, .light2),
    .light2 = lit(Light.cut, Light.over + home_ticks, .light3),
    .light3 = lit(Third.cut, Third.over + home_ticks, .light1),
    .arm_light1 = Move{ .windup = 0, .active = 1, .recover = 1 },
    .arm_light2 = Move{
        .windup = 0,
        .active = 1,
        .recover = home_ticks - 1,
        .chain = .light1,
        .chain_from = 1,
        .cancel_from = 1,
    },
    .arm_light3 = Move{
        .windup = About.cut,
        .active = About.met + 1 - About.cut,
        .recover = About.ticks - About.met - 1,
        .stamina = stamina.light,
        .chain = .light1,
        .chain_from = About.shot + next_after,
        .cancel_from = About.met + 1,
    },
    .heavy = Move{
        .windup = Throw.thrown,
        .active = Throw.known - Throw.thrown,
        .recover = 1,
        // what the class's riposte is reckoned by; its balls take their own level's
        .damage = harm.bones[0],
        .stamina = stamina.heavy,
    },
    .arm_heavy1 = volley,
    .arm_heavy2 = volley,
    .arm_heavy3 = Move{
        .windup = Pull.out,
        .active = 1,
        .recover = Pull.ticks - Pull.out - 1,
        .chain = .light1,
        .chain_from = Pull.out + 1,
        .cancel_from = Pull.out + 1,
    },
    .arm_heavy4 = Move{
        .windup = Catch.cut,
        .active = 1,
        .recover = Catch.ticks - Catch.cut - 1,
        .chain = .light1,
        .chain_from = Catch.cut + next_after,
        .cancel_from = Catch.cut + 1,
    },
};
pub const raised = null;

// as long as its system says; a blow hurts him and stops nothing
const volley: Move = .{ .windup = 0, .active = 6000, .recover = 1, .armor = true };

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
    armor: bool = false,
    niche: combat.Niche = .{ .quits = true },
};

fn lit(comptime cut: u16, comptime ticks: u16, comptime next: combat.Move) Move {
    const shot = cut - cut_after;
    const active = cut_after + 2;
    return .{
        .windup = shot,
        .active = active,
        .recover = ticks - shot - active,
        .stamina = if (next == .light1) stamina.third else stamina.light,
        .chain = next,
        .chain_from = cut + next_after,
        .cancel_from = shot + active,
    };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
// shortcut: borrowed sounds, until the cutlass's own are picked (pirate-sounds)
pub const sounds: Sounds = .{ .swing = .swing, .hit = .clank };
pub const hit_sprays = Spray.none;

pub const Pose = fight_form_pirate_gun.Pose;

pub fn pose(move: combat.Move, ticks: u32, dir: SheetStrip.Dir, shows: Shows) Pose {
    const body: pirate_pack.Move, const tick: u32 = switch (deeds.get(move)) {
        .light1 => first_or(.light1, Light.over, .home, ticks),
        .light2 => first_or(.light2, Light.over, .light2_end, ticks),
        .light3 => first_or(.light3, Third.over, .home, ticks),
        .holds => .{ .light_held, Held.at(ticks) },
        .lets_go => .{ if (shows.second) .light2_end else .home, ticks },
        .about => .{ .about, ticks },
        .throw => .{ .coin_throw, ticks },
        .volley => .{ shows.body, shows.tick },
        .pull => first_or(.blade_pull, Pull.out, .blade_pull_end, ticks),
        .catches => first_or(.blade_catch, Catch.over, .blade_catch_end, ticks),
        .none => .{ .idle, ticks },
    };
    return .{ .move = body, .tick = tick, .dir = dir };
}

fn first_or(
    comptime first: pirate_pack.Move,
    comptime over: u32,
    comptime then: pirate_pack.Move,
    ticks: u32,
) struct { pirate_pack.Move, u32 } {
    return if (ticks < over) .{ first, ticks } else .{ then, ticks - over };
}

const t = std.testing;

test "cutlass: shot and cut lie on the bodies' marks, at every level and side" {
    const lands = @backingInt(pirate_pack.Flag.hit);
    const all = [_]struct { combat.Move, pirate_pack.Move }{
        .{ .light1, .light1 }, .{ .light2, .light2 },   .{ .light3, .light3 },
        .{ about, .about },    .{ holds, .light_held },
    };
    for (1..levels + 1) |level| for (std.enums.values(pirate_pack.Facing)) |facing| {
        for (all) |one| {
            var want: [6]u32 = undefined;
            var wants: usize = 0;
            for (strokes(one[0])) |stroke| for ([_]?u32{ stroke.shot, stroke.cut }) |tick| {
                want[wants] = tick orelse continue;
                wants += 1;
            };
            const strip = pirate_pack.table.strip(.feather, @intCast(level), one[1], facing);
            var at: u32 = 0;
            var met: usize = 0;
            for (strip.first..strip.first + strip.count) |frame| {
                if (pirate_pack.table.flags[frame] & lands != 0) {
                    try t.expectEqual(want[met], at);
                    met += 1;
                }
                at += pirate_pack.table.ticks[frame];
            }
            try t.expectEqual(wants, met);
        }
    };
}

test "cutlass: the blade is caught as his hand closes on it, its cut lands on the bodies' mark" {
    const lands = @backingInt(pirate_pack.Flag.hit);
    for (1..levels + 1) |level| for (std.enums.values(pirate_pack.Facing)) |facing| {
        const strip = pirate_pack.table.strip(.feather, @intCast(level), .blade_catch, facing);
        var at: u32 = 0;
        for (strip.first..strip.first + strip.count) |frame| {
            const in_hand = pirate_pack.table.angle[frame] != pirate_pack.empty;
            try t.expectEqual(at >= Catch.caught, in_hand);
            try t.expectEqual(at == Catch.cut, pirate_pack.table.flags[frame] & lands != 0);
            at += pirate_pack.table.ticks[frame];
        }
    };
}

test "cutlass: a volley's time is the strips', from the seventh ball on a beat is half" {
    const known = Throw.known;
    const Case = struct {
        whirls: bool,
        wild: bool,
        gain: usize,
        foes: usize,
        first: u32,
        over: u32,
    };
    // hip: 48 + 8 a foe, 52 + 6 a ball; the whirl's arms are down two ticks before its next beat
    for ([_]Case{
        .{ .whirls = false, .wild = false, .gain = 0, .foes = 3, .first = 48, .over = 72 },
        .{ .whirls = false, .wild = true, .gain = 2, .foes = 1, .first = 52, .over = 76 },
        .{ .whirls = false, .wild = true, .gain = 2, .foes = 3, .first = 52, .over = 88 },
        .{ .whirls = true, .wild = false, .gain = 0, .foes = 3, .first = 52, .over = 74 },
        .{ .whirls = true, .wild = false, .gain = 2, .foes = 3, .first = 52, .over = 66 },
        .{ .whirls = true, .wild = true, .gain = 1, .foes = 1, .first = 52, .over = 74 },
        .{ .whirls = false, .wild = false, .gain = 0, .foes = 12, .first = 48, .over = 120 },
        .{ .whirls = false, .wild = true, .gain = 0, .foes = 12, .first = 52, .over = 142 },
        .{ .whirls = true, .wild = true, .gain = 2, .foes = 12, .first = 52, .over = 136 },
    }) |one| {
        const beats: Beats = .{ .whirls = one.whirls, .wild = one.wild };
        try t.expectEqual(one.first, known + beats.first());
        const balls = one.foes * beats.rounds(one.gain, one.foes);
        try t.expectEqual(one.over, known + beats.all(one.gain, balls));
    }
}

test "cutlass: the held light ends between two cuts only, a round is its strip" {
    var open: usize = 0;
    for (0..Held.round) |tick| {
        const now = Held.at(@intCast(tick));
        const done = between_cuts(@intCast(tick)) orelse continue;
        open += 1;
        for (held, 1..) |stroke, nth| {
            try t.expect(now < stroke.shot.? or now >= stroke.cut.? + next_after);
            try t.expectEqual(nth <= done, now >= stroke.cut.?);
        }
    }
    try t.expectEqual(Held.round - 3 * (cut_after + next_after), open);
}

test "cutlass: every pose is a strip of his, a light's is as long as it" {
    for (std.enums.values(pirate_pack.Facing)) |facing| for (1..levels + 1) |level| {
        const all = [_]struct { pirate_pack.Move, u32 }{
            .{ .light1, Light.over },      .{ .light2, Light.over },
            .{ .light3, Third.over },      .{ .home, home_ticks },
            .{ .light2_end, home_ticks },  .{ .light_held, Held.round },
            .{ .about, About.ticks },      .{ .coin_throw, Throw.known },
            .{ .blade_pull, Pull.out },    .{ .blade_pull_end, Pull.ticks - Pull.out },
            .{ .blade_catch, Catch.over }, .{ .blade_catch_end, Catch.ticks - Catch.over },
            .{ .whirl_out, Beats.smoke },  .{ .whirl_home, Beats.shuts },
        };
        for (all) |one| {
            const strip = pirate_pack.table.strip(.feather, @intCast(level), one[0], facing);
            var sum: u32 = 0;
            for (pirate_pack.table.ticks[strip.first..][0..strip.count]) |each| sum += each;
            try t.expectEqual(one[1], sum);
        }
    };
}
