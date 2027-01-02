//! the weapon classes: moves (the hedgecutter's with its deltas), chains, rules, blade lists

const std = @import("std");
const combat = @import("combat.zig");
const fight_weapon_hedgecutter = @import("weapon/hedgecutter.zig");
const fight_form_wolf = @import("form/wolf.zig");
const fight_form_cyborg = @import("form/cyborg.zig");
const fight_form_vampire = @import("form/vampire.zig");
const fight_form_pirate = @import("form/pirate.zig");
const fight_form_alien = @import("form/alien.zig");
const fight_form_zombie = @import("form/zombie.zig");

// null: any, in enum order
fn listed(comptime kind: ?combat.Kind, comptime in_bag: ?bool) []const combat.Weapon {
    var out: []const combat.Weapon = &.{};
    for (std.enums.values(combat.Weapon)) |weapon| {
        const about = by_weapon.getPtrConst(weapon);
        if (kind) |want_kind| if (about.kind != want_kind) continue;
        if (in_bag) |want_bag| if (about.bag != want_bag) continue;
        out = out ++ .{weapon};
    }
    return out;
}

/// every blade, first in the enum
pub const all_blades = listed(.blade, true);
pub const blades: comptime_int = all_blades.len;
/// the bag's classes: the blades, then the scrolls
pub const in_hand: comptime_int = listed(null, true).len;

pub fn is_scroll(weapon: combat.Weapon) bool {
    return by_weapon.getPtrConst(weapon).kind == .scroll;
}

pub fn spec(weapon: combat.Weapon, move: combat.Move) combat.Spec {
    // getPtrConst: EnumArray.get takes the table by value, a 3128 B copy a call
    return by_weapon.getPtrConst(weapon).moves.getPtrConst(move).*;
}

/// the move at the class's level `gain` steps over the first
pub fn spec_at(weapon: combat.Weapon, move: combat.Move, gain: u2) combat.Spec {
    const about = by_weapon.getPtrConst(weapon);
    if (gain > 0) if (about.raised) |raised| {
        return raised[@min(gain, raised.len) - 1].getPtrConst(move).*;
    };
    return about.moves.getPtrConst(move).*;
}

// the finisher; the chain starts over after it
pub fn last_light(weapon: combat.Weapon) combat.Move {
    return combat.lights[by_weapon.getPtrConst(weapon).lights - 1];
}

// the fight file of each class: its `class` flags, its `moves` over the hedgecutter's, the
// `finish` laid over the built class and its `branches` rows (fight/BranchRow.zig), in
// priority order: the first row that fits wins, none fitting means the plain chain
pub const files = std.EnumArray(combat.Weapon, type).init(.{
    .hedgecutter = fight_weapon_hedgecutter,
    .bridgebreaker = @import("weapon/bridgebreaker.zig"),
    .glowy = @import("weapon/glowy.zig"),
    .moon = @import("weapon/moon.zig"),
    .fallow = @import("weapon/fallow.zig"),
    .dreck = @import("weapon/dreck.zig"),
    .reach = @import("weapon/reach.zig"),
    .shears = @import("weapon/shears.zig"),
    .boulderhead = @import("weapon/boulderhead.zig"),
    .wellchain = @import("weapon/wellchain.zig"),
    .kittygun = @import("weapon/kittygun.zig"),
    .ebur = @import("weapon/ebur.zig"),
    .thunder = @import("weapon/thunder.zig"),
    .fire = @import("weapon/fire.zig"),
    .glove = @import("weapon/glove.zig"),
    .claws = fight_form_wolf.files.get(.claws),
    .night = fight_form_wolf.files.get(.night),
    .jaw = fight_form_wolf.files.get(.jaw),
    .tree = fight_form_wolf.files.get(.tree),
    .bone = fight_form_wolf.files.get(.bone),
    .howl = fight_form_wolf.files.get(.howl),
    .ring = fight_form_wolf.files.get(.ring),
    .talons = fight_form_vampire.talons,
    .bats = @import("form/vampire/bats.zig"),
    .vein = @import("form/vampire/vein.zig"),
    .shadow = @import("form/vampire/shadow.zig"),
    .bloodslash = @import("form/vampire/bloodslash.zig"),
    .saber = fight_form_cyborg.files.get(.saber),
    .buster = fight_form_cyborg.files.get(.buster),
    .punch = fight_form_cyborg.files.get(.punch),
    .staff = fight_form_cyborg.files.get(.staff),
    .fangs = fight_form_cyborg.files.get(.fangs),
    .iron = fight_form_cyborg.files.get(.iron),
    .wheel = fight_form_cyborg.files.get(.wheel),
    .umbrella = fight_form_cyborg.files.get(.umbrella),
    .thrower = fight_form_cyborg.files.get(.thrower),
    .pipe = fight_form_cyborg.files.get(.pipe),
    .drill = fight_form_cyborg.files.get(.drill),
    .fork = fight_form_cyborg.files.get(.fork),
    .flag = fight_form_pirate.files.get(.tricorn),
    .gun = fight_form_pirate.files.get(.bicorn),
    .anchor = fight_form_pirate.files.get(.navy),
    .cutlass = fight_form_pirate.files.get(.feather),
    .captain = fight_form_pirate.files.get(.scarf),
    .redarms = fight_form_alien.files.get(.arms),
    .mantis = fight_form_alien.files.get(.mantis),
    .lure = fight_form_alien.files.get(.lure),
    .colony = fight_form_alien.files.get(.colony),
    .plumb = fight_form_alien.files.get(.plumb),
    .shard = fight_form_alien.files.get(.shard),
    .nerve = fight_form_alien.files.get(.nerve),
    .driven = fight_form_zombie.files.get(.sword),
    .door = fight_form_zombie.files.get(.door),
    .shovel = fight_form_zombie.files.get(.shovel),
    .telly = fight_form_zombie.files.get(.telly),
    .arm = fight_form_zombie.files.get(.arm),
    .irons = fight_form_zombie.files.get(.irons),
    .gallows = fight_form_zombie.files.get(.gallows),
    .candelabra = fight_form_zombie.files.get(.candelabra),
    .plough = fight_form_zombie.files.get(.plough),
    .casket = fight_form_zombie.files.get(.casket),
});

pub const by_weapon = by_weapon: {
    @setEvalBranchQuota(1_000_000);
    var out: std.enums.EnumArray(combat.Weapon, combat.Class) = .initUndefined();
    for (std.enums.values(combat.Weapon)) |weapon| {
        const file = files.get(weapon);
        var built = file.finish(class(file.class, file.moves));
        if (@hasDecl(file, "raised")) if (@TypeOf(file.raised) != @TypeOf(null)) {
            var raised: [2]combat.Table = undefined;
            for (&raised, 0..) |*table, i| table.* = class(file.class, file.raised[i]).moves;
            const kept = raised;
            built.raised = &kept;
        };
        out.set(weapon, built);
    }
    break :by_weapon out;
};

// class identity: Glowy quickest and lightest, Bridgebreaker slowest, hardest, widest and the
// only armored blade
comptime {
    const compared = [_]combat.Move{
        .light1, .heavy, .heavy2, .charged, .roll_attack, .sprint_attack,
    };
    for (compared) |move| {
        const light = spec(.glowy, move);
        const sword = spec(.hedgecutter, move);
        const heavy = spec(.bridgebreaker, move);
        const quick = light.total() < sword.total() and sword.total() < heavy.total() and
            light.recover <= sword.recover and sword.recover < heavy.recover;
        const hard = light.damage <= sword.damage and sword.damage < heavy.damage and
            light.poise <= sword.poise and sword.poise < heavy.poise;
        const order = ": Glowy, sword, Bridgebreaker unordered";
        if (!quick or !hard) @compileError(@tagName(move) ++ order);
    }

    const sword = spec(.hedgecutter, .light1);
    const heavy = spec(.bridgebreaker, .light1);
    const light = spec(.glowy, .light1);
    const wide_and_armored = heavy.reach > sword.reach and heavy.armor;
    const only_heavy_armored = !sword.armor and !light.armor;
    if (!(wide_and_armored and only_heavy_armored and light.stamina < sword.stamina))
        @compileError("light1: Bridgebreaker wide and armored, Glowy cheap");
    if (spec(.bridgebreaker, .parry).armor) @compileError("Bridgebreaker's parry is armored");
}

// `deltas`: per move, the fields that differ from the hedgecutter's
fn class(comptime base: combat.Class, comptime deltas: anytype) combat.Class {
    @setEvalBranchQuota(1_000_000);
    const fewest = if (base.keys != null) 1 else 2;
    const chain_fits = base.lights >= fewest and base.lights <= combat.lights.len;
    if (!chain_fits) @compileError("a light chain of 2 to 4");
    var out = base;
    out.moves = fight_weapon_hedgecutter.base_moves;
    // what a held key does its keys say: the sword's charge is not handed on
    if (base.keys != null) for (std.enums.values(combat.Move)) |move| {
        out.moves.getPtr(move).charges = false;
    };
    for (std.meta.fieldNames(@TypeOf(deltas))) |move_name| {
        const delta = @field(deltas, move_name);
        const move_spec = out.moves.getPtr(@field(combat.Move, move_name));
        for (std.meta.fieldNames(@TypeOf(delta))) |field| {
            if (comptime std.mem.eql(u8, field, "niche")) {
                for (std.meta.fieldNames(@TypeOf(delta.niche))) |niche_field| {
                    @field(move_spec.niche, niche_field) = @field(delta.niche, niche_field);
                }
            } else @field(move_spec, field) = @field(delta, field);
        }
    }

    const own = combat.lights[0..base.lights];
    if (!base.own_chains) for (own, 0..) |move, index| {
        out.moves.getPtr(move).chain = own[(index + 1) % own.len];
    };
    const full_momentum = combat.momentum_steps * combat.momentum_ticks;
    if (base.momentum) for (own) |move| if (out.moves.get(move).windup <= full_momentum)
        @compileError(@tagName(move) ++ ": no wind up left at full momentum");
    const last = own[own.len - 1];
    out.moves.getPtr(.riposte).damage = combat.riposte_heavies * out.moves.get(.heavy).damage;

    for (std.enums.values(combat.Move)) |move| {
        if (!base.uses(move)) continue;
        const move_spec = out.moves.getPtr(move);
        const name = @tagName(move);
        move_spec.check_units();
        if (move_spec.blade() and move != .riposte) {
            const finisher = switch (move) {
                .heavy, .heavy2, .charged, .late_heavy, .lunge, .finisher => true,
                else => move == last,
            };
            move_spec.spell = if (finisher) base.finale else base.spell;
            if (move_spec.chain_from == combat.never) move_spec.chain_from = move_spec.cancel_from;
            move_spec.armor = base.armor;
            if (move_spec.cancel_from != combat.never) {
                const blade_end = move_spec.windup + move_spec.active;
                move_spec.cancel_hit = blade_end + (move_spec.cancel_from - blade_end) / 2;
            }
            if (move_spec.poise == 0) @compileError(name ++ ": a blade that chips no poise");
        }

        const links = move_spec.chain != null or move_spec.spell != null;
        if (links and !after_blade(move_spec.*, move_spec.chain_from))
            @compileError(name ++ ": its chain opens outside it or with the blade out");
        if (move_spec.cancel_from != combat.never and !after_blade(
            move_spec.*,
            move_spec.cancel_from,
        ))
            @compileError(name ++ ": its cancel opens outside it or with the blade out");
        if (move_spec.cancel_hit != combat.never and !after_blade(
            move_spec.*,
            move_spec.cancel_hit,
        ))
            @compileError(name ++ ": its hit cancel opens outside it or with the blade out");

        // a release before `charge_full` must still be able to come out as the heavy
        const goes_off = move_spec.blade() or move_spec.cast != .none;
        if (move_spec.charges and (!goes_off or move_spec.windup >= base.charge.full))
            @compileError(name ++ ": charges with no blade or cast, or past its start");
        if (move_spec.charges and move_spec.windup == 0)
            @compileError(name ++ ": charges with no wind up to hold through");
        for ([_]?combat.Move{ move_spec.chain, move_spec.chain_heavy }) |to| {
            if (to) |target| if (!base.uses(target))
                @compileError(name ++ ": chains into " ++ @tagName(target) ++ ", not in the class");
        }

        // blade moves cost stamina, spells mana
        if (move_spec.cast != .none and move_spec.cast != .own and move_spec.stamina != 0)
            @compileError(name ++ ": a cast for stamina");
        const spell = switch (move_spec.cast) {
            .none, .own => false,
            .fork, .fork_big, .twin_balls, .fire_circle, .inferno => true,
            .strike, .strike_big, .slap, .flick, .stomp, .stomp_full => true,
        };
        if (spell and move_spec.mana == 0) @compileError(name ++ ": a spell for free");
    }

    if (base.keys) |keys| for ([_]combat.Key{ keys.light, keys.heavy }) |key| {
        const tap = key.hold_from orelse (key.tap orelse continue);
        if (key.hold != null and out.moves.get(tap).windup == 0)
            @compileError(@tagName(tap) ++ ": no wind up to hold through");
        for (key.holds) |hold| if (out.moves.get(hold.tap).windup == 0)
            @compileError(@tagName(hold.tap) ++ ": no wind up to hold through");
    };

    const opener = out.moves.get(.light1);
    const finisher_spec = out.moves.get(last);
    const chains = own.len > 1;
    const smaller = finisher_spec.total() <= opener.total() or
        finisher_spec.damage < opener.damage;
    if (chains and smaller)
        @compileError(@tagName(last) ++ ": a finisher no bigger than the opener");
    return out;
}

// a light of the class held into the charge stance
pub fn light_charges(weapon: combat.Weapon) bool {
    const about = by_weapon.getPtrConst(weapon);
    for (combat.lights[0..about.lights]) |move| {
        if (about.moves.getPtrConst(move).charges) return true;
    }
    return false;
}

fn after_blade(move_spec: combat.Spec, tick: u16) bool {
    return tick >= move_spec.windup + move_spec.active and tick < move_spec.total();
}

test "a riposte never needs a cancel, a whiffed parry is punished in full" {
    try std.testing.expectEqual(@as(?combat.Move, null), spec(.hedgecutter, .parry).chain);
    try std.testing.expect(spec(.hedgecutter, .riposte).invulnerable);
    for (std.enums.values(combat.Weapon)) |w| {
        const charge = by_weapon.getPtrConst(w).charge;
        try std.testing.expect(charge.min < charge.full and charge.full < charge.max);
        const held = light_charges(w) and !is_scroll(w);
        if (held) try std.testing.expect(spec(w, .light1).windup < combat.charge_min);
    }
}

test "heavier moves wind up and recover longer, hit harder and chip more poise" {
    for (std.enums.values(combat.Weapon)) |weapon| {
        if (is_scroll(weapon) or by_weapon.get(weapon).keys != null) continue;
        const light = spec(weapon, .light1);
        const heavy = spec(weapon, .heavy);
        const charged = spec(weapon, .charged);
        try std.testing.expect(light.windup < heavy.windup and light.recover < heavy.recover);
        try std.testing.expect(light.damage <= heavy.damage and light.poise < heavy.poise);
        try std.testing.expectEqual(heavy.poise, spec(weapon, .heavy2).poise);
        // the vampire's sets pay their holds in mana or blood, not in stamina
        if (!light_charges(weapon) or light.cast == .own) continue;
        // Reach's held heavy gathers a herd alive instead of felling it
        try std.testing.expect(heavy.damage < charged.damage or weapon == .reach);
        try std.testing.expect(heavy.poise < charged.poise);
        try std.testing.expect(heavy.reach <= @max(charged.reach, charged.niche.area));
        try std.testing.expect(heavy.stamina < charged.stamina);
    }
}

test "light chains per class: Glowy 4, sword 3, Bridgebreaker 3, the last one starts over" {
    const t = std.testing;
    // 0: a cyborg arm, its chain is its own file's
    const want = std.enums.EnumArray(combat.Weapon, u8).initDefault(0, .{
        .hedgecutter = 3,
        .bridgebreaker = 3,
        .glowy = 4,
        .moon = 3,
        .fallow = 3,
        .dreck = 3,
        .thunder = 3,
        .fire = 2,
        .glove = 3,
        .talons = 3,
        .bats = 2,
        .vein = 2,
        .shadow = 2,
        .bloodslash = 3,
        .reach = 3,
        .shears = 4,
        .boulderhead = 2,
        .wellchain = 3,
        .kittygun = 3,
        .ebur = 3,
    });
    for (std.enums.values(combat.Weapon)) |weapon| {
        const count = want.get(weapon);
        try t.expectEqual(count == 0, by_weapon.get(weapon).keys != null);
        if (count == 0) continue;
        try t.expectEqual(combat.lights[count - 1], last_light(weapon));
        for (combat.lights[0..count], 0..) |m, k| {
            // the Bridgebreaker lies there: taken up and round again is a blow of its own
            const first: combat.Move = if (weapon == .bridgebreaker) .late_light else .light1;
            const next = if (k + 1 == count) first else combat.lights[k + 1];
            try t.expectEqual(@as(?combat.Move, next), spec(weapon, m).chain);
            const about = by_weapon.get(weapon);
            const finale: ?combat.Move = if (k + 1 == count) about.finale else about.spell;
            try t.expectEqual(finale, spec(weapon, m).spell);
        }
        const finisher_spec = spec(weapon, last_light(weapon));
        try t.expect(finisher_spec.total() > spec(weapon, .light1).total());
        try t.expect(finisher_spec.damage >= spec(weapon, .light1).damage);
    }
}

test "a heavy chains into the second heavy and back; the light key goes to the opener" {
    for (std.enums.values(combat.Weapon)) |w| {
        if (is_scroll(w) or by_weapon.get(w).keys != null) continue;
        try std.testing.expectEqual(combat.Move.heavy2, spec(w, .heavy).chain_heavy);
        // the Bridgebreaker goes on end over end, a light sweeps it out of its trench
        const over = w == .bridgebreaker;
        const heavy: combat.Move = if (over) .heavy2 else .heavy;
        const light: combat.Move = if (over) .finisher else .light1;
        try std.testing.expectEqual(heavy, spec(w, .heavy2).chain_heavy);
        try std.testing.expectEqual(light, spec(w, .heavy2).chain);
    }
}

test "a riposte deals three of the class's heavies, untouchable and free" {
    for (std.enums.values(combat.Weapon)) |w| {
        const riposte = spec(w, .riposte);
        try std.testing.expectEqual(
            combat.riposte_heavies * spec(w, .heavy).damage,
            riposte.damage,
        );
        try std.testing.expect(riposte.invulnerable);
        try std.testing.expect(riposte.stamina == 0);
        // the saber's system strikes with it, bite by bite
        try std.testing.expect(riposte.blade() or riposte.cast == .own);
    }
    try std.testing.expectEqual(@as(u16, 60), spec(.hedgecutter, .riposte).damage);
    try std.testing.expectEqual(@as(u16, 90), spec(.bridgebreaker, .riposte).damage);
}

test "a class takes the hedgecutter's base moves where its deltas are silent" {
    const base = fight_weapon_hedgecutter.base_moves.get(.light1);
    const glowy_light = spec(.glowy, .light1);
    try std.testing.expectEqual(base.sweep, glowy_light.sweep);
    try std.testing.expectEqual(base.poise, glowy_light.poise);
    try std.testing.expectEqual(base.motion, glowy_light.motion);
    try std.testing.expect(glowy_light.windup != base.windup);
}

test "spells only from scrolls: the attack keys cast, blades have no spell link" {
    const t = std.testing;
    for (std.enums.values(combat.Weapon)[0..blades]) |w| {
        try t.expect(!is_scroll(w));
        for (std.enums.values(combat.Move)) |m| try t.expectEqual(
            @as(?combat.Move, null),
            spec(w, m).spell,
        );
    }
    try t.expectEqual([3]combat.Cast{ .fork, .fork, .fork_big }, [3]combat.Cast{
        spec(.thunder, .light1).cast, spec(.thunder, .light2).cast, spec(.thunder, .light3).cast,
    });
    try t.expectEqual(combat.Cast.strike, spec(.thunder, .heavy).cast);
    try t.expectEqual(combat.Cast.strike_big, spec(.thunder, .charged).cast);
    try t.expectEqual([2]combat.Cast{ .twin_balls, .twin_balls }, [2]combat.Cast{
        spec(.fire, .light1).cast, spec(.fire, .light2).cast,
    });
    try t.expect(spec(.fire, .light1).charges and spec(.thunder, .heavy).charges);
    try t.expectEqual(combat.Cast.fire_circle, spec(.fire, .heavy).cast);
    try t.expectEqual(combat.Cast.inferno, spec(.fire, .charged).cast);
    try t.expect(spec(.fire, .light2).damage > spec(.fire, .light1).damage);
    for ([_]combat.Weapon{ .thunder, .fire }) |w| {
        try t.expect(is_scroll(w));
        try t.expect(@backingInt(w) >= blades);
        try t.expect(@backingInt(w) < in_hand);
        try t.expectEqual(@as(?combat.Move, .light1), spec(w, last_light(w)).chain);
        for (combat.lights[0..by_weapon.get(w).lights]) |m| {
            const move_spec = spec(w, m);
            try t.expect(move_spec.cast != .none and move_spec.mana > 0);
            try t.expect(move_spec.stamina == 0 and !move_spec.blade());
            try t.expectEqual(@as(?combat.Move, null), move_spec.spell);
        }
        try t.expect(spec(w, .heavy).cast == .strike or spec(w, .heavy).cast == .fire_circle);
    }
    try t.expectEqual(@import("weapon/thunder.zig").bolt_poise, spec(.thunder, .light2).poise);
}

test "the bag holds the blades, then the scrolls, first in the enum; the forms' own after" {
    for (std.enums.values(combat.Weapon), 0..) |weapon, i| {
        const about = by_weapon.get(weapon);
        try std.testing.expectEqual(i < in_hand, about.bag);
        try std.testing.expectEqual(i < blades, about.bag and about.kind == .blade);
    }
}

test "swing phases follow the move's own timing" {
    const move_spec = spec(.hedgecutter, .light1);
    try std.testing.expectEqual(@as(u32, 0), combat.phase(move_spec, 0));
    try std.testing.expectEqual(@as(u32, 1), combat.phase(move_spec, move_spec.windup));
    const contact = move_spec.windup + move_spec.active / 2;
    try std.testing.expectEqual(@as(u32, 2), combat.phase(move_spec, contact));
    try std.testing.expectEqual(
        @as(u32, 3),
        combat.phase(move_spec, move_spec.windup + move_spec.active),
    );
    try std.testing.expectEqual(@as(u32, 4), combat.phase(move_spec, move_spec.total() - 1));
}
