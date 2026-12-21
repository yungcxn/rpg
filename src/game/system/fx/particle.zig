//! particle recipes: sprays and bursts off bodies, ground, cables and trees

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const half_tile = layout.tile_px / 2;
const ambience = @import("../../world/ambience.zig");
const game_fx_particle = @import("../../fx/particle.zig");
const combat = @import("../../fight/combat.zig");
const class = @import("../../fight/class.zig");
const Spray = @import("../../fx/Spray.zig");
const lantern = @import("../world/lantern.zig");
const Scene = @import("../Scene.zig");
const Player = @import("../../Player.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Clouds = @import("../../world/Clouds.zig");
const game_overworld = @import("../../overworld.zig");
const weather = @import("../../world/weather.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const engine_particle = @import("engine:particle.zig");
const layout = @import("engine:shader/layout.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const system_world_cloud = @import("../world/cloud.zig");
const Status = @import("../../entity/Status.zig");
const player_look = @import("../../player/look.zig");
const game_fight_status = @import("../../fight/status.zig");
const air = @import("../../world/air.zig");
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
// a wound drips this many ticks apart, a third of it with three
const status_wound_every = 36;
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

// the off helpers: a body's point `at` with its feet at `foot`, in subpixels
pub fn burst_off(
    parts: *game_fx_particle.Pool,
    kind: particle_kind.Id,
    at: @Vector(2, i32),
    foot: i32,
    count: usize,
    speed: f32,
) void {
    const height = fixed.float_of(foot - at[1]);
    parts.burst(kind, .{ at[0], foot + fixed.one }, height, count, speed, 1.2);
}

pub fn spray_off(
    parts: *game_fx_particle.Pool,
    kind: particle_kind.Id,
    at: @Vector(2, i32),
    foot: i32,
    from: @Vector(2, i32),
    count: usize,
) void {
    const height = fixed.float_of(foot - at[1]);
    const dir = fixed.angle_of(at - from);
    parts.spray(kind, .{ at[0], foot + fixed.one }, height, count, dir, 0.9, 1.1, 1.2);
}

/// the angle of a way in subpixels (radians, 0 = right, y down)
pub fn spark_off(
    parts: *game_fx_particle.Pool,
    at: @Vector(2, i32),
    foot: i32,
    from: @Vector(2, i32),
    count: usize,
) void {
    const touch = contact(at, foot, from);
    parts.emit(.glint, touch.ground, touch.z, .{ 0, 0, 0 });
    parts.spray(.spark, touch.ground, touch.z, count, touch.dir + std.math.pi, 1.3, 1.5, 1.7);
}

// where a blow from `from` meets a body at `at` with its feet at `foot`: the ground under the
// meeting point in subpixels, its height over it in px and the blow's angle
const Contact = struct { ground: @Vector(2, i32), z: f32, dir: f32 };

fn contact(at: @Vector(2, i32), foot: i32, from: @Vector(2, i32)) Contact {
    const dir = fixed.angle_of(from - at);
    const toward = @Vector(2, f32){ @cos(dir) * contact_px, @sin(dir) * contact_px / 2 };
    const meet = at + fixed.from_floats(toward);
    const ground = @Vector(2, i32){ meet[0], foot + 3 * fixed.one };
    return .{ .ground = ground, .z = fixed.float_of(foot - meet[1]), .dir = dir };
}

// with the bits its look throws (kb/design/weapons.txt blade levels)
pub fn blade_hit(scene: Scene, at: @Vector(2, i32), foot: i32, from: @Vector(2, i32)) void {
    const fighter = scene.player.fighter();
    if (!player_look.draws_own_blade(fighter)) return;
    const look = scene.skilltree.blade_gain(fighter);
    const touch = contact(at, foot, from);
    const ground = touch.ground;
    const height = touch.z;
    const parts = scene.parts;
    const weapon: u4 = @intCast(player_look.blade_class(scene.player));
    // Shepherd's Reach's heavy and heavy2 ring at every level (not its charged or late heavy):
    // the bell is what makes its target annoying
    const heavy = scene.player.move == .heavy or scene.player.move == .heavy2;
    const bell = fighter == .reach and heavy;
    const shown = if (bell) bell_look else look;
    game_fx_particle.blade_hit(parts, ground, height, weapon, shown, scene.player.dir == .left);
    const away = touch.dir + std.math.pi;
    for (hit_sprays.get(fighter)[@min(look, 2)]) |fan| {
        const toward = if (fan.up) std.math.pi / 2.0 else away;
        parts.spray(fan.kind, ground, height, fan.count, toward, fan.spread, fan.speed, fan.lift);
    }
}

/// each spurt from the spot on the body's outline it points out of, most away from the player
pub fn poison_spurts(
    parts: *game_fx_particle.Pool,
    mobs: *const Mobs,
    i: usize,
    from_at: @Vector(2, i32),
    level: u2,
) void {
    const body = mobs.body_of(i);
    const half_width = @as(f32, @floatFromInt(body[2])) / 2;
    const tall: f32 = @floatFromInt(body[3]);
    const across = fixed.middle(body)[0];
    const foot_middle = @Vector(2, i32){ across, fixed.from_px(.{ 0, body[1] + body[3] })[1] };
    const away = fixed.angle_of(foot_middle - from_at);
    for (0..spurts[level]) |_| {
        const fan: f32 = if (parts.chance(spurt_anywhere)) std.math.pi else spurt_fan;
        const dir = away + parts.range(-fan, fan);
        const at = foot_middle + fixed.from_floats(.{ @cos(dir) * half_width, 0 });
        const height = parts.range(tall * spurt_z[0], tall * spurt_z[1]);
        const speed = parts.range(spurt_speed[0], spurt_speed[1]);
        const up = parts.range(spurt_up[0], spurt_up[1]);
        parts.fling(.poison_spurt, at, height, spurt_drops, dir, speed, spurt_tail, up);
    }
}

/// per weapon, per blade look (0, 1, 2 and up) the bits its hit throws (its fight file's
/// `hit_sprays`, kb/design/weapons.txt blade levels); one without its own blade art throws none
const hit_sprays = blk: {
    var table: std.enums.EnumArray(combat.Weapon, [3][]const Spray) = undefined;
    for (std.enums.values(combat.Weapon)) |weapon| {
        table.set(weapon, class.files.get(weapon).hit_sprays);
    }
    break :blk table;
};

// Reach level whose hit is the bell's ring rolling out
const bell_look = 1;

pub fn kick_up_ground(
    parts: *game_fx_particle.Pool,
    wetness: u16,
    at: @Vector(2, i32),
    dir: f32,
    spread: f32,
    count: usize,
) void {
    const tile = game_overworld.tile_index(fixed.px(at));
    const round = spread >= std.math.pi;
    const lead: f32 = if (round) 0 else heel_px;
    const heel = at + fixed.from_floats(.{ @cos(dir) * lead, @sin(dir) * lead / 2 });
    if (game_overworld.built.shallow[tile]) {
        return parts.spray(.drop, heel, 1, count + 4, dir, spread + 0.9, 0.7, 1.8);
    }
    const under = game_overworld.built.surface[tile];
    if (under == .wood) return;
    if (wetness > weather.wet_ground) {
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
    parts: *game_fx_particle.Pool,
    wetness: u16,
    at: @Vector(2, i32),
    motes: usize,
    speed: f32,
) void {
    const tile = game_overworld.tile_index(fixed.px(at));
    if (game_overworld.built.shallow[tile] or wetness > weather.wet_ground) return;
    for (0..motes) |i| {
        const turn = @as(f32, @floatFromInt(i)) * std.math.tau / @as(f32, @floatFromInt(motes));
        const out = [2]f32{ @cos(turn) * speed, @sin(turn) * speed * engine_particle.view_squash };
        parts.emit(.dust, at, 0, .{ out[0], out[1], 0 });
    }
}

pub fn behind_roll(player: *const Player) f32 {
    const still = @reduce(.And, player.roll_vel == @Vector(2, i32){ 0, 0 });
    if (still) return player.dir.angle() + std.math.pi;
    return fixed.angle_of(-player.roll_vel);
}

pub fn graze(scene: Scene, box: [4]i32) void {
    const at = fixed.middle(box);
    const tile = game_overworld.tile_index(fixed.px(at));
    if (scene.solid[tile] or game_overworld.built.shallow[tile]) return;
    const out = scene.player.dir.angle();
    if (scene.player.shape().digs) {
        scene.parts.spray(.clod, at, 1, 3, out, 0.8, 0.7, 1.1);
        kick_up_ground(scene.parts, scene.vitals.wetness, at, out, 0.8, 2);
        return;
    }
    if (game_overworld.built.surface[tile] != .grass) return;
    scene.parts.spray(.blade, at, 2, 3, out, 1.2, 0.5, 1.1);
}

pub fn bush_bits(parts: *game_fx_particle.Pool, spot: @Vector(2, i32)) void {
    const corner = fixed.from_px(spot);
    const foot = corner[1] + (layout.tile_px - 1) * fixed.one;
    const at = corner + fixed.from_px(.{ half_tile, 9 });
    burst_off(parts, .leaf, at, foot, 6, 1);
    burst_off(parts, .blade, at, foot, 4, 0.7);
}

pub fn spawn_cable_sparks(
    parts: *game_fx_particle.Pool,
    cloud_cover: *Clouds,
    player_at: @Vector(2, f32),
    tick: u32,
) void {
    if (!ambience.cable_spark(tick)) return;
    for (game_overworld.built.buzz) |buzz| {
        if (!close_by(buzz, player_at, drip_reach)) continue;
        const end = buzz + cable_end;
        const spot = fixed.from_floats(end);
        parts.emit(.arc, spot, arc_z, .{ 0, 0, 0 });
        parts.burst(.zap, spot, arc_z, 4 + parts.rand() % (zap_extra + 1), 1, 2.3);
        system_world_cloud.puff(cloud_cover, .smoke, end, system_world_cloud.arc_smoke);
    }
}

/// as `wet` as the rain or the player
pub fn spawn_drips(parts: *game_fx_particle.Pool, player_at: @Vector(2, f32), wet: f32) void {
    if (wet <= 0) return;
    const crown_y = player_at[1] - 3 * layout.tile_px;
    const trees = air.trees_between(
        game_overworld.built.trees,
        crown_y - drip_reach[1],
        crown_y + drip_reach[1],
    );
    for (trees) |tree| {
        const crown = @Vector(2, f32){
            tree[0] + layout.tile_px,
            tree[1] + 3 * layout.tile_px,
        };
        if (!close_by(crown, player_at, drip_reach)) continue;
        if (parts.range(0, 1) > wet * drip_rate) continue;
        const rim = if (parts.chance(2)) crown_rim_left else crown_rim_right;
        const edge = parts.range(rim[0], rim[1]);
        const at: @Vector(2, f32) = .{
            tree[0] + edge,
            tree[1] + parts.range(crown_drip_rows[0], crown_drip_rows[1]),
        };
        parts.emit(.drip, fixed.from_floats(at), at[1] - tree[1] - crown_bottom, .{ 0, 0, 0 });
    }
}

pub fn spawn_embers(scene: Scene) void {
    const parts = scene.parts;
    const dark = scene.hour >= dusk_hour or scene.hour < dawn_hour;
    if (!dark or scene.tick % ember_every != 0) return;
    const flame = lantern.flame(scene.player, scene.inventory, scene.lamp) orelse return;
    const velocity = [3]f32{ parts.range(-0.2, 0.2), 0, parts.range(0.25, 0.4) };
    const at = fixed.from_floats(.{ flame.at[0] + parts.range(-1, 1), flame.foot });
    parts.emit(.ember, at, flame.foot - flame.at[1], velocity);
}

// every `every` ticks over its stacks, offset by the mob's index times `phase`; a spray drifts
// `drift`, rises (or sinks) in `rise`, starts at a share of the body's height in `z`; charge
// bursts instead; burning's flames are drawn (view/fight/status.zig); no part: the mob's own
// bleed drips (its row's `bleeds`)
const StatusParts = struct {
    status: game_fight_status.Kind,
    part: ?particle_kind.Id,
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
    // the rake's wounds drip what the body bleeds, faster the more cuts
    .{
        .status = .wound,
        .part = null,
        .every = status_wound_every,
        .phase = 6,
        .inset = 3,
        .z = .{ 0.35, 0.65 },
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
    parts: *game_fx_particle.Pool,
    mobs: *const Mobs,
    statuses: *const Status,
    tick: u32,
) void {
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const carrier = Status.Carrier.mob(i);
        for (status_parts) |rule| {
            const stacks: u32 = statuses.stacks(carrier, rule.status);
            if (stacks == 0 or (tick + i * rule.phase) % (rule.every / stacks) != 0) continue;
            const body = mobs.body_of(i);
            const wide: f32 = @floatFromInt(body[2]);
            const tall: f32 = @floatFromInt(body[3]);
            const across = parts.range(rule.inset, wide - rule.inset);
            const base = fixed.from_px(.{ body[0], body[1] + body[3] });
            const at = base + fixed.from_floats(.{ across, 0 });
            const part = rule.part orelse particle_kind.bled.get(mobs.row(i).bleeds).drip;
            if (rule.burst) {
                const height = parts.range(tall * rule.z[0], tall * rule.z[1]);
                parts.burst(part, at, height, 2, 0.6, 1.0);
                continue;
            }
            const drift = parts.range(-rule.drift, rule.drift);
            const rise: f32 = if (rule.rise) |up| parts.range(up[0], up[1]) else 0;
            const velocity = [3]f32{ drift, 0, if (rule.sinks) -rise else rise };
            const height = parts.range(tall * rule.z[0], tall * rule.z[1]);
            parts.emit(part, at, height, velocity);
        }
    }
}

fn close_by(point: @Vector(2, f32), center: @Vector(2, f32), box: @Vector(2, f32)) bool {
    return @abs(point[0] - center[0]) < box[0] and @abs(point[1] - center[1]) < box[1];
}

/// where a footfall's dust kicks up, in subpixels: beside the foot that lands, mirrored walking
/// down; `middle` the feet's middle
pub fn dust_at(
    feet: [4]i32,
    middle: @Vector(2, i32),
    dir: SheetStrip.Dir,
    second: bool,
) @Vector(2, i32) {
    var side: i32 = if (second) 2 * fixed.one else -2 * fixed.one;
    if (dir == .down) side = -side;
    const across = dir == .up or dir == .down;
    return .{
        middle[0] + (if (across) side else 0),
        (feet[1] + feet[3] - 1) * fixed.one + (if (across) 0 else @divExact(side, 2)),
    };
}
