//! the cyborg's arm buster: its keys, its moves by stage, the beat of its heavy, its bodies

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const load = @import("load.zig");
const Shown = @import("Shown.zig");
const art_form_cyborg_buster = @import("../../../art/form/cyborg/buster.zig");

/// the light loads and shoots; the heavy hangs a sphere before him and each press as a jaw of light
/// closes on it lands his fist there, the last ring of his level brings the great blow by itself
/// which: system/weapon/Buster.zig
pub const sets: combat.Move = .arm_heavy1;
/// his fist has landed, the second and the third jaw close
pub const second: combat.Move = .arm_heavy2;
pub const third: combat.Move = .arm_heavy3;
pub const blow: combat.Move = .arm_heavy4;
/// his open hand waits for the rings, a ring slams, the burst, a jaw broken
pub const calls: combat.Move = .arm_light1;
pub const shuts: combat.Move = .arm_light2;
pub const bursts: combat.Move = .arm_light3;
pub const slips: combat.Move = .arm_light4;

pub const class: combat.Class = .{
    .kind = .cyborg_arm,
    .lights = 1,
    .keys = .{ .light = .{ .tap = .light1, .loads = true }, .heavy = .{ .tap = sets } },
};

/// the heavy's beat, in ticks of the move it runs in
pub const Beat = struct {
    pub const most = 3;
    /// the sphere is out of the muzzle
    pub const born = 10;
    /// from the sphere's birth or a press to the next jaw
    const breath = 6;
    const closes = [most]u16{ 32, 26, 20 };
    /// the claws bite, white and heard: from then on a press lands his fist, as long as they stay
    /// lit, time enough to answer the sign
    const lit = 18;
    /// a press so long before the bite is kept for it, an earlier one breaks the jaw
    const kept = 10;
    /// the great blow lands and stays in the sphere
    pub const struck = 14;
    pub const stays = 4;
    /// the burst's own move begins so long before it
    pub const ahead_of_burst = 14;

    pub const jaws = [most]combat.Move{ sets, second, third };

    /// which jaw closes in a move, from 0; null: none
    pub fn jaw_of(move: combat.Move) ?u2 {
        for (jaws, 0..) |one, k| if (move == one) return @intCast(k);
        return null;
    }

    /// the tick jaw k stands wide and begins to close
    pub fn opens(k: u2) u16 {
        return if (k == 0) born + breath else breath;
    }

    /// the tick its claws bite into the sphere
    pub fn touches(k: u2) u16 {
        return opens(k) + closes[k];
    }

    /// the first tick a press is kept for the bite, and the last one that counts
    pub fn keeps(k: u2) u16 {
        return touches(k) - kept;
    }

    pub fn lets_go(k: u2) u16 {
        return touches(k) + lit;
    }

    /// ticks since the claws bit, null: a press does not count now
    pub fn bitten(move: combat.Move, tick: u32) ?u32 {
        const k = jaw_of(move) orelse return null;
        return if (tick < touches(k) or tick > lets_go(k)) null else tick - touches(k);
    }
};

const frame_ticks = 2;
/// ticks a shot's own move runs, by stage, the tap first
const long = [load.stages + 1]u16{ 18, 26, 26, 26, 26, 56 };
/// the tick a shot leaves the muzzle
pub const leaves = frame_ticks;

// the weapon level opens the stages (load.zig) and the rings (system/weapon/Buster/Sphere.zig)
pub const raised = null;
pub const moves = blk: {
    var out: Moves = undefined;
    const damage = [long.len]u16{ 5, 10, 20, 30, 40, 60 };
    const poise = [long.len]u8{ 1, 2, 2, 4, 6, 10 };
    const stamina = [long.len]u16{ 2, 3, 4, 5, 6, 8 };
    for (long, 0..) |total, stage| {
        const name = if (stage == 0) "light1" else std.fmt.comptimePrint("stage{d}", .{stage});
        const full = stage == load.stages;
        @field(out, name) = .{
            .windup = leaves,
            .active = 2,
            .recover = total - leaves - 2,
            .damage = damage[stage],
            .poise = poise[stage],
            .stamina = stamina[stage],
            .chain_from = total - 6,
            .cancel_from = if (full) 24 else total / 2,
            // the full load throws him back too hard to walk
            .niche = .{ .walk = if (full) 0 else fixed.sub(0.6), .pays_late = true },
        };
    }
    // out of a dash or a run a release is the same shot
    out.roll_attack = out.light1;
    out.sprint_attack = out.light1;
    for (Beat.jaws, 0..) |move, k| @field(out, @tagName(move)) = .{
        .recover = Beat.lets_go(k) + 4,
        .stamina = if (move == sets) 6 else 0,
        .chain_from = combat.never,
        // a dash out of the beat leaves the sphere to itself
        .cancel_from = if (move == sets) Beat.born else 8,
    };
    out.arm_heavy4 = .{
        .windup = Beat.struck,
        .active = Beat.stays,
        .recover = 16,
        .damage = 12,
        .poise = 2,
        .chain_from = Beat.struck + 14,
        .cancel_from = Beat.struck + 8,
    };
    out.arm_light1 = at_ease(240);
    out.arm_light2 = at_ease(240);
    out.arm_light3 = at_ease(48);
    out.arm_light4 = at_ease(16);
    out.arm_light4.niche = .{ .walk = fixed.sub(0.6) };
    break :blk out;
};

const Swing = struct {
    windup: u16 = 0,
    active: u16 = 1,
    recover: u16,
    cast: combat.Cast = .own,
    step: i32 = 0,
    damage: u16 = 0,
    poise: u8 = 0,
    stamina: u16 = 0,
    chain: ?combat.Move = null,
    chain_heavy: combat.Move = sets,
    chain_from: u16,
    cancel_from: u16,
    niche: combat.Niche = .{},
};
const Moves = struct {
    light1: Swing,
    roll_attack: Swing,
    sprint_attack: Swing,
    stage1: Swing,
    stage2: Swing,
    stage3: Swing,
    stage4: Swing,
    stage5: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
    arm_heavy3: Swing,
    arm_heavy4: Swing,
    arm_light1: Swing,
    arm_light2: Swing,
    arm_light3: Swing,
    arm_light4: Swing,
};

// he only stands for the show: any key takes him out of it
fn at_ease(ticks: u16) Swing {
    return .{ .recover = ticks - 1, .chain_from = 2, .cancel_from = 1 };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .cyborg_buster_shot_1, .hit = .cyborg_buster_hit_1 };
pub const hit_sprays = Spray.none;
/// the bodies under a load by its stage
pub const loads: load.Bodies = blk: {
    const steady = &art_form_cyborg_buster.aims;
    const deep = &art_form_cyborg_buster.braces;
    break :blk .{ steady, steady, steady, deep, deep, deep };
};
/// the body each move shows (art/form/cyborg/buster.zig)
pub const bodies: []const Shown = &.{
    .{ .move = .light1, .body = &art_form_cyborg_buster.taps },
    .{ .move = .stage1, .body = &art_form_cyborg_buster.fires },
    .{ .move = .stage2, .body = &art_form_cyborg_buster.fires },
    .{ .move = .stage3, .body = &art_form_cyborg_buster.fires },
    .{ .move = .stage4, .body = &art_form_cyborg_buster.fires },
    .{ .move = .stage5, .body = &art_form_cyborg_buster.fires_full },
    .{ .move = sets, .body = &art_form_cyborg_buster.sets },
    .{ .move = second, .body = &art_form_cyborg_buster.second },
    .{ .move = third, .body = &art_form_cyborg_buster.third },
    .{ .move = blow, .body = &art_form_cyborg_buster.straight },
    .{ .move = blow, .gain = 1, .body = &art_form_cyborg_buster.back_fist },
    .{ .move = blow, .gain = 2, .body = &art_form_cyborg_buster.hook },
    .{ .move = calls, .body = &art_form_cyborg_buster.calls },
    .{ .move = shuts, .body = &art_form_cyborg_buster.shuts },
    .{ .move = bursts, .body = &art_form_cyborg_buster.bursts },
    .{ .move = slips, .body = &art_form_cyborg_buster.slips },
};

test "buster: a jaw closes quicker than the one before, a longer load hits and costs more" {
    const t = std.testing;
    try t.expectEqual([3]u16{ 48, 32, 26 }, [3]u16{
        Beat.touches(0), Beat.touches(1), Beat.touches(2),
    });
    for (0..load.stages) |stage| {
        const one = shot_of(stage);
        const next = shot_of(stage + 1);
        try t.expect(one.damage < next.damage and one.stamina < next.stamina);
    }
}

fn shot_of(stage: usize) Swing {
    return switch (stage) {
        0 => moves.light1,
        1 => moves.stage1,
        2 => moves.stage2,
        3 => moves.stage3,
        4 => moves.stage4,
        else => moves.stage5,
    };
}
