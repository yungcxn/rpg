//! the cyborg's beam saber: its keys, its moves by level, its bodies

const std = @import("std");
const ease = @import("engine:ease.zig");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const Shown = @import("Shown.zig");

pub const class: combat.Class = .{
    .kind = .cyborg_arm,
    .lights = 2,
    .mob_bonus = 10,
    .keys = .{
        .light = .{
            .tap = .light1,
            .rolled = .roll_attack,
            .ran = .sprint_attack,
            .opened = .riposte,
        },
        .heavy = .{ .tap = .heavy },
    },
};
pub const moves = beam_moves(blue);
pub const raised = .{ beam_moves(red), beam_moves(green) };
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .cyborg_saber_1, .hit = .sizzle_hit };
pub const hit_sprays = Spray.none;
/// the body each move shows (art/form/cyborg/saber.zig)
pub const bodies: []const Shown = &.{};

const Beam = struct {
    windup: u16,
    active: u16,
    recover: u16,
    damage: u16,
    poise: u8,
    reach: i32,
    sweep: i32,
    lance: i32,
    ease: ease.Curve,
    stamina: u16,
};

const blue: Beam = .{
    .windup = 4,
    .active = 6,
    .recover = 10,
    .damage = 10,
    .poise = 1,
    .reach = 22,
    .sweep = 28,
    .lance = fixed.sub(14),
    .ease = .cubic,
    .stamina = 4,
};
const red: Beam = .{
    .windup = 5,
    .active = 7,
    .recover = 11,
    .damage = 20,
    .poise = 2,
    .reach = 26,
    .sweep = 32,
    .lance = fixed.sub(22),
    .ease = .quart,
    .stamina = 4,
};
const green: Beam = .{
    .windup = 6,
    .active = 8,
    .recover = 12,
    .damage = 30,
    .poise = 3,
    .reach = 30,
    .sweep = 36,
    .lance = fixed.sub(32),
    .ease = .expo,
    .stamina = 5,
};

fn chop(beam: Beam, more: u8) combat.Spec {
    return .{
        .windup = beam.windup + more * 4,
        .active = beam.active,
        .recover = beam.recover + more * 4,
        .motion = .chop,
        .damage = beam.damage + 10 * @as(u16, more),
        .poise = beam.poise * (1 + 2 * more),
        .reach = beam.reach,
        .sweep = beam.sweep,
        .step = fixed.sub(0.6),
        .stamina = beam.stamina + @as(u16, more) * 12,
        .chain_from = beam.windup + more * 4 + beam.active + 2,
        .cancel_from = beam.windup + more * 4 + beam.active + 4,
    };
}

// the lance: the blade out the whole dash, the body eased forward `lance` subpixels over it, a
// quarter longer a level
fn thrust(beam: Beam, more: u8) combat.Spec {
    const windup = beam.windup + 1 + more * 4;
    const active = beam.active + 2 + more * 2;
    return .{
        .windup = windup,
        .active = active,
        .recover = beam.recover + 4 + more * 4,
        .motion = .thrust,
        .damage = beam.damage + 10 + 10 * @as(u16, more),
        .poise = beam.poise * (1 + 2 * more),
        .reach = beam.reach + 2,
        .sweep = 16,
        .step = 0,
        .stamina = beam.stamina + 6 + @as(u16, more) * 12,
        .chain_from = windup + active + 2,
        .cancel_from = windup + active + 5,
        .niche = .{ .lance = beam.lance + @divExact(beam.lance * more, 4), .ease = beam.ease },
    };
}

fn beam_moves(comptime beam: Beam) struct {
    light1: combat.Spec,
    light2: combat.Spec,
    heavy: combat.Spec,
    heavy2: combat.Spec,
    roll_attack: combat.Spec,
    sprint_attack: combat.Spec,
    riposte: combat.Spec,
} {
    var heavy = thrust(beam, 1);
    heavy.chain = .light1;
    heavy.chain_heavy = .heavy2;
    var heavy2 = chop(beam, 1);
    heavy2.chain = .light1;
    heavy2.chain_heavy = .heavy;
    var roll = thrust(beam, 0);
    roll.chain = .light1;
    var sprint = thrust(beam, 0);
    sprint.niche.lance += fixed.sub(6);
    sprint.chain = .light1;
    var riposte = thrust(beam, 1);
    riposte.invulnerable = true;
    riposte.stamina = 0;
    riposte.chain_from = std.math.maxInt(u16);
    riposte.cancel_from = std.math.maxInt(u16);
    return .{
        .light1 = chop(beam, 0),
        .light2 = thrust(beam, 0),
        .heavy = heavy,
        .heavy2 = heavy2,
        .roll_attack = roll,
        .sprint_attack = sprint,
        .riposte = riposte,
    };
}
