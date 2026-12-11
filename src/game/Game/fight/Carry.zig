//! lifting, throwing and dropping: the carried object, shots in flight, drops, the gripped player

const std = @import("std");
const items = @import("../../player/items.zig");
const Decoy = @import("../../entities/mobs/Mobs.zig").Decoy;
const sfx = @import("../../audio/sfx.zig");
const Game = @import("../../Game.zig");
const Interact = @import("../world/Interact.zig");
const Particles = @import("../world/Particles.zig");
const apple_every_bush = Game.apple_every_bush;
const apple_every_pot = Game.apple_every_pot;
const in_tile = Interact.in_tile;
const talk_reach_px = Game.talk_reach_px;
const tile_index = Game.tile_index;

pub const Shot = struct {
    obj: usize,
    pos: [2]f32,
    vel: [2]f32,
    z: f32,
    vz: f32,
};

pub const Drop = struct { pos: [2]f32 = .{ 0, 0 }, item: items.Item = .apple, alive: bool = false };
pub const max_drops = 8;
pub const throw_speed = 3.2;
// a release at the mouth starts low: the steeper lift keeps the old 77 px range
pub const throw_lift = 1.28;
pub const release_height = 4.0;
pub const throw_gravity = 0.12;
pub const drop_reach = 10;
pub const lift_ticks = 16;
pub const throw_ticks = 12;

pub const Hold = struct { lift: u8 = 0, throw: u8 = 0 };

pub fn lift(self: *Game, i: usize) void {
    remove_object(self, i);
    self.carry = i;
    self.hold = .{ .lift = lift_ticks };
    self.sounds.insert(.lift);
}

pub fn step(self: *Game) void {
    self.hold.lift -|= 1;
    self.hold.throw -|= 1;
    step_shot(self);
    step_grip(self);
}

// FIXME: two concerns: the player's carrying (lift, throw, shots, drops, bush cuts) and the
// pigeonhole's grip on the player (Grip, grab, step_grip, go_to): the grip is that mob's
// attack and belongs beside its Decoy (mobs/mobs) or its own Game/ file; Carry's five
// Game fields (carry, shot, grip, hold, drops) then fold into one Carry state
/// the pigeonhole's post caught the player: lifted to its tongs, shaken, thrown along its facing
pub const Grip = struct {
    by: u8,
    tick: u8 = 0,
    from: [2]f32,
    dir: [2]f32,

    pub const hoist_ticks = 8;
    pub const shake_ticks = 18;
    pub const fly_ticks = 16;
    pub const total = hoist_ticks + shake_ticks + fly_ticks;
    pub const throw_px = 64;
    pub const tong_z = 12;
    pub const fly_z = 14;
    pub const harm = 2;
    pub const land_cool = 30;
    pub const most_step = 4;

    comptime {
        const tile_px = @import("../../art/art.zig").tile_px;
        std.debug.assert(throw_px / fly_ticks <= most_step and most_step < tile_px / 2);
    }

    pub const Beat = enum { lift, shake, fly };

    pub fn beat(g: Grip) Beat {
        if (g.tick < hoist_ticks) return .lift;
        if (g.tick < hoist_ticks + shake_ticks) return .shake;
        return .fly;
    }

    /// how far through its beat, 0..1
    pub fn through(g: Grip) f32 {
        const t: f32 = @floatFromInt(g.tick);
        return switch (g.beat()) {
            .lift => t / hoist_ticks,
            .shake => (t - hoist_ticks) / shake_ticks,
            .fly => (t - hoist_ticks - shake_ticks) / fly_ticks,
        };
    }

    /// the player's height over the ground: up to the tongs, a shudder, an arc down
    pub fn height(g: Grip) f32 {
        const t = g.through();
        return switch (g.beat()) {
            .lift => tong_z * t,
            .shake => tong_z + @as(f32, if (g.tick / 2 % 2 == 0) 1 else -1),
            .fly => tong_z * (1 - t) + @sin(t * std.math.pi) * fly_z,
        };
    }
};

pub fn grab(self: *Game, i: usize) void {
    const r = &self.mobs;
    const g: Grip = .{ .by = @intCast(i), .from = self.player.pos, .dir = r.face[i] };
    r.state[i] = .recover;
    r.timer[i] = Grip.total + r.strike(i).recover;
    r.aim[i] = .{ 0, 0 };
    self.player.set_mode(.idle);
    self.player.knock = .{ 0, 0 };
    self.player.hop = null;
    self.player.grip = 0;
    self.grip = g;
    self.play_at(.pigeon_catch, r.middle(i)[0]);
}

// a tick of the grip; the post knocked out of its hold drops the player where it stands
fn step_grip(self: *Game) void {
    if (self.grip == null) return;
    const g = &self.grip.?;
    const r = &self.mobs;
    const holding = r.alive(g.by) and r.state[g.by] == .recover;
    if (g.beat() != .fly and !holding) {
        g.tick = Grip.hoist_ticks + Grip.shake_ticks;
        g.dir = .{ 0, 0 };
        g.from = self.player.pos;
    }
    g.tick += 1;
    const off = [2]f32{
        self.player.pos[0] - self.player.feet_middle()[0],
        self.player.pos[1] - self.player.feet_middle()[1],
    };
    const d = r.row(g.by).decoy.?;
    const tongs = Decoy.mouth(r, g.by, d);
    const at_tongs = [2]f32{ tongs[0] + off[0], tongs[1] + off[1] };
    const t = g.through();
    switch (g.beat()) {
        .lift => go_to(self, lerp(g.from, at_tongs, t)),
        .shake => {
            if (g.tick == Grip.hoist_ticks) {
                self.hurt(Grip.harm, r.middle(g.by));
                if (self.player.grip == null) {
                    self.grip = null;
                    return;
                }
                self.player.knock = .{ 0, 0 };
                self.player.set_mode(.idle);
            }
            const jolt: f32 = if (g.tick / 2 % 2 == 0) 1 else -1;
            go_to(self, .{ at_tongs[0] + jolt, at_tongs[1] });
            g.from = self.player.pos;
        },
        .fly => {
            if (g.tick == Grip.hoist_ticks + Grip.shake_ticks) self.sounds.insert(.throw);
            go_to(self, .{
                g.from[0] + g.dir[0] * Grip.throw_px * t,
                g.from[1] + g.dir[1] * Grip.throw_px * t,
            });
        },
    }
    self.player.grip = g.height();
    if (g.tick < Grip.total) return;
    self.grip = null;
    self.player.grip = null;
    self.hurt_cool = Grip.land_cool;
    self.sounds.insert(.thud);
    const feet = self.player.feet_middle();
    Particles.kick_up_ground(self, feet, std.math.atan2(g.dir[1], g.dir[0]), 1.2, 4);
}

// the held body moves as feet do, under a tile a tick: walls and solid things stop it, never
// let it jump past them
fn go_to(self: *Game, to: [2]f32) void {
    const p = self.player.pos;
    const most = Grip.most_step;
    const d = [2]f32{
        std.math.clamp(to[0] - p[0], -most, most),
        std.math.clamp(to[1] - p[1], -most, most),
    };
    self.player.move_by(d, &self.solid);
}

fn lerp(a: [2]f32, b: [2]f32, t: f32) [2]f32 {
    return .{ a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t };
}

pub fn object_in_reach(self: *const Game) ?usize {
    const ahead = Interact.feet_and_reach(self)[1];
    for (self.world.obj_pos, self.world.obj_kind, 0..) |p, k, i| {
        if (self.gone.isSet(i) or !k.liftable()) continue;
        if (in_tile(ahead, p)) return i;
    }
    return null;
}

pub fn remove_object(self: *Game, i: usize) void {
    self.gone.set(i);
    const t = tile_index(self.world.obj_pos[i]);
    self.solid[t] = self.world.solid[t];
}

pub fn throw(self: *Game) void {
    const i = self.carry.?;
    self.carry = null;
    self.hold = .{ .throw = throw_ticks };
    const at = Interact.feet_and_reach(self);
    const dir = [2]f32{
        (at[1][0] - at[0][0]) / talk_reach_px,
        (at[1][1] - at[0][1]) / talk_reach_px,
    };
    self.shot = .{
        .obj = i,
        .pos = at[0],
        .vel = .{ dir[0] * throw_speed, dir[1] * throw_speed },
        .z = release_height,
        .vz = throw_lift,
    };
    self.sounds.insert(.throw);
}

pub fn collect_drops(self: *Game) void {
    const mid = self.player.feet_middle();
    for (&self.drops) |*d| if (d.alive) {
        const dx = d.pos[0] + 8 - mid[0];
        const dy = d.pos[1] + 8 - mid[1];
        if (dx * dx + dy * dy < drop_reach * drop_reach and self.inventory.add(d.item, 1)) {
            d.alive = false;
            self.sounds.insert(.pickup);
        }
    };
}

fn step_shot(self: *Game) void {
    var s = &(self.shot orelse return);
    s.pos = .{ s.pos[0] + s.vel[0], s.pos[1] + s.vel[1] };
    s.z += s.vz;
    s.vz -= throw_gravity;
    const from = self.player.feet_middle();
    for (0..self.mobs.n) |r| if (Decoy.catches(&self.mobs, r, s.pos, from) != null) {
        self.play_at(.pigeon_catch, s.pos[0]);
        self.shot = null;
        return;
    };
    if (s.z > 0 and !self.solid[tile_index(s.pos)]) return;
    const kind = self.world.obj_kind[s.obj];
    self.parts.burst(.shard, s.pos, 1, 6, 1, 1.2);
    self.parts.burst(.dust, s.pos, 1, 3, 0.4, 0.2);
    const landed: sfx.Sfx = if (kind == .rock) .thud else .shatter;
    self.play_at(landed, s.pos[0]);
    const apple_at = [2]f32{ s.pos[0] - 8, s.pos[1] - 8 };
    if (kind == .pot and s.obj % apple_every_pot == 0) spawn_drop(self, apple_at, .apple);
    self.shot = null;
}

pub fn spawn_drop(self: *Game, at: [2]f32, item: items.Item) void {
    for (&self.drops) |*d| if (!d.alive) {
        d.* = .{ .pos = at, .item = item, .alive = true };
        return;
    };
}

pub fn cut_bush(self: *Game, i: usize) void {
    const p = self.world.obj_pos[i];
    remove_object(self, i);
    Particles.bush_bits(self, p);
    self.hit_cue(.rustle, self.kit().hit.get(.bush), 0);
    if (i % apple_every_bush == 0) spawn_drop(self, p, .apple);
}

pub fn cut_bush_ahead(self: *Game) void {
    const ahead = Interact.feet_and_reach(self)[1];
    for (self.world.obj_pos, self.world.obj_kind, 0..) |p, k, i| {
        if (k != .bush or self.gone.isSet(i) or !in_tile(ahead, p)) continue;
        cut_bush(self, i);
    }
}
