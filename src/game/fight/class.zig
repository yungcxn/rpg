//! the weapon classes: moves (the hedgecutter's with its deltas), chains, rules, blade lists

const std = @import("std");
const combat = @import("combat.zig");
const weapon_hedgecutter = @import("weapon/hedgecutter.zig");
const form_wolf = @import("form/wolf.zig");
const form_leopard = @import("form/leopard.zig");
const form_cyborg = @import("form/cyborg.zig");

// null: any, in enum order
fn listed(comptime kind: ?combat.Kind, comptime in_bag: ?bool) []const combat.Weapon {
    var out: []const combat.Weapon = &.{};
    for (std.enums.values(combat.Weapon)) |weapon| {
        const about = by_weapon.get(weapon);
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
    // FIXME perf: EnumArray.get and std bit_set .isSet take self by value: every class.spec()
    //   (Player.spec, 108 call sites, not inlined) copies the 3128 B moves table (release: mov
    //   edx,0xc38; call memcpy); the player's look alone makes ~30-60 spec() a frame in attack mode
    //   (FIXME at player/look.zig sprite_at), so the copy is ~40-100 times a frame plus tick
    //   fix: `.moves.getPtrConst(move).*` here (one line fixes every caller); then sweep the tree
    //   for getPtrConst (or `comptime table.get(.key)` for a constant key) at every big table read:
    //   release copies: player/look.zig attack_body bodies.get (2117 B a strip), class.zig
    //   light_charges (3128 B, up to 4 a move start), Game.zig `kit.strike.get(move)` and
    //   Shears.zig (408 B), input/pad.zig (FIXME there); debug copies (the user's dev build;
    //   release folds them): player/look.zig draws_own_blade `by_weapon.get(..)` (69784 B table,
    //   ~219 KB copied a call, 2.6-3.6 us every frame; probe/micro-fight/fight/bigget.zig),
    //   fight/Edge.zig get sites and next_light(about: combat.Class) by value (take `lights: u8`),
    //   system/weapon.zig and system/fight/hit.zig by_weapon reads, hit.zig sounds_of (3608 B x3)
    //   and swing_of (3212 B x3), engine/particle.zig motion.get (1440 B x2 a particle a tick),
    //   fx/particle.zig specs.get (2880 B x2 a particle a frame), system/world/listener.zig and
    //   mob_turn `table.get(.banger)` (2688 B a tick), Status.zig affinity and mob/cue.zig (352 B
    //   KindRow), mob/tripod.zig lens_px, view/ui/hud.zig and system/fx/particle.zig tables,
    //   skilltree/node.zig info (715 B a node) and spot.zig spots.get (1512 B), item catalog
    //   table.get (364 B; one `catalog.info(id) *const Info` for Inventory.zig, Game.zig ring and
    //   menus.zig), input/control.zig bindings.get (20 x 320 B a tick: a comptime flat key list
    //   drops the loop), view/ui/keycap caps, Hedgecutter.zig walls, and comptime keys passed at
    //   run time (`comptime fight_class.spec(.fire, .heavy)` in Fire, Thunder, Wellchain, Kittygun,
    //   Glowy); every `for (array_field)` by value: Boulderhead.zig spikes, view/fight/numbers.zig
    //   (FIXME there), view/fight/boulderhead.zig (384 B a frame); take `*const Spec` and
    //   `&...look` where a callee only reads (Player.zig stuck_in, next_move, carry_on, hop_back,
    //   reach_box, the Spec methods); a style lint line could catch new ones
    //   gain: release ~0.5-4 us an attack tick plus frame; debug ~5-20 us a frame (the 69 KB table
    //   alone ~3 us); perf stat instructions on an attack replay
    return by_weapon.getPtrConst(weapon).moves.get(move);
}

// the finisher; the chain starts over after it
pub fn last_light(weapon: combat.Weapon) combat.Move {
    return combat.lights[by_weapon.getPtrConst(weapon).lights - 1];
}

// the fight file of each class: its `class` flags, its `moves` over the hedgecutter's, the
// `finish` laid over the built class and its `branches` rows (fight/BranchRow.zig), in
// priority order: the first row that fits wins, none fitting means the plain chain
pub const files = std.EnumArray(combat.Weapon, type).init(.{
    .hedgecutter = weapon_hedgecutter,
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
    .claws = form_wolf.claws,
    .strikes = form_leopard.strikes,
    .beam_blue = form_cyborg.beam_blue,
    .beam_red = form_cyborg.beam_red,
    .beam_green = form_cyborg.beam_green,
    .cannon = form_cyborg.cannon,
    .punch = form_cyborg.punch,
});

pub const by_weapon = by_weapon: {
    var out: std.enums.EnumArray(combat.Weapon, combat.Class) = .initUndefined();
    for (std.enums.values(combat.Weapon)) |weapon| {
        const file = files.get(weapon);
        out.set(weapon, file.finish(class(file.class, file.moves)));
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
    @setEvalBranchQuota(40_000);
    const chain_fits = base.lights >= 2 and base.lights <= combat.lights.len;
    if (!chain_fits) @compileError("a light chain of 2 to 4");
    var out = base;
    out.moves = weapon_hedgecutter.base_moves;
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
    for (own, 0..) |move, index| out.moves.getPtr(move).chain = own[(index + 1) % own.len];
    const full_momentum = combat.momentum_steps * combat.momentum_ticks;
    if (base.momentum) for (own) |move| if (out.moves.get(move).windup <= full_momentum)
        @compileError(@tagName(move) ++ ": no wind up left at full momentum");
    const last = own[own.len - 1];
    out.moves.getPtr(.riposte).damage = combat.riposte_heavies * out.moves.get(.heavy).damage;

    for (std.enums.values(combat.Move)) |move| {
        if (!base.uses(move)) continue;
        const move_spec = out.moves.getPtr(move);
        const name = @tagName(move);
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

        // blade moves cost stamina, spells mana (the howl costs wolf time, `Game`)
        if (move_spec.cast != .none and move_spec.stamina != 0)
            @compileError(name ++ ": a cast for stamina");
        const spell = switch (move_spec.cast) {
            .none, .howl, .shot => false,
            .fork, .fork_big, .twin_balls, .fire_circle, .inferno => true,
            .strike, .strike_big, .slap, .flick, .stomp, .stomp_full => true,
        };
        if (spell and move_spec.mana <= 0) @compileError(name ++ ": a spell for free");
    }

    const opener = out.moves.get(.light1);
    const finisher_spec = out.moves.get(last);
    if (finisher_spec.total() <= opener.total() or finisher_spec.damage < opener.damage)
        @compileError(@tagName(last) ++ ": a finisher no bigger than the opener");
    return out;
}

// a light of the class held into the charge stance
pub fn light_charges(weapon: combat.Weapon) bool {
    const about = by_weapon.getPtrConst(weapon);
    for (combat.lights[0..about.lights]) |move| if (about.moves.get(move).charges) return true;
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
        if (!is_scroll(w)) try std.testing.expect(spec(w, .light1).windup < combat.charge_min);
    }
}

test "heavier moves wind up and recover longer, hit harder and chip more poise" {
    for (std.enums.values(combat.Weapon)) |weapon| {
        if (is_scroll(weapon) or by_weapon.get(weapon).released) continue;
        const light = spec(weapon, .light1);
        const heavy = spec(weapon, .heavy);
        const charged = spec(weapon, .charged);
        try std.testing.expect(light.windup < heavy.windup and light.recover < heavy.recover);
        try std.testing.expect(light.damage <= heavy.damage and light.poise < heavy.poise);
        try std.testing.expectEqual(heavy.poise, spec(weapon, .heavy2).poise);
        if (!light_charges(weapon)) continue;
        // Reach's held heavy gathers a herd alive instead of felling it
        try std.testing.expect(heavy.damage < charged.damage or weapon == .reach);
        try std.testing.expect(heavy.poise < charged.poise);
        try std.testing.expect(heavy.reach <= @max(charged.reach, charged.niche.area));
        try std.testing.expect(heavy.stamina < charged.stamina);
    }
}

test "light chains per class: Glowy 4, sword 3, Bridgebreaker 2, the last one starts over" {
    const t = std.testing;
    const want = std.enums.EnumArray(combat.Weapon, u8).init(.{
        .hedgecutter = 3,
        .bridgebreaker = 2,
        .glowy = 4,
        .moon = 2,
        .fallow = 3,
        .dreck = 4,
        .thunder = 3,
        .fire = 2,
        .glove = 3,
        .claws = 3,
        .strikes = 3,
        .beam_blue = 2,
        .beam_red = 2,
        .beam_green = 2,
        .cannon = 3,
        .punch = 3,
        .reach = 3,
        .shears = 4,
        .boulderhead = 2,
        .wellchain = 3,
        .kittygun = 3,
        .ebur = 3,
    });
    for (std.enums.values(combat.Weapon)) |weapon| {
        const count = want.get(weapon);
        try t.expectEqual(combat.lights[count - 1], last_light(weapon));
        for (combat.lights[0..count], 0..) |m, k| {
            const next = if (k + 1 == count) combat.Move.light1 else combat.lights[k + 1];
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
        if (is_scroll(w)) continue;
        try std.testing.expectEqual(combat.Move.heavy2, spec(w, .heavy).chain_heavy);
        try std.testing.expectEqual(combat.Move.heavy, spec(w, .heavy2).chain_heavy);
        try std.testing.expectEqual(@as(?combat.Move, .light1), spec(w, .heavy2).chain);
        try std.testing.expectEqual(spec(w, .heavy).motion == .pounce, w == .claws);
        try std.testing.expectEqual(spec(w, .heavy2).motion == .pounce, w == .claws);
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
        try std.testing.expect(riposte.blade());
    }
    try std.testing.expectEqual(@as(u16, 60), spec(.hedgecutter, .riposte).damage);
    try std.testing.expectEqual(@as(u16, 90), spec(.bridgebreaker, .riposte).damage);
}

test "the claws: quick, the spell key howls, more stamina for less, a pounce" {
    const claw = spec(.claws, .light1);
    try std.testing.expect(claw.total() < spec(.hedgecutter, .light1).total());
    try std.testing.expectEqual(@as(?combat.Move, .howl), spec(.claws, .light1).spell);
    try std.testing.expectEqual(@as(?combat.Move, .howl), spec(.claws, .light3).spell);
    try std.testing.expectEqual(combat.Cast.howl, spec(.claws, .howl).cast);
    try std.testing.expect(spec(.claws, .heavy).step > spec(.hedgecutter, .heavy).step);
    for ([_]combat.Move{ .heavy, .charge, .charged }) |m| {
        try std.testing.expectEqual(combat.Motion.pounce, spec(.claws, m).motion);
    }
}

test "a class takes the hedgecutter's base moves where its deltas are silent" {
    const base = weapon_hedgecutter.base_moves.get(.light1);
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
