//! the mobs' turn: their sounds, steam, bangs and tripod beams over the game state

const std = @import("std");
const sfx = @import("../../audio/sfx.zig");
const Mobs = @import("../../entities/Mobs.zig");
const mob_cues = @import("../../entities/mobs/cues.zig");
const tripod = @import("../../entities/mobs/tripod.zig");
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const particles = @import("../fx/particles.zig");
const Grip = @import("Grip.zig");
const mob_specials = @import("../../entities/mobs/specials.zig");
const hits = @import("hits.zig");
const Annoy = @import("Annoy.zig");
const Uses = @import("../world/Uses.zig");
const engine = @import("engine");
const grid = @import("../../world/overworld/grid.zig");
const mob_kinds = @import("../../entities/mobs/kinds.zig");
const Status = @import("Status.zig");
const mob_types = @import("../../entities/mobs/types.zig");
const Worn = @import("../cards/Worn.zig");
const Reel = @import("../../entities/mobs/Reel.zig");
const clouds = @import("../world/clouds.zig");
const game_sound = @import("../audio/sound.zig");
const recipes = @import("recipes");
const player_sounds = @import("../audio/player_sounds.zig");

// the tick rolls' salts, a mob or a step apart below the next
const crackle_salt = 0x100;
const parry_salt = 0x180;
const banger_from = 6;
const banger_until = 20;
pub const banger_mouth_px: f32 = 10;
pub const banger_mouth_z: f32 = 20;
pub const banger_dust_speed: f32 = 4.5;
const banger_front_rings = 3;
const banger_front_rays = 5;
pub const banger_blast = mob_kinds.table.get(.banger).blast.?;
const tripod_dust_px = 16;
const tripod_chest = 12;
const roll_dust_ticks = 3;
const roll_glint_ticks = 6;
const blind_spark_ticks = 12;
pub const lamp_z: f32 = 10;
const stray_dots = 12;
const crab_roll = mob_kinds.table.get(.crab).freewheel.?;

/// the mobs' turn: each awake one acts, sounds, sheds its kind's effects, then its blows land
pub fn step(game: *Game) void {
    const me = game.player.feet_middle();
    const h = game.hour();
    game.mobs.quiet = h < banger_from or h >= banger_until;
    game.mobs.track(me);
    const view = @Vector(2, f32){ engine.layout.max_view[0], engine.layout.max_view[1] };
    game.mobs.band = .of_view(overworld.camera(me, view), view, Mobs.band_padding_px);
    var fenced: grid.Tiles.Solid = undefined;
    const solid = if (game.hedge.holding()) blk: {
        fenced = game.solid;
        game.hedge.fence(&fenced);
        break :blk &fenced;
    } else &game.solid;
    const annoy = Annoy.gather(game);
    for (0..game.mobs.n) |i| {
        if (game.mobs.asleep(i)) {
            game.mobs.rest(i);
            game.statuses.clear(Status.Carrier.mob(i));
            continue;
        }
        if (!game.statuses.acts(Status.Carrier.mob(i))) continue;
        const aim = annoy.aim(game, i, me);
        const e = game.mobs.update(i, Annoy.point(game, aim, me), game.tick, solid);
        const attacks = if (e) |ev| ev == .lunge or ev == .bang else false;
        if (attacks and misfire(game, i)) continue;
        voice(game, i, e, me);
        steam(game, i);
        huff(game, i);
        special_effects(game, i, e);
        if (game.mobs.kind[i] == .tripod) tripod_tick(game, i, e);
        if (body_blows(game, i, me)) continue;
        if (game.mobs.lunging(i)) lunge(game, i, aim);
    }
    poison(game);
    burn(game);
}

// mob i's sound this tick, fading with distance unless its kind rings at full; a bang's blast
fn voice(game: *Game, i: usize, e: ?mob_types.Event, me: @Vector(2, f32)) void {
    if (mob_cues.mob_sound(&game.mobs, i, e, game.tick + 1)) |heard| {
        const m = game.mobs.middle(i);
        const d = m - me;
        const falls = game.mobs.row(i).sound_falls_off;
        const gain = if (falls) sfx.gain_of(engine.vecmath.len(d)) else engine.Mixer.full;
        if (gain > 0) {
            game.sounds.put(heard.sound, gain, sfx.pan_of(d[0]), heard.pitch);
        }
        if (e) |ev| if (ev == .bang or ev == .ring) blast(game, i, ev == .ring);
    }
}

// a crab rolling into the player or a banger's bang over it: true when its turn ends here
fn body_blows(game: *Game, i: usize, me: @Vector(2, f32)) bool {
    if (game.mobs.state[i] == .roll) {
        if (!engine.vecmath.overlaps(game.mobs.body_of(i), game.player.feet())) return true;
        if (!game.hurtable()) return true;
        game.mob_hit(crab_roll.hit_harm, game.mobs.middle(i));
        const recover = game.mobs.row(i).guard.?.then.recover;
        mob_specials.rolled_into(&game.mobs, i, recover);
        return true;
    }
    if (game.mobs.state[i] == .bang and game.mobs.in_blast(i, me)) {
        if (!game.hurtable()) return true;
        game.mob_hit(game.mobs.row(i).blast.?.harm, game.mobs.middle(i));
        return true;
    }
    return false;
}

// mob i's lunge lands on what it aims at: another mob, the bait, or the player (parried,
// gripped by a decoy's post, or hit)
fn lunge(game: *Game, i: usize, aim: Annoy.Aim) void {
    switch (aim) {
        .mob => |j| {
            if (!meets(game, i, game.mobs.middle(j), game.mobs.body_of(j))) return;
            const harm = game.mobs.strike(i).harm;
            hits.mob_blow(game, j, harm, game.mobs.middle(i), mob_blow_sparks);
            game_sound.play_at(game, .mob_clash, game.mobs.middle(j)[0]);
            game.mobs.landed(i);
            return;
        },
        .bait => {
            const u = &game.uses;
            if (!meets(game, i, u.bait.at, Uses.bait_box(u))) return;
            Uses.swatted(game);
            game.mobs.landed(i);
            return;
        },
        .player, .away => {},
    }
    if (!meets(game, i, game.player.feet_middle(), game.player.feet())) return;
    if (game.player.parrying() and game.mobs.strike(i).parry) {
        const m = game.mobs.middle(i);
        game.mobs.parried(i, game.player.feet_middle());
        Worn.parried(game, i);
        game.player.set_mode(.idle);
        const dy = game.mobs.row(i).feet_dy;
        game.parts.burst(.spark, .{ m[0], m[1] + dy + 1 }, dy, 12, 1.8, 1.4);
        parry_sound(game, m[0]);
        game.hit_stop = parry_stop_ticks;
        game.shake = hits.shake_ticks;
        game.impact = hits.impact_ticks;
        return;
    }
    if (!game.hurtable()) return;
    if (game.mobs.row(i).decoy != null) {
        Grip.grab(game, i);
        return;
    }
    game.mob_hit(game.mobs.strike(i).harm, game.mobs.middle(i));
    game.mobs.landed(i);
}

const mob_blow_sparks = 6;

// an annoying mob fumes: a pair of steam puffs blown up and out of its top, the more often
// the more stacks it holds
fn huff(game: *Game, i: usize) void {
    const stacks = game.statuses.stacks(Status.Carrier.mob(i), .annoying);
    if (stacks == 0 or game.tick % huff_every[stacks] != 0) return;
    const r = &game.mobs;
    const m = r.middle(i);
    const feet = @Vector(2, f32){ m[0], r.foot_y(i) };
    const top = r.row(i).body[3] + huff_over;
    const p = &game.parts;
    for ([_]f32{ -1, 1 }) |side| for (0..huff_puffs) |_| {
        const at = @Vector(2, f32){ feet[0] + side * huff_apart + p.range(-1, 1), feet[1] };
        const v = [3]f32{ side * p.range(0.25, 0.5), p.range(-0.05, 0.05), p.range(0.4, 0.65) };
        p.emit(.huff, at, top + p.range(-1, 1), v);
    };
}

const huff_every = [_]u32{ 0, 48, 32, 20 };
const huff_apart = 3;
const huff_puffs = 3;
const huff_over = 2;

// mob i's blow under way meets a thing at `at`, `box` its body: a kite's wire sweeping
// through the point, any other's strike box on the body
fn meets(game: *const Game, i: usize, at: @Vector(2, f32), box: [4]f32) bool {
    if (game.mobs.kind[i] == .kite) return Reel.sweeps(&game.mobs, i, at);
    return engine.vecmath.overlaps(game.mobs.strike_box(i), box);
}

// a gunked mob's attack misfires as it starts: it stalls in sparks and its own blow lands on
// itself, a share by the stacks it held (Status.misfire_share); one stack spent
fn misfire(game: *Game, i: usize) bool {
    const held = game.statuses.spend(Status.Carrier.mob(i));
    if (held == 0) return false;
    const shares = Status.misfire_share;
    const share = shares[@min(held, shares.len - 1)];
    const harm: f32 = @floatFromInt(game.mobs.strike(i).harm);
    game.mobs.stall(i);
    const m = game.mobs.middle(i);
    const dy = game.mobs.row(i).feet_dy;
    game.parts.burst(.spark, .{ m[0], m[1] + dy }, dy, 8, 1.4, 1.2);
    game_sound.play_at(game, .gunk_misfire, m[0]);
    if (game.mobs.drain(i, @intFromFloat(@round(harm * share)))) hits.wreck(game, i);
    return true;
}

// the poison drains each mob by how far it moved this tick, steps and knocks alike; one
// drained to nothing falls as a blow would fell it
fn poison(game: *Game) void {
    for (0..game.mobs.n) |i| {
        const at = game.mobs.middle(i);
        const hp = game.statuses.drain(Status.Carrier.mob(i), at);
        if (hp > 0) game_sound.play_at(game, .sap_drip, at[0]);
        if (game.mobs.drain(i, hp)) hits.wreck(game, i);
    }
}

// the flames eat each burning mob's hp every tick, a crackle at no fixed beat; one burnt to
// nothing falls as a blow would fell it
fn burn(game: *Game) void {
    for (0..game.mobs.n) |i| {
        const c = Status.Carrier.mob(i);
        const hp = game.statuses.burn(c);
        if (game.statuses.stacks(c, .burn) == 0 or !game.mobs.alive(i)) continue;
        if (engine.Rng.hash(
            game.tick,
            crackle_salt +% @as(u32, @intCast(i)),
        ) % crackle_every == 0) {
            game_sound.play_at(game, .burn_crackle, game.mobs.middle(i)[0]);
        }
        if (game.mobs.drain(i, hp)) hits.wreck(game, i);
    }
}

const crackle_every = 12;

pub fn special_effects(game: *Game, i: usize, e: ?mob_types.Event) void {
    const r = &game.mobs;
    const m = r.middle(i);
    const foot = r.foot_y(i);
    const p = &game.parts;
    if (e) |ev| switch (ev) {
        .brake => p.burst(.dust, .{ m[0], foot + 1 }, 1, 8, 1.2, 0.2),
        .blind => p.burst(.zap, .{ m[0], foot }, lamp_z, 5, 1.2, 1.4),
        .slam, .bump => bumped(game, i, ev == .bump),
        else => {},
    };
    if (r.state[i] == .blind and r.timer[i] % blind_spark_ticks == 0) {
        p.burst(.spark, .{ m[0], foot }, lamp_z, 2, 0.8, 0.6);
    }
    if (r.state[i] == .roll) {
        const back = @Vector(2, f32){ -r.aim[i][0] * 0.2, -r.aim[i][1] * 0.15 };
        const trail = [3]f32{ back[0], back[1], 0.1 };
        if (game.tick % roll_dust_ticks == 0) p.emit(.dust, .{ m[0], foot }, 1, trail);
        if (game.tick % roll_glint_ticks == 0) p.emit(.glint, .{ m[0], foot }, 8, .{ 0, 0, 0 });
    }
    if (r.kind[i] == .collie and game.tick % mob_specials.stray_dot_ticks == 0) {
        if (r.herd.nearest_stray(r, i) == null) return;
        const ring = mob_kinds.table.get(.grazer).lawn.?.herd_px;
        const home = mob_specials.home_middle(r, i);
        const dot: f32 = @floatFromInt(game.tick / mob_specials.stray_dot_ticks % stray_dots);
        const angle = dot * std.math.tau / stray_dots;
        const at = @Vector(2, f32){ home[0] + @cos(angle) * ring, home[1] + @sin(angle) * ring };
        p.emit(.speck, at, 1, .{ 0, 0, 0 });
    }
}

pub fn bumped(game: *Game, i: usize, partner: bool) void {
    const r = &game.mobs;
    const m = r.middle(i);
    const foot = r.foot_y(i);
    particles.spark_off(game, m, foot, m, 6);
    game.parts.burst(.dust, .{ m[0], foot + 1 }, 1, 6, 1.0, 0.3);
    game.shake = hits.shake_ticks;
    if (r.state[i] == .down) particles.burst_off(game, .scrap, m, foot, 8, 1.4);
    if (!partner or r.bump[i] == Mobs.no_bump) return;
    const j = r.bump[i];
    const at = r.middle(j);
    const at_foot = r.foot_y(j);
    particles.spark_off(game, at, at_foot, m, 6);
    if (r.state[j] == .down) {
        particles.burst_off(game, .scrap, at, at_foot, 8, 1.4);
        game_sound.play_at(game, .mob_down, at[0]);
    }
}

pub fn blast(game: *Game, i: usize, ring: bool) void {
    const r = &game.mobs;
    const b = r.row(i).blast.?;
    const m = r.middle(i);
    const harm = if (ring) b.ring_harm else b.harm;
    for (0..r.n) |j| {
        if (j == i or !r.alive(j)) continue;
        const at = r.middle(j);
        if (!(if (ring) r.in_ring(i, at) else r.in_blast(i, at))) continue;
        hits.mob_blow(game, j, harm, m, mob_blow_sparks);
    }
    const foot = r.foot_y(i);
    game.shake = hits.shake_ticks;
    if (ring) {
        game.parts.burst(.dust, .{ m[0], foot }, 1, 18, banger_dust_speed / 2, 0.3);
        game.parts.burst(.zap, .{ m[0], foot }, banger_mouth_z / 2, 10, 1.6, 1.4);
        const open = game.hurtable();
        if (open and r.in_ring(i, game.player.feet_middle())) game.mob_hit(harm, m);
        return;
    }
    const c = r.blasters.cone(i);
    const dir = std.math.atan2(c[1], c[0]);
    const half_cone_angle: f32 = std.math.pi / 4.0;
    const mouth = @Vector(2, f32){ m[0] + c[0] * banger_mouth_px, foot + c[1] * banger_mouth_px };
    game.parts.spray(.dust, mouth, 1, 8, dir, half_cone_angle, banger_dust_speed, 0.2);
    for (1..banger_front_rings + 1) |k| for (0..banger_front_rays) |j| {
        const out = b.depth * @as(f32, @floatFromInt(k)) / banger_front_rings;
        const spread = @as(f32, @floatFromInt(j)) / (banger_front_rays - 1) * 2 - 1;
        const a = dir + spread * half_cone_angle;
        const at = @Vector(2, f32){ m[0] + @cos(a) * out, foot + @sin(a) * out * 0.6 };
        game.parts.emit(.dust, at, 1, .{ @cos(a) * 0.8, @sin(a) * 0.5, 0.15 });
    };
    game.parts.spray(.zap, mouth, banger_mouth_z, 10, dir, half_cone_angle * 0.5, 2.4, 0.6);
    game.parts.burst(.arc, mouth, banger_mouth_z, 2, 0.2, 0);
    game.hush.start(m);
    clouds.bang(game, i);
}

pub fn tripod_tick(game: *Game, i: usize, e: ?mob_types.Event) void {
    const r = &game.mobs;
    const f = r.feet(i);
    const p = &game.parts;
    if (e == .plant) for (tripod.feet_px) |o| {
        p.burst(.dust, f + o, 1, 2, 0.35, 0.15);
    };
    if (tripod.stepped(r, i, game.tick + 1)) |leg| {
        const o = tripod.feet_px[leg];
        p.burst(.dust, f + o, 1, 1, 0.3, 0.1);
    }
    const lens = tripod.lens_at(r, i);
    const height = f[1] - lens[1];
    if (r.state[i] == .cool and r.timer[i] > tripod.beam.cool / 3 and game.tick % 5 == 0) {
        const v = [3]f32{ p.range(-0.1, 0.1), 0, p.range(0.15, 0.3) };
        p.emit(.dust, .{ lens[0] + p.range(-3, 3), f[1] }, height + 4, v);
        clouds.puff(game, .smoke, .{ lens[0], f[1] }, clouds.lens_smoke);
    }
    if (r.state[i] != .burst) return;
    if (!r.tripods.of(i).spent) tripod_hit(game, i);
    if (e != .burst) return;
    const line = r.beam_line(i);
    const d = line[1] - line[0];
    const len = engine.vecmath.len(d);
    var s: f32 = tripod_dust_px;
    while (s < len) : (s += tripod_dust_px) {
        const at = @Vector(2, f32){ line[0][0] + d[0] * s / len, line[0][1] + d[1] * s / len };
        p.emit(.dust, at, 1, .{ d[0] / len * 0.3, d[1] / len * 0.2, 0.12 });
    }
    p.burst(.spark, line[1], 2, 10, 1.6, 1.2);
    p.burst(.zap, .{ f[0], f[1] }, height, 6, 1.2, 0.4);
    game.shake = hits.shake_ticks;
}

pub fn tripod_hit(game: *Game, i: usize) void {
    const r = &game.mobs;
    const f = r.feet(i);
    const line = r.beam_line(i);
    var first: f32 = 2;
    var struck: ?usize = null;
    for (0..r.n) |j| {
        if (j == i or !r.alive(j)) continue;
        const s = grid.Sight.enters(line[0], line[1], r.body_of(j)) orelse continue;
        if (s >= first) continue;
        first = s;
        struck = j;
    }
    const feet = game.player.feet();
    const open = game.hurtable();
    const grown = [4]f32{ feet[0] - 2, feet[1] - 2, feet[2] + 4, feet[3] + 4 };
    const on_player = if (open) grid.Sight.enters(line[0], line[1], grown) else null;
    const player = if (on_player) |s| s < first else false;
    if (!player and struck == null) return;
    const d = line[1] - line[0];
    const at_s = if (player) on_player.? else first;
    r.tripods.at(i).beam = .{ line[0][0] + d[0] * at_s, line[0][1] + d[1] * at_s };
    r.tripods.at(i).spent = true;
    if (player) {
        const me = game.player.feet_middle();
        const u = 1 / @max(engine.vecmath.len(d), 0.01);
        game.parts.burst(.spark, me, tripod_chest, 8, 1.4, 1);
        game.mob_hit(tripod.beam.harm, .{ me[0] - d[0] * u, me[1] - d[1] * u });
        return;
    }
    hits.mob_blow(game, struck.?, tripod.beam.harm, f, beam_sparks);
}

const beam_sparks = 8;
const parry_stop_ticks = 5;

/// a landed parry's ring and its body, ting, blend or shwing by the tick, at a wandered pitch
pub const parry_rings = [_][2]recipes.Id{
    .{ .parry_ting, .parry_ting_body },
    .{ .parry_blend, .parry_blend_body },
    .{ .parry_shwing, .parry_shwing_body },
};

fn parry_ring(tick: u32) usize {
    return engine.Rng.hash(tick, parry_salt) % parry_rings.len;
}

test "a landed parry rings each of its three sounds within a few parries" {
    var seen: [parry_rings.len]bool = @splat(false);
    for (0..16) |tick| seen[parry_ring(@intCast(tick))] = true;
    for (seen) |s| try std.testing.expect(s);
}

fn parry_sound(game: *Game, x: f32) void {
    const pick = parry_rings[parry_ring(game.tick)];
    const pan = sfx.pan_of(x - game.player.feet_middle()[0]);
    const pitch = player_sounds.wander(game, Game.hit_wander);
    for (pick) |s| game_sound.put(game, s, engine.Mixer.full, pan, pitch);
}

pub fn steam(game: *Game, i: usize) void {
    const r = &game.mobs;
    const b = r.row(i).blast orelse return;
    const every: u32 = switch (r.state[i]) {
        .hiss => if (r.timer[i] <= b.hiss / 3) 3 else 8,
        .vent => 8,
        .down => if (r.timer[i] > 0) 3 else return,
        else => return,
    };
    if (game.tick % every != 0) return;
    const m = r.middle(i);
    const face = r.blasters.cone(i);
    const c = if (r.state[i] == .vent) @Vector(2, f32){ -face[0], -face[1] } else face;
    const out: f32 = if (r.state[i] == .down) 0 else banger_mouth_px;
    const at = @Vector(2, f32){ m[0] + c[0] * out, m[1] + r.row(i).feet_dy + c[1] * out };
    const p = &game.parts;
    const v = [3]f32{ c[0] * 0.4 + p.range(-0.2, 0.2), c[1] * 0.3, p.range(0.1, 0.3) };
    p.emit(.dust, at, banger_mouth_z, v);
    clouds.puff(game, .mist, at, clouds.steam_puff);
}
