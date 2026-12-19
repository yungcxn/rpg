//! particle recipes: sprays and bursts off bodies, ground, cables and trees

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const half_tile = engine_shader_layout.tile_px / 2;
const world_ambience = @import("../../world/ambience.zig");
const fx_particle = @import("../../fx/particle.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_class = @import("../../fight/class.zig");
const FxSpray = @import("../../fx/Spray.zig");
const world_lantern = @import("../world/lantern.zig");
const Scene = @import("../Scene.zig");
const Player = @import("../../Player.zig");
const EntityMobs = @import("../../entity/Mobs.zig");
const WorldClouds = @import("../../world/Clouds.zig");
const overworld = @import("../../overworld.zig");
const player_health = @import("../../player/health.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_particle = @import("engine:particle.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const fx_particle_kind = @import("../../fx/particle/kind.zig");
const world_cloud = @import("../world/cloud.zig");
const EntityStatus = @import("../../entity/Status.zig");
const player_look = @import("../../player/look.zig");
const fight_status = @import("../../fight/status.zig");
const world_air = @import("../../world/air.zig");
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
const status_leak_every = 34;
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

// the off helpers take the sim's subpixels; the pool flies in px floats until fp-fx
pub fn burst_off(
    parts: *fx_particle.Pool,
    kind: fx_particle_kind.Id,
    at_sub: engine_fixed.Vec,
    foot_sub: i32,
    count: usize,
    speed: f32,
) void {
    const at = engine_fixed.to_float(at_sub);
    const foot = engine_fixed.float_of(foot_sub);
    parts.burst(kind, .{ at[0], foot + 1 }, foot - at[1], count, speed, 1.2);
}

pub fn spray_off(
    parts: *fx_particle.Pool,
    kind: fx_particle_kind.Id,
    at_sub: engine_fixed.Vec,
    foot_sub: i32,
    from_sub: engine_fixed.Vec,
    count: usize,
) void {
    const at = engine_fixed.to_float(at_sub);
    const foot = engine_fixed.float_of(foot_sub);
    const from = engine_fixed.to_float(from_sub);
    const dir = std.math.atan2(at[1] - from[1], at[0] - from[0]);
    parts.spray(kind, .{ at[0], foot + 1 }, foot - at[1], count, dir, 0.9, 1.1, 1.2);
}

pub fn spark_off(
    parts: *fx_particle.Pool,
    at: engine_fixed.Vec,
    foot: i32,
    from: engine_fixed.Vec,
    count: usize,
) void {
    const touch = contact(at, foot, from);
    parts.emit(.glint, touch.ground, touch.z, .{ 0, 0, 0 });
    parts.spray(.spark, touch.ground, touch.z, count, touch.dir + std.math.pi, 1.3, 1.5, 1.7);
}

// where a blow from `from` meets a body at `at` with its feet at `foot`: the ground under the
// meeting point, its height over it and the blow's angle
const Contact = struct { ground: @Vector(2, f32), z: f32, dir: f32 };

fn contact(at_sub: engine_fixed.Vec, foot_sub: i32, from_sub: engine_fixed.Vec) Contact {
    const at = engine_fixed.to_float(at_sub);
    const foot = engine_fixed.float_of(foot_sub);
    const from = engine_fixed.to_float(from_sub);
    const dir = std.math.atan2(from[1] - at[1], from[0] - at[0]);
    const meet: @Vector(2, f32) = .{
        at[0] + @cos(dir) * contact_px,
        at[1] + @sin(dir) * contact_px / 2,
    };
    return .{ .ground = .{ meet[0], foot + 3 }, .z = foot - meet[1], .dir = dir };
}

// with the bits its look throws (kb/design/weapons.txt blade levels)
pub fn blade_hit(scene: Scene, at: engine_fixed.Vec, foot: i32, from: engine_fixed.Vec) void {
    const class = scene.player.fighter();
    if (!player_look.draws_own_blade(class)) return;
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
    fx_particle.blade_hit(parts, ground, height, weapon, shown, scene.player.dir == .left);
    const away = touch.dir + std.math.pi;
    for (hit_sprays.get(class)[@min(look, 2)]) |fan| {
        const toward = if (fan.up) std.math.pi / 2.0 else away;
        parts.spray(fan.kind, ground, height, fan.count, toward, fan.spread, fan.speed, fan.lift);
    }
}

/// each spurt from the spot on the body's outline it points out of, most away from the player
pub fn poison_spurts(
    parts: *fx_particle.Pool,
    mobs: *const EntityMobs,
    i: usize,
    from_at: engine_fixed.Vec,
    level: u2,
) void {
    const from = engine_fixed.to_float(from_at);
    const body = engine_fixed.box_to_float(mobs.body_of(i));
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

/// per weapon, per blade look (0, 1, 2 and up) the bits its hit throws (its fight file's
/// `hit_sprays`, kb/design/weapons.txt blade levels); one without its own blade art throws none
const hit_sprays = blk: {
    var table: std.enums.EnumArray(fight_combat.Weapon, [3][]const FxSpray) = undefined;
    for (std.enums.values(fight_combat.Weapon)) |weapon| {
        table.set(weapon, fight_class.files.get(weapon).hit_sprays);
    }
    break :blk table;
};

// Reach level whose hit is the bell's ring rolling out
const bell_look = 1;

pub fn kick_up_ground(
    parts: *fx_particle.Pool,
    wetness: f32,
    at: @Vector(2, f32),
    dir: f32,
    spread: f32,
    count: usize,
) void {
    const tile = overworld.tile_index(engine_fixed.px(engine_fixed.from_floats(at)));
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

/// none on water or wet ground
pub fn dust_wave(
    parts: *fx_particle.Pool,
    wetness: f32,
    at: @Vector(2, f32),
    motes: usize,
    speed: f32,
) void {
    const tile = overworld.tile_index(engine_fixed.px(engine_fixed.from_floats(at)));
    if (overworld.baked.shallow[tile] or wetness > player_health.wet_ground) return;
    for (0..motes) |i| {
        const turn = @as(f32, @floatFromInt(i)) * std.math.tau / @as(f32, @floatFromInt(motes));
        const out = [2]f32{ @cos(turn) * speed, @sin(turn) * speed * engine_particle.view_squash };
        parts.emit(.dust, at, 0, .{ out[0], out[1], 0 });
    }
}

pub fn behind_roll(player: *const Player) f32 {
    const velocity: @Vector(2, f32) = @floatFromInt(player.roll_vel);
    if (velocity[0] == 0 and velocity[1] == 0) return player.dir.angle() + std.math.pi;
    return std.math.atan2(-velocity[1], -velocity[0]);
}

pub fn graze(scene: Scene, box: [4]i32) void {
    const at = engine_fixed.to_float(engine_fixed.middle(box));
    const tile = overworld.tile_index(engine_fixed.px(engine_fixed.middle(box)));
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

pub fn bush_bits(parts: *fx_particle.Pool, spot: engine_fixed.Vec) void {
    const corner = engine_fixed.from_px(spot);
    const foot = corner[1] + (engine_shader_layout.tile_px - 1) * engine_fixed.one;
    const at = corner + engine_fixed.from_px(.{ half_tile, 9 });
    burst_off(parts, .leaf, at, foot, 6, 1);
    burst_off(parts, .blade, at, foot, 4, 0.7);
}

pub fn spawn_cable_sparks(
    parts: *fx_particle.Pool,
    cloud_cover: *WorldClouds,
    player_at: @Vector(2, f32),
    tick: u32,
) void {
    if (!world_ambience.cable_spark(tick)) return;
    for (overworld.baked.buzz) |buzz| {
        if (!close_by(buzz, player_at, drip_reach)) continue;
        const end = buzz + cable_end;
        parts.emit(.arc, end, arc_z, .{ 0, 0, 0 });
        parts.burst(.zap, end, arc_z, 4 + parts.rand() % (zap_extra + 1), 1, 2.3);
        world_cloud.puff(cloud_cover, .smoke, end, world_cloud.arc_smoke);
    }
}

/// as `wet` as the rain or the player
pub fn spawn_drips(parts: *fx_particle.Pool, player_at: @Vector(2, f32), wet: f32) void {
    if (wet <= 0) return;
    const crown_y = player_at[1] - 3 * engine_shader_layout.tile_px;
    const trees = world_air.trees_between(
        overworld.baked.trees,
        crown_y - drip_reach[1],
        crown_y + drip_reach[1],
    );
    for (trees) |tree| {
        const crown = @Vector(2, f32){
            tree[0] + engine_shader_layout.tile_px,
            tree[1] + 3 * engine_shader_layout.tile_px,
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

pub fn spawn_embers(scene: Scene) void {
    const parts = scene.parts;
    const dark = scene.hour >= dusk_hour or scene.hour < dawn_hour;
    if (!dark or scene.tick % ember_every != 0) return;
    const flame = world_lantern.flame(scene.player, scene.inventory) orelse return;
    const velocity = [3]f32{ parts.range(-0.2, 0.2), 0, parts.range(0.25, 0.4) };
    const at = [2]f32{ flame.at[0] + parts.range(-1, 1), flame.foot };
    parts.emit(.ember, at, flame.foot - flame.at[1], velocity);
}

// every `every` ticks over its stacks, offset by the mob's index times `phase`; a spray drifts
// `drift`, rises (or sinks) in `rise`, starts at a share of the body's height in `z`; charge
// bursts instead; burning's flames are drawn (view/fight/status.zig)
const StatusParts = struct {
    status: fight_status.Kind,
    part: fx_particle_kind.Id,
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
    // the cut leg leaks oil low on the body
    .{
        .status = .hamstrung,
        .part = .oil,
        .every = status_leak_every,
        .phase = 4,
        .inset = 2,
        .z = .{ 0.1, 0.3 },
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
    parts: *fx_particle.Pool,
    mobs: *const EntityMobs,
    statuses: *const EntityStatus,
    tick: u32,
) void {
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const carrier = EntityStatus.Carrier.mob(i);
        for (status_parts) |rule| {
            const stacks: u32 = statuses.stacks(carrier, rule.status);
            if (stacks == 0 or (tick + i * rule.phase) % (rule.every / stacks) != 0) continue;
            const body = engine_fixed.box_to_float(mobs.body_of(i));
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
    feet: [4]i32,
    middle: @Vector(2, f32),
    dir: EngineSheetStrip.Dir,
    second: bool,
) @Vector(2, f32) {
    var side: f32 = if (second) 2 else -2;
    if (dir == .down) side = -side;
    const across = dir == .up or dir == .down;
    return .{
        middle[0] + (if (across) side else 0),
        @as(f32, @floatFromInt(feet[1] + feet[3] - 1)) + (if (across) 0 else side / 2),
    };
}
