//! Mantis: each blow leaves a hole in the air that strikes once more; his leap ends unseen

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const alien_arms = @import("arms.zig");
const acts = @import("../wolf/acts.zig");

pub const sheet: alien_pack.Sheet = .mantis;
pub const Strips = alien_pack.Tables.Of(sheet);
const levels = alien_pack.levels;

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 1,
    .own_chains = true,
    .own_swings = true,
    // his strip says how many px a tick of the leap goes
    .roll = .{ .ticks = leap.ticks, .speed = fixed.one, .stamina = 4 },
    .keys = .{
        .light = .{ .tap = .light1, .hold = lays, .hold_from = .light1, .let_go = lets },
        .heavy = .{ .tap = .heavy, .hold = draws, .let_go = claps },
    },
};

/// the far blade up from the grass, a step back; from the second level on both, shut like shears
pub const second: combat.Move = .arm_light4;
pub const third: combat.Move = .arm_light3;
/// light held: he backs off and lays holes that stay open; let go, they shut one after another
pub const lays: combat.Move = .arm_light1;
pub const lets: combat.Move = .arm_light2;
/// heavy held: the open holes grow and pull; let go, each throws what it holds into the next
pub const draws: combat.Move = .arm_heavy1;
pub const claps: combat.Move = .arm_heavy2;
/// the light out of hiding: through all in his way, at the last level right round him
pub const strikes: combat.Move = .arm_heavy3;

pub const Act = enum { first, second, third, lays, lets, great, draws, claps, strikes };
pub const act_of = acts.Of(Act, .init(.{
    .first = .light1,
    .second = second,
    .third = third,
    .lays = lays,
    .lets = lets,
    .great = .heavy,
    .draws = draws,
    .claps = claps,
    .strikes = strikes,
})).act;

/// the leap that ends unseen
pub const leap = struct {
    /// he may act again; the rest of its strip plays out as long as he stands
    pub const ticks = 22;
    const veils_from = 8;
    /// what he leaves behind is there now, the foes have lost him
    pub const gone_at = 12;
};
/// ticks from seen to unseen
pub const veil_ticks = 18;
/// ticks into a held blow a hole is laid at, and those at which he may stop
pub const laid_at = blk: {
    const from = lands_at(.held1, 0);
    const again = ticks_of(.held1, 0) - from + lands_at(.held2, 0);
    const last = again + ticks_of(.held2, 0) - lands_at(.held2, 0) + lands_at(.held3, 0);
    break :blk [_]u16{ 0, again, last };
};
const stops_at = blk: {
    const first = ticks_of(.held1, 0) - lands_at(.held1, 0);
    const next = first + ticks_of(.held2, 0);
    break :blk [_]u16{ first, next, next + ticks_of(.held3, 0) };
};
const stops_for = 4;

/// what he carries from move to move
pub const Carried = struct {
    /// the light another press goes on from, null: it begins anew
    last: ?Act = null,
    /// holes laid by the held light
    laid: u2 = 0,
    /// the charge came out of the holes he laid
    from_laid: bool = false,
    unseen: bool = false,
    /// of `veil_ticks`: 0 all of him is seen
    veil: u8 = 0,
    /// ticks he has stood
    still: u16 = 0,
    /// ticks since he was seen again
    seen: u16 = std.math.maxInt(u16),

    pub const Doing = enum { leaps, stands, walks, runs, strikes, reels };

    /// once a tick, whatever he does
    pub fn step(self: *Carried, doing: Doing, ticks: u32) void {
        self.still = if (doing == .stands) self.still +| 1 else 0;
        self.seen +|= 1;
        if (doing != .strikes) self.last = null;
        switch (doing) {
            .leaps => if (ticks == leap.veils_from) {
                self.unseen = true;
            },
            .runs, .reels => self.shows(),
            .stands, .walks, .strikes => {},
        }
        self.veil = if (self.unseen) @min(self.veil + 1, veil_ticks) else self.veil -| 1;
    }

    pub fn shows(self: *Carried) void {
        if (!self.unseen) return;
        self.unseen = false;
        self.seen = 0;
    }
};

fn after(last: Act, gain: usize) ?combat.Move {
    return switch (last) {
        .first => second,
        .second => if (gain > 0) third else null,
        .third, .lays, .lets, .great, .draws, .claps, .strikes => null,
    };
}

pub fn pressed(move: combat.Move, carried: Carried, gain: usize) combat.Move {
    if (move != .light1) return move;
    if (carried.unseen) return strikes;
    const last = carried.last orelse return .light1;
    return after(last, gain) orelse .light1;
}

// a light's blade stands where it struck so long before it goes home
const stands_for = 8;
const goes_home = 4;
// ticks of a blade's way home after which a new move takes it up
const homed = 14;

/// he takes no press yet at tick `ticks` of `move`: the next light goes on where the last one
/// ended, all else begins with his blades folded
pub fn waits(
    move: combat.Move,
    by_light: bool,
    carried: Carried,
    ticks: u32,
    gain: usize,
) bool {
    const strip = switch (act_of(move) orelse return false) {
        .first => Strips.Move.light1,
        .second => .light2,
        .third => .light3,
        .lays, .lets, .great, .draws, .claps, .strikes => return false,
    };
    const goes_on = by_light and if (carried.last) |last| after(last, gain) != null else false;
    return !goes_on and ticks < ticks_of(strip, gain) + stands_for + homed;
}

/// what tick `ticks` of a move does to it
pub fn moves_on(move: combat.Move, carried: Carried, ticks: u32, gain: usize) Carried {
    var out = carried;
    const act = act_of(move) orelse return out;
    switch (act) {
        .first, .second, .third => {
            const gone = ticks_of(strip_of(act).?, gain) + stands_for + goes_home;
            out.last = if (ticks < gone) act else null;
            if (ticks == 0) out.shows();
        },
        .lays => {
            if (ticks == 0) out.shows();
            for (laid_at, 1..) |at, count| if (ticks >= at) {
                out.laid = @intCast(count);
            };
        },
        .lets => {},
        .great => {
            out.from_laid = false;
            if (ticks == great_at(gain) - reveals_before) out.shows();
        },
        .draws, .claps => out.shows(),
        .strikes => if (ticks == struck_at) out.shows(),
    }
    return out;
}
const reveals_before = 4;
/// the tick of the blow out of hiding at which he is seen again
pub const struck_at = 24;

/// a held move ends at the end of a blow of it
pub fn round_over(move: combat.Move, ticks: u32) bool {
    if (move != lays) return true;
    if (ticks >= stops_at[stops_at.len - 1]) return true;
    for (stops_at) |at| if (ticks >= at and ticks < at + stops_for) return true;
    return false;
}

/// a strip of his sheet and the tick in it
pub const Pose = struct { move: Strips.Move, tick: u32 };

pub fn pose(move: combat.Move, ticks: u32, gain: usize, carried: Carried) Pose {
    const act = act_of(move) orelse return looped(.idle, ticks, gain);
    return switch (act) {
        .first, .second, .third => light: {
            const strip = strip_of(act).?;
            const whole = ticks_of(strip, gain);
            const stood = @min(ticks -| (whole - 1), stands_for);
            break :light ended(strip, home_of(act), ticks - stood, gain);
        },
        .lays => laying(ticks, gain),
        .lets => last_of(switch (carried.laid) {
            0, 1 => .held1_end,
            2 => .held2_end,
            3 => .held_end,
        }, ticks, gain),
        .great, .claps, .strikes => ended(strip_of(act).?, home_of(act), ticks, gain),
        .draws => charging: {
            const in: Strips.Move = if (carried.from_laid) .charge_on else .charge_in;
            const own = ticks_of(in, gain);
            if (ticks < own) break :charging .{ .move = in, .tick = ticks };
            const stage = stage_of(ticks, gain);
            const begun = own + stage_ticks * @as(u32, @max(stage, 1) - 1);
            const strips = [levels]Strips.Move{ .charge1, .charge2, .charge3 };
            break :charging looped(strips[@max(stage, 1) - 1], ticks - begun, gain);
        },
    };
}

// it begins as the first blow lands: the light pressed before it has wound up
fn laying(ticks: u32, gain: usize) Pose {
    if (ticks < stops_at[0]) return .{ .move = .held1, .tick = ticks + lands_at(.held1, gain) };
    if (ticks < stops_at[1]) return .{ .move = .held2, .tick = ticks - stops_at[0] };
    if (ticks < stops_at[2]) return .{ .move = .held3, .tick = ticks - stops_at[1] };
    return looped(.held, ticks - stops_at[2], gain);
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

fn strip_of(act: Act) ?Strips.Move {
    return switch (act) {
        .first => .light1,
        .second => .light2,
        .third => .light3,
        .great => .heavy,
        .claps => .clap,
        .strikes => .strike,
        .lays, .lets, .draws => null,
    };
}

fn home_of(act: Act) Strips.Move {
    return switch (act) {
        .first => .light1_end,
        .second => .light2_end,
        .third => .light3_end,
        .great => .heavy_end,
        .claps => .clap_end,
        .strikes => .strike_end,
        .lays, .lets, .draws => .idle,
    };
}

const stage_ticks = 24;

/// the stage of the held heavy at tick `ticks`, 0 as he draws his blades back
pub fn stage_of(ticks: u32, gain: usize) u2 {
    const own = ticks_of(.charge_in, 0);
    if (ticks < own) return 0;
    return @intCast(@min(gain + 1, 1 + (ticks - own) / stage_ticks));
}

/// px from his feet the near blade strikes at
pub const reach = [levels]i32{ 27, 33, 42 };
const out_ticks = 4;

/// what his blades themselves reach at that tick
pub fn blow_at(move: combat.Move, ticks: u32, gain: usize) ?alien_arms.Blow {
    const act = act_of(move) orelse return null;
    const further: i32 = switch (act) {
        .first => 0,
        // struck on his way back
        .second => 12,
        .third => 10,
        .great => 2,
        .claps => 6,
        .lays, .lets, .draws, .strikes => return null,
    };
    const at = lands_at(strip_of(act).?, gain);
    if (ticks < at or ticks >= at + out_ticks) return null;
    return .{ .ahead = reach[gain] + further, .back = 2 };
}

/// the tick a light or the clap lands
pub fn lands(act: Act, gain: usize) u16 {
    return lands_at(strip_of(act).?, gain);
}
pub fn great_at(gain: usize) u16 {
    return lands_at(.heavy, gain);
}

/// what a hole takes as it shuts, by the weapon's level
pub const harm = struct {
    pub const hole = [levels]u16{ 13, 14, 15 };
    /// the second one, torn crosswise out of its seam
    pub const crosswise = 6;
    /// the blade that lays a hole which stays open
    pub const laid = 3;
    pub const great = [levels]u16{ 24, 28, 32 };
    /// one that throws what it holds into the next
    pub const thrown = 8;
    /// the last of them, more a stage
    pub const last = [levels]u16{ 18, 21, 24 };
    pub const last_more = 6;
    /// who searches for him in it gets it harder
    pub const searched = 8;
    /// the blow out of hiding
    pub const cut = [levels]u16{ 34, 40, 46 };
    /// what his leap tore shuts on all the cut throws into it
    pub const rift = 16;
};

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
    // his strips say how far he goes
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
    arm_heavy3: Swing,
};

// ticks into the heavy at which the key still held makes it the charge: that strip goes on there
const heavy_held_at = 12;

fn table(comptime gain: usize) Moves {
    const more = 2 * gain;
    const first = light(.first, 8 + more, gain);
    const held: Swing = .{
        .windup = 0,
        .active = 1,
        .recover = 1,
        .cast = .own,
        .cancel_from = 1,
        .niche = .{ .turns = true, .drain = 2 },
    };
    const great = ticks_of(.heavy, gain);
    const clap = ticks_of(.clap, gain);
    const strike = ticks_of(.strike, gain);
    return .{
        .light1 = first,
        // never pressed: his keys name his moves
        .roll_attack = first,
        .sprint_attack = first,
        .arm_light1 = held,
        .arm_light2 = .{
            .windup = 0,
            .active = 1,
            .recover = ticks_of(.held_end, gain) - 1,
            .cast = .own,
            .chain = .light1,
            .chain_from = homed,
            .cancel_from = 1,
        },
        .arm_light3 = light(.third, 10 + more, @max(gain, 1)),
        .arm_light4 = light(.second, 8 + more, gain),
        .heavy = .{
            .windup = heavy_held_at,
            .active = great_at(gain) - heavy_held_at + out_ticks,
            .recover = great + ticks_of(.heavy_end, gain) - great_at(gain) - out_ticks,
            .damage = 8 + more,
            .poise = 2,
            .stamina = 8,
            .chain = .light1,
            .chain_from = great + homed,
            .cancel_from = great_at(gain) + 14,
        },
        .arm_heavy1 = held,
        .arm_heavy2 = .{
            .windup = lands_at(.clap, gain),
            .recover = clap + ticks_of(.clap_end, gain) - lands_at(.clap, gain) - out_ticks,
            .damage = 8 + more,
            .poise = 2,
            .stamina = 4,
            .chain = .light1,
            .chain_from = clap + homed,
            .cancel_from = clap - 4,
        },
        .arm_heavy3 = .{
            .windup = struck_at,
            .recover = strike + ticks_of(.strike_end, gain) - struck_at - out_ticks,
            .cast = .own,
            .damage = harm.cut[gain],
            .poise = 5,
            .stamina = 8,
            .chain = .light1,
            .chain_from = strike + homed,
            .cancel_from = struck_at + 12,
        },
    };
}

fn light(act: Act, damage: u16, gain: usize) Swing {
    const at = lands(act, gain);
    const whole = ticks_of(strip_of(act).?, gain);
    return .{
        .windup = at,
        .recover = whole + stands_for + ticks_of(home_of(act), gain) - at - out_ticks,
        .damage = damage,
        .poise = 1,
        .stamina = 4,
        // little: who follows him walks into the hole
        .knock = fixed.sub(0.8),
        .chain = .light1,
        .chain_from = whole,
        .cancel_from = at + out_ticks + 2,
    };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
// shortcut: stand-ins, until his own are picked (alien-mantis-game)
pub const sounds: Sounds = .{ .swing = .swing, .hit = .thud };
pub const hit_sprays = Spray.none;

/// the strips run alike to every side (test)
pub fn ticks_of(strip: Strips.Move, gain: usize) u16 {
    return Strips.ticks(strip, @intCast(gain + 1), .right);
}
fn lands_at(strip: Strips.Move, gain: usize) u16 {
    return Strips.lands(strip, @intCast(gain + 1), .right).?;
}

test "mantis: the lights go on from each other as long as the blade is out, then begin anew" {
    const t = std.testing;
    for (0..levels) |gain| {
        var carried: Carried = .{};
        const row = [_]combat.Move{ .light1, second, if (gain > 0) third else .light1, .light1 };
        for (row[0..if (gain > 0) row.len else 3]) |wanted| {
            const move = pressed(.light1, carried, gain);
            try t.expectEqual(wanted, move);
            const whole = ticks_of(strip_of(act_of(move).?).?, gain);
            for (0..whole + 1) |tick| carried = moves_on(move, carried, @intCast(tick), gain);
            try t.expect(waits(move, false, carried, whole, gain));
        }
        carried = moves_on(.light1, .{}, 0, gain);
        const late = ticks_of(.light1, gain) + stands_for + goes_home;
        carried = moves_on(.light1, carried, late, gain);
        try t.expectEqual(.light1, pressed(.light1, carried, gain));
        try t.expect(waits(.light1, true, carried, late, gain));
        try t.expect(!waits(.light1, true, carried, late + homed, gain));
    }
}

test "mantis: the leap hides him, walking keeps him hidden, a run or a blow shows him" {
    const t = std.testing;
    var hidden: Carried = .{};
    for (1..leap.ticks) |tick| hidden.step(.leaps, @intCast(tick));
    for (0..200) |tick| hidden.step(.walks, @intCast(tick));
    try t.expect(hidden.unseen and hidden.veil == veil_ticks);
    try t.expectEqual(strikes, pressed(.light1, hidden, 0));
    for ([_]Carried.Doing{ .runs, .reels }) |doing| {
        var seen = hidden;
        seen.step(doing, 1);
        try t.expect(!seen.unseen);
        for (0..veil_ticks) |_| seen.step(.stands, 1);
        try t.expectEqual(0, seen.veil);
    }
    const struck = moves_on(strikes, hidden, struck_at, 0);
    try t.expect(!struck.unseen);
    try t.expect(moves_on(strikes, hidden, struck_at - 1, 0).unseen);
}

test "mantis: his strips take as long to every side and land on the same tick" {
    const t = std.testing;
    const facings = std.enums.values(@import("form_pack").Facing);
    for (std.enums.values(Strips.Move)) |move| for (1..levels + 1) |worn| {
        const level: u2 = @intCast(worn);
        // drawn to the side alone: the others lie folded already
        if (move == .seen or move == .seen_run) continue;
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

test "mantis: every tick of every move of his shows a frame of his sheet" {
    const t = std.testing;
    for (std.enums.values(combat.Move)) |move| for (0..levels) |gain| {
        if (move == third and gain == 0) continue;
        for (0..400) |tick| for (0..4) |laid| {
            const carried: Carried = .{ .laid = @intCast(laid), .from_laid = laid == 3 };
            const now = pose(move, @intCast(tick), gain, carried);
            try t.expect(now.tick < ticks_of(now.move, gain));
        };
    };
}

test "mantis: a held light stops only between two blows" {
    const t = std.testing;
    try t.expect(!round_over(lays, 0) and !round_over(lays, stops_at[0] + stops_for));
    for (stops_at) |at| try t.expect(round_over(lays, at));
    for (laid_at) |at| try t.expect(!round_over(lays, at));
    try t.expect(round_over(lays, 500) and round_over(draws, 1));
}
