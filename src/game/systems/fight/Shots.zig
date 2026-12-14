//! shots in flight: every projectile of the player and the mobs, one kind table

// a kind says how its shots fly and what a hit does; a shot runs its kind's speed curve, one
// speed a tick, and is spent after the last (kb/design/combat.txt shots)
const std = @import("std");
const fight_status = @import("../../fight/status.zig");
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const fight_hits = @import("hits.zig");
const Dummy = @import("../../entities/Dummy.zig");
const Status = @import("Status.zig");

const Shots = @This();

// a long chain's mists (3.5 s each) and a crescent's wakes (one each 8 ticks, 2.5 s) all hang
pub const max = 32;

pub const Side = enum(u1) { player, mob };

pub const Kind = enum(u8) {
    // the moon sword's level 3 heavy: a slow wide slash slowing every body it passes
    moon,
    // the mist a moon sword swing leaves (kb/design/weapons.txt moon sword): level 1 thin, then
    // full
    mist_thin,
    mist,
    // the mist the moon's crescent sheds behind it as it flies, specks off its rim
    wake,
    // Back To Ashes' inferno bomb: lobbed a short way, it bursts where it comes down
    inferno,
    // Back To Ashes' small fireballs, thrown two at a time: each sets what it hits burning
    fire_ball,
    // Glowy's boomerang throw (its charged heavy, kb/design/weapons.txt): out, a rest, home
    glowy,
};

/// a status a shot leaves on a body: `ticks` a stack, up to `max` (one more on a weak mob)
pub const Inflict = struct { kind: fight_status.Kind, ticks: u16, max: u3 };

pub const Spec = struct {
    // px a tick over its life
    speeds: []const f32,
    // its box along the flight and across it, px
    along: f32,
    across: f32,
    // its middle over the ground it flies above, px
    up: f32,
    // the bodies it passes before the next one stops it
    pierce: u4 = 0,
    poise: u8 = 0,
    status: ?Inflict = null,
    // a cloud harms nothing: it leaves its status on each body once, passes bodies, objects
    // and walls and fades out with its curve (drawn as puffs, view/scene.zig)
    cloud: bool = false,
    // a bomb: it stops at a wall, the first body or the end of its flight and bursts there
    // (fire.blast) instead of hitting
    blast: bool = false,
    // it hops along the ground as it flies (the view lifts it, `hop`), a puff at each landing
    bounce: bool = false,
    // a returning blade: going out it rests `hang` ticks where its curve, a wall or the first body
    // stops it, then homes to the hand on `home` (its last speed held) striking every body it
    // passes once, a light blow at `home_share` of the damage (caught: systems/weapons/Glowy.zig)
    home: []const f32 = &.{},
    hang: u8 = 0,
    weight: combat.Weight = .light,
    launch: ?recipes.Id = null,
    hit: ?recipes.Id = null,
    trail: particle_kinds.Id,
    shards: particle_kinds.Id,
    glow_z: f32,
};

pub const specs = std.EnumArray(Kind, Spec).init(.{
    .moon = .{
        .speeds = &ramp(2.4, 0.8, 70),
        .along = 6,
        .across = 28,
        .up = 16,
        .pierce = 3,
        .poise = 2,
        .status = full_mist,
        .launch = .moon_shot,
        .hit = .moon_shot_hit,
        .trail = .slow_mist,
        .shards = .slow_mist,
        .glow_z = 16,
    },
    .mist_thin = mist_of(.{ .kind = .slow, .ticks = 2 * 60, .max = 1 }),
    .mist = mist_of(full_mist),
    .wake = .{
        .speeds = &steady(0, wake_ticks),
        .along = 8,
        .across = 24,
        .up = 16,
        .status = full_mist,
        .cloud = true,
        .hit = .mist_hiss,
        .trail = .slow_mist,
        .shards = .slow_mist,
        .glow_z = 16,
    },
    .inferno = .{
        .speeds = &eased(34, 28),
        .along = 8,
        .across = 8,
        .up = 16,
        .blast = true,
        .launch = .inferno_throw,
        .trail = .ember,
        .shards = .ember,
        .glow_z = 10,
    },
    .fire_ball = .{
        .speeds = &steady(3.0, 36),
        .along = 5,
        .across = 5,
        .up = 8,
        .bounce = true,
        .poise = 1,
        .status = .{ .kind = .burn, .ticks = Status.rules.get(.burn).ticks, .max = 3 },
        .launch = .fire_ball_throw,
        .hit = .fire_ball_hit,
        .trail = .flame,
        .shards = .ember,
        .glow_z = 10,
    },
    // the user 2026-12-13: "much heavier and not so far, use a better acceleration curve": 56 px
    // out slowing hard (ease out cubic), a rest, home speeding up (ease in quad) to its top
    .glowy = .{
        .speeds = &launched(56, 16),
        .home = &rising(7.5, 14),
        .hang = 5,
        .along = 12,
        .across = 12,
        .up = 10,
        .poise = 6,
        .weight = .heavy,
        .hit = .sizzle_hit,
        .trail = .glint,
        .shards = .spark,
        .glow_z = 10,
    },
});

pub const home_share = 2;
// sparks the thrown blade strikes off a wall
const wall_sparks = 4;
const art_burn = 1;

/// a lobbed bomb's height over the ground through its flight: up and down, highest halfway,
/// the arc steep (the view and the flames it sheds share it)
pub fn lob(age: u16, life: usize) f32 {
    const share = @as(f32, @floatFromInt(age)) / @as(f32, @floatFromInt(life));
    return lob_px * @sin(std.math.pi * share);
}

const lob_px = 12;

/// a bouncing shot's height over the ground: hops of `hop_ticks`, each a little lower
pub fn hop(age: u16, life: usize) f32 {
    const share = @as(f32, @floatFromInt(age % hop_ticks)) / hop_ticks;
    const fade = 1 - 0.5 * @as(f32, @floatFromInt(age)) / @as(f32, @floatFromInt(life));
    return hop_px * fade * @sin(std.math.pi * share);
}

pub const hop_ticks = 10;
const hop_px = 7;

// `ticks` speeds covering `px` slow at the start and the end, fastest halfway: a heavy throw
fn eased(comptime px: f32, comptime ticks: usize) [ticks]f32 {
    var out: [ticks]f32 = undefined;
    var sum: f32 = 0;
    for (&out, 0..) |*speed, k| {
        const share = (@as(f32, @floatFromInt(k)) + 0.5) / ticks;
        speed.* = @sin(std.math.pi * share);
        sum += speed.*;
    }
    for (&out) |*speed| speed.* *= px / sum;
    return out;
}

// the moon sword's mist drifts a little forward, slowing to a stop as it fades (the user
// 2026-12-08: "a bit projectily"), about 20 px over 2 s
// how long a swing's mist and a crescent's wake hang (the user 2026-12-13: they vanished too
// quickly at 2 s and 1.25 s)
const mist_ticks = 3.5 * 60;
const wake_ticks = 2.5 * 60;
const full_mist: Inflict = .{ .kind = .slow, .ticks = Status.rules.get(.slow).ticks, .max = 2 };

fn mist_of(status: Inflict) Spec {
    return .{
        .speeds = &ramp(0.3, 0.01, mist_ticks),
        .along = 14,
        .across = 30,
        .up = 6,
        .status = status,
        .cloud = true,
        .hit = .mist_hiss,
        .trail = .slow_mist,
        .shards = .slow_mist,
        .glow_z = 6,
    };
}

// `ticks` speeds covering `px` after the unused first, fastest at once and slowing to a stop
// (ease out cubic)
fn launched(comptime px: f32, comptime ticks: usize) [ticks + 1]f32 {
    var out: [ticks + 1]f32 = undefined;
    out[0] = 0;
    const steps: f32 = ticks;
    for (out[1..], 0..) |*speed, k| {
        const left = 1 - k / steps;
        const next = 1 - (k + 1) / steps;
        speed.* = px * (left * left * left - next * next * next);
    }
    return out;
}

// speeds rising evenly to `top` over `ticks`: the distance grows with the square (ease in quad)
fn rising(comptime top: f32, comptime ticks: usize) [ticks]f32 {
    var out: [ticks]f32 = undefined;
    for (&out, 1..) |*speed, k| speed.* = top * k / ticks;
    return out;
}

fn steady(comptime px: f32, comptime ticks: usize) [ticks]f32 {
    return @splat(px);
}

fn ramp(comptime from: f32, comptime to: f32, comptime ticks: usize) [ticks]f32 {
    var out: [ticks]f32 = undefined;
    const last: f32 = ticks - 1;
    for (&out, 0..) |*speed, k| speed.* = from + (to - from) * @as(f32, @floatFromInt(k)) / last;
    return out;
}

/// the bodies a shot already hit: mob i at bit i, the dummy at `dummy_bit`
const Struck = std.bit_set.Integer(mob_types.max + 1);
const dummy_bit = mob_types.max;

n: usize = 0,
kind: [max]Kind = undefined,
side: [max]Side = undefined,
pos: [max]@Vector(2, f32) = undefined,
dir: [max]@Vector(2, f32) = undefined,
age: [max]u16 = undefined,
// the hp it takes from what it strikes
damage: [max]u16 = undefined,
pierce: [max]u4 = undefined,
struck: [max]Struck = undefined,

/// a new shot from `at` (its middle in the air) going `dir` (a unit vector); the oldest makes
/// room
pub fn spawn(
    self: *Shots,
    kind: Kind,
    side: Side,
    at: @Vector(2, f32),
    dir: @Vector(2, f32),
    damage: u16,
) void {
    if (self.n == max) self.kill(0);

    self.kind[self.n] = kind;
    self.side[self.n] = side;
    self.pos[self.n] = at;
    self.dir[self.n] = dir;
    self.age[self.n] = 0;
    self.damage[self.n] = damage;
    self.pierce[self.n] = specs.get(kind).pierce;
    self.struck[self.n] = .empty;
    self.n += 1;
}

/// one tick of flight on each shot's curve; spent shots are gone, a returning one homes on
pub fn fly(self: *Shots) void {
    var i: usize = 0;
    while (i < self.n) {
        const spec = specs.get(self.kind[i]);
        self.age[i] +|= 1;
        if (self.age[i] >= spec.speeds.len and spec.home.len == 0) {
            self.kill(i);
            continue;
        }

        const speed = speed_at(spec, self.age[i]);
        self.pos[i] = .{
            self.pos[i][0] + self.dir[i][0] * speed,
            self.pos[i][1] + self.dir[i][1] * speed,
        };
        i += 1;
    }
}

/// px a shot of `spec` flies at `age`: its curve, a returning one's rest, then its way home
pub fn speed_at(spec: Spec, age: u16) f32 {
    if (age < spec.speeds.len) return spec.speeds[age];
    const home = age - spec.speeds.len;
    if (home < spec.hang) return 0;
    return spec.home[@min(home - spec.hang, spec.home.len - 1)];
}

/// a returning shot on its way to the hand
pub fn homing(self: *const Shots, i: usize) bool {
    const spec = specs.get(self.kind[i]);
    return spec.home.len > 0 and self.age[i] >= spec.speeds.len + spec.hang;
}

/// a returning shot stops where it is and rests, then homes
pub fn rest(self: *Shots, i: usize) void {
    self.age[i] = @intCast(specs.get(self.kind[i]).speeds.len);
}

/// a returning shot turns home at once
pub fn recall(self: *Shots, i: usize) void {
    const spec = specs.get(self.kind[i]);
    self.age[i] = @max(self.age[i], @as(u16, @intCast(spec.speeds.len + spec.hang)));
}

/// removes the shot at `i`, keeping the order of the rest
pub fn kill(self: *Shots, i: usize) void {
    const columns = .{
        &self.kind, &self.side,   &self.pos,    &self.dir,
        &self.age,  &self.damage, &self.pierce, &self.struck,
    };
    inline for (columns) |column| {
        const Cell = @TypeOf(column[0]);
        std.mem.copyForwards(Cell, column[i .. self.n - 1], column[i + 1 .. self.n]);
    }
    self.n -= 1;
}

/// its box in the air: `along` on the axis it mostly flies
pub fn box(self: *const Shots, i: usize) [4]f32 {
    const spec = specs.get(self.kind[i]);
    const level = @abs(self.dir[i][0]) >= @abs(self.dir[i][1]);
    const width = if (level) spec.along else spec.across;
    const height = if (level) spec.across else spec.along;
    const middle = self.pos[i];
    return .{ middle[0] - width / 2, middle[1] - height / 2, width, height };
}

/// where a wall stops it, its reach passing wall edges: on the ground line a level flight runs
/// along, at its drawn middle up or down the screen (it stops where it is seen to reach)
fn core(self: *const Shots, i: usize) [4]f32 {
    const spec = specs.get(self.kind[i]);
    const level = @abs(self.dir[i][0]) >= @abs(self.dir[i][1]);
    const drop: f32 = if (level) spec.up else 0;
    const x = self.pos[i][0] - spec.along / 2;
    const y = self.pos[i][1] + drop - spec.along / 2;
    return .{ x, y, spec.along, spec.along };
}

/// where the shot came from this tick: hits push away from it
fn back(self: *const Shots, i: usize) @Vector(2, f32) {
    const speed = @max(1, speed_at(specs.get(self.kind[i]), self.age[i]));
    return .{ self.pos[i][0] - self.dir[i][0] * speed, self.pos[i][1] - self.dir[i][1] * speed };
}

/// a shot from the player or a mob, with its launch sound
pub fn shoot(
    game: *Game,
    kind: Kind,
    side: Side,
    at: @Vector(2, f32),
    dir: @Vector(2, f32),
    damage: u16,
) void {
    game.shots.spawn(kind, side, at, dir, damage);
    const launch = specs.get(kind).launch orelse return;
    switch (side) {
        .player => game.sounds.insert(launch),
        .mob => game_sound.play_at(game, launch, at[0]),
    }
}

/// one tick: shots fly, trail, hit; a stopped shot bursts where it ends
pub fn step(game: *Game) void {
    const shots = &game.shots;
    shots.fly();

    if (game.tick % 2 == 0) for (0..shots.n) |i| {
        const spec = specs.get(shots.kind[i]);
        if (spec.cloud) continue;
        const parts = &game.parts;
        const velocity = [3]f32{
            parts.range(-0.2, 0.2),
            parts.range(-0.1, 0.1),
            parts.range(-0.1, 0.1),
        };
        const ground = [2]f32{ shots.pos[i][0], shots.pos[i][1] + spec.up };
        parts.emit(spec.trail, ground, spec.glow_z, velocity);
    };

    var i: usize = 0;
    while (i < shots.n) {
        if (!strike(game, i)) {
            i += 1;
            continue;
        }
        const spec = specs.get(shots.kind[i]);
        const at = shots.pos[i];
        const ground = @Vector(2, f32){ at[0], at[1] + spec.up };
        if (spec.blast) {
            const damage = shots.damage[i];
            shots.kill(i);
            fire.blast(game, ground, damage);
            continue;
        }
        game.parts.burst(spec.trail, ground, spec.glow_z, 8, 1.2, 0);
        game.parts.burst(spec.shards, ground, spec.glow_z, 3, 1, 0.8);
        if (spec.hit) |sound| game_sound.play_at(game, sound, at[0]);
        shots.kill(i);
    }
}

/// what a shot hits; true when it stops
fn strike(game: *Game, i: usize) bool {
    const shots = &game.shots;
    const spec = specs.get(shots.kind[i]);
    const bounds = shots.box(i);
    if (spec.cloud) {
        settle(game, i, spec);
        return false;
    }
    if (spec.blast) {
        const last = shots.age[i] + 1 >= spec.speeds.len;
        return last or grid.Tiles.first_solid_in(&game.solid, shots.core(i)) != null or
            target(game, bounds, shots.struck[i]) != null;
    }
    if (spec.home.len > 0) {
        strike_returning(game, i, spec);
        return false;
    }
    if (grid.Tiles.first_solid_in(&game.solid, shots.core(i)) != null) return true;
    if (shots.side[i] == .mob) return strike_player(game, i, spec);

    while (target(game, bounds, shots.struck[i])) |body| {
        switch (body) {
            .object => |object| {
                if (!fight_hits.hit_object(game, object) or spec.pierce == 0) return true;
                continue;
            },
            .dummy => {
                const side: i8 = if (shots.dir[i][0] < 0) -1 else 1;
                fight_hits.hit_dummy(game, side, shots.damage[i], .light);
                shots.struck[i].set(dummy_bit);
            },
            .mob => |mob| {
                const damage = shots.damage[i];
                const from = shots.back(i);
                _ = fight_hits.hit_mob(game, mob, .light, damage, spec.poise, from, spec.hit.?);
                _ = inflict(game, mob, spec);
                shots.struck[i].set(mob);
            },
        }
        if (shots.pierce[i] == 0) return true;
        shots.pierce[i] -= 1;
    }
    return false;
}

// going out the first body or wall stops it (it rests there), a heavy blow; homing it passes
// walls and objects and strikes each body once, a light blow at a share of the damage
fn strike_returning(game: *Game, i: usize, spec: Spec) void {
    const shots = &game.shots;
    const out = shots.age[i] < spec.speeds.len;
    if (out and grid.Tiles.first_solid_in(&game.solid, shots.core(i)) != null) {
        shots.rest(i);
        const ground = shots.pos[i] + @Vector(2, f32){ 0, spec.up };
        game.parts.burst(spec.shards, ground, spec.glow_z, wall_sparks, 1, 0.8);
        game_sound.play_at(game, .glowy_wall, ground[0]);
        return;
    }
    if (!out and !shots.homing(i)) return;

    const weight: combat.Weight = if (out) spec.weight else .light;
    const damage = if (out) shots.damage[i] else shots.damage[i] / home_share;
    while (target(game, shots.box(i), shots.struck[i])) |body| {
        switch (body) {
            .object => |object| {
                if (!out) return;
                _ = fight_hits.hit_object(game, object);
            },
            .dummy => {
                const side: i8 = if (shots.dir[i][0] < 0) -1 else 1;
                fight_hits.hit_dummy(game, side, damage, weight);
                shots.struck[i].set(dummy_bit);
            },
            .mob => |mob| {
                const bite: recipes.Id = if (out) .glowy_stick else spec.hit.?;
                _ = fight_hits.hit_mob(game, mob, weight, damage, spec.poise, shots.back(i), bite);
                shots.struck[i].set(mob);
                // Glowy's level 3: what the thrown blade strikes burns
                if (game.skilltree.has_class_art(.glowy)) fire.ignite(game, mob, art_burn);
            },
        }
        if (out) {
            shots.rest(i);
            return;
        }
    }
}

// a mob's shot hits the player's feet under it; a roll lets it pass
fn strike_player(game: *Game, i: usize, spec: Spec) bool {
    const shots = &game.shots;
    const bounds = shots.box(i);
    const ground = [4]f32{ bounds[0], bounds[1] + spec.up, bounds[2], bounds[3] };
    if (!engine.vecmath.overlaps(ground, game.player.feet())) return false;
    if (!game.hurtable()) return false;

    game.mob_hit(shots.damage[i], shots.back(i));
    if (spec.status) |status| game.statuses.add(.player, status.kind, status.ticks, status.max);
    return true;
}

/// whether the mob took the status (an immune one does not)
fn inflict(game: *Game, mob: usize, spec: Spec) bool {
    const status = spec.status orelse return false;
    if (!game.mobs.alive(mob)) return false;
    const most = Status.max_of(game.mobs.kind[mob], status.kind, status.max);
    game.statuses.add(.mob(mob), status.kind, status.ticks, most);
    return most > 0;
}

// a cloud over mobs: each takes its status once, heard as it settles; the dummy and
// objects are passed by
fn settle(game: *Game, i: usize, spec: Spec) void {
    const shots = &game.shots;
    const area = shots.box(i);
    for (0..game.mobs.n) |mob| {
        if (shots.struck[i].isSet(mob) or !game.mobs.alive(mob)) continue;
        if (!engine.vecmath.overlaps(area, game.mobs.body_of(mob))) continue;
        shots.struck[i].set(mob);
        if (!inflict(game, mob, spec)) continue;
        if (spec.hit) |sound| game_sound.play_at(game, sound, game.mobs.middle(mob)[0]);
    }
}

/// the first body in `area` the shot has not hit yet: the dummy, a mob, a standing object
pub fn target(game: *const Game, area: [4]f32, struck: Struck) ?fight_hits.Target {
    const on_dummy = !struck.isSet(dummy_bit) and
        engine.vecmath.overlaps(area, Dummy.body(overworld.baked.dummy));
    if (on_dummy) return .dummy;

    for (0..game.mobs.n) |mob| {
        if (struck.isSet(mob) or !game.mobs.alive(mob)) continue;
        if (engine.vecmath.overlaps(area, game.mobs.body_of(mob))) return .{ .mob = @intCast(mob) };
    }
    for (overworld.baked.obj_pos, 0..) |spot, object| {
        if (game.progress.gone.isSet(object)) continue;
        if (engine.vecmath.overlaps(area, fight_hits.object_box(spot))) {
            return .{ .object = @intCast(object) };
        }
    }
    return null;
}

const t = std.testing;

test "shots: a steady one flies straight and runs out, the oldest makes room" {
    var shots: Shots = .{};
    shots.spawn(.fire_ball, .player, .{ 10, 10 }, .{ 1, 0 }, 10);
    shots.fly();
    const speed = specs.get(.fire_ball).speeds[1];
    try t.expectEqual(@Vector(2, f32){ 10 + speed, 10 }, shots.pos[0]);
    for (0..specs.get(.fire_ball).speeds.len) |_| shots.fly();
    try t.expectEqual(@as(usize, 0), shots.n);

    for (0..max + 1) |shot| {
        shots.spawn(.fire_ball, .player, .{ @floatFromInt(shot), 0 }, .{ 0, 1 }, 1);
    }
    try t.expectEqual(@as(usize, max), shots.n);
    try t.expectEqual(@as(f32, 1), shots.pos[0][0]);
    shots.kill(2);
    try t.expectEqual(@as(f32, 4), shots.pos[2][0]);
}

test "shots: the moon slash slows down over its curve and lies across its flight" {
    var shots: Shots = .{};
    shots.spawn(.moon, .player, .{ 0, 0 }, .{ 0, 1 }, 1);
    shots.fly();
    const early = shots.pos[0][1];
    for (0..10) |_| shots.fly();
    const before = shots.pos[0][1];
    shots.fly();
    try t.expect(shots.pos[0][1] - before < early);

    const bounds = shots.box(0);
    try t.expectEqual(specs.get(.moon).across, bounds[2]);
    try t.expectEqual(specs.get(.moon).along, bounds[3]);
}

test "shots: no kind moves further than its own box in a tick: none skips a thin wall" {
    for (std.enums.values(Kind)) |kind| {
        const spec = specs.get(kind);
        try t.expect(spec.speeds.len > 1);
        for (spec.speeds) |speed| try t.expect(speed >= 0 and speed <= spec.along);
        for (spec.home) |speed| try t.expect(speed > 0 and speed <= spec.along);
    }
}

const test_util = @import("../test_util.zig");
const recipes = @import("recipes");
const engine = @import("engine");
const mob_types = @import("../../entities/mobs/types.zig");
const fire = @import("../scrolls/fire.zig");
const grid = @import("../../world/overworld/grid.zig");
const particle_kinds = @import("../../fx/particles/kinds.zig");
const game_sound = @import("../audio/sound.zig");
const combat = @import("../../fight/combat.zig");

fn two_grazers(game: *Game) @Vector(2, f32) {
    const mob_at = test_util.mob_target(game, 70);
    game.mobs.n = 2;
    game.mobs.kind[1] = game.mobs.kind[0];
    game.mobs.hp[1] = game.mobs.hp[0];
    test_util.still(game, 1);
    game.mobs.pos[1] = .{ game.mobs.pos[0][0] + 24, game.mobs.pos[0][1] };
    return mob_at;
}

test "shots: the moon slash passes two mobs, hits each once and slows them" {
    var game = Game.init_plain();
    const mob_at = two_grazers(&game);
    const hp = game.mobs.hp[0];
    game.shots.spawn(.moon, .player, .{ mob_at[0] - 40, mob_at[1] }, .{ 1, 0 }, 10);
    for (0..specs.get(.moon).speeds.len) |_| step(&game);
    for (0..2) |mob| {
        try t.expectEqual(hp - 10, game.mobs.hp[mob]);
        const most = Status.max_for(game.mobs.kind[mob], .slow);
        try t.expectEqual(@min(most, 1), game.statuses.stacks(.mob(mob), .slow));
    }
}

test "shots: the mist hisses as it slows a mob, never over one immune to it" {
    var game = Game.init_plain();
    const mob_at = two_grazers(&game);
    game.mobs.kind[1] = .kite;
    try t.expectEqual(0, Status.max_for(.kite, .slow));
    game.shots.spawn(.mist, .player, game.mobs.middle(1), .{ 1, 0 }, 0);
    step(&game);
    try t.expect(!game.sounds.contains(.mist_hiss));

    game.shots.spawn(.mist, .player, mob_at, .{ 1, 0 }, 0);
    step(&game);
    try t.expect(game.sounds.contains(.mist_hiss));
    try t.expectEqual(1, game.statuses.stacks(.mob(0), .slow));
}

test "shots: a fireball stops at the first mob" {
    var game = Game.init_plain();
    const mob_at = two_grazers(&game);
    const hp = game.mobs.hp[0];
    game.shots.spawn(.fire_ball, .player, .{ mob_at[0] - 40, mob_at[1] }, .{ 1, 0 }, 10);
    for (0..specs.get(.fire_ball).speeds.len) |_| step(&game);
    try t.expectEqual(hp - 10, game.mobs.hp[0]);
    try t.expectEqual(hp, game.mobs.hp[1]);
    try t.expectEqual(@as(usize, 0), game.shots.n);
}

test "shots: a mob's shot hurts the player, not while the player is spared" {
    var game = Game.init_plain();
    const feet = game.player.feet_middle();
    const up = specs.get(.fire_ball).up;
    const health = game.vitals.health;
    game.vitals.hurt_cool = 60_000;
    game.shots.spawn(.fire_ball, .mob, .{ feet[0] - 20, feet[1] - up }, .{ 1, 0 }, 20);
    for (0..12) |_| step(&game);
    try t.expectEqual(health, game.vitals.health);
    try t.expectEqual(@as(usize, 1), game.shots.n);

    game.vitals.hurt_cool = 0;
    game.shots.n = 0;
    game.shots.spawn(.fire_ball, .mob, .{ feet[0] - 20, feet[1] - up }, .{ 1, 0 }, 20);
    for (0..12) |_| step(&game);
    try t.expectEqual(health - 20, game.vitals.health);
    try t.expectEqual(@as(usize, 0), game.shots.n);
}

test "shots: fuzz, a live shot's bodies hit and its pierce left always sum to its kind's pierce" {
    var game = Game.init_plain();
    var prng = std.Random.DefaultPrng.init(0x5407);
    const random = prng.random();
    const around = game.player.feet_middle();
    for (0..game.mobs.n) |mob| {
        test_util.still(&game, mob);
        const dx = random.float(f32) * 120 - 60;
        const dy = random.float(f32) * 80 - 40;
        game.mobs.pos[mob] = .{ around[0] + dx, around[1] + dy };
    }

    const kinds = std.enums.values(Kind);
    for (0..400) |tick| {
        if (tick % 3 == 0) {
            const angle = random.float(f32) * std.math.tau;
            const at = @Vector(2, f32){ around[0] + random.float(f32) * 40 - 20, around[1] - 10 };
            const kind = kinds[random.uintLessThan(usize, kinds.len)];
            game.shots.spawn(kind, .player, at, .{ @cos(angle), @sin(angle) }, 10);
        }
        step(&game);
        for (0..game.shots.n) |i| {
            const spec = specs.get(game.shots.kind[i]);
            if (spec.cloud or spec.home.len > 0) continue;
            const bodies = game.shots.struck[i].count();
            try t.expectEqual(spec.pierce, bodies + game.shots.pierce[i]);
        }
    }
}

test "shots: a wall beside the crescent's line lets it pass, a wall on the line stops it" {
    var game = Game.init_plain();
    game.solid = @splat(false);
    game.progress.gone = .full;
    game.mobs.n = 0;
    const tile = engine.layout.tile_px;
    const row = 20;
    const ground_y = row * tile + tile / 2;
    const up = specs.get(.moon).up;
    const above = overworld.tile_index(.{ 10 * tile, (row - 1) * tile });
    game.solid[above] = true;
    game.shots.spawn(.moon, .player, .{ 7 * tile, ground_y - up }, .{ 1, 0 }, 10);
    for (0..40) |_| step(&game);
    try t.expectEqual(@as(usize, 1), game.shots.n);

    game.solid[overworld.tile_index(.{ 10 * tile, row * tile })] = true;
    game.shots.n = 0;
    game.shots.spawn(.moon, .player, .{ 7 * tile, ground_y - up }, .{ 1, 0 }, 10);
    for (0..40) |_| step(&game);
    try t.expectEqual(@as(usize, 0), game.shots.n);
}
