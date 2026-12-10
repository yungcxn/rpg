//! the thunder scroll's charge at work: a charged mob zaps the nearest other mob in its reach

// kb/design.txt magic: the stacks set how often and how far, only the zapped mob is hurt; each
// zap leaves a lightning arc the view draws for a few ticks, re-forked as it flickers
const std = @import("std");
const Game = @import("../Game.zig");
const Hits = @import("Hits.zig");
const Status = @import("Status.zig");

const Zaps = @This();

pub const max = 8;
pub const ticks = 8;
pub const charge_hp = 1;
const sparks = 6;

pub const Arc = struct {
    from: [2]f32 = .{ 0, 0 },
    to: [2]f32 = .{ 0, 0 },
    age: u8 = ticks,
    seed: u16 = 0,
    // a strike's column: drawn two px wide
    bold: bool = false,

    pub fn live(a: Arc) bool {
        return a.age < ticks;
    }
};

arcs: [max]Arc = @splat(.{}),
next: u8 = 0,

/// each tick: the arcs age; every charged mob whose zap comes due strikes the nearest other
/// living mob within its reach
pub fn step(game: *Game) void {
    for (&game.zaps.arcs) |*a| a.age +|= 1;
    const r = &game.robots;
    for (0..r.n) |i| {
        if (!r.alive(i)) continue;
        const reach = game.statuses.zap(Status.Carrier.robot(i)) orelse continue;
        const from = r.middle(i);
        const j = nearest(game, i, from, reach) orelse continue;
        strike(game, from, j);
    }
}

// FIXME: the nearest live machine to a point is searched by hand here, in Thunder.zig
// nearest_charged and dev/control.zig nearest_awake_robot: one robots.nearest(from, reach,
// skip) the three filter
fn nearest(game: *const Game, i: usize, from: [2]f32, reach: f32) ?usize {
    const r = &game.robots;
    var best: ?usize = null;
    var best_d = reach;
    for (0..r.n) |j| {
        if (j == i or !r.alive(j)) continue;
        const m = r.middle(j);
        const d = std.math.hypot(m[0] - from[0], m[1] - from[1]);
        if (d > best_d) continue;
        best_d = d;
        best = j;
    }
    return best;
}

/// a lightning arc drawn from `from` to `to` for a few ticks (the oldest makes room); bold for a
/// strike's column
pub fn arc(game: *Game, from: [2]f32, to: [2]f32, bold: bool) void {
    const z = &game.zaps;
    const seed: u16 = @truncate((game.tick +% z.next) *% 2654435761);
    z.arcs[z.next] = .{ .from = from, .to = to, .age = 0, .seed = seed, .bold = bold };
    z.next = (z.next + 1) % max;
}

// the arc lands on mob j: its crackle, sparks off it, a scratch of hp
fn strike(game: *Game, from: [2]f32, j: usize) void {
    const to = game.robots.middle(j);
    arc(game, from, to, false);
    const foot = to[1] + Game.feet_dy(game.robots.kind[j]);
    game.parts.burst(.zap, .{ to[0], foot }, foot - to[1], sparks, 1.2, 1.8);
    game.parts.emit(.arc, .{ to[0], foot }, foot - to[1], .{ 0, 0, 0 });
    game.play_at(.charge_zap, to[0]);
    if (game.robots.drain(j, charge_hp)) Hits.wreck(game, j);
}

const t = std.testing;
const world_mod = @import("../land/world.zig");

fn two_mobs(gap: f32) Game {
    var g = Game.init_plain(&world_mod.overworld);
    g.robots = .init(g.world.robot_homes[0..2], &.{ .grazer, .grazer });
    const m0 = g.robots.middle(0);
    const m1 = g.robots.middle(1);
    g.robots.pos[1][0] += m0[0] + gap - m1[0];
    g.robots.pos[1][1] += m0[1] - m1[1];
    for (0..2) |i| {
        g.robots.hp[i] = 100;
        g.robots.state[i] = .recover;
        g.robots.timer[i] = 60_000;
    }
    return g;
}

test "zaps: one charge stack zaps the mob 30 px off once a second, never itself, with an arc" {
    var g = two_mobs(30);
    g.statuses.add(Status.Carrier.robot(0), .charge, 6000, 3);
    g.sounds = .empty;
    step(&g);
    try t.expectEqual(@as(u8, 100 - charge_hp), g.robots.hp[1]);
    try t.expectEqual(@as(u8, 100), g.robots.hp[0]);
    try t.expect(g.sounds.contains(.charge_zap));
    var live: usize = 0;
    for (g.zaps.arcs) |a| live += @intFromBool(a.live());
    try t.expectEqual(1, live);
    for (0..60) |_| step(&g);
    try t.expectEqual(@as(u8, 100 - 2 * charge_hp), g.robots.hp[1]);
}

test "zaps: the reach grows with the stacks, 40 px needs two; nobody near, no zap" {
    var g = two_mobs(40);
    const c = Status.Carrier.robot(0);
    g.statuses.add(c, .charge, 6000, 3);
    for (0..60) |_| step(&g);
    try t.expectEqual(@as(u8, 100), g.robots.hp[1]);
    g.statuses.add(c, .charge, 6000, 3);
    for (0..60) |_| step(&g);
    try t.expectEqual(@as(u8, 100 - 2 * charge_hp), g.robots.hp[1]);
}

test "zaps: three stacks zap three times a second; a zap can fell its target" {
    var g = two_mobs(20);
    const c = Status.Carrier.robot(0);
    for (0..3) |_| g.statuses.add(c, .charge, 6000, 3);
    for (0..60) |_| step(&g);
    try t.expectEqual(@as(u8, 100 - 3 * charge_hp), g.robots.hp[1]);
    g.robots.hp[1] = charge_hp;
    g.sounds = .empty;
    for (0..20) |_| step(&g);
    try t.expect(!g.robots.alive(1) and g.sounds.contains(.robot_down));
}
