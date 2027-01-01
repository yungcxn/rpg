//! the ring he plants round him: who comes near is struck by the nearest post, it lashes out to him

const Posts = @This();

/// ticks until each post may strike again, and each foe be struck
rest: [most]u8 = @splat(0),
foes: [entity_mob.max + 1]u8 = @splat(0),
/// px their fires are high, grown while he stands in them
height: f32 = 0,
blows: [most]?Blow = @splat(null),

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Fires = @import("Fires.zig");
const Pipes = @import("Pipes.zig");
const Target = @import("Target.zig");
const Knocks = @import("../Knocks.zig");
const Context = @import("../Context.zig");
const Scene = @import("../../Scene.zig");
const entity_mob = @import("../../../entity/mob.zig");
const Player = @import("../../../Player.zig");
const stored = @import("../../../art/base/stored.zig");
const player_look = @import("../../../player/look.zig");
const AlienRig = @import("../../../art/form/alien/Rig.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const alien_arms = @import("../../../fight/form/alien/arms.zig");
const fight_hit = @import("../../fight/hit.zig");
const burn = @import("../../fight/burn.zig");

const most = AlienRig.most;
const least_high = 3;
const most_high = [alien_pack.levels]f32{ 10, 12, 14 };
const grows = 0.08;
/// px high its fires leave a mark
const burns_from = 9;
/// px a foe may have gone on since the post went for him
const follows = 14;

/// a post on its way to `foe`
pub const Blow = struct { foe: Target, ticks: u8 = 0 };

pub fn step(self: *Posts, context: Context, fires: *Fires, rig: *const AlienRig, his: bool) void {
    const scene = context.scene;
    const player = scene.player;
    for (&self.rest) |*rest| rest.* -|= 1;
    for (&self.foes) |*rest| rest.* -|= 1;
    const ringed = his and player.mode == .attack and player.move == alien_arms.ring;
    // as he takes them up the turf under them is black
    if (!ringed and self.height >= burns_from) scorch(fires, player, rig);
    if (!ringed) self.height = @min(burns_from - 1, @max(0, self.height - 1));
    for (&self.blows) |*slot| if (slot.*) |*blow| {
        blow.ticks += 1;
        const waits = blow.ticks <= AlienRig.Lash.hits_at;
        if (blow.ticks >= AlienRig.Lash.ticks_long or (waits and !ringed)) {
            slot.* = null;
        } else if (blow.ticks == AlienRig.Lash.hits_at) lands(context, fires, blow.foe);
    };
}

fn scorch(fires: *Fires, player: *const Player, rig: *const AlienRig) void {
    const feet = stored.stand(player_look.sprite_at(player, 1));
    for (rig.legs[0..alien_arms.posts[player.gain]]) |*leg| {
        const across: f32 = @floatCast(if (rig.flip) -leg.now.foot[0] else leg.now.foot[0]);
        const down: f32 = @floatCast(leg.now.foot[1]);
        fires.scorch(.{ feet[0] + across, feet[1] + down }, .small);
    }
}

fn lands(context: Context, fires: *Fires, foe: Target) void {
    const scene = context.scene;
    const gain = scene.player.gain;
    const feet = scene.player.feet_middle();
    const damage = alien_arms.post_damage[gain];
    if (!foe.there(scene)) return;
    const middle = foe.middle(scene);
    if (!in_ring(middle - feet, gain, follows)) return;
    const i = foe.mob() orelse {
        const side: i8 = if (middle[0] > feet[0]) 1 else -1;
        return fight_hit.hit_dummy(scene, side, damage, .light);
    };
    const went_in = fight_hit.hit_mob(scene, i, .light, damage, 2, feet, null);
    fires.splash(scene, i, feet, true);
    if (!went_in) return;
    _ = burn.kindle(scene, i, 1);
    const way = fixed.unit_or(middle - feet, fixed.from_px(scene.player.dir.way()));
    context.knocks.hurl(scene, i, way, fixed.sub(2.6), Knocks.slam_harm(damage));
}

/// a tick of the ring: its fires grow, a post goes for each who stands in its reach
pub fn stands(
    self: *Posts,
    scene: Scene,
    rig: *const AlienRig,
    pipes: *Pipes,
    tick: u32,
) void {
    const player = scene.player;
    const gain = player.gain;
    const feet = player.feet_middle();
    self.height = @max(least_high, self.height);
    self.height += (most_high[gain] - self.height) * grows;
    if (tick < alien_arms.ring_from) return;
    if (tick % 12 == 0) scene.parts.burst(.ember, feet, 4, 1, 0.8, 0.8);
    const round: Round = .{ .feet = feet, .gain = gain };
    fight_hit.hit_objects_where(scene, .light, round, Round.meets);
    for (0..scene.mobs.n + 1) |n| {
        const foe: Target = if (n == scene.mobs.n) .dummy else .of(n);
        const rest = &self.foes[foe.slot()];
        if (rest.* > 0 or !foe.there(scene)) continue;
        const off = foe.middle(scene) - feet;
        if (!in_ring(off, gain, 0)) continue;
        const post = self.nearest(rig, off, gain) orelse continue;
        self.rest[post] = alien_arms.post_again;
        rest.* = alien_arms.struck_again;
        self.blows[post] = .{ .foe = foe };
        pipes.post(scene);
    }
}

const Round = struct {
    feet: @Vector(2, i32),
    gain: usize,

    fn meets(self: Round, ground: [2]f32) bool {
        return in_ring(fixed.from_floats(ground) - self.feet, self.gain, 0);
    }
};

fn in_ring(off: @Vector(2, i32), gain: usize, more: f32) bool {
    const way = fixed.to_float(off);
    const deep = 2 * way[1];
    const far = @as(f32, @floatFromInt(alien_arms.ring_reach[gain])) + more;
    return way[0] * way[0] + deep * deep <= far * far;
}

// a post at rest
fn nearest(self: *const Posts, rig: *const AlienRig, off: @Vector(2, i32), gain: usize) ?usize {
    const way = fixed.to_float(off);
    var best: ?usize = null;
    var least: f64 = std.math.floatMax(f64);
    for (rig.legs[0..alien_arms.posts[gain]], 0..) |*leg, j| {
        if (self.rest[j] > 0 or self.blows[j] != null) continue;
        const across = (if (rig.flip) -leg.now.foot[0] else leg.now.foot[0]) - way[0];
        const down = 2 * (leg.now.foot[1] - way[1]);
        const far = across * across + down * down;
        if (far >= least) continue;
        least = far;
        best = j;
    }
    return best;
}
