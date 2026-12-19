//! knock slams (kb/design/weapons.txt): a mob a knock hurls into a wall, rock or mob is slammed

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const fight_combat = @import("../../fight/combat.zig");
const EntityMobs = @import("../../entity/Mobs.zig");
const world_grid = @import("../../world/grid.zig");
const Scene = @import("../Scene.zig");
const fight_hit = @import("../fight/hit.zig");
const fight_mob_turn = @import("../fight/mob_turn.zig");
const Boulderhead = @import("Boulderhead.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const entity_mob = @import("../../entity/mob.zig");
const fight_hp = @import("../../fight/hp.zig");

const Knocks = @This();

// a tick a hurled mob must still fly at for what it meets to slam it
const slam_speed = engine_fixed.sub(1);

// the mobs in flight and the hp the slam each one meets takes
flying: EntityMobs.Set = .empty,
harm: [entity_mob.max]u16 = @splat(0),

/// mob i struck by the player's move `spec`: its knock hurls it straight away from the blow,
/// or along Boulderhead's pendulum swing
pub fn struck(
    self: *Knocks,
    scene: Scene,
    i: usize,
    spec: fight_combat.Spec,
    from: engine_fixed.Vec,
) void {
    if (spec.knock == 0) return;
    const way = Boulderhead.knock_way(scene, i, from);
    self.hurl(scene, i, way, spec.knock, slam_harm(spec.damage));
}

/// mob i thrown along `way` (`one` long) at `speed` subpixels a tick; what it meets in flight
/// takes `harm`
pub fn hurl(
    self: *Knocks,
    scene: Scene,
    i: usize,
    way: engine_fixed.Vec,
    speed: i32,
    harm: u16,
) void {
    if (!scene.mobs.hurl(i, engine_fixed.scale(way, speed))) return;
    self.flying.set(i);
    self.harm[i] = harm;
}

pub fn slam_harm(damage: u16) u16 {
    return @max(fight_hp.half_heart, (damage + 1) / 2);
}

/// before the mobs move: one flying into another mob this tick slams both, one flying
/// into a wall or rock slams itself and bounces off; a slowed or fallen one lands
pub fn step(self: *Knocks, scene: Scene) void {
    const mobs = scene.mobs;
    var left = self.flying.iterator(.{});
    while (left.next()) |i| {
        const slowed = engine_fixed.within(mobs.aim[i], .{ 0, 0 }, slam_speed - 1);
        if (!in_flight(mobs, i) or slowed) {
            self.flying.unset(i);
            continue;
        }
        if (into_mob(mobs, i)) |j| {
            self.flying.unset(i);
            const at = mobs.middle(i);
            fight_hit.mob_blow(scene, j, self.harm[i], at, 0);
            fight_hit.mob_blow(scene, i, self.harm[i], mobs.middle(j), 0);
            fight_mob_turn.bumped(scene, i, false);
            scene.play_at(.mob_clash, at[0]);
        } else if (into_wall(scene, i)) |wall| {
            self.flying.unset(i);
            fight_hit.mob_blow(scene, i, self.harm[i], wall, 0);
            fight_mob_turn.bumped(scene, i, false);
            scene.play_at(.wall_slam, wall[0]);
        }
    }
}

fn in_flight(mobs: *const EntityMobs, i: usize) bool {
    if (!mobs.alive(i)) return false;
    return switch (mobs.state[i]) {
        .stagger, .open, .flipped => true,
        else => false,
    };
}

// the first other live mob mob i's body meets on this tick's flight
fn into_mob(mobs: *const EntityMobs, i: usize) ?usize {
    const moved = flown_px(mobs, i);
    const body = mobs.body_of(i);
    const next = [4]i32{ body[0] + moved[0], body[1] + moved[1], body[2], body[3] };
    for (0..mobs.n) |j| {
        if (j == i or !mobs.alive(j)) continue;
        if (engine_fixed.overlaps(body, mobs.body_of(j))) continue;
        if (engine_fixed.overlaps(next, mobs.body_of(j))) return j;
    }
    return null;
}

// the whole px mob i's boxes move on this tick's flight
fn flown_px(mobs: *const EntityMobs, i: usize) engine_fixed.Vec {
    return engine_fixed.px(mobs.pos[i] + mobs.aim[i]) - engine_fixed.px(mobs.pos[i]);
}

// where mob i's base meets a wall or rock on this tick's flight, on either axis
fn into_wall(scene: Scene, i: usize) ?engine_fixed.Vec {
    const mobs = scene.mobs;
    const velocity = mobs.aim[i];
    const moved = flown_px(mobs, i);
    const half_tile = engine_shader_layout.tile_px / 2 * engine_fixed.one;
    inline for (0..2) |axis| {
        if (@abs(velocity[axis]) >= slam_speed) {
            var base = mobs.base_of(i);
            base[axis] += moved[axis];
            if (world_grid.Tiles.first_solid_in(scene.solid, base) != null) {
                var at = mobs.middle(i);
                at[axis] += std.math.sign(velocity[axis]) * half_tile;
                return at;
            }
        }
    }
    return null;
}
