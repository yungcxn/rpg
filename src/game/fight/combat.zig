//! the player's moves as data in ticks: wind up, active, recover, chains and weapon classes
// FIXME: 1627 lines: the move types, Spec, Class and class() plus nine classes' move data
// inline (archetype for hedgecutter and moon, bridgebreaker, wren, claws, dreck, fallow, two
// scrolls: ~700), while reach, shears, boulderhead and wellchain have files in weapons/,
// cyborg and leopard in forms/: combat.zig keeps the types and the table, every weapon its
// weapons/<weapon>.zig, every form its forms/<form>.zig

const std = @import("std");
const moves_of = @import("branch_moves.zig");
pub const reach = @import("weapons/reach.zig");
pub const shears = @import("weapons/shears.zig");
pub const boulderhead = @import("weapons/boulderhead.zig");
const wellchain = @import("weapons/wellchain.zig");

pub const branches = @import("branches.zig");
pub const Edge = @import("Edge.zig");
const leopard = @import("forms/leopard.zig");
pub const cyborg = @import("forms/cyborg.zig");

// the classes the human's right hand cycles: the blades (the first `blades`, always owned),
// the scrolls (found, `in_hand` in all), then the forms' own, then the found classes not yet
// in the bag (after the others so no index the bag, the hud or the blade art keep shifts)
// FIXME: the enum order is frozen history (art rows, the hud and the bag index by it, so the
// four newer blades sit after the cyborg arms) and the kinds are hand lists: blades = 6,
// blade_arms, Cycle.order, not_in_bag, balance.zig's ten blades, Player.zig's two blade
// switches, items.zig, Bag.zig. A kind field in Class (blade, scroll, form, arm) and an art
// index of its own derive every list, so a new weapon is one table row
pub const Weapon = enum(u8) {
    hedgecutter,
    bridgebreaker,
    wren,
    moon,
    fallow,
    dreck,
    thunder,
    fire,
    claws,
    strikes,
    beam_blue,
    beam_red,
    beam_green,
    cannon,
    punch,
    reach,
    shears,
    boulderhead,
    wellchain,
};
pub const blades = 6;
pub const in_hand = 8;
pub const Arms = std.EnumSet(Weapon);
pub const blade_arms: Arms = .initMany(&.{
    .hedgecutter, .bridgebreaker, .wren, .moon, .fallow, .dreck,
});

pub fn is_scroll(w: Weapon) bool {
    return classes.getPtrConst(w).casts;
}

// the right hand's cycle: the owned in hand classes in the order the bag set, blades first
// until the player moves them
pub const Cycle = struct {
    order: [in_hand]Weapon = .{
        .hedgecutter, .bridgebreaker, .wren, .moon, .fallow, .dreck, .thunder, .fire,
    },
    len: u8 = blades,

    pub fn owned(self: *const Cycle) []const Weapon {
        return self.order[0..self.len];
    }

    pub fn arms(self: *const Cycle) Arms {
        var out: Arms = .empty;
        for (self.owned()) |w| out.insert(w);
        return out;
    }

    // the class after `w` in the order, back to the first; one not in the order: the first
    pub fn next(self: *const Cycle, w: Weapon) Weapon {
        const k = std.mem.indexOfScalar(Weapon, self.owned(), w) orelse return self.order[0];
        return self.order[(k + 1) % self.len];
    }
};

pub const all_in_hand: Cycle = .{ .len = in_hand };
// the classes the bag cannot hold yet: only a test hands them over
pub const not_in_bag = [_]Weapon{ .reach, .shears, .boulderhead, .wellchain };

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
    // in, or leaps the player to a big one (Game/weapons/Wellchain.zig)
    whirl,
    reel,
    leap,
    // Reach's: a held light levels it (the stance), then runs on through the herd
    level,
    ram,
    // only a branch reaches these (branches.zig)
    late_light,
    late_heavy,
    lunge,
    back_cut,
    side_cut,
    finisher,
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
pub fn is_heavy(m: Move) bool {
    return switch (m) {
        .heavy, .heavy2, .charged, .late_heavy => true,
        else => false,
    };
}

pub fn is_light(m: Move) bool {
    return switch (m) {
        .light1, .light2, .light3, .light4 => true,
        else => false,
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
// Wren's fencing stab), a parry and a cast holding their wind up, the beast's claws, pounce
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
    // drawn by the class lanes; until then each borrows a Hedgecutter pose (player/Player/Pose.zig)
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
    // Dreck's own: the quick shiv high and low, the backhand rip, the twist in, the smear
    shiv,
    shiv_low,
    rip_back,
    twist,
    drag,
    // the cyborg's own: the cannon's aim and recoil, the overdrive punch's lunge
    shoot,
    punch,
};

pub const Smear = @import("engine").strip.Smear;

// FIXME: 33 fields every move of every class pays for (19 classes x 31 moves), many a single
// class's niche: walk and area (Well Chain), stick and held (Dreck), lance (cyborg), hop,
// let_go and stance (Reach), steers: a small side table per class for its niche (rules.txt
// design), Spec keeps the shared timing and hit fields
pub const Spec = struct {
    windup: u16,
    active: u16,
    recover: u16,
    motion: Motion,
    // mob hp a hit takes (the blade, or the cast), 0: no hit (charge, parry); poise it
    // chips off the mob's bar
    damage: u8 = 0,
    poise: u8 = 0,
    // how far past the feet box the blade reaches and how wide it sweeps, px
    reach: f32 = 18,
    sweep: f32 = 26,
    // px per tick the player steps forward while the blade is out
    step: f32 = 0.5,
    // px per tick the stick walks the body while the move runs (Well Chain's whirl)
    walk: f32 = 0,
    // px half a side of a blow that lands only around the reach's end (the slam's shock ring);
    // with no reach it lands all around the feet (the whirl); 0: the plain reach box
    area: f32 = 0,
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
    // the stance a held light turns into (Reach levels for its run)
    stance: Move = .charge,
    smear: Smear = .baked,
    // px per tick a struck mob is pushed past its own stagger, 0: only the stagger
    knock: f32 = 0,
    // the move a light key still held at `chain_from` goes on into (Dreck's flurry)
    held: ?Move = null,
    // the move that follows at once when the key held through a move is let go (Reach's run
    // into a thrust)
    let_go: ?Move = null,
    // the stick turns the body while the move runs
    steers: bool = false,
    // ticks a landed blade stays stuck in the mob at its end, waiting for the heavy press that
    // rips it out (`.rip`, Dreck's twist and rip); 0: it never sticks
    stick: u16 = 0,
    // px the body dashes ahead over the active part, fast first, slowing by `ease` (the
    // cyborg's lance and punch)
    lance: f32 = 0,
    // px the body hops back out of reach once the blade is done (the spear's heavies), over
    // `hop_ticks` from `hop_wait` after its end
    hop: f32 = 0,
    ease: Ease = .cubic,

    pub fn total(s: Spec) u16 {
        return s.windup + s.active + s.recover;
    }

    pub fn out(s: Spec, ticks: u32) bool {
        return ticks >= s.windup and ticks < s.windup + s.active;
    }

    // the tick a roll or parry may cut the move
    pub fn cancel_at(s: Spec, landed: bool) u16 {
        return if (landed) @min(s.cancel_hit, s.cancel_from) else s.cancel_from;
    }

    // ticks into its hop back, null while it stands
    pub fn hopped(s: Spec, ticks: u32) ?u32 {
        const from = s.windup + s.active + hop_wait;
        return if (s.hop > 0 and ticks >= from and ticks < from + hop_ticks) ticks - from else null;
    }

    pub fn blade(s: Spec) bool {
        return s.damage > 0 and s.cast == .none;
    }

    // px the lance carries the body from tick `ticks` of the move to the next
    pub fn lance_step(s: Spec, ticks: u32) f32 {
        if (s.lance == 0 or !s.out(ticks)) return 0;
        const k: f32 = @floatFromInt(ticks - s.windup);
        const n: f32 = @floatFromInt(s.active);
        return s.lance * (ease_out(s.ease, (k + 1) / n) - ease_out(s.ease, k / n));
    }
};

pub const hop_wait = 4;
pub const hop_ticks = 12;

const never = std.math.maxInt(u16);
const Table = std.enums.EnumArray(Move, Spec);

// a weapon class: its moves, how many lights its chain has, the spell press's move from a
// free stance or after a blade move (`finale` after a finisher; only the claws' howl), armor
// while its blade comes, extra mob hp a blade hit takes; a scroll casts its spells on the
// attack keys and has no parry, riposte, charge or branch
pub const Class = struct {
    moves: Table = archetype,
    lights: u8 = 3,
    spell: ?Move = null,
    finale: ?Move = null,
    armor: bool = false,
    mob_bonus: u8 = 0,
    casts: bool = false,
    // FIXME: weight is read nowhere ("once the dodge table lands"): cut it until it does
    // roll weight steps (kb/combat-plan.txt), read once the dodge table lands
    weight: u8 = 0,
    // the specialties `Edge` runs: mob hp a light chain landed whole adds to the next
    // landed swing; heavies open a tucked or braced mob in one blow; stamina a landed parry
    // gives back and px the lunge reaches further soon after it
    hone: u8 = 0,
    guard_break: bool = false,
    parry_refund: f32 = 0,
    parry_reach: f32 = 0,
    // the attack key charges while held in any mode, its release goes off at the level the
    // hold reached (`Move.level1` on; the cyborg's cannon and punch)
    released: bool = false,
    // each light in a row comes sooner and reaches further, up to `momentum_steps`; any other
    // move or a pause drops it (Well Chain)
    momentum: bool = false,
};

pub const momentum_steps = 3;
pub const momentum_ticks = 1;
pub const momentum_px = 2;

// a light at `steps` of momentum: its wind up and every window after it that many ticks
// sooner, its reach further
pub fn hastened(s: Spec, steps: u2) Spec {
    const k: u16 = @as(u16, steps) * momentum_ticks;
    var out = s;
    out.windup -= k;
    out.chain_from -|= if (s.chain_from == never) 0 else k;
    out.cancel_from -|= if (s.cancel_from == never) 0 else k;
    out.cancel_hit -|= if (s.cancel_hit == never) 0 else k;
    out.reach += @as(f32, @floatFromInt(steps)) * momentum_px;
    return out;
}

// the lance's curves: fast first, slower after, at 1 the whole way
pub const Ease = enum(u8) { cubic, quart, expo };

pub fn ease_out(e: Ease, p: f32) f32 {
    const q = std.math.clamp(p, 0, 1);
    return switch (e) {
        .cubic => 1 - std.math.pow(f32, 1 - q, 3),
        .quart => 1 - std.math.pow(f32, 1 - q, 4),
        .expo => if (q >= 1) 1 else 1 - std.math.pow(f32, 2, -10 * q),
    };
}

// the cuts a move lands on each thing in its reach: Shears' snips cut twice
// FIXME: a Shears special case in the core: the cut count belongs in the move's Spec (or the
// Shears' side table), so the core names no class
pub fn cuts(w: Weapon, m: Move) u8 {
    return if (w == .shears and shears.snips(m)) 2 else 1;
}

pub fn spec(w: Weapon, m: Move) Spec {
    return classes.getPtrConst(w).moves.get(m);
}

// the last light of a class's chain: the finisher, the chain starts over after it
pub fn last_light(w: Weapon) Move {
    return lights[classes.getPtrConst(w).lights - 1];
}

pub const classes = std.enums.EnumArray(Weapon, Class).init(.{
    .hedgecutter = class(.{ .hone = 1 }, .{}),
    .bridgebreaker = class(.{ .lights = 2, .armor = true, .guard_break = true }, bridgebreaker),
    .wren = class(.{
        .lights = 4,
        .mob_bonus = 1,
        .parry_refund = 15,
        .parry_reach = 8,
    }, wren),
    .moon = moon_heavies(slower(class(.{ .lights = 2 }, bridgebreaker))),
    .fallow = class(.{}, fallow),
    .dreck = class(.{ .lights = 4 }, dreck),
    .thunder = class(.{ .casts = true }, thunder_spells),
    .fire = class(.{ .lights = 2, .casts = true }, fire_spells),
    .claws = class(.{ .spell = .howl, .finale = .howl }, claws),
    .strikes = class(.{}, leopard.moves),
    .beam_blue = class(cyborg.beam_class, cyborg.beam_blue),
    .beam_red = class(cyborg.beam_class, cyborg.beam_red),
    .beam_green = class(cyborg.beam_class, cyborg.beam_green),
    .cannon = class(cyborg.cannon_class, cyborg.cannon),
    .punch = class(cyborg.punch_class, cyborg.punch),
    .reach = class(reach.class, reach.moves),
    .shears = class(shears.class, shears.moves),
    .boulderhead = class(boulderhead.class, boulderhead.moves),
    .wellchain = class(wellchain.class, wellchain.moves),
});

// a riposte deals this many of the class's heavies
pub const riposte_heavies = 3;

// `c` with its `deltas` (per move, the fields that differ) over its moves, its light chain,
// the riposte's damage, the spell key links and armor on its blade moves; every move in use
// checked (windows, costs, chain targets, poise), the finisher against the opener
// the moon sword: Bridgebreaker's chain a quarter slower and 2 px shorter (broad, not long),
// no armor and no guard break: its mist slows, not its hits (kb/design/weapons.txt moon sword)
const moon_pace = 1.25;
const moon_shorter = 2;

// the moon sword's heavies in its own bodies: the charge and its release and the first heavy
// cleave, the second sweeps broad; the stone hangs longer overhead, lands later and carries the
// body further (the user 2026-12-08: a bigger difference, a slower hit)
fn moon_heavies(comptime c: Class) Class {
    var out = c;
    for ([_]Move{ .heavy, .charge, .charged }) |m| out.moves.getPtr(m).motion = .cleave;
    out.moves.getPtr(.heavy2).motion = .broad_sweep;
    for ([_]Move{ .heavy, .heavy2, .charged }) |m| {
        const s = out.moves.getPtr(m);
        const later = s.windup / 2 + s.active / 4;
        s.windup += s.windup / 2;
        s.active += s.active / 4;
        s.chain_from += later;
        s.cancel_from += later;
        if (s.cancel_hit != never) s.cancel_hit += later;
        s.step *= moon_carry;
    }
    return out;
}

const moon_carry = 1.5;

fn slower(comptime c: Class) Class {
    const at = struct {
        fn tick(t: u16) u16 {
            if (t == never) return never;
            return @intFromFloat(@round(@as(f32, @floatFromInt(t)) * moon_pace));
        }
    }.tick;
    var out = c;
    for (std.enums.values(Move)) |m| {
        const s = out.moves.getPtr(m);
        if (!used(c, m) or !s.blade()) continue;
        const blade_in = s.windup + s.active;
        const ends = blade_in + s.recover;
        // a first light still winds up inside a tap, before a held press turns into a charge
        s.windup = if (m == .light1) @min(at(s.windup), charge_min - 1) else at(s.windup);
        s.active = at(blade_in) - s.windup;
        s.recover = at(ends) - at(blade_in);
        s.chain_from = at(s.chain_from);
        s.cancel_from = at(s.cancel_from);
        s.cancel_hit = at(s.cancel_hit);
        s.reach -= moon_shorter;
    }
    return out;
}

fn class(comptime c: Class, comptime deltas: anytype) Class {
    @setEvalBranchQuota(30_000);
    if (c.lights < 2 or c.lights > lights.len) @compileError("a light chain of 2 to 4");
    var out = c;
    for (std.meta.fieldNames(@TypeOf(deltas))) |move| {
        const d = @field(deltas, move);
        const s = out.moves.getPtr(@field(Move, move));
        for (std.meta.fieldNames(@TypeOf(d))) |field| @field(s, field) = @field(d, field);
    }
    const own = lights[0..c.lights];
    for (own, 0..) |m, k| out.moves.getPtr(m).chain = own[(k + 1) % own.len];
    if (c.momentum) for (own) |m| if (out.moves.get(m).windup <= momentum_steps * momentum_ticks)
        @compileError(@tagName(m) ++ ": no wind up left at full momentum");
    const last = own[own.len - 1];
    out.moves.getPtr(.riposte).damage = riposte_heavies * out.moves.get(.heavy).damage;
    for (std.enums.values(Move)) |m| {
        if (!used(c, m)) continue;
        const s = out.moves.getPtr(m);
        if (s.blade() and m != .riposte) {
            const finisher = m == last or m == .heavy or m == .heavy2 or m == .charged or
                m == .late_heavy or m == .lunge or m == .finisher;
            s.spell = if (finisher) c.finale else c.spell;
            if (s.chain_from == never) s.chain_from = s.cancel_from;
            s.armor = c.armor;
            if (s.cancel_from != never) {
                const blade_end = s.windup + s.active;
                s.cancel_hit = blade_end + (s.cancel_from - blade_end) / 2;
            }
            if (s.poise == 0) @compileError(@tagName(m) ++ ": a blade that chips no poise");
        }
        if ((s.chain != null or s.spell != null) and !after_blade(s.*, s.chain_from))
            @compileError(@tagName(m) ++ ": its chain opens outside it or with the blade out");
        if (s.cancel_from != never and !after_blade(s.*, s.cancel_from))
            @compileError(@tagName(m) ++ ": its cancel opens outside it or with the blade out");
        if (s.cancel_hit != never and !after_blade(s.*, s.cancel_hit))
            @compileError(@tagName(m) ++ ": its hit cancel opens outside it or with the blade out");
        // a release before `charge_full` must still be able to come out as the heavy
        if (s.charges and ((!s.blade() and s.cast == .none) or s.windup >= charge_full))
            @compileError(@tagName(m) ++ ": charges with no blade or cast, or past its start");
        for ([_]?Move{ s.chain, s.chain_heavy }) |to| if (to) |t| if (!used(c, t))
            @compileError(@tagName(m) ++ ": chains into " ++ @tagName(t) ++ ", not in the class");
        // blade moves cost stamina, spells mana (the howl costs wolf time, `Game`)
        if (s.cast != .none and s.stamina != 0)
            @compileError(@tagName(m) ++ ": a cast for stamina");
        const spell = switch (s.cast) {
            .none, .howl, .shot => false,
            .fork, .fork_big, .twin_balls, .fire_circle, .inferno => true,
            .strike, .strike_big => true,
        };
        if (spell and s.mana <= 0)
            @compileError(@tagName(m) ++ ": a spell for free");
    }
    const opener = out.moves.get(.light1);
    const fin = out.moves.get(last);
    if (fin.total() <= opener.total() or fin.damage < opener.damage)
        @compileError(@tagName(last) ++ ": a finisher no bigger than the opener");
    return out;
}

// a light past the class's chain is never reached
fn used(comptime c: Class, m: Move) bool {
    const k = std.mem.indexOfScalar(Move, &lights, m) orelse return true;
    return k < c.lights;
}

// a light of the class held into the charge stance
pub fn charges(w: Weapon) bool {
    const c = classes.getPtrConst(w);
    for (lights[0..c.lights]) |m| if (c.moves.get(m).charges) return true;
    return false;
}

fn after_blade(s: Spec, tick: u16) bool {
    return tick >= s.windup + s.active and tick < s.total();
}

// A Billion Volt's forks: a bolt chips `bolt_poise` where it lands
pub const bolt_poise = 1;
const fork1: Spec = .{
    .windup = 6,
    .active = 2,
    .recover = 14,
    .motion = .read_thunder,
    .damage = 1,
    .poise = bolt_poise,
    .mana = 20,
    .cast = .fork,
    .chain_from = 8,
    .cancel_from = 12,
};
const fork2: Spec = .{
    .windup = 5,
    .active = 2,
    .recover = 14,
    .motion = .read_thunder,
    .damage = 1,
    .poise = bolt_poise,
    .mana = 20,
    .cast = .fork,
    .chain_from = 7,
    .cancel_from = 12,
};
// the werewolf's howl: mobs around it stagger (it breaks a grazer's bar); it costs wolf
// time, no mana
const howl: Spec = .{
    .windup = 10,
    .active = 4,
    .recover = 24,
    .motion = .howl,
    .poise = 2,
    .cast = .howl,
    .chain = .light1,
    .chain_from = 14,
    .cancel_from = 20,
};

// A Billion Volt, the thunder scroll: two forked bolts and a bigger one that jumps twice on the
// attack key; heavy a called strike a beat after, held past `charge_full` the big strike
// (kb/design/combat.txt magic)
const thunder_spells = .{
    .light1 = fork1,
    .light2 = fork2,
    .light3 = Spec{
        .windup = 9,
        .active = 2,
        .recover = 18,
        .motion = .read_thunder,
        .damage = 2,
        .poise = 2,
        .mana = 30,
        .cast = .fork_big,
        .chain_from = 12,
        .cancel_from = 16,
    },
    .heavy = Spec{
        .windup = 12,
        .active = 2,
        .recover = 20,
        .motion = .read_thunder,
        .damage = 2,
        .poise = 3,
        .mana = 40,
        .cast = .strike,
        .charges = true,
        .chain_from = 18,
        .cancel_from = 22,
    },
    .charge = Spec{ .windup = charge_max, .active = 0, .recover = 0, .motion = .read_thunder_hold },
    .charged = Spec{
        .windup = 6,
        .active = 2,
        .recover = 24,
        .motion = .read_thunder,
        .damage = 4,
        .poise = 6,
        .mana = 20,
        .cast = .strike_big,
        .chain_from = 24,
        .cancel_from = 26,
    },
};
// Back To Ashes, the fire scroll: the attack key throws two small fireballs, held past
// `charge_full` the inferno bomb; the heavy lights or puts out the fire circle round the player,
// its mana drawn while it burns (kb/design/combat.txt magic round 2)
const fire_spells = .{
    .light1 = Spec{
        .windup = 8,
        .active = 2,
        .recover = 14,
        .motion = .read_fire,
        .damage = 1,
        .poise = 1,
        .mana = 15,
        .cast = .twin_balls,
        .charges = true,
        .chain_from = 10,
        .cancel_from = 14,
    },
    .light2 = Spec{
        .windup = 8,
        .active = 2,
        .recover = 18,
        .motion = .read_fire,
        .damage = 2,
        .poise = 1,
        .mana = 15,
        .cast = .twin_balls,
        .charges = true,
        .chain_from = 12,
        .cancel_from = 16,
    },
    .heavy = Spec{
        .windup = 10,
        .active = 2,
        .recover = 14,
        .motion = .read_fire,
        .damage = 1,
        .poise = 1,
        .mana = 10,
        .cast = .fire_circle,
        .chain_from = 14,
        .cancel_from = 18,
    },
    .charge = Spec{ .windup = charge_max, .active = 0, .recover = 0, .motion = .read_fire_hold },
    .charged = Spec{
        .windup = 8,
        .active = 2,
        .recover = 24,
        .motion = .read_fire,
        .damage = 4,
        .poise = 6,
        .mana = 30,
        .cast = .inferno,
        .chain_from = 26,
        .cancel_from = 28,
    },
};

// the plain sword (Hedgecutter): damage, poise and motions every class starts from.
// lights chip 1 poise, heavies 4, the charged swing 8; a heavy chains into the second heavy
// and back
const archetype = Table.init(.{
    .light1 = .{
        .windup = 5,
        .active = 6,
        .recover = 12,
        .motion = .swing,
        .damage = 1,
        .poise = 1,
        .stamina = 20,
        .chain_from = 11,
        .cancel_from = 15,
        .charges = true,
    },
    // a backhand, a little quicker
    .light2 = .{
        .windup = 4,
        .active = 6,
        .recover = 12,
        .motion = .back,
        .damage = 1,
        .poise = 1,
        .stamina = 20,
        .chain_from = 10,
        .cancel_from = 14,
        .charges = true,
    },
    // the sword's finisher: bigger, steps further, recovers longer, then the chain starts over
    .light3 = .{
        .windup = 8,
        .active = 7,
        .recover = 18,
        .motion = .chop,
        .damage = 2,
        .poise = 1,
        .reach = 22,
        .sweep = 30,
        .step = 1.0,
        .stamina = 25,
        .chain_from = 15,
        .cancel_from = 22,
        .charges = true,
    },
    // a stab to end a long chain (Wren's)
    .light4 = .{
        .windup = 6,
        .active = 6,
        .recover = 16,
        .motion = .thrust,
        .damage = 2,
        .poise = 1,
        .reach = 24,
        .sweep = 20,
        .step = 1.2,
        .stamina = 25,
        .chain_from = 12,
        .cancel_from = 20,
        .charges = true,
    },
    .heavy = .{
        .windup = 14,
        .active = 7,
        .recover = 20,
        .motion = .chop,
        .damage = 2,
        .poise = 4,
        .reach = 22,
        .sweep = 32,
        .step = 0.8,
        .stamina = 30,
        .chain = .light1,
        .chain_heavy = .heavy2,
        .chain_from = 24,
        .cancel_from = 26,
    },
    // the heavy after a heavy: a wide sweep, the chop carried on, a little sooner
    .heavy2 = .{
        .windup = 12,
        .active = 7,
        .recover = 22,
        .motion = .sweep,
        .damage = 2,
        .poise = 4,
        .reach = 22,
        .sweep = 36,
        .step = 1.0,
        .stamina = 30,
        .chain = .light1,
        .chain_from = 23,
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
        .poise = 8,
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
        .poise = 1,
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
        .poise = 2,
        .reach = 22,
        .sweep = 24,
        .step = 2.0,
        .stamina = 30,
        .chain = .light2,
        .chain_from = 14,
        .cancel_from = 20,
    },
    // into an open mob (parried or its bar broken): untouchable, `riposte_heavies` heavies
    .riposte = .{
        .windup = 10,
        .active = 6,
        .recover = 20,
        .motion = .thrust,
        .reach = 20,
        .step = 0.3,
        .invulnerable = true,
    },
    // the parry window is the active part; a missed parry recovers in full (no cancel)
    .parry = .{ .windup = 1, .active = 8, .recover = 18, .motion = .guard, .stamina = 15 },
    .howl = howl,
    .flurry = .{
        .windup = 1,
        .active = 3,
        .recover = 2,
        .motion = .shiv,
        .damage = 1,
        .poise = 1,
        .reach = 14,
        .sweep = 16,
        .step = 0.2,
        .stamina = flurry_stamina,
        .held = .flurry,
        .chain_from = 5,
        .cancel_from = 5,
    },
    .rip = .{
        .windup = 2,
        .active = 5,
        .recover = 16,
        .motion = .rip_back,
        .damage = 4,
        .poise = 4,
        .reach = 14,
        .sweep = 24,
        .stamina = 10,
        .chain = .light1,
        .chain_from = 12,
        .cancel_from = 16,
    },
    .late_light = moves_of.late_light,
    .late_heavy = moves_of.late_heavy,
    .lunge = moves_of.lunge,
    .back_cut = moves_of.back_cut,
    .side_cut = moves_of.side_cut,
    .finisher = moves_of.finisher,
    .whirl = unreleased,
    .reel = unreleased,
    .leap = unreleased,
    .level = unreleased,
    .ram = unreleased,
    .level1 = unreleased,
    .level2 = unreleased,
    .level3 = unreleased,
    .level4 = unreleased,
    .level5 = unreleased,
});

// a move the class never starts: a release with no arm, another class's own
const unreleased: Spec = .{ .windup = 0, .active = 0, .recover = 1, .motion = .shoot };

// slow and wide, hits hard and breaks bars (lights 2 poise, heavies 6, charged 12), armored
// while the blade comes; a chain of two: a sweep, then the backhand finisher
const bridgebreaker = .{
    .light1 = .{
        .windup = 10,
        .active = 7,
        .recover = 18,
        .damage = 2,
        .poise = 2,
        .reach = 26,
        .sweep = 36,
        .step = 0.8,
        .stamina = 30,
        .chain_from = 17,
        .cancel_from = 24,
    },
    .light2 = .{
        .windup = 12,
        .active = 8,
        .recover = 24,
        .damage = 3,
        .poise = 2,
        .reach = 28,
        .sweep = 40,
        .step = 1.2,
        .stamina = 35,
        .chain_from = 20,
        .cancel_from = 30,
    },
    .heavy = .{
        .windup = 22,
        .active = 8,
        .recover = 26,
        .damage = 3,
        .poise = 6,
        .reach = 28,
        .sweep = 40,
        .step = 1.0,
        .stamina = 40,
        .chain_from = 30,
        .cancel_from = 36,
    },
    .heavy2 = .{
        .windup = 18,
        .active = 8,
        .recover = 28,
        .damage = 3,
        .poise = 6,
        .reach = 30,
        .sweep = 44,
        .step = 1.2,
        .stamina = 40,
        .chain_from = 28,
        .cancel_from = 36,
    },
    .charged = .{
        .windup = 22,
        .active = 9,
        .recover = 30,
        .damage = 4,
        .poise = 12,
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
        .poise = 2,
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
        .poise = 4,
        .reach = 26,
        .sweep = 30,
        .step = 2.2,
        .stamina = 40,
        .chain_from = 19,
        .cancel_from = 28,
    },
    .riposte = .{ .windup = 14, .active = 7, .recover = 24, .reach = 24 },
    .parry = .{ .windup = 2, .recover = 22 },
    .late_heavy = moves_of.bridgebreaker.late_heavy,
    .lunge = moves_of.bridgebreaker.lunge,
    .finisher = moves_of.bridgebreaker.finisher,
};

// the werewolf: claws (swipe, swipe, maul), a long pounce for heavy and charged (a second
// pounce after the first; its weight costs: 35, charged 45), the claws quick and cheap; no
// parry (its form cannot) and no mana spells, the howl instead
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
        .stamina = 35,
        .chain_from = 20,
        .cancel_from = 24,
    },
    .heavy2 = .{
        .windup = 8,
        .active = 10,
        .recover = 16,
        .motion = .pounce,
        .reach = 20,
        .sweep = 28,
        .step = 3.0,
        .stamina = 35,
        .chain_from = 18,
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
        .stamina = 45,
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

// the relic: quick, light and short to recover, little damage and poise (heavies 3, charged
// 6) but more against mobs (`mob_bonus`), it glows; a chain of four: swing, backhand,
// swing, a stab to finish
const wren = .{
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
        .windup = 3,
        .active = 5,
        .recover = 10,
        .motion = .swing,
        .damage = 1,
        .reach = 20,
        .sweep = 26,
        .step = 0.6,
        .stamina = 15,
        .chain_from = 8,
        .cancel_from = 12,
    },
    .light4 = .{
        .windup = 5,
        .active = 6,
        .recover = 14,
        .motion = .stab,
        .stamina = 20,
        .chain_from = 11,
        .cancel_from = 16,
    },
    .heavy = .{
        .windup = 10,
        .active = 6,
        .recover = 16,
        .poise = 3,
        .reach = 24,
        .stamina = 25,
        .chain_from = 16,
        .cancel_from = 20,
    },
    .heavy2 = .{
        .windup = 9,
        .active = 6,
        .recover = 16,
        .motion = .stab,
        .poise = 3,
        .reach = 26,
        .sweep = 20,
        .step = 1.4,
        .stamina = 25,
        .chain_from = 15,
        .cancel_from = 20,
    },
    .charged = .{
        .windup = 10,
        .active = 7,
        .recover = 18,
        .poise = 6,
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
        .poise = 1,
        .reach = 24,
        .step = 2.2,
        .stamina = 25,
        .chain_from = 11,
        .cancel_from = 17,
    },
    .riposte = .{ .windup = 8, .recover = 18 },
    .parry = .{ .recover = 16 },
    .late_light = moves_of.wren.late_light,
    .lunge = moves_of.wren.lunge,
    .back_cut = moves_of.wren.back_cut,
    .side_cut = moves_of.wren.side_cut,
    .finisher = moves_of.wren.finisher,
};

// a press waits this long for its move to be able to start
// Dreck, the never washed knife (kb/design/weapons.txt Dreck): the fastest lights and the shortest
// reach. Three quick stabs and a backhand rip; light still held after the rip keeps stabbing
// (a stab every 6 ticks, `flurry_stamina` each) until the bar runs dry; the heavy stab sticks
// in a struck mob up to `rip_window` ticks, a heavy press rips it out; the second heavy drags
// the blade across the whole body (the gunk is Game/weapons/Dreck.zig)
pub const flurry_stamina = 4;
pub const rip_window = 40;
const dreck = .{
    .light1 = .{
        .windup = 3,
        .active = 4,
        .recover = 9,
        .motion = .shiv,
        .reach = 14,
        .sweep = 18,
        .step = 0.8,
        .stamina = 12,
        .chain_from = 8,
        .cancel_from = 10,
        .charges = false,
    },
    .light2 = .{
        .windup = 3,
        .active = 4,
        .recover = 9,
        .motion = .shiv_low,
        .reach = 14,
        .sweep = 18,
        .step = 0.8,
        .stamina = 12,
        .chain_from = 8,
        .cancel_from = 10,
        .charges = false,
    },
    .light3 = .{
        .windup = 3,
        .active = 4,
        .recover = 9,
        .motion = .shiv,
        .damage = 1,
        .reach = 14,
        .sweep = 18,
        .step = 0.8,
        .stamina = 12,
        .chain_from = 8,
        .cancel_from = 10,
        .charges = false,
    },
    .light4 = .{
        .windup = 6,
        .active = 5,
        .recover = 16,
        .motion = .rip_back,
        .damage = 2,
        .poise = 2,
        .reach = 14,
        .sweep = 30,
        .step = 0.4,
        .stamina = 18,
        .held = .flurry,
        .chain_from = 13,
        .cancel_from = 18,
        .charges = false,
    },
    .heavy = .{
        .windup = 8,
        .active = 4,
        .recover = 18,
        .motion = .twist,
        .damage = 2,
        .poise = 3,
        .reach = 14,
        .sweep = 18,
        .step = 1.0,
        .stamina = 25,
        .stick = rip_window,
        .chain_from = 12,
        .cancel_from = 22,
    },
    .heavy2 = .{
        .windup = 10,
        .active = 8,
        .recover = 18,
        .motion = .drag,
        .damage = 2,
        .poise = 3,
        .reach = 15,
        .sweep = 40,
        .step = 0.4,
        .stamina = 30,
        .chain_from = 20,
        .cancel_from = 24,
    },
};

// Fallow, the scythe (kb/design/weapons.txt Fallow): the reaper. Low wide reaps (the widest sweep,
// short reach), the hook last (the tip reaches, the drag is Game/weapons/Fallow.zig); the heavy is
// the reaping dash, the whole player carried along the facing with the blade out, the second
// heavy dashes back, the charged one long and spinning
const fallow = .{
    .light1 = .{
        .windup = 7,
        .active = 7,
        .recover = 14,
        .motion = .reap,
        .reach = 16,
        .sweep = 46,
        .step = 0.6,
        .stamina = 22,
        .chain_from = 14,
        .cancel_from = 18,
    },
    .light2 = .{
        .windup = 6,
        .active = 7,
        .recover = 14,
        .motion = .back_reap,
        .reach = 16,
        .sweep = 44,
        .step = 0.6,
        .stamina = 22,
        .chain_from = 13,
        .cancel_from = 17,
    },
    .light3 = .{
        .windup = 9,
        .active = 6,
        .recover = 20,
        .motion = .hook,
        .damage = 2,
        .poise = 2,
        .reach = 24,
        .sweep = 22,
        .step = 0,
        .stamina = 26,
        .chain_from = 16,
        .cancel_from = 22,
    },
    .heavy = .{
        .windup = 12,
        .active = 12,
        .recover = 18,
        .motion = .dash,
        .reach = 14,
        .sweep = 30,
        .step = dash_px / 12,
        .stamina = 35,
        .chain_from = 24,
        .cancel_from = 28,
    },
    .heavy2 = .{
        .windup = 6,
        .active = 12,
        .recover = 20,
        .motion = .dash,
        .poise = 4,
        .reach = 14,
        .sweep = 30,
        .step = -dash_px / 12,
        .stamina = 35,
        .chain_from = 20,
        .cancel_from = 26,
    },
    .charged = .{
        .windup = 12,
        .active = 18,
        .recover = 22,
        .motion = .spin,
        .reach = 16,
        .sweep = 32,
        .step = 80.0 / 18.0,
        .stamina = 45,
        .cancel_from = 36,
    },
    .roll_attack = .{ .motion = .reap, .reach = 16, .sweep = 40, .step = 1.2, .stamina = 22 },
    .sprint_attack = .{
        .windup = 6,
        .active = 8,
        .recover = 16,
        .motion = .reap,
        .reach = 16,
        .sweep = 44,
        .step = 2.2,
        .stamina = 30,
    },
};
// px the reaping dash carries the player
pub const dash_px = 48.0;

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
pub const max_mana = 100.0;
// mana a landed blade hit gives per mob hp it takes (the dummy counts as one)
pub const mana_per_damage = 10.0;

// the frame of a swing: wind up, slash (first half of the blade out), contact (second
// half), follow through, recover; one that hops back holds its contact to the jump, then shows
// the hop and the landing
pub const phases = 5;
const follow_ticks = 5;

pub fn phase(s: Spec, ticks: u32) u32 {
    const slash_end = s.windup + s.active / 2;
    const out_end = s.windup + s.active;
    if (ticks < s.windup) return 0;
    if (ticks < slash_end) return 1;
    if (ticks < out_end) return 2;
    if (s.hop > 0) return if (ticks < out_end + hop_wait)
        2
    else if (s.hopped(ticks) != null) 3 else 4;
    if (ticks < out_end + follow_ticks) return 3;
    return 4;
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
    for (std.enums.values(Weapon)) |w| {
        if (is_scroll(w) or classes.get(w).released) continue;
        const l = spec(w, .light1);
        const h = spec(w, .heavy);
        const c = spec(w, .charged);
        try std.testing.expect(l.windup < h.windup and l.recover < h.recover);
        try std.testing.expect(l.damage <= h.damage and l.poise < h.poise);
        try std.testing.expectEqual(h.poise, spec(w, .heavy2).poise);
        if (!charges(w)) continue;
        // Reach's held heavy gathers a herd alive instead of felling it
        try std.testing.expect(h.damage < c.damage or w == .reach);
        try std.testing.expect(h.poise < c.poise);
        try std.testing.expect(h.reach <= @max(c.reach, c.area) and h.stamina < c.stamina);
    }
}

test "light chains per class: Wren 4, sword 3, Bridgebreaker 2, the last one starts over" {
    const t = std.testing;
    const want = std.enums.EnumArray(Weapon, u8).init(.{
        .hedgecutter = 3,
        .bridgebreaker = 2,
        .wren = 4,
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
    for (std.enums.values(Weapon)) |w| {
        const n = want.get(w);
        try t.expectEqual(lights[n - 1], last_light(w));
        for (lights[0..n], 0..) |m, k| {
            const next = if (k + 1 == n) Move.light1 else lights[k + 1];
            try t.expectEqual(@as(?Move, next), spec(w, m).chain);
            const finale: ?Move = if (k + 1 == n) classes.get(w).finale else classes.get(w).spell;
            try t.expectEqual(finale, spec(w, m).spell);
        }
        // the finisher hits at least as hard and takes longer than the opener
        const fin = spec(w, last_light(w));
        try t.expect(fin.total() > spec(w, .light1).total());
        try t.expect(fin.damage >= spec(w, .light1).damage);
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
        const r = spec(w, .riposte);
        try std.testing.expectEqual(riposte_heavies * spec(w, .heavy).damage, r.damage);
        try std.testing.expect(r.invulnerable and r.stamina == 0 and r.blade());
    }
    try std.testing.expectEqual(@as(u8, 6), spec(.hedgecutter, .riposte).damage);
    try std.testing.expectEqual(@as(u8, 9), spec(.bridgebreaker, .riposte).damage);
}

test "class identity: Wren quickest and lightest, Bridgebreaker slowest and hardest" {
    const t = std.testing;
    const moves = [_]Move{ .light1, .heavy, .heavy2, .charged, .roll_attack, .sprint_attack };
    for (moves) |m| {
        const r = spec(.hedgecutter, m);
        const g = spec(.bridgebreaker, m);
        const s = spec(.wren, m);
        try t.expect(s.total() < r.total() and r.total() < g.total());
        try t.expect(s.recover <= r.recover and r.recover < g.recover);
        try t.expect(s.damage <= r.damage and r.damage < g.damage);
        try t.expect(s.poise <= r.poise and r.poise < g.poise);
    }
}

test "the claws: quick, the spell key howls, more stamina for less, a pounce" {
    const w = spec(.claws, .light1);
    try std.testing.expect(w.total() < spec(.hedgecutter, .light1).total());
    try std.testing.expectEqual(@as(?Move, .howl), spec(.claws, .light1).spell);
    try std.testing.expectEqual(@as(?Move, .howl), spec(.claws, .light3).spell);
    try std.testing.expectEqual(Cast.howl, spec(.claws, .howl).cast);
    try std.testing.expect(spec(.claws, .heavy).step > spec(.hedgecutter, .heavy).step);
    for ([_]Move{ .heavy, .charge, .charged }) |m| {
        try std.testing.expectEqual(Motion.pounce, spec(.claws, m).motion);
    }
}

// FIXME: half of this restates the class identity test above (Wren quicker, Bridgebreaker
// harder): merge the two; both check comptime data, so a comptime block next to class() fails
// the build like its other checks
test "weapons: Bridgebreaker slow, wide and armored, Wren quick and good on mobs" {
    const r = spec(.hedgecutter, .light1);
    const g = spec(.bridgebreaker, .light1);
    const s = spec(.wren, .light1);
    try std.testing.expect(g.windup > r.windup and g.reach > r.reach and g.damage > r.damage);
    try std.testing.expect(s.total() < r.total() and s.stamina < r.stamina);
    try std.testing.expect(g.armor and !r.armor and !s.armor);
    try std.testing.expect(!spec(.bridgebreaker, .parry).armor);
    try std.testing.expectEqual(@as(u8, 1), classes.get(.wren).mob_bonus);
}

test "a class takes the archetype where its deltas are silent" {
    const a = archetype.get(.light1);
    const s = spec(.wren, .light1);
    try std.testing.expectEqual(a.sweep, s.sweep);
    try std.testing.expectEqual(a.poise, s.poise);
    try std.testing.expectEqual(a.motion, s.motion);
    try std.testing.expect(s.windup != a.windup);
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
        try t.expect(is_scroll(w) and @backingInt(w) >= blades and @backingInt(w) < in_hand);
        try t.expectEqual(@as(?Move, .light1), spec(w, last_light(w)).chain);
        for (lights[0..classes.get(w).lights]) |m| {
            const s = spec(w, m);
            try t.expect(s.cast != .none and s.mana > 0 and s.stamina == 0 and !s.blade());
            try t.expectEqual(@as(?Move, null), s.spell);
        }
        try t.expect(spec(w, .heavy).cast == .strike or spec(w, .heavy).cast == .fire_circle);
    }
    try t.expectEqual(bolt_poise, spec(.thunder, .light2).poise);
}

test "the right hand cycles its order, back to the first; a new class from the first" {
    const t = std.testing;
    const blades_only: Cycle = .{};
    try t.expectEqual(Weapon.bridgebreaker, blades_only.next(.hedgecutter));
    try t.expectEqual(Weapon.moon, blades_only.next(.wren));
    try t.expectEqual(Weapon.fallow, blades_only.next(.moon));
    try t.expectEqual(Weapon.dreck, blades_only.next(.fallow));
    try t.expectEqual(Weapon.hedgecutter, blades_only.next(.dreck));
    try t.expectEqual(Weapon.hedgecutter, blades_only.next(.thunder));
    const moved: Cycle = .{
        .order = .{ .hedgecutter, .thunder, .bridgebreaker, .wren, .moon, .fallow, .dreck, .fire },
        .len = 7,
    };
    try t.expectEqual(Weapon.thunder, moved.next(.hedgecutter));
    try t.expectEqual(Weapon.bridgebreaker, moved.next(.thunder));
    try t.expectEqual(Weapon.moon, moved.next(.wren));
    try t.expectEqual(Weapon.fallow, moved.next(.moon));
    try t.expectEqual(Weapon.dreck, moved.next(.fallow));
    try t.expectEqual(Weapon.hedgecutter, moved.next(.dreck));
    try t.expect(moved.arms().eql(blade_arms.unionWith(.initOne(.thunder))));
}

test {
    _ = Edge;
    _ = @import("balance.zig");
}

test "the classes not in the bag are the ones after the forms' own" {
    const after = std.enums.values(Weapon)[@backingInt(Weapon.punch) + 1 ..];
    try std.testing.expectEqualSlices(Weapon, after, &not_in_bag);
    for (not_in_bag) |w| try std.testing.expect(!is_scroll(w));
}

test "swing phases follow the move's own timing" {
    const s = spec(.hedgecutter, .light1);
    try std.testing.expectEqual(@as(u32, 0), phase(s, 0));
    try std.testing.expectEqual(@as(u32, 1), phase(s, s.windup));
    try std.testing.expectEqual(@as(u32, 2), phase(s, s.windup + s.active / 2));
    try std.testing.expectEqual(@as(u32, 3), phase(s, s.windup + s.active));
    try std.testing.expectEqual(@as(u32, 4), phase(s, s.total() - 1));
}
