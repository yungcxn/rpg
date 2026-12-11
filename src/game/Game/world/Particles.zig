//! particle recipes: sprays and bursts off bodies, ground, cables and trees

const std = @import("std");
const art = @import("../../art/art.zig");
const ambience = @import("../../audio/ambience.zig");
const particles = @import("../../fx/particles.zig");
const Lantern = @import("../forms/Lantern.zig");
const Game = @import("../../Game.zig");
const facing_angle = Game.facing_angle;
const tile_index = Game.tile_index;
const wet_ground = Game.wet_ground;
// FIXME: fourteen pub constants with no user outside this file (zap_extra only in a test,
// cable_end through Game's re-export): private; and dusk_hour and dawn_hour make a second
// night beside lighting.is_night (the sun's own dark): the lantern's embers ask lighting
pub const drip_reach = [2]f32{ 240, 140 };
pub const drip_rate = 0.08;
pub const crown_bottom = 31;
pub const ember_every = 30;
// a slowed mob's mist: one wisp this many ticks apart, halved with two stacks
const status_mist_every = 12;
const status_sap_every = 18;
const status_ember_every = 9;
const status_spark_every = 24;
pub const zap_extra = 4;
pub const arc_z = 5;
pub const contact_px = 6;
pub const heel_px = 3;
pub const crown_rim_left = [2]f32{ 1, 8 };
pub const crown_rim_right = [2]f32{ 25, 31 };
pub const crown_drip_rows = [2]f32{ 56, 66 };
pub const dusk_hour = 19.5;
pub const dawn_hour = 5.5;
pub const cable_end = [2]f32{ 5, 4 };

pub fn burst_off(
    self: *Game,
    kind: particles.Kind,
    at: [2]f32,
    foot: f32,
    n: usize,
    speed: f32,
) void {
    self.parts.burst(kind, .{ at[0], foot + 1 }, foot - at[1], n, speed, 1.2);
}

pub fn spray_off(
    self: *Game,
    kind: particles.Kind,
    at: [2]f32,
    foot: f32,
    from: [2]f32,
    n: usize,
) void {
    const dir = std.math.atan2(at[1] - from[1], at[0] - from[0]);
    self.parts.spray(kind, .{ at[0], foot + 1 }, foot - at[1], n, dir, 0.9, 1.1, 1.2);
}

pub fn spark_off(self: *Game, at: [2]f32, foot: f32, from: [2]f32, n: usize) void {
    const dir = std.math.atan2(from[1] - at[1], from[0] - at[0]);
    const meet = [2]f32{ at[0] + @cos(dir) * contact_px, at[1] + @sin(dir) * contact_px / 2 };
    const ground = [2]f32{ meet[0], foot + 3 };
    self.parts.emit(.glint, ground, foot - meet[1], .{ 0, 0, 0 });
    self.parts.spray(.spark, ground, foot - meet[1], n, dir + std.math.pi, 1.3, 1.5, 1.7);
}

// a blade look's hit where the blade meets a target at `at` (its feet at `foot`), struck from
// `from`, with the bits its look throws (kb/design/weapons.txt blade levels); weapons without their
// own blade art show none
pub fn blade_hit(self: *Game, at: [2]f32, foot: f32, from: [2]f32) void {
    const w = self.player.fighter();
    if (!self.player.own_blade()) return;
    const look = self.blade_look();
    const dir = std.math.atan2(from[1] - at[1], from[0] - at[0]);
    const meet = [2]f32{ at[0] + @cos(dir) * contact_px, at[1] + @sin(dir) * contact_px / 2 };
    const ground = [2]f32{ meet[0], foot + 3 };
    const z = foot - meet[1];
    const p = &self.parts;
    const weapon: u4 = @intCast(self.player.blade_class());
    // Shepherd's Reach's heavy rings at every level: the bell is what makes its target annoying
    const bell = w == .reach and (self.player.move == .heavy or self.player.move == .heavy2);
    const shown = if (bell) bell_look else look;
    p.blade_hit(ground, z, weapon, shown, self.player.dir == .left);
    const away = dir + std.math.pi;
    // FIXME: weapon content as code: a switch over combat.Weapon with else => {}, so a new
    // weapon silently throws nothing; the sprays are numbers per weapon and look: a table
    // beside each weapon's blade spec, exhaustive over the weapons that own blade art. The
    // bell test restates Reach's heavies (combat.is_heavy), the meet and ground math
    // above is spark_off's again
    switch (w) {
        .hedgecutter => switch (look) {
            0 => p.spray(.spark, ground, z, 3, away, 0.6, 1.4, 1.2),
            1 => {},
            else => p.spray(.spark, ground, z, 3, std.math.pi / 2.0, 0.5, 0.8, 0.4),
        },
        .bridgebreaker => switch (look) {
            0 => p.spray(.clod, ground, z, 4, away, 1.0, 1.0, 1.6),
            1 => p.spray(.spark, ground, z, 2, away, 1.2, 1.6, 1.0),
            else => {
                p.spray(.paint, ground, z, span_flakes, away, 1.4, 1.2, 1.4);
                p.spray(.spark, ground, z, 3, away, 0.8, 1.6, 1.2);
            },
        },
        .wren => if (look == 2) p.spray(.ember, ground, z, 3, away, 0.8, 0.5, 0.6),
        // Shears: the split half throws steel slivers, the needle and spring shears fleece
        .shears => switch (look) {
            0 => p.spray(.spark, ground, z, 2, away, 0.6, 1.2, 1.0),
            1 => p.spray(.tuft, ground, z, 3, away, 1.0, 0.8, 0.8),
            else => {
                p.spray(.tuft, ground, z, 4, away, 1.2, 0.9, 1.0);
                p.spray(.spark, ground, z, 2, away, 0.6, 1.4, 1.0);
            },
        },
        // Shepherd's Reach: the plain crook kicks up dust, the bell's sparks of brass, the leaf
        // blade steel and the ribbon's flecks
        .reach => switch (look) {
            0 => p.spray(.dust, ground, z, 3, away, 1.2, 0.8, 0.6),
            1 => p.spray(.spark, ground, z, 3, away, 1.4, 1.0, 1.2),
            else => {
                p.spray(.spark, ground, z, 3, away, 0.6, 1.8, 1.0);
                p.spray(.paint, ground, z, 3, away, 1.2, 1.0, 1.2);
            },
        },
        // Boulderhead: the field stone throws earth, the hoops spark and chip stone, the
        // millstone blows flour
        .boulderhead => switch (look) {
            0 => p.spray(.clod, ground, z, 5, away, 1.2, 1.0, 1.6),
            1 => {
                p.spray(.spark, ground, z, 3, away, 1.0, 1.6, 1.2);
                p.spray(.shard, ground, z, 3, away, 1.2, 1.0, 1.4);
            },
            else => {
                p.spray(.tuft, ground, z, 5, away, 1.6, 0.8, 1.0);
                p.spray(.dust, ground, z, 4, away, 1.4, 0.6, 0.4);
            },
        },
        // Well Chain: the bucket hook splashes well water, the grapnel sheds rust, the magnet
        // sparks
        .wellchain => switch (look) {
            0 => p.spray(.drop, ground, z, 4, away, 1.0, 0.8, 1.2),
            1 => p.spray(.scrap, ground, z, 4, away, 1.0, 1.0, 1.2),
            else => p.spray(.spark, ground, z, 3, away, 0.8, 1.4, 1.0),
        },
        else => {},
    }
}

// Reach level whose hit is the bell's ring rolling out
const bell_look = 1;

// the painted span's flakes: its hit stronger than the others (the user 2026-12-07)
const span_flakes = 8;

pub fn kick_up_ground(self: *Game, at: [2]f32, dir: f32, spread: f32, n: usize) void {
    const t = tile_index(at);
    const p = &self.parts;
    const heel = [2]f32{ at[0] + @cos(dir) * heel_px, at[1] + @sin(dir) * heel_px / 2 };
    if (self.world.shallow[t]) return p.spray(.drop, heel, 1, n + 4, dir, spread + 0.9, 0.7, 1.8);
    const under = self.world.surface[t];
    if (under == .wood) return;
    if (self.wetness > wet_ground) return p.spray(.drop, heel, 0, n, dir, spread, 0.5, 0.9);
    switch (under) {
        .path => p.spray(.dust, heel, 0.5, n + 2, dir, spread + 0.3, 0.9, 0.35),
        .sand => {
            p.spray(.grain, heel, 0, n + 3, dir, spread, 1.0, 1.1);
            p.spray(.dust, heel, 0.5, 1, dir, spread, 0.6, 0.3);
        },
        .grass => if (n >= 2 or p.chance(3))
            p.spray(.blade, heel, 0, 1 + n / 3, dir, spread, 0.6, 1.3),
        .wood => {},
    }
}

pub fn behind_roll(self: *const Game) f32 {
    const v = self.player.roll_vel;
    if (v[0] == 0 and v[1] == 0) return facing_angle(self.player.dir) + std.math.pi;
    return std.math.atan2(-v[1], -v[0]);
}

pub fn graze(self: *Game, box: [4]f32) void {
    const at = [2]f32{ box[0] + box[2] / 2, box[1] + box[3] / 2 };
    const t = tile_index(at);
    if (self.solid[t] or self.world.shallow[t]) return;
    const out = facing_angle(self.player.dir);
    if (self.player.shape().digs) {
        self.parts.spray(.clod, at, 1, 3, out, 0.8, 0.7, 1.1);
        kick_up_ground(self, at, out, 0.8, 2);
        return;
    }
    if (self.world.surface[t] != .grass) return;
    self.parts.spray(.blade, at, 2, 3, out, 1.2, 0.5, 1.1);
}

pub fn bush_bits(self: *Game, p: [2]f32) void {
    const foot = p[1] + art.tile_px - 1;
    burst_off(self, .leaf, .{ p[0] + 8, p[1] + 9 }, foot, 6, 1);
    burst_off(self, .blade, .{ p[0] + 8, p[1] + 9 }, foot, 4, 0.7);
}

pub fn spawn_cable_sparks(self: *Game) void {
    const me = self.player.feet_middle();
    const p = &self.parts;
    if (!ambience.cable_spark(self.tick)) return;
    for (self.world.buzz) |b| {
        if (!close_by(b, me, drip_reach)) continue;
        const end = [2]f32{ b[0] + cable_end[0], b[1] + cable_end[1] };
        p.emit(.arc, end, arc_z, .{ 0, 0, 0 });
        p.burst(.zap, end, arc_z, 4 + p.rand() % (zap_extra + 1), 1, 2.3);
        Game.Clouds.puff(self, .smoke, end, Game.Clouds.arc_smoke);
    }
}

pub fn spawn_drips(self: *Game) void {
    const me = self.player.feet_middle();
    const p = &self.parts;
    const wet = @max(self.weather().rain(), self.wetness);
    if (wet <= 0) return;
    for (self.world.trees) |t| {
        if (!close_by(.{ t[0] + art.tile_px, t[1] + 3 * art.tile_px }, me, drip_reach)) continue;
        if (p.range(0, 1) > wet * drip_rate) continue;
        const rim = if (p.chance(2)) crown_rim_left else crown_rim_right;
        const edge = p.range(rim[0], rim[1]);
        const at = [2]f32{ t[0] + edge, t[1] + p.range(crown_drip_rows[0], crown_drip_rows[1]) };
        p.emit(.drip, at, at[1] - t[1] - crown_bottom, .{ 0, 0, 0 });
    }
}

pub fn spawn_embers(self: *Game) void {
    const p = &self.parts;
    const h = self.hour();
    const dark = h >= dusk_hour or h < dawn_hour;
    if (!dark or self.tick % ember_every != 0) return;
    const fl = Lantern.lantern_flame(self) orelse return;
    const v = [3]f32{ p.range(-0.2, 0.2), 0, p.range(0.25, 0.4) };
    p.emit(.ember, .{ fl.at[0] + p.range(-1, 1), fl.foot }, fl.foot - fl.at[1], v);
}

// a mob under a status sheds its own particles, more a stack: the moon's cold mist
// sinking off its body, Fallow's sap dripping from it, embers off a burning one (its flames are
// drawn, view/fight/status.zig), sparks
// crawling on a charged one
// FIXME: four near copy blocks, one per status (slow, poison, burn, charge: kind, interval,
// phase, velocity): a row per status in Status.rules and one loop, so a new status sheds its
// particles by a table line
pub fn spawn_status_parts(self: *Game) void {
    const p = &self.parts;
    const r = &self.mobs;
    for (0..r.n) |i| {
        if (!r.alive(i)) continue;
        const c = Game.Status.Carrier.mob(i);
        const b = r.body_of(i);
        const slow: u32 = self.statuses.stacks(c, .slow);
        if (slow > 0 and (self.tick + i * 3) % (status_mist_every / slow) == 0) {
            const at = [2]f32{ b[0] + p.range(0, b[2]), b[1] + b[3] };
            const v = [3]f32{ p.range(-0.08, 0.08), 0, -p.range(0.04, 0.1) };
            p.emit(.mist, at, p.range(b[3] * 0.4, b[3]), v);
        }
        const sap: u32 = self.statuses.stacks(c, .poison);
        if (sap > 0 and (self.tick + i * 5) % (status_sap_every / sap) == 0) {
            const at = [2]f32{ b[0] + p.range(1, b[2] - 1), b[1] + b[3] };
            const v = [3]f32{ p.range(-0.05, 0.05), 0, 0 };
            p.emit(.sap, at, p.range(b[3] * 0.3, b[3] * 0.7), v);
        }
        const fire: u32 = self.statuses.stacks(c, .burn);
        if (fire > 0 and (self.tick + i * 2) % (status_ember_every / fire) == 0) {
            const at = [2]f32{ b[0] + p.range(1, b[2] - 1), b[1] + b[3] };
            const v = [3]f32{ p.range(-0.06, 0.06), 0, p.range(0.25, 0.5) };
            p.emit(.ember, at, p.range(b[3] * 0.4, b[3] * 0.9), v);
        }
        const charged: u32 = self.statuses.stacks(c, .charge);
        if (charged > 0 and (self.tick + i * 7) % (status_spark_every / charged) == 0) {
            const at = [2]f32{ b[0] + p.range(0, b[2]), b[1] + b[3] };
            p.burst(.zap, at, p.range(b[3] * 0.3, b[3]), 2, 0.6, 1.0);
        }
    }
}

fn close_by(a: [2]f32, b: [2]f32, box: [2]f32) bool {
    return @abs(a[0] - b[0]) < box[0] and @abs(a[1] - b[1]) < box[1];
}
