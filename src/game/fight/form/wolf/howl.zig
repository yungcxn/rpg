//! the werewolf's howl: each blow that lands is a breath in his chest, the howl lets them out

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const WolfStand = @import("Stand.zig");
const acts = @import("acts.zig");

pub const sheet: wolf_pack.Sheet = .howl;
const Strips = wolf_pack.Of(sheet);

pub const class: combat.Class = .{
    .kind = .form,
    // the third is by his breaths, not by the chain: at the first level it is no bigger
    .lights = 2,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = growls, .let_go = hushes },
        .heavy = .{ .tap = barks, .hold = fills, .let_go = howls },
    },
};

/// light held: he growls, who is before him gives ground
pub const growls: combat.Move = .arm_light1;
const hushes: combat.Move = .arm_light2;
/// heavy: he rears up and lets go of all he has, with nothing in him a hoarse bark
const barks: combat.Move = .heavy;
const blasts: combat.Move = .heavy2;
/// heavy held: a breath after the other, let go: one long howl out of all of them
pub const fills: combat.Move = .arm_heavy1;
const howls: combat.Move = .arm_heavy2;

pub const Act = enum {
    first,
    second,
    third,
    full,
    over,
    growls,
    hushes,
    barks,
    blasts,
    fills,
    howl1,
    howl2,
    howl3,
};
pub const act_of = acts.Of(Act, .init(.{
    // the light at no breath, at one, at two
    .first = .light1,
    .second = .light2,
    .third = .light3,
    // full he snaps and rakes in turn, at the third level he leaps on his own howl
    .full = .stage1,
    .over = .stage2,
    .growls = growls,
    .hushes = hushes,
    .barks = barks,
    .blasts = blasts,
    .fills = fills,
    .howl1 = howls,
    .howl2 = .arm_heavy3,
    .howl3 = .arm_heavy4,
})).act;

/// the breaths his chest holds by level
pub const most = [wolf_pack.levels]u2{ 2, 3, 3 };

pub fn pressed(move: combat.Move, how: WolfStand) combat.Move {
    if (move == .light1) return switch (how.count) {
        0 => .light1,
        1 => .light2,
        2 => if (how.turn == 1) .stage2 else .light3,
        3 => if (how.turn == 1) .stage2 else .stage1,
    };
    if (move == barks and how.count > 0) return blasts;
    if (move == howls) return ([_]combat.Move{ howls, howls, .arm_heavy3, .arm_heavy4 })[how.count];
    return move;
}

/// a snap with his chest full: the rake is next
pub fn next_turn(move: combat.Move, gain: usize) u2 {
    const light = light_of(move, gain) orelse return 0;
    return @intFromBool(light.strip == .snap2 or light.strip == .snap3);
}

pub fn holds(_: combat.Move, _: WolfStand) bool {
    return true;
}

/// a light: its strip, then the one that ends it when it met somebody and when it did not
const Light = struct { strip: Strips.Move, in: Strips.Move, miss: Strips.Move };

fn light_of(move: combat.Move, gain: usize) ?Light {
    return switch (act_of(move) orelse return null) {
        .first => .{ .strip = .snap0, .in = .snap_in0, .miss = .snap_miss0 },
        .second => .{ .strip = .rake1, .in = .rake_in1, .miss = .rake_miss1 },
        .third => if (gain == 0)
            .{ .strip = .snap2, .in = .snap_miss2, .miss = .snap_miss2 }
        else
            .{ .strip = .toss2, .in = .toss_in2, .miss = .toss_miss2 },
        .full => switch (gain) {
            0 => .{ .strip = .snap2, .in = .snap_miss2, .miss = .snap_miss2 },
            1 => .{ .strip = .snap3, .in = .snap_miss3, .miss = .snap_miss3 },
            else => null,
        },
        .over => switch (gain) {
            0 => .{ .strip = .rake2, .in = .rake_miss2, .miss = .rake_miss2 },
            1 => .{ .strip = .rake3, .in = .rake_miss3, .miss = .rake_miss3 },
            else => null,
        },
        .growls, .hushes, .barks, .blasts, .fills, .howl1, .howl2, .howl3 => null,
    };
}

pub fn rides(move: combat.Move, gain: usize) bool {
    return gain == 2 and act_of(move) == .full;
}

/// the breaths a long howl begins with, null: the move is none
pub fn howled(move: combat.Move) ?u2 {
    return switch (act_of(move) orelse return null) {
        .howl1 => 1,
        .howl2 => 2,
        .howl3 => 3,
        .first, .second, .third, .full, .over, .growls => null,
        .hushes, .barks, .blasts, .fills => null,
    };
}

/// a bite's breath is drawn in so many ticks after it lands
const drawn_after = 8;
/// ticks of a breath drawn with the key held, and of one let out in the long howl
const fill_ticks = 14;
const howl_ticks = 28;

/// the breaths from tick `ticks` of a move on, null: as before it
pub fn stands(move: combat.Move, how: WolfStand, landed: bool, ticks: u32, gain: usize) ?u2 {
    if (light_of(move, gain)) |light| {
        const drawn = landed and ticks == lands_at(light.strip, gain) + drawn_after;
        return if (drawn) @min(how.count +| 1, most[gain]) else null;
    }
    if (rides(move, gain)) return if (ticks == lands_at(.ride, gain)) 0 else null;
    if (move == fills) {
        const part = part_of(ticks, fill_ticks);
        const breath = how.from + part.nth + 1;
        return if (part.tick == 1 and breath <= most[gain]) @intCast(breath) else null;
    }
    if (move == blasts) return if (ticks == blown_at(gain)) 0 else null;
    const breaths = howled(move) orelse return null;
    const on = ticks_of(.howl_on1, gain);
    if (ticks <= on or part_of(ticks - on, howl_ticks).tick != 0) return null;
    return @intCast(breaths -| part_of(ticks - on, howl_ticks).nth);
}

/// a breath begun is drawn to its end, full he stands as long as the key is held
pub fn round_over(ticks: u32, how: WolfStand, gain: usize) bool {
    const part = part_of(ticks, fill_ticks);
    return how.from + part.nth >= most[gain] or part.tick == 0;
}

/// the breath he draws at tick `ticks` of the hold begins there, null: none does
pub fn draws_at(how: WolfStand, ticks: u32, gain: usize) ?u2 {
    const part = part_of(ticks, fill_ticks);
    const breath = how.from + part.nth + 1;
    return if (part.tick == 0 and breath <= most[gain]) @intCast(breath) else null;
}

/// which stretch of `long` ticks a held move is in, and its tick there
const Part = struct { nth: u32, tick: u32 };
fn part_of(ticks: u32, long: u32) Part {
    var out: Part = .{ .nth = 0, .tick = ticks };
    // a hold goes on for a few dozen at most: cheaper than a divide
    while (out.tick >= long) : (out.nth += 1) out.tick -= long;
    return out;
}

/// the tick a heavy sets off
fn blown_at(gain: usize) u16 {
    return ticks_of(.rear0, gain) + lands_at(.blast1, gain);
}

/// the ticks the long howl of `breaths` is out: `[0]` to before `[1]`
pub fn howl_span(breaths: u2, gain: usize) [2]u32 {
    const on: u32 = ticks_of(.howl_on1, gain);
    return .{ on, on + howl_ticks * @as(u32, breaths) };
}

/// which of its breaths a long howl begins on tick `ticks`, from 1, null: none
pub fn begins(breaths: u2, ticks: u32, gain: usize) ?u2 {
    const span = howl_span(breaths, gain);
    if (ticks < span[0] or ticks >= span[1]) return null;
    const part = part_of(ticks - span[0], howl_ticks);
    return if (part.tick == 0) @intCast(part.nth + 1) else null;
}

/// how far off the way he looks it may lean, in steps, and the ticks a step takes
const most_lean = 2;
const lean_every = 6;
pub const lean_degrees = 10;

/// the long howl follows the stick, from the second level on
pub fn leans(
    move: combat.Move,
    how: WolfStand,
    dir: SheetStrip.Dir,
    stick: @Vector(2, i32),
    ticks: u32,
    gain: usize,
) i3 {
    if (gain == 0 or ticks == 0) return 0;
    const span = howl_span(howled(move) orelse return how.lean, gain);
    if (ticks < span[0] or ticks >= span[1] or ticks % lean_every != 0) return how.lean;
    const way: @Vector(2, i32) = dir.way();
    // to his own right; his left side is his right one mirrored
    const across = way[0] * stick[1] - way[1] * stick[0];
    const wanted = std.math.sign(if (dir == .left) -across else across);
    if (wanted != 0) return @intCast(std.math.clamp(how.lean + wanted, -most_lean, most_lean));
    const ahead = @reduce(.Add, way * stick) > 0;
    return if (ahead) how.lean - std.math.sign(how.lean) else how.lean;
}

/// a strip of his sheet and the tick in it
pub const Pose = struct { move: Strips.Move, tick: u32 };

const rears = [_]Strips.Move{ .rear0, .rear1, .rear2, .rear3 };
const blast_strips = [_]Strips.Move{ .blast0, .blast1, .blast2, .blast3 };
const blast_ends = [_]Strips.Move{ .blast_end0, .blast_end1, .blast_end2, .blast_end3 };
const growl_ins = [_]Strips.Move{ .growl_in0, .growl_in1, .growl_in2, .growl_in3 };
const growl_rounds = [_]Strips.Move{ .growl0, .growl1, .growl2, .growl3 };
const growl_ends = [_]Strips.Move{ .growl_end0, .growl_end1, .growl_end2, .growl_end3 };
const breaths_in = [_]Strips.Move{ .breath1, .breath2, .breath3 };
const howls_on = [_]Strips.Move{ .howl_on1, .howl_on2, .howl_on3 };
const howl_strips = [_][5]Strips.Move{
    .{ .howl1_farleft, .howl1_left, .howl1, .howl1_right, .howl1_farright },
    .{ .howl2_farleft, .howl2_left, .howl2, .howl2_right, .howl2_farright },
    .{ .howl3_farleft, .howl3_left, .howl3, .howl3_right, .howl3_farright },
};
const howl_ends = [5]Strips.Move{
    .howl_end_farleft, .howl_end_left, .howl_end, .howl_end_right, .howl_end_farright,
};
const last_barks = [5]Strips.Move{
    .bark_farleft, .bark_left, .bark, .bark_right, .bark_farright,
};

pub fn pose(move: combat.Move, how: WolfStand, landed: bool, ticks: u32, gain: usize) Pose {
    if (light_of(move, gain)) |light| {
        return after(light.strip, if (landed) light.in else light.miss, ticks, gain);
    }
    if (rides(move, gain)) return after(.ride, .ride_end, ticks, gain);
    // the first tick shows before the stand is written down
    const from: usize = if (ticks == 0) how.count else how.from;
    if (howled(move)) |breaths| return howl_pose(breaths, how, ticks, gain);
    if (move == growls) {
        const in = ticks_of(growl_ins[from], gain);
        if (ticks < in) return .{ .move = growl_ins[from], .tick = ticks };
        const round = part_of(ticks - in, ticks_of(growl_rounds[from], gain));
        return .{ .move = growl_rounds[from], .tick = round.tick };
    }
    if (move == hushes) return .{ .move = growl_ends[how.count], .tick = ticks };
    if (move == fills) {
        const part = part_of(ticks, fill_ticks);
        const breath = from + part.nth;
        if (breath < most[gain]) return .{ .move = breaths_in[breath], .tick = part.tick };
        return .{ .move = breaths_in[most[gain] - 1], .tick = fill_ticks - 1 };
    }
    const rear = ticks_of(rears[from], gain);
    if (ticks < rear) return .{ .move = rears[from], .tick = ticks };
    return after(blast_strips[from], blast_ends[from], ticks - rear, gain);
}

fn howl_pose(breaths: u2, how: WolfStand, ticks: u32, gain: usize) Pose {
    const span = howl_span(breaths, gain);
    if (ticks < span[0]) return .{ .move = howls_on[breaths - 1], .tick = ticks };
    const lean: usize = @intCast(@as(i32, how.lean) + most_lean);
    if (ticks < span[1]) {
        const part = part_of(ticks - span[0], howl_ticks);
        return .{ .move = howl_strips[breaths - 1 - part.nth][lean], .tick = part.tick };
    }
    if (gain == 2) return after(last_barks[lean], .bark_end, ticks - span[1], gain);
    return .{ .move = howl_ends[lean], .tick = ticks - span[1] };
}

// a strip, then the one that ends it
fn after(first: Strips.Move, end: Strips.Move, ticks: u32, gain: usize) Pose {
    const whole = ticks_of(first, gain);
    if (ticks < whole) return .{ .move = first, .tick = ticks };
    return .{ .move = end, .tick = ticks - whole };
}

/// what he shows out of a move: his chest as full as it is
pub fn stance(gait: wolf_pack.Gait, how: WolfStand) Strips.Move {
    return switch (gait) {
        inline else => |tag| ([_]Strips.Move{
            @field(Strips.Move, @tagName(tag) ++ "0"), @field(Strips.Move, @tagName(tag) ++ "1"),
            @field(Strips.Move, @tagName(tag) ++ "2"), @field(Strips.Move, @tagName(tag) ++ "3"),
        })[how.count],
    };
}

/// px before his feet a bite reaches, and to each side of the way he looks
pub const Blow = struct { at: u16, reach: i32 = 30, side: i32 = 14 };
/// ticks a blow may meet from the one it lands on
const out_ticks = 4;

/// the bite whose ticks these are, null: none is out
pub fn blow_at(move: combat.Move, ticks: u32, gain: usize) ?Blow {
    const light = light_of(move, gain) orelse return null;
    const at = lands_at(light.strip, gain);
    if (ticks < at or ticks >= at + out_ticks) return null;
    // the toss goes up through them with the whole neck
    return if (tosses(move, gain)) .{ .at = at, .side = 17 } else .{ .at = at };
}

pub fn tosses(move: combat.Move, gain: usize) bool {
    return gain > 0 and act_of(move) == .third;
}

/// what runs over the land out of him
pub const Kind = enum { growl, bark, blast, ribs, howl, ride };
/// a lane from his feet on that opens: px long, degrees wide, px to each side where it starts,
/// px a tick its front runs, px ahead of his feet it starts
pub const Lane = struct { far: f32, wide: f32, foot: f32, pace: f32, ahead: f32 };

pub fn lane_of(kind: Kind, breaths: u2, gain: usize) Lane {
    const more: f32 = @floatFromInt(breaths);
    const level: f32 = @floatFromInt(gain + 1);
    return switch (kind) {
        .growl => .{ .far = 38 + 8 * level, .wide = 50, .foot = 7, .pace = 2.5, .ahead = 9 },
        .bark, .blast => .{
            .far = 36 + 25 * more,
            .wide = 38 + 7 * more,
            .foot = 5,
            .pace = 3.75,
            .ahead = 7,
        },
        .ribs => .{ .far = 74, .wide = 40, .foot = 5, .pace = 3.5, .ahead = 9 },
        .howl => .{
            .far = 88 + 8 * level,
            .wide = 36 + 4 * level,
            .foot = 6,
            .pace = 4.25,
            .ahead = 7,
        },
        .ride => .{ .far = 92, .wide = 14, .foot = 9, .pace = 4.5, .ahead = 6 },
    };
}

/// the long howl and the growl tear the land anew after so many ticks
pub const again = 12;

/// a lane that sets off at tick `ticks` of a move, and the breaths in it
pub const Off = struct { kind: Kind, breaths: u2 = 0 };
pub fn off_at(move: combat.Move, how: WolfStand, ticks: u32, gain: usize) ?Off {
    if (rides(move, gain)) {
        return if (ticks == lands_at(.ride, gain)) .{ .kind = .ride, .breaths = 2 } else null;
    }
    if (move == growls) {
        const in = ticks_of(.growl_in0, gain);
        const waves = ticks >= in and part_of(ticks - in, again).tick == 0;
        return if (waves) .{ .kind = .growl } else null;
    }
    if (move == barks) return if (ticks == blown_at(gain)) .{ .kind = .bark } else null;
    if (move == blasts) {
        return if (ticks == blown_at(gain)) .{ .kind = .blast, .breaths = how.from } else null;
    }
    const breaths = howled(move) orelse return null;
    const span = howl_span(breaths, gain);
    if (ticks < span[0]) return null;
    if (ticks < span[1]) {
        return if (part_of(ticks - span[0], again).tick == 0) .{ .kind = .howl } else null;
    }
    const last = gain == 2 and ticks - span[1] == lands_at(.bark, gain);
    return if (last) .{ .kind = .blast, .breaths = 3 } else null;
}

/// px before him the growl reaches and to each side, subpixels a tick who stands there loses
pub fn growl_reach(gain: usize) i32 {
    return @intCast(49 + 9 * gain);
}
pub const growl_side = 15;
pub const growl_push = [3]i32{ fixed.sub(0.35), fixed.sub(0.45), fixed.sub(0.55) };
/// of it a big one feels
pub const growl_big = 0.45;

/// the long howl: degrees off its line it still takes, px up to which it shoves whole, and
/// subpixels a tick a small foe and a big one lose
pub const howl_half = 34;
pub fn howl_shoves(gain: usize) f32 {
    return @floatFromInt(72 + 6 * gain);
}
pub const howl_push = fixed.sub(0.85);
pub const howl_push_big = fixed.sub(0.35);

/// hp what runs over the land takes, its poise
pub fn harm_of(off: Off, gain: usize) u16 {
    const more: u16 = off.breaths;
    const level: u16 = @intCast(gain);
    return switch (off.kind) {
        .growl, .howl => 0,
        .bark => 2,
        .blast => if (more == 0) 2 else 6 + 8 * more + 2 * level,
        .ribs => 16,
        .ride => 24,
    };
}

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

fn table(comptime gain: usize) Moves {
    const more = 2 * gain;
    const full = if (gain == 2) leaps else swung(.stage1, 12 + more, 1, gain);
    return .{
        .light1 = swung(.light1, 10 + more, 1, gain),
        .light2 = swung(.light2, 11 + more, 1, gain),
        .light3 = swung(.light3, 13 + more, 2, gain),
        .stage1 = full,
        // the third level never comes to it: he rides
        .stage2 = if (gain == 2) leaps else swung(.stage2, 13 + more, 1, gain),
        .arm_light1 = .{
            .windup = 0,
            .active = 1,
            .recover = 1,
            .cancel_from = 1,
            .cast = .none,
            .niche = .{ .drain = 9 },
        },
        .arm_light2 = .{
            .windup = 1,
            .active = 1,
            .recover = ticks_of(.growl_end0, gain) - 2,
            .chain = .light1,
            .chain_from = 4,
            .cancel_from = 2,
        },
        .heavy = let_out(0, gain),
        .heavy2 = let_out(1, gain),
        .arm_heavy1 = .{
            .windup = 0,
            .active = 1,
            .recover = 1,
            .cancel_from = 1,
            .cast = .none,
            .niche = .{ .turns = true },
        },
        .arm_heavy2 = long_howl(1, gain),
        .arm_heavy3 = long_howl(2, gain),
        .arm_heavy4 = long_howl(@min(3, most[gain]), gain),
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
    invulnerable: bool = false,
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
    stage1: Swing,
    stage2: Swing,
    arm_light1: Swing,
    arm_light2: Swing,
    heavy: Swing,
    heavy2: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
    arm_heavy3: Swing,
    arm_heavy4: Swing,
};

/// the next press goes on so many ticks after a bite lands: its breath is in by then
const next_after = 12;

fn swung(move: combat.Move, damage: u16, poise: u8, gain: usize) Swing {
    const light = light_of(move, gain).?;
    const at = lands_at(light.strip, gain);
    return .{
        .windup = at,
        .active = out_ticks,
        .recover = ticks_of(light.strip, gain) + ticks_of(light.miss, gain) - at - out_ticks,
        .cast = .none,
        .damage = damage,
        .poise = poise,
        .stamina = 4,
        .chain = .light1,
        .chain_from = at + next_after,
        .cancel_from = at + out_ticks + 2,
    };
}

const leaps: Swing = blk: {
    const whole = ticks_of(.ride, 2) + ticks_of(.ride_end, 2);
    break :blk .{
        .windup = lands_at(.ride, 2),
        .active = 2,
        .recover = whole - lands_at(.ride, 2) - 2,
        .stamina = 9,
        .invulnerable = true,
        .chain = .light1,
        .chain_from = ticks_of(.ride, 2) + 8,
        .cancel_from = ticks_of(.ride, 2) + 4,
    };
};

fn let_out(breaths: usize, gain: usize) Swing {
    const rear = ticks_of(.rear0, gain);
    const off = blown_at(gain);
    const whole = rear + ticks_of(blast_strips[breaths], gain) +
        ticks_of(blast_ends[breaths], gain);
    return .{
        .windup = rear,
        .active = off + out_ticks - rear,
        .recover = whole - off - out_ticks,
        // done by the lane, not by a blade
        .damage = harm_of(.{ .kind = .blast, .breaths = @intCast(breaths) }, gain),
        .stamina = 8,
        .chain = .light1,
        .chain_from = whole - 12,
        .cancel_from = off + 10,
    };
}

const breaks_off = 12;

fn long_howl(breaths: u2, gain: usize) Swing {
    const span = howl_span(breaths, gain);
    const end = if (gain == 2)
        ticks_of(.bark, gain) + ticks_of(.bark_end, gain)
    else
        ticks_of(.howl_end, gain);
    return .{
        .windup = @intCast(span[0]),
        // from here on a dash breaks it off: what is not let out yet he keeps
        .active = breaks_off,
        .recover = @intCast(span[1] - span[0] + end - breaks_off),
        .stamina = 6,
        .chain = .light1,
        .chain_from = @intCast(span[1] + end - 6),
        .cancel_from = @intCast(span[0] + breaks_off),
    };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .wolf_scrape, .hit = .wolf_scrape, .clink = .wolf_scrape };
pub const hit_sprays = Spray.none;

/// the strips run alike to every side
fn ticks_of(strip: Strips.Move, gain: usize) u16 {
    return Strips.ticks(strip, @intCast(gain + 1), .right);
}
fn lands_at(strip: Strips.Move, gain: usize) u16 {
    return Strips.lands(strip, @intCast(gain + 1), .right).?;
}

const t = std.testing;

// one bite: how he stands after it
fn bites(before: WolfStand, landed: bool, gain: usize) WolfStand {
    var how = before;
    const move = pressed(.light1, how);
    how.turn = next_turn(move, gain);
    how.from = how.count;
    for (0..40) |tick| how.count = stands(move, how, landed, @intCast(tick), gain) orelse how.count;
    return how;
}

fn bite_of(how: WolfStand, gain: usize) ?Strips.Move {
    return if (light_of(pressed(.light1, how), gain)) |light| light.strip else null;
}

/// px he shakes to a side as he holds his breath or lets it out
pub fn trembles(move: combat.Move, how: WolfStand, tick: u32, gain: usize) f32 {
    if (tick & 2 == 0) return 0;
    const shakes = switch (act_of(move) orelse return 0) {
        .barks, .blasts => tick + 4 >= blown_at(gain) and tick < blown_at(gain) + 18,
        .fills => round_over(tick, how, gain),
        .howl1, .howl2, .howl3 => blk: {
            const span = howl_span(howled(move).?, gain);
            break :blk tick >= span[0] and tick < span[1];
        },
        .first, .second, .third, .full, .over, .growls, .hushes => false,
    };
    return if (shakes) 1 else 0;
}

test "a bite that lands is a breath, a miss none; full he snaps and rakes in turn, or rides" {
    const wants = [_][]const ?Strips.Move{
        &.{ .snap0, .rake1, .snap2, .rake2, .snap2 },
        &.{ .snap0, .rake1, .toss2, .snap3, .rake3, .snap3 },
        &.{ .snap0, .rake1, .toss2, null },
    };
    for (wants, 0..) |want, gain| {
        var how: WolfStand = .{};
        for (want) |strip| {
            try t.expectEqual(strip, bite_of(how, gain));
            if (strip == null) break;
            try t.expectEqual(how.count, bites(how, false, gain).count);
            how = bites(how, true, gain);
        }
        try t.expectEqual(most[gain], how.count);
        // a toss that met nobody is tossed again
        if (gain == 0) continue;
        const missed = bites(.{ .count = 2 }, false, gain);
        try t.expectEqual(.toss2, bite_of(missed, gain).?);
    }
    try t.expect(rides(pressed(.light1, .{ .count = 3 }), 2));
}

test "held he draws breath on breath over those he has, and stands full" {
    for (most, 0..) |full, gain| for (0..@as(usize, full) + 1) |had| {
        var how: WolfStand = .{ .count = @intCast(had), .from = @intCast(had) };
        for (0..80) |tick| {
            how.count = stands(fills, how, false, @intCast(tick), gain) orelse how.count;
            const drawn = tick / fill_ticks;
            const begun: usize = if (tick % fill_ticks > 0) drawn + 1 else drawn;
            try t.expectEqual(@min(full, had + begun), how.count);
            const free = had + drawn >= full or tick % fill_ticks == 0;
            try t.expectEqual(free, round_over(@intCast(tick), how, gain));
        }
    };
}

test "a howl lets a breath out after the other and leaves none, a blast all at once" {
    for (most, 0..) |full, gain| for (1..@as(usize, full) + 1) |had| {
        const breaths: u2 = @intCast(had);
        var how: WolfStand = .{ .count = breaths, .from = breaths };
        const move = pressed(howls, how);
        try t.expectEqual(breaths, howled(move));
        const span = howl_span(breaths, gain);
        for (0..span[1] + 1) |tick| {
            how.count = stands(move, how, false, @intCast(tick), gain) orelse how.count;
            const out = (tick -| span[0]) / howl_ticks;
            try t.expectEqual(had - out, how.count);
        }
        how = .{ .count = breaths, .from = breaths };
        try t.expectEqual(blasts, pressed(barks, how));
        try t.expectEqual(0, stands(blasts, how, false, blown_at(gain), gain));
        const off = off_at(blasts, how, blown_at(gain), gain).?;
        try t.expectEqual(Off{ .kind = .blast, .breaths = breaths }, off);
    };
    try t.expectEqual(barks, pressed(barks, .{}));
}

test "the stick leans the long howl a step at a time to the side it points, on either side" {
    const start = howl_span(3, 1)[0];
    for ([_]SheetStrip.Dir{ .right, .left, .down, .up }) |dir| {
        var how: WolfStand = .{ .count = 3, .from = 3 };
        const way: @Vector(2, i32) = dir.way();
        // clockwise of the way he looks: the right side's strips are his left one's mirrored
        const stick: @Vector(2, i32) = .{ -way[1], way[0] };
        const own: i3 = if (dir == .left) -1 else 1;
        for (start..start + 2 * lean_every) |tick| {
            how.lean = leans(.arm_heavy4, how, dir, stick, @intCast(tick), 1);
        }
        try t.expectEqual(2 * own, how.lean);
        try t.expectEqual(0, leans(.arm_heavy4, how, dir, stick, start + 1, 0));
        for (start..start + 2 * lean_every) |tick| {
            how.lean = leans(.arm_heavy4, how, dir, way, @intCast(tick), 1);
        }
        try t.expectEqual(0, how.lean);
    }
}

test "every tick of every move of his shows a picture that is there" {
    for ([_]Moves{ table(0), table(1), table(2) }, 0..) |own, gain| {
        inline for (comptime std.meta.fieldNames(Moves)) |name| {
            const move = @field(combat.Move, name);
            const spec = @field(own, name);
            const held = move == growls or move == fills;
            const until = if (held) 100 else spec.windup + spec.active + spec.recover;
            for (0..@as(usize, most[gain]) + 1) |had| for ([_]i3{ -2, 0, 2 }) |lean| {
                if (howled(move)) |breaths| if (breaths > most[gain]) continue;
                if (move == .heavy2 and had == 0) continue;
                const leaned: i3 = if (gain == 0) 0 else lean;
                const full: u2 = @intCast(had);
                const how: WolfStand = .{ .count = full, .from = full, .lean = leaned };
                for (0..until) |tick| {
                    const shown = pose(move, how, true, @intCast(tick), gain);
                    try t.expect(shown.tick < ticks_of(shown.move, gain) + 8);
                }
            };
        }
    }
}
