//! the player: mode, form, weapon, stamina and its per tick movement

const std = @import("std");
const fight_combat = @import("fight/combat.zig");
const fight_class = @import("fight/class.zig");

const Player = @This();
const player_look = @import("player/look.zig");

pub const Mode = enum { idle, walk, run, roll, attack, morph };
const PlayerForm = @import("player/Form.zig");
const fight_form = @import("fight/form.zig");
const player_bound = @import("player/bound.zig");
const art_player = @import("art/player.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const fight_form_cyborg = @import("fight/form/cyborg.zig");
const world_grid = @import("world/grid.zig");
const fight_branch = @import("fight/branch.zig");
const player_pace = @import("player/pace.zig");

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
// a charge building walks at this share of the form's run, facing kept; a step lifts the body
pub const charge_walk_share = 0.3;
const charge_step_lift = 1;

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
    press: fight_combat.Press = .none,
    attack_held: bool = false,
    // charges a heavy that charges, or any scroll's heavy
    heavy_held: bool = false,
    wade: bool = false,
    tired: bool = false,
    riposte_ok: bool = false,
    // the blade of the running move landed a hit this tick
    landed: bool = false,
    mana: f32 = 0,
    // the fire circle burns round the player: its heavy puts it out for free
    circle_lit: bool = false,
    // the right hand's cycle key
    cycle_right: bool = false,
    cycle: fight_combat.Cycle = .{},
    morph: bool = false,
    // the form the ring in the active left quickslot allows, none: the morph key only
    // changes back
    ring: ?fight_form.Id = null,
    // px a tick the wind adds along x to a dash (the vampire's mist step rides it)
    carry: f32 = 0,
};

const ledge_hop_ticks = 20;
const hop_height = 10.0;
const back_hop_height = 7.0;

const Hop = struct { ticks: u8, from: f32, to: f32 };

/// levels: the skill tree's, set by the game, 0: not owned; charge: ticks the attack key charged
pub const Arms = struct {
    held: fight_form_cyborg.Arm = .saber,
    levels: fight_form_cyborg.Levels = fight_form_cyborg.base,
    charge: u16 = 0,
    release_level: u3 = 0,
};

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
};

pub const Events = struct {
    started: ?fight_combat.Move = null,
    spend: f32 = 0,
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

pos: @Vector(2, f32),
prev_pos: @Vector(2, f32),
dir: EngineSheetStrip.Dir = .down,
mode: Mode = .idle,
mode_ticks: u32 = 0,
roll_vel: @Vector(2, f32) = .{ 0, 0 },
// px the body went last tick; a sprint or roll attack enters its wind up at that speed
last_px: f32 = 0,
entry_px: f32 = 0,
knock: @Vector(2, f32) = .{ 0, 0 },
ledge_hop: ?Hop = null,
// held by a mob (player/Grip.zig): the height it holds the body at; no input acts
grip: ?f32 = null,
form: fight_form.Id = .human,
scariness: u3 = 0,
morph_to: fight_form.Id = .human,
trail: [trail_ticks]@Vector(2, f32) = @splat(.{ 0, 0 }),
trail_len: u8 = 0,
weapon: fight_combat.Weapon = .hedgecutter,
arms: Arms = .{},
move: fight_combat.Move = .light1,
buffered: fight_combat.Press = .none,
buffer_age: u8 = 0,
// pressed once the running move's blade was out: it waits for the move's chain, never ages
buffer_waits: bool = false,
hold: bool = false,
hold_heavy: bool = false,
landed: bool = false,
charge_from: fight_combat.Move = .light1,
since_roll: u16 = std.math.maxInt(u16),
// ticks since the body last ran free: a roll this soon is a sprint roll
since_run: u16 = std.math.maxInt(u16),
// the roll under way, as it was picked when it began
rolling: fight_combat.Roll = .{
    .ticks = roll_ticks,
    .speed = player_pace.roll_speed,
    .stamina = 0,
},
niche: Niche = .{},
events: Events = .{},

pub fn init(pos: @Vector(2, f32)) Player {
    return .{ .pos = pos, .prev_pos = pos };
}

const knock_fade = 0.8;
const knock_control = 0.6;
const flinch_knock = 0.2;

pub fn update(self: *Player, raw_input: Input, solid: *const world_grid.Tiles.Solid) void {
    const went = self.pos - self.prev_pos;
    self.last_px = std.math.hypot(went[0], went[1]);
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
    self.since_run +|= 1;

    switch (self.mode) {
        .roll => {
            player_bound.step(self, input.x, input.y);
            self.move_by(.{ self.roll_vel[0] + input.carry, self.roll_vel[1] }, solid);
            self.remember_trail();
            self.mode_ticks += 1;
            if (self.mode_ticks < self.rolling.ticks) return;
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
        .idle, .walk, .run => {},
    }
    self.free(input, solid);
}

// newest first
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
        const newer = self.trail[(n + 1) * trail_gap];
        const older = self.trail[(n + 1) * trail_gap + 1];
        out[n] = .{
            older[0] + (newer[0] - older[0]) * alpha,
            older[1] + (newer[1] - older[1]) * alpha,
        };
    }
    return out[0..n];
}

// heavy outside a run casts the class's spell when it has one (the wolf howls, pounces in a run);
// a class that goes off on release takes no attack press (the hold charges it)
fn own_press(self: *const Player, press: fight_combat.Press) fight_combat.Press {
    if (self.releases() and (press == .light or press == .heavy)) return .none;
    const spell = fight_class.by_weapon.getPtrConst(self.fighter()).spell != null;
    return if (press == .heavy and spell and self.mode != .run) .spell else press;
}

// only the cyborg's arms go off on release: every other form answers without a lookup
pub fn releases(self: *const Player) bool {
    if (!self.shape().arms) return false;
    return fight_class.by_weapon.getPtrConst(self.fighter()).released;
}

// the hold charges in any mode but a change; letting go makes the press of the level reached
fn charge_step(self: *Player, input: Input) bool {
    if (!self.releases() or self.mode == .morph) {
        self.arms.charge = 0;
        return false;
    }
    const cap = self.arms.levels.get(self.in_hand().?);
    if (input.attack_held) {
        self.arms.charge = @min(self.arms.charge + 1, fight_form_cyborg.charge_top(cap));
        return false;
    }
    if (self.arms.charge == 0) return false;
    self.arms.release_level = fight_form_cyborg.level_of(self.arms.charge, cap);
    self.arms.charge = 0;
    return true;
}

// 0: not charging
pub fn charge_level(self: *const Player) u3 {
    const arm = self.in_hand() orelse return 0;
    return fight_form_cyborg.level_of(self.arms.charge, self.arms.levels.get(arm));
}

fn remember(self: *Player, press: fight_combat.Press) void {
    if (press != .none) {
        self.buffered = press;
        self.buffer_age = 0;
        self.buffer_waits = self.mode == .attack and self.mode_ticks >= self.spec().windup;
        return;
    }
    // a let go hold waits out the dash or move it was let go in: the charge is spent
    if (self.buffered == .light and self.releases()) return;
    if (self.buffer_waits and self.mode == .attack) return;
    self.buffer_age +|= 1;
    if (self.buffer_age > fight_combat.buffer_ticks) self.buffered = .none;
}

// null while the buffered press waits
fn next_move(
    self: *const Player,
    input: Input,
    move_spec: fight_combat.Spec,
    branch: ?fight_branch.Branch,
    let_go: ?fight_combat.Move,
    cancel: u16,
) ?fight_combat.Move {
    const chained = self.mode_ticks >= move_spec.chain_from;
    switch (self.buffered) {
        .none => return null,
        .spell => return if (chained) move_spec.spell else null,
        .roll, .parry => return if (self.mode_ticks >= cancel) self.pick(input) else null,
        .light, .heavy => {},
    }
    if (branch) |b| return b.to;
    const light = self.buffered == .light;
    if (let_go != null and light) return let_go;
    if (!chained) return null;
    if (!light) return if (self.stuck_in(move_spec)) .rip else move_spec.chain_heavy;
    if (move_spec.niche.held != null and self.hold) return move_spec.niche.held;
    return move_spec.chain;
}

fn attack_tick(self: *Player, input: Input, solid: *const world_grid.Tiles.Solid) bool {
    if (self.move == .charge) return self.charging(input, solid);
    if (self.move == .reach_level) return self.leveling(input);
    const move_spec = self.spec();

    if (carries(self.move) and self.mode_ticks < move_spec.windup) {
        const done: f32 = @floatFromInt(self.mode_ticks + 1);
        self.carry_on(move_spec, done / @as(f32, @floatFromInt(move_spec.windup)), solid);
    }
    if (move_spec.out(self.mode_ticks)) {
        const ahead = self.dir.ahead();
        const step_px = move_spec.step + move_spec.lance_step(self.mode_ticks);
        self.move_by(.{ ahead[0] * step_px, ahead[1] * step_px }, solid);
    }

    // a steered run goes on along the facing with no stick held (Reach's levelled run)
    const steered = input.x != 0 or input.y != 0;
    const walking = move_spec.niche.walk > 0 and (steered or move_spec.niche.steers);
    if (move_spec.niche.steers) {
        self.niche.run_ticks = if (walking) self.niche.run_ticks +| 1 else 0;
    }
    if (walking) {
        const way = direction(input.x, input.y, self.dir);
        self.move_by(.{ way[0] * move_spec.niche.walk, way[1] * move_spec.niche.walk }, solid);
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

    const cancel = move_spec.cancel_at(self.landed);
    const branch = if (fed) null else self.branch_row(input);
    const next = self.next_move(input, move_spec, branch, let_go, cancel);
    const rolls_out = self.buffered == .roll and ticks >= cancel;
    if (next != null or rolls_out) {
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

/// a landed sticking blade (Dreck's twist) waits at its end in the mob for the rip's press
pub fn stuck_in(self: *const Player, move_spec: fight_combat.Spec) bool {
    const at_end = self.mode_ticks == move_spec.windup + move_spec.active;
    const twists_left = self.niche.stuck < move_spec.niche.stick;
    return move_spec.niche.stick > 0 and self.landed and at_end and twists_left;
}

fn branch_row(self: *const Player, input: Input) ?fight_branch.Branch {
    return fight_branch.pick(
        self.fighter(),
        self.move,
        self.buffered,
        self.stick(input),
        self.mode_ticks,
        self.landed,
    );
}

// the stick against the facing, by the part of the stick along the facing
pub fn stick(self: *const Player, input: Input) fight_branch.Stick {
    if (input.x == 0 and input.y == 0) return .none;
    const ahead = self.dir.ahead();
    const along = ahead[0] * @as(f32, @floatFromInt(input.x)) +
        ahead[1] * @as(f32, @floatFromInt(input.y));
    if (along > 0) return .forward;
    if (along < 0) return .back;
    return .side;
}

fn held_key(self: *const Player, input: Input) bool {
    return if (self.hold_heavy) input.heavy_held else input.attack_held;
}

// Reach comes level over `charge_min` ticks of the hold, then the run starts; let go before,
// or with no stamina left, the light it was pressed for goes off
fn leveling(self: *Player, input: Input) bool {
    self.niche.run_ticks = 0;
    self.mode_ticks += 1;
    const held = held_key(self, input) and !input.tired;
    if (held and self.mode_ticks < fight_combat.charge_min) return true;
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
    const walking = (input.x != 0 or input.y != 0) and !self.rooted();
    self.niche.run_ticks = if (walking) self.niche.run_ticks +| 1 else 0;
    if (walking) {
        const way = direction(input.x, input.y, self.dir);
        const pace = self.shape().run * charge_walk_share;
        const speed = if (input.wade) pace * wade_factor else pace;
        self.move_by(.{ way[0] * speed, way[1] * speed }, solid);
    }
    const charge = fight_class.by_weapon.getPtrConst(self.fighter()).charge;
    if (held_key(self, input) and self.mode_ticks < charge.max) return true;

    self.niche.run_ticks = 0;
    const held = self.mode_ticks;
    const broke = input.mana < self.charged_price(input);
    if (broke and held >= charge.full) self.events.no_mana = true;
    // a blade's hold short of full is its heavy; a scroll's stays the spell it was pressed for
    const short: fight_combat.Move = if (self.casts()) self.charge_from else .heavy;
    const into: fight_combat.Move = into: {
        if (held < charge.min or input.tired or broke) break :into self.charge_from;
        if (held < charge.full) break :into short;
        break :into .charged;
    };
    self.move = into;
    self.mode_ticks = self.spec().windup;

    if (into != self.charge_from) {
        self.events.started = into;
        const paid = fight_class.spec(self.fighter(), self.charge_from).stamina;
        self.events.spend = @max(0, fight_class.spec(self.fighter(), into).stamina - paid);
    }
    return true;
}

// the heavy classes (their own heavy roll) stand rooted while a charge builds
fn rooted(self: *const Player) bool {
    return fight_class.by_weapon.getPtrConst(self.fighter()).roll != null;
}

fn free(self: *Player, input: Input, solid: *const world_grid.Tiles.Solid) void {
    const moving = input.x != 0 or input.y != 0;
    if (moving) self.dir = facing(self.dir, input.x, input.y);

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
            self.arms.held = fight_form_cyborg.next(at, self.arms.levels).?;
            self.arms.charge = 0;
            self.arms.release_level = 0;
            self.buffered = .none;
            self.events.swapped = true;
        }
    } else if (input.cycle_right and swaps_weapon) {
        self.weapon = input.cycle.next(self.weapon);
        self.events.swapped = true;
    }

    if (self.buffered != .none and self.begin(input, self.pick(input), solid)) return;

    const dir = direction(input.x, input.y, self.dir);
    const next: Mode = next: {
        if (!moving) break :next .idle;
        if (input.run) break :next .run;
        break :next .walk;
    };
    self.niche.run_ticks = if (next == .run) self.niche.run_ticks +| 1 else 0;
    if (next == .run) self.since_run = 0;
    self.set_mode(next);
    self.mode_ticks += 1;

    if (moving) {
        const base = if (next == .run) self.shape().run else self.shape().walk;
        const speed = if (input.wade) base * wade_factor else base;
        self.move_by(.{ dir[0] * speed, dir[1] * speed }, solid);
    }
}

fn pick(self: *const Player, input: Input) ?fight_combat.Move {
    return switch (self.buffered) {
        .light => light: {
            if (self.releases()) {
                if (self.arms.release_level == 0) break :light null;
                break :light fight_form_cyborg.release(self.arms.release_level);
            }
            if (self.casts()) break :light .light1;
            if (input.riposte_ok) break :light .riposte;
            if (self.since_roll <= fight_combat.roll_attack_grace) break :light .roll_attack;
            const sprinting = self.mode == .run and self.niche.run_ticks >= fight_combat.sprint_min;
            if (sprinting) break :light .sprint_attack;
            break :light .light1;
        },
        .heavy => .heavy,
        .parry => .parry,
        .spell => fight_class.by_weapon.getPtrConst(self.fighter()).spell,
        .roll, .none => null,
    };
}

fn begin(
    self: *Player,
    input: Input,
    forced_move: ?fight_combat.Move,
    solid: *const world_grid.Tiles.Solid,
) bool {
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
    const chosen_move = if (riposte) fight_combat.Move.riposte else forced_move;
    const chosen_spec = if (chosen_move) |move| fight_class.spec(self.fighter(), move) else null;
    const roll_costs = 1;
    const cost = if (chosen_spec) |chosen| chosen.stamina else roll_costs;
    const mana = if (chosen_spec) |chosen| fight_combat.mana_price(chosen, input.circle_lit) else 0;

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
        self.events.rolled = true;
        const dir = direction(input.x, input.y, self.dir);
        const speed = self.rolling.speed;
        self.roll_vel = .{ dir[0] * speed, dir[1] * speed };
        self.move_by(.{ self.roll_vel[0] + input.carry, self.roll_vel[1] }, solid);
        self.mode_ticks = 1;
        return true;
    };

    const in_row = self.mode == .attack and fight_combat.is_light(self.move);
    const class = fight_class.by_weapon.getPtrConst(self.fighter());
    const quickens = class.momentum and fight_combat.is_light(move);
    const step_up = @min(fight_combat.momentum_steps, self.niche.momentum +| 1);
    self.niche.momentum = if (quickens and in_row) step_up else 0;

    self.set_mode(.attack);
    self.since_run = std.math.maxInt(u16);
    self.mode_ticks = 0;
    self.move = move;

    const heavy_charge = press == .heavy and input.heavy_held and
        (self.casts() or self.spec().charges);
    const light_charge = !self.casts() or fight_class.light_charges(self.fighter());
    self.hold = (light and input.attack_held and light_charge) or heavy_charge;
    self.hold_heavy = heavy_charge;
    self.landed = false;
    self.niche.stuck = 0;
    self.niche.after_hop = self.niche.hops_back;
    self.niche.hops_back = false;
    self.events.started = move;
    self.events.spend = cost;

    if (carries(move)) {
        self.entry_px = @min(self.last_px, self.rolling.speed);
        // a roll's last tick has gone its dash already
        if (@reduce(.And, self.pos == self.prev_pos)) self.carry_on(self.spec(), 0, solid);
    }
    return true;
}

fn charged_price(self: *const Player, input: Input) f32 {
    return fight_combat.mana_price(fight_class.spec(self.fighter(), .charged), input.circle_lit);
}

fn carries(move: fight_combat.Move) bool {
    return move == .sprint_attack or move == .roll_attack;
}

// `share` of the way from the entry speed to the move's own step, along the facing
fn carry_on(
    self: *Player,
    move_spec: fight_combat.Spec,
    share: f32,
    solid: *const world_grid.Tiles.Solid,
) void {
    const step_px = std.math.lerp(self.entry_px, move_spec.step, share);
    const ahead = self.dir.ahead();
    self.move_by(.{ ahead[0] * step_px, ahead[1] * step_px }, solid);
}

// FIXME perf: not inlined (108 call sites: weapon.step 25, view.scene.sprites 19, step_weapons 9,
//   step_player 7, mob_turn 6, strike 5); each runs fighter(), the class lookup, a 92 B return and
//   whirled/volleyed/hastened (a runtime u16 div and a divss), though the answer changes only at
//   begin, charging, leveling, set_mode and niche writes; same scope repeats: Glowy.zig lets_go,
//   weapon.zig strike (rebuilds what sword_box built), Wellchain.zig head and line_tip, Kittygun
//   last_round, Reach (6 a rake tick, FIXME there)
//   fix: a resolved `current: Spec` on Player set at those 5 writers (a test asserts it equals the
//   computed spec after every tick of the attack goldens); until then callers take it once per
//   scope and pass it
//   gain: ~0.3-0.5 us an attack tick release after the class.zig fix; more in debug
pub fn spec(self: *const Player) fight_combat.Spec {
    var move_spec = fight_class.spec(self.fighter(), self.move);
    if (!self.niche.hops_back) move_spec.niche.back_hop = 0;
    const sprung = self.niche.after_hop and move_spec.niche.spring > 0;
    if (sprung) move_spec.step = move_spec.niche.spring;
    if (move_spec.niche.whirls > 0) move_spec = fight_combat.whirled(
        move_spec,
        self.niche.whirl_levels,
    );
    if (move_spec.niche.rounds > 0) move_spec = fight_combat.volleyed(
        move_spec,
        self.niche.volley_levels,
    );
    if (self.niche.momentum == 0 or !fight_combat.is_light(self.move)) return move_spec;
    return fight_combat.hastened(move_spec, self.niche.momentum);
}

/// the hop back's stride this tick, at a leap's even pace through the air under the lift's arc
/// (hop_lift); the tick into the hop, null while the move stands
pub fn hop_back(
    self: *Player,
    move_spec: fight_combat.Spec,
    solid: *const world_grid.Tiles.Solid,
) ?u32 {
    const hop = move_spec.hopped(self.mode_ticks) orelse return null;
    const stride = move_spec.niche.back_hop / fight_combat.back_hop_ticks;
    const ahead = self.dir.ahead();
    self.move_by(.{ -ahead[0] * stride, -ahead[1] * stride }, solid);
    return hop;
}

/// the game turns the running move into `move` from its start, no press and no cost (Well
/// Chain's landed cast: the reel or the leap); a press waiting in the buffer carries on
pub fn follow(self: *Player, move: fight_combat.Move) void {
    self.move = move;
    self.mode_ticks = 0;
    self.landed = false;
    self.hold = false;
}

// FIXME perf: 96 instructions, never inlined, 58 call sites; equal calls in one scope are not
//   merged (Game.zig blade_look then look.zig draws_own_blade; Game.zig step_player 4 in one block;
//   system/player/sound.zig 3; strip 3); and ~14 class hooks call it before their cheap test every
//   idle tick (Glowy, Shears x2, Kittygun x2, Ebur x2, Boulderhead, fallow, Fire, moon, Reach,
//   Thunder, Wellchain)
//   fix: a `held: Weapon` in system/weapon.zig Context computed once in weapon.step (fallow and
//   Kittygun need it anyway), hooks test mode, move or `blade_box orelse return` first; elsewhere
//   `const weapon = player.fighter();` once per scope
//   gain: ~11 calls fewer an idle tick, 0.05-0.2 us release, several times that in debug
pub fn fighter(self: *const Player) fight_combat.Weapon {
    const own_form = self.shape();
    if (own_form.arms) return fight_form_cyborg.weapon(
        self.in_hand() orelse .saber,
        self.arms.levels,
    );
    return own_form.weapon orelse self.weapon;
}

// the form's own roll or a heavy class's; the human's goes further out of a run
fn next_roll(self: *const Player) fight_combat.Roll {
    const own_form = self.shape();
    const own: fight_combat.Roll = .{
        .ticks = roll_ticks,
        .speed = own_form.dash,
        .stamina = own_form.dash_cost,
    };
    // an unarmed form keeps the human's blade in its fighter, not in its hands
    const class = fight_class.by_weapon.getPtrConst(self.fighter());
    const held = if (own_form.armed) class.roll else null;
    const roll = held orelse own;
    const sprint = self.form == .human and self.since_run <= fight_combat.sprint_roll_grace;
    return if (sprint) fight_combat.sprinted(roll) else roll;
}

// null: none owned, or another form
pub fn in_hand(self: *const Player) ?fight_form_cyborg.Arm {
    if (!self.shape().arms) return null;
    return fight_form_cyborg.owned(self.arms.held, self.arms.levels);
}

pub fn armed(self: *const Player) bool {
    if (self.shape().arms) return self.in_hand() != null;
    return self.shape().armed;
}

pub fn casts(self: *const Player) bool {
    return fight_class.is_scroll(self.fighter());
}

pub fn shape(self: *const Player) *const PlayerForm {
    return PlayerForm.forms.getPtrConst(self.form);
}

pub fn drawn_form(self: *const Player) *const PlayerForm {
    if (self.mode != .morph) return self.shape();
    return PlayerForm.forms.getPtrConst(if (self.morph_to == .human) self.form else self.morph_to);
}

pub fn morph_len(self: *const Player) u32 {
    if (self.change_beats()) |beats| return EngineSheetStrip.ticks_of(beats);
    return if (self.morph_to == .human) morph_out_ticks else morph_in_ticks;
}

pub fn change_beats(self: *const Player) ?[]const EngineSheetStrip.Beat {
    const cells = self.drawn_form().cells(self.scariness);
    return if (self.morph_to == .human) cells.change_out else cells.change_in;
}

/// the spell the move lets go this tick; a charging cast still held at its wind up's end waits:
/// the charge takes it over (Back To Ashes' fireballs into the bomb)
pub fn cast_now(self: *const Player) fight_combat.Cast {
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
    self.mode = next;
    self.trail_len = 0;
    if (!same_strip) self.mode_ticks = 0;
}

fn direction(x: i2, y: i2, dir: EngineSheetStrip.Dir) @Vector(2, f32) {
    if (x == 0 and y == 0) return dir.ahead();
    const fx: f32 = @floatFromInt(x);
    const fy: f32 = @floatFromInt(y);
    const diagonal_scale: f32 = if (x != 0 and y != 0) std.math.sqrt1_2 else 1.0;
    return .{ fx * diagonal_scale, fy * diagonal_scale };
}

fn facing(current: EngineSheetStrip.Dir, x: i2, y: i2) EngineSheetStrip.Dir {
    const horizontal: ?EngineSheetStrip.Dir = switch (x) {
        1 => .right,
        0 => null,
        -2, -1 => .left,
    };
    const vertical: ?EngineSheetStrip.Dir = switch (y) {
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

pub fn move_by(self: *Player, vel: @Vector(2, f32), solid: *const world_grid.Tiles.Solid) void {
    inline for (0..2) |axis| {
        if (vel[axis] != 0) {
            self.pos[axis] += vel[axis];
            self.resolve(axis, vel[axis], solid);
        }
    }
}

fn resolve(
    self: *Player,
    comptime axis: usize,
    vel: f32,
    solid: *const world_grid.Tiles.Solid,
) void {
    const hit = world_grid.Tiles.first_solid_in(solid, self.feet()) orelse return;
    const hit_tile: f32 = @floatFromInt(hit[axis]);
    const box_offset: f32 = if (axis == 0) box_x else box_y;
    const box_len: f32 = if (axis == 0) box_w else box_h;
    self.pos[axis] = if (vel > 0)
        hit_tile * engine_shader_layout.tile_px - box_len - box_offset
    else
        (hit_tile + 1) * engine_shader_layout.tile_px - box_offset;
}

pub fn feet(self: *const Player) [4]f32 {
    return .{ self.pos[0] + box_x, self.pos[1] + box_y, box_w, box_h };
}

pub fn feet_middle(self: *const Player) @Vector(2, f32) {
    const feet_box = self.feet();
    return .{ feet_box[0] + feet_box[2] / 2, feet_box[1] + feet_box[3] / 2 };
}

/// the casting hands: hands_out px ahead of the feet along the facing, hands_up px over them
const hands_out = 6;
pub const hands_up = 10;

pub fn hands(self: *const Player) @Vector(2, f32) {
    const ahead = self.dir.ahead();
    const middle = self.feet_middle();
    return .{ middle[0] + ahead[0] * hands_out, middle[1] - hands_up + ahead[1] * hands_out };
}

pub fn hands_ground(self: *const Player) @Vector(2, f32) {
    const ahead = self.dir.ahead();
    const middle = self.feet_middle();
    return .{ middle[0] + ahead[0] * hands_out, middle[1] + ahead[1] * hands_out };
}

pub fn flinching(self: *const Player) bool {
    return self.mode != .roll and @abs(self.knock[0]) + @abs(self.knock[1]) > flinch_knock;
}

// FIXME perf: every idle tick runs ~3 Player.spec() whose answer nobody reads: sword_box calls
//   swing_out, which calls spec() before it tests mode == .attack (asm: Player.sword_box+0x18 calls
//   spec, the mode compare after), reach_box(self.spec()) adds one on a blade tick; Game.zig
//   computes `riposte_ok = riposte_target(...) != null` every tick (fighter, reach_box, a 16 mob
//   loop) though Player.pick and begin read it only when press or buffered is light; Game.zig
//   `pounce = spec().motion == .pounce` runs every tick even idle
//   fix: sword_box `if (self.mode != .attack) return null; const s = self.spec(); if (!s.blade() or
//   !s.out(self.mode_ticks)) return null; return self.reach_box(s);`, the same order here;
//   `riposte_ok = (press == .light or buffered == .light) and riposte_target(..) != null`; pounce
//   `(blade != null or self.blade_was_out) and spec().motion == .pounce`
//   gain: ~0.15-0.3 us a tick release today (each spec a 3128 B copy), 2-3 us debug; exact, golden
//   safe
fn swing_out(self: *const Player) bool {
    const move_spec = self.spec();
    return self.mode == .attack and move_spec.blade() and move_spec.out(self.mode_ticks);
}

pub fn sword_box(self: *const Player) ?[4]f32 {
    if (!self.swing_out()) return null;
    return self.reach_box(self.spec());
}

pub fn reach_box(self: *const Player, move_spec: fight_combat.Spec) [4]f32 {
    const feet_box = self.feet();
    const mid = @Vector(2, f32){ feet_box[0] + feet_box[2] / 2, feet_box[1] + feet_box[3] / 2 };
    const reach = move_spec.reach;
    const sweep = move_spec.sweep;
    const area = move_spec.niche.area;
    if (area > 0) {
        const ahead = self.dir.ahead();
        const center = @Vector(2, f32){ mid[0] + ahead[0] * reach, mid[1] + ahead[1] * reach };
        return .{ center[0] - area, center[1] - area, area * 2, area * 2 };
    }

    const half = sweep / 2;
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
    if (self.mode == .attack) return self.spec().invulnerable;
    const in_window = self.mode_ticks >= invulnerable_from_tick and
        self.mode_ticks < invulnerable_to_tick;
    return self.mode == .roll and in_window;
}

/// ticks since a blade's held charge came full (let go now, it swings charged); null while it
/// fills and for a cast's, a form's or an arm's hold
pub fn charge_full_for(self: *const Player) ?u32 {
    const about = fight_class.by_weapon.getPtrConst(self.fighter());
    const blade_charging = self.mode == .attack and self.move == .charge and about.kind == .blade;
    if (!blade_charging) return null;
    if (self.mode_ticks < about.charge.full) return null;
    return self.mode_ticks - about.charge.full;
}

pub fn swing_phase(self: *const Player) u32 {
    if (player_look.pose(self).held) return 0;
    return fight_combat.phase(self.spec(), self.mode_ticks);
}

pub fn start_hop(self: *Player, to_y: f32) void {
    self.ledge_hop = .{ .ticks = ledge_hop_ticks, .from = self.pos[1], .to = to_y };
    self.set_mode(.idle);
}

pub fn hop_lift(self: *const Player) f32 {
    if (self.grip) |z| return z;
    // a thrown body's arc over the hop's even pace, down to the ground on its last tick
    if (self.mode == .attack) if (self.spec().hopped(self.mode_ticks)) |n| {
        const share = @as(f32, @floatFromInt(n + 1)) / fight_combat.back_hop_ticks;
        return 4 * share * (1 - share) * back_hop_height;
    };
    if (self.ledge_hop) |hop| {
        const progress = 1 - @as(f32, @floatFromInt(hop.ticks)) / ledge_hop_ticks;
        return @sin(progress * std.math.pi) * hop_height;
    }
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

pub fn place(self: *Player, pos: @Vector(2, f32)) void {
    self.pos = pos;
    self.prev_pos = pos;
}

test {
    _ = @import("player/test_player.zig");
    _ = @import("player/form/test_cyborg.zig");
    _ = @import("player/test_morph.zig");
    _ = @import("player/test_look.zig");
    _ = @import("player/form/test_leopard.zig");
    _ = player_bound;
}
