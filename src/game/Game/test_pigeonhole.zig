//! tests: the pigeonhole's Decoy Parcel, a throw into the open V caught and filed, the jam

const std = @import("std");
const world_mod = @import("../land/world.zig");
const robots_mod = @import("../machines/robots.zig");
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

// FIXME: this test needs no Game, only machines/robots (Robots.init, update): it belongs
// with the robots' own tests, as does the Decoy check in the test above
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

// FIXME: the feet to place offset (pos - feet_middle, then place(at + off)) is written three
// times here and as test_specials.zig player_at: a Player.place_feet(at) or a test_util helper
fn posting(g: *Game) void {
    winding(g);
    g.solid = @splat(false);
    g.robots.state[0] = .lunge;
    g.robots.timer[0] = post.active;
    const mouth = Decoy.mouth(&g.robots, 0, decoy);
    const off = [2]f32{
        g.player.pos[0] - g.player.feet_middle()[0],
        g.player.pos[1] - g.player.feet_middle()[1],
    };
    g.player.place(.{ mouth[0] + off[0], mouth[1] + off[1] });
}

test "the post grips the player, shakes it for its harm once, throws it 64 px, lands untouchable" {
    const t = std.testing;
    const Grip = Game.Grip;
    var g = Game.init_plain(&world_mod.overworld);
    posting(&g);
    const health = g.health;
    g.step(.empty);
    try t.expect(g.grip != null and g.player.grip != null and g.player.invulnerable());
    var at_throw: [2]f32 = undefined;
    while (g.grip) |grip| {
        if (grip.tick == Grip.hoist_ticks + Grip.shake_ticks) at_throw = g.player.pos;
        g.step(.empty);
    }
    try t.expectEqual(health - Grip.harm, g.health);
    try t.expectApproxEqAbs(at_throw[0], g.player.pos[0], 0.01);
    try t.expectApproxEqAbs(at_throw[1] + Grip.throw_px, g.player.pos[1], 0.01);
    try t.expect(g.player.grip == null and g.player.hop_lift() == 0);
    try t.expect(g.hurt_cool > 0 and g.hurt_cool <= Grip.land_cool);
}

test "a rolling player slips the post; a post knocked out of its hold drops the player" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    posting(&g);
    g.player.set_mode(.roll);
    g.player.mode_ticks = 5;
    g.step(.empty);
    try t.expect(g.grip == null);

    posting(&g);
    g.player.set_mode(.idle);
    g.step(.empty);
    try t.expect(g.grip != null);
    for (0..Game.Grip.hoist_ticks + 4) |_| g.step(.empty);
    const held = g.player.pos;
    g.robots.state[0] = .open;
    g.robots.timer[0] = decoy.jam;
    while (g.grip != null) g.step(.empty);
    try t.expectApproxEqAbs(held[1], g.player.pos[1], 1.01);
}

test "a player standing just inside the post's reach, any side, is gripped by its lunge" {
    const t = std.testing;
    const sides = [_][2]f32{
        .{ 1, 0 },           .{ -1, 0 },           .{ 0, 1 },            .{ 0, -1 },
        .{ 0.7071, 0.7071 }, .{ -0.7071, 0.7071 }, .{ 0.7071, -0.7071 }, .{ -0.7071, -0.7071 },
    };
    for (sides) |side| {
        var g = Game.init_plain(&world_mod.overworld);
        g.robots = .init(g.world.robot_homes[0..1], &.{.pigeonhole});
        g.solid = @splat(false);
        const m = g.robots.middle(0);
        const off = [2]f32{
            g.player.pos[0] - g.player.feet_middle()[0],
            g.player.pos[1] - g.player.feet_middle()[1],
        };
        const d = post.reach - 0.5;
        g.player.place(.{ m[0] + side[0] * d + off[0], m[1] + side[1] * d + off[1] });
        g.robots.state[0] = .chase;
        g.robots.face[0] = side;
        var ticks: u32 = 0;
        while (g.grip == null and ticks < post.windup + post.lock + post.active + 4) : (ticks += 1)
            g.step(.empty);
        t.expect(g.grip != null) catch |err| {
            std.debug.print("not gripped from side {any}\n", .{side});
            return err;
        };
    }
}

test "fuzz: thrown at walls from beside them, the gripped feet never stand in solid" {
    const t = std.testing;
    const Carry = @import("Carry.zig");
    const tile: f32 = @floatFromInt(@import("../art/art.zig").tile_px);
    var prng = std.Random.DefaultPrng.init(31);
    const rand = prng.random();
    var cases: u32 = 0;
    while (cases < 200) {
        var g = Game.init_plain(&world_mod.overworld);
        const wall = rand.uintLessThan(usize, world_mod.w * world_mod.h);
        if (!g.solid[wall]) continue;
        const wall_at = [2]f32{
            @as(f32, @floatFromInt(wall % world_mod.w)) * tile + tile / 2,
            @as(f32, @floatFromInt(wall / world_mod.w)) * tile + tile / 2,
        };
        const turn = rand.float(f32) * 2 * std.math.pi;
        const near = tile * (0.6 + rand.float(f32) * 1.5);
        const feet = [2]f32{ wall_at[0] - @cos(turn) * near, wall_at[1] - @sin(turn) * near };
        const off = [2]f32{
            g.player.pos[0] - g.player.feet_middle()[0],
            g.player.pos[1] - g.player.feet_middle()[1],
        };
        g.player.place(.{ feet[0] + off[0], feet[1] + off[1] });
        if (world_mod.first_solid_in(&g.solid, g.player.feet()) != null) continue;
        cases += 1;
        g.robots = .init(g.world.robot_homes[0..1], &.{.pigeonhole});
        const face = [2]f32{ @cos(turn), @sin(turn) };
        const m = g.robots.middle(0);
        g.robots.pos[0][0] += feet[0] - face[0] * decoy.mouth_out - m[0];
        g.robots.pos[0][1] += feet[1] - face[1] * decoy.mouth_out - m[1];
        g.robots.face[0] = face;
        Carry.grab(&g, 0);
        while (g.grip != null) {
            g.step(.empty);
            try t.expectEqual(null, world_mod.first_solid_in(&g.solid, g.player.feet()));
        }
    }
}
