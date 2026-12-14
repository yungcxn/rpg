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
const EntitiesStatus = @import("../../entities/Status.zig");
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
    const player_at = game.player.feet_middle();
    const hour = game.hour();
    game.mobs.quiet = hour < banger_from or hour >= banger_until;
    game.mobs.track(player_at);
    const view = @Vector(2, f32){ engine.layout.max_view[0], engine.layout.max_view[1] };
    game.mobs.band = .of_view(overworld.camera(player_at, view), view, Mobs.band_padding_px);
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
            game.statuses.clear(EntitiesStatus.Carrier.mob(i));
            continue;
        }
        if (!game.statuses.acts(EntitiesStatus.Carrier.mob(i))) continue;
        const aim = annoy.aim(game, i, player_at);
        const event = game.mobs.update(i, Annoy.point(game, aim, player_at), game.tick, solid);
        const attacks = if (event) |fired| fired == .lunge or fired == .bang else false;
        if (attacks and misfire(game, i)) continue;
        voice(game, i, event, player_at);
        steam(game, i);
        huff(game, i);
        special_effects(game, i, event);
        if (game.mobs.kind[i] == .tripod) tripod_tick(game, i, event);
        if (body_blows(game, i, player_at)) continue;
        if (game.mobs.lunging(i)) lunge(game, i, aim);
    }
    poison(game);
    burn(game);
}

// mob i's sound this tick, fading with distance unless its kind rings at full; a bang's blast
fn voice(game: *Game, i: usize, event: ?mob_types.Event, player_at: @Vector(2, f32)) void {
    if (mob_cues.mob_sound(&game.mobs, i, event, game.tick + 1)) |heard| {
        const middle = game.mobs.middle(i);
        const offset = middle - player_at;
        const falls = game.mobs.row(i).sound_falls_off;
        const gain = if (falls) sfx.gain_of(engine.vecmath.len(offset)) else engine.Mixer.full;
        if (gain > 0) {
            game.sounds.put(heard.sound, gain, sfx.pan_of(offset[0]), heard.pitch);
        }
        if (event) |fired| if (fired == .bang or fired == .ring) blast(game, i, fired == .ring);
    }
}

// a crab rolling into the player or a banger's bang over it: true when its turn ends here
fn body_blows(game: *Game, i: usize, player_at: @Vector(2, f32)) bool {
    if (game.mobs.state[i] == .roll) {
        if (!engine.vecmath.overlaps(game.mobs.body_of(i), game.player.feet())) return true;
        if (!game.hurtable()) return true;
        game.mob_hit(crab_roll.hit_harm, game.mobs.middle(i));
        const recover = game.mobs.row(i).guard.?.then.recover;
        mob_specials.rolled_into(&game.mobs, i, recover);
        return true;
    }
    if (game.mobs.state[i] == .bang and game.mobs.in_blast(i, player_at)) {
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
            const uses = &game.uses;
            if (!meets(game, i, uses.bait.at, Uses.bait_box(uses))) return;
            Uses.swatted(game);
            game.mobs.landed(i);
            return;
        },
        .player, .away => {},
    }
    if (!meets(game, i, game.player.feet_middle(), game.player.feet())) return;
    if (game.player.parrying() and game.mobs.strike(i).parry) {
        const middle = game.mobs.middle(i);
        game.mobs.parried(i, game.player.feet_middle());
        Worn.parried(game, i);
        game.player.set_mode(.idle);
        const dy = game.mobs.row(i).feet_dy;
        game.parts.burst(.spark, .{ middle[0], middle[1] + dy + 1 }, dy, 12, 1.8, 1.4);
        parry_sound(game, middle[0]);
        game.juice.hit_stop = parry_stop_ticks;
        game.juice.shake = hits.shake_ticks;
        game.juice.impact = hits.impact_ticks;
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
    const stacks = game.statuses.stacks(EntitiesStatus.Carrier.mob(i), .annoying);
    if (stacks == 0 or game.tick % huff_every[stacks] != 0) return;
    const mobs = &game.mobs;
    const middle = mobs.middle(i);
    const feet = @Vector(2, f32){ middle[0], mobs.foot_y(i) };
    const top = mobs.row(i).body[3] + huff_over;
    const parts = &game.parts;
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
fn meets(game: *const Game, i: usize, at: @Vector(2, f32), box: [4]f32) bool {
    if (game.mobs.kind[i] == .kite) return Reel.sweeps(&game.mobs, i, at);
    return engine.vecmath.overlaps(game.mobs.strike_box(i), box);
}

// a gunked mob's attack misfires as it starts: it stalls in sparks and its own blow lands on
// itself, a share by the stacks it held (EntitiesStatus.misfire_share); one stack spent
fn misfire(game: *Game, i: usize) bool {
    const held = game.statuses.spend(EntitiesStatus.Carrier.mob(i));
    if (held == 0) return false;
    const shares = EntitiesStatus.misfire_share;
    const share = shares[@min(held, shares.len - 1)];
    const harm: f32 = @floatFromInt(game.mobs.strike(i).harm);
    game.mobs.stall(i);
    const middle = game.mobs.middle(i);
    const dy = game.mobs.row(i).feet_dy;
    game.parts.burst(.spark, .{ middle[0], middle[1] + dy }, dy, 8, 1.4, 1.2);
    game_sound.play_at(game, .gunk_misfire, middle[0]);
    if (game.mobs.drain(i, @intFromFloat(@round(harm * share)))) hits.wreck(game, i);
    return true;
}

// the poison drains each mob by how far it moved this tick, steps and knocks alike; one
// drained to nothing falls as a blow would fell it
fn poison(game: *Game) void {
    for (0..game.mobs.n) |i| {
        const at = game.mobs.middle(i);
        const hp = game.statuses.drain(EntitiesStatus.Carrier.mob(i), at);
        if (hp > 0) game_sound.play_at(game, .sap_drip, at[0]);
        if (game.mobs.drain(i, hp)) hits.wreck(game, i);
    }
}

// the flames eat each burning mob's hp every tick, a crackle at no fixed beat; one burnt to
// nothing falls as a blow would fell it
fn burn(game: *Game) void {
    for (0..game.mobs.n) |i| {
        const carrier = EntitiesStatus.Carrier.mob(i);
        const hp = game.statuses.burn(carrier);
        if (game.statuses.stacks(carrier, .burn) == 0 or !game.mobs.alive(i)) continue;
        const roll = engine.Rng.hash(game.tick, crackle_salt +% @as(u32, @intCast(i)));
        if (roll % crackle_every == 0) {
            game_sound.play_at(game, .burn_crackle, game.mobs.middle(i)[0]);
        }
        if (game.mobs.drain(i, hp)) hits.wreck(game, i);
    }
}

const crackle_every = 12;

pub fn special_effects(game: *Game, i: usize, event: ?mob_types.Event) void {
    const mobs = &game.mobs;
    const middle = mobs.middle(i);
    const foot = mobs.foot_y(i);
    const parts = &game.parts;
    if (event) |fired| switch (fired) {
        .brake => parts.burst(.dust, .{ middle[0], foot + 1 }, 1, 8, 1.2, 0.2),
        .blind => parts.burst(.zap, .{ middle[0], foot }, lamp_z, 5, 1.2, 1.4),
        .slam, .bump => bumped(game, i, fired == .bump),
        else => {},
    };
    if (mobs.state[i] == .blind and mobs.timer[i] % blind_spark_ticks == 0) {
        parts.burst(.spark, .{ middle[0], foot }, lamp_z, 2, 0.8, 0.6);
    }
    if (mobs.state[i] == .roll) {
        const back = @Vector(2, f32){ -mobs.aim[i][0] * 0.2, -mobs.aim[i][1] * 0.15 };
        const trail = [3]f32{ back[0], back[1], 0.1 };
        if (game.tick % roll_dust_ticks == 0) parts.emit(.dust, .{ middle[0], foot }, 1, trail);
        if (game.tick % roll_glint_ticks == 0) {
            parts.emit(.glint, .{ middle[0], foot }, 8, .{ 0, 0, 0 });
        }
    }
    if (mobs.kind[i] == .collie and game.tick % mob_specials.stray_dot_ticks == 0) {
        if (mobs.herd.nearest_stray(mobs, i) == null) return;
        const ring = mob_kinds.table.get(.grazer).lawn.?.herd_px;
        const home = mob_specials.home_middle(mobs, i);
        const dot: f32 = @floatFromInt(game.tick / mob_specials.stray_dot_ticks % stray_dots);
        const angle = dot * std.math.tau / stray_dots;
        const at = @Vector(2, f32){ home[0] + @cos(angle) * ring, home[1] + @sin(angle) * ring };
        parts.emit(.speck, at, 1, .{ 0, 0, 0 });
    }
}

pub fn bumped(game: *Game, i: usize, partner: bool) void {
    const mobs = &game.mobs;
    const middle = mobs.middle(i);
    const foot = mobs.foot_y(i);
    particles.spark_off(game, middle, foot, middle, 6);
    game.parts.burst(.dust, .{ middle[0], foot + 1 }, 1, 6, 1.0, 0.3);
    game.juice.shake = hits.shake_ticks;
    if (mobs.state[i] == .down) particles.burst_off(game, .scrap, middle, foot, 8, 1.4);
    if (!partner or mobs.bump[i] == Mobs.no_bump) return;
    const j = mobs.bump[i];
    const at = mobs.middle(j);
    const at_foot = mobs.foot_y(j);
    particles.spark_off(game, at, at_foot, middle, 6);
    if (mobs.state[j] == .down) {
        particles.burst_off(game, .scrap, at, at_foot, 8, 1.4);
        game_sound.play_at(game, .mob_down, at[0]);
    }
}

pub fn blast(game: *Game, i: usize, ring: bool) void {
    const mobs = &game.mobs;
    const rule = mobs.row(i).blast.?;
    const middle = mobs.middle(i);
    const harm = if (ring) rule.ring_harm else rule.harm;
    for (0..mobs.n) |j| {
        if (j == i or !mobs.alive(j)) continue;
        const at = mobs.middle(j);
        const caught = if (ring) mobs.in_ring(i, at) else mobs.in_blast(i, at);
        if (!caught) continue;
        hits.mob_blow(game, j, harm, middle, mob_blow_sparks);
    }
    const foot = mobs.foot_y(i);
    game.juice.shake = hits.shake_ticks;
    if (ring) {
        game.parts.burst(.dust, .{ middle[0], foot }, 1, 18, banger_dust_speed / 2, 0.3);
        game.parts.burst(.zap, .{ middle[0], foot }, banger_mouth_z / 2, 10, 1.6, 1.4);
        const open = game.hurtable();
        if (open and mobs.in_ring(i, game.player.feet_middle())) game.mob_hit(harm, middle);
        return;
    }
    const cone = mobs.blasters.cone(i);
    const dir = std.math.atan2(cone[1], cone[0]);
    const half_cone_angle: f32 = std.math.pi / 4.0;
    const mouth = @Vector(2, f32){
        middle[0] + cone[0] * banger_mouth_px,
        foot + cone[1] * banger_mouth_px,
    };
    game.parts.spray(.dust, mouth, 1, 8, dir, half_cone_angle, banger_dust_speed, 0.2);
    for (1..banger_front_rings + 1) |k| for (0..banger_front_rays) |j| {
        const out = rule.depth * @as(f32, @floatFromInt(k)) / banger_front_rings;
        const spread = @as(f32, @floatFromInt(j)) / (banger_front_rays - 1) * 2 - 1;
        const angle = dir + spread * half_cone_angle;
        const at = @Vector(2, f32){ middle[0] + @cos(angle) * out, foot + @sin(angle) * out * 0.6 };
        game.parts.emit(.dust, at, 1, .{ @cos(angle) * 0.8, @sin(angle) * 0.5, 0.15 });
    };
    game.parts.spray(.zap, mouth, banger_mouth_z, 10, dir, half_cone_angle * 0.5, 2.4, 0.6);
    game.parts.burst(.arc, mouth, banger_mouth_z, 2, 0.2, 0);
    game.hush.start(middle);
    clouds.bang(game, i);
}

pub fn tripod_tick(game: *Game, i: usize, event: ?mob_types.Event) void {
    const mobs = &game.mobs;
    const feet = mobs.feet(i);
    const parts = &game.parts;
    if (event == .plant) for (tripod.feet_px) |offset| {
        parts.burst(.dust, feet + offset, 1, 2, 0.35, 0.15);
    };
    if (tripod.stepped(mobs, i, game.tick + 1)) |leg| {
        const offset = tripod.feet_px[leg];
        parts.burst(.dust, feet + offset, 1, 1, 0.3, 0.1);
    }
    const lens = tripod.lens_at(mobs, i);
    const height = feet[1] - lens[1];
    const smoking = mobs.state[i] == .cool and mobs.timer[i] > tripod.beam.cool / 3 and
        game.tick % 5 == 0;
    if (smoking) {
        const velocity = [3]f32{ parts.range(-0.1, 0.1), 0, parts.range(0.15, 0.3) };
        parts.emit(.dust, .{ lens[0] + parts.range(-3, 3), feet[1] }, height + 4, velocity);
        clouds.puff(game, .smoke, .{ lens[0], feet[1] }, clouds.lens_smoke);
    }
    if (mobs.state[i] != .burst) return;
    if (!mobs.tripods.of(i).spent) tripod_hit(game, i);
    if (event != .burst) return;
    const line = mobs.beam_line(i);
    const delta = line[1] - line[0];
    const len = engine.vecmath.len(delta);
    var along: f32 = tripod_dust_px;
    while (along < len) : (along += tripod_dust_px) {
        const at = @Vector(2, f32){
            line[0][0] + delta[0] * along / len,
            line[0][1] + delta[1] * along / len,
        };
        parts.emit(.dust, at, 1, .{ delta[0] / len * 0.3, delta[1] / len * 0.2, 0.12 });
    }
    parts.burst(.spark, line[1], 2, 10, 1.6, 1.2);
    parts.burst(.zap, .{ feet[0], feet[1] }, height, 6, 1.2, 0.4);
    game.juice.shake = hits.shake_ticks;
}

pub fn tripod_hit(game: *Game, i: usize) void {
    const mobs = &game.mobs;
    const mob_feet = mobs.feet(i);
    const line = mobs.beam_line(i);
    var first: f32 = 2;
    var struck: ?usize = null;
    for (0..mobs.n) |j| {
        if (j == i or !mobs.alive(j)) continue;
        const entry = grid.Sight.enters(line[0], line[1], mobs.body_of(j)) orelse continue;
        if (entry >= first) continue;
        first = entry;
        struck = j;
    }
    const feet = game.player.feet();
    const open = game.hurtable();
    const grown = [4]f32{ feet[0] - 2, feet[1] - 2, feet[2] + 4, feet[3] + 4 };
    const on_player = if (open) grid.Sight.enters(line[0], line[1], grown) else null;
    const hits_player = if (on_player) |entry| entry < first else false;
    if (!hits_player and struck == null) return;
    const delta = line[1] - line[0];
    const at_share = if (hits_player) on_player.? else first;
    mobs.tripods.at(i).beam = .{
        line[0][0] + delta[0] * at_share,
        line[0][1] + delta[1] * at_share,
    };
    mobs.tripods.at(i).spent = true;
    if (hits_player) {
        const player_at = game.player.feet_middle();
        const unit_scale = 1 / @max(engine.vecmath.len(delta), 0.01);
        game.parts.burst(.spark, player_at, tripod_chest, 8, 1.4, 1);
        const from = @Vector(2, f32){
            player_at[0] - delta[0] * unit_scale,
            player_at[1] - delta[1] * unit_scale,
        };
        game.mob_hit(tripod.beam.harm, from);
        return;
    }
    hits.mob_blow(game, struck.?, tripod.beam.harm, mob_feet, beam_sparks);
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
    for (seen) |rang| try std.testing.expect(rang);
}

fn parry_sound(game: *Game, x: f32) void {
    const pick = parry_rings[parry_ring(game.tick)];
    const pan = sfx.pan_of(x - game.player.feet_middle()[0]);
    const pitch = player_sounds.wander(game, player_sounds.hit_wander);
    for (pick) |sound| game_sound.put(game, sound, engine.Mixer.full, pan, pitch);
}

pub fn steam(game: *Game, i: usize) void {
    const mobs = &game.mobs;
    const rule = mobs.row(i).blast orelse return;
    const every: u32 = switch (mobs.state[i]) {
        .hiss => if (mobs.timer[i] <= rule.hiss / 3) 3 else 8,
        .vent => 8,
        .down => if (mobs.timer[i] > 0) 3 else return,
        else => return,
    };
    if (game.tick % every != 0) return;
    const middle = mobs.middle(i);
    const face = mobs.blasters.cone(i);
    const way = if (mobs.state[i] == .vent) @Vector(2, f32){ -face[0], -face[1] } else face;
    const out: f32 = if (mobs.state[i] == .down) 0 else banger_mouth_px;
    const at = @Vector(2, f32){
        middle[0] + way[0] * out,
        middle[1] + mobs.row(i).feet_dy + way[1] * out,
    };
    const parts = &game.parts;
    const velocity = [3]f32{
        way[0] * 0.4 + parts.range(-0.2, 0.2),
        way[1] * 0.3,
        parts.range(0.1, 0.3),
    };
    parts.emit(.dust, at, banger_mouth_z, velocity);
    clouds.puff(game, .mist, at, clouds.steam_puff);
}
