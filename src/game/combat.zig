// the player's moves as data, in ticks at 60 per second: wind up, active (the blade is out,
// the parry window is open, a spell goes off), recover. `chain_from`: a buffered attack
// starts the next move from this tick on (`chain` for the light key, `spell` for the spell
// key); `cancel_from`: a buffered roll or parry cuts the recovery from here. heavier moves
// wind up longer and recover longer. a weapon is one such table; spells are in every one.
const std = @import("std");

// the werewolf fights with its own table; `weapons` are the ones the human swaps through
pub const Weapon = enum(u8) { rusty, great, saber, wolf };
pub const weapons = 3;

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
    bolt1,
    bolt2,
    nova,
    howl,
};

// what goes off when a move's active part starts, instead of a blade
pub const Cast = enum(u8) { none, bolt, nova, howl };

pub const Spec = struct {
    windup: u16,
    active: u16,
    recover: u16,
    // robot hp a hit takes (the blade, or the cast), 0: no hit (charge, parry)
    damage: u8 = 0,
    // how far past the feet box the blade reaches and how wide it sweeps, px
    reach: f32 = 18,
    sweep: f32 = 26,
    // px per tick the player steps forward while the blade is out
    step: f32 = 0.5,
    stamina: f32 = 0,
    mana: f32 = 0,
    cast: Cast = .none,
    chain: ?Move = null,
    spell: ?Move = null,
    chain_from: u16 = std.math.maxInt(u16),
    cancel_from: u16 = std.math.maxInt(u16),
    // harm passes through the whole move
    invulnerable: bool = false,
    // a hit while the blade comes and is out does not break the move (greatsword)
    armor: bool = false,

    pub fn total(s: Spec) u16 {
        return s.windup + s.active + s.recover;
    }

    pub fn out(s: Spec, ticks: u32) bool {
        return ticks >= s.windup and ticks < s.windup + s.active;
    }

    pub fn blade(s: Spec) bool {
        return s.damage > 0 and s.cast == .none;
    }
};

const Table = std.enums.EnumArray(Move, Spec);

pub fn spec(w: Weapon, m: Move) Spec {
    return tables.get(w).get(m);
}

pub const tables = std.enums.EnumArray(Weapon, Table).init(.{
    .rusty = rusty,
    .great = great,
    .saber = saber,
    .wolf = wolf,
});

// the saber cuts through robot shells: this much more robot hp a blade hit takes
pub fn robot_bonus(w: Weapon) u8 {
    return if (w == .saber) 1 else 0;
}

// the spell key after a blade move: a bolt, after a finisher the nova (the wolf: its howl);
// the greatsword's blade moves are armored
fn links(w: Weapon, t: Table) Table {
    var out = t;
    for (std.enums.values(Move)) |m| {
        const s = out.getPtr(m);
        if (!s.blade() or m == .riposte) continue;
        const finisher = m == .light3 or m == .heavy or m == .charged;
        s.spell = if (w == .wolf) .howl else if (finisher) .nova else .bolt1;
        if (s.chain_from == std.math.maxInt(u16)) s.chain_from = s.cancel_from;
        s.armor = w == .great;
    }
    return out;
}

// spells, the same with every weapon: bolts fly straight, the third spell in a row is a
// burst around the player; the light key in their chain window goes back to the blade
const bolt1: Spec = .{
    .windup = 6,
    .active = 2,
    .recover = 14,
    .damage = 1,
    .mana = 20,
    .cast = .bolt,
    .chain = .light1,
    .spell = .bolt2,
    .chain_from = 8,
    .cancel_from = 12,
};
const bolt2: Spec = .{
    .windup = 5,
    .active = 2,
    .recover = 14,
    .damage = 1,
    .mana = 20,
    .cast = .bolt,
    .chain = .light1,
    .spell = .nova,
    .chain_from = 7,
    .cancel_from = 12,
};
// the werewolf's howl: robots around it stagger; it costs wolf time, no mana
const howl: Spec = .{
    .windup = 10,
    .active = 4,
    .recover = 24,
    .cast = .howl,
    .chain = .light1,
    .chain_from = 14,
    .cancel_from = 20,
};
const nova: Spec = .{
    .windup = 12,
    .active = 4,
    .recover = 22,
    .damage = 2,
    .mana = 40,
    .cast = .nova,
    .chain = .light1,
    .chain_from = 16,
    .cancel_from = 24,
};

const rusty = links(.rusty, Table.init(.{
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
    .bolt1 = bolt1,
    .bolt2 = bolt2,
    .nova = nova,
    .howl = howl,
}));

// slow and wide, hits hard, armored while the blade comes
const great = links(.great, Table.init(.{
    .light1 = .{
        .windup = 10,
        .active = 7,
        .recover = 18,
        .damage = 2,
        .reach = 26,
        .sweep = 36,
        .step = 0.8,
        .stamina = 30,
        .chain = .light2,
        .chain_from = 17,
        .cancel_from = 24,
    },
    .light2 = .{
        .windup = 9,
        .active = 7,
        .recover = 18,
        .damage = 2,
        .reach = 26,
        .sweep = 36,
        .step = 0.8,
        .stamina = 30,
        .chain = .light3,
        .chain_from = 16,
        .cancel_from = 23,
    },
    .light3 = .{
        .windup = 14,
        .active = 8,
        .recover = 24,
        .damage = 3,
        .reach = 28,
        .sweep = 40,
        .step = 1.4,
        .stamina = 35,
        .chain = .light1,
        .chain_from = 22,
        .cancel_from = 32,
    },
    .heavy = .{
        .windup = 22,
        .active = 8,
        .recover = 26,
        .damage = 3,
        .reach = 28,
        .sweep = 40,
        .step = 1.0,
        .stamina = 40,
        .chain = .light1,
        .chain_from = 30,
        .cancel_from = 36,
    },
    .charge = .{ .windup = charge_max, .active = 0, .recover = 0 },
    .charged = .{
        .windup = 22,
        .active = 9,
        .recover = 30,
        .damage = 4,
        .reach = 32,
        .sweep = 44,
        .step = 1.8,
        .stamina = 50,
        .cancel_from = 40,
    },
    .roll_attack = .{
        .windup = 6,
        .active = 7,
        .recover = 20,
        .damage = 2,
        .reach = 24,
        .sweep = 24,
        .step = 1.6,
        .stamina = 30,
        .chain = .light2,
        .chain_from = 13,
        .cancel_from = 22,
    },
    .sprint_attack = .{
        .windup = 10,
        .active = 9,
        .recover = 22,
        .damage = 3,
        .reach = 26,
        .sweep = 30,
        .step = 2.2,
        .stamina = 40,
        .chain = .light2,
        .chain_from = 19,
        .cancel_from = 28,
    },
    .riposte = .{
        .windup = 14,
        .active = 7,
        .recover = 24,
        .damage = max_damage,
        .reach = 24,
        .step = 0.3,
        .invulnerable = true,
    },
    .parry = .{ .windup = 2, .active = 8, .recover = 22, .stamina = 15 },
    .bolt1 = bolt1,
    .bolt2 = bolt2,
    .nova = nova,
    .howl = howl,
}));

// the werewolf: claws (swipe, swipe, maul), a long pounce for heavy and charged, quick and
// cheap; no parry (`Player` turns the press down) and no mana spells, the howl instead
const wolf = links(.wolf, Table.init(.{
    .light1 = .{
        .windup = 3,
        .active = 5,
        .recover = 8,
        .damage = 1,
        .sweep = 28,
        .step = 1.0,
        .stamina = 12,
        .chain = .light2,
        .chain_from = 8,
        .cancel_from = 10,
    },
    .light2 = .{
        .windup = 3,
        .active = 5,
        .recover = 8,
        .damage = 1,
        .sweep = 28,
        .step = 1.0,
        .stamina = 12,
        .chain = .light3,
        .chain_from = 8,
        .cancel_from = 10,
    },
    .light3 = .{
        .windup = 6,
        .active = 6,
        .recover = 14,
        .damage = 2,
        .reach = 20,
        .sweep = 32,
        .step = 1.4,
        .stamina = 18,
        .chain = .light1,
        .chain_from = 12,
        .cancel_from = 16,
    },
    .heavy = .{
        .windup = 10,
        .active = 10,
        .recover = 16,
        .damage = 2,
        .reach = 20,
        .sweep = 28,
        .step = 3.0,
        .stamina = 25,
        .chain = .light1,
        .chain_from = 20,
        .cancel_from = 24,
    },
    .charge = .{ .windup = charge_max, .active = 0, .recover = 0 },
    .charged = .{
        .windup = 10,
        .active = 12,
        .recover = 18,
        .damage = 3,
        .reach = 24,
        .sweep = 32,
        .step = 3.6,
        .stamina = 35,
        .cancel_from = 30,
    },
    .roll_attack = .{
        .windup = 2,
        .active = 5,
        .recover = 10,
        .damage = 1,
        .reach = 20,
        .sweep = 22,
        .step = 1.8,
        .stamina = 12,
        .chain = .light2,
        .chain_from = 7,
        .cancel_from = 11,
    },
    .sprint_attack = .{
        .windup = 4,
        .active = 8,
        .recover = 12,
        .damage = 2,
        .reach = 22,
        .sweep = 26,
        .step = 2.8,
        .stamina = 18,
        .chain = .light2,
        .chain_from = 12,
        .cancel_from = 16,
    },
    .riposte = .{
        .windup = 8,
        .active = 6,
        .recover = 16,
        .damage = max_damage,
        .step = 0.3,
        .invulnerable = true,
    },
    .parry = .{ .windup = 1, .active = 8, .recover = 16 },
    .bolt1 = bolt1,
    .bolt2 = bolt2,
    .nova = nova,
    .howl = howl,
}));

// the relic: quick and light, more against robots (`robot_bonus`), it glows
const saber = links(.saber, Table.init(.{
    .light1 = .{
        .windup = 3,
        .active = 5,
        .recover = 9,
        .damage = 1,
        .reach = 20,
        .step = 0.6,
        .stamina = 15,
        .chain = .light2,
        .chain_from = 8,
        .cancel_from = 11,
    },
    .light2 = .{
        .windup = 3,
        .active = 5,
        .recover = 9,
        .damage = 1,
        .reach = 20,
        .step = 0.6,
        .stamina = 15,
        .chain = .light3,
        .chain_from = 8,
        .cancel_from = 11,
    },
    .light3 = .{
        .windup = 5,
        .active = 6,
        .recover = 14,
        .damage = 2,
        .reach = 22,
        .sweep = 30,
        .step = 1.0,
        .stamina = 20,
        .chain = .light1,
        .chain_from = 11,
        .cancel_from = 16,
    },
    .heavy = .{
        .windup = 10,
        .active = 6,
        .recover = 16,
        .damage = 2,
        .reach = 24,
        .sweep = 32,
        .step = 0.8,
        .stamina = 25,
        .chain = .light1,
        .chain_from = 16,
        .cancel_from = 20,
    },
    .charge = .{ .windup = charge_max, .active = 0, .recover = 0 },
    .charged = .{
        .windup = 10,
        .active = 7,
        .recover = 18,
        .damage = 3,
        .reach = 28,
        .sweep = 36,
        .step = 1.4,
        .stamina = 35,
        .cancel_from = 24,
    },
    .roll_attack = .{
        .windup = 2,
        .active = 5,
        .recover = 12,
        .damage = 1,
        .reach = 22,
        .sweep = 18,
        .step = 1.6,
        .stamina = 15,
        .chain = .light2,
        .chain_from = 7,
        .cancel_from = 13,
    },
    .sprint_attack = .{
        .windup = 4,
        .active = 7,
        .recover = 14,
        .damage = 2,
        .reach = 24,
        .sweep = 24,
        .step = 2.2,
        .stamina = 25,
        .chain = .light2,
        .chain_from = 11,
        .cancel_from = 17,
    },
    .riposte = .{
        .windup = 8,
        .active = 6,
        .recover = 18,
        .damage = max_damage,
        .reach = 20,
        .step = 0.3,
        .invulnerable = true,
    },
    .parry = .{ .windup = 1, .active = 8, .recover = 16, .stamina = 15 },
    .bolt1 = bolt1,
    .bolt2 = bolt2,
    .nova = nova,
    .howl = howl,
}));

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

pub const Press = enum(u8) { none, light, heavy, roll, parry, spell };
pub const max_mana = 100.0;
// mana a landed blade hit gives per robot hp it takes (the dummy counts as one)
pub const mana_per_damage = 10.0;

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
    for (std.enums.values(Weapon)) |w| for (std.enums.values(Move)) |m| {
        const s = spec(w, m);
        try std.testing.expect(s.damage <= max_damage);
        if (s.chain != null or s.spell != null) {
            try std.testing.expect(s.chain_from >= s.windup + s.active);
            try std.testing.expect(s.chain_from < s.total());
        }
        if (s.cancel_from != std.math.maxInt(u16)) {
            try std.testing.expect(s.cancel_from >= s.windup + s.active);
            try std.testing.expect(s.cancel_from < s.total());
        }
        // blade moves cost stamina, spells mana (the howl costs wolf time, `Game`)
        if (s.cast != .none) try std.testing.expect(s.stamina == 0);
        if (s.cast == .bolt or s.cast == .nova) try std.testing.expect(s.mana > 0);
    };
    // a whiffed parry is punished in full, a riposte never needs a cancel
    try std.testing.expectEqual(@as(?Move, null), spec(.rusty, .parry).chain);
    try std.testing.expect(spec(.rusty, .riposte).invulnerable);
    try std.testing.expect(charge_min < charge_full and charge_full < charge_max);
    for (std.enums.values(Weapon)) |w| try std.testing.expect(spec(w, .light1).windup < charge_min);
}

test "heavier moves wind up and recover longer and hit harder" {
    for (std.enums.values(Weapon)) |w| {
        const l = spec(w, .light1);
        const h = spec(w, .heavy);
        const c = spec(w, .charged);
        try std.testing.expect(l.windup < h.windup and l.recover < h.recover);
        try std.testing.expect(l.damage <= h.damage and h.damage < c.damage);
        try std.testing.expect(h.reach <= c.reach and h.stamina < c.stamina);
    }
}

test "the wolf: quick claws, its spell key howls, more stamina for less" {
    const w = spec(.wolf, .light1);
    try std.testing.expect(w.total() < spec(.rusty, .light1).total());
    try std.testing.expectEqual(@as(?Move, .howl), spec(.wolf, .light1).spell);
    try std.testing.expectEqual(@as(?Move, .howl), spec(.wolf, .light3).spell);
    try std.testing.expectEqual(Cast.howl, spec(.wolf, .howl).cast);
    try std.testing.expect(spec(.wolf, .heavy).step > spec(.rusty, .heavy).step);
}

test "weapons: the greatsword slow, wide and armored, the saber quick and good on robots" {
    const r = spec(.rusty, .light1);
    const g = spec(.great, .light1);
    const s = spec(.saber, .light1);
    try std.testing.expect(g.windup > r.windup and g.reach > r.reach and g.damage > r.damage);
    try std.testing.expect(s.total() < r.total() and s.stamina < r.stamina);
    try std.testing.expect(g.armor and !r.armor and !s.armor);
    try std.testing.expect(!spec(.great, .parry).armor);
    try std.testing.expectEqual(@as(u8, 1), robot_bonus(.saber));
}

test "spells chain bolt, bolt, nova; a finisher goes straight to the nova" {
    for (std.enums.values(Weapon)[0..weapons]) |w| {
        try std.testing.expectEqual(@as(?Move, .bolt2), spec(w, .bolt1).spell);
        try std.testing.expectEqual(@as(?Move, .nova), spec(w, .bolt2).spell);
        try std.testing.expectEqual(@as(?Move, .bolt1), spec(w, .light1).spell);
        try std.testing.expectEqual(@as(?Move, .nova), spec(w, .light3).spell);
        try std.testing.expectEqual(@as(?Move, .light1), spec(w, .nova).chain);
        try std.testing.expectEqual(@as(?Move, null), spec(w, .riposte).spell);
    }
}

test "swing phases follow the move's own timing" {
    const s = spec(.rusty, .light1);
    try std.testing.expectEqual(@as(u32, 0), phase(s, 0));
    try std.testing.expectEqual(@as(u32, 1), phase(s, s.windup));
    try std.testing.expectEqual(@as(u32, 2), phase(s, s.windup + s.active / 2));
    try std.testing.expectEqual(@as(u32, 3), phase(s, s.windup + s.active));
    try std.testing.expectEqual(@as(u32, 4), phase(s, s.total() - 1));
}
