//! the player's moves as data in ticks: wind up, active, recover, chains and weapon classes

const std = @import("std");
const hedgecutter = @import("weapons/hedgecutter.zig");
const bridgebreaker = @import("weapons/bridgebreaker.zig");
const glowy = @import("weapons/glowy.zig");
const dreck = @import("weapons/dreck.zig");
const fallow = @import("weapons/fallow.zig");
const thunder = @import("weapons/thunder.zig");
const fire = @import("weapons/fire.zig");
const wolf = @import("forms/wolf.zig");
const reach = @import("weapons/reach.zig");
const shears = @import("weapons/shears.zig");
const boulderhead = @import("weapons/boulderhead.zig");
const wellchain = @import("weapons/wellchain.zig");

const Edge = @import("Edge.zig");
const leopard = @import("forms/leopard.zig");
const cyborg = @import("forms/cyborg.zig");
const engine = @import("engine");

// the classes the human's right hand cycles: the blades (the first `blades`, always owned),
// the scrolls (found, `in_hand` in all), then the forms' own, then the found classes not yet
// in the bag (after the others so no index the bag, the hud or the blade art keep shifts)
// the classes in order; a class's kind and whether the bag holds it (Class) derive every list
// below, and its blade art row comes by name (view: player/look.zig)
pub const Weapon = enum(u8) {
    hedgecutter,
    bridgebreaker,
    glowy,
    moon,
    fallow,
    dreck,
    reach,
    shears,
    boulderhead,
    wellchain,
    thunder,
    fire,
    claws,
    strikes,
    beam_blue,
    beam_red,
    beam_green,
    cannon,
    punch,
};
pub const Arms = std.EnumSet(Weapon);

/// what a class is in the hands: a blade with its own art, a scroll that casts, a form's own
/// (the claws, the strikes), a cyborg arm
pub const Kind = enum { blade, scroll, form, arm };

// the classes of a kind, the bag's or not, in enum order
fn listed(comptime kind: ?Kind, comptime in_bag: ?bool) []const Weapon {
    var out: []const Weapon = &.{};
    for (std.enums.values(Weapon)) |weapon| {
        const about = classes.get(weapon);
        if (kind) |want_kind| if (about.kind != want_kind) continue;
        if (in_bag) |want_bag| if (about.bag != want_bag) continue;
        out = out ++ .{weapon};
    }
    return out;
}

/// every blade, first in the enum
pub const all_blades = listed(.blade, true);
pub const blades: comptime_int = all_blades.len;
/// every class the right hand can hold through the bag: the blades, then the scrolls
pub const in_hand: comptime_int = listed(null, true).len;
pub const blade_arms: Arms = .initMany(all_blades);

pub fn is_scroll(weapon: Weapon) bool {
    return classes.getPtrConst(weapon).kind == .scroll;
}

/// the right hand's slots, as many as the left hand's
pub const right_slots = 3;

// the right hand: three slots of classes the bag set (an empty one is skipped); swap goes on
// to the next filled slot
pub const Cycle = struct {
    slots: [right_slots]?Weapon = .{ .hedgecutter, .moon, null },

    pub fn holds(self: *const Cycle, weapon: Weapon) bool {
        return std.mem.indexOfScalar(?Weapon, &self.slots, weapon) != null;
    }

    // the class in the filled slot after `w`'s, round to the first; one not held: the first
    pub fn next(self: *const Cycle, weapon: Weapon) Weapon {
        const slot = std.mem.indexOfScalar(?Weapon, &self.slots, weapon) orelse right_slots - 1;
        for (1..right_slots + 1) |step| {
            if (self.slots[(slot + step) % right_slots]) |out| return out;
        }
        return weapon;
    }

    pub fn filled(self: *const Cycle) usize {
        return right_slots - std.mem.count(?Weapon, &self.slots, &.{null});
    }
};

pub const Move = enum(u8) {
    light1,
    light2,
    light3,
    light4,
    heavy,
    heavy2,
    charge,
    charged,
    roll_attack,
    sprint_attack,
    riposte,
    parry,
    howl,
    // Dreck's: held light after the chain keeps stabbing; the stuck heavy's second press rips
    flurry,
    rip,
    // Well Chain's: held light after the chain whirls on; a landed cast reels a small thing
    // in, or leaps the player to a big one (systems/weapons/Wellchain.zig)
    whirl,
    reel,
    leap,
    // Reach's: a held light levels it (the stance), then runs on through the herd; a heavy
    // body just ahead ends the run in a hop back
    level,
    ram,
    ram_hop,
    // only a branch reaches these (branches.zig)
    late_light,
    late_heavy,
    lunge,
    back_cut,
    side_cut,
    finisher,
    // Glowy's: the thrown blade caught plain, or caught into a cut (systems/weapons/Glowy.zig)
    caught,
    catch_cut,
    // the cyborg's cannon and punch let go at each charge level (fight/forms/cyborg.zig)
    level1,
    level2,
    level3,
    level4,
    level5,
};

// the light chain in order; a class uses its first `Class.lights`
pub const lights = [_]Move{ .light1, .light2, .light3, .light4 };

// the heavy key's moves: what a class's guard break opens with
pub fn is_heavy(move: Move) bool {
    return switch (move) {
        .heavy, .heavy2, .charged, .late_heavy => true,
        else => false,
    };
}

pub fn is_light(move: Move) bool {
    return switch (move) {
        .light1, .light2, .light3, .light4 => true,
        else => false,
    };
}

// how hard a landed hit feels (hit stop, shake, flash: felt in systems/fight/hits.zig), not by hp
// taken (kb/design/combat.txt playtest round 1); graze: a repeat that must not stall the hand
pub const Weight = enum(u2) { graze, light, heavy, big };

pub fn weight(move: Move) Weight {
    return switch (move) {
        .flurry => .graze,
        .light1, .light2, .light3, .light4, .late_light, .roll_attack, .sprint_attack => .light,
        .back_cut, .side_cut, .whirl, .reel, .level, .level1, .level2 => .light,
        .parry, .charge, .howl, .ram_hop, .caught => .light,
        .heavy, .heavy2, .late_heavy, .lunge, .rip, .leap, .ram, .level3, .level4 => .heavy,
        .catch_cut => .heavy,
        .charged, .riposte, .finisher, .level5 => .big,
    };
}

// what goes off when a move's active part starts, instead of a blade
pub const Cast = enum(u8) {
    none,
    fork,
    fork_big,
    howl,
    shot,
    twin_balls,
    fire_circle,
    inferno,
    strike,
    strike_big,
};

// the body a move shows (Player.poses): the blade arcs (the second heavy's wide sweep, the
// Glowy's fencing stab), a parry and a cast holding their wind up, the beast's claws, pounce
// and howl
pub const Motion = enum(u8) {
    swing,
    back,
    chop,
    thrust,
    sweep,
    stab,
    guard,
    // the scrolls' read aloud (kb/design/combat.txt magic round 3): the roll opened, read, flaring
    // as the spell leaves it; the held charge reads on
    read_fire,
    read_thunder,
    read_fire_hold,
    read_thunder_hold,
    claw,
    pounce,
    howl,
    // drawn by the class lanes; until then each borrows a Hedgecutter pose (player/Pose.zig)
    back_cut,
    turn,
    long_lunge,
    held,
    brace,
    reach_jab,
    reach_thrust,
    reach_level,
    reach_hook,
    reach_rake,
    shears_cross,
    shears_back,
    shears_snap,
    shears_shear,
    shears_run,
    boulderhead_swing,
    boulderhead_back,
    boulderhead_slam,
    boulderhead_spin,
    boulderhead_drop,
    boulderhead_brace,
    // the maul's parry: the haft held across, the stone up ahead
    boulderhead_guard,
    wellchain_lash,
    wellchain_back,
    wellchain_whirl,
    wellchain_cast,
    wellchain_reel,
    wellchain_slam,
    wellchain_leap,
    // the moon sword's own heavies: a rising two handed cleave, a broad low sweep
    cleave,
    broad_sweep,
    // Fallow's own: the low wide reap, the backhand reap, the hook, the reaping dash, the spin
    reap,
    back_reap,
    hook,
    dash,
    spin,
    // the scythe's parry: held up as the hook winds up
    fallow_guard,
    // Dreck's own: the quick shiv high and low, the backhand rip, the twist in, the smear
    shiv,
    shiv_low,
    rip_back,
    twist,
    drag,
    // Glowy's: the blade thrown off the hand, the hand catching it
    glowy_throw,
    glowy_catch,
    // the cyborg's own: the cannon's aim and recoil, the overdrive punch's lunge
    shoot,
    punch,
};

/// the move fields only some classes use: Dreck's and Reach's held and stuck moves, Reach's
/// stance, run, let go and hop back, the shock rings, the cyborg's lance
pub const Niche = struct {
    // px per tick the stick walks the body while the move runs (Well Chain's whirl)
    walk: f32 = 0,
    // px half a side of a blow that lands only around the reach's end (the slam's shock ring);
    // with no reach it lands all around the feet (the whirl); 0: the plain reach box
    area: f32 = 0,
    // the stance a held light turns into (Reach levels for its run)
    stance: Move = .charge,
    // the move a light key still held at `chain_from` goes on into (Dreck's flurry)
    held: ?Move = null,
    // the move that follows at once when the key held through a move is let go (Reach's run
    // into a thrust)
    let_go: ?Move = null,
    // the stick turns the body while the move runs; with no stick it runs on along the facing
    steers: bool = false,
    // ticks a landed blade stays stuck in the mob at its end, waiting for the heavy press that
    // rips it out (`.rip`, Dreck's twist and rip); 0: it never sticks
    stick: u16 = 0,
    // px the body dashes ahead over the active part, fast first, slowing by `ease` (the
    // cyborg's lance and punch)
    lance: f32 = 0,
    // px the body hops back out of reach once the blade is done (the spear's heavies), over
    // `hop_ticks` from `hop_wait` after its end
    back_hop: f32 = 0,
    // px per tick the body steps while the blade is out, in place of `step`, when the move
    // before it hopped back (Reach's heavy2 springs in over the hop's ground); 0: `step`
    spring: f32 = 0,
    ease: Ease = .cubic,
    // whole turns the body and blade make while the blade is out, through the facing's own
    // strip a quarter a frame (Fallow's spin); 0: the plain slash and contact
    whirls: u8 = 0,
    // px each turn a level adds to a whirl carries the body further (`whirled`)
    turn_px: f32 = 0,
};

pub const Spec = struct {
    windup: u16,
    active: u16,
    recover: u16,
    motion: Motion,
    // mob hp a hit takes (the blade, or the cast), 0: no hit (charge, parry); poise it
    // chips off the mob's bar
    damage: u16 = 0,
    poise: u8 = 0,
    // how far past the feet box the blade reaches and how wide it sweeps, px
    reach: f32 = 18,
    sweep: f32 = 26,
    // px per tick the player steps forward while the blade is out
    step: f32 = 0.5,
    stamina: f32 = 0,
    mana: f32 = 0,
    cast: Cast = .none,
    chain: ?Move = null,
    chain_heavy: Move = .heavy,
    spell: ?Move = null,
    chain_from: u16 = never,
    cancel_from: u16 = never,
    // the roll or parry cancel opens this early once the blade landed
    cancel_hit: u16 = never,
    // harm passes through the whole move
    invulnerable: bool = false,
    // a hit while the blade comes and is out does not break the move (Bridgebreaker)
    armor: bool = false,
    // the key held through the wind up turns it into the charge stance
    charges: bool = false,
    smear: engine.Strip.Smear = .baked,
    // px per tick a struck mob is pushed past its own stagger, 0: only the stagger
    knock: f32 = 0,
    // what only some classes use (Spec.niche)
    niche: Niche = .{},

    pub fn total(self: Spec) u16 {
        return self.windup + self.active + self.recover;
    }

    pub fn out(self: Spec, ticks: u32) bool {
        return ticks >= self.windup and ticks < self.windup + self.active;
    }

    /// the blade whirls round on its turns (a whirl's time out)
    pub fn whirling(self: Spec, ticks: u32) bool {
        return self.niche.whirls > 0 and self.out(ticks);
    }

    // the tick a roll or parry may cut the move
    pub fn cancel_at(self: Spec, landed: bool) u16 {
        return if (landed) @min(self.cancel_hit, self.cancel_from) else self.cancel_from;
    }

    // ticks into its hop back, null while it stands
    pub fn hopped(self: Spec, ticks: u32) ?u32 {
        const from = self.windup + self.active + hop_wait;
        if (self.niche.back_hop == 0 or ticks < from or ticks >= from + back_hop_ticks) return null;
        return ticks - from;
    }

    pub fn blade(self: Spec) bool {
        return self.damage > 0 and self.cast == .none;
    }

    // px the lance carries the body from tick `ticks` of the move to the next
    pub fn lance_step(self: Spec, ticks: u32) f32 {
        if (self.niche.lance == 0 or !self.out(ticks)) return 0;
        const tick_out: f32 = @floatFromInt(ticks - self.windup);
        const active_ticks: f32 = @floatFromInt(self.active);
        const ease = self.niche.ease;
        const carried = ease_out(ease, (tick_out + 1) / active_ticks);
        const carried_before = ease_out(ease, tick_out / active_ticks);
        return self.niche.lance * (carried - carried_before);
    }
};

pub const hop_wait = 4;
pub const back_hop_ticks = 12;

const never = std.math.maxInt(u16);
pub const Table = std.enums.EnumArray(Move, Spec);

// a weapon class: its moves, how many lights its chain has, the spell press's move from a
// free stance or after a blade move (`finale` after a finisher; only the claws' howl), armor
// while its blade comes, extra mob hp a blade hit takes; a scroll casts its spells on the
// attack keys and has no parry, riposte, charge or branch
pub const Class = struct {
    kind: Kind = .blade,
    // the bag holds it (the first six blades and the scrolls; the newer blades only by a test)
    bag: bool = false,
    moves: Table = hedgecutter.moves,
    lights: u8 = 3,
    spell: ?Move = null,
    finale: ?Move = null,
    armor: bool = false,
    mob_bonus: u16 = 0,
    casts: bool = false,
    // the specialties: mob hp a light chain landed whole adds to the next landed swing
    // (`Edge`); heavies open a tucked or braced mob in one blow
    hone: u16 = 0,
    guard_break: bool = false,
    // the attack key charges while held in any mode, its release goes off at the level the
    // hold reached (`Move.level1` on; the cyborg's cannon and punch)
    released: bool = false,
    // each light in a row comes sooner and reaches further, up to `momentum_steps`; any other
    // move or a pause drops it (Well Chain)
    momentum: bool = false,
    // a heavy class's own roll; null rolls as the form does
    roll: ?Roll = null,
};

pub const Roll = struct { ticks: u16, speed: f32, stamina: f32 };
// the heavy classes roll shorter and slower (kb/design/combat.txt roll weight)
pub const heavy_roll: Roll = .{ .ticks = 30, .speed = 2.1, .stamina = 6 };
// a roll out of a run goes further, faster, dearer; the pad lets go of its run to tap the roll,
// so a run this many ticks back still counts
pub const sprint_roll_grace = 20;
const sprint_roll_length = 1.3;
const sprint_roll_pace = 1.4;
const sprint_roll_stamina = 2;

pub fn sprinted(roll: Roll) Roll {
    const ticks: f32 = @floatFromInt(roll.ticks);
    return .{
        .ticks = @intFromFloat(@round(ticks * sprint_roll_length)),
        .speed = roll.speed * sprint_roll_pace,
        .stamina = roll.stamina + sprint_roll_stamina,
    };
}

pub const momentum_steps = 3;
pub const momentum_ticks = 1;
pub const momentum_px = 2;

// a light at `steps` of momentum: its wind up and every window after it that many ticks
// sooner, its reach further
pub fn hastened(light: Spec, steps: u2) Spec {
    const sooner: u16 = @as(u16, steps) * momentum_ticks;
    var out = light;
    out.windup -= sooner;
    out.chain_from -|= if (light.chain_from == never) 0 else sooner;
    out.cancel_from -|= if (light.cancel_from == never) 0 else sooner;
    out.cancel_hit -|= if (light.cancel_hit == never) 0 else sooner;
    out.reach += @as(f32, @floatFromInt(steps)) * momentum_px;
    return out;
}

/// a whirl `more` turns longer at the same pace, its carry `Niche.turn_px` further a turn
pub fn whirled(whirl: Spec, more: u2) Spec {
    const quarter_ticks = whirl.active / (whirl_turn_quarters * whirl.niche.whirls + 1);
    const added: u16 = @intCast(whirl_turn_quarters * more * quarter_ticks);
    const active: f32 = @floatFromInt(whirl.active);
    const carry = whirl.step * active + whirl.niche.turn_px * @as(f32, more);

    var out = whirl;
    out.niche.whirls += more;
    out.active += added;
    out.step = carry / @as(f32, @floatFromInt(out.active));
    out.cancel_from +|= if (whirl.cancel_from == never) 0 else added;
    out.cancel_hit +|= if (whirl.cancel_hit == never) 0 else added;
    out.chain_from +|= if (whirl.chain_from == never) 0 else added;
    return out;
}

test "a whirl a level longer: a turn more at the same pace, carried a turn's px further" {
    const whirl: Spec = .{
        .windup = 12,
        .active = 18,
        .recover = 22,
        .motion = .spin,
        .step = 80.0 / 18.0,
        .cancel_from = 36,
        .niche = .{ .whirls = 2, .turn_px = 20 },
    };
    try std.testing.expectEqual(whirl, whirled(whirl, 0));
    for ([_]u2{ 1, 2 }, [_]u16{ 26, 34 }, [_]f32{ 100, 120 }) |more, active, px| {
        const longer = whirled(whirl, more);
        try std.testing.expectEqual(active, longer.active);
        try std.testing.expectEqual(2 + @as(u8, more), longer.niche.whirls);
        const active_ticks: f32 = @floatFromInt(longer.active);
        try std.testing.expectApproxEqAbs(px, longer.step * active_ticks, 1e-3);
        try std.testing.expectEqual(whirl.cancel_from + active - whirl.active, longer.cancel_from);
        var turns: u32 = 0;
        for (0..longer.windup + longer.active) |k| {
            turns += @intFromBool(whirl_turn(longer, @intCast(k)) != null);
        }
        try std.testing.expectEqual(@as(u32, longer.niche.whirls), turns);
    }
}

// the lance's curves: fast first, slower after, at 1 the whole way
pub const Ease = enum(u8) { cubic, quart, expo };

pub fn ease_out(ease: Ease, progress: f32) f32 {
    const clamped = std.math.clamp(progress, 0, 1);
    return switch (ease) {
        .cubic => 1 - std.math.pow(f32, 1 - clamped, 3),
        .quart => 1 - std.math.pow(f32, 1 - clamped, 4),
        .expo => if (clamped >= 1) 1 else 1 - std.math.pow(f32, 2, -10 * clamped),
    };
}

pub fn spec(weapon: Weapon, move: Move) Spec {
    return classes.getPtrConst(weapon).moves.get(move);
}

/// `damage` a blade `gain` levels over its first deals: +10% of it a level, rounded
pub fn leveled(damage: u16, gain: u2) u16 {
    return @intCast((@as(u32, damage) * (10 + @as(u32, gain)) + 5) / 10);
}

// the last light of a class's chain: the finisher, the chain starts over after it
pub fn last_light(weapon: Weapon) Move {
    return lights[classes.getPtrConst(weapon).lights - 1];
}

pub const classes = std.enums.EnumArray(Weapon, Class).init(.{
    .hedgecutter = heavy_charges(class(.{ .hone = 10, .bag = true }, .{})),
    .bridgebreaker = heavy_charges(class(
        .{ .lights = 2, .armor = true, .guard_break = true, .bag = true, .roll = heavy_roll },
        bridgebreaker.moves,
    )),
    .glowy = heavy_charges(class(.{ .bag = true, .lights = 4 }, glowy.moves)),
    .moon = heavy_charges(
        moon_heavies(slower(class(
            .{ .lights = 2, .bag = true, .roll = heavy_roll },
            bridgebreaker.moves,
        ))),
    ),
    .fallow = heavy_charges(class(.{ .bag = true }, fallow.moves)),
    .dreck = class(.{ .lights = 4, .bag = true }, dreck.moves),
    .thunder = class(.{ .casts = true, .kind = .scroll, .bag = true }, thunder.moves),
    .fire = class(.{ .lights = 2, .casts = true, .kind = .scroll, .bag = true }, fire.moves),
    .claws = class(.{ .spell = .howl, .finale = .howl, .kind = .form }, wolf.moves),
    .strikes = class(.{ .kind = .form }, leopard.moves),
    .beam_blue = class(cyborg.beam_class, cyborg.beam_blue),
    .beam_red = class(cyborg.beam_class, cyborg.beam_red),
    .beam_green = class(cyborg.beam_class, cyborg.beam_green),
    .cannon = class(cyborg.cannon_class, cyborg.cannon),
    .punch = class(cyborg.punch_class, cyborg.punch),
    .reach = class(reach.class, reach.moves),
    .shears = heavy_charges(class(shears.class, shears.moves)),
    .boulderhead = heavy_charges(class(boulderhead.class, boulderhead.moves)),
    .wellchain = class(wellchain.class, wellchain.moves),
});

// class identity: Glowy quickest and lightest, Bridgebreaker slowest, hardest, widest and the
// only armored blade
comptime {
    for ([_]Move{ .light1, .heavy, .heavy2, .charged, .roll_attack, .sprint_attack }) |move| {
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

// a riposte deals this many of the class's heavies; a mob it leaves alive stays staggered
// this many ticks past the riposte's end, so the player acts first
pub const riposte_heavies = 3;
pub const riposte_lead = 10;

// the moon sword: Bridgebreaker's chain a quarter slower and 2 px shorter (broad, not long),
// no armor and no guard break: its mist slows, not its hits (kb/design/weapons.txt moon sword)
const moon_pace = 1.25;
const moon_shorter = 2;

// the moon sword's heavies in its own bodies: the charge and its release and the first heavy
// cleave, the second sweeps broad; the stone hangs longer overhead, lands later and carries the
// body further (the user 2026-12-08: a bigger difference, a slower hit)
// the held heavy key charges the class's charged move and a held light only swings (the user
// 2026-12-13, kb/design/combat.txt weapon key map); Reach, Well Chain, Dreck, the scrolls and
// the forms keep their own holds
fn heavy_charges(comptime base: Class) Class {
    var out = base;
    for (lights) |move| out.moves.getPtr(move).charges = false;
    const heavy = out.moves.getPtr(.heavy);
    if (heavy.windup >= charge_full) @compileError("a heavy that charges past its start");
    heavy.charges = true;
    return out;
}

fn moon_heavies(comptime base: Class) Class {
    var out = base;
    for ([_]Move{ .heavy, .charge, .charged }) |move| out.moves.getPtr(move).motion = .cleave;
    out.moves.getPtr(.heavy2).motion = .broad_sweep;
    for ([_]Move{ .heavy, .heavy2, .charged }) |move| {
        const move_spec = out.moves.getPtr(move);
        const later = move_spec.windup / 2 + move_spec.active / 4;
        move_spec.windup += move_spec.windup / 2;
        move_spec.active += move_spec.active / 4;
        move_spec.chain_from += later;
        move_spec.cancel_from += later;
        if (move_spec.cancel_hit != never) move_spec.cancel_hit += later;
        move_spec.step *= moon_carry;
    }
    return out;
}

const moon_carry = 1.5;

fn slower(comptime base: Class) Class {
    const at = struct {
        fn tick(ticks: u16) u16 {
            if (ticks == never) return never;
            return @intFromFloat(@round(@as(f32, @floatFromInt(ticks)) * moon_pace));
        }
    }.tick;
    var out = base;
    for (std.enums.values(Move)) |move| {
        const slowed = out.moves.getPtr(move);
        if (!used(base, move) or !slowed.blade()) continue;
        const blade_in = slowed.windup + slowed.active;
        const ends = blade_in + slowed.recover;
        // a first light still winds up inside a tap, before a held press turns into a charge
        const windup = at(slowed.windup);
        slowed.windup = if (move == .light1) @min(windup, charge_min - 1) else windup;
        slowed.active = at(blade_in) - slowed.windup;
        slowed.recover = at(ends) - at(blade_in);
        slowed.chain_from = at(slowed.chain_from);
        slowed.cancel_from = at(slowed.cancel_from);
        slowed.cancel_hit = at(slowed.cancel_hit);
        slowed.reach -= moon_shorter;
    }
    return out;
}

// `base` with its `deltas` (per move, the fields that differ) over its moves, its light chain,
// the riposte's damage, the spell key links and armor on its blade moves; every move in use
// checked (windows, costs, chain targets, poise), the finisher against the opener
fn class(comptime base: Class, comptime deltas: anytype) Class {
    @setEvalBranchQuota(30_000);
    if (base.lights < 2 or base.lights > lights.len) @compileError("a light chain of 2 to 4");
    var out = base;
    for (std.meta.fieldNames(@TypeOf(deltas))) |move_name| {
        const delta = @field(deltas, move_name);
        const move_spec = out.moves.getPtr(@field(Move, move_name));
        for (std.meta.fieldNames(@TypeOf(delta))) |field| {
            if (comptime std.mem.eql(u8, field, "niche")) {
                for (std.meta.fieldNames(@TypeOf(delta.niche))) |niche_field| {
                    @field(move_spec.niche, niche_field) = @field(delta.niche, niche_field);
                }
            } else @field(move_spec, field) = @field(delta, field);
        }
    }

    const own = lights[0..base.lights];
    for (own, 0..) |move, index| out.moves.getPtr(move).chain = own[(index + 1) % own.len];
    const full_momentum = momentum_steps * momentum_ticks;
    if (base.momentum) for (own) |move| if (out.moves.get(move).windup <= full_momentum)
        @compileError(@tagName(move) ++ ": no wind up left at full momentum");
    const last = own[own.len - 1];
    out.moves.getPtr(.riposte).damage = riposte_heavies * out.moves.get(.heavy).damage;

    for (std.enums.values(Move)) |move| {
        if (!used(base, move)) continue;
        const move_spec = out.moves.getPtr(move);
        const name = @tagName(move);
        if (move_spec.blade() and move != .riposte) {
            const finisher = switch (move) {
                .heavy, .heavy2, .charged, .late_heavy, .lunge, .finisher => true,
                else => move == last,
            };
            move_spec.spell = if (finisher) base.finale else base.spell;
            if (move_spec.chain_from == never) move_spec.chain_from = move_spec.cancel_from;
            move_spec.armor = base.armor;
            if (move_spec.cancel_from != never) {
                const blade_end = move_spec.windup + move_spec.active;
                move_spec.cancel_hit = blade_end + (move_spec.cancel_from - blade_end) / 2;
            }
            if (move_spec.poise == 0) @compileError(name ++ ": a blade that chips no poise");
        }

        const links = move_spec.chain != null or move_spec.spell != null;
        if (links and !after_blade(move_spec.*, move_spec.chain_from))
            @compileError(name ++ ": its chain opens outside it or with the blade out");
        if (move_spec.cancel_from != never and !after_blade(move_spec.*, move_spec.cancel_from))
            @compileError(name ++ ": its cancel opens outside it or with the blade out");
        if (move_spec.cancel_hit != never and !after_blade(move_spec.*, move_spec.cancel_hit))
            @compileError(name ++ ": its hit cancel opens outside it or with the blade out");

        // a release before `charge_full` must still be able to come out as the heavy
        const goes_off = move_spec.blade() or move_spec.cast != .none;
        if (move_spec.charges and (!goes_off or move_spec.windup >= charge_full))
            @compileError(name ++ ": charges with no blade or cast, or past its start");
        if (move_spec.charges and move_spec.windup == 0)
            @compileError(name ++ ": charges with no wind up to hold through");
        for ([_]?Move{ move_spec.chain, move_spec.chain_heavy }) |to| {
            if (to) |target| if (!used(base, target))
                @compileError(name ++ ": chains into " ++ @tagName(target) ++ ", not in the class");
        }

        // blade moves cost stamina, spells mana (the howl costs wolf time, `Game`)
        if (move_spec.cast != .none and move_spec.stamina != 0)
            @compileError(name ++ ": a cast for stamina");
        const spell = switch (move_spec.cast) {
            .none, .howl, .shot => false,
            .fork, .fork_big, .twin_balls, .fire_circle, .inferno => true,
            .strike, .strike_big => true,
        };
        if (spell and move_spec.mana <= 0) @compileError(name ++ ": a spell for free");
    }

    const opener = out.moves.get(.light1);
    const finisher_spec = out.moves.get(last);
    if (finisher_spec.total() <= opener.total() or finisher_spec.damage < opener.damage)
        @compileError(@tagName(last) ++ ": a finisher no bigger than the opener");
    return out;
}

// a light past the class's chain is never reached
fn used(comptime about: Class, move: Move) bool {
    const light_index = std.mem.indexOfScalar(Move, &lights, move) orelse return true;
    return light_index < about.lights;
}

// a light of the class held into the charge stance
pub fn charges(weapon: Weapon) bool {
    const about = classes.getPtrConst(weapon);
    for (lights[0..about.lights]) |move| if (about.moves.get(move).charges) return true;
    return false;
}

fn after_blade(move_spec: Spec, tick: u16) bool {
    return tick >= move_spec.windup + move_spec.active and tick < move_spec.total();
}

// a move the class never starts: a release with no arm, another class's own
pub const unreleased: Spec = .{ .windup = 0, .active = 0, .recover = 1, .motion = .shoot };

// a press waits this long for its move to be able to start; one made once the running move's
// blade is out waits for its chain (Player.buffer_waits)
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

pub const Press = enum(u8) { none, light, heavy, roll, parry, spell };

/// the mana a cast takes as it goes off (kb/design/combat.txt spell costs): a charged cast its
/// whole price, never the pressed one's too; putting the lit fire circle out is free
pub fn mana_price(move_spec: Spec, circle_lit: bool) f32 {
    return if (move_spec.cast == .fire_circle and circle_lit) 0 else move_spec.mana;
}
// seconds the start's mana bar takes to fill by itself from empty (a bigger vessel the same
// rate, so longer); blade hits give none
pub const mana_refill_s = 20;

// the frame of a swing: wind up, slash (first half of the blade out), contact (second
// half), follow through, recover; one that hops back holds its contact to the jump, then shows
// the hop and the landing; a whirl turns through slash, follow, recover and wind up again, a
// quarter turn each, its last quarter the slash so it runs on into the follow and recover
pub const phases = 5;
const follow_ticks = 5;
const whirl_quarters = [4]u32{ 1, 3, 4, 0 };
const whirl_turn_quarters: u32 = whirl_quarters.len;

pub fn phase(move_spec: Spec, ticks: u32) u32 {
    const slash_end = move_spec.windup + move_spec.active / 2;
    const out_end = move_spec.windup + move_spec.active;
    if (ticks < move_spec.windup) return 0;
    if (move_spec.whirling(ticks)) {
        return whirl_quarters[whirl_quarter(move_spec, ticks) % whirl_turn_quarters];
    }
    if (ticks < slash_end) return 1;
    if (ticks < out_end) return 2;
    if (move_spec.niche.back_hop > 0) {
        if (ticks < out_end + hop_wait) return 2;
        if (move_spec.hopped(ticks) != null) return 3;
        return 4;
    }
    if (ticks < out_end + follow_ticks) return 3;
    return 4;
}

// the quarter turn a whirl is on, counted from the blade coming out
fn whirl_quarter(move_spec: Spec, ticks: u32) u32 {
    const quarters = whirl_turn_quarters * move_spec.niche.whirls + 1;
    return (ticks - move_spec.windup) * quarters / move_spec.active;
}

/// the turn of a whirl that begins on this tick, past the first (that one is the move's swing);
/// null on every other tick
pub fn whirl_turn(move_spec: Spec, ticks: u32) ?u32 {
    if (!move_spec.whirling(ticks) or ticks == move_spec.windup) return null;
    const quarter = whirl_quarter(move_spec, ticks);
    const turn_starts = quarter % whirl_turn_quarters == 0 and
        whirl_quarter(move_spec, ticks - 1) != quarter;
    if (!turn_starts) return null;
    return quarter / whirl_turn_quarters;
}

test "a whirl steps a quarter turn a frame, its turns spread over the blade's time out" {
    const whirl: Spec = .{
        .windup = 4,
        .active = 9,
        .recover = 9,
        .motion = .spin,
        .niche = .{ .whirls = 2 },
    };
    var seen: [9]u32 = undefined;
    for (&seen, 0..) |*frame_phase, k| frame_phase.* = phase(whirl, @intCast(whirl.windup + k));
    try std.testing.expectEqualSlices(u32, &.{ 1, 3, 4, 0, 1, 3, 4, 0, 1 }, &seen);
    try std.testing.expectEqual(0, phase(whirl, 0));
    try std.testing.expectEqual(3, phase(whirl, whirl.windup + whirl.active));

    var turns: [2]u32 = undefined;
    var count: usize = 0;
    for (0..whirl.windup + whirl.active + 4) |k| if (whirl_turn(whirl, @intCast(k))) |turn| {
        turns[count] = turn;
        count += 1;
    };
    try std.testing.expectEqualSlices(u32, &.{ 1, 2 }, turns[0..count]);
}

test "a riposte never needs a cancel, a whiffed parry is punished in full" {
    try std.testing.expectEqual(@as(?Move, null), spec(.hedgecutter, .parry).chain);
    try std.testing.expect(spec(.hedgecutter, .riposte).invulnerable);
    try std.testing.expect(charge_min < charge_full and charge_full < charge_max);
    for (std.enums.values(Weapon)) |w| {
        if (!is_scroll(w)) try std.testing.expect(spec(w, .light1).windup < charge_min);
    }
}

test "heavier moves wind up and recover longer, hit harder and chip more poise" {
    for (std.enums.values(Weapon)) |weapon| {
        if (is_scroll(weapon) or classes.get(weapon).released) continue;
        const light = spec(weapon, .light1);
        const heavy = spec(weapon, .heavy);
        const charged = spec(weapon, .charged);
        try std.testing.expect(light.windup < heavy.windup and light.recover < heavy.recover);
        try std.testing.expect(light.damage <= heavy.damage and light.poise < heavy.poise);
        try std.testing.expectEqual(heavy.poise, spec(weapon, .heavy2).poise);
        if (!charges(weapon)) continue;
        // Reach's held heavy gathers a herd alive instead of felling it
        try std.testing.expect(heavy.damage < charged.damage or weapon == .reach);
        try std.testing.expect(heavy.poise < charged.poise);
        try std.testing.expect(heavy.reach <= @max(charged.reach, charged.niche.area));
        try std.testing.expect(heavy.stamina < charged.stamina);
    }
}

test "light chains per class: Glowy 4, sword 3, Bridgebreaker 2, the last one starts over" {
    const t = std.testing;
    const want = std.enums.EnumArray(Weapon, u8).init(.{
        .hedgecutter = 3,
        .bridgebreaker = 2,
        .glowy = 4,
        .moon = 2,
        .fallow = 3,
        .dreck = 4,
        .thunder = 3,
        .fire = 2,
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
    });
    for (std.enums.values(Weapon)) |weapon| {
        const count = want.get(weapon);
        try t.expectEqual(lights[count - 1], last_light(weapon));
        for (lights[0..count], 0..) |m, k| {
            const next = if (k + 1 == count) Move.light1 else lights[k + 1];
            try t.expectEqual(@as(?Move, next), spec(weapon, m).chain);
            const about = classes.get(weapon);
            const finale: ?Move = if (k + 1 == count) about.finale else about.spell;
            try t.expectEqual(finale, spec(weapon, m).spell);
        }
        // the finisher hits at least as hard and takes longer than the opener
        const finisher_spec = spec(weapon, last_light(weapon));
        try t.expect(finisher_spec.total() > spec(weapon, .light1).total());
        try t.expect(finisher_spec.damage >= spec(weapon, .light1).damage);
    }
}

test "a heavy chains into the second heavy and back; the light key goes to the opener" {
    for (std.enums.values(Weapon)) |w| {
        if (is_scroll(w)) continue;
        try std.testing.expectEqual(Move.heavy2, spec(w, .heavy).chain_heavy);
        try std.testing.expectEqual(Move.heavy, spec(w, .heavy2).chain_heavy);
        try std.testing.expectEqual(@as(?Move, .light1), spec(w, .heavy2).chain);
        try std.testing.expectEqual(spec(w, .heavy).motion == .pounce, w == .claws);
        try std.testing.expectEqual(spec(w, .heavy2).motion == .pounce, w == .claws);
    }
}

test "a riposte deals three of the class's heavies, untouchable and free" {
    for (std.enums.values(Weapon)) |w| {
        const riposte = spec(w, .riposte);
        try std.testing.expectEqual(riposte_heavies * spec(w, .heavy).damage, riposte.damage);
        try std.testing.expect(riposte.invulnerable);
        try std.testing.expect(riposte.stamina == 0);
        try std.testing.expect(riposte.blade());
    }
    try std.testing.expectEqual(@as(u16, 60), spec(.hedgecutter, .riposte).damage);
    try std.testing.expectEqual(@as(u16, 90), spec(.bridgebreaker, .riposte).damage);
}

test "a blade level adds a tenth of the move's damage, rounded" {
    const t = std.testing;
    try t.expectEqual(@as(u16, 10), leveled(10, 0));
    try t.expectEqual(@as(u16, 13), leveled(10, 3));
    try t.expectEqual(@as(u16, 33), leveled(30, 1));
    try t.expectEqual(@as(u16, 6), leveled(5, 1));
    try t.expectEqual(@as(u16, 4), leveled(4, 1));
    try t.expectEqual(@as(u16, 0), leveled(0, 3));
}

test "the claws: quick, the spell key howls, more stamina for less, a pounce" {
    const claw = spec(.claws, .light1);
    try std.testing.expect(claw.total() < spec(.hedgecutter, .light1).total());
    try std.testing.expectEqual(@as(?Move, .howl), spec(.claws, .light1).spell);
    try std.testing.expectEqual(@as(?Move, .howl), spec(.claws, .light3).spell);
    try std.testing.expectEqual(Cast.howl, spec(.claws, .howl).cast);
    try std.testing.expect(spec(.claws, .heavy).step > spec(.hedgecutter, .heavy).step);
    for ([_]Move{ .heavy, .charge, .charged }) |m| {
        try std.testing.expectEqual(Motion.pounce, spec(.claws, m).motion);
    }
}

test "a class takes the hedgecutter.moves where its deltas are silent" {
    const base = hedgecutter.moves.get(.light1);
    const glowy_light = spec(.glowy, .light1);
    try std.testing.expectEqual(base.sweep, glowy_light.sweep);
    try std.testing.expectEqual(base.poise, glowy_light.poise);
    try std.testing.expectEqual(base.motion, glowy_light.motion);
    try std.testing.expect(glowy_light.windup != base.windup);
}

test "spells only from scrolls: the attack keys cast, blades have no spell link" {
    const t = std.testing;
    for (std.enums.values(Weapon)[0..blades]) |w| {
        try t.expect(!is_scroll(w));
        for (std.enums.values(Move)) |m| try t.expectEqual(@as(?Move, null), spec(w, m).spell);
    }
    try t.expectEqual([3]Cast{ .fork, .fork, .fork_big }, [3]Cast{
        spec(.thunder, .light1).cast, spec(.thunder, .light2).cast, spec(.thunder, .light3).cast,
    });
    try t.expectEqual(Cast.strike, spec(.thunder, .heavy).cast);
    try t.expectEqual(Cast.strike_big, spec(.thunder, .charged).cast);
    try t.expectEqual([2]Cast{ .twin_balls, .twin_balls }, [2]Cast{
        spec(.fire, .light1).cast, spec(.fire, .light2).cast,
    });
    try t.expect(spec(.fire, .light1).charges and spec(.thunder, .heavy).charges);
    try t.expectEqual(Cast.fire_circle, spec(.fire, .heavy).cast);
    try t.expectEqual(Cast.inferno, spec(.fire, .charged).cast);
    try t.expect(spec(.fire, .light2).damage > spec(.fire, .light1).damage);
    for ([_]Weapon{ .thunder, .fire }) |w| {
        try t.expect(is_scroll(w));
        try t.expect(@backingInt(w) >= blades);
        try t.expect(@backingInt(w) < in_hand);
        try t.expectEqual(@as(?Move, .light1), spec(w, last_light(w)).chain);
        for (lights[0..classes.get(w).lights]) |m| {
            const move_spec = spec(w, m);
            try t.expect(move_spec.cast != .none and move_spec.mana > 0);
            try t.expect(move_spec.stamina == 0 and !move_spec.blade());
            try t.expectEqual(@as(?Move, null), move_spec.spell);
        }
        try t.expect(spec(w, .heavy).cast == .strike or spec(w, .heavy).cast == .fire_circle);
    }
    try t.expectEqual(thunder.bolt_poise, spec(.thunder, .light2).poise);
}

test "the right hand cycles its filled slots, round to the first; a class not held the first" {
    const t = std.testing;
    const start: Cycle = .{};
    try t.expectEqual(Weapon.moon, start.next(.hedgecutter));
    try t.expectEqual(Weapon.hedgecutter, start.next(.moon));
    try t.expectEqual(Weapon.hedgecutter, start.next(.thunder));
    const gap: Cycle = .{ .slots = .{ null, .fire, .glowy } };
    try t.expectEqual(Weapon.glowy, gap.next(.fire));
    try t.expectEqual(Weapon.fire, gap.next(.glowy));
    try t.expectEqual(Weapon.fire, gap.next(.dreck));
    try t.expectEqual(@as(usize, 2), gap.filled());
    const lone: Cycle = .{ .slots = .{ null, null, .moon } };
    try t.expectEqual(Weapon.moon, lone.next(.moon));
}

test {
    _ = Edge;
    _ = @import("balance.zig");
}

test "the bag holds the blades, then the scrolls, first in the enum; the forms' own after" {
    for (std.enums.values(Weapon), 0..) |weapon, i| {
        const about = classes.get(weapon);
        try std.testing.expectEqual(i < in_hand, about.bag);
        try std.testing.expectEqual(i < blades, about.bag and about.kind == .blade);
    }
}

test "swing phases follow the move's own timing" {
    const move_spec = spec(.hedgecutter, .light1);
    try std.testing.expectEqual(@as(u32, 0), phase(move_spec, 0));
    try std.testing.expectEqual(@as(u32, 1), phase(move_spec, move_spec.windup));
    const contact = move_spec.windup + move_spec.active / 2;
    try std.testing.expectEqual(@as(u32, 2), phase(move_spec, contact));
    try std.testing.expectEqual(@as(u32, 3), phase(move_spec, move_spec.windup + move_spec.active));
    try std.testing.expectEqual(@as(u32, 4), phase(move_spec, move_spec.total() - 1));
}
