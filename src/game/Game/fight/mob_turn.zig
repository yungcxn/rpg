//! the mobs' turn: their sounds, steam, bangs and tripod beams over the game state

const std = @import("std");
const sfx = @import("../../audio/sfx.zig");
const Mobs = @import("../../entities/Mobs.zig");
const mob_cues = @import("../../entities/mobs/cues.zig");
const tripod = @import("../../entities/mobs/tripod.zig");
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const particles = @import("../world/particles.zig");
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
const game_sound = @import("../sound.zig");
const recipes = @import("recipes");
const player_sounds = @import("../world/player_sounds.zig");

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
pub fn step(self: *Game) void {
    const me = self.player.feet_middle();
    const h = self.hour();
    self.mobs.quiet = h < banger_from or h >= banger_until;
    self.mobs.track(me);
    const view = @Vector(2, f32){ engine.layout.max_view[0], engine.layout.max_view[1] };
    self.mobs.band = .of_view(overworld.camera(me, view), view, Mobs.band_padding_px);
    var fenced: grid.Tiles.Solid = undefined;
    const solid = if (self.hedge.holding()) blk: {
        fenced = self.solid;
        self.hedge.fence(&fenced);
        break :blk &fenced;
    } else &self.solid;
    const annoy = Annoy.gather(self);
    for (0..self.mobs.n) |i| {
        if (self.mobs.asleep(i)) {
            self.mobs.rest(i);
            self.statuses.clear(Status.Carrier.mob(i));
            continue;
        }
        if (!self.statuses.acts(Status.Carrier.mob(i))) continue;
        const aim = annoy.aim(self, i, me);
        const e = self.mobs.update(i, Annoy.point(self, aim, me), self.tick, solid);
        const attacks = if (e) |ev| ev == .lunge or ev == .bang else false;
        if (attacks and misfire(self, i)) continue;
        voice(self, i, e, me);
        steam(self, i);
        huff(self, i);
        special_effects(self, i, e);
        if (self.mobs.kind[i] == .tripod) tripod_tick(self, i, e);
        if (body_blows(self, i, me)) continue;
        if (self.mobs.lunging(i)) lunge(self, i, aim);
    }
    poison(self);
    burn(self);
}

// mob i's sound this tick, fading with distance unless its kind rings at full; a bang's blast
fn voice(self: *Game, i: usize, e: ?mob_types.Event, me: @Vector(2, f32)) void {
    if (mob_cues.mob_sound(&self.mobs, i, e, self.tick + 1)) |hd| {
        const m = self.mobs.middle(i);
        const d = m - me;
        const falls = self.mobs.row(i).sound_falls_off;
        const gain = if (falls) sfx.gain_of(engine.vecmath.len(d)) else engine.Mixer.full;
        if (gain > 0) {
            self.sounds.put(hd.s, gain, sfx.pan_of(d[0]), hd.pitch);
        }
        if (e) |ev| if (ev == .bang or ev == .ring) blast(self, i, ev == .ring);
    }
}

// a crab rolling into the player or a banger's bang over it: true when its turn ends here
fn body_blows(self: *Game, i: usize, me: @Vector(2, f32)) bool {
    if (self.mobs.state[i] == .roll) {
        if (!engine.vecmath.overlaps(self.mobs.body_of(i), self.player.feet())) return true;
        if (!self.hurtable()) return true;
        self.mob_hit(crab_roll.hit_harm, self.mobs.middle(i));
        const recover = self.mobs.row(i).guard.?.then.recover;
        mob_specials.rolled_into(&self.mobs, i, recover);
        return true;
    }
    if (self.mobs.state[i] == .bang and self.mobs.in_blast(i, me)) {
        if (!self.hurtable()) return true;
        self.mob_hit(self.mobs.row(i).blast.?.harm, self.mobs.middle(i));
        return true;
    }
    return false;
}

// mob i's lunge lands on what it aims at: another mob, the bait, or the player (parried,
// gripped by a decoy's post, or hit)
fn lunge(self: *Game, i: usize, aim: Annoy.Aim) void {
    switch (aim) {
        .mob => |j| {
            if (!meets(self, i, self.mobs.middle(j), self.mobs.body_of(j))) return;
            const harm = self.mobs.strike(i).harm;
            hits.mob_blow(self, j, harm, self.mobs.middle(i), mob_blow_sparks);
            game_sound.play_at(self, .mob_clash, self.mobs.middle(j)[0]);
            self.mobs.landed(i);
            return;
        },
        .bait => {
            const u = &self.uses;
            if (!meets(self, i, u.bait.at, Uses.bait_box(u))) return;
            Uses.swatted(self);
            self.mobs.landed(i);
            return;
        },
        .player, .away => {},
    }
    if (!meets(self, i, self.player.feet_middle(), self.player.feet())) return;
    if (self.player.parrying() and self.mobs.strike(i).parry) {
        const m = self.mobs.middle(i);
        self.mobs.parried(i, self.player.feet_middle());
        hits.parried(self);
        Worn.parried(self, i);
        self.player.set_mode(.idle);
        const dy = self.mobs.row(i).feet_dy;
        self.parts.burst(.spark, .{ m[0], m[1] + dy + 1 }, dy, 12, 1.8, 1.4);
        parry_sound(self, m[0]);
        self.hit_stop = parry_stop_ticks;
        self.shake = hits.shake_ticks;
        self.impact = hits.impact_ticks;
        return;
    }
    if (!self.hurtable()) return;
    if (self.mobs.row(i).decoy != null) {
        Grip.grab(self, i);
        return;
    }
    self.mob_hit(self.mobs.strike(i).harm, self.mobs.middle(i));
    self.mobs.landed(i);
}

const mob_blow_sparks = 6;

// an annoying mob fumes: a pair of steam puffs blown up and out of its top, the more often
// the more stacks it holds
fn huff(self: *Game, i: usize) void {
    const stacks = self.statuses.stacks(Status.Carrier.mob(i), .annoying);
    if (stacks == 0 or self.tick % huff_every[stacks] != 0) return;
    const r = &self.mobs;
    const m = r.middle(i);
    const feet = @Vector(2, f32){ m[0], r.foot_y(i) };
    const top = r.row(i).body[3] + huff_over;
    const p = &self.parts;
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
fn meets(self: *const Game, i: usize, at: @Vector(2, f32), box: [4]f32) bool {
    if (self.mobs.kind[i] == .kite) return Reel.sweeps(&self.mobs, i, at);
    return engine.vecmath.overlaps(self.mobs.strike_box(i), box);
}

// a gunked mob's attack misfires as it starts: it stalls in sparks and its own blow lands on
// itself, a share by the stacks it held (Status.misfire_share); one stack spent
fn misfire(self: *Game, i: usize) bool {
    const held = self.statuses.spend(Status.Carrier.mob(i));
    if (held == 0) return false;
    const shares = Status.misfire_share;
    const share = shares[@min(held, shares.len - 1)];
    const harm: f32 = @floatFromInt(self.mobs.strike(i).harm);
    self.mobs.stall(i);
    const m = self.mobs.middle(i);
    const dy = self.mobs.row(i).feet_dy;
    self.parts.burst(.spark, .{ m[0], m[1] + dy }, dy, 8, 1.4, 1.2);
    game_sound.play_at(self, .gunk_misfire, m[0]);
    if (self.mobs.drain(i, @intFromFloat(@round(harm * share)))) hits.wreck(self, i);
    return true;
}

// the sap drains each mob by how far it moved this tick, steps and knocks alike; one
// drained to nothing falls as a blow would fell it
fn poison(self: *Game) void {
    for (0..self.mobs.n) |i| {
        const at = self.mobs.middle(i);
        const hp = self.statuses.drain(Status.Carrier.mob(i), at);
        if (hp > 0) game_sound.play_at(self, .sap_drip, at[0]);
        if (self.mobs.drain(i, hp)) hits.wreck(self, i);
    }
}

// the flames eat each burning mob's hp every tick, a crackle at no fixed beat; one burnt to
// nothing falls as a blow would fell it
fn burn(self: *Game) void {
    for (0..self.mobs.n) |i| {
        const c = Status.Carrier.mob(i);
        const hp = self.statuses.burn(c);
        if (self.statuses.stacks(c, .burn) == 0 or !self.mobs.alive(i)) continue;
        if (engine.Rng.hash(
            self.tick,
            crackle_salt +% @as(u32, @intCast(i)),
        ) % crackle_every == 0) {
            game_sound.play_at(self, .burn_crackle, self.mobs.middle(i)[0]);
        }
        if (self.mobs.drain(i, hp)) hits.wreck(self, i);
    }
}

const crackle_every = 12;

pub fn special_effects(self: *Game, i: usize, e: ?mob_types.Event) void {
    const r = &self.mobs;
    const m = r.middle(i);
    const foot = r.foot_y(i);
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
        const back = @Vector(2, f32){ -r.aim[i][0] * 0.2, -r.aim[i][1] * 0.15 };
        const trail = [3]f32{ back[0], back[1], 0.1 };
        if (self.tick % roll_dust_ticks == 0) p.emit(.dust, .{ m[0], foot }, 1, trail);
        if (self.tick % roll_glint_ticks == 0) p.emit(.glint, .{ m[0], foot }, 8, .{ 0, 0, 0 });
    }
    if (r.kind[i] == .collie and self.tick % mob_specials.stray_dot_ticks == 0) {
        if (r.herd.nearest_stray(r, i) == null) return;
        const ring = mob_kinds.table.get(.grazer).lawn.?.herd_px;
        const home = mob_specials.home_middle(r, i);
        const dot: f32 = @floatFromInt(self.tick / mob_specials.stray_dot_ticks % stray_dots);
        const angle = dot * std.math.tau / stray_dots;
        const at = @Vector(2, f32){ home[0] + @cos(angle) * ring, home[1] + @sin(angle) * ring };
        p.emit(.speck, at, 1, .{ 0, 0, 0 });
    }
}

pub fn bumped(self: *Game, i: usize, partner: bool) void {
    const r = &self.mobs;
    const m = r.middle(i);
    const foot = r.foot_y(i);
    particles.spark_off(self, m, foot, m, 6);
    self.parts.burst(.dust, .{ m[0], foot + 1 }, 1, 6, 1.0, 0.3);
    self.shake = hits.shake_ticks;
    if (r.state[i] == .down) particles.burst_off(self, .scrap, m, foot, 8, 1.4);
    if (!partner or r.bump[i] == Mobs.no_bump) return;
    const j = r.bump[i];
    const at = r.middle(j);
    const at_foot = r.foot_y(j);
    particles.spark_off(self, at, at_foot, m, 6);
    if (r.state[j] == .down) {
        particles.burst_off(self, .scrap, at, at_foot, 8, 1.4);
        game_sound.play_at(self, .mob_down, at[0]);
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
        hits.mob_blow(self, j, harm, m, mob_blow_sparks);
    }
    const foot = r.foot_y(i);
    self.shake = hits.shake_ticks;
    if (ring) {
        self.parts.burst(.dust, .{ m[0], foot }, 1, 18, banger_dust_speed / 2, 0.3);
        self.parts.burst(.zap, .{ m[0], foot }, banger_mouth_z / 2, 10, 1.6, 1.4);
        const open = self.hurtable();
        if (open and r.in_ring(i, self.player.feet_middle())) self.mob_hit(harm, m);
        return;
    }
    const c = r.blasters.cone(i);
    const dir = std.math.atan2(c[1], c[0]);
    const half_cone_angle: f32 = std.math.pi / 4.0;
    const mouth = @Vector(2, f32){ m[0] + c[0] * banger_mouth_px, foot + c[1] * banger_mouth_px };
    self.parts.spray(.dust, mouth, 1, 8, dir, half_cone_angle, banger_dust_speed, 0.2);
    for (1..banger_front_rings + 1) |k| for (0..banger_front_rays) |j| {
        const out = b.depth * @as(f32, @floatFromInt(k)) / banger_front_rings;
        const spread = @as(f32, @floatFromInt(j)) / (banger_front_rays - 1) * 2 - 1;
        const a = dir + spread * half_cone_angle;
        const at = @Vector(2, f32){ m[0] + @cos(a) * out, foot + @sin(a) * out * 0.6 };
        self.parts.emit(.dust, at, 1, .{ @cos(a) * 0.8, @sin(a) * 0.5, 0.15 });
    };
    self.parts.spray(.zap, mouth, banger_mouth_z, 10, dir, half_cone_angle * 0.5, 2.4, 0.6);
    self.parts.burst(.arc, mouth, banger_mouth_z, 2, 0.2, 0);
    self.hush.start(m);
    clouds.bang(self, i);
}

pub fn tripod_tick(self: *Game, i: usize, e: ?mob_types.Event) void {
    const r = &self.mobs;
    const f = r.feet(i);
    const p = &self.parts;
    if (e == .plant) for (tripod.feet_px) |o| {
        p.burst(.dust, f + o, 1, 2, 0.35, 0.15);
    };
    if (tripod.stepped(r, i, self.tick + 1)) |leg| {
        const o = tripod.feet_px[leg];
        p.burst(.dust, f + o, 1, 1, 0.3, 0.1);
    }
    const lens = tripod.lens_at(r, i);
    const height = f[1] - lens[1];
    if (r.state[i] == .cool and r.timer[i] > tripod.beam.cool / 3 and self.tick % 5 == 0) {
        const v = [3]f32{ p.range(-0.1, 0.1), 0, p.range(0.15, 0.3) };
        p.emit(.dust, .{ lens[0] + p.range(-3, 3), f[1] }, height + 4, v);
        clouds.puff(self, .smoke, .{ lens[0], f[1] }, clouds.lens_smoke);
    }
    if (r.state[i] != .burst) return;
    if (!r.tripods.of(i).spent) tripod_hit(self, i);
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
    self.shake = hits.shake_ticks;
}

pub fn tripod_hit(self: *Game, i: usize) void {
    const r = &self.mobs;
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
    const feet = self.player.feet();
    const open = self.hurtable();
    const grown = [4]f32{ feet[0] - 2, feet[1] - 2, feet[2] + 4, feet[3] + 4 };
    const on_player = if (open) grid.Sight.enters(line[0], line[1], grown) else null;
    const player = if (on_player) |s| s < first else false;
    if (!player and struck == null) return;
    const d = line[1] - line[0];
    const at_s = if (player) on_player.? else first;
    r.tripods.at(i).beam = .{ line[0][0] + d[0] * at_s, line[0][1] + d[1] * at_s };
    r.tripods.at(i).spent = true;
    if (player) {
        const me = self.player.feet_middle();
        const u = 1 / @max(engine.vecmath.len(d), 0.01);
        self.parts.burst(.spark, me, tripod_chest, 8, 1.4, 1);
        self.mob_hit(tripod.beam.harm, .{ me[0] - d[0] * u, me[1] - d[1] * u });
        return;
    }
    hits.mob_blow(self, struck.?, tripod.beam.harm, f, beam_sparks);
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

fn parry_sound(self: *Game, x: f32) void {
    const pick = parry_rings[parry_ring(self.tick)];
    const pan = sfx.pan_of(x - self.player.feet_middle()[0]);
    const pitch = player_sounds.wander(self, Game.hit_wander);
    for (pick) |s| game_sound.put(self, s, engine.Mixer.full, pan, pitch);
}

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
    const c = if (r.state[i] == .vent) @Vector(2, f32){ -face[0], -face[1] } else face;
    const out: f32 = if (r.state[i] == .down) 0 else banger_mouth_px;
    const at = @Vector(2, f32){ m[0] + c[0] * out, m[1] + r.row(i).feet_dy + c[1] * out };
    const p = &self.parts;
    const v = [3]f32{ c[0] * 0.4 + p.range(-0.2, 0.2), c[1] * 0.3, p.range(0.1, 0.3) };
    p.emit(.dust, at, banger_mouth_z, v);
    clouds.puff(self, .mist, at, clouds.steam_puff);
}
