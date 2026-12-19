//! the leopard's strike chain: jab, jab, kick; a big kick for heavy and charged, the bound's kick

const fixed = @import("engine:fixed.zig");
const combat = @import("../combat.zig");
const BranchRow = @import("../BranchRow.zig");
const Sounds = @import("../Sounds.zig");
const Spray = @import("../../fx/Spray.zig");

// the strikes, the leopard's class (fight/class.zig files)
pub const strikes = struct {
    pub const class: combat.Class = .{ .kind = .form };
    pub const moves = strike_moves;
    pub const finish = combat.Class.keeps_holds;
    pub const branches: []const BranchRow = &.{};
    pub const sounds: Sounds = .{ .swing = .claw, .hit = .thwack };
    pub const hit_sprays = Spray.none;
};

// no blade (claws stay in until a later level); jab bodies on thrust, kick bodies on sweep
// (player/Form.zig bodies)
const strike_moves = .{
    .light1 = jab(18),
    .light2 = jab(20),
    .light3 = .{
        .windup = 5,
        .active = 5,
        .recover = 12,
        .motion = .sweep,
        .damage = 20,
        .reach = 24,
        .sweep = 24,
        .step = fixed.sub(1.6),
        .stamina = 4,
        .chain_from = 12,
        .cancel_from = 14,
    },
    .heavy = big_kick(9, .heavy2),
    .heavy2 = big_kick(7, .heavy),
    .charge = .{ .motion = .sweep },
    .charged = .{
        .windup = 10,
        .active = 7,
        .recover = 16,
        .motion = .sweep,
        .reach = 28,
        .sweep = 28,
        .step = fixed.sub(2.4),
        .stamina = 9,
    },
    .roll_attack = .{
        .windup = 3,
        .active = 5,
        .recover = 10,
        .motion = .sweep,
        .reach = 24,
        .sweep = 22,
        .step = fixed.sub(2.2),
        .stamina = 3,
        .chain_from = 8,
        .cancel_from = 11,
    },
    .sprint_attack = .{
        .windup = 4,
        .active = 6,
        .recover = 10,
        .motion = .thrust,
        .reach = 22,
        .sweep = 18,
        .step = fixed.sub(2.4),
        .stamina = 4,
        .chain_from = 10,
        .cancel_from = 13,
    },
    .riposte = .{ .windup = 6, .active = 6, .recover = 14, .motion = .sweep, .reach = 22 },
    .parry = .{ .windup = 2, .recover = 22, .motion = .thrust },
};

// FIXME wpx: reach is whole px i32 in Spec; fix: comptime reach: i32
fn jab(comptime reach: f32) combat.Spec {
    return .{
        .windup = 3,
        .active = 4,
        .recover = 7,
        .motion = .thrust,
        .damage = 10,
        .poise = 1,
        .reach = reach,
        .sweep = 16,
        .step = fixed.sub(1.0),
        .stamina = 2,
        .chain_from = 7,
        .cancel_from = 9,
    };
}

fn big_kick(comptime windup: u16, comptime next: combat.Move) combat.Spec {
    return .{
        .windup = windup,
        .active = 6,
        .recover = 16,
        .motion = .sweep,
        .damage = 20,
        .poise = 3,
        .reach = 26,
        .sweep = 26,
        .step = fixed.sub(2.0),
        .stamina = 6,
        .chain_from = 18,
        .cancel_from = 22,
        .chain = .light1,
        .chain_heavy = next,
    };
}
