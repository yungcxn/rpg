// the player's moves as data, in ticks at 60 per second: wind up, active (the blade is out,
// the parry window is open, a spell goes off), recover. `chain_from`: a buffered attack
// starts the next move from this tick on (`chain` for the light key, `spell` for the spell
// key); `cancel_from`: a buffered roll or parry cuts the recovery from here. heavier moves
// wind up longer and recover longer. a weapon class is the archetype (the plain sword's
// moves, spells in every one) with the class's deltas, flattened at comptime.
const std = @import("std");

// the classes the human swaps through (the first `weapons`), then the forms' own
pub const Weapon = enum(u8) { rusty, great, saber, claws };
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

// the body a move shows (Player.poses): the blade arcs, a parry and a cast holding their wind
// up, the beast's claws, pounce and howl
pub const Motion = enum(u8) { swing, back, chop, thrust, guard, cast, claw, pounce, howl };

pub const Spec = struct {
    windup: u16,
    active: u16,
    recover: u16,
    motion: Motion,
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
    chain_from: u16 = never,
    cancel_from: u16 = never,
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

const never = std.math.maxInt(u16);
const Table = std.enums.EnumArray(Move, Spec);

// a weapon class: its moves, the spell key's move from a free stance or after a blade move
// (`finale` after a finisher), armor while its blade comes, extra robot hp a blade hit takes
pub const Class = struct {
    moves: Table = archetype,
    spell: Move = .bolt1,
    finale: Move = .nova,
    armor: bool = false,
    robot_bonus: u8 = 0,
};

pub fn spec(w: Weapon, m: Move) Spec {
    return classes.get(w).moves.get(m);
}

pub const classes = std.enums.EnumArray(Weapon, Class).init(.{
    .rusty = class(.{}, .{}),
    .great = class(.{ .armor = true }, great),
    .saber = class(.{ .robot_bonus = 1 }, saber),
    .claws = class(.{ .spell = .howl, .finale = .howl }, claws),
});

// `c` with its `deltas` (per move, the fields that differ) over its moves, the spell key
// links and armor on its blade moves; every move's windows checked
fn class(comptime c: Class, comptime deltas: anytype) Class {
    var out = c;
    for (std.meta.fieldNames(@TypeOf(deltas))) |move| {
        const d = @field(deltas, move);
        const s = out.moves.getPtr(@field(Move, move));
        for (std.meta.fieldNames(@TypeOf(d))) |field| @field(s, field) = @field(d, field);
    }
    for (std.enums.values(Move)) |m| {
        const s = out.moves.getPtr(m);
        if (s.blade() and m != .riposte) {
            const finisher = m == .light3 or m == .heavy or m == .charged;
            s.spell = if (finisher) c.finale else c.spell;
            if (s.chain_from == never) s.chain_from = s.cancel_from;
            s.armor = c.armor;
        }
        if (s.damage > max_damage) @compileError(@tagName(m) ++ ": past max_damage");
        if ((s.chain != null or s.spell != null) and !after_blade(s.*, s.chain_from))
            @compileError(@tagName(m) ++ ": its chain opens outside it or with the blade out");
        if (s.cancel_from != never and !after_blade(s.*, s.cancel_from))
            @compileError(@tagName(m) ++ ": its cancel opens outside it or with the blade out");
        // blade moves cost stamina, spells mana (the howl costs wolf time, `Game`)
        if (s.cast != .none and s.stamina != 0)
            @compileError(@tagName(m) ++ ": a cast for stamina");
        if ((s.cast == .bolt or s.cast == .nova) and s.mana <= 0)
            @compileError(@tagName(m) ++ ": a spell for free");
    }
    return out;
}

fn after_blade(s: Spec, tick: u16) bool {
    return tick >= s.windup + s.active and tick < s.total();
}

// spells, the same with every weapon: bolts fly straight, the third spell in a row is a
// burst around the player; the light key in their chain window goes back to the blade
const bolt1: Spec = .{
    .windup = 6,
    .active = 2,
    .recover = 14,
    .motion = .cast,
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
    .motion = .cast,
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
    .motion = .howl,
    .cast = .howl,
    .chain = .light1,
    .chain_from = 14,
    .cancel_from = 20,
};
const nova: Spec = .{
    .windup = 12,
    .active = 4,
    .recover = 22,
    .motion = .cast,
    .damage = 2,
    .mana = 40,
    .cast = .nova,
    .chain = .light1,
    .chain_from = 16,
    .cancel_from = 24,
};

// the plain sword (the rusty blade): the chains, damage and motions every class starts from
const archetype = Table.init(.{
    .light1 = .{
        .windup = 5,
        .active = 6,
        .recover = 12,
        .motion = .swing,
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
        .motion = .back,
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
        .motion = .chop,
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
        .motion = .chop,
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
    .charge = .{ .windup = charge_max, .active = 0, .recover = 0, .motion = .chop },
    .charged = .{
        .windup = 14,
        .active = 8,
        .recover = 22,
        .motion = .chop,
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
        .motion = .back,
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
        .motion = .thrust,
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
        .motion = .thrust,
        .damage = max_damage,
        .reach = 20,
        .step = 0.3,
        .invulnerable = true,
    },
    // the parry window is the active part; a missed parry recovers in full (no cancel)
    .parry = .{ .windup = 1, .active = 8, .recover = 18, .motion = .guard, .stamina = 15 },
    .bolt1 = bolt1,
    .bolt2 = bolt2,
    .nova = nova,
    .howl = howl,
});

// slow and wide, hits hard, armored while the blade comes
const great = .{
    .light1 = .{
        .windup = 10,
        .active = 7,
        .recover = 18,
        .damage = 2,
        .reach = 26,
        .sweep = 36,
        .step = 0.8,
        .stamina = 30,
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
        .chain_from = 30,
        .cancel_from = 36,
    },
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
        .chain_from = 19,
        .cancel_from = 28,
    },
    .riposte = .{ .windup = 14, .active = 7, .recover = 24, .reach = 24 },
    .parry = .{ .windup = 2, .recover = 22 },
};

// the werewolf: claws (swipe, swipe, maul), a long pounce for heavy and charged, quick and
// cheap; no parry (its form cannot) and no mana spells, the howl instead
const claws = .{
    .light1 = .{
        .windup = 3,
        .active = 5,
        .recover = 8,
        .motion = .claw,
        .sweep = 28,
        .step = 1.0,
        .stamina = 12,
        .chain_from = 8,
        .cancel_from = 10,
    },
    .light2 = .{
        .windup = 3,
        .active = 5,
        .recover = 8,
        .motion = .claw,
        .sweep = 28,
        .step = 1.0,
        .stamina = 12,
        .chain_from = 8,
        .cancel_from = 10,
    },
    .light3 = .{
        .windup = 6,
        .active = 6,
        .recover = 14,
        .motion = .claw,
        .reach = 20,
        .sweep = 32,
        .step = 1.4,
        .stamina = 18,
        .chain_from = 12,
        .cancel_from = 16,
    },
    .heavy = .{
        .windup = 10,
        .active = 10,
        .recover = 16,
        .motion = .pounce,
        .reach = 20,
        .sweep = 28,
        .step = 3.0,
        .stamina = 25,
        .chain_from = 20,
        .cancel_from = 24,
    },
    .charge = .{ .motion = .pounce },
    .charged = .{
        .windup = 10,
        .active = 12,
        .recover = 18,
        .motion = .pounce,
        .reach = 24,
        .sweep = 32,
        .step = 3.6,
        .stamina = 35,
    },
    .roll_attack = .{
        .windup = 2,
        .active = 5,
        .recover = 10,
        .motion = .claw,
        .sweep = 22,
        .step = 1.8,
        .stamina = 12,
        .chain_from = 7,
        .cancel_from = 11,
    },
    .sprint_attack = .{
        .windup = 4,
        .active = 8,
        .recover = 12,
        .motion = .claw,
        .sweep = 26,
        .step = 2.8,
        .stamina = 18,
        .chain_from = 12,
        .cancel_from = 16,
    },
    .riposte = .{ .windup = 8, .active = 6, .recover = 16, .motion = .claw, .reach = 18 },
};

// the relic: quick and light, more against robots (`robot_bonus`), it glows
const saber = .{
    .light1 = .{
        .windup = 3,
        .active = 5,
        .recover = 9,
        .reach = 20,
        .step = 0.6,
        .stamina = 15,
        .chain_from = 8,
        .cancel_from = 11,
    },
    .light2 = .{
        .windup = 3,
        .active = 5,
        .recover = 9,
        .reach = 20,
        .step = 0.6,
        .stamina = 15,
        .chain_from = 8,
        .cancel_from = 11,
    },
    .light3 = .{
        .windup = 5,
        .active = 6,
        .recover = 14,
        .stamina = 20,
        .chain_from = 11,
        .cancel_from = 16,
    },
    .heavy = .{
        .windup = 10,
        .active = 6,
        .recover = 16,
        .reach = 24,
        .stamina = 25,
        .chain_from = 16,
        .cancel_from = 20,
    },
    .charged = .{
        .windup = 10,
        .active = 7,
        .recover = 18,
        .reach = 28,
        .stamina = 35,
        .cancel_from = 24,
    },
    .roll_attack = .{
        .windup = 2,
        .active = 5,
        .recover = 12,
        .reach = 22,
        .step = 1.6,
        .stamina = 15,
        .chain_from = 7,
        .cancel_from = 13,
    },
    .sprint_attack = .{
        .windup = 4,
        .active = 7,
        .recover = 14,
        .reach = 24,
        .step = 2.2,
        .stamina = 25,
        .chain_from = 11,
        .cancel_from = 17,
    },
    .riposte = .{ .windup = 8, .recover = 18 },
    .parry = .{ .recover = 16 },
};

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

test "a riposte never needs a cancel, a whiffed parry is punished in full" {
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

test "the claws: quick, the spell key howls, more stamina for less, a pounce" {
    const w = spec(.claws, .light1);
    try std.testing.expect(w.total() < spec(.rusty, .light1).total());
    try std.testing.expectEqual(@as(?Move, .howl), spec(.claws, .light1).spell);
    try std.testing.expectEqual(@as(?Move, .howl), spec(.claws, .light3).spell);
    try std.testing.expectEqual(Cast.howl, spec(.claws, .howl).cast);
    try std.testing.expect(spec(.claws, .heavy).step > spec(.rusty, .heavy).step);
    for ([_]Move{ .heavy, .charge, .charged }) |m| {
        try std.testing.expectEqual(Motion.pounce, spec(.claws, m).motion);
    }
}

test "weapons: the greatsword slow, wide and armored, the saber quick and good on robots" {
    const r = spec(.rusty, .light1);
    const g = spec(.great, .light1);
    const s = spec(.saber, .light1);
    try std.testing.expect(g.windup > r.windup and g.reach > r.reach and g.damage > r.damage);
    try std.testing.expect(s.total() < r.total() and s.stamina < r.stamina);
    try std.testing.expect(g.armor and !r.armor and !s.armor);
    try std.testing.expect(!spec(.great, .parry).armor);
    try std.testing.expectEqual(@as(u8, 1), classes.get(.saber).robot_bonus);
}

test "a class takes the archetype where its deltas are silent" {
    const a = archetype.get(.light1);
    const s = spec(.saber, .light1);
    try std.testing.expectEqual(a.sweep, s.sweep);
    try std.testing.expectEqual(a.chain, s.chain);
    try std.testing.expectEqual(a.motion, s.motion);
    try std.testing.expect(s.windup != a.windup);
    for (std.enums.values(Weapon)) |w| try std.testing.expectEqual(bolt1, spec(w, .bolt1));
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
