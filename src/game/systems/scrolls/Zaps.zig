//! the thunder scroll's charge at work: a charged mob zaps the nearest other mob in its reach

// kb/design/combat.txt magic: the stacks set how often and how far, only the zapped mob is hurt;
// each zap leaves a lightning arc the view draws for a few ticks, re-forked as it flickers
const std = @import("std");
const Game = @import("../../Game.zig");
const hits = @import("../fight/hits.zig");
const Status = @import("../fight/Status.zig");

const arc_salt = 0x300;

const Zaps = @This();

pub const max = 8;
pub const ticks = 8;
const charge_hp = 10;
const sparks = 6;

pub const Arc = struct {
    from: @Vector(2, f32) = .{ 0, 0 },
    to: @Vector(2, f32) = .{ 0, 0 },
    age: u8 = ticks,
    seed: u16 = 0,
    // a strike's column: drawn two px wide
    bold: bool = false,

    pub fn live(a: Arc) bool {
        return a.age < ticks;
    }
};

arcs: engine.Pool(Arc, max) = .{},

/// each tick: the arcs age; every charged mob whose zap comes due strikes the nearest other
/// living mob within its reach
pub fn step(game: *Game) void {
    for (&game.zaps.arcs.items) |*a| a.age +|= 1;
    const r = &game.mobs;
    for (0..r.n) |i| {
        if (!r.alive(i)) continue;
        const reach = game.statuses.zap(Status.Carrier.mob(i)) orelse continue;
        const from = r.middle(i);
        const j = nearest(game, i, from, reach) orelse continue;
        strike(game, from, j);
    }
}

fn nearest(game: *const Game, i: usize, from: @Vector(2, f32), reach: f32) ?usize {
    return game.mobs.nearest(from, reach, i, struct {
        fn self(zapper: usize, j: usize) bool {
            return j == zapper;
        }
    }.self);
}

/// a lightning arc drawn from `from` to `to` for a few ticks (the oldest makes room); bold for a
/// strike's column
pub fn arc(game: *Game, from: @Vector(2, f32), to: @Vector(2, f32), bold: bool) void {
    const z = &game.zaps;
    const seed: u16 = @truncate(engine.Rng.hash(game.tick, arc_salt +% @as(u32, z.arcs.next)));
    z.arcs.take().* = .{ .from = from, .to = to, .age = 0, .seed = seed, .bold = bold };
}

// the arc lands on mob j: its crackle, sparks off it, a scratch of hp
fn strike(game: *Game, from: @Vector(2, f32), j: usize) void {
    const to = game.mobs.middle(j);
    arc(game, from, to, false);
    const foot = game.mobs.foot_y(j);
    game.parts.burst(.zap, .{ to[0], foot }, foot - to[1], sparks, 1.2, 1.8);
    game.parts.emit(.arc, .{ to[0], foot }, foot - to[1], .{ 0, 0, 0 });
    game_sound.play_at(game, .charge_zap, to[0]);
    if (game.mobs.drain(j, charge_hp)) hits.wreck(game, j);
}

const t = std.testing;
const overworld = @import("../../world/overworld.zig");
const engine = @import("engine");
const game_sound = @import("../audio/sound.zig");
const test_util = @import("../test_util.zig");

fn two_mobs(gap: f32) Game {
    var g = Game.init_plain();
    test_util.arena(&g, overworld.baked.mob_homes[0..2], &.{ .grazer, .grazer });
    const m0 = g.mobs.middle(0);
    const m1 = g.mobs.middle(1);
    g.mobs.pos[1][0] += m0[0] + gap - m1[0];
    g.mobs.pos[1][1] += m0[1] - m1[1];
    for (0..2) |i| {
        g.mobs.hp[i] = 1000;
        test_util.still(&g, i);
    }
    return g;
}

test "zaps: one charge stack zaps the mob 30 px off once a second, never itself, with an arc" {
    var g = two_mobs(30);
    g.statuses.add(Status.Carrier.mob(0), .charge, 6000, 3);
    g.sounds = .empty;
    step(&g);
    try t.expectEqual(@as(u16, 1000 - charge_hp), g.mobs.hp[1]);
    try t.expectEqual(@as(u16, 1000), g.mobs.hp[0]);
    try t.expect(g.sounds.contains(.charge_zap));
    var live: usize = 0;
    for (g.zaps.arcs.items) |a| live += @intFromBool(a.live());
    try t.expectEqual(1, live);
    for (0..60) |_| step(&g);
    try t.expectEqual(@as(u16, 1000 - 2 * charge_hp), g.mobs.hp[1]);
}

test "zaps: the reach grows with the stacks, 40 px needs two; nobody near, no zap" {
    var g = two_mobs(40);
    const c = Status.Carrier.mob(0);
    g.statuses.add(c, .charge, 6000, 3);
    for (0..60) |_| step(&g);
    try t.expectEqual(@as(u16, 1000), g.mobs.hp[1]);
    g.statuses.add(c, .charge, 6000, 3);
    for (0..60) |_| step(&g);
    try t.expectEqual(@as(u16, 1000 - 2 * charge_hp), g.mobs.hp[1]);
}

test "zaps: three stacks zap three times a second; a zap can fell its target" {
    var g = two_mobs(20);
    const c = Status.Carrier.mob(0);
    for (0..3) |_| g.statuses.add(c, .charge, 6000, 3);
    for (0..60) |_| step(&g);
    try t.expectEqual(@as(u16, 1000 - 3 * charge_hp), g.mobs.hp[1]);
    g.mobs.hp[1] = charge_hp;
    g.sounds = .empty;
    for (0..20) |_| step(&g);
    try t.expect(!g.mobs.alive(1) and g.sounds.contains(.mob_down));
}
