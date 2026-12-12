//! lifting, throwing and dropping: the carried object, shots in flight, drops, the gripped player

const sfx = @import("../../audio/sfx.zig");
const Game = @import("../../Game.zig");
const overworld = @import("../../world/overworld.zig");
const interact = @import("../world/interact.zig");
const particles = @import("../world/particles.zig");
const Grip = @import("Grip.zig");
const decoy = @import("../../entities/mobs/decoy.zig");
const recipes = @import("recipes");
const items = @import("../../items.zig");
const engine = @import("engine");
const game_sound = @import("../sound.zig");

pub const Shot = struct {
    obj: usize,
    pos: @Vector(2, f32),
    vel: @Vector(2, f32),
    z: f32,
    vz: f32,
};

pub const Drop = struct {
    pos: @Vector(2, f32) = .{ 0, 0 },
    item: items.Id = .apple,
    alive: bool = false,

    pub fn live(d: Drop) bool {
        return d.alive;
    }
};
pub const max_drops = 8;
const throw_speed = 3.2;
// a release at the mouth starts low: the steeper lift keeps the old 77 px range
pub const throw_lift = 1.28;
pub const release_height = 4.0;
pub const throw_gravity = 0.12;
const drop_reach = 10;
pub const lift_ticks = 16;
pub const throw_ticks = 12;
const apple_every_bush = 4;
const apple_every_pot = 3;

pub const Hold = struct { lift: u8 = 0, throw: u8 = 0 };

/// the player's carrying: the object in the hands, the one thrown, the lift and throw poses, the
/// apples lying about
pub const State = struct {
    held: ?usize = null,
    shot: ?Shot = null,
    hold: Hold = .{},
    drops: @import("engine").Pool(Drop, max_drops) = .{},
};

pub fn lift(self: *Game, i: usize) void {
    remove_object(self, i);
    self.carry.held = i;
    self.carry.hold = .{ .lift = lift_ticks };
    self.sounds.insert(.lift);
}

pub fn step(self: *Game) void {
    self.carry.hold.lift -|= 1;
    self.carry.hold.throw -|= 1;
    step_shot(self);
    Grip.step(self);
}

pub fn object_in_reach(self: *const Game) ?usize {
    const ahead = interact.feet_and_reach(self)[1];
    for (self.overworld.obj_pos, self.overworld.obj_kind, 0..) |p, k, i| {
        if (self.progress.gone.isSet(i) or !k.liftable()) continue;
        if (interact.in_tile(ahead, p)) return i;
    }
    return null;
}

pub fn remove_object(self: *Game, i: usize) void {
    self.progress.gone.set(i);
    const t = overworld.tile_index(self.overworld.obj_pos[i]);
    self.solid[t] = self.overworld.solid[t];
}

pub fn throw(self: *Game) void {
    const i = self.carry.held.?;
    self.carry.held = null;
    self.carry.hold = .{ .throw = throw_ticks };
    const at = interact.feet_and_reach(self);
    const dir = @Vector(2, f32){
        (at[1][0] - at[0][0]) / interact.talk_reach_px,
        (at[1][1] - at[0][1]) / interact.talk_reach_px,
    };
    self.carry.shot = .{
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
    for (&self.carry.drops.items) |*d| if (d.alive) {
        const drop_middle = d.pos + @as(@Vector(2, f32), @splat(8));
        if (engine.vecmath.near(drop_middle, mid, drop_reach) and self.inventory.add(d.item, 1)) {
            d.alive = false;
            self.sounds.insert(.pickup);
        }
    };
}

fn step_shot(self: *Game) void {
    var s = &(self.carry.shot orelse return);
    s.pos = s.pos + s.vel;
    s.z += s.vz;
    s.vz -= throw_gravity;
    const from = self.player.feet_middle();
    for (0..self.mobs.n) |r| if (decoy.catches(&self.mobs, r, s.pos, from) != null) {
        game_sound.play_at(self, .pigeon_catch, s.pos[0]);
        self.carry.shot = null;
        return;
    };
    if (s.z > 0 and !self.solid[overworld.tile_index(s.pos)]) return;
    const kind = self.overworld.obj_kind[s.obj];
    self.parts.burst(.shard, s.pos, 1, 6, 1, 1.2);
    self.parts.burst(.dust, s.pos, 1, 3, 0.4, 0.2);
    const landed: recipes.Id = if (kind == .rock) .thud else .shatter;
    game_sound.play_at(self, landed, s.pos[0]);
    const apple_at = @Vector(2, f32){ s.pos[0] - 8, s.pos[1] - 8 };
    if (kind == .pot and s.obj % apple_every_pot == 0) spawn_drop(self, apple_at, .apple);
    self.carry.shot = null;
}

pub fn spawn_drop(self: *Game, at: @Vector(2, f32), item: items.Id) void {
    const d = self.carry.drops.take_free() orelse return;
    d.* = .{ .pos = at, .item = item, .alive = true };
}

pub fn cut_bush(self: *Game, i: usize) void {
    const p = self.overworld.obj_pos[i];
    remove_object(self, i);
    particles.bush_bits(self, p);
    game_sound.hit_cue(self, .rustle, game_sound.sound_kit(self).hit.get(.bush), 0);
    if (i % apple_every_bush == 0) spawn_drop(self, p, .apple);
}

pub fn cut_bush_ahead(self: *Game) void {
    const ahead = interact.feet_and_reach(self)[1];
    for (self.overworld.obj_pos, self.overworld.obj_kind, 0..) |p, k, i| {
        if (k != .bush or self.progress.gone.isSet(i) or !interact.in_tile(ahead, p)) continue;
        cut_bush(self, i);
    }
}
