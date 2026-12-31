//! On its Cable: a dead screen he slings round him, more of the cable each swing; who is in it

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const acts = @import("../wolf/acts.zig");

pub const Strips = zombie_pack.Tables.Of(.telly);
pub const Tube = zombie_pack.Tables.Of(.tube);
const levels = zombie_pack.levels;

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 1,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = whirls, .let_go = slows },
        .heavy = .{ .tap = .heavy, .hold = opens, .hold_least = opens_least, .let_go = frees },
    },
};

/// light held: round and round him at the full cable, he walks on slowly
pub const whirls: combat.Move = .arm_light1;
pub const slows: combat.Move = .arm_light2;
/// the swings after the first: back again, and there again, as long as he strikes on
pub const comes_back: combat.Move = .arm_light3;
pub const goes_again: combat.Move = .arm_light4;
/// heavy held: he sets it down and leans back on the cable, who is in there comes further out a
/// stage at a time; let go, it is out and runs through them
pub const opens: combat.Move = .arm_heavy1;
pub const frees: combat.Move = .arm_heavy2;

pub const Act = enum { winds, comes_back, goes_again, whirls, slows, slams, opens, frees };
pub const act_of = acts.Of(Act, .init(.{
    .winds = .light1,
    .comes_back = comes_back,
    .goes_again = goes_again,
    .whirls = whirls,
    .slows = slows,
    .slams = .heavy,
    .opens = opens,
    .frees = frees,
})).act;

/// how much of the cable is let out: a swing more each
pub const cable_most = 3;
/// px of it he keeps between his hand and the set at rest
pub const cable_at_rest = [levels]f32{ 17, 21, 25 };
/// px across the set, px up it
pub const wide = [levels]i32{ 15, 23, 31 };
pub const tall = [levels]i32{ 13, 25, 29 };

const wind_ticks = ticks_of(.wind1);
const swing_ticks = ticks_of(.there);
const swing_end_ticks = ticks_of(.there_end);
/// of a swing: after it the set only runs out
const swings_for = 28;

/// the ticks of a move the set swings through them in, null: it does not
pub fn swings(move: combat.Move) ?[2]u32 {
    return switch (act_of(move) orelse return null) {
        .winds => .{ wind_ticks, wind_ticks + swings_for },
        .comes_back, .goes_again => .{ 0, swings_for },
        .whirls => .{ 0, std.math.maxInt(u32) },
        .slows, .slams, .opens, .frees => null,
    };
}

pub fn swing_damage(gain: usize, cable: u2) u16 {
    return ([levels]u16{ 9, 10, 11 })[gain] + 4 * @as(u16, cable);
}
pub fn swing_poise(cable: u2) u8 {
    return @max(1, cable);
}
/// ticks till it may hit the same one again as it goes round
pub const hits_every = 28;

/// the slam: under it, and the face that jumps out of the glass
pub fn slam_damage(gain: usize) u16 {
    return ([levels]u16{ 24, 27, 30 })[gain];
}
pub fn face_damage(gain: usize) u16 {
    return ([levels]u16{ 9, 10, 11 })[gain];
}
/// one behind the other, as many as the set has levels
pub const faces_apart = 16;

/// who came out strikes, once a way
pub fn runner_damage(gain: usize, stage: u2) u16 {
    return ([levels]u16{ 20, 22, 20 })[gain] + 4 * @as(u16, stage);
}

/// the first one's hangs from his fist: it goes round behind him before it can go over
fn slam_begins(gain: usize) u16 {
    return if (gain == 0) ticks_of(.heavy_in) else 0;
}
pub fn slams_at(gain: usize) u16 {
    return slam_begins(gain) + Strips.lands(.heavy, 1, .right).?;
}

/// it goes round him by itself: 36 places a turn
pub const places = 36;
const turn_ticks = [levels]u32{ 34, 38, 42 };
/// places from one end of a swing to the other, the long way
const to_other_end = 28;

fn places_gone(ticks: u32, gain: usize) u32 {
    return switch (gain) {
        inline 0...levels - 1 => |own| ticks * places / turn_ticks[own],
        else => unreachable,
    };
}

/// the key still held by then goes on into the held one
pub const heavy_windup = 10;

/// where a swing ends, places round him, from his right on, clockwise; `back`: the one coming back
fn end_of(dir: SheetStrip.Dir, back: bool) u32 {
    return switch (dir) {
        .right => if (back) 18 else 27,
        .down => if (back) 27 else 0,
        .left => if (back) 0 else 27,
        .up => if (back) 9 else 18,
    };
}

/// the place it is at after `ticks` of going round, begun at the end of a swing
pub fn place(dir: SheetStrip.Dir, back: bool, ticks: u32, gain: usize) u8 {
    const gone = places_gone(ticks, gain) % places;
    const clockwise = (dir == .left) == back;
    const from = end_of(dir, back);
    return @intCast(if (clockwise) (from + gone) % places else (from + places - gone) % places);
}

/// it is where its turns begin
pub fn turn_begins(ticks: u32, gain: usize) bool {
    if (ticks == 0) return true;
    return places_gone(ticks, gain) / places != places_gone(ticks - 1, gain) / places;
}

/// it may only be let go where a swing ends
pub fn round_over(move: combat.Move, ticks: u32, gain: usize) bool {
    if (move != whirls or ticks == 0) return move != whirls;
    const now = places_gone(ticks, gain);
    const before = places_gone(ticks - 1, gain);
    return now / places != before / places or
        (now % places >= to_other_end and before % places < to_other_end);
}

/// let go after `ticks` it hangs out at the end of the swing coming back
pub fn ends_back(back: bool, ticks: u32, gain: usize) bool {
    const other = places_gone(ticks, gain) % places >= to_other_end;
    return back != other;
}

pub const stages = [levels]u2{ 1, 2, 3 };
/// ticks till it stands before him
pub const stands_at = ticks_of(.set_in1) + Strips.lands(.put, 1, .right).?;
const first_stage_at = ticks_of(.set_in1) + ticks_of(.put);
const stage_ticks = 52;
const pull_ticks = ticks_of(.pull12);
const opens_least = first_stage_at + 30;

/// 0: nothing is out yet
pub fn stage_of(ticks: u32, gain: usize) u2 {
    if (ticks < first_stage_at) return 0;
    const gone = (ticks - first_stage_at) / (stage_ticks + pull_ticks);
    return @intCast(@min(stages[gain], 1 + gone));
}

/// ticks since that stage began
pub fn stage_age(ticks: u32, gain: usize) u32 {
    const stage = stage_of(ticks, gain);
    if (stage == 0) return 0;
    return ticks - first_stage_at - (stage - 1) * @as(u32, stage_ticks + pull_ticks);
}

/// rounds of its clawing so far
pub fn claws_gone(ticks: u32) f64 {
    const round_ticks = 42;
    return @as(f64, @floatFromInt(ticks -| first_stage_at)) / round_ticks;
}

/// ticks they are gone at most, by level: then he takes the set up again
pub const away = [levels]u16{ 90, 94, 136 };
/// from then on he may leave it and walk: it comes after him
const walks_off_at = 40;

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
    const first = swing(wind_ticks, gain, comes_back, 1);
    const slam_ticks = slam_begins(gain) + ticks_of(.heavy) + ticks_of(.take);
    return .{
        .light1 = first,
        // never pressed: his keys name his moves
        .roll_attack = first,
        .sprint_attack = first,
        .arm_light1 = .{
            .windup = 0,
            .recover = 1,
            .cancel_from = 1,
            .damage = swing_damage(gain, cable_most),
            .niche = .{ .turns = true, .walk = fixed.sub(0.7) },
        },
        .arm_light2 = .{
            .windup = 0,
            .recover = swing_end_ticks - 1,
            .cancel_from = 1,
        },
        .arm_light3 = swing(0, gain, goes_again, 2),
        .arm_light4 = swing(0, gain, comes_back, cable_most),
        .heavy = .{
            .windup = heavy_windup,
            .recover = slam_ticks - heavy_windup - 1,
            .damage = slam_damage(gain),
            .poise = 4,
            .stamina = 9,
            .chain = .light1,
            .chain_from = slams_at(gain) + 40,
            .cancel_from = slams_at(gain) + 26,
        },
        .arm_heavy1 = .{
            .windup = 0,
            .recover = 1,
            .cancel_from = 1,
            .niche = .{ .walk = fixed.sub(0.4) },
        },
        .arm_heavy2 = .{
            .windup = 0,
            .recover = away[gain] + ticks_of(.take) - 1,
            .damage = runner_damage(gain, stages[gain]),
            .stamina = 6,
            .chain = .light1,
            .chain_from = away[gain],
            .cancel_from = walks_off_at,
        },
    };
}

// what it takes in the run goes by the cable that is out then, `cable`: at least so much
fn swing(
    comptime begins: u16,
    comptime gain: usize,
    comptime next: combat.Move,
    comptime cable: u2,
) Blow {
    return .{
        .windup = begins + swings_for,
        .recover = swing_ticks - swings_for + swing_end_ticks - 1,
        .damage = swing_damage(gain, cable),
        .poise = swing_poise(cable),
        .knock = fixed.sub(2),
        .stamina = 4,
        .chain = next,
        .chain_from = begins + swing_ticks,
        .cancel_from = begins + swings_for + 4,
    };
}

/// how the set came to where it is as he stands again
pub const Left = enum { carried, there, back, taken };

/// what a picture of him needs to know besides the tick
pub const State = struct {
    gain: u2,
    /// how much of the cable is out, 1 to 3
    cable: u2 = 1,
    /// the swing before ended behind him
    back: bool = false,
    dir: SheetStrip.Dir = .right,
    /// ticks the move let go was held
    held: u32 = 0,
    walks: u32 = 0,
};

/// a strip of his and one of the set's, both on the same tick
pub const Pose = struct { move: Strips.Move, tube: Tube.Move, tick: u32 };

pub fn pose(move: combat.Move, ticks: u32, state: State) Pose {
    const hangs = state.gain == 0;
    return switch (act_of(move) orelse return .{ .move = .stand, .tube = .stand, .tick = 0 }) {
        .winds => if (ticks < wind_ticks)
            same(if (hangs) .wind1 else .wind2, ticks)
        else
            swung(false, state.cable, ticks - wind_ticks),
        .comes_back => swung(true, state.cable, ticks),
        .goes_again => swung(false, state.cable, ticks),
        .whirls => same(.round, 2 * @as(u32, place(state.dir, state.back, ticks, state.gain))),
        .slows => hung_out(ends_back(state.back, state.held, state.gain), cable_most, ticks),
        .slams => blk: {
            const begins = slam_begins(state.gain);
            if (ticks < begins) break :blk same(.heavy_in, ticks);
            const gone = ticks - begins;
            if (gone < ticks_of(.heavy)) break :blk same(.heavy, gone);
            break :blk last_of(.take, .takeh, gone - ticks_of(.heavy));
        },
        .opens => holds(ticks, state),
        .frees => blk: {
            if (ticks < ticks_of(.letgo)) break :blk same(.letgo, ticks);
            const gone = ticks - ticks_of(.letgo);
            const stands = away[state.gain] - ticks_of(.letgo);
            if (gone < stands) break :blk same(.stand, gone % ticks_of(.stand));
            break :blk last_of(.take, .take, gone - stands);
        },
    };
}

fn holds(ticks: u32, state: State) Pose {
    const in = ticks_of(.set_in1);
    if (ticks < in) return same(if (state.gain == 0) .set_in1 else .set_in2, ticks);
    if (ticks < first_stage_at) return same(.put, ticks - in);
    if (state.walks > 0) return same(.leanwalk, state.walks % ticks_of(.leanwalk));
    const stage = stage_of(ticks, state.gain);
    const age = stage_age(ticks, state.gain);
    if (stage < stages[state.gain] and age >= stage_ticks) {
        return same(if (stage == 1) .pull12 else .pull23, age - stage_ticks);
    }
    const leans = [_]Strips.Move{ .lean1, .lean2, .lean3 };
    return same(leans[stage - 1], age % ticks_of(.lean1));
}

fn swung(back: bool, cable: u2, ticks: u32) Pose {
    if (ticks >= swing_ticks) return hung_out(back, cable, ticks - swing_ticks);
    const outs = if (back)
        [_]Tube.Move{ .back1, .back2, .back3 }
    else
        [_]Tube.Move{ .there1, .there2, .there3 };
    return .{
        .move = if (back) .back else .there,
        .tube = outs[@max(1, cable) - 1],
        .tick = ticks,
    };
}

fn hung_out(back: bool, cable: u2, ticks: u32) Pose {
    const outs = if (back)
        [_]Tube.Move{ .back_end1, .back_end2, .back_end3 }
    else
        [_]Tube.Move{ .there_end1, .there_end2, .there_end3 };
    return last_of(if (back) .back_end else .there_end, outs[@max(1, cable) - 1], ticks);
}

/// back from where a blow left it to how he carries it
pub fn homeward(left: Left, gain: usize, ticks: u32) ?Pose {
    if (ticks >= ticks_of(.home1)) return null;
    const hangs = gain == 0;
    const move: Strips.Move = if (hangs) .home1 else .home2;
    const tube: Tube.Move = switch (left) {
        .carried => return null,
        .there => if (hangs) .home1 else .home2,
        .back => if (hangs) .home1b else .home2b,
        .taken => if (hangs) .home1t else .home2t,
    };
    return .{ .move = move, .tube = tube, .tick = ticks };
}

/// the set's strip of the same name
pub fn same(move: Strips.Move, ticks: u32) Pose {
    return .{ .move = move, .tube = same_tubes.get(move).?, .tick = ticks };
}

// null: told apart by the cable (`swung`, `hung_out`)
const same_tubes = blk: {
    @setEvalBranchQuota(20_000);
    var out: std.EnumArray(Strips.Move, ?Tube.Move) = .initFill(null);
    for (std.enums.values(Strips.Move)) |move| {
        const name = @tagName(move);
        if (@hasField(Tube.Move, name)) out.set(move, @field(Tube.Move, name));
    }
    break :blk out;
};

fn last_of(move: Strips.Move, tube: Tube.Move, ticks: u32) Pose {
    return .{ .move = move, .tube = tube, .tick = @min(ticks, ticks_of(move) - 1) };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .old_screen_swing1_1, .hit = .old_screen_hit1_1 };
pub const hit_sprays = Spray.none;

/// the strips run alike at every level and to every side (test)
pub fn ticks_of(strip: Strips.Move) u16 {
    return Strips.ticks(strip, 1, .right);
}

test "telly: his strips take as long at every level and to every side, the set's with them" {
    const t = std.testing;
    const facings = std.enums.values(@import("form_pack").Facing);
    for (std.enums.values(Tube.Move)) |tube| {
        const name = @tagName(tube);
        if (tube == .turn) continue;
        const bare = std.mem.trimEnd(u8, name, "bth");
        const own = std.meta.stringToEnum(Strips.Move, name) orelse
            std.meta.stringToEnum(Strips.Move, bare) orelse
            std.meta.stringToEnum(Strips.Move, name[0 .. name.len - 1]).?;
        for (1..levels + 1) |level| for (facings) |facing| {
            // going round is one picture a place, whichever way he looked
            if (tube == .round and facing != .right) continue;
            try t.expectEqual(ticks_of(own), Strips.ticks(own, @intCast(level), facing));
            try t.expectEqual(ticks_of(own), Tube.ticks(tube, @intCast(level), facing));
        };
    }
    try t.expectEqual(2 * places, ticks_of(.round));
}

test "telly: it is let go only where a swing ends, and hangs out on that side" {
    const t = std.testing;
    for (std.enums.values(SheetStrip.Dir)) |dir| for ([_]bool{ false, true }) |back| {
        for (0..levels) |gain| {
            var stops: usize = 0;
            for (1..200) |tick| {
                const ticks: u32 = @intCast(tick);
                if (!round_over(whirls, ticks, gain)) continue;
                stops += 1;
                const end = end_of(dir, ends_back(back, ticks, gain));
                const off = (place(dir, back, ticks, gain) + places - end) % places;
                try t.expect(@min(off, places - off) <= 2);
            }
            try t.expect(stops >= 8);
        }
    };
}

test "telly: every tick of every move shows a frame, a stage a level" {
    const t = std.testing;
    for (std.enums.values(combat.Move)) |move| for (0..3) |gain| for (0..500) |tick| {
        const state: State = .{ .gain = @intCast(gain), .cable = 3, .walks = @intCast(tick / 300) };
        const now = pose(move, @intCast(tick), state);
        try t.expect(now.tick < ticks_of(now.move));
        try t.expect(Tube.strip(now.tube, @intCast(gain + 1), .right).count > 0);
    };
    try t.expectEqual(0, stage_of(first_stage_at - 1, 2));
    try t.expectEqual(1, stage_of(400, 0));
    try t.expectEqual(3, stage_of(400, 2));
}
