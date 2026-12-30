//! the player: mode, form, weapon, stamina and its per tick movement

// QUESTION: the This-Declaration should be the first thing if it's available
//   in a file (must not be tho) -- I did it here, you do it in the whole codebase
const Player = @This();

// QUESTION: The imports should be sorted by path, I did not fix it anywhere,
//    you do it!

const std = @import("std");
const combat = @import("fight/combat.zig");
const class = @import("fight/class.zig");

const player_look = @import("player/look.zig");
const wield = @import("player/wield.zig");
const Form = @import("player/Form.zig");
const fight_form = @import("fight/form.zig");
const art_player = @import("art/player.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const fixed = @import("engine:fixed.zig");
const fight_form_cyborg = @import("fight/form/cyborg.zig");
const arm_band = @import("art/form/cyborg/arm_band.zig");
const load = @import("fight/form/cyborg/load.zig");
const Guard = @import("fight/Guard.zig");
const Edge = @import("fight/Edge.zig");
const fight_weapon_hedgecutter = @import("fight/weapon/hedgecutter.zig");
const fight_form_vampire = @import("fight/form/vampire.zig");
const weapon_set = @import("fight/form/vampire/weapon_set.zig");
const fight_form_vampire_bloodslash = @import("fight/form/vampire/bloodslash.zig");
const fight_form_pirate = @import("fight/form/pirate.zig");
const fight_form_pirate_anchor = @import("fight/form/pirate/anchor.zig");
const fight_form_pirate_cutlass = @import("fight/form/pirate/cutlass.zig");
const fight_form_pirate_captain = @import("fight/form/pirate/captain.zig");
const pirate_pack = @import("art/form/pirate/pack.zig");
const world_grid = @import("world/grid.zig");
const Slow = @import("entity/Status/Slow.zig");
const branch = @import("fight/branch.zig");
const player_pace = @import("player/pace.zig");
const CameraLag = @import("player/CameraLag.zig");
const Blood = @import("player/Blood.zig");
const Beast = @import("player/Beast.zig");
const fight_form_wolf = @import("fight/form/wolf.zig");
const Alien = @import("player/Alien.zig");
const player_form_pirate_under = @import("player/form/pirate/under.zig");
const player_form_cyborg_change = @import("player/form/cyborg/change.zig");
const player_form_wolf = @import("player/form/wolf.zig");
const Zombie = @import("player/Zombie.zig");
const Dragon = @import("player/Dragon.zig");
const ZombieDoor = @import("player/ZombieDoor.zig");
const fight_form_zombie_shovel = @import("fight/form/zombie/shovel.zig");
const fight_form_zombie_telly = @import("fight/form/zombie/telly.zig");
const fight_form_zombie_irons = @import("fight/form/zombie/irons.zig");
const fight_form_zombie_gallows = @import("fight/form/zombie/gallows.zig");
const player_form_cyborg = @import("player/form/cyborg.zig");
const player_form_zombie = @import("player/form/zombie.zig");
const player_form_dragon = @import("player/form/dragon.zig");

// QUESTION: sometimes you use //, sometimes ///. I'd say forbid the use of ///
//   globally! you could just quick-replace all /// with // unless they're not in-code
//   as we dont need that, and you intermix them, and ///-forbidden could be a new rule

/// swap: the pirate changes his hat, the werewolf his weapon (every other form in a tick)
pub const Mode = enum { idle, walk, run, roll, attack, morph, swap };

pub const morph_in_ticks = 40;
pub const morph_out_ticks = 30;
pub const trail_gap = 5;
// one tick past the oldest afterimage, which is drawn between it and the tick before
pub const trail_ticks = 17;
const roll_frames = art_player.roll.get(.down).frames;
pub const roll_ticks: u32 = roll_frames * roll_frame_ticks;
const roll_frame_ticks = 3;
const invulnerable_from_tick = 3;
// at his first level, a tick later with each
const invulnerable_to_tick = 20;
pub const walk_frame_ticks = 8;
pub const run_frame_ticks = 5;
// a charge building walks at these tenths of the form's run, facing kept; a step lifts the body
pub const charge_walk_tenths = 3;
const charge_step_lift = 1;

const box_x = 3;
pub const box_y = 24;
const box_w = 10;
const box_h = 8;
const box = [4]i32{ box_x, box_y, box_w, box_h };
const wade_hundredths = 55;
const knock_stop = fixed.sub(0.05);
const blade_rise_side = 6;
const blade_rise_up = 8;

// QUESTION: is this really data oriented? lay out the size. and check it
//   with a test if you can abuse a packed layout. either segment those sub-ints
//   into a packed struct, or you reorder and then sub-struct, etc
pub const Input = struct {
    x: i2 = 0,
    y: i2 = 0,
    run: bool = false,
    press: combat.Press = .none,
    attack_held: bool = false,
    /// his keys are not read (a talk, the bag, a pot lifted): none counts as let go, a load waits
    blanked: bool = false,
    /// his hands are full: a load is lost
    drops_load: bool = false,
    // charges a heavy that charges, or any scroll's heavy
    heavy_held: bool = false,
    // QUESTION: the following 3 fields are unclear to me. explain them to me
    //   I fear that those three do rather specific stuff, same for `circle_lit`
    wade: bool = false,
    tired: bool = false,
    riposte_ok: bool = false,
    // the blade of the running move landed a hit this tick
    landed: bool = false,
    // whole points
    mana: u16 = 0,
    // the fire circle burns round the player: its heavy puts it out for free
    circle_lit: bool = false,
    // the right hand's cycle key
    cycle_right: bool = false,
    cycle: combat.Cycle = .{},
    morph: bool = false,
    // the form the ring in the active left quickslot allows, none: the morph key only
    // changes back
    ring: ?fight_form.Id = null,
    // subpixels a tick the wind adds along x to a dash (the vampire's mist step rides it)
    carry: i32 = 0,
    // a held charge may walk (e.g. cyborg buster)
    charge_walks: bool = true,
    // the quarters of speed a slowed walk or run keeps, and whether this tick is a turn: off it
    // an attack stands still, a roll never slows
    pace: u8 = Slow.quarters,
    acts: bool = true,
    // a blow runs two ticks in this one
    twice: bool = false,
};

// the body on the 16 x 32 sprite
const body = [4]i32{ 3, 12, 10, 18 };

// QUESTION: this looks to me like a jump-mechanic ingame - explain the fields here,
//   maybe we need a rename here - you should also give datatype for the floats here,
//   as it's unclear here what they really are, and `Hop` looks expensive
const ledge_hop_ticks = 20;
const hop_height = 10.0;
const back_hop_height = 7.0;
const Hop = struct { ticks: u8, from: i32, to: i32 };

// QUESTION: followings struct is not clear to me, I fear this has too much responsibilities
//   and is not clear, neither by name, nor by layout:

/// levels: the skill tree's, set by the game, 0: not owned; charge: ticks the attack key charged;
/// release_stage: a load let go, waiting to go off
pub const Arms = struct {
    held: arm_band.Arm = .saber,
    levels: fight_form_cyborg.Levels = fight_form_cyborg.base,
    charge: u16 = 0,
    release_stage: ?u3 = null,
    // set each tick by the arm's system: what a blow on him meets, the subpixels it lifts him
    guard: Guard = .{},
    lift: i32 = 0,
    // and the body it shows in place of the move's or the walk's own
    stance: fight_form_cyborg.Stance = .none,
    // px off his feet he is drawn and the side he shows, as what he swings turns him with it
    aside: [2]f32 = .{ 0, 0 },
    looks: ?SheetStrip.Dir = null,
    // px he is down in the ground: his arm draws what is still seen of him
    deep: f32 = 0,
};

// QUESTION: why is such here? is there not someone who is responsible for control?
//   1. Input could also be put there, as I don't know why you manage input here,
//      as this should be a pure player entity struct (I mean Player by this)
//   2. Input and Pressed look connected to me while you split them up, both in
//      different structs WITH definitions inbetween - weird

/// an attack key pressed while a move ran, and the move's tick then
pub const Pressed = struct { press: combat.Press, tick: u32 };

// QUESTION: When you explain fields like this, move the comments above the field!
//   this is a generic rule you missed here - and I dont know where else
//   I have another issue: This looks clustered, wrongly "responsibilized", and
//   more like it belongs somewhere where you manage combat?  If these are player states
//   needed by combat, then this could stay here, but we need to have proper alignment here!
//   I want data orientedness and you just cluster such struct together - substruct with packed
//   efficient alignments in them, what ofc also logically needs to be together - or you enable
//   a pattern here, where Niche is constructed by fields in the respective weapons or morphs,
//   so I could from elsewhere define a field I'd need to be injected here, and if tests hold,
//   - which must be really accurate here then! - and I did not change some needed alignment
//   through this - or detect it so I can adjust it where it breaks - in code and test -, then
//   I could just add weapons and not touch the player by this - this is nice extensibility as
//   code does not need to be added at 100 places, but less - but the responsibilities are the
//   biggest problem I see here, it just looks clustered together - it's bad code debt
//   --- Maybe we could also get rid of them - meaning those weapon specific fields, as we could
//   make use of more generalized mechanics and share them across weapons - this can be even discsd
//   and you could propose different ideas which may also change ingame mechanics, as it could be
//   that you introduced mechanics which I don't even need - so changing them if their unnecessarily
//   complex can be discussed without problems to solve this clusterfuck

/// stuck: Dreck (Spec.stick); momentum: Well Chain; run_ticks: the run, the steered run or the
/// charge walk so far; hops_back: Reach, only off a heavy body; after_hop: the move before
/// hopped (Spec.niche.spring); whirl_levels: Fallow's level (fight_combat.whirled);
/// volley_levels: Kittygun's (fight_combat.volleyed); cat_out: Kittygun's cat out of the arms (the
/// plain bodies drawn, player/look.zig)
pub const Niche = struct {
    stuck: u16 = 0,
    momentum: u2 = 0,
    run_ticks: u16 = 0,
    hops_back: bool = false,
    after_hop: bool = false,
    whirl_levels: u2 = 0,
    volley_levels: u2 = 0,
    cat_out: bool = false,
    // the vampire's bite latched onto a mob (system/weapon/Talons.zig): it leaps no further
    clings: bool = false,
    // the vampire's hold is at its fullest (his sets' systems): let go it ends in the finisher
    taut: bool = false,
    // the body is gone into bats or the ground (his sets' systems, set each tick): not drawn
    gone: bool = false,
    // ticks the last hold ran before it was let go
    held_ticks: u16 = 0,
    // the way he looked before the gun's leap turned him, what it is loaded with or goes off by
    // (system/weapon/Gun.zig)
    turned_from: ?SheetStrip.Dir = null,
    loads: u2 = 0,
    // what his body shows of the anchor (system/weapon/Anchor.zig)
    anchor: fight_form_pirate_anchor.Shows = .{},
    // what it shows of cutlass and pistols (system/weapon/Cutlass.zig)
    cutlass: fight_form_pirate_cutlass.Shows = .{},
    // how he leans while his ship is there (system/weapon/Captain.zig)
    captain: fight_form_pirate_captain.Shows = .{},
};

// QUESTION: again, this is pirate-specific code - why is it here? This is bad code

/// the black water the hat goes through closes where it lay once he has straightened up, a few
/// ticks more when he was cut out of the bow
pub const Pool = struct {
    left: u8 = 0,
    pos: @Vector(2, i32) = .{ 0, 0 },
    dir: SheetStrip.Dir = .down,

    const outlasts = pirate_pack.pool_frames - pirate_pack.loose_frames - 1;
    const after_whole = outlasts * fight_form_pirate.frame_ticks;
    const after_cut = after_whole + 2 * fight_form_pirate.frame_ticks;

    /// the frame of the water still to be seen
    pub fn frame(pool: Pool) ?usize {
        if (pool.left == 0) return null;
        return pirate_pack.pool_frames - 1 - (pool.left - 1) / fight_form_pirate.frame_ticks;
    }
};

// QUESTION: This looks redundant with Input, change it and make it have a real
//   distinct meaning and problem to solve

pub const Events = struct {
    started: ?combat.Move = null,
    pressed: ?Pressed = null,
    spend: u16 = 0,
    denied: bool = false,
    // a cast or a charge refused for want of mana: the mana bar flashes, no tired sound
    no_mana: bool = false,
    swapped: bool = false,
    morphing: bool = false,
    // the morph key with no working ring in the active left slot: nothing changes
    no_ring: bool = false,
    rolled: bool = false,
    morphed: bool = false,
};

// QUESTION: a generic problem with the "field signature" of the player struct:
//   why is it so scattered - thus long? you neither think about layout here,
//   nor about readability - close fields solving a distinct problem here could be
//   structs, they could be even anonymous structs if their type is not required

// positions, steps and heights in subpixels (engine/fixed.zig)
pos: @Vector(2, i32),
prev_pos: @Vector(2, i32),
dir: SheetStrip.Dir = .down,
mode: Mode = .idle,
mode_ticks: u32 = 0,
roll_vel: @Vector(2, i32) = .{ 0, 0 },
// how far the body went last tick; a sprint or roll attack enters its wind up at that speed
last_step: i32 = 0,
entry_step: i32 = 0,
// QUESTION: is this really used for any knock and not (external) "force"?
//   if a ext_force vector is really not needed, this name here is okay, else replace
knock: @Vector(2, i32) = .{ 0, 0 },
// QUESTION: this is something for the camera, why is it here?
camera_lag: CameraLag = .{},
// QUESTION: No need for Opt here, this may grow the field signature - just create a
//   pub const NullHop (find a better name) which is all 0 or max-int and assign here -
//   this is a general rule to be established: If a struct's (here: Player) layout
//   is important wrt size, and a field of it (here: ledge_hop) is optional, while
//   the optional' child (here: Hop) has a trivial "None Value", define it there and
//   use that one - we could say it could be Hop.none, and .none is a generic rule
//   or you find something better
//   I won't repeat this point for the other fields meant by this, e.g. the first
//   I see would be grip, but you go through the full code base - but remember,
//   to outweigh and only use that rule where performance is important
ledge_hop: ?Hop = null,
// held by a mob (player/Grip.zig, a hook): no input acts
grip: ?Held = null,
form: fight_form.Id = .human,

// QUESTION: either keep u3 if you pack it in a well-layouted struct or use generic ints
level: u3 = 1,
// QUESTION: those following fields (up to exclusively morph_to): solve specific problems
//   which is bad responsibility
scariness: u3 = 0,
// the vampire's body level, 1 the first (0: no tree told yet, drawn as the first)
coat: u3 = 0,
// the cyborg's body level, 0 as the first (his branch of the tree is not built yet)
chassis: u3 = 0,
// the held weapon's levels over its first, set by the game: its body's look (player/look.zig)
gain: u2 = 0,
morph_to: fight_form.Id = .human,
trail: [trail_ticks]@Vector(2, i32) = @splat(.{ 0, 0 }),
trail_len: u8 = 0,
weapon: combat.Weapon = .hedgecutter,
arms: Arms = .{},
sets: weapon_set.Held = .{},
// QUESTION: this is weird. hats are just graphics, the weapon items will be collectible
//   but are currently not, so this should not have any purpose
hats: fight_form_pirate.Held = .{},
// QUESTION: as only one morph state is held, why not a tagged union here?
beast: Beast = .{},
alien: Alien = .{},
zombie: Zombie = .{},
dragon: Dragon = .{},
// the swap key once more during a swap: the next begins as it ends
swap_again: bool = false,
pool: Pool = .{},
// QUESTION: blood is a buff/debuff stack for the player - why extra logic here?!
// the vampire's blood stacks, none in any other form
blood: Blood = .{},
move: combat.Move = .light1,
buffered: combat.Press = .none,
buffer_age: u8 = 0,
// alive as the running move's blade came out, or pressed since: it waits for the move's chain,
// never ages
buffer_waits: bool = false,
// QUESTION: the following three look redundant aswell...
// the last key of a blow taken: heard as he has his body back
knocked_press: combat.Press = .none,
hold: bool = false,
hold_heavy: bool = false,
landed: bool = false,
charge_from: combat.Move = .light1,
since_roll: u16 = std.math.maxInt(u16),
// ticks since the body last ran free: a roll this soon is a sprint roll
since_run: u16 = std.math.maxInt(u16),
// the roll under way, as it was picked when it began
rolling: combat.Roll = .{
    .ticks = roll_ticks,
    .speed = player_pace.roll_speed,
    .stamina = 0,
},
// QUESTION: the rest also has some weirdness here. edge seems like solving a too
//   specific problem here to be a full field
niche: Niche = .{},
// the Hedgecutter's, how far it is whetted
edge: Edge = .{},
// ticks a knock has held the body reeling (its hurt strip's clock)
reeled: u8 = 0,
// no stamina left, as the last input told
tired: bool = false,
// slowed, its attack stands still this tick: nothing of the weapon steps
lags: bool = false,
events: Events = .{},

pub fn init(pos: @Vector(2, i32)) Player {
    return .{ .pos = pos, .prev_pos = pos };
}

// QUESTION: this is a definition, and belongs to the top where the others are
//   unless it is single purpose ofc - I dont know that here
//   Another issue: This struct looks off aswell as it's not clear which problem
//   it solves and if its really distinct from Event and Input

/// the height in subpixels a mob holds the body at, whether it shows the blow's flash
pub const Held = struct {
    high: i32 = 0,
    flash: bool = true,
    /// let go, the man gets up off his knees
    kneels: bool = false,
    /// held until it lets go, else a mob takes hold anew on each of its turns
    kept: bool = false,
};

const knock_keep_hundredths = 80;
const knock_control = fixed.sub(0.6);
const flinch_knock = fixed.sub(0.2);

pub fn update(self: *Player, raw_input: Input, solid: *const world_grid.Tiles.Solid) void {
    // a press the weapon stood still for is still to come
    const unheard = if (self.lags) self.events.pressed else null;
    self.lags = self.stands_still(raw_input);
    if (!self.lags) self.lets_down();
    self.last_step = fixed.len(self.pos - self.prev_pos);
    self.prev_pos = self.pos;

    self.events = .{ .pressed = unheard };
    if (self.grip != null) {
        self.knocked_press = .none;
        return;
    }

    if (self.ledge_hop) |*hop| {
        hop.ticks -= 1;
        const gone: i32 = ledge_hop_ticks - hop.ticks;
        // a timed arc's move (kb/design/game.txt whole pixels)
        self.pos[1] = hop.from + @divTrunc((hop.to - hop.from) * gone, ledge_hop_ticks);
        if (hop.ticks == 0) self.ledge_hop = null;
        return;
    }

    var input = raw_input;
    if (@reduce(.Add, @abs(self.knock)) > knock_stop) {
        self.move_by(self.knock, solid);
        if (@reduce(.Add, @abs(self.knock)) > knock_control) {
            input = .{};
            // an arm's running move has heard it already
            const heard = self.mode == .attack and self.keys() != null;
            if (raw_input.press != .none and !heard) self.knocked_press = raw_input.press;
        }
        self.knock = fixed.hundredths(self.knock, knock_keep_hundredths);
    }
    if (@reduce(.Add, @abs(self.knock)) <= knock_control) {
        if (input.press == .none) input.press = self.knocked_press;
        self.knocked_press = .none;
    }

    self.pool.left -|= 1;
    self.reeled = if (self.flinching()) self.reeled +| 1 else 0;
    self.tired = raw_input.tired;

    const let_go = self.charge_step(raw_input);
    // a push (a blow blocked) takes the steps of an arm's running move, never its keys
    const has_keys = self.keys() != null;
    const struck = raw_input.press == .light or raw_input.press == .heavy;
    if (struck and self.mode == .attack and has_keys) {
        self.events.pressed = .{ .press = raw_input.press, .tick = self.mode_ticks };
    }
    self.remember(if (let_go) .light else self.own_press(input.press));
    if (!held_key(self, if (has_keys) raw_input else input)) self.hold = false;
    if (input.landed) self.landed = true;
    self.since_roll +|= 1;
    self.since_run +|= 1;
    self.zombie.step(self.his_runs());
    self.zombie.door.step(self.door_sees());
    self.dragon.step(self.mode == .idle, self.tired);

    switch (self.mode) {
        .roll => {
            self.move_by(self.dashes() + @Vector(2, i32){ input.carry, 0 }, solid);
            self.remember_trail();
            self.mode_ticks += 1;
            if (self.mode_ticks < self.rolling.ticks and !self.strikes_out(input)) return;
            self.set_mode(.idle);
            self.since_roll = 0;
        },
        .attack => {
            if (self.lags) return;
            const goes_on = self.attack_tick(input, solid);
            // a held move is a step, no blow
            const twice = input.twice and goes_on and self.mode == .attack and
                self.key_held_on() == null;
            if (goes_on and !(twice and !self.attack_tick(input, solid))) return;
        },
        .morph => {
            self.mode_ticks += 1;
            const left = self.morph_len() -| self.mode_ticks;
            const steered = input.x != 0 or input.y != 0 or self.buffered != .none;
            if (left > 0 and !(steered and self.walks_out(left))) return;
            // where he is drawn then: on his way out of the hide
            if (left > 0) self.move_by(player_form_wolf.still_in(left), solid);
            self.form = self.morph_to;
            self.events.morphed = true;
            self.beast.drops();
            self.set_mode(.idle);
            return;
        },
        .swap => if (self.form == .wolf) {
            if (self.beast_tick(input, solid)) return;
        } else if (self.swap_tick(input, solid)) return,
        .idle, .walk, .run => {},
    }
    self.free(input, solid);
}

// slowed, this tick of his move is left out: his weapon does not step either
fn stands_still(self: *const Player, input: Input) bool {
    const free_of_knock = @reduce(.Add, @abs(self.knock)) <= knock_control;
    const own = self.mode == .attack and self.grip == null and self.ledge_hop == null;
    return own and free_of_knock and !input.acts;
}

// what his weapon says anew with each of its steps
fn lets_down(self: *Player) void {
    self.niche.gone = false;
    self.arms.guard.lower();
    self.arms.lift = 0;
    self.arms.aside = .{ 0, 0 };
    self.arms.looks = null;
    self.arms.deep = 0;
}

// subpixels a tick of his dash goes: the same every tick, a fall and a glide as its strip says
fn dashes(self: *const Player) @Vector(2, i32) {
    return switch (self.shape().dash_goes) {
        .even, .under => self.roll_vel,
        .falls => if (self.zombie.stopped)
            .{ 0, 0 }
        else
            fixed.scale(self.roll_vel, player_form_zombie.ahead(self)),
        .glides => fixed.scale(self.roll_vel, player_form_dragon.ahead(self)),
    };
}

// an arm's blow asked for in the dash cuts it short once most of the way is done
fn strikes_out(self: *const Player, input: Input) bool {
    const asked = self.buffered == .light or self.buffered == .heavy;
    return self.shape().arms and asked and !input.tired and
        self.mode_ticks >= player_form_cyborg.strikes_from;
}

// newest first
fn remember_trail(self: *Player) void {
    std.mem.copyBackwards(@Vector(2, i32), self.trail[1..], self.trail[0 .. trail_ticks - 1]);
    self.trail[0] = self.pos;
    self.trail_len = @min(self.trail_len + 1, trail_ticks);
}

// where the body was one afterimage back, newest first, `alpha` of the way into this tick like
// the drawn body (smooth at any frame rate); as many as the form shows and the dash has run for
pub fn afterimages(
    self: *const Player,
    out: *[trail_ticks / trail_gap]@Vector(2, f32),
    alpha: f32,
) []@Vector(2, f32) {
    var n: usize = 0;
    while (n < self.shape().trail.images and (n + 1) * trail_gap + 1 < self.trail_len) : (n += 1) {
        const newer = self.trail[(n + 1) * trail_gap];
        out[n] = between(self.trail[(n + 1) * trail_gap + 1], newer, alpha);
    }
    return out[0..n];
}

// heavy outside a run casts the class's spell when it has one (the wolf howls, pounces in a run);
// a class that goes off on release takes no attack press (the hold charges it)
fn own_press(self: *const Player, press: combat.Press) combat.Press {
    const attack = press == .light or press == .heavy;
    if (attack) if (self.keys()) |own| {
        const key = if (press == .light) own.light else own.heavy;
        return if (key.loads or key.starts() == null) .none else press;
    };
    const spell = class.by_weapon.getPtrConst(self.fighter()).spell != null;
    return if (press == .heavy and spell and self.mode != .run) .spell else press;
}

// only the cyborg's arms go off on release: every other form answers without a lookup
pub fn releases(self: *const Player) bool {
    if (!self.shape().arms) return false;
    return self.keys().?.light.loads;
}

/// an arm's load not gone off yet, still held or let go; the pirate's blade not in his hand yet
pub fn shot_waits(self: *const Player) bool {
    if (self.niche.cutlass.away) return true;
    const loaded = self.arms.charge > 0 or self.arms.release_stage != null;
    return loaded and self.releases();
}

/// what the attack keys of an arm, the pirate's or the werewolf's weapon do, null for any other
pub fn keys(self: *const Player) ?*const combat.Keys {
    const by_keys = switch (self.shape().sets) {
        .none => self.shape().arms,
        .vampire => false,
        .pirate, .wolf, .alien, .zombie => true,
    };
    if (!by_keys) return null;
    return if (class.by_weapon.getPtrConst(self.fighter()).keys) |*own| own else null;
}

// the hold charges in any mode but a change; letting go makes the press of the level reached
fn charge_step(self: *Player, input: Input) bool {
    const loads = self.releases();
    if (!loads or self.mode == .morph or input.drops_load) {
        if (loads and self.buffered == .light) self.buffered = .none;
        self.arms.charge = 0;
        self.arms.release_stage = null;
        return false;
    }
    if (input.blanked) return false;
    const cap = self.arms.levels.get(self.in_hand().?);
    if (input.attack_held) {
        self.arms.charge = @min(self.arms.charge + 1, load.top(cap));
        return false;
    }
    if (self.arms.charge == 0) return false;
    self.arms.release_stage = load.stage_of(self.arms.charge, cap);
    self.arms.charge = 0;
    return true;
}

// 0: not loading, or no stage reached yet
pub fn charge_stage(self: *const Player) u3 {
    const arm = self.in_hand() orelse return 0;
    return load.stage_of(self.arms.charge, self.arms.levels.get(arm));
}

fn remember(self: *Player, press: combat.Press) void {
    if (press != .none) {
        self.buffered = press;
        self.buffer_age = 0;
        // an arm's blow is asked for whenever he likes in a dash
        const dashes_on = self.mode == .roll and self.shape().arms;
        self.buffer_waits = self.blade_out() or self.mode == .swap or dashes_on;
        return;
    }
    // a let go hold waits out the dash or move it was let go in: the charge is spent
    if (self.buffered == .light and self.releases()) return;
    const busy = self.mode == .attack or self.mode == .swap or self.mode == .roll;
    // a press late in the wind up is as good as one a tick later
    if (self.buffered != .none and self.blade_out()) {
        self.buffer_waits = true;
        self.buffer_age = 0;
    }
    if (self.buffer_waits and busy) return;
    self.buffer_age +|= 1;
    if (self.buffer_age > combat.buffer_ticks) self.buffered = .none;
}

fn blade_out(self: *const Player) bool {
    return self.mode == .attack and self.mode_ticks >= self.spec().windup;
}

// null while the buffered press waits
fn next_move(
    self: *const Player,
    input: Input,
    move_spec: combat.Spec,
    link: ?branch.Link,
    let_go: ?combat.Move,
    cancel: u16,
) ?combat.Move {
    const chained = self.mode_ticks >= move_spec.chain_from;
    switch (self.buffered) {
        .none => return null,
        .spell => return if (chained) move_spec.spell else null,
        .roll, .parry => return if (self.mode_ticks >= cancel) self.pick(input) else null,
        .light, .heavy => {},
    }
    if (link) |b| return b.to;
    const light = self.buffered == .light;
    // a load let go waits the move out, then goes off at its stage
    if (light and self.releases()) return null;
    if (let_go != null and light) return let_go;
    if (!chained) return null;
    // which of its moves it is their weapons say as they stand
    if (self.shape().sets == .wolf or self.shape().sets == .alien) return self.pick(input);
    if (self.form == .zombie and self.zombie.chooses()) return self.pick(input);
    if (!light) {
        if (self.stuck_in(move_spec)) return .rip;
        // the stick calls the heavy of an arm in its chain as it does where he stands
        const own = self.keys() orelse return move_spec.chain_heavy;
        const called = move_spec.chain_heavy == own.heavy.tap and self.stick(input) == .forward;
        return if (called) own.heavy.pushed orelse move_spec.chain_heavy else move_spec.chain_heavy;
    }
    if (move_spec.niche.held != null and self.hold) return move_spec.niche.held;
    return move_spec.chain;
}

fn attack_tick(self: *Player, input: Input, solid: *const world_grid.Tiles.Solid) bool {
    if (self.move == .charge or self.move == .channel) return self.charging(input, solid);
    if (self.move == .reach_level) return self.leveling(input);
    if (self.key_held_on()) |key| return self.holding(input, key, solid);
    const move_spec = self.spec();
    self.beast_on(input, solid);
    self.alien_on();
    self.zombie_on(solid);

    if (carries(self.move) and self.mode_ticks < move_spec.windup) {
        self.carry_on(move_spec, self.mode_ticks + 1, solid);
    }
    if (move_spec.out(self.mode_ticks)) {
        const step = move_spec.step + move_spec.lance_step(self.mode_ticks);
        self.move_by(along(self.dir.way(), step), solid);
    }
    const carried = wield.step(self);
    if (carried != 0) {
        const step = fixed.from_float(@floatCast(carried));
        self.move_by(along(self.dir.way(), step), solid);
    }

    // a steered run goes on along the facing with no stick held (Reach's levelled run)
    const steered = input.x != 0 or input.y != 0;
    const walking = move_spec.niche.walk > 0 and (steered or move_spec.niche.steers);
    if (move_spec.niche.steers or self.fighter() == .casket) {
        self.niche.run_ticks = if (walking) self.niche.run_ticks +| 1 else 0;
    }
    if (walking) {
        self.move_by(stride(input.x, input.y, self.dir, move_spec.niche.walk), solid);
        if (move_spec.niche.steers and steered) self.dir = facing(self.dir, input.x, input.y);
    }

    const let_go = if (self.hold) null else move_spec.niche.let_go;
    if (let_go != null and input.tired) {
        self.set_mode(.idle);
        return false;
    }
    const ticks = self.mode_ticks;
    const holds_into_chain = move_spec.niche.held != null and self.hold and
        ticks == move_spec.chain_from;
    // a light the hold or its let go feeds in is no press: it never takes a branch row
    const fed = self.buffered == .none and (let_go != null or holds_into_chain);
    if (fed) self.buffered = .light;

    const cancel = move_spec.cancel_at(self.mode_ticks, self.landed);
    if (self.swaps_out(input, cancel)) return true;
    const link = if (fed) null else self.branch_row(input);
    const next = self.next_move(input, move_spec, link, let_go, cancel);
    const rolls_out = self.buffered == .roll and ticks >= cancel;
    if (next != null or rolls_out) {
        // nor does it turn into the riposte
        var asks = input;
        if (fed) asks.riposte_ok = false;
        if (self.begin(asks, next, solid)) {
            if (link) |b| if (b.turn and next == b.to) {
                self.dir = facing(self.dir, input.x, input.y);
            };
            return true;
        }
    }

    if (self.stuck_in(move_spec)) {
        self.niche.stuck += 1;
        return true;
    }
    self.mode_ticks += 1;
    if (self.keys()) |own| if (self.hold and self.mode_ticks == move_spec.windup) {
        const key = if (self.hold_heavy) own.heavy else own.light;
        const held_on = key.held_from(self.move);
        const from_here = switch (self.form) {
            .wolf => self.beast.holds(held_on orelse self.move),
            .zombie => self.fighter() != .arm or self.zombie.arm.drags(),
            .human, .cyborg, .vampire, .pirate, .alien, .dragon => true,
        };
        if (held_on) |held| if (from_here) {
            self.follow(held);
            self.hold = true;
            self.events.started = held;
            return true;
        };
    };
    // held through the wind up it charges from the tick the blade would come out
    if (move_spec.charges and self.hold and self.mode_ticks == move_spec.windup) {
        if (input.mana < self.charged_price(input)) {
            self.hold = false;
            self.events.no_mana = true;
            return true;
        }
        self.charge_from = self.move;
        self.move = if (self.hold_heavy) .charge else move_spec.niche.stance;
        return true;
    }
    if (self.mode_ticks < move_spec.total()) return true;
    self.set_mode(.idle);
    return false;
}

// the werewolf's strips say how far he goes in them, his moves how high he stands after them
fn beast_on(self: *Player, input: Input, solid: *const world_grid.Tiles.Solid) void {
    if (self.form != .wolf) return;
    self.beast.steers(self.move, .{ input.x, input.y }, self.mode_ticks, self.gain, self.dir);
    self.beast.moves_on(self.move, self.landed, self.mode_ticks, self.gain);
    self.move_by(along(self.dir.way(), player_form_wolf.ahead(self)), solid);
}

// what a tick of his move does to what the alien carries
fn alien_on(self: *Player) void {
    if (self.form != .alien) return;
    self.alien.moves_on(self.move, self.landed, self.mode_ticks, self.gain);
}

// the zombie's strips say how far he goes in them
fn zombie_on(self: *Player, solid: *const world_grid.Tiles.Solid) void {
    if (self.form != .zombie) return;
    self.move_by(along(self.dir.way(), player_form_zombie.ahead(self)), solid);
}

// the move of the zombie's sword that runs, null: none does
fn his_runs(self: *const Player) ?Zombie.Runs {
    if (self.fighter() != .driven or self.mode != .attack) return null;
    return .{ .move = self.move, .ticks = self.mode_ticks, .gain = self.gain };
}

fn door_sees(self: *const Player) ZombieDoor.Seen {
    return .{
        .in_hand = self.fighter() == .door,
        .dir = self.dir,
        .doing = switch (self.mode) {
            .idle, .swap, .morph => .stands,
            .walk => .walks,
            .run => .runs,
            .roll => .falls,
            .attack => .strikes,
        },
        .ticks = self.mode_ticks,
    };
}

// a held move that goes in rounds is at the end of one
fn round_over(self: *const Player) bool {
    if (self.fighter() == .gallows) {
        return self.zombie.gallows.round_over(self.move, self.mode_ticks);
    }
    if (self.fighter() == .candelabra) return self.zombie.candelabra.round_over(self.hold);
    if (self.fighter() == .telly) {
        return fight_form_zombie_telly.round_over(self.move, self.mode_ticks, self.gain);
    }
    if (self.form == .zombie) return fight_form_zombie_shovel.round_over(
        self.move,
        self.mode_ticks,
    );
    return self.beast.round_over(self.mode_ticks, self.gain);
}

// held on, it has another round in it
fn goes_round_again(self: *const Player) bool {
    if (self.fighter() == .gallows) return self.zombie.gallows.goes_on(self.move);
    if (self.fighter() == .candelabra) return !self.zombie.candelabra.whole;
    return self.form == .zombie or self.beast.holds(self.move);
}

// between two rounds the stick turns him
fn turns_between(self: *const Player) bool {
    if (self.fighter() == .telly or self.fighter() == .candelabra) return false;
    if (self.fighter() == .gallows) return self.move == fight_form_zombie_gallows.sways;
    if (self.form == .zombie) return self.move != fight_form_zombie_shovel.whirls;
    return self.beast.turns();
}

// the swap key cutting an arm's move from `cancel` on (Keys.swap_cancels)
fn swaps_out(self: *Player, input: Input, cancel: u32) bool {
    if (!input.cycle_right or self.mode_ticks < cancel) return false;
    const own = self.keys() orelse return false;
    if (!own.swap_cancels) return false;
    self.swap_arm(self.in_hand().?);
    self.set_mode(.idle);
    return true;
}

// the key whose held move runs, null: none does
pub fn key_held_on(self: *const Player) ?*const combat.Key {
    const own = self.keys() orelse return null;
    const key = if (self.hold_heavy) &own.heavy else &own.light;
    return if (key.is_held(self.move)) key else null;
}

// an arm's held move: he walks at its pace, the facing kept (or runs on, steered: Niche.steers),
// until the key is let go, his stamina is drained or a dash cuts it
fn holding(
    self: *Player,
    input: Input,
    key: *const combat.Key,
    solid: *const world_grid.Tiles.Solid,
) bool {
    // his hands are full: nothing is let go
    if (input.drops_load) {
        self.set_mode(.idle);
        return true;
    }
    const move_spec = self.spec();
    self.beast_on(input, solid);
    self.alien_on();
    self.zombie_on(solid);
    self.mode_ticks += 1;
    const steered = input.x != 0 or input.y != 0;
    const walking = (steered or move_spec.niche.steers) and move_spec.niche.walk > 0;
    self.niche.run_ticks = if (walking) self.niche.run_ticks +| 1 else 0;
    if (walking) {
        const pace = waded(move_spec.niche.walk, input.wade);
        self.move_by(stride(input.x, input.y, self.dir, pace), solid);
        // what he drags comes round after him
        const turns = move_spec.niche.steers or self.fighter() == .arm;
        if (turns and steered) self.dir = facing(self.dir, input.x, input.y);
    }
    // he picks where the iron flies while it goes round him
    if (steered and self.move == fight_form_zombie_irons.whirls and self.fighter() == .irons) {
        self.dir = facing(self.dir, input.x, input.y);
    }
    if (self.swaps_out(input, move_spec.cancel_from)) return true;
    if (self.buffered == .roll and self.mode_ticks >= move_spec.cancel_from) {
        if (self.begin(input, null, solid)) return true;
    }
    const drained = input.tired and move_spec.niche.drain > 0;
    if (self.mode_ticks < key.hold_least) return true;
    if (move_spec.niche.turns) {
        if (!self.round_over()) return true;
        const goes_on = self.goes_round_again();
        if (self.hold and !drained and goes_on) {
            if (steered and self.turns_between()) self.dir = facing(self.dir, input.x, input.y);
            return true;
        }
    } else if (self.hold and !drained) return true;

    const held = self.mode_ticks;
    const after = key.after(self.move) orelse {
        self.set_mode(.idle);
        return true;
    };
    // the wolf's weapon says which it is as he stands
    self.follow(if (self.form == .wolf) self.beast.pressed(after) else after);
    self.niche.held_ticks = @intCast(@min(held, std.math.maxInt(u16)));
    self.events.started = self.move;
    // let go on an empty bar it goes off all the same, the press was paid
    self.events.spend = if (input.tired) 0 else self.spec().stamina;
    return true;
}

/// a landed sticking blade (Dreck's twist) waits at its end in the mob for the rip's press
pub fn stuck_in(self: *const Player, move_spec: combat.Spec) bool {
    const at_end = self.mode_ticks == move_spec.windup + move_spec.active;
    const twists_left = self.niche.stuck < move_spec.niche.stick;
    return move_spec.niche.stick > 0 and self.landed and at_end and twists_left;
}

fn branch_row(self: *const Player, input: Input) ?branch.Link {
    return branch.pick(
        self.fighter(),
        self.move,
        self.buffered,
        self.stick(input),
        self.mode_ticks,
        self.landed,
    );
}

// the stick against the facing, by the part of the stick along the facing
pub fn stick(self: *const Player, input: Input) branch.Stick {
    if (input.x == 0 and input.y == 0) return .none;
    const forward = @reduce(.Add, self.dir.way() * @Vector(2, i32){ input.x, input.y });
    if (forward > 0) return .forward;
    if (forward < 0) return .back;
    return .side;
}

fn held_key(self: *const Player, input: Input) bool {
    if (input.blanked) return self.hold;
    return if (self.hold_heavy) input.heavy_held else input.attack_held;
}

// Reach comes level over `charge_min` ticks of the hold, then the run starts; let go before,
// or with no stamina left, the light it was pressed for goes off
fn leveling(self: *Player, input: Input) bool {
    self.niche.run_ticks = 0;
    self.mode_ticks += 1;
    const held = held_key(self, input) and !input.tired;
    if (held and self.mode_ticks < combat.charge_min) return true;
    self.move = if (held) .reach_run else self.charge_from;
    self.mode_ticks = if (held) 0 else self.spec().windup;
    if (!held) {
        self.hold = false;
        return true;
    }
    self.events.started = self.move;
    self.events.spend = self.spec().stamina;
    return true;
}

fn charging(self: *Player, input: Input, solid: *const world_grid.Tiles.Solid) bool {
    self.mode_ticks += 1;
    const walking = (input.x != 0 or input.y != 0) and !self.rooted() and input.charge_walks;
    self.niche.run_ticks = if (walking) self.niche.run_ticks +| 1 else 0;
    if (walking) {
        const pace = @divTrunc(self.shape().run * charge_walk_tenths, 10);
        self.move_by(stride(input.x, input.y, self.dir, waded(pace, input.wade)), solid);
    }
    const charge = class.by_weapon.getPtrConst(self.fighter()).charge;
    if (held_key(self, input) and self.mode_ticks < charge.max) return true;

    self.niche.run_ticks = 0;
    const held = self.mode_ticks;
    self.niche.held_ticks = @intCast(held);
    const broke = input.mana < self.charged_price(input);
    if (broke and held >= charge.full) self.events.no_mana = true;
    const channels = self.move == .channel;
    // a blade's hold short of full is its heavy; a scroll's and a channel stay what was pressed
    const short: combat.Move = if (self.casts() or channels) self.charge_from else .heavy;
    const into: combat.Move = into: {
        if (held < charge.min or input.tired or broke) break :into self.charge_from;
        if (held < charge.full) break :into short;
        if (self.niche.taut) break :into .finisher;
        break :into if (channels) .channeled else .charged;
    };
    // whetted in the hold, what was pressed dull goes off bright
    self.move = self.whetted(into);
    self.mode_ticks = self.spec().windup;

    if (self.move != self.charge_from) {
        self.events.started = self.move;
        const weapon = self.fighter();
        const paid = class.spec(weapon, self.charge_from).stamina;
        // the pressed blow is paid, whetted or not
        self.events.spend = if (into == self.charge_from)
            0
        else
            class.spec(weapon, self.move).stamina -| paid;
    }
    return true;
}

// the heavy classes (their own heavy roll) stand rooted while a charge builds, but for the one
// that is carried to its foe
fn rooted(self: *const Player) bool {
    const about = class.by_weapon.getPtrConst(self.fighter());
    return about.roll != null and !about.strides;
}

fn free(self: *Player, input: Input, solid: *const world_grid.Tiles.Solid) void {
    const moving = input.x != 0 or input.y != 0;
    if (moving) self.dir = facing(self.dir, input.x, input.y);
    self.beast.looks(self.dir);

    if (input.morph) {
        const into: ?fight_form.Id = if (self.form != .human) .human else input.ring;
        if (into) |form| {
            self.set_mode(.morph);
            self.mode_ticks = 1;
            self.morph_to = form;
            self.events.morphing = true;
            self.buffered = .none;
            return;
        }
        self.events.no_ring = true;
    }

    const swaps_weapon = self.shape().weapon == null and self.shape().armed;
    if (input.cycle_right and self.shape().arms) {
        if (self.in_hand()) |at| {
            self.swap_arm(at);
        }
    } else if (input.cycle_right and self.shape().sets == .vampire) {
        const next = self.sets.next();
        self.events.swapped = self.sets.set != next;
        self.sets.set = next;
        self.buffered = .none;
    } else if ((input.cycle_right or self.swap_again) and self.shape().sets == .pirate) {
        self.swap_again = false;
        const free_hand = !self.niche.cutlass.away;
        if (free_hand and self.hats.next() != self.hats.set) return self.set_mode(.swap);
    } else if (input.cycle_right and self.shape().sets == .zombie) {
        const next = self.zombie.held.next();
        self.events.swapped = self.zombie.held.set != next;
        self.zombie.held.set = next;
        self.buffered = .none;
    } else if (input.cycle_right and self.shape().sets == .wolf) {
        if (self.beast.changes()) {
            self.set_mode(.swap);
            self.mode_ticks = self.beast.leaves_from();
            return self.takes_up();
        }
    } else if (input.cycle_right and swaps_weapon) {
        self.weapon = input.cycle.next(self.weapon);
        self.events.swapped = true;
    }

    if (self.buffered != .none and self.begin(input, self.pick(input), solid)) return;

    const next: Mode = next: {
        if (!moving) break :next .idle;
        if (input.run) break :next .run;
        break :next .walk;
    };
    if (self.mode == .run and next != .run) {
        self.beast.ran(self.niche.run_ticks);
        self.zombie.ran(self.niche.run_ticks);
        self.dragon.ran(self.niche.run_ticks);
    }
    self.niche.run_ticks = if (next == .run) self.niche.run_ticks +| 1 else 0;
    if (next == .run) {
        self.since_run = 0;
        self.beast.drops();
    } else if (moving) {
        self.beast.halts = false;
        self.zombie.halts = false;
        self.dragon.halts = false;
    }
    self.set_mode(next);
    self.mode_ticks += @intFromBool(input.acts);

    if (moving) {
        const even = if (next == .run) self.shape().run else self.shape().walk;
        // his planted foot stays where it stands
        const full = if (self.form == .zombie) player_form_zombie.ahead(self) else even;
        const pace = @divTrunc(full * input.pace, Slow.quarters);
        self.move_by(stride(input.x, input.y, self.dir, waded(pace, input.wade)), solid);
    } else if (self.form == .wolf) {
        self.move_by(along(self.dir.way(), player_form_wolf.ahead(self)), solid);
    } else if (self.form == .zombie) {
        self.move_by(along(self.dir.way(), player_form_zombie.ahead(self)), solid);
    } else if (self.form == .dragon) {
        self.move_by(along(self.dir.way(), player_form_dragon.ahead(self)), solid);
    }
}

// he stands and bows; the dash cuts it at any tick, a blow too (Game): before the hat has turned
// under water he keeps the old one; an attack key waits for its end
fn swap_tick(self: *Player, input: Input, solid: *const world_grid.Tiles.Solid) bool {
    if (input.cycle_right) self.swap_again = true;
    if (self.buffered == .roll and self.begin(input, null, solid)) return true;
    self.mode_ticks += 1;
    if (self.mode_ticks == fight_form_pirate.turned_at) {
        self.hats.set = self.hats.next();
        self.events.swapped = true;
    }
    if (self.mode_ticks < fight_form_pirate.swap_ticks) return true;
    self.set_mode(.idle);
    return false;
}

// he stands while one weapon leaves him and the next comes; the dash cuts it at any tick, a blow
// too (hurt.zig), the key once more goes on to the one after; an attack key waits for its end
fn beast_tick(self: *Player, input: Input, solid: *const world_grid.Tiles.Solid) bool {
    const beast = &self.beast;
    const levels = beast.held.levels;
    if (input.cycle_right) {
        const after = beast.held.after(beast.change.to);
        self.mode_ticks = beast.change.again(self.mode_ticks, levels, after);
        self.takes_up();
        return true;
    }
    if (self.buffered == .roll and self.begin(input, null, solid)) return true;
    self.mode_ticks = beast.change.next_tick(self.mode_ticks, levels) orelse {
        self.set_mode(.idle);
        return false;
    };
    self.takes_up();
    return true;
}

fn takes_up(self: *Player) void {
    self.beast.takes_up(self.mode_ticks);
    const held = self.beast.held;
    self.gain = fight_form_wolf.level_of(held.levels, held.set) - 1;
}

fn swap_arm(self: *Player, from: arm_band.Arm) void {
    self.arms.held = fight_form_cyborg.next(from, self.arms.levels).?;
    self.gain = self.arms.levels.get(self.arms.held) - 1;
    self.arms.charge = 0;
    self.arms.release_stage = null;
    self.buffered = .none;
    self.events.swapped = true;
}

// the move a press of an arm's key starts from where he stands
fn keyed(self: *const Player, key: *const combat.Key, input: Input) ?combat.Move {
    if (key.loads) return load.release(self.arms.release_stage orelse return null);
    if (key.opened != null and input.riposte_ok) return key.opened;
    if (key.rolled != null and self.since_roll <= combat.roll_attack_grace) return key.rolled;
    const ran = self.mode == .run and self.niche.run_ticks >= combat.sprint_min;
    if (key.ran != null and ran) return key.ran;
    if (key.pushed != null and (input.x != 0 or input.y != 0)) return key.pushed;
    const plain = key.starts() orelse return null;
    return switch (self.form) {
        .wolf => self.beast.pressed(plain),
        .alien => self.alien.pressed(plain, self.gain),
        .zombie => self.zombie.pressed(plain, if (self.mode == .attack) self.move else null),
        .human, .cyborg, .vampire, .pirate, .dragon => plain,
    };
}

fn pick(self: *const Player, input: Input) ?combat.Move {
    if (self.keys()) |own| switch (self.buffered) {
        .light => return self.keyed(&own.light, input),
        .heavy => return self.keyed(&own.heavy, input),
        .roll, .parry, .spell, .none => {},
    };
    return switch (self.buffered) {
        .light => light: {
            if (self.casts()) break :light .light1;
            if (input.riposte_ok) break :light .riposte;
            if (self.since_roll <= combat.roll_attack_grace) break :light .roll_attack;
            const sprinting = self.mode == .run and self.niche.run_ticks >= combat.sprint_min;
            if (sprinting) break :light .sprint_attack;
            break :light .light1;
        },
        .heavy => .heavy,
        .parry => .parry,
        .spell => class.by_weapon.getPtrConst(self.fighter()).spell,
        .roll, .none => null,
    };
}

fn begin(
    self: *Player,
    input: Input,
    forced_move: ?combat.Move,
    solid: *const world_grid.Tiles.Solid,
) bool {
    const press = self.buffered;
    if (press == .none) return false;
    if (press == .light) self.arms.release_stage = null;

    if (press != .roll and !self.armed()) {
        self.buffered = .none;
        return false;
    }

    if (press == .parry and (!self.shape().can_parry or self.casts())) {
        self.buffered = .none;
        return false;
    }

    // a spell with none in the class, or a release with no level waiting
    if (press != .roll and forced_move == null) {
        self.buffered = .none;
        return false;
    }

    const light = press == .light;
    // a held key going on into its held move (Dreck's flurry) is no press: an opened mob in
    // reach doesn't turn it into the riposte
    const running = self.spec();
    const own_hold = running.niche.held != running.chain;
    const held_on = forced_move != null and
        (own_hold and forced_move == running.niche.held or forced_move == running.niche.let_go);
    const plain: ?combat.Move = if (self.casts()) null else .riposte;
    const opened = if (self.keys()) |own| own.light.opened else plain;
    const ripostes = light and input.riposte_ok and !held_on;
    const asked = if (ripostes) opened orelse forced_move else forced_move;
    const chosen_move = if (asked) |move| self.whetted(move) else null;
    const chosen_spec = if (chosen_move) |move|
        class.spec_at(self.fighter(), move, self.gain)
    else
        null;
    const roll_costs = 1;
    const cost = if (chosen_spec) |chosen| chosen.stamina else roll_costs;
    const mana = if (chosen_spec) |chosen| combat.mana_price(chosen, input.circle_lit) else 0;

    const short_of_mana = mana > input.mana;
    if ((input.tired and cost > 0) or short_of_mana) {
        self.buffered = .none;
        if (short_of_mana) self.events.no_mana = true else self.events.denied = true;
        return false;
    }

    self.buffered = .none;
    const move = chosen_move orelse {
        self.rolling = self.next_roll();
        self.since_run = std.math.maxInt(u16);
        self.set_mode(.roll);
        self.beast.drops();
        self.events.rolled = true;
        self.zombie.stopped = false;
        self.roll_vel = stride(input.x, input.y, self.dir, self.rolling.speed);
        self.move_by(self.dashes() + @Vector(2, i32){ input.carry, 0 }, solid);
        self.mode_ticks = 1;
        return true;
    };

    const in_row = self.mode == .attack and combat.is_light(self.move);
    const class_row = class.by_weapon.getPtrConst(self.fighter());
    const quickens = class_row.momentum and combat.is_light(move);
    const step_up = @min(combat.momentum_steps, self.niche.momentum +| 1);
    self.niche.momentum = if (quickens and in_row) step_up else 0;

    self.set_mode(.attack);
    self.since_run = std.math.maxInt(u16);
    self.mode_ticks = 0;
    self.move = move;

    const heavy_charge = press == .heavy and input.heavy_held and
        (self.casts() or self.spec().charges);
    const light_charge = !self.casts() or class.light_charges(self.fighter());
    self.hold = (light and input.attack_held and light_charge) or heavy_charge;
    self.hold_heavy = heavy_charge;
    if (self.keys() != null and press == .heavy) {
        self.hold = input.heavy_held;
        self.hold_heavy = true;
    }
    self.landed = false;
    self.niche.stuck = 0;
    self.niche.after_hop = self.niche.hops_back;
    self.niche.hops_back = false;
    self.niche.clings = false;
    self.niche.taut = false;
    self.niche.held_ticks = 0;
    self.events.started = move;
    self.events.spend = if (self.spec().niche.pays_late) 0 else cost;

    if (carries(move)) {
        self.entry_step = @min(self.last_step, self.rolling.speed);
        // a roll's last tick has gone its dash already
        if (@reduce(.And, self.pos == self.prev_pos)) self.carry_on(self.spec(), 0, solid);
    }
    return true;
}

fn whetted(self: *const Player, move: combat.Move) combat.Move {
    const bright = self.edge.bright() and self.fighter() == .hedgecutter;
    return if (bright) fight_weapon_hedgecutter.whetted(move) else move;
}

fn charged_price(self: *const Player, input: Input) f32 {
    const channels = self.move == .channel or self.spec().niche.stance == .channel;
    const into: combat.Move = if (channels and !self.hold_heavy) .channeled else .charged;
    return combat.mana_price(class.spec(self.fighter(), into), input.circle_lit);
}

fn carries(move: combat.Move) bool {
    return move == .sprint_attack or move == .roll_attack;
}

// `done` wind up ticks of the way from the entry speed to the move's own step, along the facing
fn carry_on(
    self: *Player,
    move_spec: combat.Spec,
    done: u32,
    solid: *const world_grid.Tiles.Solid,
) void {
    const entry = self.entry_step;
    const windup: i32 = @intCast(move_spec.windup);
    // the start passes 0, also for a move with no wind up
    if (done == 0) return self.move_by(along(self.dir.way(), entry), solid);
    const gained = @divTrunc((move_spec.step - entry) * @as(i32, @intCast(done)), windup);
    self.move_by(along(self.dir.way(), entry + gained), solid);
}

pub fn spec(self: *const Player) combat.Spec {
    var move_spec = class.spec_at(self.fighter(), self.move, self.gain);
    if (!self.niche.hops_back) move_spec.niche.back_hop = 0;
    if (self.niche.clings) move_spec.niche.lance = 0;
    if (self.gain > 0) move_spec.niche.lance += move_spec.niche.lance_gains[self.gain - 1];
    if (self.gain > 0) if (move_spec.niche.from_second) |next| {
        move_spec.chain = next;
    };
    const sprung = self.niche.after_hop and move_spec.niche.spring > 0;
    if (sprung) move_spec.step = move_spec.niche.spring;
    if (move_spec.niche.whirls > 0) move_spec = combat.whirled(
        move_spec,
        self.niche.whirl_levels,
    );
    if (move_spec.niche.rounds > 0) move_spec = combat.volleyed(
        move_spec,
        self.niche.volley_levels,
    );
    if (self.niche.momentum == 0 or !combat.is_light(self.move)) return move_spec;
    return combat.hastened(move_spec, self.niche.momentum);
}

/// the hop back's stride this tick, at a leap's even pace through the air under the lift's arc
/// (hop_lift); the tick into the hop, null while the move stands
pub fn hop_back(
    self: *Player,
    move_spec: combat.Spec,
    solid: *const world_grid.Tiles.Solid,
) ?u32 {
    const hop = move_spec.hopped(self.mode_ticks) orelse return null;
    const leap = @divTrunc(move_spec.niche.back_hop, combat.back_hop_ticks);
    self.move_by(along(self.dir.way(), -leap), solid);
    return hop;
}

/// the game turns the running move into `move` from its start, no press and no cost (Well
/// Chain's landed cast: the reel or the leap); a press waiting in the buffer carries on
pub fn follow(self: *Player, move: combat.Move) void {
    self.move = move;
    self.mode_ticks = 0;
    self.landed = false;
    self.hold = false;
}

pub fn fighter(self: *const Player) combat.Weapon {
    const own_form = self.shape();
    if (own_form.arms) return fight_form_cyborg.weapon(self.in_hand() orelse .saber);
    return switch (own_form.sets) {
        .vampire => self.sets.weapon(),
        .pirate => self.hats.weapon(),
        .wolf => self.beast.held.weapon(),
        .alien => self.alien.held.weapon(),
        .zombie => self.zombie.held.weapon(),
        .none => own_form.weapon orelse self.weapon,
    };
}

/// the class the hud shows as in hand: a set of a form that has them, an arm of the cyborg's,
/// else the right hand's
pub fn wielded(self: *const Player) combat.Weapon {
    const own = self.shape().sets != .none or self.in_hand() != null;
    return if (own) self.fighter() else self.weapon;
}

// the form's own roll or a heavy class's; the human's goes further out of a run
fn next_roll(self: *const Player) combat.Roll {
    const own_form = self.shape();
    const own: combat.Roll = .{
        .ticks = if (own_form.dash_goes == .glides)
            player_form_dragon.glide_ticks(self)
        else
            own_form.dash_ticks orelse roll_ticks,
        .speed = own_form.dash,
        .stamina = own_form.dash_cost,
    };
    // an unarmed form keeps the human's blade in its fighter, not in its hands
    const class_row = class.by_weapon.getPtrConst(self.fighter());
    const held = if (own_form.armed) class_row.roll else null;
    const roll = held orelse own;
    const sprint = self.form == .human and self.since_run <= combat.sprint_roll_grace;
    return if (sprint) combat.sprinted(roll) else roll;
}

// null: none owned, or another form
pub fn in_hand(self: *const Player) ?arm_band.Arm {
    if (!self.shape().arms) return null;
    return fight_form_cyborg.owned(self.arms.held, self.arms.levels);
}

pub fn armed(self: *const Player) bool {
    if (self.shape().arms) return self.in_hand() != null;
    return self.shape().armed;
}

pub fn casts(self: *const Player) bool {
    return class.is_scroll(self.fighter());
}

pub fn shape(self: *const Player) *const Form {
    return Form.forms.getPtrConst(self.form);
}

pub fn drawn_form(self: *const Player) *const Form {
    return Form.forms.getPtrConst(self.drawn_id());
}

pub fn drawn_id(self: *const Player) fight_form.Id {
    if (self.mode != .morph or self.morph_to == .human) return self.form;
    return self.morph_to;
}

/// what the drawn form shows at its own level
pub fn cells(self: *const Player) *const Form.Cells {
    return self.drawn_form().cells(self.scariness);
}

/// the vampire's body level counted from 0
pub fn coat_index(self: *const Player) usize {
    return self.coat -| 1;
}

pub fn most_blood(self: *const Player) u3 {
    return Blood.most(self.coat_index());
}

/// a blood stack more, up to what his body level holds; true when one came
pub fn feed_blood(self: *Player) bool {
    return self.blood.feed(self.most_blood());
}

/// the hp a drink of `hp` gives him at his body level
pub fn drunk(self: *Player, hp: u16) u16 {
    return self.blood.healed(hp, self.coat_index());
}

/// form time parts a tick: his own body levels stretch the vampire's and the werewolf's (the user
/// 2026-12-23, 12-25)
pub fn form_drain(self: *const Player) i32 {
    const drain = self.shape().drain;
    const tenths: i32 = switch (self.form) {
        .vampire => @intCast(self.coat_index()),
        .wolf => player_form_wolf.body_level(self) - 1,
        .human, .cyborg, .pirate, .alien, .zombie, .dragon => return drain,
    };
    return @divExact(drain * (10 - tenths), 10);
}

pub fn morph_len(self: *const Player) u32 {
    if (self.drawn_id() == .wolf) return player_form_wolf.change_ticks(self);
    if (self.drawn_id() == .cyborg) return player_form_cyborg_change.ticks(self);
    if (self.drawn_id() == .pirate) return player_form_pirate_under.change_ticks(self);
    if (self.change_beats()) |beats| return SheetStrip.ticks_of(beats);
    return if (self.morph_to == .human) morph_out_ticks else morph_in_ticks;
}

// the man is out of the wolf's hide: he need not see it go
fn walks_out(self: *const Player, left: u32) bool {
    return self.form == .wolf and self.morph_to == .human and left <= player_form_wolf.steps_out;
}

pub fn change_beats(self: *const Player) ?[]const SheetStrip.Beat {
    const shown = self.cells();
    return if (self.morph_to == .human) shown.change_out else shown.change_in;
}

/// the spell the move lets go this tick; a charging cast still held at its wind up's end waits:
/// the charge takes it over (Back To Ashes' fireballs into the bomb)
pub fn cast_now(self: *const Player) combat.Cast {
    const move_spec = self.spec();
    if (self.mode != .attack or self.mode_ticks != move_spec.windup) return .none;
    if (move_spec.charges and self.hold) return .none;
    return move_spec.cast;
}

pub fn armored(self: *const Player) bool {
    const move_spec = self.spec();
    const before_end = self.mode_ticks < move_spec.windup + move_spec.active;
    return self.mode == .attack and move_spec.armor and before_end;
}

pub fn set_mode(self: *Player, next: Mode) void {
    if (next == self.mode) return;
    const next_moves = next == .walk or next == .run;
    const same_strip = next_moves and (self.mode == .walk or self.mode == .run);
    if (self.mode == .swap and self.form == .pirate) self.pool = .{
        .left = if (self.mode_ticks < fight_form_pirate.swap_ticks)
            Pool.after_cut
        else
            Pool.after_whole,
        .pos = self.pos,
        .dir = self.dir,
    };
    self.mode = next;
    if (next != .idle and next != .swap) self.swap_again = false;
    self.trail_len = 0;
    if (!same_strip) self.mode_ticks = 0;
}

fn waded(pace: i32, wade: bool) i32 {
    return if (wade) @divTrunc(pace * wade_hundredths, 100) else pace;
}

fn along(way: @Vector(2, i32), length: i32) @Vector(2, i32) {
    return way * @as(@Vector(2, i32), @splat(length));
}

const diagonal_share = fixed.sub(std.math.sqrt1_2);

// on whole quarter px a diagonal's px steps fall on a steady beat (walk 1 1 1 0), never uneven
fn diagonal_pace(pace: i32) i32 {
    const exact = @divTrunc(pace * diagonal_share, fixed.one);
    const quarter = fixed.one / 4;
    return @divTrunc(exact + quarter / 2, quarter) * quarter;
}

/// `pace` subpixels along the stick (eight ways, a diagonal as long as a straight step), the
/// facing with the stick let go
pub fn stride(x: i2, y: i2, dir: SheetStrip.Dir, pace: i32) @Vector(2, i32) {
    if (x == 0 and y == 0) return along(dir.way(), pace);
    const diagonal = x != 0 and y != 0;
    const length = if (diagonal) diagonal_pace(pace) else pace;
    return along(.{ x, y }, length);
}

fn facing(current: SheetStrip.Dir, x: i2, y: i2) SheetStrip.Dir {
    const horizontal: ?SheetStrip.Dir = switch (x) {
        1 => .right,
        0 => null,
        -2, -1 => .left,
    };
    const vertical: ?SheetStrip.Dir = switch (y) {
        1 => .down,
        0 => null,
        -2, -1 => .up,
    };
    if (horizontal != null and vertical != null) {
        if (current == horizontal.? or current == vertical.?) return current;
        return horizontal.?;
    }
    return horizontal orelse vertical.?;
}

/// a paced step: a diagonal's axes cross their px together (fixed.lockstep)
pub fn move_by(self: *Player, step: @Vector(2, i32), solid: *const world_grid.Tiles.Solid) void {
    self.pos = world_grid.Tiles.slide(solid, fixed.lockstep(self.pos, step), step, box).pos;
}

/// straight to `to` unless a wall stops it, landing on it exactly
pub fn move_to(self: *Player, to: @Vector(2, i32), solid: *const world_grid.Tiles.Solid) void {
    self.pos = world_grid.Tiles.slide(solid, self.pos, to - self.pos, box).pos;
}

/// where the body is drawn `alpha` of the way into this tick, between the whole px it stood on
pub fn drawn_at(self: *const Player, alpha: f32) @Vector(2, f32) {
    return between(self.prev_pos, self.pos, alpha);
}

fn between(from: @Vector(2, i32), to: @Vector(2, i32), alpha: f32) @Vector(2, f32) {
    const was = fixed.px_float(from);
    const now = fixed.px_float(to);
    return was + (now - was) * @as(@Vector(2, f32), @splat(alpha));
}

/// the body's box in whole px, as what his statuses shed starts on it
pub fn body_box(self: *const Player) [4]i32 {
    const at = fixed.px(self.pos);
    return .{ at[0] + body[0], at[1] + body[1], body[2], body[3] };
}

/// the feet's box in whole px, the box the slide moves
pub fn feet(self: *const Player) [4]i32 {
    const at = fixed.px(self.pos);
    return .{ at[0] + box_x, at[1] + box_y, box_w, box_h };
}

/// the feet box's middle in subpixels
pub fn feet_middle(self: *const Player) @Vector(2, i32) {
    return self.pos + fixed.middle(box);
}

/// the casting hands: hands_out px ahead of the feet along the facing, hands_up px over them
const hands_out = 6;
pub const hands_up = 10;

pub fn hands(self: *const Player) @Vector(2, i32) {
    return self.hands_ground() - fixed.from_px(.{ 0, hands_up });
}

pub fn hands_ground(self: *const Player) @Vector(2, i32) {
    const out = self.dir.way() * @as(@Vector(2, i32), @splat(hands_out));
    return self.feet_middle() + fixed.from_px(out);
}

pub fn flinching(self: *const Player) bool {
    // a blow moves the zombie a little and stops nothing (the user 2026-12-24)
    if (self.form == .zombie) return false;
    return self.mode != .roll and @reduce(.Add, @abs(self.knock)) > flinch_knock;
}

// the mode first: an idle tick needs no spec
pub fn sword_box(self: *const Player) ?[4]i32 {
    if (self.mode != .attack) return null;
    const move_spec = self.spec();
    if (!move_spec.blade() or !move_spec.out(self.mode_ticks)) return null;
    return self.reach_box(move_spec);
}

pub fn reach_box(self: *const Player, move_spec: combat.Spec) [4]i32 {
    const feet_box = self.feet();
    const mid = fixed.px(fixed.middle(feet_box));
    const reach = move_spec.reach;
    const sweep = move_spec.sweep;
    const area = move_spec.niche.area;
    if (area > 0) {
        const center = mid + self.dir.way() * @as(@Vector(2, i32), @splat(reach));
        return .{ center[0] - area, center[1] - area, area * 2, area * 2 };
    }

    const half = @divFloor(sweep, 2);
    return switch (self.dir) {
        .right => .{ feet_box[0] + feet_box[2], mid[1] - half - blade_rise_side, reach, sweep },
        .left => .{ feet_box[0] - reach, mid[1] - half - blade_rise_side, reach, sweep },
        .down => .{ mid[0] - half, feet_box[1] + feet_box[3], sweep, reach },
        .up => .{ mid[0] - half, feet_box[1] - reach - blade_rise_up, sweep, reach },
    };
}

pub fn parrying(self: *const Player) bool {
    return self.mode == .attack and self.move == .parry and self.spec().out(self.mode_ticks);
}

pub fn invulnerable(self: *const Player) bool {
    if (self.grip != null) return true;
    if (self.mode == .morph) return true;
    if (self.mode == .attack) return self.spec().invulnerable or self.beast.covered;
    if (self.mode == .roll and self.shape().misty) return true;
    if (self.shape().dash_goes == .falls) return false;
    const in_window = self.mode_ticks >= invulnerable_from_tick and
        self.mode_ticks < invulnerable_to_tick + @as(u32, self.level) - 1;
    return self.mode == .roll and in_window;
}

/// ticks since a blade's held charge came full (let go now, it swings charged); null while it
/// fills and for a cast's, a form's or an arm's hold
pub fn charge_full_for(self: *const Player) ?u32 {
    const about = class.by_weapon.getPtrConst(self.fighter());
    const blade_charging = self.mode == .attack and self.move == .charge and about.kind == .blade;
    if (!blade_charging) return null;
    if (self.mode_ticks < about.charge.full) return null;
    return self.mode_ticks - about.charge.full;
}

pub fn swing_phase(self: *const Player) u32 {
    if (player_look.pose(self).held) return 0;
    return combat.phase(self.spec(), self.mode_ticks);
}

pub fn start_hop(self: *Player, to_y: i32) void {
    self.ledge_hop = .{ .ticks = ledge_hop_ticks, .from = self.pos[1], .to = to_y };
    self.set_mode(.idle);
}

pub fn hop_lift(self: *const Player) f32 {
    if (self.grip) |held| return fixed.float_of(held.high);
    if (self.arms.lift != 0) return fixed.float_of(self.arms.lift);
    if (self.mode == .attack and self.spec().motion == .bite) {
        return fight_form_vampire.bite_lift(self.spec(), self.mode_ticks, self.niche.clings);
    }
    if (self.mode == .attack and self.move == .charge and self.fighter() == .bloodslash) {
        return fight_form_vampire_bloodslash.hover(self.mode_ticks);
    }
    // a thrown body's arc over the hop's even pace, down to the ground on its last tick
    if (self.mode == .attack) if (self.spec().hopped(self.mode_ticks)) |n| {
        const share = @as(f32, @floatFromInt(n + 1)) / combat.back_hop_ticks;
        return 4 * share * (1 - share) * back_hop_height;
    };
    const lift = wield.lift(self);
    if (lift != 0) return @floatCast(lift);
    if (self.ledge_hop) |hop| {
        const progress = 1 - @as(f32, @floatFromInt(hop.ticks)) / ledge_hop_ticks;
        return @sin(progress * std.math.pi) * hop_height;
    }
    if (self.drawn_id() == .wolf) return @floatFromInt(player_form_wolf.lift(self));
    const step = self.charge_steps() orelse return 0;
    return @floatFromInt(step % 2 * charge_step_lift);
}

/// null while it stands or no charge builds
fn charge_steps(self: *const Player) ?u16 {
    const in_charge = self.mode == .attack and self.move == .charge;
    const walking_charge = in_charge and self.niche.run_ticks > 0;
    if (!walking_charge) return null;
    return self.niche.run_ticks / walk_frame_ticks;
}

/// the foot that comes down this tick of a charge walk, null between steps
pub fn charge_footfall(self: *const Player) ?u1 {
    const step = self.charge_steps() orelse return null;
    if (step == 0 or self.niche.run_ticks % walk_frame_ticks != 0) return null;
    return @intCast(step % 2);
}

/// a warp: the camera cuts to the player, no glide from where it stood
pub fn place(self: *Player, pos: @Vector(2, i32)) void {
    self.pos = pos;
    self.prev_pos = pos;
    self.camera_lag = .{};
}

test {
    _ = @import("player/test_player.zig");
    _ = @import("player/form/test_cyborg.zig");
    _ = @import("player/test_morph.zig");
    _ = @import("player/test_look.zig");
    _ = CameraLag;
}
