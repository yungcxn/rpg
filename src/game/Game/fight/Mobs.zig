//! the mobs' turn: their sounds, steam, bangs and tripod beams over the game state

const std = @import("std");
const sfx = @import("../../audio/sfx.zig");
const mobs_mod = @import("../../entities/mobs/Mobs.zig");
const sounds = @import("../../entities/mobs/cues.zig");
const tripod = @import("../../entities/mobs/tripod.zig");
const sight = @import("../../world/overworld/grid.zig").sight;
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const max_view = @import("engine").frame.max_view;
const Particles = @import("../world/Particles.zig");
const Carry = @import("Carry.zig");
const Hits = @import("Hits.zig");
const Annoy = @import("Annoy.zig");
const Uses = @import("../world/Uses.zig");
const impact_ticks = Game.impact_ticks;
const overlap = Game.overlap;
const parry_stop_ticks = Game.parry_stop_ticks;
const mob_feet_dy = Game.mob_feet_dy;
const shake_ticks = Game.shake_ticks;
// FIXME: sixteen pub constants, fourteen with no user outside (only banger_blast and crab_roll
// are read elsewhere): private; banger_from and banger_until (its quiet hours) are kind row
// data and belong in the banger's row
pub const banger_from = 6;
pub const banger_until = 20;
pub const banger_mouth_px: f32 = 10;
pub const banger_mouth_z: f32 = 20;
pub const banger_dust_speed: f32 = 4.5;
pub const banger_front_rings = 3;
pub const banger_front_rays = 5;
pub const banger_blast = mobs_mod.kinds.get(.banger).blast.?;
pub const tripod_dust_px = 16;
pub const tripod_chest = 12;
pub const roll_dust_ticks = 3;
pub const roll_glint_ticks = 6;
pub const blind_spark_ticks = 12;
pub const lamp_z: f32 = 10;
pub const stray_dots = 12;
pub const crab_roll = mobs_mod.kinds.get(.crab).freewheel.?;

// FIXME: one 120 line loop over every mob mixing the shared turn with kind specials (the
// falls switch on kind, the crab's roll into the player, the banger's blast, tripod_tick, the
// kite's reel in meets, the collie's dots): a new kind edits this loop in four places. The
// traits as fields of the kind row (falls off, quiet hours) and the specials as per kind
// fns the loop calls through one switch on kind
pub fn step(self: *Game) void {
    const me = self.player.feet_middle();
    const h = self.hour();
    self.mobs.quiet = h < banger_from or h >= banger_until;
    self.mobs.track(me);
    const view = [2]f32{ max_view[0], max_view[1] };
    self.mobs.band = .of_view(overworld.camera(me, view), view, mobs_mod.band_padding_px);
    var fenced: overworld.Solid = undefined;
    const solid = if (self.hedge.holding()) blk: {
        fenced = self.solid;
        self.hedge.fence(&fenced);
        break :blk &fenced;
    } else &self.solid;
    const annoy = Annoy.gather(self);
    for (0..self.mobs.n) |i| {
        if (self.mobs.asleep(i)) {
            self.mobs.rest(i);
            self.statuses.clear(Game.Status.Carrier.mob(i));
            continue;
        }
        if (!self.statuses.acts(Game.Status.Carrier.mob(i))) continue;
        const aim = annoy.aim(self, i, me);
        const raw = self.mobs.update(i, Annoy.point(self, aim, me), self.tick, solid);
        const attacks = if (raw) |ev| ev == .lunge or ev == .bang else false;
        if (attacks and misfire(self, i)) continue;
        const e = raw;
        if (sounds.mob_sound(&self.mobs, i, e, self.tick + 1)) |hd| {
            const m = self.mobs.middle(i);
            const d = [2]f32{ m[0] - me[0], m[1] - me[1] };
            const falls = switch (self.mobs.kind[i]) {
                .tripod, .collie, .banger, .kite, .pigeonhole => true,
                .grazer, .crab => false,
            };
            const gain = if (falls) sfx.gain_of(@sqrt(d[0] * d[0] + d[1] * d[1])) else sfx.full;
            if (gain > 0) {
                self.sounds.put(hd.s, gain, sfx.pan_of(d[0]), hd.pitch);
            }
            if (e) |ev| if (ev == .bang or ev == .ring) blast(self, i, ev == .ring);
        }
        steam(self, i);
        huff(self, i);
        special_effects(self, i, e);
        if (self.mobs.kind[i] == .tripod) tripod_tick(self, i, e);
        if (self.mobs.state[i] == .roll) {
            if (!overlap(self.mobs.body_of(i), self.player.feet())) continue;
            if (self.hurt_cool > 0 or self.player.invulnerable()) continue;
            self.mob_hit(crab_roll.hit_harm, self.mobs.middle(i));
            const recover = self.mobs.row(i).guard.?.then.recover;
            mobs_mod.Moves.rolled_into(&self.mobs, i, recover);
            continue;
        }
        if (self.mobs.state[i] == .bang and self.mobs.in_blast(i, me)) {
            if (self.hurt_cool > 0 or self.player.invulnerable()) continue;
            self.mob_hit(self.mobs.row(i).blast.?.harm, self.mobs.middle(i));
            continue;
        }
        if (!self.mobs.lunging(i)) continue;
        switch (aim) {
            .mob => |j| {
                if (!meets(self, i, self.mobs.middle(j), self.mobs.body_of(j))) continue;
                const harm = self.mobs.strike(i).harm;
                Hits.mob_blow(self, j, harm, self.mobs.middle(i), mob_blow_sparks);
                self.play_at(.mob_clash, self.mobs.middle(j)[0]);
                self.mobs.landed(i);
                continue;
            },
            .bait => {
                const u = &self.uses;
                if (!meets(self, i, u.bait.at, Uses.bait_box(u))) continue;
                Uses.swatted(self);
                self.mobs.landed(i);
                continue;
            },
            .player, .away => {},
        }
        if (!meets(self, i, self.player.feet_middle(), self.player.feet())) continue;
        if (self.player.parrying() and self.mobs.strike(i).parry) {
            const m = self.mobs.middle(i);
            self.mobs.parried(i, self.player.feet_middle());
            Hits.parried(self);
            Game.Worn.parried(self, i);
            self.player.set_mode(.idle);
            const dy = Game.feet_dy(self.mobs.kind[i]);
            self.parts.burst(.spark, .{ m[0], m[1] + dy + 1 }, dy, 12, 1.8, 1.4);
            self.play_at(.parry, m[0]);
            self.hit_stop = parry_stop_ticks;
            self.shake = shake_ticks;
            self.impact = impact_ticks;
            continue;
        }
        if (self.hurt_cool > 0 or self.player.invulnerable()) continue;
        if (self.mobs.row(i).decoy != null) {
            Carry.grab(self, i);
            continue;
        }
        self.mob_hit(self.mobs.strike(i).harm, self.mobs.middle(i));
        self.mobs.landed(i);
    }
    poison(self);
    burn(self);
}

const mob_blow_sparks = 6;

// an annoying mob fumes: a pair of steam puffs blown up and out of its top, the more often
// the more stacks it holds
fn huff(self: *Game, i: usize) void {
    const stacks = self.statuses.stacks(Game.Status.Carrier.mob(i), .annoying);
    if (stacks == 0 or self.tick % huff_every[stacks] != 0) return;
    const r = &self.mobs;
    const m = r.middle(i);
    const feet = [2]f32{ m[0], m[1] + Game.feet_dy(r.kind[i]) };
    const top = r.row(i).body[3] + huff_over;
    const p = &self.parts;
    for ([_]f32{ -1, 1 }) |side| for (0..huff_puffs) |_| {
        const at = [2]f32{ feet[0] + side * huff_apart + p.range(-1, 1), feet[1] };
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
fn meets(self: *const Game, i: usize, at: [2]f32, box: [4]f32) bool {
    if (self.mobs.kind[i] == .kite) return mobs_mod.Reel.sweeps(&self.mobs, i, at);
    return overlap(self.mobs.strike_box(i), box);
}

// a gunked mob's attack misfires as it starts: it stalls in sparks and its own blow lands on
// itself, a share by the stacks it held (Status.misfire_share); one stack spent
fn misfire(self: *Game, i: usize) bool {
    const held = self.statuses.spend(Game.Status.Carrier.mob(i));
    if (held == 0) return false;
    const shares = Game.Status.misfire_share;
    const share = shares[@min(held, shares.len - 1)];
    const harm: f32 = @floatFromInt(self.mobs.strike(i).harm);
    self.mobs.stall(i);
    const m = self.mobs.middle(i);
    const dy = Game.feet_dy(self.mobs.kind[i]);
    self.parts.burst(.spark, .{ m[0], m[1] + dy }, dy, 8, 1.4, 1.2);
    self.play_at(.gunk_misfire, m[0]);
    if (self.mobs.drain(i, @intFromFloat(@round(harm * share)))) Hits.wreck(self, i);
    return true;
}

// the sap drains each mob by how far it moved this tick, steps and knocks alike; one
// drained to nothing falls as a blow would fell it
fn poison(self: *Game) void {
    for (0..self.mobs.n) |i| {
        const at = self.mobs.middle(i);
        const hp = self.statuses.drain(Game.Status.Carrier.mob(i), at);
        if (hp > 0) self.play_at(.sap_drip, at[0]);
        if (self.mobs.drain(i, hp)) Hits.wreck(self, i);
    }
}

// the flames eat each burning mob's hp every tick, a crackle at no fixed beat; one burnt to
// nothing falls as a blow would fell it
fn burn(self: *Game) void {
    for (0..self.mobs.n) |i| {
        const c = Game.Status.Carrier.mob(i);
        const hp = self.statuses.burn(c);
        if (self.statuses.stacks(c, .burn) == 0 or !self.mobs.alive(i)) continue;
        if (std.hash.int(self.tick *% 16 +% @as(u32, @intCast(i))) % crackle_every == 0) {
            self.play_at(.burn_crackle, self.mobs.middle(i)[0]);
        }
        if (self.mobs.drain(i, hp)) Hits.wreck(self, i);
    }
}

const crackle_every = 12;

pub fn special_effects(self: *Game, i: usize, e: ?mobs_mod.Event) void {
    const r = &self.mobs;
    const m = r.middle(i);
    const foot = m[1] + Game.feet_dy(r.kind[i]);
    const p = &self.parts;
    if (e) |ev| switch (ev) {
        .brake => p.burst(.dust, .{ m[0], foot + 1 }, 1, 8, 1.2, 0.2),
        .blind => p.burst(.zap, .{ m[0], foot }, lamp_z, 5, 1.2, 1.4),
        .slam, .bump => bumped(self, i, ev == .bump),
        else => {},
    };
    if (r.state[i] == .blind and r.timer[i] % blind_spark_ticks == 0) {
        p.burst(.spark, .{ m[0], foot }, lamp_z, 2, 0.8, 0.6);
    }
    if (r.state[i] == .roll) {
        const back = [2]f32{ -r.aim[i][0] * 0.2, -r.aim[i][1] * 0.15 };
        const trail = [3]f32{ back[0], back[1], 0.1 };
        if (self.tick % roll_dust_ticks == 0) p.emit(.dust, .{ m[0], foot }, 1, trail);
        if (self.tick % roll_glint_ticks == 0) p.emit(.glint, .{ m[0], foot }, 8, .{ 0, 0, 0 });
    }
    if (r.kind[i] == .collie and self.tick % mobs_mod.Moves.stray_dot_ticks == 0) {
        if (r.herd.nearest_stray(r, i) == null) return;
        const ring = mobs_mod.kinds.get(.grazer).lawn.?.herd_px;
        const home = mobs_mod.Moves.home_middle(r, i);
        const dot: f32 = @floatFromInt(self.tick / mobs_mod.Moves.stray_dot_ticks % stray_dots);
        const angle = dot * std.math.tau / stray_dots;
        const at = [2]f32{ home[0] + @cos(angle) * ring, home[1] + @sin(angle) * ring };
        p.emit(.speck, at, 1, .{ 0, 0, 0 });
    }
}

pub fn bumped(self: *Game, i: usize, partner: bool) void {
    const r = &self.mobs;
    const m = r.middle(i);
    const foot = m[1] + Game.feet_dy(r.kind[i]);
    Particles.spark_off(self, m, foot, m, 6);
    self.parts.burst(.dust, .{ m[0], foot + 1 }, 1, 6, 1.0, 0.3);
    self.shake = shake_ticks;
    if (r.state[i] == .down) Particles.burst_off(self, .scrap, m, foot, 8, 1.4);
    if (!partner or r.bump[i] == mobs_mod.no_bump) return;
    const j = r.bump[i];
    const at = r.middle(j);
    const at_foot = at[1] + Game.feet_dy(r.kind[j]);
    Particles.spark_off(self, at, at_foot, m, 6);
    if (r.state[j] == .down) {
        Particles.burst_off(self, .scrap, at, at_foot, 8, 1.4);
        self.play_at(.mob_down, at[0]);
    }
}

pub fn blast(self: *Game, i: usize, ring: bool) void {
    const r = &self.mobs;
    const b = r.row(i).blast.?;
    const m = r.middle(i);
    const harm = if (ring) b.ring_harm else b.harm;
    for (0..r.n) |j| {
        if (j == i or !r.alive(j)) continue;
        const at = r.middle(j);
        if (!(if (ring) r.in_ring(i, at) else r.in_blast(i, at))) continue;
        Hits.mob_blow(self, j, harm, m, mob_blow_sparks);
    }
    const foot = m[1] + mob_feet_dy;
    self.shake = shake_ticks;
    if (ring) {
        self.parts.burst(.dust, .{ m[0], foot }, 1, 18, banger_dust_speed / 2, 0.3);
        self.parts.burst(.zap, .{ m[0], foot }, banger_mouth_z / 2, 10, 1.6, 1.4);
        const open = self.hurt_cool == 0 and !self.player.invulnerable();
        if (open and r.in_ring(i, self.player.feet_middle())) self.mob_hit(harm, m);
        return;
    }
    const c = r.blasters.cone(i);
    const dir = std.math.atan2(c[1], c[0]);
    const half_cone_angle: f32 = std.math.pi / 4.0;
    const mouth = [2]f32{ m[0] + c[0] * banger_mouth_px, foot + c[1] * banger_mouth_px };
    self.parts.spray(.dust, mouth, 1, 8, dir, half_cone_angle, banger_dust_speed, 0.2);
    for (1..banger_front_rings + 1) |k| for (0..banger_front_rays) |j| {
        const out = b.depth * @as(f32, @floatFromInt(k)) / banger_front_rings;
        const spread = @as(f32, @floatFromInt(j)) / (banger_front_rays - 1) * 2 - 1;
        const a = dir + spread * half_cone_angle;
        const at = [2]f32{ m[0] + @cos(a) * out, foot + @sin(a) * out * 0.6 };
        self.parts.emit(.dust, at, 1, .{ @cos(a) * 0.8, @sin(a) * 0.5, 0.15 });
    };
    self.parts.spray(.zap, mouth, banger_mouth_z, 10, dir, half_cone_angle * 0.5, 2.4, 0.6);
    self.parts.burst(.arc, mouth, banger_mouth_z, 2, 0.2, 0);
    self.hush.start(m);
    Game.Clouds.bang(self, i);
}

pub fn tripod_tick(self: *Game, i: usize, e: ?mobs_mod.Event) void {
    const r = &self.mobs;
    const f = r.feet(i);
    const p = &self.parts;
    if (e == .plant) for (tripod.feet_px) |o| {
        p.burst(.dust, .{ f[0] + o[0], f[1] + o[1] }, 1, 2, 0.35, 0.15);
    };
    if (tripod.stepped(r, i, self.tick + 1)) |leg| {
        const o = tripod.feet_px[leg];
        p.burst(.dust, .{ f[0] + o[0], f[1] + o[1] }, 1, 1, 0.3, 0.1);
    }
    const lens = tripod.lens_at(r, i);
    const height = f[1] - lens[1];
    if (r.state[i] == .cool and r.timer[i] > tripod.beam.cool / 3 and self.tick % 5 == 0) {
        const v = [3]f32{ p.range(-0.1, 0.1), 0, p.range(0.15, 0.3) };
        p.emit(.dust, .{ lens[0] + p.range(-3, 3), f[1] }, height + 4, v);
        Game.Clouds.puff(self, .smoke, .{ lens[0], f[1] }, Game.Clouds.lens_smoke);
    }
    if (r.state[i] != .burst) return;
    if (!r.tripods.of(i).spent) tripod_hit(self, i);
    if (e != .burst) return;
    const line = r.beam_line(i);
    const d = [2]f32{ line[1][0] - line[0][0], line[1][1] - line[0][1] };
    const len = @sqrt(d[0] * d[0] + d[1] * d[1]);
    var s: f32 = tripod_dust_px;
    while (s < len) : (s += tripod_dust_px) {
        const at = [2]f32{ line[0][0] + d[0] * s / len, line[0][1] + d[1] * s / len };
        p.emit(.dust, at, 1, .{ d[0] / len * 0.3, d[1] / len * 0.2, 0.12 });
    }
    p.burst(.spark, line[1], 2, 10, 1.6, 1.2);
    p.burst(.zap, .{ f[0], f[1] }, height, 6, 1.2, 0.4);
    self.shake = shake_ticks;
}

pub fn tripod_hit(self: *Game, i: usize) void {
    const r = &self.mobs;
    const f = r.feet(i);
    const line = r.beam_line(i);
    var first: f32 = 2;
    var mob: ?usize = null;
    for (0..r.n) |j| {
        if (j == i or !r.alive(j)) continue;
        const s = sight.enters(line[0], line[1], r.body_of(j)) orelse continue;
        if (s >= first) continue;
        first = s;
        mob = j;
    }
    const feet = self.player.feet();
    const open = self.hurt_cool == 0 and !self.player.invulnerable();
    const grown = [4]f32{ feet[0] - 2, feet[1] - 2, feet[2] + 4, feet[3] + 4 };
    const on_player = if (open) sight.enters(line[0], line[1], grown) else null;
    const player = if (on_player) |s| s < first else false;
    if (!player and mob == null) return;
    const d = [2]f32{ line[1][0] - line[0][0], line[1][1] - line[0][1] };
    const at_s = if (player) on_player.? else first;
    r.tripods.at(i).beam = .{ line[0][0] + d[0] * at_s, line[0][1] + d[1] * at_s };
    r.tripods.at(i).spent = true;
    if (player) {
        const me = self.player.feet_middle();
        const u = 1 / @max(@sqrt(d[0] * d[0] + d[1] * d[1]), 0.01);
        self.parts.burst(.spark, me, tripod_chest, 8, 1.4, 1);
        self.mob_hit(tripod.beam.harm, .{ me[0] - d[0] * u, me[1] - d[1] * u });
        return;
    }
    Hits.mob_blow(self, mob.?, tripod.beam.harm, f, beam_sparks);
}

const beam_sparks = 8;

pub fn steam(self: *Game, i: usize) void {
    const r = &self.mobs;
    const b = r.row(i).blast orelse return;
    const every: u32 = switch (r.state[i]) {
        .hiss => if (r.timer[i] <= b.hiss / 3) 3 else 8,
        .vent => 8,
        .down => if (r.timer[i] > 0) 3 else return,
        else => return,
    };
    if (self.tick % every != 0) return;
    const m = r.middle(i);
    const face = r.blasters.cone(i);
    const c = if (r.state[i] == .vent) [2]f32{ -face[0], -face[1] } else face;
    const out: f32 = if (r.state[i] == .down) 0 else banger_mouth_px;
    const at = [2]f32{ m[0] + c[0] * out, m[1] + mob_feet_dy + c[1] * out };
    const p = &self.parts;
    const v = [3]f32{ c[0] * 0.4 + p.range(-0.2, 0.2), c[1] * 0.3, p.range(0.1, 0.3) };
    p.emit(.dust, at, banger_mouth_z, v);
    Game.Clouds.puff(self, .mist, at, Game.Clouds.steam_puff);
}
