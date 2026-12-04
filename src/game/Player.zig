const std = @import("std");
const art = @import("art.zig");
const combat = @import("combat.zig");
const world_mod = @import("world.zig");
const kit = @import("kit.zig");
const Solid = world_mod.Solid;

const Player = @This();
const Dir = art.Dir;
const tile_px = art.tile_px;

pub const Mode = enum { idle, walk, run, roll, attack, morph };
pub const Move = combat.Move;
pub const Weapon = combat.Weapon;
const Press = combat.Press;

pub const walk_speed = 1.0;
pub const run_speed = 1.75;
pub const roll_speed = 2.5;
pub const morph_in_ticks = 40;
pub const morph_out_ticks = 30;
const roll_frames = art.player.roll.get(.down).frames;
pub const roll_ticks: u32 = roll_frames * roll_frame_ticks;
const roll_frame_ticks = 3;
const invulnerable_from_tick = 3;
const invulnerable_to_tick = 20;
const walk_frame_ticks = 8;
const run_frame_ticks = 5;
const idle_frame_ticks = 40;
const inv_sqrt2 = 0.70710678;

pub const FormId = enum(u8) { human, wolf };

pub const Form = struct {
    weapon: ?Weapon,
    look: art.Look,
    tiles_wide: u8,
    walk: f32,
    run: f32,
    dash: f32,
    dash_cost: f32,
    idle_ticks: u32,
    drain: f32,
    can_parry: bool,
    lantern: bool,
    digs: bool,
    morph: ?art.Strip,
    kit: *const kit.Kit,
};

pub const forms = std.enums.EnumArray(FormId, Form).init(.{
    .human = .{
        .weapon = null,
        .look = art.player.look,
        .tiles_wide = 1,
        .walk = walk_speed,
        .run = run_speed,
        .dash = roll_speed,
        .dash_cost = 25,
        .idle_ticks = idle_frame_ticks,
        .drain = -1.0 / 3.0,
        .can_parry = true,
        .lantern = true,
        .digs = false,
        .morph = null,
        .kit = &kit.human,
    },
    .wolf = .{
        .weapon = .claws,
        .look = art.wolf.look,
        .tiles_wide = 2,
        .walk = 1.4,
        .run = 2.4,
        .dash = 3.2,
        .dash_cost = 15,
        .idle_ticks = 60,
        .drain = 1,
        .can_parry = false,
        .lantern = false,
        .digs = true,
        .morph = art.wolf.morph,
        .kit = &kit.wolf,
    },
});

const Pose = struct {
    body: art.Strips,
    frames: [combat.phases]u8 = lunge,
    arc: art.Arc = .swing,
    held: bool = false,
};
const lunge = [combat.phases]u8{ 0, 1, 1, 2, 3 };
const still: [combat.phases]u8 = @splat(0);

const arcs = art.player.arcs;
const poses = std.enums.EnumArray(combat.Motion, Pose).init(.{
    .swing = .{ .body = arcs.get(.swing) },
    .back = .{ .body = arcs.get(.back), .arc = .back },
    .chop = .{ .body = arcs.get(.chop), .arc = .chop },
    .thrust = .{ .body = arcs.get(.thrust), .arc = .thrust },
    .sweep = .{ .body = arcs.get(.sweep), .arc = .sweep },
    .stab = .{ .body = arcs.get(.stab), .arc = .stab },
    .guard = .{ .body = arcs.get(.swing), .frames = still, .held = true },
    .cast = .{ .body = arcs.get(.thrust), .frames = still, .arc = .thrust, .held = true },
    .claw = .{ .body = art.wolf.look.swing },
    .pounce = .{ .body = art.wolf.pounce, .frames = .{ 0, 1, 1, 2, 2 } },
    .howl = .{ .body = art.wolf.howl, .frames = .{ 0, 1, 1, 1, 1 }, .held = true },
});

const box_x = 3;
const box_y = 24;
const box_w = 10;
const box_h = 8;

pub const Input = struct {
    x: i2 = 0,
    y: i2 = 0,
    run: bool = false,
    press: Press = .none,
    attack_held: bool = false,
    wade: bool = false,
    tired: bool = false,
    riposte_ok: bool = false,
    mana: f32 = 0,
    swap: bool = false,
    morph: bool = false,
};

const wade_factor = 0.55;
pub const hop_ticks = 20;
const hop_height = 10.0;

const Hop = struct { ticks: u8, from: f32, to: f32 };

pub const Events = struct {
    started: ?Move = null,
    spend: f32 = 0,
    denied: bool = false,
    swapped: bool = false,
    morphing: bool = false,
    rolled: bool = false,
    morphed: bool = false,
};
const knock_stop = 0.05;
const blade_rise_side = 6;
const blade_rise_up = 8;

pos: [2]f32,
prev_pos: [2]f32,
dir: Dir = .down,
mode: Mode = .idle,
mode_ticks: u32 = 0,
roll_vel: [2]f32 = .{ 0, 0 },
knock: [2]f32 = .{ 0, 0 },
hop: ?Hop = null,
form: FormId = .human,
morph_to: FormId = .human,
weapon: Weapon = .rusty,
move: Move = .light1,
buffered: Press = .none,
buffer_age: u8 = 0,
hold: bool = false,
charge_from: Move = .light1,
since_roll: u16 = std.math.maxInt(u16),
running: u16 = 0,
events: Events = .{},

pub fn init(pos: [2]f32) Player {
    return .{ .pos = pos, .prev_pos = pos };
}

const knock_fade = 0.8;
const knock_control = 0.6;
const flinch_knock = 0.2;
const flash_knock = 2.0;

pub fn update(self: *Player, raw_input: Input, solid: *const Solid) void {
    self.prev_pos = self.pos;

    self.events = .{};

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

    self.remember(input.press);
    if (!input.attack_held) self.hold = false;
    self.since_roll +|= 1;

    switch (self.mode) {
        .roll => {
            self.move_by(self.roll_vel, solid);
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

fn remember(self: *Player, press: Press) void {
    if (press != .none) {
        self.buffered = press;
        self.buffer_age = 0;
        return;
    }
    self.buffer_age +|= 1;
    if (self.buffer_age > combat.buffer_ticks) self.buffered = .none;
}

fn attack_tick(self: *Player, input: Input, solid: *const Solid) bool {
    if (self.move == .charge) return self.charging(input);
    const move_spec = self.spec();
    if (combat.is_light(self.move) and self.hold and self.mode_ticks == move_spec.windup) {
        self.charge_from = self.move;
        self.move = .charge;
        return true;
    }

    if (move_spec.out(self.mode_ticks)) {
        const ahead = direction(0, 0, self.dir);
        self.move_by(.{ ahead[0] * move_spec.step, ahead[1] * move_spec.step }, solid);
    }
    const ticks = self.mode_ticks;
    const next: ?Move = switch (self.buffered) {
        .light => if (ticks >= move_spec.chain_from) move_spec.chain else null,
        .heavy => if (ticks >= move_spec.chain_from) move_spec.chain_heavy else null,
        .spell => if (ticks >= move_spec.chain_from) move_spec.spell else null,
        .roll, .parry => if (ticks >= move_spec.cancel_from) self.pick(input) else null,
        .none => null,
    };

    if (next != null or (self.buffered == .roll and ticks >= move_spec.cancel_from)) {
        if (self.begin(input, next, solid)) return true;
    }

    self.mode_ticks += 1;
    if (self.mode_ticks < move_spec.total()) return true;
    self.set_mode(.idle);
    return false;
}

fn charging(self: *Player, input: Input) bool {
    self.mode_ticks += 1;
    if (input.attack_held and self.mode_ticks < combat.charge_max) return true;
    const held = self.mode_ticks;
    const into: Move = if (held < combat.charge_min or input.tired)
        self.charge_from
    else if (held < combat.charge_full) .heavy else .charged;
    self.move = into;
    self.mode_ticks = combat.spec(self.fighter(), into).windup;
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
        self.set_mode(.morph);
        self.mode_ticks = 1;
        self.morph_to = if (self.form == .human) .wolf else .human;
        self.events.morphing = true;
        self.buffered = .none;
        return;
    }

    if (input.swap and self.shape().weapon == null) {
        self.weapon = @fromBackingInt(@intCast((@backingInt(self.weapon) + 1) % combat.weapons));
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
        .light => if (input.riposte_ok)
            .riposte
        else if (self.since_roll <= combat.roll_attack_grace)
            .roll_attack
        else if (self.mode == .run and self.running >= combat.sprint_min)
            .sprint_attack
        else
            .light1,
        .heavy => .heavy,
        .parry => .parry,
        .spell => combat.classes.get(self.fighter()).spell,
        .roll, .none => null,
    };
}

fn begin(self: *Player, input: Input, forced_move: ?Move, solid: *const Solid) bool {
    const press = self.buffered;
    if (press == .none) return false;

    if (press == .parry and !self.shape().can_parry) {
        self.buffered = .none;
        return false;
    }

    const light = press == .light;
    const chosen_move = if (light and input.riposte_ok) Move.riposte else forced_move;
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
        self.move_by(self.roll_vel, solid);
        self.mode_ticks = 1;
        return true;
    };

    self.set_mode(.attack);
    self.mode_ticks = 0;
    self.move = move;
    self.hold = light and input.attack_held;
    self.events.started = move;
    self.events.spend = cost;
    return true;
}

pub fn spec(self: *const Player) combat.Spec {
    return combat.spec(self.fighter(), self.move);
}

pub fn fighter(self: *const Player) Weapon {
    return self.shape().weapon orelse self.weapon;
}

pub fn shape(self: *const Player) *const Form {
    return forms.getPtrConst(self.form);
}

fn drawn_form(self: *const Player) *const Form {
    if (self.mode != .morph) return self.shape();
    return forms.getPtrConst(if (self.morph_to == .human) self.form else self.morph_to);
}

fn morph_len(self: *const Player) u32 {
    return if (self.morph_to == .human) morph_out_ticks else morph_in_ticks;
}

pub fn cast_now(self: *const Player) combat.Cast {
    const s = self.spec();
    if (self.mode != .attack or self.mode_ticks != s.windup) return .none;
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
    if (!same_strip) self.mode_ticks = 0;
}

fn direction(x: i2, y: i2, dir: Dir) [2]f32 {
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

fn move_by(self: *Player, vel: [2]f32, solid: *const Solid) void {
    inline for (0..2) |axis| {
        if (vel[axis] != 0) {
            self.pos[axis] += vel[axis];
            self.resolve(axis, vel[axis], solid);
        }
    }
}

fn resolve(self: *Player, comptime axis: usize, vel: f32, solid: *const Solid) void {
    const hit = world_mod.first_solid_in(solid, self.feet()) orelse return;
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

pub fn flinching(self: *const Player) bool {
    return self.mode != .roll and @abs(self.knock[0]) + @abs(self.knock[1]) > flinch_knock;
}

pub fn strip(self: *const Player) art.Strip {
    if (self.mode == .morph) return self.drawn_form().morph.?;
    const look = self.shape().look;
    if (self.flinching()) {
        const flash = @abs(self.knock[0]) + @abs(self.knock[1]) > flash_knock;
        return (if (flash) look.hurt_flash else look.hurt).get(self.dir);
    }
    return switch (self.mode) {
        .idle => look.idle.get(self.dir),
        .walk => look.move.get(self.dir),
        .run => look.run.get(self.dir),
        .roll => look.roll.get(self.dir),
        .attack => self.pose().body.get(self.dir),
        .morph => unreachable,
    };
}

fn pose(self: *const Player) *const Pose {
    return poses.getPtrConst(self.spec().motion);
}

pub fn blade_block(self: *const Player) [2]u8 {
    if (self.spec().motion == .pounce) return art.sword.pounce;
    return art.sword.block(@backingInt(self.fighter()), self.pose().arc);
}

pub fn swing_out(self: *const Player) bool {
    const s = self.spec();
    return self.mode == .attack and s.blade() and s.out(self.mode_ticks);
}

pub fn sword_box(self: *const Player) ?[4]f32 {
    if (!self.swing_out()) return null;
    return self.reach_box(self.spec());
}

pub fn reach_box(self: *const Player, s: combat.Spec) [4]f32 {
    const f = self.feet();
    const mid = [2]f32{ f[0] + f[2] / 2, f[1] + f[3] / 2 };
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
        .roll => roll_ticks / self.strip().frames,
        .attack => return self.pose().frames[combat.phase(self.spec(), self.mode_ticks)],
        .morph => {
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
    const hop = self.hop orelse return 0;
    const progress = 1 - @as(f32, @floatFromInt(hop.ticks)) / hop_ticks;
    return @sin(progress * std.math.pi) * hop_height;
}

pub fn place(self: *Player, pos: [2]f32) void {
    self.pos = pos;
    self.prev_pos = pos;
}

const overworld = &@import("world.zig").overworld;

fn run_ticks(p: *Player, input: Input, n: usize) void {
    for (0..n) |_| p.update(input, &overworld.solid);
}

test "walk, run and diagonal speed" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .x = 1 }, 10);
    try testing.expectApproxEqAbs(overworld.spawn[0] + 10 * walk_speed, p.pos[0], 0.001);
    try testing.expectEqual(Mode.walk, p.mode);
    try testing.expectEqual(Dir.right, p.dir);

    p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .x = -1, .run = true }, 10);
    try testing.expectApproxEqAbs(overworld.spawn[0] - 10 * run_speed, p.pos[0], 0.001);
    try testing.expectEqual(Dir.left, p.dir);

    p = Player.init(overworld.spawn);
    p.dir = .up;
    run_ticks(&p, .{ .x = 1, .y = -1 }, 4);
    try testing.expectEqual(Dir.up, p.dir);
    try testing.expectApproxEqAbs(overworld.spawn[1] - 4 * inv_sqrt2, p.pos[1], 0.001);
}

test "roll runs its full animation, then idles" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .roll }, &overworld.solid);
    try testing.expectEqual(Mode.roll, p.mode);
    run_ticks(&p, .{ .x = -1 }, roll_ticks - 2);
    try testing.expectEqual(Mode.roll, p.mode);
    try testing.expectEqual(@as(u32, art.player.roll.get(.down).frames - 1), p.frame());
    p.update(.{}, &overworld.solid);
    try testing.expectEqual(Mode.idle, p.mode);
    const rolled: f32 = @as(f32, @floatFromInt(roll_ticks)) * roll_speed;
    try testing.expectApproxEqAbs(overworld.spawn[1] + rolled, p.pos[1], 0.001);
}

test "the roll shows each pose of its strip in order and signals its start once" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .roll }, &overworld.solid);
    try testing.expect(p.events.rolled);
    var last: u32 = 0;
    var seen: u32 = 1;
    while (p.mode == .roll) : (p.update(.{}, &overworld.solid)) {
        const f = p.frame();
        try testing.expect(f == last or f == last + 1);
        if (f != last) seen += 1;
        last = f;
        if (p.mode_ticks > 1) try testing.expect(!p.events.rolled);
    }
    try testing.expectEqual(@as(u32, art.player.roll.get(.down).frames), seen);
}

test "collision stops at the forest edge" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .y = -1, .run = true }, 2000);
    const feet_top = p.pos[1] + box_y;
    try testing.expect(feet_top >= 4 * tile_px - 0.001);
    try testing.expect(p.pos[1] < overworld.spawn[1]);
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

test "the run shows its own strip, six frames at five ticks, the walk its own" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .x = 1, .run = true }, &overworld.solid);
    try testing.expectEqual(Mode.run, p.mode);
    try testing.expectEqual(art.player.run.get(.right), p.strip());
    var seen: [6]bool = @splat(false);
    for (0..6 * run_frame_ticks) |_| {
        p.update(.{ .x = 1, .run = true }, &overworld.solid);
        seen[p.frame()] = true;
    }
    for (seen) |s| try testing.expect(s);
    p.update(.{ .x = 1 }, &overworld.solid);
    try testing.expectEqual(art.player.move.get(.right), p.strip());
    p.form = .wolf;
    p.update(.{ .x = 1, .run = true }, &overworld.solid);
    try testing.expectEqual(art.wolf.look.run.get(.right), p.strip());
}

test "the wolf idles slower than the traveler" {
    var p = Player.init(overworld.spawn);
    p.form = .wolf;
    p.mode = .idle;
    p.mode_ticks = idle_frame_ticks;
    try std.testing.expectEqual(@as(u32, 0), p.frame());
    p.mode_ticks = forms.get(.wolf).idle_ticks;
    try std.testing.expectEqual(@as(u32, 1), p.frame());
    p.form = .human;
    p.mode_ticks = idle_frame_ticks;
    try std.testing.expectEqual(@as(u32, 1), p.frame());
}

test "drawn between ticks: even steps on a 180 hz display, no blend across a jump" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    var last: ?f32 = null;
    for (0..10) |_| {
        p.update(.{ .x = 1 }, &overworld.solid);
        for (0..3) |k| {
            const x = p.sprite_at(@as(f32, @floatFromInt(k)) / 3).x;
            if (last) |l| try testing.expectApproxEqAbs(@as(f32, walk_speed) / 3, x - l, 1e-4);
            last = x;
        }
    }
    p.place(.{ 10, 20 });
    try testing.expectEqual(@as(f32, 10), p.sprite_at(0).x);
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
    const testing = std.testing;
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    p.dir = .right;
    const s = p.sprite();
    const b = p.drawn(s);
    const w = @as(art.Size, @bitCast(b.size)).w;
    try testing.expectEqual(art.player.swing.get(.right).w, w);
    try testing.expect(w > 1);
    const wf: f32 = @floatFromInt(w);
    try testing.expectEqual(s.x + tile_px / 2, b.x + wf * tile_px / 2);
    try testing.expectEqual(s.y, b.y);
    p.mode = .idle;
    try testing.expectEqual(p.sprite(), p.drawn(p.sprite()));
    p.form = .wolf;
    const ws = p.sprite();
    const wb = p.drawn(ws);
    const size: art.Size = @bitCast(wb.size);
    try testing.expectEqual(p.strip().h, size.h);
    try testing.expectEqual(ws.y + 2 * tile_px, wb.y + @as(f32, @floatFromInt(size.h)) * tile_px);
    try testing.expectEqual(ws.x + tile_px, wb.x + @as(f32, @floatFromInt(size.w)) * tile_px / 2);
}

test "the chain shows its own arcs: swing, backhand, chop; the wolf keeps its claws" {
    const testing = std.testing;
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    p.dir = .right;
    const shown = [_]art.Arc{ .swing, .back, .chop, .thrust };
    for ([_]Move{ .light1, .light2, .light3, .sprint_attack }, shown) |m, a| {
        p.move = m;
        try testing.expectEqual(art.player.arcs.get(a).get(.right), p.strip());
        try testing.expectEqual(art.sword.block(@backingInt(p.weapon), a), p.blade_block());
    }
    p.form = .wolf;
    try testing.expectEqual(art.wolf.look.swing.get(.right), p.strip());
}

test "own frames: the second heavy sweeps wide, the saber's stab lunges" {
    const testing = std.testing;
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    p.dir = .up;
    const cases = [_]struct { w: Weapon, m: Move, a: art.Arc }{
        .{ .w = .rusty, .m = .heavy2, .a = .sweep },
        .{ .w = .great, .m = .heavy2, .a = .sweep },
        .{ .w = .saber, .m = .light4, .a = .stab },
        .{ .w = .saber, .m = .heavy2, .a = .stab },
        .{ .w = .saber, .m = .sprint_attack, .a = .thrust },
        .{ .w = .rusty, .m = .light1, .a = .swing },
    };
    for (cases) |c| {
        p.weapon = c.w;
        p.move = c.m;
        try testing.expectEqual(art.player.arcs.get(c.a).get(.up), p.strip());
        try testing.expectEqual(art.sword.block(@backingInt(c.w), c.a), p.blade_block());
    }
    const sweep = art.sword.block(@backingInt(Weapon.rusty), .sweep);
    try testing.expect(!std.meta.eql(sweep, art.sword.block(@backingInt(Weapon.great), .sweep)));
    for ([_]art.Arc{ .swing, .back, .chop, .thrust }) |a| {
        try testing.expect(!std.meta.eql(sweep, art.sword.block(@backingInt(Weapon.rusty), a)));
        const stab = art.sword.block(@backingInt(Weapon.saber), .stab);
        try testing.expect(!std.meta.eql(stab, art.sword.block(@backingInt(Weapon.saber), a)));
    }
}

test "every move of every form and class shows frames its body strip has" {
    for (std.enums.values(combat.Weapon)) |w| for (std.enums.values(Move)) |m| {
        const s = combat.spec(w, m);
        const p = poses.get(s.motion);
        for (std.enums.values(Dir)) |d| for (p.frames) |f| {
            try std.testing.expect(f < p.body.get(d).frames);
        };
    };
    for (std.enums.values(FormId)) |id| {
        const f = forms.get(id);
        try std.testing.expect((f.morph == null) == (id == .human));
        if (f.weapon) |w| try std.testing.expect(@backingInt(w) >= combat.weapons);
    }
}

test "a parry and a cast hold the overlay's wind up; the howl rears, then howls" {
    const testing = std.testing;
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    for ([_]Move{ .parry, .bolt1, .nova }) |m| {
        p.move = m;
        p.mode_ticks = p.spec().windup;
        try testing.expectEqual(@as(u32, 0), p.swing_phase());
        try testing.expectEqual(@as(u32, 0), p.frame());
    }
    p.form = .wolf;
    p.move = .howl;
    p.mode_ticks = p.spec().windup;
    try testing.expectEqual(@as(u32, 0), p.swing_phase());
    try testing.expectEqual(@as(u32, 1), p.frame());
    try testing.expectEqual(art.wolf.howl.get(.down), p.strip());
}

test "the wolf's overlays: claws for its claws and howl, a two paw rake for the pounce" {
    const testing = std.testing;
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    p.form = .wolf;
    for ([_]Move{ .light1, .light2, .light3, .howl }) |m| {
        p.move = m;
        const claws = art.sword.block(@backingInt(Weapon.claws), .swing);
        try testing.expectEqual(claws, p.blade_block());
    }
    for ([_]Move{ .heavy, .charge, .charged }) |m| {
        p.move = m;
        try testing.expectEqual(art.sword.pounce, p.blade_block());
    }
    p.form = .human;
    p.move = .heavy;
    try testing.expectEqual(art.sword.block(@backingInt(p.weapon), .chop), p.blade_block());
}

fn until_free(p: *Player, input: Input, limit: usize) usize {
    var n: usize = 0;
    while (n < limit and p.mode == .attack) : (n += 1) p.update(input, &overworld.solid);
    return n;
}

test "light chain: a press late in a swing starts the next hit, the third starts over" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light }, &overworld.solid);
    try testing.expectEqual(Move.light1, p.move);
    try testing.expectEqual(@as(?Move, .light1), p.events.started);
    const l1 = combat.spec(.rusty, .light1);
    run_ticks(&p, .{}, l1.windup + 1);
    p.update(.{ .press = .light }, &overworld.solid);
    var n: usize = 0;
    while (p.events.started == null) : (n += 1) p.update(.{}, &overworld.solid);
    try testing.expectEqual(Move.light2, p.move);
    try testing.expect(p.mode_ticks == 0 and n < combat.buffer_ticks);
    for ([_]Move{ .light3, .light1 }) |want| {
        const s = p.spec();
        while (p.mode_ticks < s.chain_from) p.update(.{}, &overworld.solid);
        p.update(.{ .press = .light }, &overworld.solid);
        try testing.expectEqual(want, p.move);
    }
}

fn chain_press(p: *Player, press: Press) Move {
    while (p.mode_ticks < p.spec().chain_from) p.update(.{}, &overworld.solid);
    p.update(.{ .press = press }, &overworld.solid);
    return p.move;
}

test "each class chains its own number of lights, then starts over; heavy into heavy" {
    const testing = std.testing;
    for (std.enums.values(Weapon)[0..combat.weapons]) |w| {
        var p = Player.init(overworld.spawn);
        p.weapon = w;
        p.update(.{ .press = .light }, &overworld.solid);
        var n: u8 = 1;
        while (p.move != combat.last_light(w)) : (n += 1) {
            try testing.expectEqual(combat.lights[n], chain_press(&p, .light));
        }
        try testing.expectEqual(combat.classes.get(w).lights, n);
        try testing.expectEqual(Move.light1, chain_press(&p, .light));
        try testing.expectEqual(Move.heavy, chain_press(&p, .heavy));
        try testing.expectEqual(Move.heavy2, chain_press(&p, .heavy));
        try testing.expectEqual(Move.heavy, chain_press(&p, .heavy));
        try testing.expectEqual(Move.light1, chain_press(&p, .light));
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
    const testing = std.testing;
    const l1 = combat.spec(.rusty, .light1);
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light }, &overworld.solid);
    run_ticks(&p, .{}, l1.windup + l1.active);
    p.update(.{ .press = .roll }, &overworld.solid);
    while (p.mode == .attack) p.update(.{}, &overworld.solid);
    try testing.expectEqual(Mode.roll, p.mode);
    p = Player.init(overworld.spawn);
    p.update(.{ .press = .light }, &overworld.solid);
    p.update(.{ .press = .roll }, &overworld.solid);
    _ = until_free(&p, .{}, 200);
    try testing.expect(p.mode != .roll);
    p = Player.init(overworld.spawn);
    p.update(.{ .press = .parry }, &overworld.solid);
    try testing.expect(p.parrying() or p.mode_ticks == 0);
    p.update(.{ .press = .roll }, &overworld.solid);
    const used = until_free(&p, .{}, 200);
    try testing.expectEqual(@as(usize, combat.spec(.rusty, .parry).total() - 1), used);
}

test "holding light: a short hold slashes, longer a heavy, long a charged swing" {
    const testing = std.testing;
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
        try testing.expect(p.move == .charge or p.mode_ticks < combat.spec(.rusty, .light1).windup);
        p.update(.{}, &overworld.solid);
        try testing.expectEqual(c.want, p.move);
        try testing.expectEqual(@as(u32, combat.spec(.rusty, c.want).windup), p.mode_ticks);
        const paid = combat.spec(.rusty, .light1).stamina;
        const extra = combat.spec(.rusty, c.want).stamina - paid;
        try testing.expectEqual(if (c.want == .light1) @as(f32, 0) else extra, p.events.spend);
    }
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
    _ = until_free(&p, .{}, 200);
    try testing.expectEqual(Move.light1, p.move);
}

test "a charge let go on an empty bar comes out as the light it started from, for free" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
    run_ticks(&p, .{ .attack_held = true }, combat.charge_full + 4);
    try std.testing.expectEqual(Move.charge, p.move);
    p.update(.{ .tired = true }, &overworld.solid);
    try std.testing.expectEqual(Move.light1, p.move);
    try std.testing.expectEqual(@as(f32, 0), p.events.spend);
    try std.testing.expectEqual(@as(?Move, null), p.events.started);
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
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .roll }, &overworld.solid);
    run_ticks(&p, .{}, roll_ticks - 4);
    p.update(.{ .press = .light }, &overworld.solid);
    while (p.mode == .roll) p.update(.{}, &overworld.solid);
    try testing.expectEqual(Move.roll_attack, p.move);
    p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .x = 1, .run = true }, combat.sprint_min + 1);
    p.update(.{ .x = 1, .run = true, .press = .light }, &overworld.solid);
    try testing.expectEqual(Move.sprint_attack, p.move);
    p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .x = 1 }, combat.sprint_min + 1);
    p.update(.{ .x = 1, .press = .light }, &overworld.solid);
    try testing.expectEqual(Move.light1, p.move);
}

test "a riposte goes on an empty bar and cannot be hurt; other moves need stamina" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light, .tired = true }, &overworld.solid);
    try testing.expect(p.mode != .attack and p.buffered == .none);
    p.update(.{ .press = .light, .tired = true, .riposte_ok = true }, &overworld.solid);
    try testing.expectEqual(Move.riposte, p.move);
    try testing.expect(p.invulnerable() and p.events.spend == 0);
}

test "the weapon swaps only while free, round the three" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .swap = true }, &overworld.solid);
    try testing.expect(p.events.swapped and p.weapon == .great);
    p.update(.{ .press = .light }, &overworld.solid);
    p.update(.{ .swap = true }, &overworld.solid);
    try testing.expect(!p.events.swapped and p.weapon == .great);
    _ = until_free(&p, .{}, 200);
    p.update(.{ .swap = true }, &overworld.solid);
    p.update(.{ .swap = true }, &overworld.solid);
    try testing.expectEqual(Weapon.rusty, p.weapon);
}

test "spells: bolt, bolt, nova; a light press weaves back; a finisher goes to the nova" {
    const testing = std.testing;
    const full: Input = .{ .mana = combat.max_mana };
    var p = Player.init(overworld.spawn);
    var spell = full;
    spell.press = .spell;
    p.update(spell, &overworld.solid);
    try testing.expectEqual(Move.bolt1, p.move);
    for ([_]Move{ .bolt2, .nova }) |want| {
        while (p.mode_ticks < p.spec().chain_from) p.update(full, &overworld.solid);
        p.update(spell, &overworld.solid);
        try testing.expectEqual(want, p.move);
    }
    while (p.mode_ticks < p.spec().chain_from) p.update(full, &overworld.solid);
    var light = full;
    light.press = .light;
    p.update(light, &overworld.solid);
    try testing.expectEqual(Move.light1, p.move);
    for ([_]Move{ .light2, .light3 }) |_| {
        while (p.mode_ticks < p.spec().chain_from) p.update(full, &overworld.solid);
        p.update(light, &overworld.solid);
    }
    try testing.expectEqual(Move.light3, p.move);
    while (p.mode_ticks < p.spec().chain_from) p.update(full, &overworld.solid);
    p.update(spell, &overworld.solid);
    try testing.expectEqual(Move.nova, p.move);
}

test "a spell without the mana for it is turned down; the cast comes as the wind up ends" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .spell, .mana = 5 }, &overworld.solid);
    try testing.expect(p.events.denied and p.mode != .attack);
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
    try testing.expectEqual(@as(u32, 1), casts);
    try testing.expectEqual(@as(u32, combat.spec(.rusty, .bolt1).windup), at);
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
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .morph = true }, &overworld.solid);
    try testing.expect(p.events.morphing and p.mode == .morph and p.invulnerable());
    var n: u32 = 1;
    while (p.mode == .morph) : (n += 1) p.update(.{ .press = .light }, &overworld.solid);
    try testing.expectEqual(@as(u32, morph_in_ticks), n);
    try testing.expect(p.form == .wolf and p.events.morphed and p.fighter() == .claws);
    p.update(.{ .press = .light }, &overworld.solid);
    try testing.expectEqual(Move.light1, p.move);
    try testing.expectEqual(combat.spec(.claws, .light1).windup, p.spec().windup);
    try testing.expectEqual(@as(u8, 2), @as(art.Size, @bitCast(p.sprite().size)).w);
}

test "the wolf: no parry, the spell key howls, no weapon swap, quicker on foot" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.form = .wolf;
    p.update(.{ .press = .parry }, &overworld.solid);
    try testing.expect(p.mode != .attack);
    p.update(.{ .swap = true }, &overworld.solid);
    try testing.expect(!p.events.swapped and p.weapon == .rusty);
    p.update(.{ .press = .spell }, &overworld.solid);
    try testing.expectEqual(Move.howl, p.move);
    var w = Player.init(overworld.spawn);
    w.form = .wolf;
    var h = Player.init(overworld.spawn);
    run_ticks(&w, .{ .x = 1 }, 10);
    run_ticks(&h, .{ .x = 1 }, 10);
    try testing.expect(w.pos[0] - overworld.spawn[0] > h.pos[0] - overworld.spawn[0]);
}
