//! the pirate's black and gold flag: its keys, its moves by level, where each blow lands

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const pirate_pack = @import("../../../art/form/pirate/pack.zig");

pub const class: combat.Class = .{
    .kind = .form,
    .lights = combat.lights.len,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = runs, .let_go = brakes },
        .heavy = .{ .tap = .heavy, .hold = raises, .let_go = throws },
    },
};
/// light held: he runs them down with the colours up, then stands
pub const runs: combat.Move = .arm_light1;
pub const brakes: combat.Move = .arm_light2;
/// heavy held: the skull works itself out of the cloth, let go it flies
pub const raises: combat.Move = .arm_heavy1;
pub const throws: combat.Move = .arm_heavy2;

/// the run's ticks before he is off, its speed by level, the farthest it goes
pub const Run = struct {
    pub const from = 20;
    pub const speed = [3]i32{ fixed.sub(1.65), fixed.sub(1.9), fixed.sub(2.15) };
    pub const most_px = 112;
    const loop = 9;
    // its loop is as long as the third level's: the pose goes by the way made
    const pose_share = [3]f32{ 0.75, 0.9, 1 };
};
/// the held flag's ticks: up, then so many a stage
pub const Raise = struct {
    pub const up = 16;
    const stage = [3]u16{ 20, 18, 16 };
    const loop = 16;

    /// the stage open after `held` ticks at a level, from 1; 0: still on its way up
    pub fn stage_at(held: u32, gain: usize) u2 {
        var opens: u32 = up;
        var out: u2 = 0;
        for (stage[0 .. gain + 1]) |ticks| {
            if (held < opens) break;
            out += 1;
            opens += ticks;
        }
        return out;
    }

    /// let go sooner it is the tapped call
    pub const least = up + stage[0];
};
/// the tick the skull leaves the cloth, tapped and let go
pub const called_at = 16;
pub const thrown_at = 10;

/// px along his look from his feet that a blow reaches by level, and behind him
pub const Blow = struct {
    /// the blow lands on this tick and may meet for the few after it
    at: u16,
    reach: [3]i32,
    behind: [3]i32 = @splat(0),
    side: i32 = 15,

    const out = 4;

    pub fn lands(self: Blow, ticks: u32) bool {
        return ticks >= self.at and ticks < self.at + out;
    }
};
const wide = [3]i32{ 48, 54, 58 };
const blows = std.EnumMap(combat.Move, Blow).init(.{
    .light1 = .{ .at = 20, .reach = wide },
    .light2 = .{ .at = 10, .reach = wide },
    .light3 = .{ .at = 22, .reach = wide, .behind = .{ 43, 49, 53 } },
    .light4 = .{ .at = 16, .reach = .{ 53, 59, 63 } },
});
pub fn blow_of(move: combat.Move) ?Blow {
    return blows.get(move);
}
/// the run's point meets a foe from here on
pub const run_blow: Blow = .{ .at = Run.from, .reach = .{ 43, 49, 53 }, .side = 16 };
pub const run_harm = [3]u16{ 20, 26, 32 };

/// the ticks, first and past the last, the pole's head draws its smear through the air
const smear_ticks = std.EnumMap(combat.Move, [2]u32).init(.{
    .light1 = .{ 14, 20 },
    .light2 = .{ 8, 14 },
    .light3 = .{ 8, 24 },
    .light4 = .{ 12, 16 },
    .heavy = .{ 14, 20 },
    .arm_heavy2 = .{ 8, 14 },
});
pub fn smears(move: combat.Move, ticks: u32) bool {
    const from, const to = smear_ticks.get(move) orelse return false;
    return ticks >= from and ticks < to;
}

/// what the skull's teeth take
pub const bite_harm = [3]u16{ 14, 16, 20 };

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

const ends = 18;

/// a wind up, the blow, and the recover his strip ends in; the way home (`ends`) comes after
fn table(comptime gain: usize) Moves {
    const chains = [3][3]combat.Move{
        .{ .light4, .light4, .light4 },
        .{ .light2, .light4, .light4 },
        .{ .light2, .light3, .light4 },
    };
    const next = chains[gain];
    const more = 2 * gain;
    return .{
        .light1 = light(.{ 14, 10, 4 }, 6, 12 + more, next[0]),
        .light2 = light(.{ 8, 6, 10 }, 5, 11 + more, next[1]),
        .light3 = light(.{ 8, 18, 8 }, 9, 13 + more, next[2]),
        .light4 = point(16 + 2 * more),
        .arm_light1 = .{ .windup = 0, .active = 1, .recover = 1, .cancel_from = 1 },
        .arm_light2 = .{
            .windup = 0,
            .active = 5,
            .recover = 27,
            .cancel_from = 8,
            .niche = ahead(5),
        },
        .heavy = .{
            .windup = 14,
            .active = 6,
            .recover = 24,
            .damage = bite_harm[gain],
            .stamina = 8,
            .chain = .light1,
            .chain_from = 38,
            .cancel_from = 22,
        },
        .arm_heavy1 = .{ .windup = 0, .active = 1, .recover = 1, .cancel_from = 1 },
        .arm_heavy2 = .{
            .windup = 0,
            .active = thrown_at,
            .recover = 30,
            .chain = .light1,
            .chain_from = 34,
            .cancel_from = 16,
        },
    };
}

const Swing = struct {
    windup: u16,
    active: u16,
    recover: u16,
    motion: combat.Motion = .shoot,
    // the calls and the run are its system's (system/weapon/Flag.zig), the blows are blades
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
    charges: bool = false,
    niche: combat.Niche = .{},
};
const Moves = struct {
    light1: Swing,
    light2: Swing,
    light3: Swing,
    light4: Swing,
    arm_light1: Swing,
    arm_light2: Swing,
    heavy: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
};

fn light(ticks: [3]u16, px: i32, damage: u16, next: combat.Move) Swing {
    const windup, const active, const recover = ticks;
    const whole = windup + active + recover;
    return .{
        .windup = windup,
        .active = active,
        .recover = recover + ends,
        .cast = .none,
        .damage = damage,
        .poise = 1,
        .stamina = 5,
        .chain = next,
        .chain_from = whole - 1,
        .cancel_from = windup + active,
        .niche = ahead(px),
    };
}

// the whole man behind the point
fn point(damage: u16) Swing {
    var out = light(.{ 12, 8, 8 }, 11, damage, .light1);
    out.poise = 2;
    // the chain's end stands a little longer
    out.recover += 2;
    out.knock = fixed.sub(2.4);
    return out;
}

fn ahead(px: i32) combat.Niche {
    return .{ .lance = px * fixed.one, .quits = true };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .flag_light_across_1, .hit = .flag_light_across_hit_1 };
pub const hit_sprays = Spray.none;

/// the strip of his body a tick shows, and the tick in it
pub const Pose = struct { move: pirate_pack.Move, tick: u32 };

pub fn pose(move: combat.Move, gain: usize, ticks: u32) Pose {
    if (lights.get(move)) |strips| {
        if (ticks < strips.whole) return .{ .move = strips.blow, .tick = ticks };
        return .{ .move = strips.end, .tick = ticks - strips.whole };
    }
    if (move == runs) return running(gain, ticks);
    if (move == brakes) return .{ .move = .charge_end, .tick = ticks };
    if (move == raises) return raising(gain, ticks);
    return .{ .move = if (move == throws) .hold_go else .tap, .tick = ticks };
}

/// a light's two strips, the blow `whole` ticks long and the way home from it
const Strips = struct { blow: pirate_pack.Move, end: pirate_pack.Move, whole: u32 };
const lights = std.EnumMap(combat.Move, Strips).init(.{
    .light1 = .{ .blow = .light1, .end = .light1_end, .whole = 28 },
    .light2 = .{ .blow = .light2, .end = .light2_end, .whole = 24 },
    .light3 = .{ .blow = .light3, .end = .light3_end, .whole = 34 },
    .light4 = .{ .blow = .light4, .end = .light4_end, .whole = 28 },
});

fn running(gain: usize, ticks: u32) Pose {
    if (ticks < Run.from) return .{ .move = .charge_in, .tick = ticks };
    const made = @as(f32, @floatFromInt(ticks - Run.from)) * Run.pose_share[gain];
    const loops = @floor(made / Run.loop);
    return .{ .move = .charge, .tick = @intFromFloat(made - loops * Run.loop) };
}

// a stage jolts him once, then he only sways: past its strip the second half goes back and forth
fn raising(gain: usize, ticks: u32) Pose {
    const stage = Raise.stage_at(ticks, gain);
    if (stage == 0) return .{ .move = .hold_up, .tick = ticks };
    const holds = [_]pirate_pack.Move{ .hold1, .hold2, .hold3 };
    var since = ticks - Raise.up;
    for (Raise.stage[0 .. stage - 1]) |gone| since -= gone;
    const half = Raise.loop / 2;
    if (since >= Raise.loop) {
        const sway = since & (Raise.loop - 1);
        since = half + (if (sway < half) half - 1 - sway else sway - half);
    }
    return .{ .move = holds[stage - 1], .tick = since };
}

test "each level opens a blow and a stage more, a strip shows what its move's tick is" {
    const t = std.testing;
    for (0..3) |gain| {
        try t.expectEqual(gain + 1, Raise.stage_at(200, gain));
        try t.expectEqual(0, Raise.stage_at(Raise.up - 1, gain));
        try t.expectEqual(1, Raise.stage_at(Raise.up, gain));
        for (0..400) |tick| {
            const shown = pose(raises, gain, @intCast(tick));
            try t.expect(shown.tick < Raise.loop);
            try t.expect(pose(runs, gain, @intCast(tick)).tick < Run.from);
        }
    }
    try t.expectEqual(pirate_pack.Move.light1_end, pose(.light1, 0, 28).move);
}

test "a blow lands on the tick its strip marks, at every level and facing" {
    const t = std.testing;
    const marks = &pirate_pack.table;
    for ([_]combat.Move{ .light1, .light2, .light3, .light4 }) |move| for (1..4) |level| {
        for (std.enums.values(pirate_pack.Facing)) |facing| {
            const strip = marks.strip(.tricorn, @intCast(level), pose(move, 0, 0).move, facing);
            var at: u32 = 0;
            var lands: ?u32 = null;
            for (strip.first..strip.first + strip.count) |frame| {
                const hits = marks.flags[frame] & @backingInt(pirate_pack.Flag.hit) != 0;
                if (hits and lands == null) lands = at;
                at += marks.ticks[frame];
            }
            try t.expectEqual(lands.?, blow_of(move).?.at);
        }
    };
}
