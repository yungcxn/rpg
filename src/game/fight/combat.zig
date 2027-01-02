//! the player's moves as data in ticks: wind up, active, recover, chains and weapon classes

const std = @import("std");
const ease = @import("engine:ease.zig");
const fixed = @import("engine:fixed.zig");

const SheetStrip = @import("engine:sheet/Strip.zig");

// the bag's first, blades then scrolls (class.zig `blades` and `in_hand` count from the start),
// the forms' own after; a blade's art row comes by name (player/look.zig)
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
    kittygun,
    ebur,
    thunder,
    fire,
    glove,
    claws,
    night,
    jaw,
    tree,
    bone,
    howl,
    ring,
    talons,
    bats,
    vein,
    shadow,
    bloodslash,
    // the cyborg's arms, their levels by Class.raised (fight/form/cyborg.zig)
    saber,
    buster,
    punch,
    staff,
    fangs,
    iron,
    wheel,
    umbrella,
    thrower,
    pipe,
    drill,
    fork,
    // the pirate's hats, a weapon each (fight/form/pirate.zig)
    flag,
    gun,
    anchor,
    cutlass,
    captain,
    // the alien's, his body goes with each (fight/form/alien.zig)
    redarms,
    mantis,
    lure,
    colony,
    plumb,
    shard,
    nerve,
    // the zombie's (fight/form/zombie.zig)
    driven,
    door,
    shovel,
    telly,
    arm,
    irons,
    gallows,
    candelabra,
    plough,
    casket,
};
pub const Arms = std.EnumSet(Weapon);

/// form: the claws, the vampire's sets, the pirate's hats
pub const Kind = enum { blade, scroll, form, cyborg_arm };

/// as many as the left hand's
pub const right_slots = 3;

// the right hand's slots, set from the bag; swap skips an empty one
pub const Cycle = struct {
    slots: [right_slots]?Weapon = .{ .hedgecutter, .moon, null },

    pub fn holds(self: *const Cycle, weapon: Weapon) bool {
        return std.mem.indexOfScalar(?Weapon, &self.slots, weapon) != null;
    }

    // a class not held: the first filled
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
    // a held light's own charge stance and what it lets go into (the vampire's sets)
    channel,
    channeled,
    roll_attack,
    sprint_attack,
    riposte,
    parry,
    // Dreck's: held light after the chain keeps stabbing (Kittygun's: keeps firing, full auto);
    // the stuck heavy's second press rips
    flurry,
    rip,
    // Well Chain's: held light after the chain whirls on; a landed cast reels a small thing
    // in, or leaps the player to a big one (system/weapon/Wellchain.zig)
    whirl,
    reel,
    leap,
    // Reach's: a held light levels it (the stance), then runs on through the herd; a heavy
    // body just ahead ends the run in a hop back
    reach_level,
    reach_run,
    run_hop,
    // only a branch reaches these (branch.zig); the vampire's drain ends in its finisher
    late_light,
    late_heavy,
    lunge,
    back_cut,
    side_cut,
    finisher,
    // Glowy's: the thrown blade caught plain, or caught into a cut (system/weapon/Glowy.zig)
    caught,
    catch_cut,
    // a load let go at each stage (fight/form/cyborg/load.zig)
    stage1,
    stage2,
    stage3,
    stage4,
    stage5,
    // free for each of the cyborg's arms and the pirate's weapons to name in its own file: they
    // land as a light, as a heavy
    arm_light1,
    arm_light2,
    arm_light3,
    arm_light4,
    arm_heavy1,
    arm_heavy2,
    arm_heavy3,
    arm_heavy4,
};

// a class uses its first Class.lights
pub const lights = [_]Move{ .light1, .light2, .light3, .light4 };

// the moves a class's guard break opens with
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

// how hard a landed hit feels (hit stop, shake, flash: felt in system/fight/hit.zig), not by hp
// taken (kb/design/combat.txt playtest round 1); graze: a repeat that must not stall the hand;
// flown: a blow that left him (a thrown blade, a bat, a ring running out): the struck mob jolts
// alone, the world never holds for it
pub const Weight = enum { graze, flown, light, heavy, big };

/// ticks a landed blow may hold the world at most
pub const max_stop = 9;

/// how a class's blows hold the world: for so many ticks at most; `once`: a move's first bodies
/// only, those it meets later jolt alone
pub const Stop = struct { most: u8 = max_stop, once: bool = false };

pub fn weight(move: Move) Weight {
    return switch (move) {
        .flurry => .graze,
        .light1, .light2, .light3, .light4, .late_light, .roll_attack, .sprint_attack => .light,
        .back_cut, .side_cut, .whirl, .reel, .reach_level, .stage1, .stage2 => .light,
        .parry, .charge, .channel, .run_hop, .caught => .light,
        .arm_light1, .arm_light2, .arm_light3, .arm_light4 => .light,
        .heavy, .heavy2, .late_heavy, .lunge, .rip, .leap, .reach_run => .heavy,
        .stage3, .stage4, .arm_heavy1, .arm_heavy2, .arm_heavy3, .arm_heavy4 => .heavy,
        .catch_cut, .channeled => .heavy,
        .charged, .riposte, .finisher, .stage5 => .big,
    };
}

// goes off as the active part starts, instead of a blade
pub const Cast = enum(u8) {
    none,
    fork,
    fork_big,
    // the class's own system does it (system/weapon/), off the move's ticks
    own,
    twin_balls,
    fire_circle,
    inferno,
    strike,
    strike_big,
    // the hands scroll's glove sent out: the Backpfeifen, the flick, the stomp by the count
    // reached, the full count's cut in (system/weapon/Glove.zig)
    slap,
    flick,
    stomp,
    stomp_full,
};

// the body a move shows (Player.poses); sweep: the second heavy's, stab: Glowy's fencing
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
    read_glove,
    read_glove_hold,
    // the vampire's rakes: the right hand, the left, both down (fight/form/vampire.zig)
    talon_right,
    talon_left,
    talon_both,
    // the vampire's leap and cling bite: coil, leap, the bites in turn, kick off, crouch
    bite,
    // the vampire's hand drain (the bite held): the rise, the palm pulsing, the settle
    drain,
    // the drain's level 3 finisher: both fists snapped shut and wrung, the settle
    grip,
    // the vampire's sets (fight/form/vampire/): Batcall, Veinleash, Shadow, Bloodslash
    flick,
    gather,
    cloud,
    ward,
    ward_hold,
    rush,
    lash,
    lash_across,
    haul,
    tear,
    reel_hold,
    reel,
    jaws,
    jaws_hold,
    jaws_end,
    wings,
    stroke,
    abyss,
    blood_sword,
    blood_sword_back,
    blood_cleave,
    blood_storm,
    blood_last,
    forge,
    forge_throw,
    whirl_blades,
    whirl_hold,
    whirl_shot,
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
    // the haft held across, the stone up ahead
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
    // Fallow's own
    reap,
    back_reap,
    hook,
    dash,
    spin,
    // held up as the hook winds up
    fallow_guard,
    // Dreck's own; drag: the smear; plunge: the charged two hand stab; shiv_rise, shiv_run,
    // shove_stab: out of the roll, off the sprint, the riposte
    shiv,
    shiv_low,
    rip_back,
    twist,
    drag,
    plunge,
    clinch,
    hamstring,
    shiv_rise,
    shiv_run,
    shove_stab,
    glowy_throw,
    glowy_catch,
    // Kittygun's (player/Pose.zig): the bursts, the blasts and their kick, the cat let go
    kitty_burst,
    kitty_blast,
    kitty_release,
    // Ebur's: the arrow drawn and loosed, loosed from a held draw, the draw held (the drawn walk,
    // the charge)
    ebur_loose,
    ebur_release,
    ebur_draw,
    // the cyborg's: the cannon's aim and recoil, the overdrive punch's lunge
    shoot,
    punch,
};

pub const Niche = struct {
    // its system takes the stamina as the blow leaves, not the press: a hurt before costs none
    pays_late: bool = false,
    // subpixels per tick the stick walks the body while the move runs (Well Chain's whirl)
    walk: i32 = 0,
    // whole px half a side of a blow that lands only around the reach's end (the slam's shock
    // ring); with no reach it lands all around the feet (the whirl); 0: the plain reach box
    area: i32 = 0,
    // the stance a held light turns into (Reach levels for its run)
    stance: Move = .charge,
    // the move a light key still held at `chain_from` goes on into (Dreck's flurry)
    held: ?Move = null,
    // the move that follows at once when the key held through a move is let go (Reach's run
    // into a thrust)
    let_go: ?Move = null,
    // the stick turns the body while the move runs; with no stick it runs on along the facing
    steers: bool = false,
    // a held move goes on in stretches (Beast.round_over): the stick turns him between them
    turns: bool = false,
    // ticks a landed blade stays stuck in the mob at its end, waiting for the heavy press that
    // rips it out (`.rip`, Dreck's twist and rip); 0: it never sticks
    stick: u16 = 0,
    // subpixels the body dashes ahead over the active part, fast first, slowing by `ease` (the
    // cyborg's lance and punch)
    lance: i32 = 0,
    // subpixels the second and the third weapon level add to the lance (the vampire's rush)
    lance_gains: [2]i32 = @splat(0),
    // subpixels the body hops back out of reach once the blade is done (the spear's heavies),
    // over `back_hop_ticks` from `hop_wait` after its end
    back_hop: i32 = 0,
    // subpixels per tick the body steps while the blade is out, in place of `step`, when the
    // move before it hopped back (Reach's heavy2 springs in over the hop's ground); 0: `step`
    spring: i32 = 0,
    ease: ease.Curve = .cubic,
    // whole turns the body and blade make while the blade is out, through the facing's own
    // strip a quarter a frame (Fallow's spin); 0: the plain slash and contact
    whirls: u8 = 0,
    // subpixels each turn a level adds to a whirl carries the body further (`whirled`)
    turn_carry: i32 = 0,
    // Kittygun's: the rounds the move fires over its active part, one each `round_ticks`, and
    // the rounds each level adds (`volleyed`)
    rounds: u8 = 0,
    more_rounds: u8 = 0,
    // the move the chain goes on into at the top level instead (Kittygun's heavy round)
    extends: ?Move = null,
    // the move the chain goes on into from the second level on instead (Bloodslash's storm)
    from_second: ?Move = null,
    // stamina the move costs each tick it runs, in health.part; empty, a held move lets go
    drain: u16 = 0,
    // the dash breaks its wind up too, never the blow itself (the pirate's flag)
    quits: bool = false,
};

/// what one attack key of an arm does, as data; an empty one does nothing
pub const Key = struct {
    // the press starts it
    tap: ?Move = null,
    // in its place: the stick pushed, out of a dash, out of a run
    pushed: ?Move = null,
    rolled: ?Move = null,
    ran: ?Move = null,
    // in place of all of them: a foe laid open in reach
    opened: ?Move = null,
    // the key still held as the pressed move's wind up ends goes on into it (no tap: the press
    // starts it); it runs, `Niche.walk` free and the facing kept, until the key is let go
    hold: ?Move = null,
    // only out of this move's wind up, null: any's
    hold_from: ?Move = null,
    // ticks the held move runs at least, let go sooner or not
    hold_least: u16 = 0,
    // what the held move let go turns into, null: he stands free
    let_go: ?Move = null,
    // presses that each have a hold of their own (the saber's heavies)
    holds: []const Hold = &.{},
    // held it loads in any mode and goes off as it is let go: the tap, or its stage's move
    loads: bool = false,

    pub const Hold = struct { tap: Move, held: Move, let_go: Move };

    pub fn starts(self: Key) ?Move {
        return self.tap orelse self.hold;
    }

    /// what `press` goes on into, the key still held as its wind up ends
    pub fn held_from(self: Key, press: Move) ?Move {
        if (press == self.opened) return null;
        for (self.holds) |own| if (own.tap == press) return own.held;
        if (self.hold_from) |only| if (only != press) return null;
        return self.hold;
    }

    pub fn is_held(self: Key, move: Move) bool {
        for (self.holds) |own| if (own.held == move) return true;
        return self.hold == move;
    }

    /// what the held `move` let go turns into
    pub fn after(self: Key, move: Move) ?Move {
        for (self.holds) |own| if (own.held == move) return own.let_go;
        return self.let_go;
    }
};

/// swap_cancels: the swap key cuts a move from its cancel tick on
pub const Keys = struct { light: Key = .{}, heavy: Key = .{}, swap_cancels: bool = false };

pub const Spec = struct {
    windup: u16,
    active: u16,
    recover: u16,
    motion: Motion,
    // mob hp a hit takes (the blade, or the cast), 0: no hit (charge, parry); poise it
    // chips off the mob's bar
    damage: u16 = 0,
    poise: u8 = 0,
    // how far past the feet box the blade reaches and how wide it sweeps, whole px
    reach: i32 = 18,
    sweep: i32 = 26,
    // subpixels per tick the player steps forward while the blade is out
    step: i32 = fixed.sub(0.5),
    // whole points
    stamina: u16 = 0,
    mana: u16 = 0,
    cast: Cast = .none,
    chain: ?Move = null,
    chain_heavy: Move = .heavy,
    spell: ?Move = null,
    chain_from: u16 = never,
    cancel_from: u16 = never,
    // the roll or parry cancel opens this early once the blade landed
    cancel_hit: u16 = never,
    invulnerable: bool = false,
    // a hit while the blade comes and is out does not break the move (Bridgebreaker)
    armor: bool = false,
    // the key held through the wind up turns it into the charge stance
    charges: bool = false,
    smear: SheetStrip.Smear = .baked,
    // subpixels per tick a struck mob is pushed past its own stagger, 0: only the stagger
    knock: i32 = 0,
    niche: Niche = .{},

    pub fn total(self: Spec) u16 {
        return self.windup + self.active + self.recover;
    }

    pub fn out(self: Spec, ticks: u32) bool {
        return ticks >= self.windup and ticks < self.windup + self.active;
    }

    pub fn whirling(self: Spec, ticks: u32) bool {
        return self.niche.whirls > 0 and self.out(ticks);
    }

    // the tick a roll or parry may cut the move
    pub fn cancel_at(self: Spec, ticks: u32, landed: bool) u16 {
        if (self.niche.quits and ticks < self.windup) return 0;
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

    // subpixels the lance carries the body from tick `ticks` of the move to the next; the steps
    // add up to the whole lance
    pub fn lance_step(self: Spec, ticks: u32) i32 {
        if (self.niche.lance == 0 or !self.out(ticks)) return 0;
        const tick_out: u32 = ticks - self.windup;
        return self.lanced(tick_out + 1) - self.lanced(tick_out);
    }

    fn lanced(self: Spec, ticks_out: u32) i32 {
        const share = @as(f32, @floatFromInt(ticks_out)) / @as(f32, @floatFromInt(self.active));
        const lance: f32 = @floatFromInt(self.niche.lance);
        return @intFromFloat(@round(lance * ease.out(self.niche.ease, share)));
    }

    pub fn check_units(comptime self: Spec) void {
        inline for (.{ self.reach, self.sweep, self.niche.area }) |size| fixed.check_px(size);
        inline for (.{ self.step, self.knock, self.niche.walk, self.niche.spring }) |speed| {
            fixed.check_speed(speed);
        }
        inline for (.{ self.niche.lance, self.niche.back_hop, self.niche.turn_carry }) |length| {
            fixed.check_length(length);
        }
    }
};

pub const hop_wait = 4;
pub const back_hop_ticks = 12;

pub const never = std.math.maxInt(u16);
pub const Table = std.enums.EnumArray(Move, Spec);

// spell: the spell press's move, `finale` after a finisher; a scroll
// casts on the attack keys and has no parry, riposte or branch
pub const Class = struct {
    kind: Kind = .blade,
    // the bag holds it (the blades and the scrolls)
    bag: bool = false,
    // every class starts from the hedgecutter's (fight/class.zig class)
    moves: Table = .initFill(unreleased),
    lights: u8 = 3,
    // its lights say themselves what follows them; else each goes on into the next
    own_chains: bool = false,
    // its system plays its swings on their own ticks, no move starts with one
    own_swings: bool = false,
    spell: ?Move = null,
    finale: ?Move = null,
    armor: bool = false,
    mob_bonus: u16 = 0,
    // the specialties: mob hp a light chain landed whole adds to the next landed swing
    // (`Edge`); heavies open a tucked or braced mob in one blow
    hone: u16 = 0,
    guard_break: bool = false,
    // an arm says its presses itself; null: the keys every blade has
    keys: ?Keys = null,
    // the moves at the second and third weapon level, null: the first's at every level
    raised: ?*const [2]Table = null,
    // each light in a row comes sooner and reaches further, up to `momentum_steps`; any other
    // move or a pause drops it (Well Chain)
    momentum: bool = false,
    // a heavy class's own roll; null rolls as the form does
    roll: ?Roll = null,
    // with a roll of its own its charge walks all the same
    strides: bool = false,
    // its hold's times (the glove's count runs longer)
    charge: Charge = .{},
    // its hits draw their own look (the talons as their mockup drew it): no sparks or oil
    // thrown off them
    own_hit_look: bool = false,
    stop: Stop = .{},
    // the weapon level from which its charge may walk (the drain's second), null: never
    walks_from: ?u2 = 1,

    // a light past the class's chain is never reached
    pub fn uses(self: Class, move: Move) bool {
        const light_index = std.mem.indexOfScalar(Move, &lights, move) orelse return true;
        return light_index < self.lights;
    }

    // the held heavy key charges the class's charged move and a held light only swings (the
    // user 2026-12-13, kb/design/combat.txt weapon key map; a held niche still goes on: Dreck's
    // flurry); Reach, Well Chain, the scrolls and the forms keep their own holds
    pub fn heavy_charges(comptime built: Class) Class {
        var out = built;
        for (lights) |move| out.moves.getPtr(move).charges = false;
        const heavy = out.moves.getPtr(.heavy);
        if (heavy.windup >= built.charge.full) @compileError("a heavy that charges past its start");
        heavy.charges = true;
        return out;
    }

    // a class that keeps its holds as its moves set them
    pub fn keeps_holds(comptime built: Class) Class {
        return built;
    }
};

/// speed: subpixels a tick
pub const Roll = struct { ticks: u16, speed: i32, stamina: u16 };
// the heavy classes roll shorter and slower (kb/design/combat.txt roll weight)
pub const heavy_roll: Roll = .{ .ticks = 30, .speed = fixed.sub(2.1), .stamina = 6 };
// a roll out of a run goes further, faster, dearer; the pad lets go of its run to tap the roll,
// so a run this many ticks back still counts
pub const sprint_roll_grace = 20;
const sprint_roll_length_tenths = 13;
const sprint_roll_pace_tenths = 14;
const sprint_roll_stamina = 2;

pub fn sprinted(roll: Roll) Roll {
    return .{
        .ticks = (roll.ticks * sprint_roll_length_tenths + 5) / 10,
        .speed = @divTrunc(roll.speed * sprint_roll_pace_tenths, 10),
        .stamina = roll.stamina + sprint_roll_stamina,
    };
}

pub const momentum_steps = 3;
pub const momentum_ticks = 1;
const momentum_px = 2;

pub fn hastened(light: Spec, steps: u2) Spec {
    const sooner: u16 = @as(u16, steps) * momentum_ticks;
    var out = light;
    out.windup -= sooner;
    out.chain_from -|= if (light.chain_from == never) 0 else sooner;
    out.cancel_from -|= if (light.cancel_from == never) 0 else sooner;
    out.cancel_hit -|= if (light.cancel_hit == never) 0 else sooner;
    out.reach += @as(i32, steps) * momentum_px;
    return out;
}

/// a whirl `more` turns longer at the same pace, its carry `Niche.turn_carry` further a turn
pub fn whirled(whirl: Spec, more: u2) Spec {
    const quarter_ticks = whirl.active / (whirl_turn_quarters * whirl.niche.whirls + 1);
    const added: u16 = @intCast(whirl_turn_quarters * more * quarter_ticks);
    const carry = whirl.step * @as(i32, whirl.active) + whirl.niche.turn_carry * @as(i32, more);

    var out = whirl;
    out.niche.whirls += more;
    out.active += added;
    // a float temporary: the release lib takes no runtime integer divide (agent/tool/hot.zig)
    const ticks: f32 = @floatFromInt(out.active);
    out.step = @intFromFloat(@as(f32, @floatFromInt(carry)) / ticks);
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
        .step = fixed.sub(80.0 / 18.0),
        .cancel_from = 36,
        .niche = .{ .whirls = 2, .turn_carry = fixed.sub(20) },
    };
    try std.testing.expectEqual(whirl, whirled(whirl, 0));
    const carries = [_]i32{ fixed.sub(100), fixed.sub(120) };
    for ([_]u2{ 1, 2 }, [_]u16{ 26, 34 }, carries) |more, active, carry| {
        const longer = whirled(whirl, more);
        try std.testing.expectEqual(active, longer.active);
        try std.testing.expectEqual(2 + @as(u8, more), longer.niche.whirls);
        const carried = longer.step * @as(i32, longer.active);
        try std.testing.expect(@abs(carried - carry) < longer.active);
        try std.testing.expectEqual(whirl.cancel_from + active - whirl.active, longer.cancel_from);
        var turns: u32 = 0;
        for (0..longer.windup + longer.active) |k| {
            turns += @intFromBool(whirl_turn(longer, @intCast(k)) != null);
        }
        try std.testing.expectEqual(@as(u32, longer.niche.whirls), turns);
    }
}

pub const round_ticks = 3;

/// a volley `gain` levels up: its rounds more and its active part longer at the same pace; at the
/// top level its chain goes on into `Niche.extends`
pub fn volleyed(volley: Spec, gain: u2) Spec {
    const more: u16 = @as(u16, volley.niche.more_rounds) * gain;
    const added = more * round_ticks;
    var out = volley;
    out.niche.rounds += @intCast(more);
    out.active += added;
    out.cancel_from +|= if (volley.cancel_from == never) 0 else added;
    out.cancel_hit +|= if (volley.cancel_hit == never) 0 else added;
    out.chain_from +|= if (volley.chain_from == never) 0 else added;
    if (gain == 2) if (volley.niche.extends) |top| {
        out.chain = top;
    };
    return out;
}

test "a volley a level up: its rounds at the same pace, the top level's chain extended" {
    const burst: Spec = .{
        .windup = 4,
        .active = 9,
        .recover = 8,
        .motion = .shoot,
        .chain = .light1,
        .chain_from = 15,
        .cancel_from = 16,
        .niche = .{ .rounds = 3, .more_rounds = 2, .extends = .finisher },
    };
    try std.testing.expectEqual(burst, volleyed(burst, 0));
    const second = volleyed(burst, 1);
    try std.testing.expectEqual(@as(u8, 5), second.niche.rounds);
    try std.testing.expectEqual(burst.active + 2 * round_ticks, second.active);
    try std.testing.expectEqual(burst.chain_from + 2 * round_ticks, second.chain_from);
    try std.testing.expectEqual(@as(?Move, .light1), second.chain);
    const top = volleyed(burst, 2);
    try std.testing.expectEqual(@as(u8, 7), top.niche.rounds);
    try std.testing.expectEqual(@as(?Move, .finisher), top.chain);
}

/// `damage` a blade `gain` levels over its first deals: +10% of it a level, rounded
pub fn leveled(damage: u16, gain: u2) u16 {
    return @intCast((@as(u32, damage) * (10 + @as(u32, gain)) + 5) / 10);
}

// a riposte deals this many of the class's heavies; a mob it leaves alive stays staggered
// this many ticks past the riposte's end, so the player acts first
pub const riposte_heavies = 3;
pub const riposte_lead = 10;

// a move the class never starts: a release with no arm, another class's own
pub const unreleased: Spec = .{ .windup = 0, .active = 0, .recover = 1, .motion = .shoot };

// a press waits this long for its move to be able to start; one still alive as the running move's
// blade comes out, or made since, waits for its chain (Player.buffer_waits)
pub const buffer_ticks = 10;
// a held move that charges turns into the charge stance at the end of its wind up; let go
// before `charge_min` ticks of holding: the pressed move, before `charge_full`: a heavy, after:
// the charged swing (it goes off by itself at `charge_max`)
pub const charge_min = 12;
pub const charge_full = 45;
pub const charge_max = 150;

/// a class's hold in ticks: charging from `min`, full at `full`, gone off by itself at `max`
pub const Charge = struct {
    min: u32 = charge_min,
    full: u32 = charge_full,
    max: u32 = charge_max,
};
// a light attack this soon after a roll is a roll attack; after this much running, a
// sprint attack
pub const roll_attack_grace = 6;
pub const sprint_min = 20;

pub const Press = enum(u8) { none, light, heavy, roll, parry, spell };

/// the mana a cast takes as it goes off (kb/design/combat.txt spell costs): a charged cast its
/// whole price, never the pressed one's too; putting the lit fire circle out is free
pub fn mana_price(move_spec: Spec, circle_lit: bool) u16 {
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

test "a blade level adds a tenth of the move's damage, rounded" {
    const t = std.testing;
    try t.expectEqual(@as(u16, 10), leveled(10, 0));
    try t.expectEqual(@as(u16, 13), leveled(10, 3));
    try t.expectEqual(@as(u16, 33), leveled(30, 1));
    try t.expectEqual(@as(u16, 6), leveled(5, 1));
    try t.expectEqual(@as(u16, 4), leveled(4, 1));
    try t.expectEqual(@as(u16, 0), leveled(0, 3));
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
    _ = @import("Edge.zig");
    _ = @import("balance.zig");
}
