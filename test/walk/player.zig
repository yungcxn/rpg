//! the player's move logic walked whole: every reachable state checked

// every state reachable from the start under every input class, each one checked; a finite
// abstraction of Player (position, the drawing clock and fields the logic never reads in a
// state left out, counters clamped where the logic stops telling them apart), so a pass is
// a proof for the logic, not a sample
const std = @import("std");
const fixed = @import("engine:fixed.zig");
const sim = @import("sim");
const load = sim.load;
const walk = @import("../walk.zig");
const frontier = @import("frontier.zig");

// the player walk passed 2^20 with the moon sword (2026-12-08): every class walked whole
const max_states = 1 << 21;
const center = fixed.from_floats(walk.center);

comptime {
    walk.covers(sim.Player, &.{
        "mode",         "mode_ticks", "move",       "buffered", "buffer_age",
        "buffer_waits", "hold",       "hold_heavy", "landed",   "charge_from",
        "since_roll",   "niche",      "form",       "morph_to", "weapon",
        "arms",         "since_run",  "rolling",    "sets",     "hats",
        "swap_again",   "beast",      "gain",       "alien",
    }, .{
        .pos = "every step starts at walks.center (step_held): the logic is position free",
        .prev_pos = "every step starts at walks.center (step_held)",
        .dir = "every step faces down; the four sticks of `dirs` stand for every stick",
        .roll_vel = "the roll's motion: position only",
        .last_step = "last tick's travel, read only as a carried attack's speed: position only",
        .entry_step = "a carried attack's wind up speed: position only",
        .knock = "the walk hurts nothing: no knock ever starts",
        .camera_lag = "the camera's trail, set by Game after the tick: the view only",
        .ledge_hop = "the walk's open ground has no ledge",
        .grip = "the walk has no mob to grip the player",
        .edge = "whetted, spent and rusted by systems outside update: every step of its weapon " ++
            "is taken dull and bright (`edges`)",
        .scariness = "the wolf's body: how he looks, his time as the wolf, the length of his " ++
            "change into him (one level walked); his weapons' levels are the beast's",
        .coat = "the vampire's body level: drawing, and the blood fed by systems outside update",
        .level = "the walk stays at the first: a tick more untouchable each (test_boot_fire.zig)",
        .chassis = "the cyborg's body level: drawing only (player/form/cyborg.zig body_level)",
        .pool = "the water his hat went through: drawing only",
        .knocked_press = "the walk hurts nothing: no knock ever starts",
        .reeled = "the walk hurts nothing: no knock ever starts",
        .tired = "the last input's bar, kept for drawing only",
        .trail = "the dash trail: drawing only (check_forms bounds its length)",
        .trail_len = "the dash trail: drawing only (check_forms bounds it)",
        .events = "this tick's outputs, cleared by every update",
        .lags = "the walk never slows him: false throughout (system/fight/test_ail.zig slows him)",
        .zombie = "a blow he took, a run to halt from, sword and door: none moves him",
        .dragon = "a blow he took, a run to brake from, his breath: none starts a move",
        .blood = "the vampire's stacks, fed and spent by systems outside Player.update",
    });
}

const Key = struct {
    mode: sim.Player.Mode,
    mode_ticks: u32,
    move: sim.combat.Move,
    buffered: sim.combat.Press,
    buffer_age: u8,
    buffer_waits: bool,
    hold: bool,
    hold_heavy: bool,
    landed: bool,
    charge_from: sim.combat.Move,
    since_roll: u16,
    since_run: u16,
    roll_ticks: u16,
    running: u16,
    form: sim.fight_form.Id,
    morph_to: sim.fight_form.Id,
    weapon: sim.combat.Weapon,
    arm: sim.arm_band.Arm,
    set: sim.weapon_set.Id,
    hat: sim.fight_form_pirate.Hat,
    swap_again: bool,
    released: u3,
    momentum: u2,
    stuck: u16,
    beast: BeastKey,
    alien: @FieldType(sim.Player, "alien"),
};

// read only in the werewolf's form: his weapon, how he stands with it, whose ticks go by its level
const BeastKey = struct {
    set: sim.fight_form_wolf.Set = .claws,
    count: u2 = 0,
    turn: u2 = 0,
    gain: u2 = 0,
    spent: bool = false,
    // the breaths a move of the howl began with, no other weapon asks
    from: u2 = 0,
    // read only in the change of weapon
    change: sim.FightFormWolfChange = .{},

    // where his tree is comes from outside (`stances`); `halts`, `left`, `dark`: drawing only,
    // `lean`: the way the long howl goes
    fn of(player: *const sim.Player) BeastKey {
        if (player.form != .wolf) return .{};
        const how = player.beast.how;
        return .{
            .set = player.beast.held.set,
            .count = how.count,
            .turn = how.turn,
            .gain = player.gain,
            .spent = how.spent,
            .from = if (player.beast.held.set == .howl) how.from else 0,
            .change = if (player.mode == .swap) player.beast.change else .{},
        };
    }
};

fn key(player: *const sim.Player) Key {
    const attack = player.mode == .attack;
    return .{
        .mode = player.mode,
        .mode_ticks = if (free(player.mode)) 0 else ticks_told(player),
        .move = if (attack) player.move else .light1,
        .buffered = player.buffered,
        .buffer_age = if (player.buffered == .none) 0 else @min(
            player.buffer_age,
            sim.combat.buffer_ticks + 1,
        ),
        .buffer_waits = player.buffered != .none and player.buffer_waits,
        .hold = attack and player.hold,
        .hold_heavy = attack and player.hold and player.hold_heavy,
        .landed = attack and player.landed,
        .charge_from = if (attack and holding(player.move)) player.charge_from else .light1,
        .since_roll = @min(player.since_roll, sim.combat.roll_attack_grace + 1),
        // an attack or a roll starts the count over past the grace; a morph outlasts it
        .since_run = if (free(player.mode))
            @min(player.since_run, sim.combat.sprint_roll_grace + 1)
        else
            0,
        // the roll's speed and stamina are position and the game's: only its length is logic
        .roll_ticks = if (player.mode == .roll) player.rolling.ticks else 0,
        .running = if (player.mode == .run)
            @min(player.niche.run_ticks, sim.combat.sprint_min)
        else
            0,
        .form = player.form,
        .morph_to = if (player.mode == .morph) player.morph_to else .human,
        // the dash trail is read by drawing only; the hand's class is read only in the human
        // form (a form fights with its own, `fighter`, and swaps its own or nothing); a change
        // back ends idle, a state the hand's swaps reach with any class
        .weapon = if (player.form == .human) player.weapon else .hedgecutter,
        // read only in the cyborg form (fighter, the hold, the swap: all through `Form.arms`);
        // a change into it ends idle, a state its swaps reach with any arm
        .arm = if (player.form == .cyborg) player.arms.held else .saber,
        // read only in the vampire form (fighter, the swap)
        .set = if (player.form == .vampire) player.sets.set else .slash_drink,
        // read only in the pirate form (fighter, the bow)
        .hat = if (player.form == .pirate) player.hats.set else .tricorn,
        .swap_again = player.swap_again,
        // read only by the pick of a waiting light press of a class that releases
        .released = if (player.buffered == .light and player.releases())
            player.arms.release_stage orelse 0
        else
            0,
        // a momentum class's lights in a row hasten its lights (spec); a new move outside an
        // attack starts the row over
        .momentum = if (attack) player.niche.momentum else 0,
        // a sticking blade's ticks in its mob (stuck_in), reset by every new move
        .stuck = if (attack) player.niche.stuck else 0,
        .beast = .of(player),
        // read only in the alien's form: his weapon, the fire he carries from move to move
        .alien = if (player.form == .alien) player.alien else .{},
    };
}

// where a tree of his may be on any tick: the run moves it, not his logic; other weapons have none
fn stances(player: *const sim.Player) []const sim.WolfStand.Tree {
    const planted = player.form == .wolf and player.beast.held.set == .tree;
    return if (planted) std.enums.values(sim.WolfStand.Tree) else &.{.held};
}

// by night his night runs a tick twice now and then
fn paces(player: *const sim.Player) []const bool {
    const hastened = player.form == .wolf and player.beast.held.set == .night;
    return if (hastened) &.{ false, true } else &.{false};
}

// the Hedgecutter's edge turns bright or dull between any two ticks, no other weapon asks it
fn edges(player: *const sim.Player) []const sim.Edge {
    const dull: sim.Edge = .{};
    const bright: sim.Edge = .{ .thirds = sim.Edge.whole, .blows = sim.Edge.lasts };
    return if (player.fighter() == .hedgecutter) &.{ dull, bright } else &.{dull};
}

// a hold's ticks are read only against its full charge and its most (`Player.charging`): past the
// full one they are all one state up to the last, which the walk steps too (`ages_at`)
fn ticks_told(player: *const sim.Player) u32 {
    // an arm's held move runs until its key is let go
    if (arm_holds(player)) return @min(player.mode_ticks, held_told(player));
    if (player.mode != .attack or !holding(player.move)) return player.mode_ticks;
    const charge = sim.class.by_weapon.getPtrConst(player.fighter()).charge;
    const last = charge.max - 1;
    if (player.mode_ticks >= last) return player.mode_ticks;
    return @min(player.mode_ticks, charge.full + 1);
}

// the ticks a held move knows apart (tests below): past the one it may be cancelled from and the
// one it may be let go from none differs; the werewolf's change as they go on, each done by then;
// `combat.never` is a tick too, 18 minutes in: his bar is empty long before, it is not walked to
fn held_told(player: *const sim.Player) u32 {
    if (player.form == .wolf) return beast_told;
    var told: u32 = 0;
    for ([_]u16{ player.spec().cancel_from, player.key_held_on().?.hold_least }) |tick| {
        if (tick != sim.combat.never) told = @max(told, tick);
    }
    return told;
}

// the ticks a state is stepped from: its own, and for a hold past its full charge its last
fn ages_at(player: *const sim.Player, out: *[2]u32) []const u32 {
    out[0] = player.mode_ticks;
    if (player.mode != .attack or !holding(player.move)) return out[0..1];
    const charge = sim.class.by_weapon.getPtrConst(player.fighter()).charge;
    out[1] = charge.max - 1;
    const folded = player.mode_ticks > charge.full and player.mode_ticks < out[1];
    return out[0..if (folded) 2 else 1];
}

const beast_told = 160;

test "werewolf logic: his held moves tell nothing new past the ticks the walk knows apart" {
    for (std.enums.values(sim.fight_form_wolf.Set)) |set| for (0..3) |gain| {
        var player = sim.Player.init(center);
        player.form = .wolf;
        player.gain = @intCast(gain);
        player.beast.held.set = set;
        const keys = player.keys() orelse continue;
        for ([_]sim.combat.Key{ keys.light, keys.heavy }) |own| {
            const held = own.hold orelse continue;
            for (0..4) |count| {
                player.beast.how.count = @intCast(count);
                var told = player.beast;
                for (0..beast_told) |tick| told.moves_on(held, false, @intCast(tick), gain);
                var later = told;
                for (beast_told..4 * beast_told) |tick| {
                    later.moves_on(held, false, @intCast(tick), gain);
                }
                try std.testing.expectEqual(told.how, later.how);
            }
        }
    };
}

test "player logic: a held move of an arm or a hat steps the same on any tick past those told" {
    const gpa = std.testing.allocator;
    const inputs: Inputs = try .init(gpa, .{ .swaps = true, .morphs = true });
    defer inputs.deinit(gpa);
    var start = sim.Player.init(center);
    start.arms.levels = sim.fight_form_cyborg.full;
    start.hats.levels = .initFill(3);
    var held_moves: usize = 0;
    for (std.enums.values(sim.arm_band.Arm)) |arm| {
        var player = start;
        player.form = .cyborg;
        player.arms.held = arm;
        held_moves += try same_past_told(player, &inputs);
    }
    for (std.enums.values(sim.fight_form_pirate.Hat)) |hat| {
        var player = start;
        player.form = .pirate;
        player.hats.set = hat;
        held_moves += try same_past_told(player, &inputs);
    }
    try std.testing.expect(held_moves > 10);
}

fn same_past_told(start: sim.Player, inputs: *const Inputs) !usize {
    const keys = start.keys() orelse return 0;
    var n: usize = 0;
    for (std.enums.values(sim.combat.Move)) |move| for ([_]bool{ false, true }) |heavy| {
        const own = if (heavy) keys.heavy else keys.light;
        if (!own.is_held(move)) continue;
        n += 1;
        for ([_]bool{ false, true }) |landed| for (presses) |waiting| {
            var player = start;
            player.mode = .attack;
            player.move = move;
            player.hold = true;
            player.hold_heavy = heavy;
            player.landed = landed;
            player.buffered = waiting;
            player.buffer_waits = waiting != .none;
            const told = held_told(&player);
            for (inputs.of(&player)) |place| {
                player.mode_ticks = told;
                const input = inputs.all[place];
                const want = step(player, input);
                for ([_]u32{ told + 1, told + 2, 3 * told + 61, sim.combat.never - 2 }) |later| {
                    player.mode_ticks = later;
                    var now = step(player, input);
                    if (now.events.pressed) |*pressed| pressed.tick = told;
                    const same = std.meta.eql(key(&now), key(&want)) and
                        std.meta.eql(now.events, want.events);
                    if (!same) return fail("a tick past those told", player, input, now);
                }
            }
        };
    };
    return n;
}

// a stance a held key charges in
fn holding(move: sim.combat.Move) bool {
    return move == .charge or move == .channel;
}

fn free(mode: sim.Player.Mode) bool {
    return mode == .idle or mode == .walk or mode == .run;
}

// the stick as the branch rows read it, against a player always facing down (`step` turns
// it back: the facing is read only through `Player.stick`, and a diagonal counts by its part
// along the facing, so these four stand for every stick): none, forward, back, side
const dirs = [_][2]i2{ .{ 0, 0 }, .{ 0, 1 }, .{ 0, -1 }, .{ 1, 0 } };
const presses = std.enums.values(sim.combat.Press);
// the ring is read only with the morph key, so it rides on it: no ring, the wolf's, the
// cyborg's (a ring that cannot change yet reaches the player as no ring)
const Extra = enum { none, swap, morph, morph_wolf, morph_cyborg };
// the keys held: none, the attack (a blade's or a fire scroll's charge), the heavy (the thunder
// scroll's charge); both at once reads as the attack's for every class
const Held = enum { none, attack, heavy };
const helds = std.enums.values(Held);
const Bars = struct { tired: bool, mana: u16 };
const bars = [_]Bars{
    .{ .tired = false, .mana = 100 },
    .{ .tired = true, .mana = 100 },
    .{ .tired = false, .mana = 0 },
};

fn input_count() usize {
    return dirs.len * 2 * presses.len * helds.len * bars.len * 2 * std.enums.values(Extra).len * 2;
}

fn input_at(i: usize) sim.Player.Input {
    var rest = i;
    const dir = dirs[rest % dirs.len];
    rest /= dirs.len;
    const run = rest % 2 == 1;
    rest /= 2;
    const press = presses[rest % presses.len];
    rest /= presses.len;
    const held = helds[rest % helds.len];
    rest /= helds.len;
    const bar = bars[rest % bars.len];
    rest /= bars.len;
    const riposte = rest % 2 == 1;
    rest /= 2;
    const extras = std.enums.values(Extra).len;
    const extra: Extra = @fromBackingInt(@intCast(rest % extras));
    rest /= extras;
    const landed = rest % 2 == 1;
    return .{
        .landed = landed,
        .x = dir[0],
        .y = dir[1],
        .run = run,
        .press = press,
        .attack_held = held == .attack,
        .heavy_held = held == .heavy,
        .tired = bar.tired,
        .mana = bar.mana,
        .riposte_ok = riposte,
        .cycle_right = extra == .swap,
        .morph = extra != .none and extra != .swap,
        .ring = switch (extra) {
            .morph_wolf => .wolf,
            .morph_cyborg => .cyborg,
            .none, .swap, .morph => null,
        },
    };
}

fn step(player: sim.Player, input: sim.Player.Input) sim.Player {
    return step_held(player, input, player.arms.charge);
}

// a step from `p` with the hold at `held` ticks
fn step_held(player: sim.Player, input: sim.Player.Input, held: u16) sim.Player {
    var next = player;
    next.arms.charge = held;
    next.dir = .down;
    next.pos = center;
    next.prev_pos = center;
    next.update(input, &walk.empty);
    // the charge is read only as the level a release goes off at: the walk pins it to none
    // and lets every release go off at any level the arm reaches, from any state
    // (`releases_at`), a superset of the real holds; the hold itself is walked whole alone
    next.arms.charge = 0;
    return next;
}

// the charges a state is stepped from: none, and for a class that releases, a hold at each
// level the arm reaches (let go: that level goes off)
fn releases_at(
    p: sim.Player,
    in: sim.Player.Input,
    out: *[load.stages + 1]u16,
) []const u16 {
    out[0] = 0;
    if (!p.releases() or in.attack_held) return out[0..1];
    const cap = load.cap(p.arms.levels.get(p.arms.held));
    for (load.at[0..cap], 1..) |at, k| out[k] = at;
    return out[0 .. @as(usize, cap) + 1];
}

// inputs a state never reads are walked once: run, swap and morph only matter where a free stance
// can start (every tick of a free state, the last tick of a move, any of one an empty bar ends, a
// roll's end), swap where it cuts an arm's move too, a landed blade only inside a move it has not
// landed in, mana where a move of his costs any, an opened foe where a light or a heavy may start;
// `check_told` holds it to that
const Reads = packed struct(u6) {
    runs_and_morphs: bool,
    swaps: bool,
    lands: bool,
    pays_mana: bool,
    // a light may start with no press: a hold's end, a load let go
    feeds: bool,
    // the press that waits is a light or a heavy
    strikes_next: bool,

    const Bits = @typeInfo(Reads).@"struct".backing_integer.?;
    const all_of_them = 1 << @bitSizeOf(Reads);

    fn of(player: *const sim.Player) Reads {
        const attack = player.mode == .attack;
        const spec = player.spec();
        const unfinished = attack and spec.niche.let_go == null and
            (holding(player.move) or player.mode_ticks + 1 < spec.total());
        const midway = unfinished or player.mode == .morph;
        const bows = player.mode == .swap and player.form == .pirate and
            player.mode_ticks + 1 < sim.fight_form_pirate.swap_ticks;
        const keys = player.keys();
        const cut = attack and if (keys) |own| own.swap_cancels else false;
        const fed = attack and (spec.niche.let_go != null or spec.niche.held != null);
        return .{
            .runs_and_morphs = !midway and !bows,
            .swaps = !midway or cut,
            // a blade that landed stays landed until its move is over
            .lands = attack and !player.landed,
            .pays_mana = switch (player.form) {
                .cyborg => arms_pay_mana,
                .wolf => beasts_pay_mana,
                .human, .vampire, .pirate, .alien, .zombie, .dragon => true,
            },
            .feeds = fed or player.releases(),
            .strikes_next = strikes(player.buffered),
        };
    }

    // the input a state steps by the same as by `input`
    fn told(self: Reads, input: sim.Player.Input) sim.Player.Input {
        var out = input;
        if (!self.runs_and_morphs) {
            out.run = false;
            out.morph = false;
            out.ring = null;
        }
        if (!self.swaps) out.cycle_right = false;
        if (!self.lands) out.landed = false;
        // the first of `bars` that is as tired
        if (!self.pays_mana) out.mana = bars[0].mana;
        const struck = if (input.press == .none) self.strikes_next else strikes(input.press);
        if (!struck and !self.feeds) out.riposte_ok = false;
        return out;
    }

    fn reads(self: Reads, input: sim.Player.Input) bool {
        return std.meta.eql(input, self.told(input));
    }
};

fn strikes(press: sim.combat.Press) bool {
    return press == .light or press == .heavy;
}

const arms_pay_mana = pays: {
    @setEvalBranchQuota(100_000);
    break :pays for (std.enums.values(sim.arm_band.Arm)) |arm| {
        if (pays_mana(sim.fight_form_cyborg.weapon(arm))) break true;
    } else false;
};

const beasts_pay_mana = pays: {
    @setEvalBranchQuota(100_000);
    break :pays for (std.enums.values(sim.fight_form_wolf.Set)) |set| {
        if (pays_mana(sim.fight_form_wolf.weapon_of(set))) break true;
    } else false;
};

fn pays_mana(weapon: sim.combat.Weapon) bool {
    const about = sim.class.by_weapon.getPtrConst(weapon);
    for (about.moves.values) |spec| if (spec.mana > 0) return true;
    for (about.raised orelse &.{}) |*level| {
        for (level.values) |spec| if (spec.mana > 0) return true;
    }
    return false;
}

// the inputs of a walk's hands by what a state reads of them, made once a walk
const Inputs = struct {
    hands: Hands,
    all: []sim.Player.Input,
    // places in `all`
    by_reads: [Reads.all_of_them][]const u16,
    places: []u16,

    fn init(gpa: std.mem.Allocator, hands: Hands) !Inputs {
        var made: Inputs = .{
            .hands = hands,
            .all = try gpa.alloc(sim.Player.Input, input_count()),
            .by_reads = undefined,
            .places = try gpa.alloc(u16, Reads.all_of_them * input_count()),
        };
        for (made.all, 0..) |*input, i| {
            input.* = input_at(i);
            input.cycle = hands.cycle;
        }
        var n: usize = 0;
        for (&made.by_reads, 0..) |*list, bits| {
            const reads: Reads = @bitCast(@as(Reads.Bits, @intCast(bits)));
            const from = n;
            for (made.all, 0..) |input, i| {
                const unusable = (input.cycle_right and !hands.swaps) or
                    (input.morph and !hands.morphs);
                if (unusable or !reads.reads(input)) continue;
                made.places[n] = @intCast(i);
                n += 1;
            }
            list.* = made.places[from..n];
        }
        return made;
    }

    fn deinit(self: *const Inputs, gpa: std.mem.Allocator) void {
        gpa.free(self.all);
        gpa.free(self.places);
    }

    fn of(self: *const Inputs, player: *const sim.Player) []const u16 {
        return self.by_reads[@as(Reads.Bits, @bitCast(Reads.of(player)))];
    }
};

fn fail(
    comptime what: []const u8,
    was: sim.Player,
    input: sim.Player.Input,
    now: sim.Player,
) walk.Fail {
    std.debug.print("invariant: " ++ what ++ "\n  from {any}\n  input {any}\n  to {any}\n", .{
        key(&was), input, key(&now),
    });
    return error.Invariant;
}

fn check_step(was: sim.Player, input: sim.Player.Input, now: sim.Player) walk.Fail!void {
    const unstarted_spend = now.events.started == null and now.events.spend != 0;
    if (unstarted_spend) return fail("spend without a start", was, input, now);
    if (input.tired and now.events.spend > 0) {
        return fail("stamina spent on an empty bar", was, input, now);
    }
    if (now.buffered != .none and now.buffer_age > sim.combat.buffer_ticks)
        return fail("a press older than the buffer waits", was, input, now);
    if (now.mode == .attack) {
        const spec = now.spec();
        const charge = sim.class.by_weapon.getPtrConst(now.fighter()).charge;
        const limit = if (holding(now.move)) charge.max else spec.total();
        if (now.mode_ticks >= limit and !arm_holds(&now))
            return fail("a move past its end", was, input, now);
        if (now.move == .parry and !now.shape().can_parry)
            return fail("a form parries that cannot", was, input, now);
    }
    if (now.form == .wolf) try check_beast(was, input, now);
    const bows = now.mode == .swap and now.form != .wolf;
    if (bows and now.mode_ticks >= sim.fight_form_pirate.swap_ticks)
        return fail("a bow past its end", was, input, now);
    if (bows and now.form != .pirate)
        return fail("a bow with no hat", was, input, now);
    if (now.mode == .roll and now.mode_ticks >= now.rolling.ticks)
        return fail("a roll past its end", was, input, now);
    try check_forms(was, input, now);
    if (now.events.started) |move| {
        const spec = sim.class.spec(now.fighter(), move);
        const upgrade = was.mode == .attack and holding(was.move);
        if (!upgrade and spec.mana > input.mana) {
            return fail("a spell without mana", was, input, now);
        }
        // a hold let go goes off on an empty bar, free (the check above): its press was paid
        const goes_free = upgrade or move == .riposte or arm_holds(&was);
        if (!goes_free and input.tired and spec.stamina > 0)
            return fail("a paid move on an empty bar", was, input, now);
    }
    const freed = free(now.mode) or now.events.started != null or now.mode == .roll or
        now.mode == .swap;
    const swaps_none = was.shape().weapon != null and was.shape().sets == .none;
    if (now.events.swapped and (swaps_none or !freed))
        return fail("a swap outside a free stance", was, input, now);
}

// the werewolf's change of weapon: never past the end of its half, the old one his until it is off
// him, from there on the new one; his weapon changes by nothing else
fn check_beast(was: sim.Player, input: sim.Player.Input, now: sim.Player) walk.Fail!void {
    const beast = &now.beast;
    if (now.mode != .swap) {
        const own = was.beast.held.set == beast.held.set;
        return if (own) {} else fail("a weapon changed outside its change", was, input, now);
    }
    const levels = beast.held.levels;
    if (now.mode_ticks >= beast.change.ticks_of(levels))
        return fail("a change of weapon past its half", was, input, now);
    const is_off = beast.change.is_off(now.mode_ticks, levels);
    const his = if (is_off) beast.change.to else beast.change.from;
    if (beast.held.set != his)
        return fail("the weapon he has is not the change's", was, input, now);
    if (now.gain != levels.get(his) - 1)
        return fail("he strikes at another weapon's level", was, input, now);
}

// the form rules: a form changes only where a change ends; a tap starts the change into the
// active ring's form (none: nothing changes, the no ring cue), the human back from any form;
// a change is never turned or called off; a scroll starts only casts and never charges; a
// form with no weapon starts no move; the dash trail lives only inside a dash
fn check_forms(was: sim.Player, input: sim.Player.Input, now: sim.Player) walk.Fail!void {
    const changed_by_morph = was.mode == .morph and now.events.morphed and now.form == was.morph_to;
    if (now.form != was.form and !changed_by_morph)
        return fail("a form changed outside the end of a change", was, input, now);
    if (now.events.morphing) {
        if (was.mode == .morph) return fail("a change turned mid change", was, input, now);
        const want: ?sim.fight_form.Id = if (was.form == .human) input.ring else .human;
        if (!input.morph or want == null or now.morph_to != want.?)
            return fail("a tap changed into the wrong form", was, input, now);
        if (now.mode != .morph or now.mode_ticks != 1)
            return fail("a change started wrongly", was, input, now);
    }
    if (now.mode == .morph and was.mode != .morph and was.form == .human and input.ring == null)
        return fail("a change with no ring in the left hand", was, input, now);
    if (now.events.no_ring and (was.form != .human or input.ring != null or !input.morph))
        return fail("the no ring cue without its cause", was, input, now);
    if (was.mode == .morph and now.mode != .morph and !now.events.morphed)
        return fail("a change called off", was, input, now);
    if (was.mode == .morph and now.mode == .morph and now.morph_to != was.morph_to)
        return fail("a change re-aimed", was, input, now);
    if (now.casts()) {
        if (now.events.started != null and now.spec().cast == .none)
            return fail("a scroll started a blade move", was, input, now);
        const from = sim.class.spec(now.fighter(), now.charge_from);
        if (now.mode == .attack and now.move == .charge and !from.charges) {
            const why = "a scroll held into a charge from a move that does not charge";
            return fail(why, was, input, now);
        }
    }
    const same_change = was.mode == .morph and now.mode == .morph and now.morph_to == was.morph_to;
    if (same_change and now.mode_ticks != was.mode_ticks + 1)
        return fail("a change skipped a tick", was, input, now);
    if (!now.armed() and now.events.started != null)
        return fail("a form with no weapon started a move", was, input, now);
    try check_arms(was, input, now);
    if (now.mode != .roll and now.trail_len != 0) {
        return fail("a trail outside a dash", was, input, now);
    }
    if (now.trail_len > sim.Player.trail_ticks) return fail(
        "a trail longer than its buffer",
        was,
        input,
        now,
    );
}

fn combat_heavy(move: sim.combat.Move) bool {
    return move == .heavy or move == .heavy2;
}

// the arm's own heavy: the punch loads its light and counters with this
fn arm_heavy(player: sim.Player, move: sim.combat.Move) bool {
    const keys = player.keys() orelse return false;
    return move == keys.heavy.tap;
}

fn arm_holds(player: *const sim.Player) bool {
    const keys = player.keys() orelse return false;
    if (player.mode != .attack) return false;
    return keys.heavy.is_held(player.move) or keys.light.is_held(player.move);
}

// the cyborg's arms: a class that releases starts only its levels' moves and its heavy, none past
// the arm's level, and no other class starts one (the werewolf's weapons go by those names too); a
// swap lands on an owned arm; a hold never counts past its arm's top
fn check_arms(was: sim.Player, input: sim.Player.Input, now: sim.Player) walk.Fail!void {
    if (now.events.started) |move| {
        const level = load.stage_of_move(move);
        if (now.releases()) {
            if (level == 0 and move != .light1 and !combat_heavy(move) and !arm_heavy(now, move)) {
                return fail("a class that releases started a plain move", was, input, now);
            }
            if (level > load.cap(now.arms.levels.get(now.arms.held)))
                return fail("a release past its arm's level", was, input, now);
        } else if (level != 0 and now.form != .wolf) {
            return fail("a release from a class that holds none", was, input, now);
        }
    }
    if (now.events.swapped and now.shape().arms and now.arms.levels.get(now.arms.held) == 0)
        return fail("a swap onto an arm not owned", was, input, now);
}

const weapons = std.enums.values(sim.combat.Weapon);
const moves = std.enums.values(sim.combat.Move);
const Cover = std.StaticBitSet(weapons.len * moves.len * sim.branch.max_per_move);

fn cover_index(weapon: sim.combat.Weapon, move: sim.combat.Move, row: usize) usize {
    return (@as(
        usize,
        @backingInt(weapon),
    ) * moves.len + @backingInt(move)) * sim.branch.max_per_move + row;
}

fn rows_total() usize {
    var n: usize = 0;
    for (weapons) |weapon| for (moves) |move| {
        n += sim.branch.of(weapon, move).len;
    };
    return n;
}

// the key still held as the wind up ends: an arm's hold of its own, no branch (the saber's heavies)
fn held_into(was: sim.Player, move: sim.combat.Move) bool {
    const keys = was.keys() orelse return false;
    const pressed = if (was.hold_heavy) keys.heavy else keys.light;
    const winds_up = was.mode == .attack and was.mode_ticks + 1 >= was.spec().windup;
    return was.hold and winds_up and pressed.held_from(was.move) == move;
}

// the running move's own next blow, by its own key in its window or by the light still held as that
// opens: a weapon may chain plainly into what another one only branches to (the Bridgebreaker's
// heavies into the sweep, its third light into the pick up)
fn chained_into(
    was: sim.Player,
    input: sim.Player.Input,
    press: sim.combat.Press,
    move: sim.combat.Move,
) bool {
    const spec = was.spec();
    const held_on = was.hold and input.attack_held and was.mode_ticks == spec.chain_from;
    return switch (press) {
        .none => held_on and spec.niche.held == move,
        .light => was.mode_ticks >= spec.chain_from and spec.chain == move,
        .heavy => was.mode_ticks >= spec.chain_from and spec.chain_heavy == move,
        .roll, .parry, .spell => false,
    };
}

// a press inside a move starts the first row that fits it (the stick, the tick, the landed
// blow), whenever the start is not denied or a riposte; a branch move starts by no other
// way but its move's plain chain; each row fires by its own press, which `cover` records
fn check_branch(
    was: sim.Player,
    input: sim.Player.Input,
    now: sim.Player,
    cover: *Cover,
) walk.Fail!void {
    const branch_start = if (now.events.started) |move|
        std.mem.indexOfScalar(sim.combat.Move, &sim.branch.targets, move) != null and
            !held_into(was, move)
    else
        false;
    const inside = was.mode == .attack and !holding(was.move);
    if (!inside) {
        if (branch_start) return fail("a branch move outside a move", was, input, now);
        return;
    }
    const blade_out = was.mode_ticks >= was.spec().windup;
    const waiting = was.buffer_waits or blade_out or was.buffer_age < sim.combat.buffer_ticks;
    const press = press: {
        if (input.press != .none) break :press input.press;
        if (waiting) break :press was.buffered;
        break :press .none;
    };
    const landed = was.landed or input.landed;
    const weapon = was.fighter();
    const row = for (sim.branch.of(weapon, was.move), 0..) |branch, i| {
        if (sim.branch.fits(
            branch,
            press,
            was.stick(input),
            was.mode_ticks,
            landed,
        )) break i;
    } else null;
    const started = now.events.started;
    if (row == null) {
        if (branch_start and !chained_into(was, input, press, started.?))
            return fail("a branch move with no row that fits", was, input, now);
        return;
    }
    const branch = sim.branch.of(weapon, was.move)[row.?];
    if (started == null) return;
    const riposte = input.riposte_ok and press == .light;
    if (started.? == branch.to) {
        cover.set(cover_index(weapon, was.move, row.?));
    } else if (!riposte) {
        return fail("a fitting row not taken", was, input, now);
    }
    if (branch.turn and started.? == branch.to and now.dir == .down)
        return fail("a turning row did not turn", was, input, now);
}

comptime {
    const shortest_morph = @min(sim.Player.morph_in_ticks, sim.Player.morph_out_ticks);
    if (shortest_morph <= sim.combat.sprint_roll_grace)
        @compileError("the key drops since_run in a morph: a morph must outlast the grace");
}

const longest_roll: u32 = sim.combat.sprinted(sim.combat.heavy_roll).ticks;
const busy_max = sim.combat.charge_max + 200 + sim.Player.morph_in_ticks + longest_roll;

const Reached = frontier.Of(sim.Player, Key, Visitor);

// a state met on the way before settles as it did then; each thread keeps its own of them
fn check_settles(gpa: std.mem.Allocator, settled: *Reached.Seen, player: sim.Player) !void {
    var path: [busy_max]frontier.Packed(Key) = undefined;
    var next = player;
    for (0..busy_max) |i| {
        path[i] = frontier.pack(key(&next));
        if (free(next.mode) or settled.contains(path[i])) {
            for (path[0..i]) |done| try settled.put(gpa, done, {});
            return;
        }
        next = step(next, .{});
    }
    return fail("never settles with no input", player, .{}, next);
}

fn check_free_press(player: sim.Player) walk.Fail!void {
    if (!free(player.mode)) return;
    for (presses) |press| {
        const no_parry = player.casts() or !player.shape().can_parry;
        if (press == .none or (press == .parry and no_parry)) continue;
        const no_spell = sim.class.by_weapon.get(player.fighter()).spell == null;
        if (press == .spell and no_spell) continue;
        if (press != .roll and !player.armed()) continue;
        // the attack keys of a class that releases charge it: the release starts the move
        if (player.releases() and (press == .light or press == .heavy)) continue;
        const input: sim.Player.Input = .{ .press = press, .mana = sim.Skilltree.start_vessel };
        const now = step(player, input);
        if (now.events.started == null and now.mode != .roll)
            return fail("a press from a free stance dropped", player, input, now);
    }
    if (!player.releases()) return;
    for (1..@as(usize, load.cap(player.arms.levels.get(player.arms.held))) + 1) |level| {
        var held = player;
        held.arms.charge = load.at[level - 1];
        const input: sim.Player.Input = .{ .mana = sim.Skilltree.start_vessel };
        const now = step(held, input);
        if (now.events.started != load.release(@intCast(level)))
            return fail("a release from a free stance not its level's move", held, input, now);
    }
}

// one state of so many is stepped by the inputs left out too
const told_every = 32;

fn check_told(player: sim.Player, inputs: *const Inputs, part: u32) walk.Fail!void {
    const reads: Reads = .of(&player);
    const all = inputs.all;
    for (all[all.len * part / Visitor.parts .. all.len * (part + 1) / Visitor.parts]) |input| {
        const told = reads.told(input);
        if (std.meta.eql(input, told)) continue;
        const now = step(player, input);
        const same = step(player, told);
        const as_told = std.meta.eql(key(&now), key(&same)) and
            std.meta.eql(now.events, same.events);
        if (!as_told)
            return fail("an input the walk leaves out changes a step", player, input, now);
    }
}

// one thread's part of a walk
const Visitor = struct {
    gpa: std.mem.Allocator,
    inputs: *const Inputs,
    settled: Reached.Seen = .empty,
    steps: usize = 0,
    cover: Cover = Cover.empty,

    pub const parts = 8;

    pub fn visit(
        self: *Visitor,
        finds: *Reached.Finds,
        queued: *const sim.Player,
        part: u32,
    ) !void {
        var player = queued.*;
        player.dir = .down;
        if (part == 0) {
            try check_settles(self.gpa, &self.settled, queued.*);
            try check_free_press(player);
        }
        if (frontier.hash_of(key(&player)) % told_every == 0)
            try check_told(player, self.inputs, part);
        const all = self.inputs.of(&player);
        const places = all[all.len * part / parts .. all.len * (part + 1) / parts];
        var ages: [2]u32 = undefined;
        for (ages_at(queued, &ages)) |age| for (stances(&player)) |tree| for (edges(
            &player,
        )) |edge| {
            var from = player;
            from.edge = edge;
            from.mode_ticks = age;
            from.beast.how.tree = tree;
            for (places) |place| for (paces(&player)) |twice| {
                var input = self.inputs.all[place];
                input.twice = twice;
                var holds: [load.stages + 1]u16 = undefined;
                for (releases_at(player, input, &holds)) |held| {
                    const next = step_held(from, input, held);
                    self.steps += 1;
                    try check_step(from, input, next);
                    try check_branch(from, input, next, &self.cover);
                    try finds.add(key(&next), &next);
                }
            };
        };
    }
};

test "player logic: every reachable state keeps the invariants, settles, takes presses" {
    var cover: Cover = Cover.empty;
    var start = sim.Player.init(center);
    start.arms.levels = sim.fight_form_cyborg.full;
    // the bag's classes in hands of three (the last holds what is left, a swap skips an empty
    // slot), each hand walked with its swaps; the first also morphs (a change back ends idle, a
    // state every hand's swaps reach)
    const bag_classes = std.enums.values(sim.combat.Weapon)[0..sim.class.in_hand];
    const slots = sim.combat.right_slots;
    const gpa = std.testing.allocator;
    var jobs: std.ArrayList(Job) = .empty;
    defer jobs.deinit(gpa);
    var first: usize = 0;
    while (first < bag_classes.len) : (first += slots) {
        var hand: sim.combat.Cycle = .{ .slots = @splat(null) };
        const held = @min(slots, bag_classes.len - first);
        for (bag_classes[first..][0..held], hand.slots[0..held]) |w, *slot| slot.* = w;
        var p = start;
        p.weapon = bag_classes[first];
        const hands: Hands = .{ .cycle = hand, .swaps = true, .morphs = first == 0 };
        try jobs.append(gpa, .{ .name = @tagName(p.weapon), .start = p, .hands = hands });
    }
    const swapped = jobs.items.len;
    // the cyborg with no arm owned (none drawn yet in the game: system/form/cyborg.zig)
    var bare = start;
    bare.form = .cyborg;
    bare.arms.levels = .initFill(0);
    try jobs.append(gpa, .{ .name = "unarmed cyborg", .start = bare });
    // the saber's lower levels: the first walk holds every arm at its top
    for (1..sim.fight_form_cyborg.levels_most) |level| {
        var p = start;
        p.form = .cyborg;
        p.arms.levels.set(.saber, @intCast(level));
        try jobs.append(gpa, .{ .name = "cyborg saber", .level = level, .start = p });
    }
    // the vampire with each of his sets in hand (which one the swap lands on: weapon_set.zig); his
    // systems' own fields (taut, gone, held_ticks) are no input of a press
    for (std.enums.values(sim.weapon_set.Id)) |set| {
        var p = start;
        p.form = .vampire;
        p.sets = .{ .set = set, .levels = .initFill(3) };
        try jobs.append(gpa, .{ .name = @tagName(set), .start = p });
    }
    // the pirate at each level, every hat reached by the bow
    for (1..4) |level| {
        var hatted = start;
        hatted.form = .pirate;
        hatted.hats.levels = .initFill(@intCast(level));
        try jobs.append(gpa, .{ .name = "pirate", .level = level, .start = hatted });
    }
    // the alien at each level, each arm's turn and size of his fire reached by his blows
    for (0..3) |gain| {
        var alien = start;
        alien.form = .alien;
        alien.gain = @intCast(gain);
        try jobs.append(gpa, .{ .name = "alien", .level = gain + 1, .start = alien });
    }
    try walk_all(jobs.items, &cover);
    var states: usize = 0;
    var steps: usize = 0;
    for (jobs.items[0..swapped]) |*job| {
        states += job.walked.states;
        steps += job.walked.steps;
    }
    try std.testing.expect(states > 100_000 and steps > 100_000_000);
    try std.testing.expectEqual(rows_total(), cover.count());
}

// the body that carries every weapon at every level (kb/design/forms.txt the level rule)
const top_body = 3;

test "werewolf logic: each weapon at each level, however he stands with it" {
    var cover: Cover = Cover.empty;
    var jobs: [std.enums.values(sim.fight_form_wolf.Set).len * 3]Job = undefined;
    for (&jobs, 0..) |*job, i| {
        const set = std.enums.values(sim.fight_form_wolf.Set)[i / 3];
        const gain = i % 3;
        var beast = sim.Player.init(center);
        beast.form = .wolf;
        beast.scariness = top_body;
        beast.gain = @intCast(gain);
        beast.beast.held.set = set;
        for ([_]sim.fight_form_wolf.Set{ .claws, set }) |found| {
            beast.beast.held.levels.set(found, @intCast(gain + 1));
        }
        job.* = .{ .name = @tagName(set), .level = gain + 1, .start = beast };
    }
    try walk_all(&jobs, &cover);
    for (&jobs) |*job| try std.testing.expect(job.walked.states > 100);
}

test "werewolf logic: the change of weapon, from each to each, cut or turned at any tick" {
    var states: usize = 0;
    // each weapon at each level, the next one never at the same
    for (0..3) |turn| for (std.enums.values(sim.fight_form_wolf.Set)) |set| {
        var levels: sim.fight_form_wolf.Levels = .initFill(1);
        for (&levels.values, 0..) |*level, nth| level.* = @intCast(1 + (turn + nth) % 3);
        var beast = sim.Player.init(center);
        beast.form = .wolf;
        beast.scariness = top_body;
        beast.gain = levels.get(set) - 1;
        beast.beast.held = .{ .set = set, .levels = levels };
        var ways: [2]sim.Player = .{ step(beast, .{ .cycle_right = true }), undefined };
        try std.testing.expectEqual(.swap, ways[0].mode);
        // turned on again and again: each tick of each half has the key pressed once
        for (0..400) |tick| {
            for ([_]sim.Player.Input{
                .{ .cycle_right = true }, .{ .press = .roll },      .{ .press = .light },
                .{ .press = .heavy },     .{ .x = 1 },              .{ .attack_held = true },
                .{ .morph = true },       .{ .run = true, .y = 1 },
            }) |input| {
                ways[1] = step(ways[0], input);
                try check_step(ways[0], input, ways[1]);
                states += 1;
                var on = ways[1];
                for (0..200) |_| {
                    if (on.mode != .swap) break;
                    const next = step(on, .{});
                    try check_step(on, .{}, next);
                    on = next;
                } else return error.NeverOver;
            }
            if (ways[0].mode != .swap) break;
            const goes_on: sim.Player.Input = .{ .cycle_right = tick % 37 == 36 };
            ways[0] = step(ways[0], goes_on);
        }
    };
    std.debug.print("change of weapon: {d} steps\n", .{states});
}

// the hold alone, every count of every arm at every level, held or let go, standing, mid
// dash, mid move and mid change: it counts up to its arm's top and stays there, a level only
// grows with it, a let go hold goes off at its level once (from a free stance at once) and
// starts over, a change or a class that holds nothing drops it
test "the cyborg's hold: every charge of cannon and punch at every arm level, walked whole" {
    const t = std.testing;
    var states: usize = 0;
    for ([_]sim.arm_band.Arm{
        .buster,
        .punch,
    }) |arm| for (1..sim.fight_form_cyborg.levels_most + 1) |cap_n| {
        const cap: u2 = @intCast(cap_n);
        const top = load.top(cap);
        for ([_]sim.Player.Mode{ .idle, .roll, .attack, .morph }) |mode| for (0..top + 1) |c| {
            var p = sim.Player.init(center);
            p.form = .cyborg;
            p.arms.held = arm;
            p.arms.levels = sim.fight_form_cyborg.full;
            p.arms.levels.set(arm, cap);
            p.mode = mode;
            p.move = load.release(1);
            p.morph_to = .human;
            p.arms.charge = @intCast(c);
            const level = load.stage_of(p.arms.charge, cap);
            try t.expect(level <= load.cap(cap));
            if (c + 1 <= top) try t.expect(
                load.stage_of(@intCast(c + 1), cap) >= level,
            );
            var held = p;
            held.update(.{ .attack_held = true }, &walk.empty);
            states += 2;
            if (mode == .morph) {
                try t.expectEqual(@as(u16, 0), held.arms.charge);
            } else {
                try t.expectEqual(@min(p.arms.charge + 1, top), held.arms.charge);
                try t.expect(held.events.started == null or mode != .idle);
            }
            var let_go = p;
            let_go.update(.{}, &walk.empty);
            try t.expectEqual(@as(u16, 0), let_go.arms.charge);
            if (c == 0 or mode == .morph) {
                try t.expect(let_go.buffered == .none and let_go.events.started == null);
            } else if (mode == .idle) {
                try t.expectEqual(
                    @as(?sim.combat.Move, load.release(level)),
                    let_go.events.started,
                );
            } else {
                try t.expect(let_go.buffered == .light and let_go.arms.release_stage.? == level);
            }
        };
        // a class that holds nothing drops the count
        var saber = sim.Player.init(center);
        saber.form = .cyborg;
        saber.arms.held = .saber;
        saber.arms.charge = top;
        saber.update(.{ .attack_held = true }, &walk.empty);
        try t.expectEqual(@as(u16, 0), saber.arms.charge);
    };
    std.debug.print("hold walk: {d} states\n", .{states});
}

const Walked = struct { states: usize, steps: usize };

// what a walk's swaps go round, and whether it swaps and morphs at all
const Hands = struct {
    cycle: sim.combat.Cycle = .{},
    swaps: bool = false,
    morphs: bool = false,
};

// a walk of its own from `start`
const Job = struct {
    name: []const u8,
    level: ?usize = null,
    start: sim.Player,
    hands: Hands = .{},
    cover: Cover = Cover.empty,
    walked: Walked = .{ .states = 0, .steps = 0 },
    result: anyerror!void = {},

    fn run(job: *Job) void {
        job.walked = walk_from(job.start, job.hands, &job.cover) catch |err| {
            job.result = err;
            return;
        };
    }
};

fn walk_all(jobs: []Job, cover: *Cover) !void {
    try frontier.each(std.heap.smp_allocator, jobs, Job.run);
    for (jobs) |*job| {
        cover.setUnion(job.cover);
        std.debug.print("{s} {?d} walk: {d} states, {d} transitions\n", .{
            job.name, job.level, job.walked.states, job.walked.steps,
        });
    }
    for (jobs) |*job| try job.result;
}

// steps to each arm in turn as the first states of the walk: found by it alone, one arm's moves
// after the other's, they are a chain too thin for many cores
fn reach_arms(gpa: std.mem.Allocator, reached: *Reached, start: sim.Player) !void {
    var at = step(start, .{ .morph = true, .ring = .cyborg });
    for (0..std.enums.values(sim.arm_band.Arm).len) |_| {
        while (!free(at.mode)) at = step(at, .{});
        try std.testing.expectEqual(sim.fight_form.Id.cyborg, at.form);
        try reached.start(gpa, key(&at), &at);
        at = step(at, .{ .cycle_right = true });
    }
}

fn walk_from(start: sim.Player, hands: Hands, cover: *Cover) !Walked {
    const gpa = std.heap.smp_allocator;
    const inputs: Inputs = try .init(gpa, hands);
    defer inputs.deinit(gpa);
    const visitors = try gpa.alloc(Visitor, frontier.cores());
    defer gpa.free(visitors);
    @memset(visitors, .{ .gpa = gpa, .inputs = &inputs });
    defer for (visitors) |*visitor| visitor.settled.deinit(gpa);

    var reached: Reached = .{};
    defer reached.deinit(gpa);
    try reached.start(gpa, key(&start), &start);
    if (hands.morphs) try reach_arms(gpa, &reached, start);
    reached.walk(gpa, visitors, max_states) catch |err| {
        if (err != error.StateSpaceTooBig) return err;
        var by_mode = std.EnumArray(sim.Player.Mode, usize).initFill(0);
        for (reached.states.items) |*state| by_mode.getPtr(state.mode).* += 1;
        std.debug.print("state space over {d}: {any}\n", .{ max_states, by_mode.values });
        return err;
    };
    var steps: usize = 0;
    for (visitors) |*visitor| {
        steps += visitor.steps;
        cover.setUnion(visitor.cover);
    }
    return .{ .states = reached.states.items.len, .steps = steps };
}

// the grip walked whole: its beats run lift, shake, fly once each in their exact ticks, and at
// every tick of it no input class moves the gripped player, starts a move, or opens it to harm
fn explore_grip() !usize {
    const Grip = sim.Grip;
    var g: Grip = .{ .by = 0, .from = center, .throw = .{ Grip.throw_px * fixed.one, 0 } };
    var beats: [3]u8 = @splat(0);
    while (g.tick < Grip.total) : (g.tick += 1) {
        beats[@backingInt(g.beat())] += 1;
        if (g.tick > 0 and @backingInt(g.beat()) < @backingInt((Grip{
            .by = 0,
            .tick = g.tick - 1,
            .from = center,
            .throw = g.throw,
        }).beat())) return error.Invariant;
        var p = sim.Player.init(center);
        p.grip = .{ .high = g.height() };
        for (0..input_count()) |k| {
            const in = input_at(k);
            const n = step(p, in);
            if (!std.meta.eql(n.pos, center) or n.mode != .idle) {
                std.debug.print("grip tick {}: input {} moved the player\n", .{ g.tick, k });
                return error.Invariant;
            }
            const held = @as(f32, @floatFromInt(p.grip.?.high)) / fixed.one;
            if (!n.invulnerable() or n.hop_lift() != held) return error.Invariant;
        }
    }
    const want = [3]u8{ Grip.hoist_ticks, Grip.shake_ticks, Grip.fly_ticks };
    if (!std.meta.eql(beats, want)) return error.Invariant;
    return Grip.total;
}

test "grip: every tick of the pigeonhole's hold keeps the player still, untouchable, in order" {
    try std.testing.expectEqual(@as(usize, sim.Grip.total), try explore_grip());
}
