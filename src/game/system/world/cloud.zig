//! the clouds' turn: what breathes, smokes and steams into the air, the wind, what bodies feel

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Clouds = @import("../../world/Clouds.zig");
const Scene = @import("../Scene.zig");
const engine_particle = @import("engine:particle.zig");
const layout = @import("engine:shader/layout.zig");
const wind = @import("engine:shader/wind.zig");
const game_overworld = @import("../../overworld.zig");

// every body breathes its scent into its tile once a cloud step (the player scent, the
// mobs with a nose musk)
const breath = 1;
// the vampire's mist step: mist where it passes each tick, and the wind carries the mist body
// `mist_ride` times as fast as light things, at most half the dash's own speed
const mist_trail = 2;
const mist_ride = 3.0;
// the Hedgecutter's swing through tall plants throws chaff over the tiles it cuts
const chaff_cut = 7;
// the banger's steam, the tripod's smoking lens, a cable's arc, the bang's dust front
pub const steam_puff = 2;
pub const lens_smoke = 2;
pub const arc_smoke = 3;
const bang_dust = 5;
const bang_rays = 5;

pub fn step(scene: Scene) void {
    const clouds = scene.clouds;
    const cover = &game_overworld.built.cover;
    const player_at = fixed.to_float(scene.player.feet_middle());
    const beat = scene.tick % wind.wind_ticks == 0;
    // Clouds.step reads the bodies on the beat only: no 768 B fill the other 5 ticks
    var bodies: Clouds.Bodies = undefined;
    if (beat) {
        bodies = .empty;
        if (Clouds.tile_at(player_at)) |tile| bodies.set(tile);
        const mobs = scene.mobs;
        for (0..mobs.n) |i| {
            if (!mobs.alive(i)) continue;
            const feet = fixed.to_float(mobs.feet(i));
            if (Clouds.tile_at(feet)) |tile| bodies.set(tile);
            if (mobs.row(i).senses.nose) clouds.add(cover, .musk, feet, breath);
        }
        clouds.add(cover, .scent, player_at, breath);
    }
    if (misting(scene)) clouds.add(cover, .mist, player_at, mist_trail);
    clouds.step(.{
        .tick = scene.tick,
        .strength = scene.sky.gusts(),
        .at = player_at,
        .cover = cover,
        .bodies = &bodies,
    });
    feel(scene);
}

fn misting(scene: Scene) bool {
    return scene.player.form == .vampire and scene.player.mode == .roll;
}

// how far the wind pushes the vampire's mist step this tick, subpixels (+ right): far
// downwind, short upwind
pub fn mist_carry(scene: Scene) i32 {
    if (scene.player.form != .vampire) return 0;
    const feet = fixed.to_float(scene.player.feet_middle());
    const blown = engine_particle.wind_speed_at(scene.tick, feet, scene.sky.gusts());
    const most = @divTrunc(scene.player.shape().dash, 2);
    return std.math.clamp(fixed.from_float(blown * mist_ride), -most, most);
}

// each body's air for the mobs' next turn; a lock counting at the player crackles when
// chaff first scatters it
fn feel(scene: Scene) void {
    const mobs = scene.mobs;
    mobs.target_air = scene.clouds.air(fixed.to_float(scene.player.feet_middle()));
    for (0..mobs.n) |i| {
        const was = mobs.chaffed(i);
        mobs.air[i] = scene.clouds.air(fixed.to_float(mobs.feet(i)));
        const scattered = !was and mobs.chaffed(i) and mobs.state[i] == .count;
        if (scattered) scene.play_at(.lock_scatter, mobs.feet(i)[0]);
    }
}

// FIXME wpx: a whole px middle floated only for Clouds.tile_at and add; fix: a whole px
//   tile index
// the Hedgecutter through tall plants
pub fn cut(scene: Scene, box: [4]i32) void {
    if (scene.player.fighter() != .hedgecutter) return;
    const tile = layout.tile_px;
    var cut_any = false;
    var y = @divFloor(box[1], tile) * tile;
    while (y < box[1] + box[3]) : (y += tile) {
        var x = @divFloor(box[0], tile) * tile;
        while (x < box[0] + box[2]) : (x += tile) {
            const middle = @Vector(2, i32){ x + tile / 2, y + tile / 2 };
            const mid: @Vector(2, f32) = @floatFromInt(middle);
            const t = Clouds.tile_at(mid) orelse continue;
            if (game_overworld.built.tall[t] == .none) continue;
            scene.clouds.add(&game_overworld.built.cover, .chaff, mid, chaff_cut);
            cut_any = true;
        }
    }
    if (cut_any) scene.play_at(.chaff_whisk, fixed.middle(box)[0]);
}

// FIXME wpx: the tile loop in float px, from_floats per tile and atan2 again; fix: a
//   whole px loop as cut, angle_of(cone)
// the bang blows its cone clear; its dust front settles at the cone's far edge
pub fn bang(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const rule = mobs.row(i).blast.?;
    const middle = fixed.to_float(mobs.middle(i));
    const tile: f32 = layout.tile_px;
    const depth = fixed.float_of(rule.depth);
    var y = @floor((middle[1] - depth) / tile) * tile;
    while (y <= middle[1] + depth) : (y += tile) {
        var x = @floor((middle[0] - depth) / tile) * tile;
        while (x <= middle[0] + depth) : (x += tile) {
            const mid = @Vector(2, f32){ x + tile / 2, y + tile / 2 };
            if (!mobs.in_blast(i, fixed.from_floats(mid))) continue;
            if (Clouds.tile_at(mid)) |cell| scene.clouds.clear_tile(cell);
        }
    }
    const cone = fixed.to_float(mobs.blasters.cone(i));
    const dir = std.math.atan2(cone[1], cone[0]);
    const half_cone = std.math.degreesToRadians(rule.cone / 2);
    for (0..bang_rays) |k| {
        const spread = @as(f32, @floatFromInt(k)) / (bang_rays - 1) * 2 - 1;
        const angle = dir + spread * half_cone;
        const reach = fixed.float_of(rule.depth) + tile / 2;
        const at = @Vector(2, f32){
            middle[0] + @cos(angle) * reach,
            middle[1] + @sin(angle) * reach,
        };
        scene.clouds.add(&game_overworld.built.cover, .dust, at, bang_dust);
    }
}

pub fn puff(
    cloud_cover: *Clouds,
    kind: Clouds.Kind,
    at: @Vector(2, f32),
    amount: u4,
) void {
    cloud_cover.add(&game_overworld.built.cover, kind, at, amount);
}
