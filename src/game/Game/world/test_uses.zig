//! tests: the held consumables in play: the slow heal's clock, the flare's scare, the bait

const std = @import("std");
const player_health = @import("../../player/health.zig");
const overworld = @import("../../world/overworld.zig");
const lighting = @import("../../world/lighting.zig");
const mend_every = Status.rules.get(.mend).ticks;
const Game = @import("../../Game.zig");
const interact = @import("interact.zig");
const items = @import("../../items.zig");
const engine = @import("engine");
const test_util = @import("../test_util.zig");
const Status = @import("../fight/Status.zig");
const Uses = @import("Uses.zig");
const mob_types = @import("../../entities/mobs/types.zig");
const Annoy = @import("../fight/Annoy.zig");

const noon = 12 * lighting.ticks_per_hour;

fn quiet_game() Game {
    var g = Game.init_plain();
    g.mobs.n = 0;
    g.day_tick = noon;
    return g;
}

fn holding(g: *Game, it: items.Id, n: u8) !void {
    try std.testing.expect(g.inventory.add(it, n));
    g.inventory.put_left(it);
    try std.testing.expectEqual(@as(?items.Id, it), g.inventory.held());
}

fn use(g: *Game) void {
    g.step(.empty);
    g.step(test_util.press(.interact));
}

test "slowheal: refused at full health; then a half heart a second, six, through a hit" {
    const t = std.testing;
    var g = quiet_game();
    try holding(&g, .slowheal, 2);
    use(&g);
    try t.expect(!Uses.mending(&g) and g.inventory.count_of(.slowheal) == 2);
    g.vitals.health = 1;
    use(&g);
    try t.expect(Uses.mending(&g) and g.sounds.contains(.slowheal));
    try t.expectEqual(@as(u8, 1), g.inventory.count_of(.slowheal));
    use(&g);
    try t.expectEqual(@as(u8, 1), g.inventory.count_of(.slowheal));
    var gained_at: [Uses.mend_halves]u32 = undefined;
    var n: usize = 0;
    var was = g.vitals.health;
    // the start tick and the second press's two ran the clock three times
    var since: u32 = 3;
    while (since < Uses.mend_halves * mend_every + 30) : (since += 1) {
        if (since == 150) g.mob_hit(player_health.half_heart, g.player.feet_middle());
        g.vitals.hurt_cool = 0;
        g.step(.empty);
        if (g.vitals.health > was) {
            gained_at[n] = since + 1;
            n += 1;
        }
        was = g.vitals.health;
    }
    try t.expectEqual(@as(usize, 6), n);
    try t.expectEqual(1 + (Uses.mend_halves - 1) * player_health.half_heart, g.vitals.health);
    for (gained_at[0..n], 1..) |at, k| try t.expectEqual(@as(u32, @intCast(k * mend_every)), at);
    try t.expect(!Uses.mending(&g));
}

test "the last one used leaves its quickslot empty; nothing held, E does nothing" {
    const t = std.testing;
    var g = quiet_game();
    try holding(&g, .ragebait, 1);
    use(&g);
    try t.expectEqual(@as(u8, 0), g.inventory.count_of(.ragebait));
    try t.expectEqual(@as(?items.Id, null), g.inventory.held());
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
        const p = @Vector(2, f32){ feet[0], feet[1] + @as(f32, @floatFromInt(d)) };
        g.solid[overworld.tile_index(p)] = false;
    }
    use(&g);
    try t.expectEqual(@as(f32, Uses.toss_px), engine.vecmath.distance(g.uses.bait.at, feet));
    // a tile apart from the reach point (toss_px - 12 = 16 px past it)
    const wall = @Vector(2, f32){ feet[0], feet[1] + Uses.toss_px };
    g.solid[overworld.tile_index(wall)] = true;
    use(&g);
    const d = engine.vecmath.distance(g.uses.bait.at, feet);
    try t.expect(d >= interact.talk_reach_px and d < Uses.toss_px);
    try t.expect(!g.solid[overworld.tile_index(g.uses.bait.at)]);
}

test "flares: lit ahead, burn four hours; a fifth takes the one nearest burning out" {
    const t = std.testing;
    var g = quiet_game();
    try holding(&g, .scare_em, 5);
    use(&g);
    try t.expect(g.sounds.contains(.flare_strike));
    try t.expectEqual(@as(u16, Uses.flare_ticks - 1), g.uses.flares.items[0].left);
    for (0..3) |_| use(&g);
    for (g.uses.flares.items) |f| try t.expect(f.left > 0);
    use(&g);
    try t.expectEqual(@as(u8, 0), g.inventory.count_of(.scare_em));
    try t.expectEqual(@as(u16, Uses.flare_ticks - 1), g.uses.flares.items[0].left);
    for (g.uses.flares.items[1..]) |f| try t.expect(f.left < Uses.flare_ticks - 1);
    for (0..Uses.flare_ticks) |_| g.step(.empty);
    for (g.uses.flares.items) |f| try t.expectEqual(@as(u16, 0), f.left);
}

fn lone(g: *Game, k: mob_types.Kind) void {
    test_util.arena(g, overworld.baked.mob_homes[0..1], &.{k});
}

test "by night a crab chasing you breaks off in a flare's light; by day it keeps on" {
    const t = std.testing;
    for ([_]bool{ true, false }) |night| {
        var g = Game.init_plain();
        g.day_tick = if (night) 0 else noon;
        lone(&g, .crab);
        const m = g.mobs.middle(0);
        g.player.place(.{ m[0] + 40, m[1] - 26 });
        for (0..120) |_| {
            if (g.mobs.state[0] == .chase) break;
            g.step(.empty);
        }
        try t.expectEqual(mob_types.State.chase, g.mobs.state[0]);
        g.uses.flares.items[0] = .{ .at = g.player.feet_middle(), .left = 600 };
        // a lunge under way finishes first; after that a shied crab only wanders
        for (0..150) |_| g.step(.empty);
        var after: usize = 0;
        const health = g.vitals.health;
        for (0..150) |_| {
            g.vitals.hurt_cool = 0;
            g.step(.empty);
            after += @intFromBool(g.mobs.state[0] != .patrol);
        }
        try t.expectEqual(night, after == 0);
        if (night) try t.expectEqual(health, g.vitals.health);
    }
}

test "the bait: a grazer swings at it, not you, and the blows do nothing; gone, you again" {
    const t = std.testing;
    var g = Game.init_plain();
    g.day_tick = noon;
    lone(&g, .grazer);
    const m = g.mobs.middle(0);
    g.player.place(.{ m[0] + 60, m[1] + 30 });
    g.uses.bait = .{ .at = .{ m[0] - 40, m[1] }, .left = Uses.bait_ticks };
    const me = g.player.feet_middle();
    try t.expectEqual(Annoy.Aim.bait, aim_of(&g, 0, me));
    var nearest: f32 = 1000;
    var swings: usize = 0;
    var swats: usize = 0;
    while (g.uses.bait.left > 0) {
        g.step(.empty);
        nearest = @min(nearest, engine.vecmath.distance(g.mobs.middle(0), g.uses.bait.at));
        swings += @intFromBool(g.mobs.state[0] == .lunge);
        swats += @intFromBool(g.sounds.contains(.bait_swat));
    }
    try t.expect(nearest < 20 and swings > 0 and swats > 0);
    try t.expectEqual(Annoy.Aim.player, aim_of(&g, 0, me));
}

test "the bait's stacks drop on the status clock, its reach with them" {
    const t = std.testing;
    var g = Game.init_plain();
    g.day_tick = noon;
    lone(&g, .grazer);
    const m = g.mobs.middle(0);
    const me = @Vector(2, f32){ 0, 0 };
    g.uses.bait = .{ .at = .{ m[0] - 56, m[1] }, .left = Uses.bait_ticks };
    const every = Status.rules.get(.annoying).ticks;
    for ([_]u3{ 3, 2, 1, 0 }) |n| {
        try t.expectEqual(n, Uses.bait_stacks(&g.uses));
        try t.expectEqual(n == 3, aim_of(&g, 0, me) == .bait);
        g.uses.bait.left -|= every;
    }
}

test "the bait reaching the collie draws its whole herd, a member far from it too" {
    const t = std.testing;
    var g = Game.init_plain();
    const home = overworld.baked.mob_homes[0];
    const far = @Vector(2, f32){ home[0] + 140, home[1] };
    test_util.arena(&g, &.{ home, far }, &.{ .collie, .grazer });
    try t.expectEqual(@as(?usize, 0), g.mobs.herd.leader(&g.mobs, 1));
    const m = g.mobs.middle(0);
    g.uses.bait = .{ .at = .{ m[0] - 40, m[1] }, .left = Uses.bait_ticks };
    const me = @Vector(2, f32){ 0, 0 };
    try t.expectEqual(Annoy.Aim.bait, aim_of(&g, 0, me));
    try t.expectEqual(Annoy.Aim.bait, aim_of(&g, 1, me));
    g.mobs.state[0] = .down;
    try t.expectEqual(Annoy.Aim.player, aim_of(&g, 1, me));
}

test "mobs near an annoying one swing at it, full hits; it takes them and keeps on you" {
    const t = std.testing;
    var g = Game.init_plain();
    g.day_tick = noon;
    const home = overworld.baked.mob_homes[0];
    test_util.arena(&g, &.{ home, .{ home[0] + 30, home[1] } }, &.{ .grazer, .grazer });
    const m = g.mobs.middle(0);
    g.player.place(.{ m[0] - 50, m[1] + 20 });
    const me = g.player.feet_middle();
    const annoying = Status.Carrier.mob(0);
    const full = g.mobs.hp[0];
    var opened = false;
    var clashed = false;
    var huffed = false;
    for (0..600) |_| {
        g.statuses.add(annoying, .annoying, Status.rules.get(.annoying).ticks, 3);
        try t.expectEqual(Annoy.Aim.player, aim_of(&g, 0, me));
        if (g.mobs.alive(0)) try t.expectEqual(Annoy.Aim{ .mob = 0 }, aim_of(&g, 1, me));
        g.step(.empty);
        g.vitals.hurt_cool = 0;
        opened = opened or g.mobs.state[0] == .open;
        clashed = clashed or g.sounds.contains(.mob_clash);
        huffed = huffed or g.parts.count(.huff) > 0;
    }
    try t.expect(clashed and huffed);
    try t.expect(g.mobs.hp[0] < full and opened);
    try t.expectEqual(g.mobs.hp[1], g.mobs.row(1).hp);
}

fn aim_of(g: *const Game, i: usize, me: @Vector(2, f32)) Annoy.Aim {
    return Annoy.gather(g).aim(g, i, me);
}
