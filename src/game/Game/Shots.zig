//! shots in flight: every projectile of the player and the machines, one kind table

// a kind says how its shots fly and what a hit does; a shot runs its kind's speed curve, one
// speed a tick, and is spent after the last (kb/design.txt shots)
const std = @import("std");
const sfx = @import("../audio/sfx.zig");
const particles = @import("../land/particles.zig");
const world_mod = @import("../land/world.zig");
const robots_mod = @import("../machines/robots.zig");
const combat = @import("../fight/combat.zig");
const Game = @import("../Game.zig");
const Hits = @import("Hits.zig");
const Dummy = @import("Dummy.zig");
const Status = @import("Status.zig");

const Shots = @This();

pub const max = 16;

pub const Side = enum(u1) { player, machine };

pub const Kind = enum(u8) {
    // A Billion Volt's forked bolts: they charge what they hit and jump on to charged mobs
    fork,
    fork_big,
    // the moon sword's level 3 heavy: a slow wide slash slowing every body it passes
    moon,
    // the mist a moon sword swing leaves (kb/design.txt moon sword): level 1 thin, then full
    mist_thin,
    mist,
    // Back To Ashes' inferno bomb: lobbed a short way, it bursts where it comes down
    inferno,
    // Back To Ashes' small fireballs, thrown two at a time: each sets what it hits burning
    fire_ball,
};

/// a status a shot leaves on a body: `ticks` a stack, up to `max` (one more on a weak mob)
pub const Inflict = struct { kind: Status.Kind, ticks: u16, max: u3 };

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
    // (Fire.blast) instead of hitting
    blast: bool = false,
    // a forked bolt: from a mob it hits it jumps on this many times, each to the nearest
    // charged mob in reach (Thunder.jump)
    jumps: u2 = 0,
    launch: ?sfx.Sfx = null,
    hit: ?sfx.Sfx = null,
    trail: particles.Kind,
    shards: particles.Kind,
    glow_z: f32,
};

pub const specs = std.EnumArray(Kind, Spec).init(.{
    .fork = fork_of(1),
    .fork_big = fork_of(2),
    .moon = .{
        .speeds = &ramp(2.4, 0.8, 70),
        .along = 6,
        .across = 28,
        .up = 8,
        .pierce = 3,
        .poise = 2,
        .status = full_mist,
        .launch = .moon_shot,
        .hit = .moon_shot_hit,
        .trail = .mist,
        .shards = .mist,
        .glow_z = 16,
    },
    .mist_thin = mist_of(.{ .kind = .slow, .ticks = 2 * 60, .max = 1 }),
    .mist = mist_of(full_mist),
    .inferno = .{
        .speeds = &eased(34, 28),
        .along = 8,
        .across = 8,
        .up = 8,
        .blast = true,
        .launch = .inferno_throw,
        .trail = .ember,
        .shards = .ember,
        .glow_z = 10,
    },
    .fire_ball = .{
        .speeds = &steady(3.2, 32),
        .along = 5,
        .across = 5,
        .up = 9,
        .poise = 1,
        .status = .{ .kind = .burn, .ticks = Status.rules.get(.burn).ticks, .max = 3 },
        .launch = .fire_ball_throw,
        .hit = .fire_ball_hit,
        .trail = .flame,
        .shards = .ember,
        .glow_z = 10,
    },
});

/// a lobbed bomb's height over the ground through its flight: up and down, highest halfway,
/// the arc steep (the view and the flames it sheds share it)
pub fn lob(age: u16, life: usize) f32 {
    const f = @as(f32, @floatFromInt(age)) / @as(f32, @floatFromInt(life));
    return lob_px * @sin(std.math.pi * f);
}

pub const lob_px = 24;

// `ticks` speeds covering `px` slow at the start and the end, fastest halfway: a heavy throw
fn eased(comptime px: f32, comptime ticks: usize) [ticks]f32 {
    var out: [ticks]f32 = undefined;
    var sum: f32 = 0;
    for (&out, 0..) |*speed, k| {
        const f = (@as(f32, @floatFromInt(k)) + 0.5) / ticks;
        speed.* = @sin(std.math.pi * f);
        sum += speed.*;
    }
    for (&out) |*speed| speed.* *= px / sum;
    return out;
}

fn fork_of(comptime jumps: u2) Spec {
    return .{
        .speeds = &steady(3.5, 45),
        .along = 6,
        .across = 6,
        .up = 10,
        .poise = combat.bolt_poise,
        .status = .{ .kind = .charge, .ticks = Status.rules.get(.charge).ticks, .max = 3 },
        .jumps = jumps,
        .launch = .fork_crackle,
        .hit = .bolt_hit,
        .trail = .zap,
        .shards = .zap,
        .glow_z = 20,
    };
}

// the moon sword's mist drifts a little forward, slowing to a stop as it fades (the user
// 2026-12-08: "a bit projectily"), about 20 px over 2 s
const full_mist: Inflict = .{ .kind = .slow, .ticks = Status.rules.get(.slow).ticks, .max = 2 };

fn mist_of(status: Inflict) Spec {
    return .{
        .speeds = &ramp(0.4, 0.02, 2 * 60),
        .along = 14,
        .across = 30,
        .up = 6,
        .status = status,
        .cloud = true,
        .hit = .mist_hiss,
        .trail = .mist,
        .shards = .mist,
        .glow_z = 6,
    };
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

/// the bodies a shot already hit: machine i at bit i, the dummy at `dummy_bit`
pub const Struck = std.bit_set.Integer(robots_mod.max + 1);
pub const dummy_bit = robots_mod.max;

n: usize = 0,
kind: [max]Kind = undefined,
side: [max]Side = undefined,
pos: [max][2]f32 = undefined,
dir: [max][2]f32 = undefined,
age: [max]u16 = undefined,
// the player's in damage, a machine's in half hearts
damage: [max]u8 = undefined,
pierce: [max]u4 = undefined,
struck: [max]Struck = undefined,

/// a new shot from `at` (its middle in the air) going `dir` (a unit vector); the oldest makes
/// room
pub fn spawn(s: *Shots, kind: Kind, side: Side, at: [2]f32, dir: [2]f32, damage: u8) void {
    if (s.n == max) s.kill(0);

    s.kind[s.n] = kind;
    s.side[s.n] = side;
    s.pos[s.n] = at;
    s.dir[s.n] = dir;
    s.age[s.n] = 0;
    s.damage[s.n] = damage;
    s.pierce[s.n] = specs.get(kind).pierce;
    s.struck[s.n] = .empty;
    s.n += 1;
}

/// one tick of flight on each shot's curve; spent shots are gone
pub fn fly(s: *Shots) void {
    var i: usize = 0;
    while (i < s.n) {
        const speeds = specs.get(s.kind[i]).speeds;
        s.age[i] += 1;
        if (s.age[i] >= speeds.len) {
            s.kill(i);
            continue;
        }

        const speed = speeds[s.age[i]];
        s.pos[i] = .{ s.pos[i][0] + s.dir[i][0] * speed, s.pos[i][1] + s.dir[i][1] * speed };
        i += 1;
    }
}

/// removes the shot at `i`, keeping the order of the rest
pub fn kill(s: *Shots, i: usize) void {
    const columns = .{ &s.kind, &s.side, &s.pos, &s.dir, &s.age, &s.damage, &s.pierce, &s.struck };
    inline for (columns) |column| {
        const Cell = @TypeOf(column[0]);
        std.mem.copyForwards(Cell, column[i .. s.n - 1], column[i + 1 .. s.n]);
    }
    s.n -= 1;
}

/// its box in the air: `along` on the axis it mostly flies
pub fn box(s: *const Shots, i: usize) [4]f32 {
    const spec = specs.get(s.kind[i]);
    const level = @abs(s.dir[i][0]) >= @abs(s.dir[i][1]);
    const w = if (level) spec.along else spec.across;
    const h = if (level) spec.across else spec.along;
    const middle = s.pos[i];
    return .{ middle[0] - w / 2, middle[1] - h / 2, w, h };
}

/// where the shot came from this tick: hits push away from it
fn back(s: *const Shots, i: usize) [2]f32 {
    const speed = specs.get(s.kind[i]).speeds[s.age[i]];
    return .{ s.pos[i][0] - s.dir[i][0] * speed, s.pos[i][1] - s.dir[i][1] * speed };
}

/// a shot from the player or a machine, with its launch sound
pub fn shoot(game: *Game, kind: Kind, side: Side, at: [2]f32, dir: [2]f32, damage: u8) void {
    game.shots.spawn(kind, side, at, dir, damage);
    const launch = specs.get(kind).launch orelse return;
    switch (side) {
        .player => game.sounds.insert(launch),
        .machine => game.play_at(launch, at[0]),
    }
}

/// one tick: shots fly, trail, hit; a stopped shot bursts where it ends
pub fn step(game: *Game) void {
    const s = &game.shots;
    s.fly();

    if (game.tick % 2 == 0) for (0..s.n) |i| {
        const spec = specs.get(s.kind[i]);
        if (spec.cloud) continue;
        const p = &game.parts;
        const v = [3]f32{ p.range(-0.2, 0.2), p.range(-0.1, 0.1), p.range(-0.1, 0.1) };
        p.emit(spec.trail, .{ s.pos[i][0], s.pos[i][1] + spec.up }, spec.glow_z, v);
    };

    var i: usize = 0;
    while (i < s.n) {
        if (!strike(game, i)) {
            i += 1;
            continue;
        }
        const spec = specs.get(s.kind[i]);
        const at = s.pos[i];
        const ground = [2]f32{ at[0], at[1] + spec.up };
        if (spec.blast) {
            const damage = s.damage[i];
            s.kill(i);
            Game.Fire.blast(game, ground, damage);
            continue;
        }
        game.parts.burst(spec.trail, ground, spec.glow_z, 8, 1.2, 0);
        game.parts.burst(spec.shards, ground, spec.glow_z, 3, 1, 0.8);
        if (spec.hit) |sound| game.play_at(sound, at[0]);
        s.kill(i);
    }
}

/// what a shot hits; true when it stops
fn strike(game: *Game, i: usize) bool {
    const s = &game.shots;
    const spec = specs.get(s.kind[i]);
    const b = s.box(i);
    if (spec.cloud) {
        settle(game, i, spec);
        return false;
    }
    if (spec.blast) {
        const last = s.age[i] + 1 >= spec.speeds.len;
        return last or world_mod.first_solid_in(&game.solid, b) != null or
            target(game, b, s.struck[i]) != null;
    }
    if (world_mod.first_solid_in(&game.solid, b) != null) return true;
    if (s.side[i] == .machine) return strike_player(game, i, spec);

    while (target(game, b, s.struck[i])) |body| {
        switch (body) {
            .object => |o| {
                if (!Hits.hit_object(game, o) or spec.pierce == 0) return true;
                continue;
            },
            .dummy => {
                const side: i8 = if (s.dir[i][0] < 0) -1 else 1;
                Hits.hit_dummy(game, side, s.damage[i], 0);
                s.struck[i].set(dummy_bit);
            },
            .robot => |r| {
                _ = Hits.hit_robot(game, r, s.damage[i], spec.poise, s.back(i), spec.hit.?);
                _ = inflict(game, r, spec);
                s.struck[i].set(r);
                if (spec.jumps > 0) Game.Thunder.jump(game, r, spec.jumps, s.damage[i]);
            },
        }
        if (s.pierce[i] == 0) return true;
        s.pierce[i] -= 1;
    }
    return false;
}

// a machine's shot hits the player's feet under it; a roll lets it pass
fn strike_player(game: *Game, i: usize, spec: Spec) bool {
    const s = &game.shots;
    const b = s.box(i);
    const ground = [4]f32{ b[0], b[1] + spec.up, b[2], b[3] };
    if (!Hits.overlap(ground, game.player.feet())) return false;
    if (game.hurt_cool > 0 or game.player.invulnerable()) return false;

    game.machine_hit(s.damage[i], s.back(i));
    if (spec.status) |status| game.statuses.add(.player, status.kind, status.ticks, status.max);
    return true;
}

/// whether the machine took the status (an immune one does not)
fn inflict(game: *Game, r: usize, spec: Spec) bool {
    const status = spec.status orelse return false;
    if (!game.robots.alive(r)) return false;
    const most = Status.max_of(game.robots.kind[r], status.kind, status.max);
    game.statuses.add(.robot(r), status.kind, status.ticks, most);
    return most > 0;
}

// a cloud over machines: each takes its status once, heard as it settles; the dummy and
// objects are passed by
fn settle(game: *Game, i: usize, spec: Spec) void {
    const s = &game.shots;
    const area = s.box(i);
    for (0..game.robots.n) |r| {
        if (s.struck[i].isSet(r) or !game.robots.alive(r)) continue;
        if (!Hits.overlap(area, game.robots.body_of(r))) continue;
        s.struck[i].set(r);
        if (!inflict(game, r, spec)) continue;
        if (spec.hit) |sound| game.play_at(sound, game.robots.middle(r)[0]);
    }
}

pub const Target = union(enum) { dummy, robot: usize, object: usize };

/// the first body in `area` the shot has not hit yet: the dummy, a machine, a standing object
pub fn target(game: *const Game, area: [4]f32, struck: Struck) ?Target {
    if (!struck.isSet(dummy_bit) and Hits.overlap(area, Dummy.body(game.world.dummy))) {
        return .dummy;
    }
    for (0..game.robots.n) |r| {
        if (struck.isSet(r) or !game.robots.alive(r)) continue;
        if (Hits.overlap(area, game.robots.body_of(r))) return .{ .robot = r };
    }
    for (game.world.obj_pos, 0..) |p, o| {
        if (!game.gone.isSet(o) and Hits.overlap(area, Hits.object_box(p))) return .{ .object = o };
    }
    return null;
}

const t = std.testing;

test "shots: a steady one flies straight and runs out, the oldest makes room" {
    var s: Shots = .{};
    s.spawn(.fork, .player, .{ 10, 10 }, .{ 1, 0 }, 1);
    s.fly();
    const speed = specs.get(.fork).speeds[1];
    try t.expectEqual([2]f32{ 10 + speed, 10 }, s.pos[0]);
    for (0..specs.get(.fork).speeds.len) |_| s.fly();
    try t.expectEqual(@as(usize, 0), s.n);

    for (0..max + 1) |shot| s.spawn(.fork, .player, .{ @floatFromInt(shot), 0 }, .{ 0, 1 }, 1);
    try t.expectEqual(@as(usize, max), s.n);
    try t.expectEqual(@as(f32, 1), s.pos[0][0]);
    s.kill(2);
    try t.expectEqual(@as(f32, 4), s.pos[2][0]);
}

test "shots: the moon slash slows down over its curve and lies across its flight" {
    var s: Shots = .{};
    s.spawn(.moon, .player, .{ 0, 0 }, .{ 0, 1 }, 1);
    s.fly();
    const early = s.pos[0][1];
    for (0..10) |_| s.fly();
    const before = s.pos[0][1];
    s.fly();
    try t.expect(s.pos[0][1] - before < early);

    const b = s.box(0);
    try t.expectEqual(specs.get(.moon).across, b[2]);
    try t.expectEqual(specs.get(.moon).along, b[3]);
}

test "shots: no kind moves further than its own box in a tick: none skips a thin wall" {
    for (std.enums.values(Kind)) |kind| {
        const spec = specs.get(kind);
        try t.expect(spec.speeds.len > 1);
        for (spec.speeds) |speed| try t.expect(speed > 0 and speed <= spec.along);
    }
}

const util = @import("test_util.zig");

fn two_grazers(g: *Game) [2]f32 {
    const m = util.robot_target(g, 70);
    g.robots.n = 2;
    g.robots.kind[1] = g.robots.kind[0];
    g.robots.hp[1] = g.robots.hp[0];
    g.robots.state[1] = .recover;
    g.robots.timer[1] = 60_000;
    g.robots.pos[1] = .{ g.robots.pos[0][0] + 24, g.robots.pos[0][1] };
    return m;
}

test "shots: the moon slash passes two machines, hits each once and slows them" {
    var g = Game.init_plain(&world_mod.overworld);
    const m = two_grazers(&g);
    const hp = g.robots.hp[0];
    g.shots.spawn(.moon, .player, .{ m[0] - 40, m[1] }, .{ 1, 0 }, 1);
    for (0..specs.get(.moon).speeds.len) |_| step(&g);
    for (0..2) |r| {
        try t.expectEqual(hp - 1, g.robots.hp[r]);
        const most = Status.max_for(g.robots.kind[r], .slow);
        try t.expectEqual(@min(most, 1), g.statuses.stacks(.robot(r), .slow));
    }
}

test "shots: the mist hisses as it slows a machine, never over one immune to it" {
    var g = Game.init_plain(&world_mod.overworld);
    const m = two_grazers(&g);
    g.robots.kind[1] = .kite;
    try t.expectEqual(0, Status.max_for(.kite, .slow));
    g.shots.spawn(.mist, .player, g.robots.middle(1), .{ 1, 0 }, 0);
    step(&g);
    try t.expect(!g.sounds.contains(.mist_hiss));

    g.shots.spawn(.mist, .player, m, .{ 1, 0 }, 0);
    step(&g);
    try t.expect(g.sounds.contains(.mist_hiss));
    try t.expectEqual(1, g.statuses.stacks(.robot(0), .slow));
}

test "shots: a spark stops at the first machine" {
    var g = Game.init_plain(&world_mod.overworld);
    const m = two_grazers(&g);
    const hp = g.robots.hp[0];
    g.shots.spawn(.fork, .player, .{ m[0] - 40, m[1] }, .{ 1, 0 }, 1);
    for (0..specs.get(.fork).speeds.len) |_| step(&g);
    try t.expectEqual(hp - 1, g.robots.hp[0]);
    try t.expectEqual(hp, g.robots.hp[1]);
    try t.expectEqual(@as(usize, 0), g.shots.n);
}

test "shots: a machine's shot hurts the player, not while the player is spared" {
    var g = Game.init_plain(&world_mod.overworld);
    const feet = g.player.feet_middle();
    const up = specs.get(.fork).up;
    const health = g.health;
    g.hurt_cool = 60_000;
    g.shots.spawn(.fork, .machine, .{ feet[0] - 20, feet[1] - up }, .{ 1, 0 }, 2);
    for (0..12) |_| step(&g);
    try t.expectEqual(health, g.health);
    try t.expectEqual(@as(usize, 1), g.shots.n);

    g.hurt_cool = 0;
    g.shots.n = 0;
    g.shots.spawn(.fork, .machine, .{ feet[0] - 20, feet[1] - up }, .{ 1, 0 }, 2);
    for (0..12) |_| step(&g);
    try t.expectEqual(health - 2, g.health);
    try t.expectEqual(@as(usize, 0), g.shots.n);
}

test "shots: fuzz, a live shot's bodies hit and its pierce left always sum to its kind's pierce" {
    var g = Game.init_plain(&world_mod.overworld);
    var prng = std.Random.DefaultPrng.init(0x5407);
    const random = prng.random();
    const around = g.player.feet_middle();
    for (0..g.robots.n) |r| {
        g.robots.state[r] = .recover;
        g.robots.timer[r] = 60_000;
        const dx = random.float(f32) * 120 - 60;
        const dy = random.float(f32) * 80 - 40;
        g.robots.pos[r] = .{ around[0] + dx, around[1] + dy };
    }

    const kinds = std.enums.values(Kind);
    for (0..400) |tick| {
        if (tick % 3 == 0) {
            const angle = random.float(f32) * std.math.tau;
            const at = [2]f32{ around[0] + random.float(f32) * 40 - 20, around[1] - 10 };
            const kind = kinds[random.uintLessThan(usize, kinds.len)];
            g.shots.spawn(kind, .player, at, .{ @cos(angle), @sin(angle) }, 1);
        }
        step(&g);
        for (0..g.shots.n) |i| {
            if (specs.get(g.shots.kind[i]).cloud) continue;
            const bodies = g.shots.struck[i].count();
            try t.expectEqual(specs.get(g.shots.kind[i]).pierce, bodies + g.shots.pierce[i]);
        }
    }
}
