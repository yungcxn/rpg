// the player: movement modes, facing, tile collision and animation frame choice.
const std = @import("std");
const art = @import("art.zig");
const world_mod = @import("world.zig");
const Solid = world_mod.Solid;

const Player = @This();
const Dir = art.Dir;
const tile_px = art.tile_px;

pub const Mode = enum { idle, walk, run, roll, attack };

// speeds in pixels per tick at 60 ticks per second
pub const walk_speed = 1.0;
pub const run_speed = 1.75;
pub const roll_speed = 2.5;
pub const roll_ticks: u32 = @as(u32, art.player.roll.get(.down).frames) * roll_frame_ticks;
const roll_frame_ticks = 3;
// a sword swing: wind up, the blade out (it hits), recover; committed once started. the
// player leans a little into the swing while the blade is out
pub const swing_windup = 5;
pub const swing_active = 6;
pub const swing_recover = 10;
pub const swing_ticks = swing_windup + swing_active + swing_recover;
const swing_step = 0.5;
// how far the blade reaches past the feet box, and how wide its sweep is
const sword_reach = 18;
const sword_sweep = 26;
// the roll is invulnerable in its middle (dodging through harm)
const i_frames_from = 3;
const i_frames_to = 20;
const walk_frame_ticks = 8;
const run_frame_ticks = 5;
const idle_frame_ticks = 40;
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
    roll: bool = false,
    // in shallow water: slower
    wade: bool = false,
    // start a sword swing
    attack: bool = false,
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
    if (self.hop > 0) {
        self.hop -= 1;
        const t = 1 - @as(f32, @floatFromInt(self.hop)) / hop_ticks;
        self.pos[1] = self.hop_from + (self.hop_to - self.hop_from) * t;
        return;
    }
    var in = in_raw;
    if (@abs(self.knock[0]) + @abs(self.knock[1]) > 0.05) {
        self.move(self.knock, solid);
        if (@abs(self.knock[0]) + @abs(self.knock[1]) > knock_control) in = .{};
        self.knock = .{ self.knock[0] * knock_fade, self.knock[1] * knock_fade };
    }
    if (self.mode == .roll) {
        self.move(self.roll_vel, solid);
        self.mode_ticks += 1;
        if (self.mode_ticks >= roll_ticks) self.set_mode(.idle);
        return;
    }
    if (self.mode == .attack) {
        if (self.swing_out()) {
            const ahead = direction(0, 0, self.dir);
            self.move(.{ ahead[0] * swing_step, ahead[1] * swing_step }, solid);
        }
        self.mode_ticks += 1;
        if (self.mode_ticks >= swing_ticks) self.set_mode(.idle);
        return;
    }

    const moving = in.x != 0 or in.y != 0;
    if (moving) self.dir = facing(self.dir, in.x, in.y);
    const dir = direction(in.x, in.y, self.dir);

    if (in.attack) {
        self.set_mode(.attack);
        self.mode_ticks = 0;
        return;
    }

    if (in.roll) {
        self.set_mode(.roll);
        self.roll_vel = .{ dir[0] * roll_speed, dir[1] * roll_speed };
        self.move(self.roll_vel, solid);
        self.mode_ticks = 1;
        return;
    }

    const next: Mode = if (!moving) .idle else if (in.run) .run else .walk;
    self.set_mode(next);
    self.mode_ticks += 1;
    if (moving) {
        const base: f32 = if (next == .run) run_speed else walk_speed;
        const speed = if (in.wade) base * wade_factor else base;
        self.move(.{ dir[0] * speed, dir[1] * speed }, solid);
    }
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

fn move(self: *Player, vel: [2]f32, solid: *const Solid) void {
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
    if (self.flinching()) {
        const flash = @abs(self.knock[0]) + @abs(self.knock[1]) > flash_knock;
        return (if (flash) art.player.hurt_flash else art.player.hurt).get(self.dir);
    }
    return switch (self.mode) {
        .idle => art.player.idle.get(self.dir),
        .walk, .run => art.player.move.get(self.dir),
        .roll => art.player.roll.get(self.dir),
        .attack => art.player.swing.get(self.dir),
    };
}

// the blade is out (it hits) for the middle ticks of a swing
pub fn swing_out(self: *const Player) bool {
    return self.mode == .attack and self.mode_ticks >= swing_windup and
        self.mode_ticks < swing_windup + swing_active;
}

// what the blade sweeps while it is out, world px x, y, w, h; null otherwise
pub fn sword_box(self: *const Player) ?[4]f32 {
    if (!self.swing_out()) return null;
    const f = self.feet();
    const mid = [2]f32{ f[0] + f[2] / 2, f[1] + f[3] / 2 };
    const half = sword_sweep / 2;
    return switch (self.dir) {
        .right => .{ f[0] + f[2], mid[1] - half - 6, sword_reach, sword_sweep },
        .left => .{ f[0] - sword_reach, mid[1] - half - 6, sword_reach, sword_sweep },
        .down => .{ mid[0] - half, f[1] + f[3], sword_sweep, sword_reach },
        .up => .{ mid[0] - half, f[1] - sword_reach - 8, sword_sweep, sword_reach },
    };
}

// harm passes through the middle of a roll
pub fn invulnerable(self: *const Player) bool {
    return self.mode == .roll and self.mode_ticks >= i_frames_from and
        self.mode_ticks < i_frames_to;
}

// a swing in phases: wind up, slash (first half of the blade out), contact (second half),
// follow through, recover; the sword overlay shows one frame per phase. the lunge body
// holds through contact, then eases back
pub const swing_phases = 5;
const follow_ticks = 5;
const swing_body = [swing_phases]u32{ 0, 1, 1, 2, 3 };

pub fn swing_phase(ticks: u32) u32 {
    const slash_end = swing_windup + swing_active / 2;
    const out_end = swing_windup + swing_active;
    if (ticks < swing_windup) return 0;
    if (ticks < slash_end) return 1;
    if (ticks < out_end) return 2;
    if (ticks < out_end + follow_ticks) return 3;
    return 4;
}

pub fn frame(self: *const Player) u32 {
    const per: u32 = switch (self.mode) {
        .idle => idle_frame_ticks,
        .walk => walk_frame_ticks,
        .run => run_frame_ticks,
        .roll => roll_frame_ticks,
        .attack => return swing_body[swing_phase(self.mode_ticks)],
    };
    return (self.mode_ticks / per) % self.strip().frames;
}

pub fn sprite(self: *const Player) art.Sprite {
    return self.sprite_at(1);
}

// the sprite `t` of the way from the last tick's position to this one's (0..1)
pub fn sprite_at(self: *const Player, t: f32) art.Sprite {
    const x = self.prev_pos[0] + (self.pos[0] - self.prev_pos[0]) * t;
    const y = self.prev_pos[1] + (self.pos[1] - self.prev_pos[1]) * t;
    return art.sprite(x, y, art.strip_cell(self.strip(), self.frame()), 1, 2);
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
    p.update(.{ .roll = true }, &overworld.solid);
    try t.expectEqual(Mode.roll, p.mode);
    run_ticks(&p, .{ .x = -1 }, roll_ticks - 2);
    try t.expectEqual(Mode.roll, p.mode);
    try t.expectEqual(@as(u32, art.player.roll.get(.down).frames - 1), p.frame());
    p.update(.{}, &overworld.solid);
    try t.expectEqual(Mode.idle, p.mode);
    const rolled: f32 = @as(f32, @floatFromInt(roll_ticks)) * roll_speed;
    try t.expectApproxEqAbs(overworld.spawn[1] + rolled, p.pos[1], 0.001);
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
    const want = [_][2]u32{
        .{ 0, 0 },                                          .{ swing_windup, 1 },
        .{ swing_windup + swing_active / 2, 1 },            .{ swing_windup + swing_active, 2 },
        .{ swing_windup + swing_active + follow_ticks, 3 }, .{ swing_ticks - 1, 3 },
    };
    for (want) |w| {
        p.mode_ticks = w[0];
        try std.testing.expectEqual(w[1], p.frame());
    }
    try std.testing.expectEqual(@as(u32, 1), swing_phase(swing_windup));
    try std.testing.expectEqual(@as(u32, 4), swing_phase(swing_ticks - 1));
}
