//! the player: mode, form, weapon, stamina and its per tick movement

const std = @import("std");
const combat = @import("fight/combat.zig");
const overworld = @import("world/overworld.zig");
const Solid = overworld.Solid;

const Player = @This();
const look = @import("player/look.zig");
pub const strip = look.strip;
pub const shown_dir = look.shown_dir;
pub const pose = look.pose;
pub const blade_block = look.blade_block;
pub const blade_class = look.blade_class;
pub const off_blade = look.off_blade;
pub const own_blade = look.own_blade;
pub const smeared = look.smeared;
pub const frame = look.frame;
pub const sprite = look.sprite;
pub const sprite_at = look.sprite_at;
pub const overhang = look.overhang;
pub const drawn = look.drawn;
const Dir = engine.Strip.Dir;
const tile_px = engine.frame.tile_px;

pub const Mode = enum { idle, walk, run, roll, attack, morph };
pub const Move = combat.Move;
pub const Weapon = combat.Weapon;
const cyborg = combat.cyborg;
pub const Form = @import("player/Form.zig");
pub const FormId = Form.FormId;
pub const forms = Form.forms;
const Bound = @import("player/Bound.zig");
const art_player = @import("art/player.zig");
const engine = @import("engine");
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
const roll_frames = art_player.roll.get(.down).frames;
pub const roll_ticks: u32 = roll_frames * roll_frame_ticks;
const roll_frame_ticks = 3;
const invulnerable_from_tick = 3;
const invulnerable_to_tick = 20;
pub const walk_frame_ticks = 8;
pub const run_frame_ticks = 5;
pub const idle_frame_ticks = 40;

const box_x = 3;
pub const box_y = 24;
const box_w = 10;
const box_h = 8;
const wade_factor = 0.55;
const knock_stop = 0.05;
const blade_rise_side = 6;
const blade_rise_up = 8;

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

pub const ledge_hop_ticks = 20;
const hop_height = 10.0;
const back_hop_height = 7.0;

const Hop = struct { ticks: u8, from: f32, to: f32 };

/// the cyborg's arms: the one in hand and the level of each (the skill tree's, set by the game; 0:
//not / owned), the ticks the attack key has charged the cannon or punch, the release waiting
pub const Arms = struct {
    held: cyborg.Arm = .saber,
    levels: cyborg.Levels = cyborg.base,
    charge: u16 = 0,
    release_level: u3 = 0,
};

/// what one class keeps on the body: a stuck blade's ticks in its mob (Dreck, Spec.stick), the
/// lights in a row (Well Chain, Class.momentum), the steered run (Reach)
pub const Niche = struct {
    stuck: u16 = 0,
    momentum: u2 = 0,
    running: u16 = 0,
};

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

pos: @Vector(2, f32),
prev_pos: @Vector(2, f32),
dir: Dir = .down,
mode: Mode = .idle,
mode_ticks: u32 = 0,
roll_vel: @Vector(2, f32) = .{ 0, 0 },
knock: @Vector(2, f32) = .{ 0, 0 },
ledge_hop: ?Hop = null,
// held by a mob (Game/fight/Carry.zig Grip): the height it holds the body at; no input acts
grip: ?f32 = null,
form: FormId = .human,
scariness: u3 = 0,
morph_to: FormId = .human,
trail: [trail_ticks]@Vector(2, f32) = @splat(.{ 0, 0 }),
trail_len: u8 = 0,
weapon: Weapon = .hedgecutter,
arms: Arms = .{},
move: Move = .light1,
buffered: Press = .none,
buffer_age: u8 = 0,
hold: bool = false,
// the hold is the heavy key's (a scroll's heavy), not the attack key's
hold_heavy: bool = false,
landed: bool = false,
charge_from: Move = .light1,
since_roll: u16 = std.math.maxInt(u16),
niche: Niche = .{},
events: Events = .{},

pub fn init(pos: @Vector(2, f32)) Player {
    return .{ .pos = pos, .prev_pos = pos };
}

const knock_fade = 0.8;
const knock_control = 0.6;
const flinch_knock = 0.2;

pub fn update(self: *Player, raw_input: Input, solid: *const Solid) void {
    self.prev_pos = self.pos;

    self.events = .{};
    if (self.grip != null) return;

    if (self.ledge_hop) |*hop| {
        hop.ticks -= 1;
        const progress = 1 - @as(f32, @floatFromInt(hop.ticks)) / ledge_hop_ticks;
        self.pos[1] = hop.from + (hop.to - hop.from) * progress;
        if (hop.ticks == 0) self.ledge_hop = null;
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

// the dash's last trail_ticks positions, newest first, for the afterimages
fn remember_trail(self: *Player) void {
    std.mem.copyBackwards(@Vector(2, f32), self.trail[1..], self.trail[0 .. trail_ticks - 1]);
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
        self.arms.charge = 0;
        return false;
    }
    const cap = self.arms.levels.get(self.in_hand().?);
    if (input.attack_held) {
        self.arms.charge = @min(self.arms.charge + 1, cyborg.charge_top(cap));
        return false;
    }
    if (self.arms.charge == 0) return false;
    self.arms.release_level = cyborg.level_of(self.arms.charge, cap);
    self.arms.charge = 0;
    return true;
}

// the level the hold has reached so far, 0: not charging
pub fn charge_level(self: *const Player) u3 {
    const arm = self.in_hand() orelse return 0;
    return cyborg.level_of(self.arms.charge, self.arms.levels.get(arm));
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

// the move the buffered press starts out of the running one, null while it waits
fn next_move(
    self: *const Player,
    input: Input,
    s: combat.Spec,
    branch: ?branches.Branch,
    let_go: ?Move,
    cancel: u16,
) ?Move {
    const chained = self.mode_ticks >= s.chain_from;
    switch (self.buffered) {
        .none => return null,
        .spell => return if (chained) s.spell else null,
        .roll, .parry => return if (self.mode_ticks >= cancel) self.pick(input) else null,
        .light, .heavy => {},
    }
    if (branch) |b| return b.to;
    const light = self.buffered == .light;
    if (let_go != null and light) return let_go;
    if (!chained) return null;
    if (!light) return if (self.stuck_in(s)) .rip else s.chain_heavy;
    if (s.niche.held != null and self.hold) return s.niche.held;
    return s.chain;
}

fn attack_tick(self: *Player, input: Input, solid: *const Solid) bool {
    if (self.move == .charge) return self.charging(input);
    if (self.move == .level) return self.leveling(input);
    const move_spec = self.spec();
    if (move_spec.charges and self.hold and self.mode_ticks == move_spec.windup) {
        self.charge_from = self.move;
        self.move = if (self.hold_heavy) .charge else move_spec.niche.stance;
        return true;
    }

    if (move_spec.out(self.mode_ticks)) {
        const ahead = self.dir.ahead();
        const px = move_spec.step + move_spec.lance_step(self.mode_ticks);
        self.move_by(.{ ahead[0] * px, ahead[1] * px }, solid);
    }
    const walking = move_spec.niche.walk > 0 and (input.x != 0 or input.y != 0);
    if (move_spec.niche.steers) self.niche.running = if (walking) self.niche.running +| 1 else 0;
    if (walking) {
        const way = direction(input.x, input.y, self.dir);
        self.move_by(.{ way[0] * move_spec.niche.walk, way[1] * move_spec.niche.walk }, solid);
        if (move_spec.niche.steers) self.dir = facing(self.dir, input.x, input.y);
    }
    const let_go = if (self.hold) null else move_spec.niche.let_go;
    if (let_go != null and input.tired) {
        self.set_mode(.idle);
        return false;
    }
    if (let_go != null and self.buffered == .none) self.buffered = .light;
    const ticks = self.mode_ticks;
    if (move_spec.niche.held != null and self.buffered == .none and self.hold and
        ticks == move_spec.chain_from) self.buffered = .light;
    const cancel = move_spec.cancel_at(self.landed);
    const branch = self.branch_row(input);
    const next = self.next_move(input, move_spec, branch, let_go, cancel);

    if (next != null or (self.buffered == .roll and ticks >= cancel)) {
        if (self.begin(input, next, solid)) {
            if (branch) |b| if (b.turn and next == b.to) {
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
    if (self.mode_ticks < move_spec.total()) return true;
    self.set_mode(.idle);
    return false;
}

/// a landed sticking blade (Dreck's twist) waits at its end in the mob for the rip's press
pub fn stuck_in(self: *const Player, s: combat.Spec) bool {
    return s.niche.stick > 0 and self.landed and self.mode_ticks == s.windup + s.active and
        self.niche.stuck < s.niche.stick;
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
    const ahead = self.dir.ahead();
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
    self.niche.running = 0;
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
            self.arms.held = cyborg.next(at, self.arms.levels).?;
            self.arms.charge = 0;
            self.arms.release_level = 0;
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
    self.niche.running = if (next == .run) self.niche.running +| 1 else 0;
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
            (if (self.arms.release_level > 0) cyborg.release(self.arms.release_level) else null)
        else if (self.casts())
            .light1
        else if (input.riposte_ok)
            .riposte
        else if (self.since_roll <= combat.roll_attack_grace)
            .roll_attack
        else if (self.mode == .run and self.niche.running >= combat.sprint_min)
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
        (forced_move == running.niche.held or forced_move == running.niche.let_go);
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
    const step_up = @min(combat.momentum_steps, self.niche.momentum +| 1);
    self.niche.momentum = if (quickens and in_row) step_up else 0;
    self.set_mode(.attack);
    self.mode_ticks = 0;
    self.move = move;
    const heavy_charge = press == .heavy and input.heavy_held and
        (self.casts() or self.spec().charges);
    const light_charge = !self.casts() or combat.charges(self.fighter());
    self.hold = (light and input.attack_held and light_charge) or heavy_charge;
    self.hold_heavy = heavy_charge;
    self.landed = false;
    self.niche.stuck = 0;
    self.events.started = move;
    self.events.spend = cost;
    return true;
}

pub fn spec(self: *const Player) combat.Spec {
    const s = combat.spec(self.fighter(), self.move);
    if (self.niche.momentum == 0 or !combat.is_light(self.move)) return s;
    return combat.hastened(s, self.niche.momentum);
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
    if (s.arms) return cyborg.weapon(self.in_hand() orelse .saber, self.arms.levels);
    return s.weapon orelse self.weapon;
}

// the cyborg's arm in hand (null: none owned, or another form)
pub fn in_hand(self: *const Player) ?cyborg.Arm {
    if (!self.shape().arms) return null;
    return cyborg.owned(self.arms.held, self.arms.levels);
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

pub fn drawn_form(self: *const Player) *const Form {
    if (self.mode != .morph) return self.shape();
    return forms.getPtrConst(if (self.morph_to == .human) self.form else self.morph_to);
}

pub fn morph_len(self: *const Player) u32 {
    if (self.change_beats()) |beats| return engine.Strip.ticks_of(beats);
    return if (self.morph_to == .human) morph_out_ticks else morph_in_ticks;
}

pub fn change_beats(self: *const Player) ?[]const engine.Strip.Beat {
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

fn direction(x: i2, y: i2, dir: Dir) @Vector(2, f32) {
    if (x == 0 and y == 0) return dir.ahead();
    const fx: f32 = @floatFromInt(x);
    const fy: f32 = @floatFromInt(y);
    const diagonal_scale: f32 = if (x != 0 and y != 0) std.math.sqrt1_2 else 1.0;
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

pub fn move_by(self: *Player, vel: @Vector(2, f32), solid: *const Solid) void {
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

pub fn feet_middle(self: *const Player) @Vector(2, f32) {
    const f = self.feet();
    return .{ f[0] + f[2] / 2, f[1] + f[3] / 2 };
}

/// the casting hands: hands_out px ahead of the feet along the facing, hands_up px over them
pub const hands_out = 6;
pub const hands_up = 10;

pub fn hands(self: *const Player) @Vector(2, f32) {
    const d = self.dir.ahead();
    const f = self.feet_middle();
    return .{ f[0] + d[0] * hands_out, f[1] - hands_up + d[1] * hands_out };
}

/// the ground under the casting hands
pub fn hands_ground(self: *const Player) @Vector(2, f32) {
    const d = self.dir.ahead();
    const f = self.feet_middle();
    return .{ f[0] + d[0] * hands_out, f[1] + d[1] * hands_out };
}

pub fn flinching(self: *const Player) bool {
    return self.mode != .roll and @abs(self.knock[0]) + @abs(self.knock[1]) > flinch_knock;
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
    const mid = @Vector(2, f32){ f[0] + f[2] / 2, f[1] + f[3] / 2 };
    if (s.niche.area > 0) {
        const ahead = self.dir.ahead();
        const at = @Vector(2, f32){ mid[0] + ahead[0] * s.reach, mid[1] + ahead[1] * s.reach };
        return .{ at[0] - s.niche.area, at[1] - s.niche.area, s.niche.area * 2, s.niche.area * 2 };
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

pub fn start_hop(self: *Player, to_y: f32) void {
    self.ledge_hop = .{ .ticks = ledge_hop_ticks, .from = self.pos[1], .to = to_y };
    self.set_mode(.idle);
}

pub fn hop_lift(self: *const Player) f32 {
    if (self.grip) |z| return z;
    // a thrown body's arc over the hop's even pace, down to the ground on its last tick
    if (self.mode == .attack) if (self.spec().hopped(self.mode_ticks)) |n| {
        const share = @as(f32, @floatFromInt(n + 1)) / combat.back_hop_ticks;
        return 4 * share * (1 - share) * back_hop_height;
    };
    const hop = self.ledge_hop orelse return 0;
    const progress = 1 - @as(f32, @floatFromInt(hop.ticks)) / ledge_hop_ticks;
    return @sin(progress * std.math.pi) * hop_height;
}

pub fn place(self: *Player, pos: @Vector(2, f32)) void {
    self.pos = pos;
    self.prev_pos = pos;
}

test {
    _ = @import("player/test_player.zig");
    _ = @import("player/test_cyborg_form.zig");
    _ = @import("player/test_leopard_form.zig");
    _ = Bound;
}
