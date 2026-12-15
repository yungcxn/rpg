//! particle recipes: sprays and bursts off bodies, ground, cables and trees

const std = @import("std");
const half_tile = engine_shaders_layout.tile_px / 2;
const audio_ambience = @import("../../audio/ambience.zig");
const fx_particles = @import("../../fx/particles.zig");
const fight_combat = @import("../../fight/combat.zig");
const world_lantern = @import("../world/lantern.zig");
const Scene = @import("../Scene.zig");
const Player = @import("../../Player.zig");
const EntitiesMobs = @import("../../entities/Mobs.zig");
const WorldClouds = @import("../../world/Clouds.zig");
const overworld = @import("../../overworld.zig");
const player_health = @import("../../player/health.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_particles = @import("engine:particles.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const fx_particles_kinds = @import("../../fx/particles/kinds.zig");
const world_clouds = @import("../world/clouds.zig");
const EntitiesStatus = @import("../../entities/Status.zig");
const player_look = @import("../../player/look.zig");
const fight_status = @import("../../fight/status.zig");
const drip_reach = @Vector(2, f32){ 240, 140 };
const drip_rate = 0.08;
const crown_bottom = 31;
const ember_every = 30;
// a slowed mob's mist: one wisp this many ticks apart, halved with two stacks
const status_mist_every = 12;
const status_drip_every = 18;
const status_bubble_every = 26;
const status_ember_every = 9;
const status_spark_every = 24;
pub const zap_extra = 4;
const arc_z = 5;
const contact_px = 6;
// Fallow's poison spurts out of a cut body: spurts a level, each a few drops leaving the body's
// outline where it points; one in `spurt_anywhere` any way round, the rest fanned this far
// (radians) either side of the away from the player
const spurts = [3]usize{ 3, 4, 6 };
const spurt_drops = 2;
const spurt_anywhere = 2;
const spurt_fan = 1.2;
const spurt_speed = [2]f32{ 0.8, 2.0 };
const spurt_up = [2]f32{ 0.6, 1.8 };
const spurt_tail = 0.55;
const spurt_z = [2]f32{ 0.3, 0.8 };
const heel_px = 3;
const crown_rim_left = @Vector(2, f32){ 1, 8 };
const crown_rim_right = @Vector(2, f32){ 25, 31 };
const crown_drip_rows = @Vector(2, f32){ 56, 66 };
// the lantern's embers keep their own night, wider than the sun's dark (lighting.is_night)
const dusk_hour = 19.5;
const dawn_hour = 5.5;
pub const cable_end = @Vector(2, f32){ 5, 4 };

pub fn burst_off(
    parts: *fx_particles.Pool,
    kind: fx_particles_kinds.Id,
    at: @Vector(2, f32),
    foot: f32,
    count: usize,
    speed: f32,
) void {
    parts.burst(kind, .{ at[0], foot + 1 }, foot - at[1], count, speed, 1.2);
}

pub fn spray_off(
    parts: *fx_particles.Pool,
    kind: fx_particles_kinds.Id,
    at: @Vector(2, f32),
    foot: f32,
    from: @Vector(2, f32),
    count: usize,
) void {
    const dir = std.math.atan2(at[1] - from[1], at[0] - from[0]);
    parts.spray(kind, .{ at[0], foot + 1 }, foot - at[1], count, dir, 0.9, 1.1, 1.2);
}

pub fn spark_off(
    parts: *fx_particles.Pool,
    at: @Vector(2, f32),
    foot: f32,
    from: @Vector(2, f32),
    count: usize,
) void {
    const touch = contact(at, foot, from);
    parts.emit(.glint, touch.ground, touch.z, .{ 0, 0, 0 });
    parts.spray(.spark, touch.ground, touch.z, count, touch.dir + std.math.pi, 1.3, 1.5, 1.7);
}

// where a blow from `from` meets a body at `at` with its feet at `foot`: the ground under the
// meeting point, its height over it and the blow's angle
const Contact = struct { ground: @Vector(2, f32), z: f32, dir: f32 };

fn contact(at: @Vector(2, f32), foot: f32, from: @Vector(2, f32)) Contact {
    const dir = std.math.atan2(from[1] - at[1], from[0] - at[0]);
    const meet: @Vector(2, f32) = .{
        at[0] + @cos(dir) * contact_px,
        at[1] + @sin(dir) * contact_px / 2,
    };
    return .{ .ground = .{ meet[0], foot + 3 }, .z = foot - meet[1], .dir = dir };
}

// a blade look's hit where the blade meets a target at `at` (its feet at `foot`), struck from
// `from`, with the bits its look throws (kb/design/weapons.txt blade levels); weapons without their
// own blade art show none
pub fn blade_hit(scene: Scene, at: @Vector(2, f32), foot: f32, from: @Vector(2, f32)) void {
    const class = scene.player.fighter();
    if (!player_look.own_blade(scene.player)) return;
    const look = scene.skilltree.blade_gain(class);
    const touch = contact(at, foot, from);
    const ground = touch.ground;
    const height = touch.z;
    const parts = scene.parts;
    const weapon: u4 = @intCast(player_look.blade_class(scene.player));
    // Shepherd's Reach's heavy and heavy2 ring at every level (not its charged or late heavy):
    // the bell is what makes its target annoying
    const bell = class == .reach and (scene.player.move == .heavy or scene.player.move == .heavy2);
    const shown = if (bell) bell_look else look;
    fx_particles.blade_hit(parts, ground, height, weapon, shown, scene.player.dir == .left);
    const away = touch.dir + std.math.pi;
    for (hit_sprays.get(class)[@min(look, 2)]) |fan| {
        const toward = if (fan.up) std.math.pi / 2.0 else away;
        parts.spray(fan.kind, ground, height, fan.count, toward, fan.spread, fan.speed, fan.lift);
    }
}

/// poison spurting out of mob i cut from `from`, more spurts a level: each from the spot on the
/// body's outline it points out of, all around it, most away from the player
pub fn poison_spurts(
    parts: *fx_particles.Pool,
    mobs: *const EntitiesMobs,
    i: usize,
    from: @Vector(2, f32),
    level: u2,
) void {
    const body = mobs.body_of(i);
    const half_width = body[2] / 2;
    const middle = body[0] + half_width;
    const foot = body[1] + body[3];
    const away = std.math.atan2(foot - from[1], middle - from[0]);
    for (0..spurts[level]) |_| {
        const fan: f32 = if (parts.chance(spurt_anywhere)) std.math.pi else spurt_fan;
        const dir = away + parts.range(-fan, fan);
        const at = [2]f32{ middle + @cos(dir) * half_width, foot };
        const height = parts.range(body[3] * spurt_z[0], body[3] * spurt_z[1]);
        const speed = parts.range(spurt_speed[0], spurt_speed[1]);
        const up = parts.range(spurt_up[0], spurt_up[1]);
        parts.fling(.poison_spurt, at, height, spurt_drops, dir, speed, spurt_tail, up);
    }
}

/// a spray of bits a blade look throws on a hit; up: straight down the screen, not away
const Spray = struct {
    kind: fx_particles_kinds.Id,
    count: usize,
    spread: f32,
    speed: f32,
    lift: f32,
    up: bool = false,
};

fn spray(kind: fx_particles_kinds.Id, count: usize, spread: f32, speed: f32, lift: f32) Spray {
    return .{ .kind = kind, .count = count, .spread = spread, .speed = speed, .lift = lift };
}

const no_sprays: [3][]const Spray = .{ &.{}, &.{}, &.{} };

/// per weapon, per blade look (0, 1, 2 and up) the bits its hit throws (kb/design/weapons.txt
/// blade levels); a weapon without its own blade art throws none
const hit_sprays = std.EnumArray(fight_combat.Weapon, [3][]const Spray).init(.{
    .hedgecutter = .{
        &.{spray(.spark, 3, 0.6, 1.4, 1.2)},
        &.{},
        &.{.{ .kind = .spark, .count = 3, .spread = 0.5, .speed = 0.8, .lift = 0.4, .up = true }},
    },
    .bridgebreaker = .{
        &.{spray(.clod, 4, 1.0, 1.0, 1.6)},
        &.{spray(.spark, 2, 1.2, 1.6, 1.0)},
        &.{ spray(.paint, span_flakes, 1.4, 1.2, 1.4), spray(.spark, 3, 0.8, 1.6, 1.2) },
    },
    .glowy = .{ &.{}, &.{}, &.{spray(.ember, 3, 0.8, 0.5, 0.6)} },
    // the split half throws steel slivers, the needle and spring shears fleece
    .shears = .{
        &.{spray(.spark, 2, 0.6, 1.2, 1.0)},
        &.{spray(.tuft, 3, 1.0, 0.8, 0.8)},
        &.{ spray(.tuft, 4, 1.2, 0.9, 1.0), spray(.spark, 2, 0.6, 1.4, 1.0) },
    },
    // the plain crook kicks up dust, the bell's sparks of brass, the leaf blade steel and the
    // ribbon's flecks
    .reach = .{
        &.{spray(.dust, 3, 1.2, 0.8, 0.6)},
        &.{spray(.spark, 3, 1.4, 1.0, 1.2)},
        &.{ spray(.spark, 3, 0.6, 1.8, 1.0), spray(.paint, 3, 1.2, 1.0, 1.2) },
    },
    // the field stone throws earth, the hoops spark and chip stone, the millstone blows flour
    .boulderhead = .{
        &.{spray(.clod, 5, 1.2, 1.0, 1.6)},
        &.{ spray(.spark, 3, 1.0, 1.6, 1.2), spray(.shard, 3, 1.2, 1.0, 1.4) },
        &.{ spray(.tuft, 5, 1.6, 0.8, 1.0), spray(.dust, 4, 1.4, 0.6, 0.4) },
    },
    // the bucket hook splashes well water, the grapnel sheds rust, the magnet sparks
    .wellchain = .{
        &.{spray(.drop, 4, 1.0, 0.8, 1.2)},
        &.{spray(.scrap, 4, 1.0, 1.0, 1.2)},
        &.{spray(.spark, 3, 0.8, 1.4, 1.0)},
    },
    // its poison spurts out of the body instead (poison_spurts)
    .fallow = no_sprays,
    .moon = no_sprays,
    .dreck = no_sprays,
    .thunder = no_sprays,
    .fire = no_sprays,
    .claws = no_sprays,
    .strikes = no_sprays,
    .beam_blue = no_sprays,
    .beam_red = no_sprays,
    .beam_green = no_sprays,
    .cannon = no_sprays,
    .punch = no_sprays,
});

// Reach level whose hit is the bell's ring rolling out
const bell_look = 1;

// the painted span's flakes: its hit stronger than the others (the user 2026-12-07)
const span_flakes = 8;

pub fn kick_up_ground(
    parts: *fx_particles.Pool,
    wetness: f32,
    at: @Vector(2, f32),
    dir: f32,
    spread: f32,
    count: usize,
) void {
    const tile = overworld.tile_index(at);
    const round = spread >= std.math.pi;
    const lead: f32 = if (round) 0 else heel_px;
    const heel = @Vector(2, f32){ at[0] + @cos(dir) * lead, at[1] + @sin(dir) * lead / 2 };
    if (overworld.baked.shallow[tile]) {
        return parts.spray(.drop, heel, 1, count + 4, dir, spread + 0.9, 0.7, 1.8);
    }
    const under = overworld.baked.surface[tile];
    if (under == .wood) return;
    if (wetness > player_health.wet_ground) {
        return parts.spray(.drop, heel, 0, count, dir, spread, 0.5, 0.9);
    }
    switch (under) {
        .path => parts.spray(.dust, heel, 0.5, count + 2, dir, spread + 0.3, 0.9, 0.35),
        .sand => {
            parts.spray(.grain, heel, 0, count + 3, dir, spread, 1.0, 1.1);
            parts.spray(.dust, heel, 0.5, 1, dir, spread, 0.6, 0.3);
        },
        .grass => if (count >= 2 or parts.chance(3))
            parts.spray(.blade, heel, 0, 1 + count / 3, dir, spread, 0.6, 1.3),
        .wood => {},
    }
}

/// a flat ring of dust rolling out from `at`, none on water or wet ground
pub fn dust_wave(
    parts: *fx_particles.Pool,
    wetness: f32,
    at: @Vector(2, f32),
    motes: usize,
    speed: f32,
) void {
    const tile = overworld.tile_index(at);
    if (overworld.baked.shallow[tile] or wetness > player_health.wet_ground) return;
    for (0..motes) |i| {
        const turn = @as(f32, @floatFromInt(i)) * std.math.tau / @as(f32, @floatFromInt(motes));
        const out = [2]f32{ @cos(turn) * speed, @sin(turn) * speed * engine_particles.view_squash };
        parts.emit(.dust, at, 0, .{ out[0], out[1], 0 });
    }
}

pub fn behind_roll(player: *const Player) f32 {
    const velocity = player.roll_vel;
    if (velocity[0] == 0 and velocity[1] == 0) return player.dir.angle() + std.math.pi;
    return std.math.atan2(-velocity[1], -velocity[0]);
}

pub fn graze(scene: Scene, box: [4]f32) void {
    const at = @Vector(2, f32){ box[0] + box[2] / 2, box[1] + box[3] / 2 };
    const tile = overworld.tile_index(at);
    if (scene.solid[tile] or overworld.baked.shallow[tile]) return;
    const out = scene.player.dir.angle();
    if (scene.player.shape().digs) {
        scene.parts.spray(.clod, at, 1, 3, out, 0.8, 0.7, 1.1);
        kick_up_ground(scene.parts, scene.vitals.wetness, at, out, 0.8, 2);
        return;
    }
    if (overworld.baked.surface[tile] != .grass) return;
    scene.parts.spray(.blade, at, 2, 3, out, 1.2, 0.5, 1.1);
}

pub fn bush_bits(parts: *fx_particles.Pool, spot: @Vector(2, f32)) void {
    const foot = spot[1] + engine_shaders_layout.tile_px - 1;
    burst_off(parts, .leaf, .{ spot[0] + half_tile, spot[1] + 9 }, foot, 6, 1);
    burst_off(parts, .blade, .{ spot[0] + half_tile, spot[1] + 9 }, foot, 4, 0.7);
}

/// the buzzing cables near `player_at` spark now and then, a puff of smoke at each
pub fn spawn_cable_sparks(
    parts: *fx_particles.Pool,
    cloud_cover: *WorldClouds,
    player_at: @Vector(2, f32),
    tick: u32,
) void {
    if (!audio_ambience.cable_spark(tick)) return;
    for (overworld.baked.buzz) |buzz| {
        if (!close_by(buzz, player_at, drip_reach)) continue;
        const end = buzz + cable_end;
        parts.emit(.arc, end, arc_z, .{ 0, 0, 0 });
        parts.burst(.zap, end, arc_z, 4 + parts.rand() % (zap_extra + 1), 1, 2.3);
        world_clouds.puff(cloud_cover, .smoke, end, world_clouds.arc_smoke);
    }
}

/// the tree crowns near `player_at` drip as `wet` as the rain or the player
pub fn spawn_drips(parts: *fx_particles.Pool, player_at: @Vector(2, f32), wet: f32) void {
    if (wet <= 0) return;
    for (overworld.baked.trees) |tree| {
        const crown = @Vector(2, f32){
            tree[0] + engine_shaders_layout.tile_px,
            tree[1] + 3 * engine_shaders_layout.tile_px,
        };
        if (!close_by(crown, player_at, drip_reach)) continue;
        if (parts.range(0, 1) > wet * drip_rate) continue;
        const rim = if (parts.chance(2)) crown_rim_left else crown_rim_right;
        const edge = parts.range(rim[0], rim[1]);
        const at: @Vector(2, f32) = .{
            tree[0] + edge,
            tree[1] + parts.range(crown_drip_rows[0], crown_drip_rows[1]),
        };
        parts.emit(.drip, at, at[1] - tree[1] - crown_bottom, .{ 0, 0, 0 });
    }
}

/// the held lantern sheds an ember now and then at night
pub fn spawn_embers(scene: Scene) void {
    const parts = scene.parts;
    const dark = scene.hour >= dusk_hour or scene.hour < dawn_hour;
    if (!dark or scene.tick % ember_every != 0) return;
    const flame = world_lantern.flame(scene.player, scene.inventory) orelse return;
    const velocity = [3]f32{ parts.range(-0.2, 0.2), 0, parts.range(0.25, 0.4) };
    const at = [2]f32{ flame.at[0] + parts.range(-1, 1), flame.foot };
    parts.emit(.ember, at, flame.foot - flame.at[1], velocity);
}

// a mob under a status sheds its own particles, more a stack: the moon's cold mist
// sinking off its body, Fallow's poison dripping and bubbling off it, embers off a burning
// one (its flames are drawn, view/fight/status.zig), sparks crawling on a charged one
// what each status sheds off a mob's body: every `every` ticks over its stacks, offset by the
// mob's index times `phase`; a spray drifts `drift`, rises (or sinks) in `rise`, starts at a
// share of the body's height in `z`; charge bursts instead
const StatusParts = struct {
    status: fight_status.Kind,
    part: fx_particles_kinds.Id,
    every: u32,
    phase: u32,
    inset: f32 = 0,
    drift: f32 = 0,
    rise: ?[2]f32 = null,
    sinks: bool = false,
    z: [2]f32,
    burst: bool = false,
};

const status_parts = [_]StatusParts{
    .{
        .status = .slow,
        .part = .slow_mist,
        .every = status_mist_every,
        .phase = 3,
        .drift = 0.08,
        .rise = .{ 0.04, 0.1 },
        .sinks = true,
        .z = .{ 0.4, 1 },
    },
    .{
        .status = .poison,
        .part = .poison,
        .every = status_drip_every,
        .phase = 5,
        .inset = 1,
        .drift = 0.05,
        .z = .{ 0.3, 0.7 },
    },
    .{
        .status = .poison,
        .part = .poison_bubble,
        .every = status_bubble_every,
        .phase = 7,
        .inset = 2,
        .drift = 0.03,
        .rise = .{ 0.12, 0.2 },
        .z = .{ 0.5, 0.9 },
    },
    .{
        .status = .burn,
        .part = .ember,
        .every = status_ember_every,
        .phase = 2,
        .inset = 1,
        .drift = 0.06,
        .rise = .{ 0.25, 0.5 },
        .z = .{ 0.4, 0.9 },
    },
    .{
        .status = .charge,
        .part = .zap,
        .every = status_spark_every,
        .phase = 7,
        .z = .{ 0.3, 1 },
        .burst = true,
    },
};

pub fn spawn_status_parts(
    parts: *fx_particles.Pool,
    mobs: *const EntitiesMobs,
    statuses: *const EntitiesStatus,
    tick: u32,
) void {
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const carrier = EntitiesStatus.Carrier.mob(i);
        const body = mobs.body_of(i);
        for (status_parts) |rule| {
            const stacks: u32 = statuses.stacks(carrier, rule.status);
            if (stacks == 0 or (tick + i * rule.phase) % (rule.every / stacks) != 0) continue;
            const across = parts.range(rule.inset, body[2] - rule.inset);
            const at = @Vector(2, f32){ body[0] + across, body[1] + body[3] };
            if (rule.burst) {
                const height = parts.range(body[3] * rule.z[0], body[3] * rule.z[1]);
                parts.burst(rule.part, at, height, 2, 0.6, 1.0);
                continue;
            }
            const drift = parts.range(-rule.drift, rule.drift);
            const rise: f32 = if (rule.rise) |up| parts.range(up[0], up[1]) else 0;
            const velocity = [3]f32{ drift, 0, if (rule.sinks) -rise else rise };
            const height = parts.range(body[3] * rule.z[0], body[3] * rule.z[1]);
            parts.emit(rule.part, at, height, velocity);
        }
    }
}

fn close_by(point: @Vector(2, f32), center: @Vector(2, f32), box: @Vector(2, f32)) bool {
    return @abs(point[0] - center[0]) < box[0] and @abs(point[1] - center[1]) < box[1];
}

/// where a footfall's dust kicks up: beside the foot that lands, mirrored walking down
pub fn dust_at(
    feet: [4]f32,
    middle: @Vector(2, f32),
    dir: EngineSheetStrip.Dir,
    second: bool,
) @Vector(2, f32) {
    var side: f32 = if (second) 2 else -2;
    if (dir == .down) side = -side;
    const across = dir == .up or dir == .down;
    return .{
        middle[0] + (if (across) side else 0),
        feet[1] + feet[3] - 1 + (if (across) 0 else side / 2),
    };
}
