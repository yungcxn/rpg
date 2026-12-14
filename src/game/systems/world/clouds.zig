//! the clouds' turn: what breathes, smokes and steams into the air, the wind, what bodies feel

const std = @import("std");
const Clouds = @import("../../world/Clouds.zig");
const Game = @import("../../Game.zig");
const engine = @import("engine");
const game_sound = @import("../audio/sound.zig");
const overworld = @import("../../world/overworld.zig");

// every body breathes its scent into its tile once a cloud step (the player scent, the
// mobs with a nose musk)
const breath = 1;
// the vampire's mist step: mist where it passes each tick, and the wind carries the mist body
// `mist_ride` times as fast as light things, at most half the dash's own speed
const mist_trail = 2;
const mist_ride = 3.0;
const mist_ride_most = 0.5;
// the Hedgecutter's swing through tall plants throws chaff over the tiles it cuts
const chaff_cut = 7;
// the banger's steam, the tripod's smoking lens, a cable's arc, the bang's dust front
pub const steam_puff = 2;
pub const lens_smoke = 2;
pub const arc_smoke = 3;
const bang_dust = 5;
const bang_rays = 5;

pub fn step(game: *Game) void {
    const clouds = &game.clouds;
    const cover = &overworld.baked.cover;
    const player_at = game.player.feet_middle();
    const beat = game.tick % engine.wind.wind_ticks == 0;
    var bodies: Clouds.Bodies = .empty;
    if (Clouds.tile_at(player_at)) |tile| bodies.set(tile);
    const mobs = &game.mobs;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const feet = mobs.feet(i);
        if (Clouds.tile_at(feet)) |tile| bodies.set(tile);
        if (beat and mobs.row(i).senses.nose) clouds.add(cover, .musk, feet, breath);
    }
    if (beat) clouds.add(cover, .scent, player_at, breath);
    if (misting(game)) clouds.add(cover, .mist, player_at, mist_trail);
    clouds.step(.{
        .tick = game.tick,
        .strength = game.weather().gusts(),
        .at = player_at,
        .cover = cover,
        .bodies = &bodies,
    });
    feel(game);
}

fn misting(game: *const Game) bool {
    return game.player.form == .vampire and game.player.mode == .roll;
}

// how far the wind pushes the vampire's mist step this tick, px (+ right): far downwind,
// short upwind
pub fn mist_carry(game: *const Game) f32 {
    if (game.player.form != .vampire) return 0;
    const feet = game.player.feet_middle();
    const blown = engine.particles.blown(game.tick, feet, game.weather().gusts());
    const most = game.player.shape().dash * mist_ride_most;
    return std.math.clamp(blown * mist_ride, -most, most);
}

// each body's air for the mobs' next turn; a lock counting at the player crackles when
// chaff first scatters it
fn feel(game: *Game) void {
    const mobs = &game.mobs;
    mobs.target_air = game.clouds.air(game.player.feet_middle());
    for (0..mobs.n) |i| {
        const was = mobs.chaffed(i);
        mobs.air[i] = game.clouds.air(mobs.feet(i));
        const scattered = !was and mobs.chaffed(i) and mobs.state[i] == .count;
        if (scattered) game_sound.play_at(game, .lock_scatter, mobs.feet(i)[0]);
    }
}

// the Hedgecutter through tall plants: chaff over every cut tile and a dry whisk
pub fn cut(game: *Game, box: [4]f32) void {
    if (game.player.fighter() != .hedgecutter) return;
    const tile: f32 = engine.layout.tile_px;
    var cut_any = false;
    var y = @floor(box[1] / tile) * tile;
    while (y < box[1] + box[3]) : (y += tile) {
        var x = @floor(box[0] / tile) * tile;
        while (x < box[0] + box[2]) : (x += tile) {
            const mid = @Vector(2, f32){ x + tile / 2, y + tile / 2 };
            const t = Clouds.tile_at(mid) orelse continue;
            if (overworld.baked.tall[t] == .none) continue;
            game.clouds.add(&overworld.baked.cover, .chaff, mid, chaff_cut);
            cut_any = true;
        }
    }
    if (cut_any) game_sound.play_at(game, .chaff_whisk, box[0] + box[2] / 2);
}

// the bang blows its cone clear; its dust front settles at the cone's far edge
pub fn bang(game: *Game, i: usize) void {
    const mobs = &game.mobs;
    const rule = mobs.row(i).blast.?;
    const middle = mobs.middle(i);
    const tile: f32 = engine.layout.tile_px;
    var y = @floor((middle[1] - rule.depth) / tile) * tile;
    while (y <= middle[1] + rule.depth) : (y += tile) {
        var x = @floor((middle[0] - rule.depth) / tile) * tile;
        while (x <= middle[0] + rule.depth) : (x += tile) {
            const mid = @Vector(2, f32){ x + tile / 2, y + tile / 2 };
            if (!mobs.in_blast(i, mid)) continue;
            if (Clouds.tile_at(mid)) |cell| game.clouds.clear_tile(cell);
        }
    }
    const cone = mobs.blasters.cone(i);
    const dir = std.math.atan2(cone[1], cone[0]);
    const half_cone = std.math.degreesToRadians(rule.cone / 2);
    for (0..bang_rays) |k| {
        const spread = @as(f32, @floatFromInt(k)) / (bang_rays - 1) * 2 - 1;
        const angle = dir + spread * half_cone;
        const reach = rule.depth + tile / 2;
        const at = @Vector(2, f32){
            middle[0] + @cos(angle) * reach,
            middle[1] + @sin(angle) * reach,
        };
        game.clouds.add(&overworld.baked.cover, .dust, at, bang_dust);
    }
}

pub fn puff(game: *Game, kind: Clouds.Kind, at: @Vector(2, f32), amount: u4) void {
    game.clouds.add(&overworld.baked.cover, kind, at, amount);
}
