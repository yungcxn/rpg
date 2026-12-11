//! the player: mode, form, weapon, stamina and its per tick movement
// FIXME: 880 lines and two concerns: the body's rules (modes, moves, chains, charge, movement)
// and how it is drawn (strip, shown_dir, attack_body, pose, the blade sources, frame, sprite,
// sprite_at, overhang, drawn: ~170 lines): the drawn body as Player/look.zig beside Pose.zig,
// Player.zig keeps the rules

const std = @import("std");
const Vec2 = @import("engine").vec.Vec2;
const art = @import("../art/art.zig");
const combat = @import("../fight/combat.zig");
const overworld = @import("../world/overworld.zig");
const Solid = overworld.Solid;

const Player = @This();
const Dir = art.Dir;
const tile_px = art.tile_px;

pub const Mode = enum { idle, walk, run, roll, attack, morph };
pub const Move = combat.Move;
pub const Weapon = combat.Weapon;
const cyborg = combat.cyborg;
pub const Form = @import("Player/Form.zig");
pub const FormId = Form.FormId;
pub const forms = Form.forms;
const Pose = @import("Player/Pose.zig");
const Bound = @import("Player/Bound.zig");
const poses = Pose.poses;
const Press = combat.Press;
const branches = combat.branches;

pub const walk_speed = 1.0;
pub const run_speed = 1.75;
pub const roll_speed = 2.5;
pub const morph_in_ticks = 40;
pub const morph_out_ticks = 30;
pub const trail_gap = 5;
// one tick past the oldest afterimage, which is drawn between it and the tick before
pub const trail_ticks = 17;
const roll_frames = art.player.roll.get(.down).frames;
pub const roll_ticks: u32 = roll_frames * roll_frame_ticks;
const roll_frame_ticks = 3;
const invulnerable_from_tick = 3;
const invulnerable_to_tick = 20;
pub const walk_frame_ticks = 8;
pub const run_frame_ticks = 5;
pub const idle_frame_ticks = 40;
// FIXME: std.math.sqrt1_2 is this constant; and the tuning constants are strewn between the
// fields and fns (here, after Input, after Events, before update): one block at the top
pub const inv_sqrt2 = 0.70710678;

const box_x = 3;
pub const box_y = 24;
const box_w = 10;
const box_h = 8;

pub const Input = struct {
    x: i2 = 0,
    y: i2 = 0,
    run: bool = false,
    press: Press = .none,
    attack_held: bool = false,
    // the heavy key held: a scroll's heavy charges by it (Back To Ashes' inferno bomb)
    heavy_held: bool = false,
    wade: bool = false,
    tired: bool = false,
    riposte_ok: bool = false,
    // the blade of the running move landed a hit this tick
    landed: bool = false,
    // FIXME: Input.stuck is never set or read (the player keeps its own stuck): delete it
    // ticks a stuck blade has waited in its mob (Spec.stick)
    stuck: u16 = 0,
    mana: f32 = 0,
    // the right hand's cycle key and what it cycles through (blades and owned scrolls)
    swap: bool = false,
    cycle: combat.Cycle = .{},
    morph: bool = false,
    // the form the ring in the active left quickslot allows, none: the morph key only
    // changes back
    ring: ?FormId = null,
    // px a tick the wind adds along x to a dash (the vampire's mist step rides it)
    carry: f32 = 0,
};

const wade_factor = 0.55;
// FIXME: two hops under one name: this ledge hop (hop, hop_ticks 20) and Reach's back hop
// (Spec.hop, combat.hop_ticks 12), both read in hop_lift: ledge_hop and back_hop; and
// `released` (a level) beside Class.released (a bool) and releases(): release_level
pub const hop_ticks = 20;
const hop_height = 10.0;
const back_hop_height = 7.0;

const Hop = struct { ticks: u8, from: f32, to: f32 };

pub const Events = struct {
    started: ?Move = null,
    spend: f32 = 0,
    denied: bool = false,
    swapped: bool = false,
    morphing: bool = false,
    // the morph key with no working ring in the active left slot: nothing changes
    no_ring: bool = false,
    rolled: bool = false,
    morphed: bool = false,
};
const knock_stop = 0.05;
const blade_rise_side = 6;
const blade_rise_up = 8;

// FIXME: a 31 field flat state where several fields serve one class or form (charge, released,
// arm, arm_levels: the cyborg; stuck: Dreck; momentum: Well Chain; running: Reach's
// steer): group them per owner, as Spec's niche fields (combat.zig FIXME), so the shared body
// state reads at a glance
pos: Vec2,
prev_pos: Vec2,
dir: Dir = .down,
mode: Mode = .idle,
mode_ticks: u32 = 0,
roll_vel: Vec2 = .{ 0, 0 },
knock: Vec2 = .{ 0, 0 },
hop: ?Hop = null,
// held by a mob (Game/fight/Carry.zig Grip): the height it holds the body at; no input acts
grip: ?f32 = null,
form: FormId = .human,
scariness: u3 = 0,
morph_to: FormId = .human,
trail: [trail_ticks]Vec2 = @splat(.{ 0, 0 }),
trail_len: u8 = 0,
weapon: Weapon = .hedgecutter,
// the cyborg's arm in hand and the level of each (the tree's, set by the game; 0: not owned)
arm: cyborg.Arm = .saber,
arm_levels: cyborg.Levels = cyborg.base,
// ticks the attack key has been held charging the cannon or punch, and the level of the
// release waiting in the buffer
charge: u16 = 0,
released: u3 = 0,
move: Move = .light1,
buffered: Press = .none,
buffer_age: u8 = 0,
hold: bool = false,
// the hold is the heavy key's (a scroll's heavy), not the attack key's
hold_heavy: bool = false,
landed: bool = false,
// ticks a stuck blade has waited in its mob (Spec.stick)
stuck: u16 = 0,
charge_from: Move = .light1,
// lights in a row of a momentum class (combat.Class.momentum), 0 after any other move
momentum: u2 = 0,
since_roll: u16 = std.math.maxInt(u16),
running: u16 = 0,
events: Events = .{},

pub fn init(pos: Vec2) Player {
    return .{ .pos = pos, .prev_pos = pos };
}

const knock_fade = 0.8;
const knock_control = 0.6;
const flinch_knock = 0.2;
const flash_knock = 2.0;

pub fn update(self: *Player, raw_input: Input, solid: *const Solid) void {
    self.prev_pos = self.pos;

    self.events = .{};
    if (self.grip != null) return;

    if (self.hop) |*hop| {
        hop.ticks -= 1;
        const progress = 1 - @as(f32, @floatFromInt(hop.ticks)) / hop_ticks;
        self.pos[1] = hop.from + (hop.to - hop.from) * progress;
        if (hop.ticks == 0) self.hop = null;
        return;
    }

    var input = raw_input;
    if (@abs(self.knock[0]) + @abs(self.knock[1]) > knock_stop) {
        self.move_by(self.knock, solid);
        if (@abs(self.knock[0]) + @abs(self.knock[1]) > knock_control) input = .{};
        self.knock = .{ self.knock[0] * knock_fade, self.knock[1] * knock_fade };
    }

    const let_go = self.charge_step(raw_input);
    self.remember(if (let_go) .light else self.own_press(input.press));
    if (!held_key(self, input)) self.hold = false;
    if (input.landed) self.landed = true;
    self.since_roll +|= 1;

    switch (self.mode) {
        .roll => {
            Bound.step(self, input.x, input.y);
            self.move_by(.{ self.roll_vel[0] + input.carry, self.roll_vel[1] }, solid);
            self.remember_trail();
            self.mode_ticks += 1;
            if (self.mode_ticks < roll_ticks) return;
            self.set_mode(.idle);
            self.since_roll = 0;
        },
        .attack => if (self.attack_tick(input, solid)) return,
        .morph => {
            self.mode_ticks += 1;
            if (self.mode_ticks < self.morph_len()) return;
            self.form = self.morph_to;
            self.events.morphed = true;
            self.set_mode(.idle);
            return;
        },
        else => {},
    }
    self.free(input, solid);
}

// FIXME: a second history of the player's positions beside cards/Homesick.zig's ring, and
// this one shifts the whole array every tick: one ring of positions both read
fn remember_trail(self: *Player) void {
    std.mem.copyBackwards(Vec2, self.trail[1..], self.trail[0 .. trail_ticks - 1]);
    self.trail[0] = self.pos;
    self.trail_len = @min(self.trail_len + 1, trail_ticks);
}

// where the body was one afterimage back, newest first, `alpha` of the way into this tick like
// the drawn body (smooth at any frame rate); as many as the form shows and the dash has run for
pub fn afterimages(
    self: *const Player,
    out: *[trail_ticks / trail_gap]Vec2,
    alpha: f32,
) []Vec2 {
    var n: usize = 0;
    while (n < self.shape().trail.images and (n + 1) * trail_gap + 1 < self.trail_len) : (n += 1) {
        const at = self.trail[(n + 1) * trail_gap];
        const older = self.trail[(n + 1) * trail_gap + 1];
        out[n] = .{ older[0] + (at[0] - older[0]) * alpha, older[1] + (at[1] - older[1]) * alpha };
    }
    return out[0..n];
}

// heavy outside a run casts the class's spell when it has one (the wolf howls, pounces in a run);
// a class that goes off on release takes no attack press (the hold charges it)
fn own_press(self: *const Player, press: Press) Press {
    if (self.releases() and (press == .light or press == .heavy)) return .none;
    const spell = combat.classes.getPtrConst(self.fighter()).spell != null;
    return if (press == .heavy and spell and self.mode != .run) .spell else press;
}

// only the cyborg's arms go off on release: every other form answers without a lookup
pub fn releases(self: *const Player) bool {
    if (!self.shape().arms) return false;
    return combat.classes.getPtrConst(self.fighter()).released;
}

// the hold charges in any mode but a change; letting go makes the press of the level reached
fn charge_step(self: *Player, input: Input) bool {
    if (!self.releases() or self.mode == .morph) {
        self.charge = 0;
        return false;
    }
    const cap = self.arm_levels.get(self.in_hand().?);
    if (input.attack_held) {
        self.charge = @min(self.charge + 1, cyborg.charge_top(cap));
        return false;
    }
    if (self.charge == 0) return false;
    self.released = cyborg.level_of(self.charge, cap);
    self.charge = 0;
    return true;
}

// the level the hold has reached so far, 0: not charging
pub fn charge_level(self: *const Player) u3 {
    const arm = self.in_hand() orelse return 0;
    return cyborg.level_of(self.charge, self.arm_levels.get(arm));
}

fn remember(self: *Player, press: Press) void {
    if (press != .none) {
        self.buffered = press;
        self.buffer_age = 0;
        return;
    }
    // a let go hold waits out the dash or move it was let go in: the charge is spent
    if (self.buffered == .light and self.releases()) return;
    self.buffer_age +|= 1;
    if (self.buffer_age > combat.buffer_ticks) self.buffered = .none;
}

fn attack_tick(self: *Player, input: Input, solid: *const Solid) bool {
    if (self.move == .charge) return self.charging(input);
    if (self.move == .level) return self.leveling(input);
    const move_spec = self.spec();
    if (move_spec.charges and self.hold and self.mode_ticks == move_spec.windup) {
        self.charge_from = self.move;
        self.move = if (self.hold_heavy) .charge else move_spec.stance;
        return true;
    }

    if (move_spec.out(self.mode_ticks)) {
        const ahead = direction(0, 0, self.dir);
        const px = move_spec.step + move_spec.lance_step(self.mode_ticks);
        self.move_by(.{ ahead[0] * px, ahead[1] * px }, solid);
    }
    const walking = move_spec.walk > 0 and (input.x != 0 or input.y != 0);
    if (move_spec.steers) self.running = if (walking) self.running +| 1 else 0;
    if (walking) {
        const way = direction(input.x, input.y, self.dir);
        self.move_by(.{ way[0] * move_spec.walk, way[1] * move_spec.walk }, solid);
        if (move_spec.steers) self.dir = facing(self.dir, input.x, input.y);
    }
    const let_go = if (self.hold) null else move_spec.let_go;
    if (let_go != null and input.tired) {
        self.set_mode(.idle);
        return false;
    }
    if (let_go != null and self.buffered == .none) self.buffered = .light;
    const ticks = self.mode_ticks;
    if (move_spec.held != null and self.buffered == .none and self.hold and
        ticks == move_spec.chain_from) self.buffered = .light;
    const cancel = move_spec.cancel_at(self.landed);
    const branch = self.branch_row(input);
    // FIXME: the next move as one 15 line nested conditional (branch, let go, chain heavy or
    // rip, held, chain, spell, cancel): a next_move fn of plain ifs, one rule a line, reads
    // and tests apart
    const next: ?Move = switch (self.buffered) {
        .light, .heavy => if (branch) |b|
            b.to
        else if (let_go != null and self.buffered == .light)
            let_go
        else if (ticks >= move_spec.chain_from)
            if (self.buffered != .light)
                if (self.stuck_in(move_spec)) .rip else move_spec.chain_heavy
            else if (move_spec.held != null and self.hold)
                move_spec.held
            else
                move_spec.chain
        else
            null,
        .spell => if (ticks >= move_spec.chain_from) move_spec.spell else null,
        .roll, .parry => if (ticks >= cancel) self.pick(input) else null,
        .none => null,
    };

    if (next != null or (self.buffered == .roll and ticks >= cancel)) {
        if (self.begin(input, next, solid)) {
            if (branch) |b| if (b.turn and next == b.to) {
                self.dir = facing(self.dir, input.x, input.y);
            };
            return true;
        }
    }

    if (self.stuck_in(move_spec)) {
        self.stuck += 1;
        return true;
    }
    self.mode_ticks += 1;
    if (self.mode_ticks < move_spec.total()) return true;
    self.set_mode(.idle);
    return false;
}

/// a landed sticking blade (Dreck's twist) waits at its end in the mob for the rip's press
pub fn stuck_in(self: *const Player, s: combat.Spec) bool {
    return s.stick > 0 and self.landed and self.mode_ticks == s.windup + s.active and
        self.stuck < s.stick;
}

fn branch_row(self: *const Player, input: Input) ?branches.Branch {
    return branches.pick(
        self.fighter(),
        self.move,
        self.buffered,
        self.stick(input),
        self.mode_ticks,
        self.landed,
    );
}

// the stick against the facing, by the part of the stick along the facing
pub fn stick(self: *const Player, input: Input) branches.Stick {
    if (input.x == 0 and input.y == 0) return .none;
    const ahead = direction(0, 0, self.dir);
    const along = ahead[0] * @as(f32, @floatFromInt(input.x)) +
        ahead[1] * @as(f32, @floatFromInt(input.y));
    return if (along > 0) .forward else if (along < 0) .back else .side;
}

fn held_key(self: *const Player, input: Input) bool {
    return if (self.hold_heavy) input.heavy_held else input.attack_held;
}

// Reach comes level over `charge_min` ticks of the hold, then the run starts; let go before,
// or with no stamina left, the light it was pressed for goes off
fn leveling(self: *Player, input: Input) bool {
    self.running = 0;
    self.mode_ticks += 1;
    const held = held_key(self, input) and !input.tired;
    if (held and self.mode_ticks < combat.charge_min) return true;
    self.move = if (held) .ram else self.charge_from;
    self.mode_ticks = if (held) 0 else self.spec().windup;
    if (!held) {
        self.hold = false;
        return true;
    }
    self.events.started = self.move;
    self.events.spend = self.spec().stamina;
    return true;
}

fn charging(self: *Player, input: Input) bool {
    self.mode_ticks += 1;
    if (held_key(self, input) and self.mode_ticks < combat.charge_max) return true;
    const held = self.mode_ticks;
    const broke = input.mana < combat.spec(self.fighter(), .charged).mana;
    // a blade's hold short of full is its heavy; a scroll's stays the spell it was pressed for
    const short: Move = if (self.casts()) self.charge_from else .heavy;
    const into: Move = if (held < combat.charge_min or input.tired or broke)
        self.charge_from
    else if (held < combat.charge_full) short else .charged;
    self.move = into;
    self.mode_ticks = self.spec().windup;
    if (into != self.charge_from) {
        self.events.started = into;
        const paid = combat.spec(self.fighter(), self.charge_from).stamina;
        self.events.spend = @max(0, combat.spec(self.fighter(), into).stamina - paid);
    }
    return true;
}

fn free(self: *Player, input: Input, solid: *const Solid) void {
    const moving = input.x != 0 or input.y != 0;
    if (moving) self.dir = facing(self.dir, input.x, input.y);

    if (input.morph) {
        const into: ?FormId = if (self.form != .human) .human else input.ring;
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

    if (input.swap and self.shape().arms) {
        if (self.in_hand()) |at| {
            self.arm = cyborg.next(at, self.arm_levels).?;
            self.charge = 0;
            self.released = 0;
            self.buffered = .none;
            self.events.swapped = true;
        }
    } else if (input.swap and self.shape().weapon == null and self.shape().armed) {
        self.weapon = input.cycle.next(self.weapon);
        self.events.swapped = true;
    }

    if (self.buffered != .none and self.begin(input, self.pick(input), solid)) return;

    const dir = direction(input.x, input.y, self.dir);
    const next: Mode = if (!moving) .idle else if (input.run) .run else .walk;
    self.running = if (next == .run) self.running +| 1 else 0;
    self.set_mode(next);
    self.mode_ticks += 1;

    if (moving) {
        const base = if (next == .run) self.shape().run else self.shape().walk;
        const speed = if (input.wade) base * wade_factor else base;
        self.move_by(.{ dir[0] * speed, dir[1] * speed }, solid);
    }
}

fn pick(self: *const Player, input: Input) ?Move {
    return switch (self.buffered) {
        .light => if (self.releases())
            (if (self.released > 0) cyborg.release(self.released) else null)
        else if (self.casts())
            .light1
        else if (input.riposte_ok)
            .riposte
        else if (self.since_roll <= combat.roll_attack_grace)
            .roll_attack
        else if (self.mode == .run and self.running >= combat.sprint_min)
            .sprint_attack
        else
            .light1,
        .heavy => .heavy,
        .parry => .parry,
        .spell => combat.classes.getPtrConst(self.fighter()).spell,
        .roll, .none => null,
    };
}

fn begin(self: *Player, input: Input, forced_move: ?Move, solid: *const Solid) bool {
    const press = self.buffered;
    if (press == .none) return false;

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
    const held_on = forced_move != null and
        (forced_move == running.held or forced_move == running.let_go);
    const riposte = light and input.riposte_ok and !self.casts() and !held_on and
        !self.releases();
    const chosen_move = if (riposte) Move.riposte else forced_move;
    const chosen_spec = if (chosen_move) |move| combat.spec(self.fighter(), move) else null;
    const roll_costs = 1;
    const cost = if (chosen_spec) |chosen| chosen.stamina else roll_costs;
    const mana = if (chosen_spec) |chosen| chosen.mana else 0;

    if ((input.tired and cost > 0) or mana > input.mana) {
        self.buffered = .none;
        self.events.denied = true;
        return false;
    }

    self.buffered = .none;
    const move = chosen_move orelse {
        self.set_mode(.roll);
        self.events.rolled = true;
        const dir = direction(input.x, input.y, self.dir);
        const speed = self.shape().dash;
        self.roll_vel = .{ dir[0] * speed, dir[1] * speed };
        self.move_by(.{ self.roll_vel[0] + input.carry, self.roll_vel[1] }, solid);
        self.mode_ticks = 1;
        return true;
    };

    const in_row = self.mode == .attack and combat.is_light(self.move);
    const quickens = combat.classes.getPtrConst(self.fighter()).momentum and combat.is_light(move);
    const step_up = @min(combat.momentum_steps, self.momentum +| 1);
    self.momentum = if (quickens and in_row) step_up else 0;
    self.set_mode(.attack);
    self.mode_ticks = 0;
    self.move = move;
    const heavy_charge = press == .heavy and input.heavy_held and
        (self.casts() or self.spec().charges);
    const light_charge = !self.casts() or combat.charges(self.fighter());
    self.hold = (light and input.attack_held and light_charge) or heavy_charge;
    self.hold_heavy = heavy_charge;
    self.landed = false;
    self.stuck = 0;
    self.events.started = move;
    self.events.spend = cost;
    return true;
}

pub fn spec(self: *const Player) combat.Spec {
    const s = combat.spec(self.fighter(), self.move);
    if (self.momentum == 0 or !combat.is_light(self.move)) return s;
    return combat.hastened(s, self.momentum);
}

/// the game turns the running move into `move` from its start, no press and no cost (Well
/// Chain's landed cast: the reel or the leap); a press waiting in the buffer carries on
pub fn follow(self: *Player, move: Move) void {
    self.move = move;
    self.mode_ticks = 0;
    self.landed = false;
    self.hold = false;
}

pub fn fighter(self: *const Player) Weapon {
    const s = self.shape();
    if (s.arms) return cyborg.weapon(self.in_hand() orelse .saber, self.arm_levels);
    return s.weapon orelse self.weapon;
}

// the cyborg's arm in hand (null: none owned, or another form)
pub fn in_hand(self: *const Player) ?cyborg.Arm {
    if (!self.shape().arms) return null;
    return cyborg.owned(self.arm, self.arm_levels);
}

// the form fights: its own weapon or the hand's, or for the cyborg an owned arm
pub fn armed(self: *const Player) bool {
    if (self.shape().arms) return self.in_hand() != null;
    return self.shape().armed;
}

// a scroll in hand: the attack keys cast its spells
pub fn casts(self: *const Player) bool {
    return combat.is_scroll(self.fighter());
}

pub fn shape(self: *const Player) *const Form {
    return forms.getPtrConst(self.form);
}

fn drawn_form(self: *const Player) *const Form {
    if (self.mode != .morph) return self.shape();
    return forms.getPtrConst(if (self.morph_to == .human) self.form else self.morph_to);
}

fn morph_len(self: *const Player) u32 {
    if (self.change_beats()) |beats| return art.ticks_of(beats);
    return if (self.morph_to == .human) morph_out_ticks else morph_in_ticks;
}

pub fn change_beats(self: *const Player) ?[]const art.Beat {
    const c = self.drawn_form().cells(self.scariness);
    return if (self.morph_to == .human) c.change_out else c.change_in;
}

/// the spell the move lets go this tick; a charging cast still held at its wind up's end waits:
/// the charge takes it over (Back To Ashes' heavy into the bomb)
pub fn cast_now(self: *const Player) combat.Cast {
    const s = self.spec();
    if (self.mode != .attack or self.mode_ticks != s.windup) return .none;
    if (s.charges and self.hold) return .none;
    return s.cast;
}

pub fn armored(self: *const Player) bool {
    const s = self.spec();
    return self.mode == .attack and s.armor and self.mode_ticks < s.windup + s.active;
}

pub fn set_mode(self: *Player, next: Mode) void {
    if (next == self.mode) return;
    const next_moves = next == .walk or next == .run;
    const same_strip = next_moves and (self.mode == .walk or self.mode == .run);
    self.mode = next;
    self.trail_len = 0;
    if (!same_strip) self.mode_ticks = 0;
}

// FIXME: direction(0, 0, dir) is the facing as a vector, Game.facing_vec again (three calls):
// one ahead(dir) on art.Dir (Game.zig FIXME), direction keeps the stick
fn direction(x: i2, y: i2, dir: Dir) Vec2 {
    if (x == 0 and y == 0) return switch (dir) {
        .down => .{ 0, 1 },
        .up => .{ 0, -1 },
        .right => .{ 1, 0 },
        .left => .{ -1, 0 },
    };
    const fx: f32 = @floatFromInt(x);
    const fy: f32 = @floatFromInt(y);
    const diagonal_scale: f32 = if (x != 0 and y != 0) inv_sqrt2 else 1.0;
    return .{ fx * diagonal_scale, fy * diagonal_scale };
}

fn facing(current: Dir, x: i2, y: i2) Dir {
    const horizontal: ?Dir = if (x > 0) .right else if (x < 0) .left else null;
    const vertical: ?Dir = if (y > 0) .down else if (y < 0) .up else null;
    if (horizontal != null and vertical != null) {
        if (current == horizontal.? or current == vertical.?) return current;
        return horizontal.?;
    }
    return horizontal orelse vertical.?;
}

pub fn move_by(self: *Player, vel: Vec2, solid: *const Solid) void {
    inline for (0..2) |axis| {
        if (vel[axis] != 0) {
            self.pos[axis] += vel[axis];
            self.resolve(axis, vel[axis], solid);
        }
    }
}

fn resolve(self: *Player, comptime axis: usize, vel: f32, solid: *const Solid) void {
    const hit = overworld.first_solid_in(solid, self.feet()) orelse return;
    const hit_tile: f32 = @floatFromInt(hit[axis]);
    const box_offset: f32 = if (axis == 0) box_x else box_y;
    const box_len: f32 = if (axis == 0) box_w else box_h;
    self.pos[axis] = if (vel > 0)
        hit_tile * tile_px - box_len - box_offset
    else
        (hit_tile + 1) * tile_px - box_offset;
}

pub fn feet(self: *const Player) [4]f32 {
    return .{ self.pos[0] + box_x, self.pos[1] + box_y, box_w, box_h };
}

pub fn feet_middle(self: *const Player) Vec2 {
    const f = self.feet();
    return .{ f[0] + f[2] / 2, f[1] + f[3] / 2 };
}

pub fn flinching(self: *const Player) bool {
    return self.mode != .roll and @abs(self.knock[0]) + @abs(self.knock[1]) > flinch_knock;
}

pub fn strip(self: *const Player) art.Strip {
    if (self.mode == .morph) {
        const cells = self.drawn_form().cells(self.scariness);
        return cells.morph orelse cells.look.idle.get(.down);
    }
    const look = self.shape().cells(self.scariness).look;
    if (self.grip != null) return look.hurt_flash.get(self.dir);
    if (self.flinching()) {
        const flash = @abs(self.knock[0]) + @abs(self.knock[1]) > flash_knock;
        return (if (flash) look.hurt_flash else look.hurt).get(self.dir);
    }
    return switch (self.mode) {
        .idle => look.idle.get(self.dir),
        .walk => look.move.get(self.dir),
        .run => look.run.get(self.dir),
        .roll => look.roll.get(self.dir),
        .attack => self.attack_body().get(self.shown_dir()),
        .morph => unreachable,
    };
}

/// the facing drawn: the body's own, or the quarter a round move has turned to (from the facing
/// clockwise back to it, as the rake strikes)
pub fn shown_dir(self: *const Player) Dir {
    if (self.mode != .attack or !self.pose().round) return self.dir;
    const s = self.spec();
    if (!s.out(self.mode_ticks)) return self.dir;
    const clockwise = [_]Dir{ .right, .down, .left, .up };
    const from = std.mem.indexOfScalar(Dir, &clockwise, self.dir).?;
    const passed = self.mode_ticks - s.windup;
    return clockwise[(from + (passed * 4 + s.active / 2) / s.active) % 4];
}

fn attack_body(self: *const Player) art.Strips {
    const own = self.shape().cells(self.scariness).bodies.get(self.spec().motion);
    return own orelse self.pose().body;
}

pub fn pose(self: *const Player) *const Pose {
    return poses.getPtrConst(self.spec().motion);
}

pub fn blade_block(self: *const Player) art.sword.Source {
    if (self.spec().motion == .pounce) return art.sword.pounce;
    return art.sword.block(self.blade_class(), self.pose().arc);
}

// FIXME: the art row is the weapon's enum index for six blades and a named row for the rest,
// and own_blade below lists the blades again: an art row field per class (the Weapon FIXME
// in combat.zig) answers both, and the enum order stops mattering
pub fn blade_class(self: *const Player) u8 {
    return switch (self.fighter()) {
        .hedgecutter, .bridgebreaker, .wren, .moon, .fallow, .dreck => @backingInt(self.fighter()),
        .thunder, .fire => @backingInt(Weapon.hedgecutter),
        .claws, .strikes => art.sword.claws,
        .beam_blue, .beam_red, .beam_green, .cannon, .punch => art.sword.claws,
        .reach => art.sword.reach,
        .shears => art.sword.shears,
        .boulderhead => art.sword.boulderhead,
        .wellchain => art.sword.wellchain,
    };
}

/// Shears' second blade, in the off hand (none for every other fighter)
pub fn off_blade(self: *const Player) ?art.sword.Source {
    if (self.fighter() != .shears) return null;
    return art.sword.off_hand(self.pose().arc);
}

/// the fighter draws its own blade art (its level looks and hits), not a borrowed one
pub fn own_blade(self: *const Player) bool {
    return switch (self.fighter()) {
        .hedgecutter, .bridgebreaker, .wren, .moon, .fallow, .dreck => true,
        .shears, .reach, .boulderhead, .wellchain => true,
        else => false,
    };
}

// the move's own crescent, when its class has one drawn
pub fn smeared(self: *const Player) ?art.sword.Source {
    if (self.spec().motion == .pounce) return null;
    return art.sword.smeared(self.blade_class(), self.spec().smear);
}

pub fn swing_out(self: *const Player) bool {
    const s = self.spec();
    if (self.hold and s.charges and self.mode_ticks == s.windup) return false;
    return self.mode == .attack and s.blade() and s.out(self.mode_ticks);
}

pub fn sword_box(self: *const Player) ?[4]f32 {
    if (!self.swing_out()) return null;
    return self.reach_box(self.spec());
}

pub fn reach_box(self: *const Player, s: combat.Spec) [4]f32 {
    const f = self.feet();
    const mid = Vec2{ f[0] + f[2] / 2, f[1] + f[3] / 2 };
    if (s.area > 0) {
        const ahead = direction(0, 0, self.dir);
        const at = Vec2{ mid[0] + ahead[0] * s.reach, mid[1] + ahead[1] * s.reach };
        return .{ at[0] - s.area, at[1] - s.area, s.area * 2, s.area * 2 };
    }
    const half = s.sweep / 2;
    return switch (self.dir) {
        .right => .{ f[0] + f[2], mid[1] - half - blade_rise_side, s.reach, s.sweep },
        .left => .{ f[0] - s.reach, mid[1] - half - blade_rise_side, s.reach, s.sweep },
        .down => .{ mid[0] - half, f[1] + f[3], s.sweep, s.reach },
        .up => .{ mid[0] - half, f[1] - s.reach - blade_rise_up, s.sweep, s.reach },
    };
}

pub fn parrying(self: *const Player) bool {
    return self.mode == .attack and self.move == .parry and self.spec().out(self.mode_ticks);
}

pub fn invulnerable(self: *const Player) bool {
    if (self.grip != null) return true;
    if (self.mode == .morph) return true;
    if (self.mode == .attack) return self.spec().invulnerable;
    return self.mode == .roll and self.mode_ticks >= invulnerable_from_tick and
        self.mode_ticks < invulnerable_to_tick;
}

pub fn swing_phase(self: *const Player) u32 {
    if (self.pose().held) return 0;
    return combat.phase(self.spec(), self.mode_ticks);
}

pub fn frame(self: *const Player) u32 {
    const per: u32 = switch (self.mode) {
        .idle => self.shape().idle_ticks,
        .walk => walk_frame_ticks,
        .run => run_frame_ticks,
        .roll => return self.mode_ticks * self.strip().frames / roll_ticks,
        .attack => {
            const at = self.pose();
            if (!at.strides) return at.frames[combat.phase(self.spec(), self.mode_ticks)];
            if (self.running == 0) return 0;
            return 1 + self.running / run_frame_ticks % (self.strip().frames - 1);
        },
        .morph => {
            if (self.change_beats()) |beats| {
                return beats[art.beat_at(beats, self.mode_ticks -| 1)].frame;
            }
            const n = self.strip().frames;
            const f = self.mode_ticks * n / self.morph_len();
            return if (self.morph_to == .human) n - 1 - f else f;
        },
    };
    return (self.mode_ticks / per) % self.strip().frames;
}

pub fn sprite(self: *const Player) art.Sprite {
    return self.sprite_at(1);
}

pub fn sprite_at(self: *const Player, alpha: f32) art.Sprite {
    const x = self.prev_pos[0] + (self.pos[0] - self.prev_pos[0]) * alpha;
    const y = self.prev_pos[1] + (self.pos[1] - self.prev_pos[1]) * alpha;

    const cell = art.strip_cell(self.strip(), self.frame());
    return art.sprite(x - self.overhang(), y, cell, self.drawn_form().tiles_wide, 2);
}

pub fn overhang(self: *const Player) f32 {
    return @as(f32, @floatFromInt(self.drawn_form().tiles_wide - 1)) * tile_px / 2;
}

pub fn drawn(self: *const Player, at: art.Sprite) art.Sprite {
    const s = self.strip();
    const size: art.Size = @bitCast(at.size);
    const dx = @as(f32, @floatFromInt(@as(i32, s.w) - size.w)) * tile_px / 2;
    const dy = @as(f32, @floatFromInt(@as(i32, s.h) - size.h)) * tile_px;
    return art.sprite(at.x - dx, at.y - dy, at.cell, s.w, s.h);
}

pub fn start_hop(self: *Player, to_y: f32) void {
    self.hop = .{ .ticks = hop_ticks, .from = self.pos[1], .to = to_y };
    self.set_mode(.idle);
}

pub fn hop_lift(self: *const Player) f32 {
    if (self.grip) |z| return z;
    // a thrown body's arc over the hop's even pace, down to the ground on its last tick
    if (self.mode == .attack) if (self.spec().hopped(self.mode_ticks)) |n| {
        const share = @as(f32, @floatFromInt(n + 1)) / combat.hop_ticks;
        return 4 * share * (1 - share) * back_hop_height;
    };
    const hop = self.hop orelse return 0;
    const progress = 1 - @as(f32, @floatFromInt(hop.ticks)) / hop_ticks;
    return @sin(progress * std.math.pi) * hop_height;
}

pub fn place(self: *Player, pos: Vec2) void {
    self.pos = pos;
    self.prev_pos = pos;
}

test {
    _ = @import("Player/test_player.zig");
    _ = @import("Player/test_cyborg_form.zig");
    _ = @import("Player/test_leopard_form.zig");
    _ = Bound;
}
