//! tests: the pigeonhole's Decoy Parcel, a throw into the open V caught and filed, the jam

const std = @import("std");
const world_mod = @import("../world.zig");
const robots_mod = @import("../robots.zig");
const Game = @import("../Game.zig");
const Decoy = robots_mod.Decoy;
const decoy = robots_mod.creatures.get(.pigeonhole).decoy.?;
const post = robots_mod.creatures.get(.pigeonhole).attacks[0];

fn winding(g: *Game) void {
    g.robots = .init(g.world.robot_homes[0..1], &.{.pigeonhole});
    const m = g.robots.middle(0);
    g.player.place(.{ m[0] - 8, m[1] + 24 });
    g.robots.face[0] = .{ 0, 1 };
    g.robots.state[0] = .windup;
    g.robots.pick[0] = 0;
    g.robots.timer[0] = post.windup;
}

fn first_pot(g: *const Game) usize {
    for (g.world.obj_kind, 0..) |k, i| if (k == .pot) return i;
    unreachable;
}

fn throw_at(g: *Game, to: [2]f32) void {
    const from = g.player.feet_middle();
    const v = [2]f32{ to[0] - from[0], to[1] - from[1] };
    const n = @sqrt(v[0] * v[0] + v[1] * v[1]);
    const d = [2]f32{ v[0] / n, v[1] / n };
    const speed = 3.2;
    const vel = [2]f32{ d[0] * speed, d[1] * speed };
    g.shot = .{ .obj = first_pot(g), .pos = from, .vel = vel, .z = 18, .vz = 0 };
}

test "a pot thrown into the open V is caught and filed, back turned, the slot grid weak" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    winding(&g);
    throw_at(&g, Decoy.mouth(&g.robots, 0, decoy));
    for (0..12) |_| {
        g.step(.empty);
        if (g.robots.state[0] == .file) break;
    }
    try t.expectEqual(robots_mod.State.file, g.robots.state[0]);
    try t.expect(g.shot == null);
    try t.expect(g.robots.face[0][1] < 0);
    const full = robots_mod.creatures.get(.pigeonhole).poise;
    try t.expectEqual(full, 1 * 2 * decoy.weak);
    try t.expectEqual(robots_mod.Hit.broke, g.robots.hit(0, g.player.feet_middle(), 0, 1));
    for (0..decoy.file) |_| g.step(.empty);
    try t.expect(g.robots.state[0] != .file);
}

test "the V shut: a pot thrown at a rolling pigeonhole is not caught" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    winding(&g);
    g.robots.state[0] = .chase;
    try t.expect(Decoy.catches(&g.robots, 0, Decoy.mouth(&g.robots, 0, decoy), .{ 0, 0 }) == null);
    try t.expectEqual(robots_mod.State.chase, g.robots.state[0]);
}

test "a knocked grazer flying into the V jams the tongs: open for the jam's time" {
    const t = std.testing;
    var r = robots_mod.Robots.init(&.{ .{ 100, 100 }, .{ 100, 140 } }, &.{ .pigeonhole, .grazer });
    r.face[0] = .{ 0, 1 };
    r.state[0] = .windup;
    r.timer[0] = post.windup;
    const at = Decoy.mouth(&r, 0, decoy);
    const g_mid = r.middle(1);
    r.pos[1] = .{ r.pos[1][0] + at[0] - g_mid[0], r.pos[1][1] + at[1] - g_mid[1] };
    r.state[1] = .stagger;
    r.timer[1] = 10;
    r.aim[1] = .{ 0, -1.8 };
    try t.expectEqual(robots_mod.Event.jammed, r.update(0, .{ 100, 200 }, 0, &@splat(false)).?);
    try t.expectEqual(robots_mod.State.open, r.state[0]);
    try t.expectEqual(decoy.jam, r.timer[0]);
}
