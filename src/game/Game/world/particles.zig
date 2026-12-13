//! particle recipes: sprays and bursts off bodies, ground, cables and trees

const std = @import("std");
const half_tile = engine.layout.tile_px / 2;
const ambience = @import("../../audio/ambience.zig");
const particles = @import("../../fx/particles.zig");
const combat = @import("../../fight/combat.zig");
const lantern = @import("../forms/lantern.zig");
const Game = @import("../../Game.zig");
const overworld = @import("../../world/overworld.zig");
const player_sounds = @import("player_sounds.zig");
const engine = @import("engine");
const particle_kinds = @import("../../fx/particles/kinds.zig");
const clouds = @import("clouds.zig");
const Status = @import("../fight/Status.zig");
const player_look = @import("../../player/look.zig");
const Player = @import("../../Player.zig");
const art_player = @import("../../art/player.zig");
const fight_status = @import("../../fight/status.zig");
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
pub const zap_extra = 4;
const arc_z = 5;
const contact_px = 6;
// Fallow's poison jet a blade look: drops, the lead's px a tick, its rise; the share of the
// away from the player mixed into the swing's way
// a line of lime drops over one of purple a px under (the jet's body), globs leading it
const jet_drops = [3]usize{ 10, 14, 18 };
const jet_globs = [3]usize{ 2, 3, 4 };
const jet_speed = [3]f32{ 2.0, 2.4, 2.8 };
const jet_tail = 0.2;
const jet_glob_tail = 0.85;
const jet_up = 1.5;
const jet_away = 0.35;
const heel_px = 3;
const crown_rim_left = @Vector(2, f32){ 1, 8 };
const crown_rim_right = @Vector(2, f32){ 25, 31 };
const crown_drip_rows = @Vector(2, f32){ 56, 66 };
// the lantern's embers keep their own night, wider than the sun's dark (lighting.is_night)
const dusk_hour = 19.5;
const dawn_hour = 5.5;
pub const cable_end = @Vector(2, f32){ 5, 4 };

pub fn burst_off(
    self: *Game,
    kind: particle_kinds.Id,
    at: @Vector(2, f32),
    foot: f32,
    n: usize,
    speed: f32,
) void {
    self.parts.burst(kind, .{ at[0], foot + 1 }, foot - at[1], n, speed, 1.2);
}

pub fn spray_off(
    self: *Game,
    kind: particle_kinds.Id,
    at: @Vector(2, f32),
    foot: f32,
    from: @Vector(2, f32),
    n: usize,
) void {
    const dir = std.math.atan2(at[1] - from[1], at[0] - from[0]);
    self.parts.spray(kind, .{ at[0], foot + 1 }, foot - at[1], n, dir, 0.9, 1.1, 1.2);
}

pub fn spark_off(
    self: *Game,
    at: @Vector(2, f32),
    foot: f32,
    from: @Vector(2, f32),
    n: usize,
) void {
    const c = contact(at, foot, from);
    self.parts.emit(.glint, c.ground, c.z, .{ 0, 0, 0 });
    self.parts.spray(.spark, c.ground, c.z, n, c.dir + std.math.pi, 1.3, 1.5, 1.7);
}

// where a blow from `from` meets a body at `at` with its feet at `foot`: the ground under the
// meeting point, its height over it and the blow's angle
const Contact = struct { ground: @Vector(2, f32), z: f32, dir: f32 };

fn contact(at: @Vector(2, f32), foot: f32, from: @Vector(2, f32)) Contact {
    const dir = std.math.atan2(from[1] - at[1], from[0] - at[0]);
    const meet: @Vector(2, f32) = .{
        at[0] + @cos(dir) * contact_px,
        at[1] + @sin(dir) * contact_px / 2,
    };
    return .{ .ground = .{ meet[0], foot + 3 }, .z = foot - meet[1], .dir = dir };
}

// a blade look's hit where the blade meets a target at `at` (its feet at `foot`), struck from
// `from`, with the bits its look throws (kb/design/weapons.txt blade levels); weapons without their
// own blade art show none
pub fn blade_hit(self: *Game, at: @Vector(2, f32), foot: f32, from: @Vector(2, f32)) void {
    const w = self.player.fighter();
    if (!player_look.own_blade(&self.player)) return;
    const look = self.blade_look();
    const c = contact(at, foot, from);
    const ground = c.ground;
    const z = c.z;
    const p = &self.parts;
    const weapon: u4 = @intCast(player_look.blade_class(&self.player));
    // Shepherd's Reach's heavy and heavy2 ring at every level (not its charged or late heavy):
    // the bell is what makes its target annoying
    const bell = w == .reach and (self.player.move == .heavy or self.player.move == .heavy2);
    const shown = if (bell) bell_look else look;
    particles.blade_hit(p, ground, z, weapon, shown, self.player.dir == .left);
    const away = c.dir + std.math.pi;
    for (hit_sprays.get(w)[@min(look, 2)]) |b| {
        const toward = if (b.up) std.math.pi / 2.0 else away;
        p.spray(b.kind, ground, z, b.n, toward, b.spread, b.speed, b.lift);
    }
    if (w == .fallow) poison_jet(self, ground, z, away, @min(look, 2));
}

// Fallow's cut flings poison out along the blade's swing (tipped a little away from the player,
// so it never flies back into them), more of it a level
fn poison_jet(self: *Game, ground: @Vector(2, f32), z: f32, away: f32, level: usize) void {
    const along = swing_dir(&self.player) orelse away;
    const mixed = [2]f32{
        @cos(along) + @cos(away) * jet_away,
        @sin(along) + @sin(away) * jet_away,
    };
    const dir = std.math.atan2(mixed[1], mixed[0]);
    const speed = jet_speed[level];
    const p = &self.parts;
    p.fling(.poison_glob, ground, z, jet_globs[level], dir, speed, jet_glob_tail, jet_up);
    const n = jet_drops[level];
    p.fling(.poison_jet, ground, z, n, dir, speed, jet_tail, jet_up);
    p.fling(.poison_under, ground, z - 1, n, dir, speed, jet_tail, jet_up);
}

// the way the blade's tip moves on screen into this frame (the frame before to this one), the
// view's y as the ground's; null with no tip drawn in either
fn swing_dir(p: *const Player) ?f32 {
    const phase = p.swing_phase();
    if (phase == 0) return null;
    const block = player_look.blade_block(p);
    const own = player_look.smeared(p);
    const dir = player_look.shown_dir(p);
    const now = art_player.sword.frame(block, own, 0, dir, phase) orelse return null;
    const before = art_player.sword.frame(block, own, 0, dir, phase - 1) orelse return null;
    const moved = [2]f32{
        @as(f32, @floatFromInt(now.tip[0])) - @as(f32, @floatFromInt(before.tip[0])),
        @as(f32, @floatFromInt(now.tip[1])) - @as(f32, @floatFromInt(before.tip[1])),
    };
    if (moved[0] == 0 and moved[1] == 0) return null;
    const x = if (dir == .left) -moved[0] else moved[0];
    return std.math.atan2(moved[1], x);
}

/// a spray of bits a blade look throws on a hit; up: straight down the screen, not away
const Spray = struct {
    kind: particle_kinds.Id,
    n: usize,
    spread: f32,
    speed: f32,
    lift: f32,
    up: bool = false,
};

fn spray(kind: particle_kinds.Id, n: usize, spread: f32, speed: f32, lift: f32) Spray {
    return .{ .kind = kind, .n = n, .spread = spread, .speed = speed, .lift = lift };
}

const no_sprays: [3][]const Spray = .{ &.{}, &.{}, &.{} };

/// per weapon, per blade look (0, 1, 2 and up) the bits its hit throws (kb/design/weapons.txt
/// blade levels); a weapon without its own blade art throws none
const hit_sprays = std.EnumArray(combat.Weapon, [3][]const Spray).init(.{
    .hedgecutter = .{
        &.{spray(.spark, 3, 0.6, 1.4, 1.2)},
        &.{},
        &.{.{ .kind = .spark, .n = 3, .spread = 0.5, .speed = 0.8, .lift = 0.4, .up = true }},
    },
    .bridgebreaker = .{
        &.{spray(.clod, 4, 1.0, 1.0, 1.6)},
        &.{spray(.spark, 2, 1.2, 1.6, 1.0)},
        &.{ spray(.paint, span_flakes, 1.4, 1.2, 1.4), spray(.spark, 3, 0.8, 1.6, 1.2) },
    },
    .glowy = .{ &.{}, &.{}, &.{spray(.ember, 3, 0.8, 0.5, 0.6)} },
    // the split half throws steel slivers, the needle and spring shears fleece
    .shears = .{
        &.{spray(.spark, 2, 0.6, 1.2, 1.0)},
        &.{spray(.tuft, 3, 1.0, 0.8, 0.8)},
        &.{ spray(.tuft, 4, 1.2, 0.9, 1.0), spray(.spark, 2, 0.6, 1.4, 1.0) },
    },
    // the plain crook kicks up dust, the bell's sparks of brass, the leaf blade steel and the
    // ribbon's flecks
    .reach = .{
        &.{spray(.dust, 3, 1.2, 0.8, 0.6)},
        &.{spray(.spark, 3, 1.4, 1.0, 1.2)},
        &.{ spray(.spark, 3, 0.6, 1.8, 1.0), spray(.paint, 3, 1.2, 1.0, 1.2) },
    },
    // the field stone throws earth, the hoops spark and chip stone, the millstone blows flour
    .boulderhead = .{
        &.{spray(.clod, 5, 1.2, 1.0, 1.6)},
        &.{ spray(.spark, 3, 1.0, 1.6, 1.2), spray(.shard, 3, 1.2, 1.0, 1.4) },
        &.{ spray(.tuft, 5, 1.6, 0.8, 1.0), spray(.dust, 4, 1.4, 0.6, 0.4) },
    },
    // the bucket hook splashes well water, the grapnel sheds rust, the magnet sparks
    .wellchain = .{
        &.{spray(.drop, 4, 1.0, 0.8, 1.2)},
        &.{spray(.scrap, 4, 1.0, 1.0, 1.2)},
        &.{spray(.spark, 3, 0.8, 1.4, 1.0)},
    },
    // beside its poison spurts (poison_spurts) the rusty iron throws dry chaff of the resting
    // field, the glass withered leaves of its vine
    .fallow = .{
        &.{spray(.chaff, 5, 1.4, 1.0, 1.2)},
        &.{spray(.chaff, 3, 1.4, 1.0, 1.2)},
        &.{spray(.leaf_orange, 3, 1.2, 0.9, 1.4)},
    },
    .moon = no_sprays,
    .dreck = no_sprays,
    .thunder = no_sprays,
    .fire = no_sprays,
    .claws = no_sprays,
    .strikes = no_sprays,
    .beam_blue = no_sprays,
    .beam_red = no_sprays,
    .beam_green = no_sprays,
    .cannon = no_sprays,
    .punch = no_sprays,
});

// Reach level whose hit is the bell's ring rolling out
const bell_look = 1;

// the painted span's flakes: its hit stronger than the others (the user 2026-12-07)
const span_flakes = 8;

pub fn kick_up_ground(self: *Game, at: @Vector(2, f32), dir: f32, spread: f32, n: usize) void {
    const t = overworld.tile_index(at);
    const p = &self.parts;
    const round = spread >= std.math.pi;
    const lead: f32 = if (round) 0 else heel_px;
    const heel = @Vector(2, f32){ at[0] + @cos(dir) * lead, at[1] + @sin(dir) * lead / 2 };
    if (overworld.baked.shallow[t]) {
        return p.spray(.drop, heel, 1, n + 4, dir, spread + 0.9, 0.7, 1.8);
    }
    const under = overworld.baked.surface[t];
    if (under == .wood) return;
    if (self.vitals.wetness > player_sounds.wet_ground) return p.spray(
        .drop,
        heel,
        0,
        n,
        dir,
        spread,
        0.5,
        0.9,
    );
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

/// a flat ring of dust rolling out from `at`, none on water or wet ground
pub fn dust_wave(self: *Game, at: @Vector(2, f32), motes: usize, speed: f32) void {
    const t = overworld.tile_index(at);
    if (overworld.baked.shallow[t] or self.vitals.wetness > player_sounds.wet_ground) return;
    for (0..motes) |i| {
        const turn = @as(f32, @floatFromInt(i)) * std.math.tau / @as(f32, @floatFromInt(motes));
        const out = [2]f32{ @cos(turn) * speed, @sin(turn) * speed * engine.particles.view_squash };
        self.parts.emit(.dust, at, 0, .{ out[0], out[1], 0 });
    }
}

pub fn behind_roll(self: *const Game) f32 {
    const v = self.player.roll_vel;
    if (v[0] == 0 and v[1] == 0) return self.player.dir.angle() + std.math.pi;
    return std.math.atan2(-v[1], -v[0]);
}

pub fn graze(self: *Game, box: [4]f32) void {
    const at = @Vector(2, f32){ box[0] + box[2] / 2, box[1] + box[3] / 2 };
    const t = overworld.tile_index(at);
    if (self.solid[t] or overworld.baked.shallow[t]) return;
    const out = self.player.dir.angle();
    if (self.player.shape().digs) {
        self.parts.spray(.clod, at, 1, 3, out, 0.8, 0.7, 1.1);
        kick_up_ground(self, at, out, 0.8, 2);
        return;
    }
    if (overworld.baked.surface[t] != .grass) return;
    self.parts.spray(.blade, at, 2, 3, out, 1.2, 0.5, 1.1);
}

pub fn bush_bits(self: *Game, p: @Vector(2, f32)) void {
    const foot = p[1] + engine.layout.tile_px - 1;
    burst_off(self, .leaf, .{ p[0] + half_tile, p[1] + 9 }, foot, 6, 1);
    burst_off(self, .blade, .{ p[0] + half_tile, p[1] + 9 }, foot, 4, 0.7);
}

pub fn spawn_cable_sparks(self: *Game) void {
    const me = self.player.feet_middle();
    const p = &self.parts;
    if (!ambience.cable_spark(self.tick)) return;
    for (overworld.baked.buzz) |b| {
        if (!close_by(b, me, drip_reach)) continue;
        const end = b + cable_end;
        p.emit(.arc, end, arc_z, .{ 0, 0, 0 });
        p.burst(.zap, end, arc_z, 4 + p.rand() % (zap_extra + 1), 1, 2.3);
        clouds.puff(self, .smoke, end, clouds.arc_smoke);
    }
}

pub fn spawn_drips(self: *Game) void {
    const me = self.player.feet_middle();
    const p = &self.parts;
    const wet = @max(self.weather().rain(), self.vitals.wetness);
    if (wet <= 0) return;
    for (overworld.baked.trees) |t| {
        if (!close_by(
            .{ t[0] + engine.layout.tile_px, t[1] + 3 * engine.layout.tile_px },
            me,
            drip_reach,
        )) continue;
        if (p.range(0, 1) > wet * drip_rate) continue;
        const rim = if (p.chance(2)) crown_rim_left else crown_rim_right;
        const edge = p.range(rim[0], rim[1]);
        const at: @Vector(2, f32) = .{
            t[0] + edge,
            t[1] + p.range(crown_drip_rows[0], crown_drip_rows[1]),
        };
        p.emit(.drip, at, at[1] - t[1] - crown_bottom, .{ 0, 0, 0 });
    }
}

pub fn spawn_embers(self: *Game) void {
    const p = &self.parts;
    const h = self.hour();
    const dark = h >= dusk_hour or h < dawn_hour;
    if (!dark or self.tick % ember_every != 0) return;
    const fl = lantern.flame(self) orelse return;
    const v = [3]f32{ p.range(-0.2, 0.2), 0, p.range(0.25, 0.4) };
    p.emit(.ember, .{ fl.at[0] + p.range(-1, 1), fl.foot }, fl.foot - fl.at[1], v);
}

// a mob under a status sheds its own particles, more a stack: the moon's cold mist
// sinking off its body, Fallow's poison dripping and bubbling off it, embers off a burning
// one (its flames are drawn, view/fight/status.zig), sparks crawling on a charged one
// what each status sheds off a mob's body: every `every` ticks over its stacks, offset by the
// mob's index times `phase`; a spray drifts `drift`, rises (or sinks) in `rise`, starts at a
// share of the body's height in `z`; charge bursts instead
const StatusParts = struct {
    status: fight_status.Kind,
    part: particle_kinds.Id,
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
    .{
        .status = .charge,
        .part = .zap,
        .every = status_spark_every,
        .phase = 7,
        .z = .{ 0.3, 1 },
        .burst = true,
    },
};

pub fn spawn_status_parts(self: *Game) void {
    const p = &self.parts;
    const r = &self.mobs;
    for (0..r.n) |i| {
        if (!r.alive(i)) continue;
        const c = Status.Carrier.mob(i);
        const b = r.body_of(i);
        for (status_parts) |s| {
            const stacks: u32 = self.statuses.stacks(c, s.status);
            if (stacks == 0 or (self.tick + i * s.phase) % (s.every / stacks) != 0) continue;
            const at = @Vector(2, f32){ b[0] + p.range(s.inset, b[2] - s.inset), b[1] + b[3] };
            if (s.burst) {
                p.burst(s.part, at, p.range(b[3] * s.z[0], b[3] * s.z[1]), 2, 0.6, 1.0);
                continue;
            }
            const drift = p.range(-s.drift, s.drift);
            const rise: f32 = if (s.rise) |up| p.range(up[0], up[1]) else 0;
            const v = [3]f32{ drift, 0, if (s.sinks) -rise else rise };
            p.emit(s.part, at, p.range(b[3] * s.z[0], b[3] * s.z[1]), v);
        }
    }
}

fn close_by(a: @Vector(2, f32), b: @Vector(2, f32), box: @Vector(2, f32)) bool {
    return @abs(a[0] - b[0]) < box[0] and @abs(a[1] - b[1]) < box[1];
}

/// where a footfall's dust kicks up: beside the foot that lands, mirrored walking down
pub fn dust_at(
    f2: [4]f32,
    middle: @Vector(2, f32),
    dir: engine.Strip.Dir,
    second: bool,
) @Vector(2, f32) {
    var side: f32 = if (second) 2 else -2;
    if (dir == .down) side = -side;
    const across = dir == .up or dir == .down;
    return .{
        middle[0] + (if (across) side else 0),
        f2[1] + f2[3] - 1 + (if (across) 0 else side / 2),
    };
}
