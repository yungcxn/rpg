//! tests: the held consumables in play: the slow heal's clock, the flare's scare, the bait's pull

const std = @import("std");
const world_mod = @import("../land/world.zig");
const items = @import("../player/items.zig");
const lighting = @import("../land/lighting.zig");
const robots_mod = @import("../machines/robots.zig");
const Status = Game.Status;
const mend_every = Status.rules.get(.mend).ticks;
const Game = @import("../Game.zig");
const press = @import("test_util.zig").press;
const Uses = Game.Uses;

const noon = 12 * lighting.ticks_per_hour;

fn quiet_game() Game {
    var g = Game.init_plain(&world_mod.overworld);
    g.robots.n = 0;
    g.day_tick = noon;
    return g;
}

fn holding(g: *Game, it: items.Item, n: u8) !void {
    try std.testing.expect(g.inventory.add(it, n));
    g.inventory.put_left(it);
    try std.testing.expectEqual(@as(?items.Item, it), g.inventory.held());
}

fn use(g: *Game) void {
    g.step(.empty);
    g.step(press(.interact));
}

test "slowheal: refused at full health; then a half heart a second, six, through a hit" {
    const t = std.testing;
    var g = quiet_game();
    try holding(&g, .slowheal, 2);
    use(&g);
    try t.expect(!Uses.mending(&g) and g.inventory.count_of(.slowheal) == 2);
    g.health = 1;
    use(&g);
    try t.expect(Uses.mending(&g) and g.sounds.contains(.slowheal));
    try t.expectEqual(@as(u8, 1), g.inventory.count_of(.slowheal));
    use(&g);
    try t.expectEqual(@as(u8, 1), g.inventory.count_of(.slowheal));
    var gained_at: [Uses.mend_halves]u32 = undefined;
    var n: usize = 0;
    var was = g.health;
    // the start tick and the second press's two ran the clock three times
    var since: u32 = 3;
    while (since < Uses.mend_halves * mend_every + 30) : (since += 1) {
        if (since == 150) g.machine_hit(1, g.player.feet_middle());
        g.hurt_cool = 0;
        g.step(.empty);
        if (g.health > was) {
            gained_at[n] = since + 1;
            n += 1;
        }
        was = g.health;
    }
    try t.expectEqual(@as(usize, 6), n);
    try t.expectEqual(@as(u8, 6), g.health);
    for (gained_at[0..n], 1..) |at, k| try t.expectEqual(@as(u32, @intCast(k * mend_every)), at);
    try t.expect(!Uses.mending(&g));
}

test "the last one used leaves its quickslot empty; nothing held, E does nothing" {
    const t = std.testing;
    var g = quiet_game();
    try holding(&g, .ragebait, 1);
    use(&g);
    try t.expectEqual(@as(u8, 0), g.inventory.count_of(.ragebait));
    try t.expectEqual(@as(?items.Item, null), g.inventory.held());
    try t.expect(g.uses.bait.left > 0 and g.sounds.contains(.bait_drop));
    const at = g.uses.bait.at;
    use(&g);
    try t.expectEqual(at, g.uses.bait.at);
}

test "a toss lands toss_px ahead on open ground, short of a wall on the way" {
    const t = std.testing;
    var g = quiet_game();
    g.player.dir = .down;
    const feet = g.player.feet_middle();
    try holding(&g, .ragebait, 2);
    for (0..Uses.toss_px + 1) |d| {
        const p = [2]f32{ feet[0], feet[1] + @as(f32, @floatFromInt(d)) };
        g.solid[Game.tile_index(p)] = false;
    }
    use(&g);
    try t.expectEqual(@as(f32, Uses.toss_px), distance(g.uses.bait.at, feet));
    // a tile apart from the reach point (toss_px - 12 = 16 px past it)
    const wall = [2]f32{ feet[0], feet[1] + Uses.toss_px };
    g.solid[Game.tile_index(wall)] = true;
    use(&g);
    const d = distance(g.uses.bait.at, feet);
    try t.expect(d >= Game.talk_reach_px and d < Uses.toss_px);
    try t.expect(!g.solid[Game.tile_index(g.uses.bait.at)]);
}

test "flares: lit ahead, burn four hours; a fifth takes the one nearest burning out" {
    const t = std.testing;
    var g = quiet_game();
    try holding(&g, .scare_em, 5);
    use(&g);
    try t.expect(g.sounds.contains(.flare_strike));
    try t.expectEqual(@as(u16, Uses.flare_ticks - 1), g.uses.flares[0].left);
    for (0..3) |_| use(&g);
    for (g.uses.flares) |f| try t.expect(f.left > 0);
    use(&g);
    try t.expectEqual(@as(u8, 0), g.inventory.count_of(.scare_em));
    try t.expectEqual(@as(u16, Uses.flare_ticks - 1), g.uses.flares[0].left);
    for (g.uses.flares[1..]) |f| try t.expect(f.left < Uses.flare_ticks - 1);
    for (0..Uses.flare_ticks) |_| g.step(.empty);
    for (g.uses.flares) |f| try t.expectEqual(@as(u16, 0), f.left);
}

fn distance(a: [2]f32, b: [2]f32) f32 {
    return @sqrt((a[0] - b[0]) * (a[0] - b[0]) + (a[1] - b[1]) * (a[1] - b[1]));
}

fn lone(g: *Game, k: robots_mod.Kind) void {
    g.robots = .init(g.world.robot_homes[0..1], &.{k});
}

test "by night a crab chasing you breaks off in a flare's light; by day it keeps on" {
    const t = std.testing;
    for ([_]bool{ true, false }) |night| {
        var g = Game.init_plain(&world_mod.overworld);
        g.day_tick = if (night) 0 else noon;
        lone(&g, .crab);
        const m = g.robots.middle(0);
        g.player.place(.{ m[0] + 40, m[1] - 26 });
        for (0..120) |_| {
            if (g.robots.state[0] == .chase) break;
            g.step(.empty);
        }
        try t.expectEqual(robots_mod.State.chase, g.robots.state[0]);
        g.uses.flares[0] = .{ .at = g.player.feet_middle(), .left = 600 };
        // a lunge under way finishes first; after that a shied crab only wanders
        for (0..150) |_| g.step(.empty);
        var after: usize = 0;
        const health = g.health;
        for (0..150) |_| {
            g.hurt_cool = 0;
            g.step(.empty);
            after += @intFromBool(g.robots.state[0] != .patrol);
        }
        try t.expectEqual(night, after == 0);
        if (night) try t.expectEqual(health, g.health);
    }
}

test "the bait: a grazer goes for it, not you; once it is gone, for you again" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    g.day_tick = noon;
    lone(&g, .grazer);
    const m = g.robots.middle(0);
    g.player.place(.{ m[0] + 60, m[1] + 30 });
    g.uses.bait = .{ .at = .{ m[0] - 50, m[1] }, .left = 240 };
    const me = g.player.feet_middle();
    Uses.step(&g);
    try t.expectEqual(g.uses.bait.at, Uses.target_of(&g, 0, me));
    var nearest: f32 = 1000;
    for (0..230) |_| {
        g.step(.empty);
        const d = distance(g.robots.middle(0), g.uses.bait.at);
        nearest = @min(nearest, d);
    }
    try t.expect(nearest < 20);
    try t.expectEqual(Game.Uses.target_of(&g, 0, me), g.uses.bait.at);
    for (0..20) |_| g.step(.empty);
    try t.expectEqual(@as(u16, 0), g.uses.bait.left);
    try t.expectEqual(me, Uses.target_of(&g, 0, me));
}

test "the bait smelled by the collie draws its whole herd, a member far from it too" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    const home = g.world.robot_homes[0];
    const far = [2]f32{ home[0] + 140, home[1] };
    g.robots = .init(&.{ home, far }, &.{ .collie, .grazer });
    try t.expectEqual(@as(?usize, 0), g.robots.herd.leader(&g.robots, 1));
    const m = g.robots.middle(0);
    g.uses.bait = .{ .at = .{ m[0] - 60, m[1] }, .left = 100 };
    const me = [2]f32{ 0, 0 };
    sense(&g);
    try t.expectEqual(g.uses.bait.at, Uses.target_of(&g, 0, me));
    try t.expectEqual(g.uses.bait.at, Uses.target_of(&g, 1, me));
    g.robots.state[0] = .down;
    sense(&g);
    try t.expectEqual(me, Uses.target_of(&g, 1, me));
}

// one tick of the statuses and the scent, as Game.step runs them before the machines move
fn sense(g: *Game) void {
    var drops: [Status.capacity]Status.Drop = undefined;
    for (g.statuses.tick(&drops)) |d| Uses.dropped(g, d);
    Uses.step(g);
}
