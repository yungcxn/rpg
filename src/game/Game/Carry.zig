//! lifting, throwing and dropping: the carried object, shots in flight and drops

const items = @import("../items.zig");
const Decoy = @import("../robots.zig").Decoy;
const sfx = @import("../sfx.zig");
const Game = @import("../Game.zig");
const Reach = @import("Reach.zig");
const Effects = @import("Effects.zig");
const apple_every_bush = Game.apple_every_bush;
const apple_every_pot = Game.apple_every_pot;
const in_tile = Reach.in_tile;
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
pub const throw_lift = 0.7;
pub const carry_height = 18.0;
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
}

pub fn object_in_reach(self: *const Game) ?usize {
    const ahead = Reach.feet_and_reach(self)[1];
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
    const at = Reach.feet_and_reach(self);
    const dir = [2]f32{
        (at[1][0] - at[0][0]) / talk_reach_px,
        (at[1][1] - at[0][1]) / talk_reach_px,
    };
    self.shot = .{
        .obj = i,
        .pos = at[0],
        .vel = .{ dir[0] * throw_speed, dir[1] * throw_speed },
        .z = carry_height,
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
    for (0..self.robots.n) |r| if (Decoy.catches(&self.robots, r, s.pos, from) != null) {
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
    Effects.bush_bits(self, p);
    self.hit_cue(.rustle, self.kit().hit.get(.bush), 0);
    if (i % apple_every_bush == 0) spawn_drop(self, p, .apple);
}

pub fn cut_bush_ahead(self: *Game) void {
    const ahead = Reach.feet_and_reach(self)[1];
    for (self.world.obj_pos, self.world.obj_kind, 0..) |p, k, i| {
        if (k != .bush or self.gone.isSet(i) or !in_tile(ahead, p)) continue;
        cut_bush(self, i);
    }
}
