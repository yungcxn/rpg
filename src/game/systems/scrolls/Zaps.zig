//! the thunder scroll's charge at work: a charged mob zaps the nearest other mob in its reach

// kb/design/combat.txt magic: the stacks set how often and how far, only the zapped mob is hurt;
// each zap leaves a lightning arc the view draws for a few ticks, re-forked as it flickers
const std = @import("std");
const Game = @import("../../Game.zig");
const hits = @import("../fight/hits.zig");
const Status = @import("../../entities/Status.zig");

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

    pub fn live(self: Arc) bool {
        return self.age < ticks;
    }
};

arcs: engine.Pool(Arc, max) = .{},

/// each tick: the arcs age; every charged mob whose zap comes due strikes the nearest other
/// living mob within its reach
pub fn step(game: *Game) void {
    for (&game.zaps.arcs.items) |*zap_arc| zap_arc.age +|= 1;
    const mobs = &game.mobs;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const reach = game.statuses.zap(Status.Carrier.mob(i)) orelse continue;
        const from = mobs.middle(i);
        const j = nearest(game, i, from, reach) orelse continue;
        strike(game, from, j);
    }
}

fn nearest(game: *const Game, i: usize, from: @Vector(2, f32), reach: f32) ?usize {
    return game.mobs.nearest(from, reach, i, struct {
        fn is_zapper(zapper: usize, j: usize) bool {
            return j == zapper;
        }
    }.is_zapper);
}

/// a lightning arc drawn from `from` to `to` for a few ticks (the oldest makes room); bold for a
/// strike's column
pub fn arc(game: *Game, from: @Vector(2, f32), to: @Vector(2, f32), bold: bool) void {
    const zaps = &game.zaps;
    const seed: u16 = @truncate(engine.Rng.hash(game.tick, arc_salt +% @as(u32, zaps.arcs.next)));
    zaps.arcs.take().* = .{ .from = from, .to = to, .age = 0, .seed = seed, .bold = bold };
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
    var game = Game.init_plain();
    test_util.arena(&game, overworld.baked.mob_homes[0..2], &.{ .grazer, .grazer });
    const first = game.mobs.middle(0);
    const second = game.mobs.middle(1);
    game.mobs.pos[1][0] += first[0] + gap - second[0];
    game.mobs.pos[1][1] += first[1] - second[1];
    for (0..2) |i| {
        game.mobs.hp[i] = 1000;
        test_util.still(&game, i);
    }
    return game;
}

test "zaps: one charge stack zaps the mob 30 px off once a second, never itself, with an arc" {
    var game = two_mobs(30);
    game.statuses.add(Status.Carrier.mob(0), .charge, 6000, 3);
    game.sounds = .empty;
    step(&game);
    try t.expectEqual(@as(u16, 1000 - charge_hp), game.mobs.hp[1]);
    try t.expectEqual(@as(u16, 1000), game.mobs.hp[0]);
    try t.expect(game.sounds.contains(.charge_zap));
    var live: usize = 0;
    for (game.zaps.arcs.items) |zap_arc| live += @intFromBool(zap_arc.live());
    try t.expectEqual(1, live);
    for (0..60) |_| step(&game);
    try t.expectEqual(@as(u16, 1000 - 2 * charge_hp), game.mobs.hp[1]);
}

test "zaps: the reach grows with the stacks, 40 px needs two; nobody near, no zap" {
    var game = two_mobs(40);
    const carrier = Status.Carrier.mob(0);
    game.statuses.add(carrier, .charge, 6000, 3);
    for (0..60) |_| step(&game);
    try t.expectEqual(@as(u16, 1000), game.mobs.hp[1]);
    game.statuses.add(carrier, .charge, 6000, 3);
    for (0..60) |_| step(&game);
    try t.expectEqual(@as(u16, 1000 - 2 * charge_hp), game.mobs.hp[1]);
}

test "zaps: three stacks zap three times a second; a zap can fell its target" {
    var game = two_mobs(20);
    const carrier = Status.Carrier.mob(0);
    for (0..3) |_| game.statuses.add(carrier, .charge, 6000, 3);
    for (0..60) |_| step(&game);
    try t.expectEqual(@as(u16, 1000 - 3 * charge_hp), game.mobs.hp[1]);
    game.mobs.hp[1] = charge_hp;
    game.sounds = .empty;
    for (0..20) |_| step(&game);
    try t.expect(!game.mobs.alive(1) and game.sounds.contains(.mob_down));
}
