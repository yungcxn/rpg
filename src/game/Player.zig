// the player: movement modes, facing, tile collision and animation frame choice.
const std = @import("std");
const art = @import("art.zig");
const World = @import("world.zig").World;

const Player = @This();
const Dir = art.Dir;
const tile_px = art.tile_px;

pub const Mode = enum { idle, walk, run, roll };

// speeds in pixels per tick at 60 ticks per second
pub const walk_speed = 1.0;
pub const run_speed = 1.75;
pub const roll_speed = 2.5;
pub const roll_ticks: u32 = @as(u32, art.player.roll.get(.down).frames) * roll_frame_ticks;
const roll_frame_ticks = 3;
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
};

// top left of the sprite in world pixels
pos: [2]f32,
dir: Dir = .down,
mode: Mode = .idle,
mode_ticks: u32 = 0,
roll_vel: [2]f32 = .{ 0, 0 },

pub fn init(pos: [2]f32) Player {
    return .{ .pos = pos };
}

// one simulation tick, returns true when a roll started
pub fn update(self: *Player, in: Input, world: *const World) bool {
    if (self.mode == .roll) {
        self.move(self.roll_vel, world);
        self.mode_ticks += 1;
        if (self.mode_ticks >= roll_ticks) self.set_mode(.idle);
        return false;
    }

    const moving = in.x != 0 or in.y != 0;
    if (moving) self.dir = facing(self.dir, in.x, in.y);
    const dir = direction(in.x, in.y, self.dir);

    if (in.roll) {
        self.set_mode(.roll);
        self.roll_vel = .{ dir[0] * roll_speed, dir[1] * roll_speed };
        self.move(self.roll_vel, world);
        self.mode_ticks = 1;
        return true;
    }

    const next: Mode = if (!moving) .idle else if (in.run) .run else .walk;
    self.set_mode(next);
    self.mode_ticks += 1;
    if (moving) {
        const speed: f32 = if (next == .run) run_speed else walk_speed;
        self.move(.{ dir[0] * speed, dir[1] * speed }, world);
    }
    return false;
}

// walk and run share the move animation, so switching between them keeps the frame going
fn set_mode(self: *Player, next: Mode) void {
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

fn move(self: *Player, vel: [2]f32, world: *const World) void {
    inline for (0..2) |axis| {
        if (vel[axis] != 0) {
            self.pos[axis] += vel[axis];
            self.resolve(axis, vel[axis], world);
        }
    }
}

// pushes the feet box out of solid tiles along one axis
fn resolve(self: *Player, comptime axis: usize, vel: f32, world: *const World) void {
    const x0 = self.pos[0] + box_x;
    const y0 = self.pos[1] + box_y;
    const tx0: i32 = @intFromFloat(@floor(x0 / tile_px));
    const ty0: i32 = @intFromFloat(@floor(y0 / tile_px));
    const tx1: i32 = @intFromFloat(@floor((x0 + box_w - 0.001) / tile_px));
    const ty1: i32 = @intFromFloat(@floor((y0 + box_h - 0.001) / tile_px));
    var ty = ty0;
    while (ty <= ty1) : (ty += 1) {
        var tx = tx0;
        while (tx <= tx1) : (tx += 1) {
            if (!world.is_solid(tx, ty)) continue;
            const t: f32 = @floatFromInt(if (axis == 0) tx else ty);
            const off: f32 = if (axis == 0) box_x else box_y;
            const len: f32 = if (axis == 0) box_w else box_h;
            self.pos[axis] = if (vel > 0) t * tile_px - len - off else (t + 1) * tile_px - off;
            return;
        }
    }
}

pub fn strip(self: *const Player) art.Strip {
    return switch (self.mode) {
        .idle => art.player.idle.get(self.dir),
        .walk, .run => art.player.move.get(self.dir),
        .roll => art.player.roll.get(self.dir),
    };
}

pub fn frame(self: *const Player) u32 {
    const per: u32 = switch (self.mode) {
        .idle => idle_frame_ticks,
        .walk => walk_frame_ticks,
        .run => run_frame_ticks,
        .roll => roll_frame_ticks,
    };
    return (self.mode_ticks / per) % self.strip().frames;
}

pub fn sprite(self: *const Player) art.Sprite {
    return art.sprite(self.pos[0], self.pos[1], art.strip_cell(self.strip(), self.frame()), 1, 2);
}

const overworld = &@import("world.zig").overworld;

fn run_ticks(p: *Player, in: Input, n: usize) void {
    for (0..n) |_| _ = p.update(in, overworld);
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
    try t.expect(p.update(.{ .roll = true }, overworld));
    try t.expectEqual(Mode.roll, p.mode);
    run_ticks(&p, .{ .x = -1 }, roll_ticks - 2);
    try t.expectEqual(Mode.roll, p.mode);
    try t.expectEqual(@as(u32, art.player.roll.get(.down).frames - 1), p.frame());
    _ = p.update(.{}, overworld);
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
        _ = p.update(.{ .x = 1 }, overworld);
        seen[p.frame()] = true;
    }
    for (seen) |s| try std.testing.expect(s);
}
