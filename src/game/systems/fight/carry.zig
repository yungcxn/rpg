//! lifting, throwing and dropping: the carried object, shots in flight, drops, the gripped player

const Game = @import("../../Game.zig");
const overworld = @import("../../world/overworld.zig");
const interact = @import("../world/interact.zig");
const particles = @import("../fx/particles.zig");
const Grip = @import("Grip.zig");
const decoy = @import("../../entities/mobs/decoy.zig");
const recipes = @import("recipes");
const items = @import("../../items.zig");
const engine = @import("engine");
const game_sound = @import("../audio/sound.zig");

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

pub fn lift(game: *Game, i: usize) void {
    remove_object(game, i);
    game.carry.held = i;
    game.carry.hold = .{ .lift = lift_ticks };
    game.sounds.insert(.lift);
}

pub fn step(game: *Game) void {
    game.carry.hold.lift -|= 1;
    game.carry.hold.throw -|= 1;
    step_shot(game);
    Grip.step(game);
}

pub fn object_in_reach(game: *const Game) ?usize {
    const ahead = interact.feet_and_reach(game)[1];
    for (overworld.baked.obj_pos, overworld.baked.obj_kind, 0..) |p, k, i| {
        if (game.progress.gone.isSet(i) or !k.liftable()) continue;
        if (interact.in_tile(ahead, p)) return i;
    }
    return null;
}

pub fn remove_object(game: *Game, i: usize) void {
    game.progress.gone.set(i);
    const t = overworld.tile_index(overworld.baked.obj_pos[i]);
    game.solid[t] = overworld.baked.solid[t];
}

pub fn throw(game: *Game) void {
    const i = game.carry.held.?;
    game.carry.held = null;
    game.carry.hold = .{ .throw = throw_ticks };
    const at = interact.feet_and_reach(game);
    const dir = @Vector(2, f32){
        (at[1][0] - at[0][0]) / interact.talk_reach_px,
        (at[1][1] - at[0][1]) / interact.talk_reach_px,
    };
    game.carry.shot = .{
        .obj = i,
        .pos = at[0],
        .vel = .{ dir[0] * throw_speed, dir[1] * throw_speed },
        .z = release_height,
        .vz = throw_lift,
    };
    game.sounds.insert(.throw);
}

pub fn collect_drops(game: *Game) void {
    const mid = game.player.feet_middle();
    for (&game.carry.drops.items) |*d| if (d.alive) {
        const drop_middle = d.pos + @as(@Vector(2, f32), @splat(8));
        if (engine.vecmath.near(drop_middle, mid, drop_reach) and game.inventory.add(d.item, 1)) {
            d.alive = false;
            game.sounds.insert(.pickup);
        }
    };
}

fn step_shot(game: *Game) void {
    var s = &(game.carry.shot orelse return);
    s.pos = s.pos + s.vel;
    s.z += s.vz;
    s.vz -= throw_gravity;
    const from = game.player.feet_middle();
    for (0..game.mobs.n) |r| if (decoy.catches(&game.mobs, r, s.pos, from) != null) {
        game_sound.play_at(game, .pigeon_catch, s.pos[0]);
        game.carry.shot = null;
        return;
    };
    if (s.z > 0 and !game.solid[overworld.tile_index(s.pos)]) return;
    const kind = overworld.baked.obj_kind[s.obj];
    game.parts.burst(.shard, s.pos, 1, 6, 1, 1.2);
    game.parts.burst(.dust, s.pos, 1, 3, 0.4, 0.2);
    const landed: recipes.Id = if (kind == .rock) .thud else .shatter;
    game_sound.play_at(game, landed, s.pos[0]);
    const apple_at = @Vector(2, f32){ s.pos[0] - 8, s.pos[1] - 8 };
    if (kind == .pot and s.obj % apple_every_pot == 0) spawn_drop(game, apple_at, .apple);
    game.carry.shot = null;
}

pub fn spawn_drop(game: *Game, at: @Vector(2, f32), item: items.Id) void {
    const d = game.carry.drops.take_free() orelse return;
    d.* = .{ .pos = at, .item = item, .alive = true };
}

pub fn cut_bush(game: *Game, i: usize) void {
    const p = overworld.baked.obj_pos[i];
    remove_object(game, i);
    particles.bush_bits(game, p);
    game_sound.hit_cue(game, .rustle, game_sound.sound_kit(game).hit.get(.bush), 0);
    if (i % apple_every_bush == 0) spawn_drop(game, p, .apple);
}

pub fn cut_bush_ahead(game: *Game) void {
    const ahead = interact.feet_and_reach(game)[1];
    for (overworld.baked.obj_pos, overworld.baked.obj_kind, 0..) |p, k, i| {
        if (k != .bush or game.progress.gone.isSet(i) or !interact.in_tile(ahead, p)) continue;
        cut_bush(game, i);
    }
}
