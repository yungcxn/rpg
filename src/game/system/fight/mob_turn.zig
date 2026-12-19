//! the mobs' turn: their sounds, steam, bangs and tripod beams over the game state

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const audio_sfx = @import("../../audio/sfx.zig");
const EntityMobs = @import("../../entity/Mobs.zig");
const entity_mob_cue = @import("../../entity/mob/cue.zig");
const entity_mob_tripod = @import("../../entity/mob/tripod.zig");
const overworld = @import("../../overworld.zig");
const Scene = @import("../Scene.zig");
const hurt = @import("hurt.zig");
const fx_particle = @import("../fx/particle.zig");
const grip = @import("grip.zig");
const card_worn = @import("../card/worn.zig");
const entity_mob_special = @import("../../entity/mob/special.zig");
const hit = @import("hit.zig");
const Annoy = @import("Annoy.zig");
const ItemUses = @import("../../item/Uses.zig");
const world_use = @import("../world/use.zig");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const EngineRng = @import("engine:Rng.zig");
const EngineBresenham = @import("engine:Bresenham.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const world_grid = @import("../../world/grid.zig");
const entity_mob_kind = @import("../../entity/mob/kind.zig");
const EntityStatus = @import("../../entity/Status.zig");
const entity_mob = @import("../../entity/mob.zig");
const EntityMobReel = @import("../../entity/mob/Reel.zig");
const world_cloud = @import("../world/cloud.zig");
const recipe = @import("recipe");

// the tick rolls' salts, a mob or a step apart below the next
const crackle_salt = 0x100;
const parry_salt = 0x180;
const banger_from = 6;
const banger_until = 20;
const banger_mouth_px: f32 = 10;
const banger_mouth_z: f32 = 20;
const banger_dust_speed: f32 = 4.5;
const banger_front_rings = 3;
const banger_front_rays = 5;
const tripod_dust_px = 16;
const tripod_chest = 12;
const roll_dust_ticks = 3;
const roll_glint_ticks = 6;
const blind_spark_ticks = 12;
const lamp_z: f32 = 10;
const stray_dots = 12;
const crab_roll = entity_mob_kind.table.get(.crab).freewheel.?;

/// each awake mob acts, then its blows land; `solid` the walls as the mobs meet them
/// (weapon/Hedgecutter.zig fenced)
pub fn step(scene: Scene, solid: *const world_grid.Tiles.Solid) void {
    const player_at = scene.player.feet_middle();
    const hour = scene.hour;
    scene.mobs.quiet = hour < banger_from or hour >= banger_until;
    scene.mobs.track(player_at);
    const view = [2]i32{ engine_shader_layout.max_view[0], engine_shader_layout.max_view[1] };
    scene.mobs.awake_band = .of_view(
        overworld.camera(engine_fixed.px(player_at), view),
        view,
        entity_mob.band_padding_px,
    );
    const cover = &overworld.baked.cover;
    const annoy = Annoy.gather(scene);
    for (0..scene.mobs.n) |i| {
        if (scene.mobs.asleep(i)) {
            scene.mobs.rest(i);
            scene.statuses.clear(EntityStatus.Carrier.mob(i));
            continue;
        }
        if (!scene.statuses.acts(EntityStatus.Carrier.mob(i))) continue;
        if (limps(scene, i)) continue;
        const winding = scene.mobs.state[i] == .windup;
        const aim = annoy.aim(scene, i, player_at);
        const event = scene.mobs.update(
            i,
            Annoy.point(scene, aim, player_at),
            scene.tick,
            solid,
            cover,
        );
        if (winding and scene.mobs.state[i] != .windup)
            _ = scene.statuses.spend(EntityStatus.Carrier.mob(i), .hamstrung);
        const attacks = if (event) |fired| attack_events.contains(fired) else false;
        if (attacks and misfire(scene, i, event.?)) continue;
        voice(scene, i, event, player_at);
        steam(scene, i);
        huff(scene, i);
        special_effects(scene, i, event);
        if (scene.mobs.row(i).beam != null) tripod_tick(scene, i, event);
        if (body_blows(scene, i, player_at)) continue;
        if (scene.mobs.lunging(i)) lunge(scene, i, aim);
    }
    poison(scene);
    burn(scene);
}

// fading with distance unless its kind rings at full; a bang's blast
fn voice(
    scene: Scene,
    i: usize,
    event: ?entity_mob.Event,
    player_at: @Vector(2, i32),
) void {
    if (entity_mob_cue.mob_sound(scene.mobs, i, event, scene.tick + 1)) |heard| {
        const offset = engine_fixed.to_float(scene.mobs.middle(i) - player_at);
        const falls = scene.mobs.row(i).sound_falls_off;
        const gain =
            if (falls) audio_sfx.gain_of(engine_vecmath.len(offset)) else EngineAudioMixer.full;
        if (gain > 0) {
            scene.sounds.put(heard.sound, gain, audio_sfx.pan_of(offset[0]), heard.pitch);
        }
        if (event) |fired| if (fired == .bang or fired == .ring) blast(scene, i, fired == .ring);
    }
}

// a crab rolling into the player or a banger's bang over it: true when its turn ends here
fn body_blows(scene: Scene, i: usize, player_at: @Vector(2, i32)) bool {
    if (scene.mobs.state[i] == .roll) {
        if (!engine_fixed.overlaps(scene.mobs.body_of(i), scene.player.feet())) return true;
        if (!hurt.allowed(scene)) return true;
        hurt.by_mob(scene, crab_roll.hit_harm, scene.mobs.middle(i));
        const recover = scene.mobs.row(i).guard.?.then.recover;
        entity_mob_special.rolled_into(scene.mobs, i, recover);
        return true;
    }
    if (scene.mobs.state[i] == .bang and scene.mobs.in_blast(i, player_at)) {
        if (!hurt.allowed(scene)) return true;
        hurt.by_mob(scene, scene.mobs.row(i).blast.?.harm, scene.mobs.middle(i));
        return true;
    }
    return false;
}

// mob i's lunge lands on what it aims at: another mob, the bait, or the player (parried,
// gripped by a decoy's post, or hit)
fn lunge(scene: Scene, i: usize, aim: Annoy.Aim) void {
    switch (aim) {
        .mob => |j| {
            if (!meets(scene, i, scene.mobs.middle(j), scene.mobs.body_of(j))) return;
            const harm = scene.mobs.strike(i).harm;
            hit.mob_blow(scene, j, harm, scene.mobs.middle(i), mob_blow_sparks);
            scene.play_at(.mob_clash, scene.mobs.middle(j)[0]);
            scene.mobs.landed(i);
            return;
        },
        .bait => {
            const uses = scene.uses;
            if (!meets(scene, i, Annoy.bait_at(scene), ItemUses.bait_box(uses))) return;
            world_use.swatted(scene);
            scene.mobs.landed(i);
            return;
        },
        .player, .away => {},
    }
    if (!meets(scene, i, scene.player.feet_middle(), scene.player.feet())) return;
    if (scene.player.parrying() and scene.mobs.strike(i).parry) {
        const middle = scene.mobs.middle(i);
        scene.mobs.parried(i, scene.player.feet_middle());
        card_worn.parried(scene, i);
        scene.player.set_mode(.idle);
        const shown = engine_fixed.to_float(middle);
        const dy: f32 = @floatFromInt(scene.mobs.row(i).feet_dy);
        scene.parts.burst(.spark, .{ shown[0], shown[1] + dy + 1 }, dy, 12, 1.8, 1.4);
        parry_sound(scene, middle[0]);
        scene.juice.hit_stop = parry_stop_ticks;
        scene.juice.shake = hit.shake_ticks;
        scene.juice.impact = hit.impact_ticks;
        return;
    }
    if (!hurt.allowed(scene)) return;
    if (scene.mobs.row(i).decoy != null) {
        grip.grab(scene, i);
        return;
    }
    hurt.by_mob(scene, scene.mobs.strike(i).harm, scene.mobs.middle(i));
    scene.mobs.landed(i);
}

const mob_blow_sparks = 6;

// an annoying mob fumes
fn huff(scene: Scene, i: usize) void {
    const stacks = scene.statuses.stacks(EntityStatus.Carrier.mob(i), .annoying);
    if (stacks == 0 or scene.tick % huff_every[stacks] != 0) return;
    const mobs = scene.mobs;
    const feet = engine_fixed.to_float(.{ mobs.middle(i)[0], mobs.foot_y(i) });
    const top = @as(f32, @floatFromInt(mobs.row(i).body[3])) + huff_over;
    const parts = scene.parts;
    for ([_]f32{ -1, 1 }) |side| for (0..huff_puffs) |_| {
        const at = @Vector(2, f32){ feet[0] + side * huff_apart + parts.range(-1, 1), feet[1] };
        const velocity = [3]f32{
            side * parts.range(0.25, 0.5),
            parts.range(-0.05, 0.05),
            parts.range(0.4, 0.65),
        };
        parts.emit(.huff, at, top + parts.range(-1, 1), velocity);
    };
}

const huff_every = [_]u32{ 0, 48, 32, 20 };
const huff_apart = 3;
const huff_puffs = 3;
const huff_over = 2;

// mob i's blow under way meets a thing at `at`, `box` its body: a kite's wire sweeping
// through the point, any other's strike box on the body
fn meets(scene: Scene, i: usize, at: @Vector(2, i32), box: [4]i32) bool {
    if (scene.mobs.row(i).winding) return EntityMobReel.sweeps(scene.mobs, i, at);
    return engine_fixed.overlaps(scene.mobs.strike_box(i), box);
}

// a hamstrung mob winds up at a share of its pace (entity/Status.zig limp_stretch): it skips
// the other ticks; the stack is spent as the wind up ends
fn limps(scene: Scene, i: usize) bool {
    if (scene.mobs.state[i] != .windup) return false;
    if (scene.statuses.stacks(EntityStatus.Carrier.mob(i), .hamstrung) == 0) return false;
    return scene.tick % EntityStatus.limp_stretch != 0;
}

// the events that start an attack a gunked mob misfires
const attack_events: std.EnumSet(entity_mob.Event) = .initMany(&.{ .lunge, .bang, .burst });

// a gunked mob's attack misfires as it starts (a lunge, a bang, a tripod's beam): it stalls in
// sparks and its own blow lands on itself, a share by the stacks it held (entity/Status.zig
// misfire_percent); one stack spent
fn misfire(scene: Scene, i: usize, fired: entity_mob.Event) bool {
    const held = scene.statuses.spend(EntityStatus.Carrier.mob(i), .gunk);
    if (held == 0) return false;
    const shares = EntityStatus.misfire_percent;
    const share: u32 = shares[@min(held, shares.len - 1)];
    const blow = if (fired == .burst) scene.mobs.row(i).beam.?.harm else scene.mobs.strike(i).harm;
    scene.mobs.stall(i);
    const middle = scene.mobs.middle(i);
    const shown = engine_fixed.to_float(middle);
    const dy: f32 = @floatFromInt(scene.mobs.row(i).feet_dy);
    scene.parts.burst(.spark, .{ shown[0], shown[1] + dy }, dy, 8, 1.4, 1.2);
    scene.play_at(.gunk_misfire, middle[0]);
    _ = hit.drain(scene, i, @intCast((blow * share + 50) / 100), .gunk);
    return true;
}

// the poison drains each mob by how far it moved this tick, steps and knocks alike; one
// drained to nothing falls as a blow would fell it
fn poison(scene: Scene) void {
    for (0..scene.mobs.n) |i| {
        const hp = scene.statuses.drain(EntityStatus.Carrier.mob(i), scene.mobs.middle(i));
        if (hp == 0) continue;
        scene.play_at(.sap_drip, scene.mobs.middle(i)[0]);
        _ = hit.drain(scene, i, hp, .poison);
    }
}

// a crackle at no fixed beat; one burnt to nothing falls as a blow would fell it
fn burn(scene: Scene) void {
    for (0..scene.mobs.n) |i| {
        const carrier = EntityStatus.Carrier.mob(i);
        const hp = scene.statuses.burn(carrier);
        if (scene.statuses.stacks(carrier, .burn) == 0 or !scene.mobs.alive(i)) continue;
        const roll = EngineRng.hash(scene.tick, crackle_salt +% @as(u32, @intCast(i)));
        if (roll % crackle_every == 0) {
            scene.play_at(.burn_crackle, scene.mobs.middle(i)[0]);
        }
        _ = hit.drain(scene, i, hp, .burn);
    }
}

const crackle_every = 12;

fn special_effects(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    const middle = engine_fixed.to_float(mobs.middle(i));
    const foot = engine_fixed.float_of(mobs.foot_y(i));
    const parts = scene.parts;
    if (event) |fired| switch (fired) {
        .brake => parts.burst(.dust, .{ middle[0], foot + 1 }, 1, 8, 1.2, 0.2),
        .blind => parts.burst(.zap, .{ middle[0], foot }, lamp_z, 5, 1.2, 1.4),
        .slam, .bump => bumped(scene, i, fired == .bump),
        else => {},
    };
    if (mobs.state[i] == .blind and mobs.timer[i] % blind_spark_ticks == 0) {
        parts.burst(.spark, .{ middle[0], foot }, lamp_z, 2, 0.8, 0.6);
    }
    if (mobs.state[i] == .roll) {
        const aim = engine_fixed.to_float(mobs.aim[i]);
        const back = @Vector(2, f32){ -aim[0] * 0.2, -aim[1] * 0.15 };
        const trail = [3]f32{ back[0], back[1], 0.1 };
        if (scene.tick % roll_dust_ticks == 0) parts.emit(.dust, .{ middle[0], foot }, 1, trail);
        if (scene.tick % roll_glint_ticks == 0) {
            parts.emit(.glint, .{ middle[0], foot }, 8, .{ 0, 0, 0 });
        }
    }
    if (mobs.row(i).shed != null and scene.tick % entity_mob_special.stray_dot_ticks == 0) {
        if (mobs.herd.nearest_stray(mobs, i) == null) return;
        const ring = engine_fixed.float_of(entity_mob_kind.table.getPtrConst(.grazer).lawn.?.herd);
        const home = engine_fixed.to_float(mobs.home_middle(i));
        const dot: f32 =
            @floatFromInt(scene.tick / entity_mob_special.stray_dot_ticks % stray_dots);
        const angle = dot * std.math.tau / stray_dots;
        const at = @Vector(2, f32){ home[0] + @cos(angle) * ring, home[1] + @sin(angle) * ring };
        parts.emit(.speck, at, 1, .{ 0, 0, 0 });
    }
}

pub fn bumped(scene: Scene, i: usize, partner: bool) void {
    const mobs = scene.mobs;
    const middle = mobs.middle(i);
    const foot = mobs.foot_y(i);
    fx_particle.spark_off(scene.parts, middle, foot, middle, 6);
    const dust = engine_fixed.to_float(.{ middle[0], foot + engine_fixed.one });
    scene.parts.burst(.dust, dust, 1, 6, 1.0, 0.3);
    scene.juice.shake = hit.shake_ticks;
    if (mobs.state[i] == .down) fx_particle.burst_off(scene.parts, .scrap, middle, foot, 8, 1.4);
    if (!partner or mobs.bump[i] == EntityMobs.no_bump) return;
    const j = mobs.bump[i];
    const at = mobs.middle(j);
    const at_foot = mobs.foot_y(j);
    fx_particle.spark_off(scene.parts, at, at_foot, middle, 6);
    if (mobs.state[j] == .down) {
        fx_particle.burst_off(scene.parts, .scrap, at, at_foot, 8, 1.4);
        scene.play_at(.mob_down, at[0]);
    }
}

pub fn blast(scene: Scene, i: usize, ring: bool) void {
    const mobs = scene.mobs;
    const rule = mobs.row(i).blast.?;
    const middle_at = mobs.middle(i);
    const harm = if (ring) rule.ring_harm else rule.harm;
    for (0..mobs.n) |j| {
        if (j == i or !mobs.alive(j)) continue;
        const at = mobs.middle(j);
        const caught = if (ring) mobs.in_ring(i, at) else mobs.in_blast(i, at);
        if (!caught) continue;
        hit.mob_blow(scene, j, harm, middle_at, mob_blow_sparks);
    }
    const middle = engine_fixed.to_float(middle_at);
    const foot = engine_fixed.float_of(mobs.foot_y(i));
    scene.juice.shake = hit.shake_ticks;
    if (ring) {
        scene.parts.burst(.dust, .{ middle[0], foot }, 1, 18, banger_dust_speed / 2, 0.3);
        scene.parts.burst(.zap, .{ middle[0], foot }, banger_mouth_z / 2, 10, 1.6, 1.4);
        const in_ring = mobs.in_ring(i, scene.player.feet_middle());
        if (in_ring and hurt.allowed(scene)) hurt.by_mob(scene, harm, middle_at);
        return;
    }
    const cone = engine_fixed.to_float(mobs.blasters.cone(i));
    const dir = std.math.atan2(cone[1], cone[0]);
    const half_cone_angle: f32 = std.math.pi / 4.0;
    const mouth = @Vector(2, f32){
        middle[0] + cone[0] * banger_mouth_px,
        foot + cone[1] * banger_mouth_px,
    };
    scene.parts.spray(.dust, mouth, 1, 8, dir, half_cone_angle, banger_dust_speed, 0.2);
    for (1..banger_front_rings + 1) |k| for (0..banger_front_rays) |j| {
        const out = engine_fixed.float_of(rule.depth) * @as(f32, @floatFromInt(k)) /
            banger_front_rings;
        const spread = @as(f32, @floatFromInt(j)) / (banger_front_rays - 1) * 2 - 1;
        const angle = dir + spread * half_cone_angle;
        const at = @Vector(2, f32){ middle[0] + @cos(angle) * out, foot + @sin(angle) * out * 0.6 };
        scene.parts.emit(.dust, at, 1, .{ @cos(angle) * 0.8, @sin(angle) * 0.5, 0.15 });
    };
    scene.parts.spray(.zap, mouth, banger_mouth_z, 10, dir, half_cone_angle * 0.5, 2.4, 0.6);
    scene.parts.burst(.arc, mouth, banger_mouth_z, 2, 0.2, 0);
    scene.hush.start(middle);
    world_cloud.bang(scene, i);
}

pub fn tripod_tick(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    const feet = engine_fixed.to_float(mobs.feet(i));
    const parts = scene.parts;
    if (event == .plant) for (entity_mob_tripod.feet_px) |offset| {
        parts.burst(.dust, feet + offset, 1, 2, 0.35, 0.15);
    };
    if (entity_mob_tripod.stepped(mobs, i, scene.tick + 1)) |leg| {
        const offset = entity_mob_tripod.feet_px[leg];
        parts.burst(.dust, feet + offset, 1, 1, 0.3, 0.1);
    }
    const lens = entity_mob_tripod.lens_at(mobs, i);
    const height = feet[1] - lens[1];
    const smoking =
        mobs.state[i] == .cool and mobs.timer[i] > entity_mob_tripod.beam.cool / 3 and
        scene.tick % 5 == 0;
    if (smoking) {
        const velocity = [3]f32{ parts.range(-0.1, 0.1), 0, parts.range(0.15, 0.3) };
        parts.emit(.dust, .{ lens[0] + parts.range(-3, 3), feet[1] }, height + 4, velocity);
        world_cloud.puff(scene.clouds, .smoke, .{ lens[0], feet[1] }, world_cloud.lens_smoke);
    }
    if (mobs.state[i] != .burst) return;
    if (!mobs.tripods.of(i).spent) tripod_hit(scene, i);
    if (event != .burst) return;
    const line = mobs.beam_line(i, &overworld.baked.cover);
    const from: @Vector(2, f32) = @floatFromInt(@as(@Vector(2, i32), line[0]));
    const to: @Vector(2, f32) = @floatFromInt(@as(@Vector(2, i32), line[1]));
    const delta = to - from;
    const len = engine_vecmath.len(delta);
    var along: f32 = tripod_dust_px;
    while (along < len) : (along += tripod_dust_px) {
        const at = from + delta * @as(@Vector(2, f32), @splat(along / len));
        parts.emit(.dust, at, 1, .{ delta[0] / len * 0.3, delta[1] / len * 0.2, 0.12 });
    }
    parts.burst(.spark, to, 2, 10, 1.6, 1.2);
    parts.burst(.zap, .{ feet[0], feet[1] }, height, 6, 1.2, 0.4);
    scene.juice.shake = hit.shake_ticks;
}

// the beam walks its line px by px: the first live mob body or the player (a little wider)
// it meets takes the blow, a mob before the player on the same px; the beam then ends there
fn tripod_hit(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const line = mobs.beam_line(i, &overworld.baked.cover);
    const ends = [2]@Vector(2, i32){ line[0], line[1] };
    const lo = @min(ends[0], ends[1]);
    const hi = @max(ends[0], ends[1]);
    const line_box = [4]i32{ lo[0], lo[1], hi[0] - lo[0] + 1, hi[1] - lo[1] + 1 };
    var near: [entity_mob.max]u8 = undefined;
    var near_n: usize = 0;
    for (0..mobs.n) |j| {
        if (j == i or !mobs.alive(j)) continue;
        if (!engine_fixed.overlaps(mobs.body_of(j), line_box)) continue;
        near[near_n] = @intCast(j);
        near_n += 1;
    }
    const feet = scene.player.feet();
    const grown = [4]i32{ feet[0] - 2, feet[1] - 2, feet[2] + 4, feet[3] + 4 };
    const player_near = hurt.allowed(scene) and engine_fixed.overlaps(grown, line_box);
    if (near_n == 0 and !player_near) return;

    var line_px: EngineBresenham = .init(line[0], line[1]);
    const Struck = struct { mob: ?usize, at: [2]i32 };
    const struck: Struck = walk: while (line_px.next()) |point| {
        const dot = [4]i32{ point[0], point[1], 1, 1 };
        for (near[0..near_n]) |j| {
            const on_mob = engine_fixed.overlaps(mobs.body_of(j), dot);
            if (on_mob) break :walk .{ .mob = j, .at = point };
        }
        const on_player = player_near and engine_fixed.overlaps(grown, dot);
        if (on_player) break :walk .{ .mob = null, .at = point };
    } else return;
    mobs.tripods.at(i).beam = engine_fixed.from_px(struck.at);
    mobs.tripods.at(i).spent = true;
    if (struck.mob) |j| {
        hit.mob_blow(scene, j, entity_mob_tripod.beam.harm, mobs.feet(i), beam_sparks);
        return;
    }
    const player_at = scene.player.feet_middle();
    scene.parts.burst(.spark, engine_fixed.to_float(player_at), tripod_chest, 8, 1.4, 1);
    const way = engine_fixed.unit_or(@as(@Vector(2, i32), line[1]) - line[0], .{ 0, 0 });
    hurt.by_mob(scene, entity_mob_tripod.beam.harm, player_at - way);
}

const beam_sparks = 8;
const parry_stop_ticks = 5;

/// a landed parry's ring and its body, ting, blend or shwing by the tick, at a wandered pitch
pub const parry_rings = [_][2]recipe.Id{
    .{ .parry_ting, .parry_ting_body },
    .{ .parry_blend, .parry_blend_body },
    .{ .parry_shwing, .parry_shwing_body },
};

fn parry_ring(tick: u32) usize {
    return EngineRng.hash(tick, parry_salt) % parry_rings.len;
}

test "a landed parry rings each of its three sounds within a few parries" {
    var seen: [parry_rings.len]bool = @splat(false);
    for (0..16) |tick| seen[parry_ring(@intCast(tick))] = true;
    for (seen) |rang| try std.testing.expect(rang);
}

fn parry_sound(scene: Scene, x: i32) void {
    const pick = parry_rings[parry_ring(scene.tick)];
    const pan = scene.pan_at(x);
    const pitch = scene.wander(Scene.hit_wander);
    for (pick) |sound| scene.put(sound, EngineAudioMixer.full, pan, pitch);
}

pub fn steam(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const rule = mobs.row(i).blast orelse return;
    const every: u32 = switch (mobs.state[i]) {
        .hiss => if (mobs.timer[i] <= rule.hiss / 3) 3 else 8,
        .vent => 8,
        .down => if (mobs.timer[i] > 0) 3 else return,
        else => return,
    };
    if (scene.tick % every != 0) return;
    const middle = engine_fixed.to_float(mobs.middle(i));
    const face = engine_fixed.to_float(mobs.blasters.cone(i));
    const way = if (mobs.state[i] == .vent) @Vector(2, f32){ -face[0], -face[1] } else face;
    const out: f32 = if (mobs.state[i] == .down) 0 else banger_mouth_px;
    const at = @Vector(2, f32){
        middle[0] + way[0] * out,
        middle[1] + @as(f32, @floatFromInt(mobs.row(i).feet_dy)) + way[1] * out,
    };
    const parts = scene.parts;
    const velocity = [3]f32{
        way[0] * 0.4 + parts.range(-0.2, 0.2),
        way[1] * 0.3,
        parts.range(0.1, 0.3),
    };
    parts.emit(.dust, at, banger_mouth_z, velocity);
    world_cloud.puff(scene.clouds, .mist, at, world_cloud.steam_puff);
}
