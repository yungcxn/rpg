//! the vampire's Slash&Drink: the rake chain of its talons (right hand, left hand, both down)

const fixed = @import("engine:fixed.zig");
const combat = @import("../combat.zig");
const weapon_set = @import("vampire/weapon_set.zig");
const BranchRow = @import("../BranchRow.zig");
const Sounds = @import("../Sounds.zig");
const Spray = @import("../../fx/Spray.zig");

// the talons, the vampire's class (fight/class.zig files); no parry (player/form/vampire.zig)
pub const talons = struct {
    // the heavy held drains: let go past the coil it ends in the settle (a tap still bites), it
    // ends by itself at its most
    pub const class: combat.Class = .{
        .kind = .form,
        .own_hit_look = true,
        .stop = weapon_set.stop,
        .walks_from = 2,
        .charge = .{ .min = 0, .full = bite.windup + 1, .max = drain_most },
    };
    pub const moves = talon_moves;
    pub const finish = combat.Class.keeps_holds;
    pub const branches: []const BranchRow = &.{};
    pub const sounds: Sounds = .{
        .swing = .vamp_rake,
        .hit = .vamp_rake_hit,
        .clink = .wolf_scrape,
        .motions = .{
            .bite = .vamp_bite_coil,
            .drain = .vamp_bite_gulp,
            .grip = .vamp_grip_snap,
        },
    };
    pub const hit_sprays = Spray.none;
};

// the rakes take no hold (kb/design/forms.txt); a step barely forward, the third rake heavier
const talon_moves = .{
    .light1 = rake(.talon_right),
    .light2 = rake(.talon_left),
    .light3 = .{
        .windup = 7,
        .active = 6,
        .recover = 15,
        .motion = .talon_both,
        .reach = 20,
        .sweep = 30,
        .step = fixed.sub(0.5),
        .stamina = 5,
        .knock = fixed.sub(0.6),
        .charges = false,
        .chain_from = 13,
        .cancel_from = 17,
    },
    // the heavy key bites (kb/design/forms.txt the bite); held through its coil it drains
    .heavy = bite,
    .heavy2 = bite,
    .charge = .{ .windup = drain_most, .active = 0, .recover = 0, .motion = .drain },
    .charged = .{
        .windup = 0,
        .active = 0,
        .recover = 12,
        .motion = .drain,
        .damage = 0,
        .stamina = 0,
        .charges = false,
        .chain_from = 8,
        .cancel_from = 10,
    },
    // the drain let go with its threads taut (Player.niche.taut): the fists shut, then wrung
    .finisher = .{
        .windup = 0,
        .active = 28,
        .recover = 10,
        .motion = .grip,
        .damage = 0,
        .poise = 0,
        .step = 0,
        .stamina = 0,
        .charges = false,
        .chain_from = 28,
        .cancel_from = 28,
    },
    .roll_attack = rake(.talon_right),
    .sprint_attack = rake(.talon_left),
    .riposte = .{ .windup = 8, .active = 6, .recover = 16, .motion = .talon_both, .reach = 20 },
};

// ticks the drain runs at most held (it ends by itself there)
const drain_most = 600;

// the bite: coiled, a fixed leap along the facing eased out (no homing), latched onto the first
// mob met through the out part (system/weapon/Talons.zig), then kicked back off it
pub const leap_ticks = 8;
const bite = .{
    .windup = 10,
    .active = 26,
    .recover = combat.hop_wait + combat.back_hop_ticks + 4,
    .motion = .bite,
    .reach = 12,
    .sweep = 22,
    .step = 0,
    .stamina = 9,
    .charges = true,
    .chain_from = 46,
    .cancel_from = 50,
    .niche = .{ .lance = fixed.sub(30), .ease = .expo, .back_hop = fixed.sub(20) },
};
// clinging the head sinks into the bite and lifts again, a frame each this long
const chew_ticks = 4;

/// whether the clinging head is sunk into the bite at tick `ticks` of its move
pub fn sunk(ticks: u32) bool {
    return ticks / chew_ticks % 2 == 1;
}

// px the body hangs over the ground clinging to a shell, at the top of the leap, at the top of
// the kick off
const cling_lift = 10;
const leap_height = 12;
const kick_height = 6;

/// px the bite lifts the body at tick `ticks` of its move: the leap's arc, the shell it clings to
/// through the out part, the kick off's arc down from there
pub fn bite_lift(move_spec: combat.Spec, ticks: u32, clings: bool) f32 {
    if (ticks < move_spec.windup) return 0;
    if (move_spec.hopped(ticks)) |n| {
        const share = @as(f32, @floatFromInt(n + 1)) / combat.back_hop_ticks;
        return cling_lift * (1 - share) + 4 * share * (1 - share) * kick_height;
    }
    const held = ticks < move_spec.windup + move_spec.active + combat.hop_wait;
    if (clings and held) return cling_lift;
    const into = ticks - move_spec.windup;
    if (into >= leap_ticks) return 0;
    const share = @as(f32, @floatFromInt(into + 1)) / leap_ticks;
    return 4 * share * (1 - share) * leap_height;
}

// a light rake's delta over the hedgecutter's move (fight/class.zig class)
const Rake = struct {
    windup: u16 = 4,
    active: u16 = 5,
    recover: u16 = 9,
    motion: combat.Motion,
    sweep: i32 = 28,
    step: i32 = fixed.sub(0.3),
    stamina: @FieldType(combat.Spec, "stamina") = 3,
    charges: bool = false,
    chain_from: @FieldType(combat.Spec, "chain_from") = 9,
    cancel_from: @FieldType(combat.Spec, "cancel_from") = 12,
};

fn rake(motion: combat.Motion) Rake {
    return .{ .motion = motion };
}

test "the bite lifts: grounded coiled, an arc on a miss, the shell while clinging, down after" {
    const t = @import("std").testing;
    const spec = @import("../class.zig").spec(.talons, .heavy);
    try t.expectEqual(@as(f32, 0), bite_lift(spec, 3, false));
    const top = bite_lift(spec, spec.windup + leap_ticks / 2, false);
    try t.expect(top > 10 and top <= leap_height);
    try t.expectEqual(@as(f32, 0), bite_lift(spec, spec.windup + leap_ticks + 2, false));
    try t.expectEqual(@as(f32, cling_lift), bite_lift(spec, spec.windup + 20, true));
    try t.expectEqual(@as(f32, 0), bite_lift(spec, spec.total(), true));
}
