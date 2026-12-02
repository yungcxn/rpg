// the player: movement modes, facing, tile collision, the moves of `combat.zig` (one
// buffered press, chains, cancels, the charge), animation frame choice.
const std = @import("std");
const art = @import("art.zig");
const combat = @import("combat.zig");
const world_mod = @import("world.zig");
const Solid = world_mod.Solid;

const Player = @This();
const Dir = art.Dir;
const tile_px = art.tile_px;

pub const Mode = enum { idle, walk, run, roll, attack, morph };
pub const Move = combat.Move;
pub const Weapon = combat.Weapon;
const Press = combat.Press;

// speeds in pixels per tick at 60 ticks per second
pub const walk_speed = 1.0;
pub const run_speed = 1.75;
pub const roll_speed = 2.5;
// the werewolf is quicker on foot and dashes further
const wolf_walk = 1.4;
const wolf_run = 2.4;
const wolf_dash = 3.2;
// ticks of the change into the wolf and back (invulnerable while it plays)
pub const morph_in = 40;
pub const morph_out = 30;
pub const roll_ticks: u32 = roll_slots.len * roll_frame_ticks;
const roll_frame_ticks = 3;
// the roll's pose per 3 tick slot: the dive and the over the shoulder hold two slots each
const roll_slots = [_]u8{ 0, 1, 1, 2, 2, 3, 3, 4, 4 };
// the roll is invulnerable in its middle (dodging through harm)
const i_frames_from = 3;
const i_frames_to = 20;
const walk_frame_ticks = 8;
const run_frame_ticks = 5;
const idle_frame_ticks = 40;
// the wolf breathes slower, a calm 2 s breath (the user 2026-12-02: idle not that fast)
const wolf_idle_frame_ticks = 60;
const inv_sqrt2 = 0.70710678;

// feet box inside the 16x32 sprite
const box_x = 3;
const box_y = 24;
const box_w = 10;
const box_h = 8;

pub const Input = struct {
    x: i2 = 0,
    y: i2 = 0,
    run: bool = false,
    // a new press this tick (it waits in the buffer until its move can start)
    press: Press = .none,
    // the light attack key is down (holding it charges)
    attack_held: bool = false,
    // in shallow water: slower
    wade: bool = false,
    // the stamina bar is empty: nothing that costs it starts
    tired: bool = false,
    // a parried robot stands in reach in front: a light attack is a riposte
    riposte_ok: bool = false,
    // mana on the bar: spells cost it
    mana: f32 = 0,
    // the next weapon in hand (only while free)
    swap: bool = false,
    // change into the wolf or back (the game checks the gauge; only while free)
    morph: bool = false,
};

const wade_factor = 0.55;
// a hop down a ledge: ticks in the air and how high the arc goes (drawing only)
pub const hop_ticks = 20;
const hop_height = 10.0;

// top left of the sprite in world pixels, now and one tick ago (drawing blends the two)
pos: [2]f32,
prev_pos: [2]f32,
dir: Dir = .down,
mode: Mode = .idle,
mode_ticks: u32 = 0,
roll_vel: [2]f32 = .{ 0, 0 },
// a push from getting hurt, px per tick, fading
knock: [2]f32 = .{ 0, 0 },
// ticks left of a hop down a ledge, from one y to another (no steering, no collision)
hop: u8 = 0,
hop_from: f32 = 0,
hop_to: f32 = 0,
// the werewolf form (its own move table), and where a running change goes
wolf: bool = false,
morph_to: bool = false,
// the weapon in hand and the move while `mode == .attack`
weapon: Weapon = .rusty,
move: Move = .light1,
// the last press and how many ticks it has waited
buffered: Press = .none,
buffer_age: u8 = 0,
// the light key has stayed down since this move started; the light the charge came from
hold: bool = false,
charge_from: Move = .light1,
// ticks since a roll ended, ticks of running in a row
since_roll: u16 = std.math.maxInt(u16),
running: u16 = 0,
// what this tick started and the stamina it costs, a press turned down for an empty bar,
// a weapon swap (read by the game)
started: ?Move = null,
spend: f32 = 0,
denied: bool = false,
swapped: bool = false,
// a change into or out of the wolf began this tick / finished this tick
morphing: bool = false,
// a roll (the wolf: a dash) began this tick: its dust kick (read by the game)
rolled: bool = false,
morphed: bool = false,

pub fn init(pos: [2]f32) Player {
    return .{ .pos = pos, .prev_pos = pos };
}

// knockback: the push fades by this each tick; while it is stronger than `knock_control`
// the player cannot steer
const knock_fade = 0.8;
const knock_control = 0.6;
// the flinch pose shows while the push is stronger than this (about 12 ticks of a hit)
const flinch_knock = 0.2;
// and flashes white while it is stronger than this (the first 2 ticks of a hit)
const flash_knock = 2.0;

pub fn update(self: *Player, in_raw: Input, solid: *const Solid) void {
    self.prev_pos = self.pos;
    self.started = null;
    self.spend = 0;
    self.denied = false;
    self.swapped = false;
    self.morphing = false;
    self.rolled = false;
    self.morphed = false;
    if (self.hop > 0) {
        self.hop -= 1;
        const t = 1 - @as(f32, @floatFromInt(self.hop)) / hop_ticks;
        self.pos[1] = self.hop_from + (self.hop_to - self.hop_from) * t;
        return;
    }
    var in = in_raw;
    if (@abs(self.knock[0]) + @abs(self.knock[1]) > 0.05) {
        self.move_by(self.knock, solid);
        if (@abs(self.knock[0]) + @abs(self.knock[1]) > knock_control) in = .{};
        self.knock = .{ self.knock[0] * knock_fade, self.knock[1] * knock_fade };
    }
    self.remember(in.press);
    if (!in.attack_held) self.hold = false;
    self.since_roll +|= 1;
    switch (self.mode) {
        .roll => {
            self.move_by(self.roll_vel, solid);
            self.mode_ticks += 1;
            if (self.mode_ticks < roll_ticks) return;
            self.set_mode(.idle);
            self.since_roll = 0;
        },
        .attack => if (self.attack_tick(in, solid)) return,
        .morph => {
            self.mode_ticks += 1;
            if (self.mode_ticks < self.morph_len()) return;
            self.wolf = self.morph_to;
            self.morphed = true;
            self.set_mode(.idle);
            return;
        },
        else => {},
    }
    self.free(in, solid);
}

fn remember(self: *Player, press: Press) void {
    if (press != .none) {
        self.buffered = press;
        self.buffer_age = 0;
        return;
    }
    self.buffer_age +|= 1;
    if (self.buffer_age > combat.buffer_ticks) self.buffered = .none;
}

// one tick of a move; false once it is over (the player is free again this tick)
fn attack_tick(self: *Player, in: Input, solid: *const Solid) bool {
    if (self.move == .charge) return self.charging(in);
    const s = self.spec();
    // a light attack still held when its wind up ends turns into the charge
    if (is_light(self.move) and self.hold and self.mode_ticks == s.windup) {
        self.charge_from = self.move;
        self.move = .charge;
        return true;
    }
    if (s.out(self.mode_ticks)) {
        const ahead = direction(0, 0, self.dir);
        self.move_by(.{ ahead[0] * s.step, ahead[1] * s.step }, solid);
    }
    const t = self.mode_ticks;
    const next: ?Move = switch (self.buffered) {
        .light => if (t >= s.chain_from) s.chain else null,
        .heavy => if (t >= s.chain_from) .heavy else null,
        .spell => if (t >= s.chain_from) s.spell else null,
        .roll, .parry => if (t >= s.cancel_from) self.pick(in) else null,
        .none => null,
    };
    if (next != null or (self.buffered == .roll and t >= s.cancel_from)) {
        if (self.begin(in, next, solid)) return true;
    }
    self.mode_ticks += 1;
    if (self.mode_ticks < s.total()) return true;
    self.set_mode(.idle);
    return false;
}

// the charge stance: let go and the blade comes out, how hard by how long it was held; on an
// empty bar it comes out as the light it started from (no power without stamina)
fn charging(self: *Player, in: Input) bool {
    self.mode_ticks += 1;
    if (in.attack_held and self.mode_ticks < combat.charge_max) return true;
    const held = self.mode_ticks;
    const into: Move = if (held < combat.charge_min or in.tired)
        self.charge_from
    else if (held < combat.charge_full) .heavy else .charged;
    self.move = into;
    self.mode_ticks = combat.spec(self.fighter(), into).windup;
    if (into != self.charge_from) {
        self.started = into;
        const paid = combat.spec(self.fighter(), self.charge_from).stamina;
        self.spend = @max(0, combat.spec(self.fighter(), into).stamina - paid);
    }
    return true;
}

// idle, walking or running: a waiting press starts its move, else move by the input
fn free(self: *Player, in: Input, solid: *const Solid) void {
    const moving = in.x != 0 or in.y != 0;
    if (moving) self.dir = facing(self.dir, in.x, in.y);
    if (in.morph) {
        self.set_mode(.morph);
        self.mode_ticks = 1;
        self.morph_to = !self.wolf;
        self.morphing = true;
        self.buffered = .none;
        return;
    }
    if (in.swap and !self.wolf) {
        self.weapon = @fromBackingInt(@intCast((@backingInt(self.weapon) + 1) % combat.weapons));
        self.swapped = true;
    }
    if (self.buffered != .none and self.begin(in, self.pick(in), solid)) return;

    const dir = direction(in.x, in.y, self.dir);
    const next: Mode = if (!moving) .idle else if (in.run) .run else .walk;
    self.running = if (next == .run) self.running +| 1 else 0;
    self.set_mode(next);
    self.mode_ticks += 1;
    if (moving) {
        const base: f32 = if (self.wolf)
            (if (next == .run) wolf_run else wolf_walk)
        else if (next == .run) run_speed else walk_speed;
        const speed = if (in.wade) base * wade_factor else base;
        self.move_by(.{ dir[0] * speed, dir[1] * speed }, solid);
    }
}

// the move a waiting press starts from a free stance (null: a roll)
fn pick(self: *const Player, in: Input) ?Move {
    return switch (self.buffered) {
        .light => if (in.riposte_ok)
            .riposte
        else if (self.since_roll <= combat.roll_attack_grace)
            .roll_attack
        else if (self.mode == .run and self.running >= combat.sprint_min)
            .sprint_attack
        else
            .light1,
        .heavy => .heavy,
        .parry => .parry,
        .spell => if (self.wolf) .howl else .bolt1,
        .roll, .none => null,
    };
}

// starts the waiting press as `m` (null: a roll); false when the bar is empty
fn begin(self: *Player, in: Input, m: ?Move, solid: *const Solid) bool {
    const press = self.buffered;
    if (press == .none) return false;
    // the wolf has no blade to parry with
    if (self.wolf and press == .parry) {
        self.buffered = .none;
        return false;
    }
    const light = press == .light;
    // a riposte costs nothing, so it goes even on an empty bar
    const chosen = if (light and in.riposte_ok) Move.riposte else m;
    const s = if (chosen) |c| combat.spec(self.fighter(), c) else null;
    const cost = if (s) |x| x.stamina else 1;
    const mana = if (s) |x| x.mana else 0;
    if ((in.tired and cost > 0) or mana > in.mana) {
        self.buffered = .none;
        self.denied = true;
        return false;
    }
    self.buffered = .none;
    const c = chosen orelse {
        self.set_mode(.roll);
        self.rolled = true;
        const dir = direction(in.x, in.y, self.dir);
        const speed: f32 = if (self.wolf) wolf_dash else roll_speed;
        self.roll_vel = .{ dir[0] * speed, dir[1] * speed };
        self.move_by(self.roll_vel, solid);
        self.mode_ticks = 1;
        return true;
    };
    self.set_mode(.attack);
    self.mode_ticks = 0;
    self.move = c;
    self.hold = light and in.attack_held;
    self.started = c;
    self.spend = cost;
    return true;
}

fn is_light(m: Move) bool {
    return m == .light1 or m == .light2 or m == .light3;
}

pub fn spec(self: *const Player) combat.Spec {
    return combat.spec(self.fighter(), self.move);
}

// what fights now: the werewolf, or the weapon in hand
pub fn fighter(self: *const Player) Weapon {
    return if (self.wolf) .wolf else self.weapon;
}

fn morph_len(self: *const Player) u32 {
    return if (self.morph_to) morph_in else morph_out;
}

// a spell goes off this tick (its wind up just ended)
pub fn cast_now(self: *const Player) combat.Cast {
    const s = self.spec();
    if (self.mode != .attack or self.mode_ticks != s.windup) return .none;
    return s.cast;
}

// a hit now does not break the move: the greatsword's wind up and blade
pub fn armored(self: *const Player) bool {
    const s = self.spec();
    return self.mode == .attack and s.armor and self.mode_ticks < s.windup + s.active;
}

// walk and run share the move animation, so switching between them keeps the frame going
pub fn set_mode(self: *Player, next: Mode) void {
    if (next == self.mode) return;
    const same_strip = is_moving(next) and is_moving(self.mode);
    self.mode = next;
    if (!same_strip) self.mode_ticks = 0;
}

fn is_moving(m: Mode) bool {
    return m == .walk or m == .run;
}

// unit movement vector of the input, the facing direction if there is no input
fn direction(x: i2, y: i2, dir: Dir) [2]f32 {
    if (x == 0 and y == 0) return switch (dir) {
        .down => .{ 0, 1 },
        .up => .{ 0, -1 },
        .right => .{ 1, 0 },
        .left => .{ -1, 0 },
    };
    const fx: f32 = @floatFromInt(x);
    const fy: f32 = @floatFromInt(y);
    const k: f32 = if (x != 0 and y != 0) inv_sqrt2 else 1.0;
    return .{ fx * k, fy * k };
}

// on diagonals keep the current facing if it is one of the two directions
fn facing(current: Dir, x: i2, y: i2) Dir {
    const h: ?Dir = if (x > 0) .right else if (x < 0) .left else null;
    const v: ?Dir = if (y > 0) .down else if (y < 0) .up else null;
    if (h != null and v != null) {
        if (current == h.? or current == v.?) return current;
        return h.?;
    }
    return h orelse v.?;
}

fn move_by(self: *Player, vel: [2]f32, solid: *const Solid) void {
    inline for (0..2) |axis| {
        if (vel[axis] != 0) {
            self.pos[axis] += vel[axis];
            self.resolve(axis, vel[axis], solid);
        }
    }
}

// pushes the feet box out of solid tiles along one axis
fn resolve(self: *Player, comptime axis: usize, vel: f32, solid: *const Solid) void {
    const hit = world_mod.first_solid_in(solid, self.feet()) orelse return;
    const t: f32 = @floatFromInt(hit[axis]);
    const off: f32 = if (axis == 0) box_x else box_y;
    const len: f32 = if (axis == 0) box_w else box_h;
    self.pos[axis] = if (vel > 0) t * tile_px - len - off else (t + 1) * tile_px - off;
}

// collision box at the feet in world pixels: x, y, w, h
pub fn feet(self: *const Player) [4]f32 {
    return .{ self.pos[0] + box_x, self.pos[1] + box_y, box_w, box_h };
}

pub fn flinching(self: *const Player) bool {
    return self.mode != .roll and @abs(self.knock[0]) + @abs(self.knock[1]) > flinch_knock;
}

pub fn strip(self: *const Player) art.Strip {
    if (self.mode == .morph) return art.wolf.morph;
    const look = if (self.wolf) art.wolf.look else art.player.look;
    if (self.flinching()) {
        const flash = @abs(self.knock[0]) + @abs(self.knock[1]) > flash_knock;
        return (if (flash) look.hurt_flash else look.hurt).get(self.dir);
    }
    return switch (self.mode) {
        .idle => look.idle.get(self.dir),
        .walk, .run => look.move.get(self.dir),
        .roll => look.roll.get(self.dir),
        .attack => (if (self.wolf) self.wolf_attack() else art.player.arcs.get(self.arc()))
            .get(self.dir),
        .morph => unreachable,
    };
}

// the wolf's attack body: claws, the pounce (heavy, charge, charged) or the howl
fn wolf_attack(self: *const Player) art.Strips {
    if (self.pouncing()) return art.wolf.pounce;
    return if (self.move == .howl) art.wolf.howl else art.wolf.look.swing;
}

fn pouncing(self: *const Player) bool {
    return self.wolf and switch (self.move) {
        .heavy, .charge, .charged => true,
        else => false,
    };
}

// top left tile of the overlay block the attack shows (the pounce rakes with both paws)
pub fn blade_block(self: *const Player) [2]u8 {
    if (self.pouncing()) return art.sword.pounce;
    return art.sword.block(@backingInt(self.fighter()), self.arc());
}

// the blade is out (it hits) for the active ticks of a move that has one
pub fn swing_out(self: *const Player) bool {
    const s = self.spec();
    return self.mode == .attack and s.blade() and s.out(self.mode_ticks);
}

// what the blade sweeps while it is out, world px x, y, w, h; null otherwise
pub fn sword_box(self: *const Player) ?[4]f32 {
    if (!self.swing_out()) return null;
    return self.reach_box(self.spec());
}

// what move `s` would sweep from where the player stands, world px x, y, w, h
pub fn reach_box(self: *const Player, s: combat.Spec) [4]f32 {
    const f = self.feet();
    const mid = [2]f32{ f[0] + f[2] / 2, f[1] + f[3] / 2 };
    const half = s.sweep / 2;
    return switch (self.dir) {
        .right => .{ f[0] + f[2], mid[1] - half - 6, s.reach, s.sweep },
        .left => .{ f[0] - s.reach, mid[1] - half - 6, s.reach, s.sweep },
        .down => .{ mid[0] - half, f[1] + f[3], s.sweep, s.reach },
        .up => .{ mid[0] - half, f[1] - s.reach - 8, s.sweep, s.reach },
    };
}

// the parry window is open
pub fn parrying(self: *const Player) bool {
    return self.mode == .attack and self.move == .parry and self.spec().out(self.mode_ticks);
}

// harm passes through the middle of a roll and through a riposte
pub fn invulnerable(self: *const Player) bool {
    if (self.mode == .morph) return true;
    if (self.mode == .attack) return self.spec().invulnerable;
    return self.mode == .roll and self.mode_ticks >= i_frames_from and
        self.mode_ticks < i_frames_to;
}

// the arc a move shows: the backhand follows the first light, the chop lands the hard
// blows, the thrust stabs out of a run, a riposte and a cast
pub fn arc(self: *const Player) art.Arc {
    return switch (self.move) {
        .light1, .parry, .howl => .swing,
        .light2, .roll_attack => .back,
        .light3, .heavy, .charge, .charged => .chop,
        .sprint_attack, .riposte, .bolt1, .bolt2, .nova => .thrust,
    };
}

// the arc's frame now; shortcut: the charge, the parry and casts hold their arc's wind up,
// no frames of their own; draw them once the user has felt the timing
const swing_body = [combat.phases]u32{ 0, 1, 1, 2, 3 };

pub fn swing_phase(self: *const Player) u32 {
    if (self.move == .charge or self.move == .parry or self.spec().cast != .none) return 0;
    return combat.phase(self.spec(), self.mode_ticks);
}

pub fn frame(self: *const Player) u32 {
    const per: u32 = switch (self.mode) {
        .idle => if (self.wolf) wolf_idle_frame_ticks else idle_frame_ticks,
        .walk => walk_frame_ticks,
        .run => run_frame_ticks,
        .roll => if (self.wolf) roll_ticks / art.wolf.dash_frames else {
            return roll_slots[@min(self.mode_ticks / roll_frame_ticks, roll_slots.len - 1)];
        },
        .attack => return if (self.wolf) self.wolf_frame() else swing_body[self.swing_phase()],
        .morph => {
            // the change plays forward into the wolf, backward out of it
            const n = art.wolf.morph.frames;
            const f = self.mode_ticks * n / self.morph_len();
            return if (self.morph_to) f else n - 1 - f;
        },
    };
    return (self.mode_ticks / per) % self.strip().frames;
}

// pounce: crouch (wind up, the charge), leap (blade out), land; howl: rear, then howl;
// claws: the swing's body frames
fn wolf_frame(self: *const Player) u32 {
    const s = self.spec();
    const t = self.mode_ticks;
    return switch (self.move) {
        .charge => 0,
        .heavy, .charged => if (t < s.windup) 0 else if (s.out(t)) 1 else 2,
        .howl => if (t < s.windup) 0 else 1,
        else => swing_body[self.swing_phase()],
    };
}

pub fn sprite(self: *const Player) art.Sprite {
    return self.sprite_at(1);
}

// the sprite `t` of the way from the last tick's position to this one's (0..1)
pub fn sprite_at(self: *const Player, t: f32) art.Sprite {
    const x = self.prev_pos[0] + (self.pos[0] - self.prev_pos[0]) * t;
    const y = self.prev_pos[1] + (self.pos[1] - self.prev_pos[1]) * t;
    const cell = art.strip_cell(self.strip(), self.frame());
    // the wolf (and the change) is 2x2 tiles, on the same feet
    if (self.wolf or self.mode == .morph) return art.sprite(x - wolf_wide, y, cell, 2, 2);
    return art.sprite(x, y, cell, 1, 2);
}

const wolf_wide = tile_px / 2;

// the body's quad as drawn: `at` (sprite_at) grown to the strip's cell, on the same feet
// and center; the rest of the game places things by `at`
pub fn drawn(self: *const Player, at: art.Sprite) art.Sprite {
    const s = self.strip();
    const size: art.Size = @bitCast(at.size);
    const dx = @as(f32, @floatFromInt(@as(i32, s.w) - size.w)) * tile_px / 2;
    const dy = @as(f32, @floatFromInt(@as(i32, s.h) - size.h)) * tile_px;
    return art.sprite(at.x - dx, at.y - dy, at.cell, s.w, s.h);
}

// jump down to `to_y` (sprite top) over `hop_ticks`
pub fn start_hop(self: *Player, to_y: f32) void {
    self.hop = hop_ticks;
    self.hop_from = self.pos[1];
    self.hop_to = to_y;
    self.set_mode(.idle);
}

// how high the hop arc lifts the sprite now (drawing only)
pub fn hop_lift(self: *const Player) f32 {
    if (self.hop == 0) return 0;
    const t = 1 - @as(f32, @floatFromInt(self.hop)) / hop_ticks;
    return @sin(t * std.math.pi) * hop_height;
}

// jumps (teleports) are not blended
pub fn place(self: *Player, pos: [2]f32) void {
    self.pos = pos;
    self.prev_pos = pos;
}

const overworld = &@import("world.zig").overworld;

fn run_ticks(p: *Player, in: Input, n: usize) void {
    for (0..n) |_| p.update(in, &overworld.solid);
}

test "walk, run and diagonal speed" {
    const t = std.testing;
    var p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .x = 1 }, 10);
    try t.expectApproxEqAbs(overworld.spawn[0] + 10 * walk_speed, p.pos[0], 0.001);
    try t.expectEqual(Mode.walk, p.mode);
    try t.expectEqual(Dir.right, p.dir);

    p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .x = -1, .run = true }, 10);
    try t.expectApproxEqAbs(overworld.spawn[0] - 10 * run_speed, p.pos[0], 0.001);
    try t.expectEqual(Dir.left, p.dir);

    p = Player.init(overworld.spawn);
    p.dir = .up;
    run_ticks(&p, .{ .x = 1, .y = -1 }, 4);
    try t.expectEqual(Dir.up, p.dir);
    try t.expectApproxEqAbs(overworld.spawn[1] - 4 * inv_sqrt2, p.pos[1], 0.001);
}

test "roll runs its full animation, then idles" {
    const t = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .roll }, &overworld.solid);
    try t.expectEqual(Mode.roll, p.mode);
    run_ticks(&p, .{ .x = -1 }, roll_ticks - 2);
    try t.expectEqual(Mode.roll, p.mode);
    try t.expectEqual(@as(u32, art.player.roll.get(.down).frames - 1), p.frame());
    p.update(.{}, &overworld.solid);
    try t.expectEqual(Mode.idle, p.mode);
    const rolled: f32 = @as(f32, @floatFromInt(roll_ticks)) * roll_speed;
    try t.expectApproxEqAbs(overworld.spawn[1] + rolled, p.pos[1], 0.001);
}

test "the roll shows each pose of its strip in order and signals its start once" {
    const t = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .roll }, &overworld.solid);
    try t.expect(p.rolled);
    var last: u32 = 0;
    var seen: u32 = 1;
    while (p.mode == .roll) : (p.update(.{}, &overworld.solid)) {
        const f = p.frame();
        try t.expect(f == last or f == last + 1);
        if (f != last) seen += 1;
        last = f;
        if (p.mode_ticks > 1) try t.expect(!p.rolled);
    }
    try t.expectEqual(@as(u32, art.player.roll.get(.down).frames), seen);
}

test "collision stops at the forest edge" {
    const t = std.testing;
    var p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .y = -1, .run = true }, 2000);
    const feet_top = p.pos[1] + box_y;
    try t.expect(feet_top >= 4 * tile_px - 0.001);
    try t.expect(p.pos[1] < overworld.spawn[1]);
}

test "walk animation cycles six frames" {
    var p = Player.init(overworld.spawn);
    var seen: [6]bool = @splat(false);
    for (0..6 * walk_frame_ticks) |_| {
        p.update(.{ .x = 1 }, &overworld.solid);
        seen[p.frame()] = true;
    }
    for (seen) |s| try std.testing.expect(s);
}

test "the wolf idles slower than the traveler" {
    var p = Player.init(overworld.spawn);
    p.wolf = true;
    p.mode = .idle;
    p.mode_ticks = idle_frame_ticks;
    try std.testing.expectEqual(@as(u32, 0), p.frame());
    p.mode_ticks = wolf_idle_frame_ticks;
    try std.testing.expectEqual(@as(u32, 1), p.frame());
    p.wolf = false;
    p.mode_ticks = idle_frame_ticks;
    try std.testing.expectEqual(@as(u32, 1), p.frame());
}

test "drawn between ticks: even steps on a 180 hz display, no blend across a jump" {
    const t = std.testing;
    var p = Player.init(overworld.spawn);
    var last: ?f32 = null;
    for (0..10) |_| {
        p.update(.{ .x = 1 }, &overworld.solid);
        for (0..3) |k| {
            const x = p.sprite_at(@as(f32, @floatFromInt(k)) / 3).x;
            if (last) |l| try t.expectApproxEqAbs(@as(f32, walk_speed) / 3, x - l, 1e-4);
            last = x;
        }
    }
    p.place(.{ 10, 20 });
    try t.expectEqual(@as(f32, 10), p.sprite_at(0).x);
}

test "a hit flashes white for its first ticks, then the flinch pose shows" {
    var p = Player.init(.{ 100, 100 });
    p.knock = .{ 3, 0 };
    try std.testing.expectEqual(art.player.hurt_flash.get(.down).tx, p.strip().tx);
    p.knock = .{ 1, 0 };
    try std.testing.expectEqual(art.player.hurt.get(.down).tx, p.strip().tx);
    p.knock = .{ 0.1, 0 };
    try std.testing.expect(!p.flinching());
}

test "a swing shows wind up, then the lunge through slash and contact, then recovers" {
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    const s = combat.spec(.rusty, .light1);
    const out_end = s.windup + s.active;
    const want = [_][2]u32{
        .{ 0, 0 },       .{ s.windup, 1 },    .{ s.windup + s.active / 2, 1 },
        .{ out_end, 2 }, .{ out_end + 5, 3 }, .{ s.total() - 1, 3 },
    };
    for (want) |w| {
        p.mode_ticks = w[0];
        try std.testing.expectEqual(w[1], p.frame());
    }
}

test "a wide or tall strip's body grows around the same feet and center" {
    const t = std.testing;
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    p.dir = .right;
    const s = p.sprite();
    const b = p.drawn(s);
    const w = @as(art.Size, @bitCast(b.size)).w;
    try t.expectEqual(art.player.swing.get(.right).w, w);
    try t.expect(w > 1);
    const wf: f32 = @floatFromInt(w);
    try t.expectEqual(s.x + tile_px / 2, b.x + wf * tile_px / 2);
    try t.expectEqual(s.y, b.y);
    p.mode = .idle;
    try t.expectEqual(p.sprite(), p.drawn(p.sprite()));
    p.wolf = true;
    const ws = p.sprite();
    const wb = p.drawn(ws);
    const size: art.Size = @bitCast(wb.size);
    try t.expectEqual(p.strip().h, size.h);
    try t.expectEqual(ws.y + 2 * tile_px, wb.y + @as(f32, @floatFromInt(size.h)) * tile_px);
    try t.expectEqual(ws.x + tile_px, wb.x + @as(f32, @floatFromInt(size.w)) * tile_px / 2);
}

test "the chain shows its own arcs: swing, backhand, chop; the wolf keeps its claws" {
    const t = std.testing;
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    p.dir = .right;
    const arcs = [_]art.Arc{ .swing, .back, .chop };
    for ([_]Move{ .light1, .light2, .light3 }, arcs) |m, a| {
        p.move = m;
        try t.expectEqual(a, p.arc());
        try t.expectEqual(art.player.arcs.get(a).get(.right), p.strip());
    }
    p.move = .sprint_attack;
    try t.expectEqual(art.Arc.thrust, p.arc());
    p.wolf = true;
    try t.expectEqual(art.wolf.look.swing.get(.right), p.strip());
}

test "the wolf's overlays: claws for its claws and howl, a two paw rake for the pounce" {
    const t = std.testing;
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    p.wolf = true;
    for ([_]Move{ .light1, .light2, .light3, .howl }) |m| {
        p.move = m;
        try t.expectEqual(art.sword.block(@backingInt(Weapon.wolf), .swing), p.blade_block());
    }
    for ([_]Move{ .heavy, .charge, .charged }) |m| {
        p.move = m;
        try t.expectEqual(art.sword.pounce, p.blade_block());
    }
    p.wolf = false;
    p.move = .heavy;
    try t.expectEqual(art.sword.block(@backingInt(p.weapon), .chop), p.blade_block());
}

// ticks until the player is free again (or `limit`), pressing nothing
fn until_free(p: *Player, in: Input, limit: usize) usize {
    var n: usize = 0;
    while (n < limit and p.mode == .attack) : (n += 1) p.update(in, &overworld.solid);
    return n;
}

test "light chain: a press late in a swing starts the next hit, the third starts over" {
    const t = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light }, &overworld.solid);
    try t.expectEqual(Move.light1, p.move);
    try t.expectEqual(@as(?Move, .light1), p.started);
    // pressed while the blade is out: it waits in the buffer for the chain window
    const l1 = combat.spec(.rusty, .light1);
    run_ticks(&p, .{}, l1.windup + 1);
    p.update(.{ .press = .light }, &overworld.solid);
    var n: usize = 0;
    while (p.started == null) : (n += 1) p.update(.{}, &overworld.solid);
    try t.expectEqual(Move.light2, p.move);
    try t.expect(p.mode_ticks == 0 and n < combat.buffer_ticks);
    for ([_]Move{ .light3, .light1 }) |want| {
        const s = p.spec();
        while (p.mode_ticks < s.chain_from) p.update(.{}, &overworld.solid);
        p.update(.{ .press = .light }, &overworld.solid);
        try t.expectEqual(want, p.move);
    }
}

test "a press too early is gone by the time the move could take it" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light }, &overworld.solid);
    p.update(.{ .press = .light }, &overworld.solid);
    const used = until_free(&p, .{}, 200);
    try std.testing.expectEqual(Move.light1, p.move);
    try std.testing.expectEqual(@as(usize, combat.spec(.rusty, .light1).total() - 1), used);
}

test "a roll cuts a swing only late in its recovery, a parry recovers in full" {
    const t = std.testing;
    const l1 = combat.spec(.rusty, .light1);
    // pressed right after the blade: it waits for the cancel point
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light }, &overworld.solid);
    run_ticks(&p, .{}, l1.windup + l1.active);
    p.update(.{ .press = .roll }, &overworld.solid);
    while (p.mode == .attack) p.update(.{}, &overworld.solid);
    try t.expectEqual(Mode.roll, p.mode);
    // pressed while the blade is out, it is gone before then
    p = Player.init(overworld.spawn);
    p.update(.{ .press = .light }, &overworld.solid);
    p.update(.{ .press = .roll }, &overworld.solid);
    _ = until_free(&p, .{}, 200);
    try t.expect(p.mode != .roll);
    p = Player.init(overworld.spawn);
    p.update(.{ .press = .parry }, &overworld.solid);
    try t.expect(p.parrying() or p.mode_ticks == 0);
    p.update(.{ .press = .roll }, &overworld.solid);
    const used = until_free(&p, .{}, 200);
    try t.expectEqual(@as(usize, combat.spec(.rusty, .parry).total() - 1), used);
}

test "holding light: a short hold slashes, longer a heavy, long a charged swing" {
    const t = std.testing;
    const cases = [_]struct { hold: u32, want: Move }{
        .{ .hold = combat.charge_min - 2, .want = .light1 },
        .{ .hold = combat.charge_min + 4, .want = .heavy },
        .{ .hold = combat.charge_full + 4, .want = .charged },
    };
    for (cases) |c| {
        var p = Player.init(overworld.spawn);
        p.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
        var k: u32 = 1;
        while (k < c.hold) : (k += 1) p.update(.{ .attack_held = true }, &overworld.solid);
        try t.expect(p.move == .charge or p.mode_ticks < combat.spec(.rusty, .light1).windup);
        p.update(.{}, &overworld.solid);
        try t.expectEqual(c.want, p.move);
        // the blade comes out at once, the charge already was the wind up
        try t.expectEqual(@as(u32, combat.spec(.rusty, c.want).windup), p.mode_ticks);
        const paid = combat.spec(.rusty, .light1).stamina;
        const extra = combat.spec(.rusty, c.want).stamina - paid;
        try t.expectEqual(if (c.want == .light1) @as(f32, 0) else extra, p.spend);
    }
    // a tap never charges
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
    _ = until_free(&p, .{}, 200);
    try t.expectEqual(Move.light1, p.move);
}

test "a charge let go on an empty bar comes out as the light it started from, for free" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
    run_ticks(&p, .{ .attack_held = true }, combat.charge_full + 4);
    try std.testing.expectEqual(Move.charge, p.move);
    p.update(.{ .tired = true }, &overworld.solid);
    try std.testing.expectEqual(Move.light1, p.move);
    try std.testing.expectEqual(@as(f32, 0), p.spend);
    try std.testing.expectEqual(@as(?Move, null), p.started);
}

test "the heavy key swings at once, the charged swing goes off by itself" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .heavy }, &overworld.solid);
    try std.testing.expectEqual(Move.heavy, p.move);
    p = Player.init(overworld.spawn);
    p.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
    run_ticks(&p, .{ .attack_held = true }, combat.charge_max + 2);
    try std.testing.expectEqual(Move.charged, p.move);
}

test "a light attack right after a roll is a roll attack, after a sprint a sprint attack" {
    const t = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .roll }, &overworld.solid);
    run_ticks(&p, .{}, roll_ticks - 4);
    p.update(.{ .press = .light }, &overworld.solid);
    while (p.mode == .roll) p.update(.{}, &overworld.solid);
    try t.expectEqual(Move.roll_attack, p.move);
    p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .x = 1, .run = true }, combat.sprint_min + 1);
    p.update(.{ .x = 1, .run = true, .press = .light }, &overworld.solid);
    try t.expectEqual(Move.sprint_attack, p.move);
    p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .x = 1 }, combat.sprint_min + 1);
    p.update(.{ .x = 1, .press = .light }, &overworld.solid);
    try t.expectEqual(Move.light1, p.move);
}

test "a riposte goes on an empty bar and cannot be hurt; other moves need stamina" {
    const t = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light, .tired = true }, &overworld.solid);
    try t.expect(p.mode != .attack and p.buffered == .none);
    p.update(.{ .press = .light, .tired = true, .riposte_ok = true }, &overworld.solid);
    try t.expectEqual(Move.riposte, p.move);
    try t.expect(p.invulnerable() and p.spend == 0);
}

test "the weapon swaps only while free, round the three" {
    const t = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .swap = true }, &overworld.solid);
    try t.expect(p.swapped and p.weapon == .great);
    p.update(.{ .press = .light }, &overworld.solid);
    p.update(.{ .swap = true }, &overworld.solid);
    try t.expect(!p.swapped and p.weapon == .great);
    _ = until_free(&p, .{}, 200);
    p.update(.{ .swap = true }, &overworld.solid);
    p.update(.{ .swap = true }, &overworld.solid);
    try t.expectEqual(Weapon.rusty, p.weapon);
}

test "spells: bolt, bolt, nova; a light press weaves back; a finisher goes to the nova" {
    const t = std.testing;
    const full: Input = .{ .mana = combat.max_mana };
    var p = Player.init(overworld.spawn);
    var in = full;
    in.press = .spell;
    p.update(in, &overworld.solid);
    try t.expectEqual(Move.bolt1, p.move);
    for ([_]Move{ .bolt2, .nova }) |want| {
        while (p.mode_ticks < p.spec().chain_from) p.update(full, &overworld.solid);
        p.update(in, &overworld.solid);
        try t.expectEqual(want, p.move);
    }
    while (p.mode_ticks < p.spec().chain_from) p.update(full, &overworld.solid);
    var light = full;
    light.press = .light;
    p.update(light, &overworld.solid);
    try t.expectEqual(Move.light1, p.move);
    // light, light, light (the finisher), then the spell key: the nova
    for ([_]Move{ .light2, .light3 }) |_| {
        while (p.mode_ticks < p.spec().chain_from) p.update(full, &overworld.solid);
        p.update(light, &overworld.solid);
    }
    try t.expectEqual(Move.light3, p.move);
    while (p.mode_ticks < p.spec().chain_from) p.update(full, &overworld.solid);
    p.update(in, &overworld.solid);
    try t.expectEqual(Move.nova, p.move);
}

test "a spell without the mana for it is turned down; the cast comes as the wind up ends" {
    const t = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .spell, .mana = 5 }, &overworld.solid);
    try t.expect(p.denied and p.mode != .attack);
    p.update(.{ .press = .spell, .mana = 50 }, &overworld.solid);
    var casts: u32 = 0;
    var at: u32 = 0;
    while (p.mode == .attack) {
        p.update(.{}, &overworld.solid);
        if (p.cast_now() != .none) {
            casts += 1;
            at = p.mode_ticks;
        }
    }
    try t.expectEqual(@as(u32, 1), casts);
    try t.expectEqual(@as(u32, combat.spec(.rusty, .bolt1).windup), at);
}

test "the greatsword is armored while its blade comes, not in its recovery" {
    var p = Player.init(overworld.spawn);
    p.weapon = .great;
    p.update(.{ .press = .light }, &overworld.solid);
    try std.testing.expect(p.armored());
    const s = p.spec();
    while (p.mode_ticks < s.windup + s.active) p.update(.{}, &overworld.solid);
    try std.testing.expect(!p.armored());
    p.weapon = .rusty;
    p.mode_ticks = 0;
    try std.testing.expect(!p.armored());
}

test "morph: the change plays out untouchable, then the wolf fights with its own moves" {
    const t = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .morph = true }, &overworld.solid);
    try t.expect(p.morphing and p.mode == .morph and p.invulnerable());
    var n: u32 = 1;
    while (p.mode == .morph) : (n += 1) p.update(.{ .press = .light }, &overworld.solid);
    try t.expectEqual(@as(u32, morph_in), n);
    try t.expect(p.wolf and p.morphed and p.fighter() == .wolf);
    p.update(.{ .press = .light }, &overworld.solid);
    try t.expectEqual(Move.light1, p.move);
    try t.expectEqual(combat.spec(.wolf, .light1).windup, p.spec().windup);
    try t.expectEqual(@as(u8, 2), @as(art.Size, @bitCast(p.sprite().size)).w);
}

test "the wolf: no parry, the spell key howls, no weapon swap, quicker on foot" {
    const t = std.testing;
    var p = Player.init(overworld.spawn);
    p.wolf = true;
    p.update(.{ .press = .parry }, &overworld.solid);
    try t.expect(p.mode != .attack);
    p.update(.{ .swap = true }, &overworld.solid);
    try t.expect(!p.swapped and p.weapon == .rusty);
    p.update(.{ .press = .spell }, &overworld.solid);
    try t.expectEqual(Move.howl, p.move);
    var w = Player.init(overworld.spawn);
    w.wolf = true;
    var h = Player.init(overworld.spawn);
    run_ticks(&w, .{ .x = 1 }, 10);
    run_ticks(&h, .{ .x = 1 }, 10);
    try t.expect(w.pos[0] - overworld.spawn[0] > h.pos[0] - overworld.spawn[0]);
}
