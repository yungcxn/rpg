// the player's moves as data, in ticks at 60 per second: wind up, active (the blade is out,
// or the parry window is open), recover. `chain_from`: a buffered attack starts the next move
// from this tick on; `cancel_from`: a buffered roll or parry cuts the recovery from here.
// heavier moves wind up longer and recover longer. a weapon is one such table.
const std = @import("std");

pub const Move = enum(u8) {
    light1,
    light2,
    light3,
    heavy,
    charge,
    charged,
    roll_attack,
    sprint_attack,
    riposte,
    parry,
};

pub const Spec = struct {
    windup: u16,
    active: u16,
    recover: u16,
    // robot hp a hit takes, 0: no blade (charge, parry)
    damage: u8 = 0,
    // how far past the feet box the blade reaches and how wide it sweeps, px
    reach: f32 = 18,
    sweep: f32 = 26,
    // px per tick the player steps forward while the blade is out
    step: f32 = 0.5,
    stamina: f32 = 0,
    chain: ?Move = null,
    chain_from: u16 = std.math.maxInt(u16),
    cancel_from: u16 = std.math.maxInt(u16),
    // harm passes through the whole move
    invulnerable: bool = false,

    pub fn total(s: Spec) u16 {
        return s.windup + s.active + s.recover;
    }

    pub fn out(s: Spec, ticks: u32) bool {
        return ticks >= s.windup and ticks < s.windup + s.active;
    }
};

pub const moves = std.enums.EnumArray(Move, Spec).init(.{
    .light1 = .{
        .windup = 5,
        .active = 6,
        .recover = 12,
        .damage = 1,
        .stamina = 20,
        .chain = .light2,
        .chain_from = 11,
        .cancel_from = 15,
    },
    // a backhand, a little quicker
    .light2 = .{
        .windup = 4,
        .active = 6,
        .recover = 12,
        .damage = 1,
        .stamina = 20,
        .chain = .light3,
        .chain_from = 10,
        .cancel_from = 14,
    },
    // the finisher: bigger, steps further, recovers longer, then the chain starts over
    .light3 = .{
        .windup = 8,
        .active = 7,
        .recover = 18,
        .damage = 2,
        .reach = 22,
        .sweep = 30,
        .step = 1.0,
        .stamina = 25,
        .chain = .light1,
        .chain_from = 15,
        .cancel_from = 22,
    },
    .heavy = .{
        .windup = 14,
        .active = 7,
        .recover = 20,
        .damage = 2,
        .reach = 22,
        .sweep = 32,
        .step = 0.8,
        .stamina = 30,
        .chain = .light1,
        .chain_from = 24,
        .cancel_from = 26,
    },
    // held attack: the stance while it charges; it ends by release (`charge_full`)
    .charge = .{ .windup = charge_max, .active = 0, .recover = 0 },
    .charged = .{
        .windup = 14,
        .active = 8,
        .recover = 22,
        .damage = 3,
        .reach = 26,
        .sweep = 36,
        .step = 1.4,
        .stamina = 40,
        .cancel_from = 30,
    },
    // out of a roll: a quick thrust, narrow
    .roll_attack = .{
        .windup = 3,
        .active = 6,
        .recover = 14,
        .damage = 1,
        .reach = 20,
        .sweep = 18,
        .step = 1.5,
        .stamina = 20,
        .chain = .light2,
        .chain_from = 9,
        .cancel_from = 16,
    },
    // out of a sprint: a lunge that carries the run
    .sprint_attack = .{
        .windup = 6,
        .active = 8,
        .recover = 16,
        .damage = 2,
        .reach = 22,
        .sweep = 24,
        .step = 2.0,
        .stamina = 30,
        .chain = .light2,
        .chain_from = 14,
        .cancel_from = 20,
    },
    // into a parried robot: untouchable, takes all it has
    .riposte = .{
        .windup = 10,
        .active = 6,
        .recover = 20,
        .damage = max_damage,
        .reach = 20,
        .step = 0.3,
        .invulnerable = true,
    },
    // the parry window is the active part; a missed parry recovers in full (no cancel)
    .parry = .{ .windup = 1, .active = 8, .recover = 18, .stamina = 15 },
});

// a press waits this long for its move to be able to start
pub const buffer_ticks = 10;
// a held light attack turns into the charge stance at the end of its wind up; let go before
// `charge_min` ticks of holding: the light slash, before `charge_full`: a heavy, after: the
// charged swing (it goes off by itself at `charge_max`)
pub const charge_min = 12;
pub const charge_full = 45;
pub const charge_max = 150;
// a light attack this soon after a roll is a roll attack; after this much running, a
// sprint attack
pub const roll_attack_grace = 6;
pub const sprint_min = 20;
pub const max_damage = 4;

pub const Press = enum(u8) { none, light, heavy, roll, parry };

// the frame of a swing: wind up, slash (first half of the blade out), contact (second
// half), follow through, recover
pub const phases = 5;
const follow_ticks = 5;

pub fn phase(s: Spec, ticks: u32) u32 {
    const slash_end = s.windup + s.active / 2;
    const out_end = s.windup + s.active;
    if (ticks < s.windup) return 0;
    if (ticks < slash_end) return 1;
    if (ticks < out_end) return 2;
    if (ticks < out_end + follow_ticks) return 3;
    return 4;
}

test "every move's windows lie inside it, chains start after the blade is back" {
    for (std.enums.values(Move)) |m| {
        const s = moves.get(m);
        try std.testing.expect(s.damage <= max_damage);
        if (s.chain != null) {
            try std.testing.expect(s.chain_from >= s.windup + s.active);
            try std.testing.expect(s.chain_from < s.total());
        }
        if (s.cancel_from != std.math.maxInt(u16)) {
            try std.testing.expect(s.cancel_from >= s.windup + s.active);
            try std.testing.expect(s.cancel_from < s.total());
        }
    }
    // a whiffed parry is punished in full, a riposte never needs a cancel
    try std.testing.expectEqual(@as(?Move, null), moves.get(.parry).chain);
    try std.testing.expect(moves.get(.riposte).invulnerable);
    try std.testing.expect(charge_min < charge_full and charge_full < charge_max);
    try std.testing.expect(moves.get(.light1).windup < charge_min);
}

test "heavier moves wind up and recover longer and hit harder" {
    const l = moves.get(.light1);
    const h = moves.get(.heavy);
    const c = moves.get(.charged);
    try std.testing.expect(l.windup < h.windup and l.recover < h.recover);
    try std.testing.expect(l.damage < h.damage and h.damage < c.damage);
    try std.testing.expect(h.reach <= c.reach and h.stamina < c.stamina);
}

test "swing phases follow the move's own timing" {
    const s = moves.get(.light1);
    try std.testing.expectEqual(@as(u32, 0), phase(s, 0));
    try std.testing.expectEqual(@as(u32, 1), phase(s, s.windup));
    try std.testing.expectEqual(@as(u32, 2), phase(s, s.windup + s.active / 2));
    try std.testing.expectEqual(@as(u32, 3), phase(s, s.windup + s.active));
    try std.testing.expectEqual(@as(u32, 4), phase(s, s.total() - 1));
}
