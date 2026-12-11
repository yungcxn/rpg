//! the clouds' turn: what breathes, smokes and steams into the air, the wind, what bodies feel

const std = @import("std");
const Drift = @import("../land/Drift.zig");
const Game = @import("../Game.zig");
const particles = @import("../land/particles.zig");

// every body breathes its scent into its tile once a cloud step (the player scent, the
// creatures with a nose musk)
const breath = 1;
// the vampire's mist step: mist where it passes each tick, and the wind carries the mist body
// `mist_ride` times as fast as light things, at most half the dash's own speed
const mist_trail = 2;
pub const mist_ride = 3.0;
pub const mist_ride_most = 0.5;
// the Hedgecutter's swing through tall plants throws chaff over the tiles it cuts
const chaff_cut = 7;
// the banger's steam, the tripod's smoking lens, a cable's arc, the bang's dust front
pub const steam_puff = 2;
pub const lens_smoke = 2;
pub const arc_smoke = 3;
const bang_dust = 5;
const bang_rays = 5;

pub fn step(self: *Game) void {
    const d = &self.drift;
    const cover = &self.world.cover;
    const me = self.player.feet_middle();
    const beat = self.tick % Drift.step_ticks == 0;
    var bodies: Drift.Bodies = .empty;
    if (Drift.tile_at(me)) |t| bodies.set(t);
    const r = &self.robots;
    for (0..r.n) |i| {
        if (!r.alive(i)) continue;
        const f = r.feet(i);
        if (Drift.tile_at(f)) |t| bodies.set(t);
        if (beat and r.row(i).senses.nose) d.add(cover, .musk, f, breath);
    }
    if (beat) d.add(cover, .scent, me, breath);
    if (misting(self)) d.add(cover, .mist, me, mist_trail);
    d.step(.{
        .tick = self.tick,
        .strength = self.weather().gusts(),
        .at = me,
        .cover = cover,
        .bodies = &bodies,
    });
    feel(self);
}

fn misting(self: *const Game) bool {
    return self.player.form == .vampire and self.player.mode == .roll;
}

// how far the wind pushes the vampire's mist step this tick, px (+ right): far downwind,
// short upwind
pub fn mist_carry(self: *const Game) f32 {
    if (self.player.form != .vampire) return 0;
    const blown = particles.blown(self.tick, self.player.feet_middle(), self.weather().gusts());
    const most = self.player.shape().dash * mist_ride_most;
    return std.math.clamp(blown * mist_ride, -most, most);
}

// each body's air for the robots' next turn; a lock counting at the player crackles when
// chaff first scatters it
fn feel(self: *Game) void {
    const r = &self.robots;
    r.target_air = self.drift.air(self.player.feet_middle());
    for (0..r.n) |i| {
        const was = r.chaffed(i);
        r.air[i] = self.drift.air(r.feet(i));
        const scattered = !was and r.chaffed(i) and r.state[i] == .count;
        if (scattered) self.play_at(.lock_scatter, r.feet(i)[0]);
    }
}

// the Hedgecutter through tall plants: chaff over every cut tile and a dry whisk
pub fn cut(self: *Game, box: [4]f32) void {
    if (self.player.fighter() != .hedgecutter) return;
    const tile: f32 = Drift.tile_px;
    var cut_any = false;
    var y = @floor(box[1] / tile) * tile;
    while (y < box[1] + box[3]) : (y += tile) {
        var x = @floor(box[0] / tile) * tile;
        while (x < box[0] + box[2]) : (x += tile) {
            const mid = [2]f32{ x + tile / 2, y + tile / 2 };
            const t = Drift.tile_at(mid) orelse continue;
            if (self.world.tall[t] == .none) continue;
            self.drift.add(&self.world.cover, .chaff, mid, chaff_cut);
            cut_any = true;
        }
    }
    if (cut_any) self.play_at(.chaff_whisk, box[0] + box[2] / 2);
}

// the bang blows its cone clear; its dust front settles at the cone's far edge
pub fn bang(self: *Game, i: usize) void {
    const r = &self.robots;
    const b = r.row(i).blast.?;
    const m = r.middle(i);
    const tile: f32 = Drift.tile_px;
    var y = @floor((m[1] - b.depth) / tile) * tile;
    while (y <= m[1] + b.depth) : (y += tile) {
        var x = @floor((m[0] - b.depth) / tile) * tile;
        while (x <= m[0] + b.depth) : (x += tile) {
            const mid = [2]f32{ x + tile / 2, y + tile / 2 };
            if (!r.in_blast(i, mid)) continue;
            if (Drift.tile_at(mid)) |t| self.drift.clear_tile(t);
        }
    }
    const c = r.blasters.cone(i);
    const dir = std.math.atan2(c[1], c[0]);
    const half_cone = std.math.degreesToRadians(b.cone / 2);
    for (0..bang_rays) |k| {
        const spread = @as(f32, @floatFromInt(k)) / (bang_rays - 1) * 2 - 1;
        const a = dir + spread * half_cone;
        const reach = b.depth + tile / 2;
        const at = [2]f32{ m[0] + @cos(a) * reach, m[1] + @sin(a) * reach };
        self.drift.add(&self.world.cover, .dust, at, bang_dust);
    }
}

pub fn puff(self: *Game, kind: Drift.Kind, at: [2]f32, amount: u4) void {
    self.drift.add(&self.world.cover, kind, at, amount);
}
