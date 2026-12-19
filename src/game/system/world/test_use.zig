//! tests: the held consumables in play: the slow heal's clock, the flare's scare, the bait

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const fight_hp = @import("../../fight/hp.zig");
const overworld = @import("../../overworld.zig");
const world_lighting = @import("../../world/lighting.zig");
const mend_every = EntityStatus.rules.get(.mend).ticks;
const Game = @import("../../Game.zig");
const interact = @import("interact.zig");
const item = @import("../../item.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const test_util = @import("../test_util.zig");
const EntityStatus = @import("../../entity/Status.zig");
const use = @import("use.zig");
const entity_mob = @import("../../entity/mob.zig");
const FightAnnoy = @import("../fight/Annoy.zig");

const noon = 12 * world_lighting.ticks_per_hour;

fn quiet_game() Game {
    var game = Game.init_plain();
    game.mobs.n = 0;
    game.day_tick = noon;
    return game;
}

fn holding(game: *Game, id: item.Id, count: u8) !void {
    try std.testing.expect(game.inventory.add(id, count));
    game.inventory.put_left(id);
    try std.testing.expectEqual(@as(?item.Id, id), game.inventory.held());
}

fn press_interact(game: *Game) void {
    game.step(.empty);
    game.step(test_util.press(.interact));
}

test "slowheal: refused at full health; then a half heart a second, six, through a hit" {
    const t = std.testing;
    var game = quiet_game();
    try holding(&game, .slowheal, 2);
    press_interact(&game);
    try t.expect(!use.mending(game.make_scene()) and game.inventory.counts().get(.slowheal) == 2);
    game.vitals.health = 1;
    press_interact(&game);
    try t.expect(use.mending(game.make_scene()) and game.sounds.contains(.slowheal));
    try t.expectEqual(@as(u8, 1), game.inventory.counts().get(.slowheal));
    press_interact(&game);
    try t.expectEqual(@as(u8, 1), game.inventory.counts().get(.slowheal));
    var gained_at: [use.mend_halves]u32 = undefined;
    var gains: usize = 0;
    var was = game.vitals.health;
    // the start tick and the second press's two ran the clock three times
    var since: u32 = 3;
    while (since < use.mend_halves * mend_every + 30) : (since += 1) {
        if (since == 150) game.mob_hit(fight_hp.half_heart, game.player.feet_middle());
        game.vitals.hurt_cool = 0;
        game.step(.empty);
        if (game.vitals.health > was) {
            gained_at[gains] = since + 1;
            gains += 1;
        }
        was = game.vitals.health;
    }
    try t.expectEqual(@as(usize, 6), gains);
    try t.expectEqual(1 + (use.mend_halves - 1) * fight_hp.half_heart, game.vitals.health);
    for (gained_at[0..gains], 1..) |at, k| {
        try t.expectEqual(@as(u32, @intCast(k * mend_every)), at);
    }
    try t.expect(!use.mending(game.make_scene()));
}

test "the last one used leaves its quickslot empty; nothing held, E does nothing" {
    const t = std.testing;
    var game = quiet_game();
    try holding(&game, .ragebait, 1);
    press_interact(&game);
    try t.expectEqual(@as(u8, 0), game.inventory.counts().get(.ragebait));
    try t.expectEqual(@as(?item.Id, null), game.inventory.held());
    try t.expect(game.uses.bait.left > 0 and game.sounds.contains(.bait_drop));
    const at = game.uses.bait.at;
    press_interact(&game);
    try t.expectEqual(at, game.uses.bait.at);
}

test "a toss lands toss_px ahead on open ground, short of a wall on the way" {
    const t = std.testing;
    var game = quiet_game();
    game.player.dir = .down;
    const feet = engine_fixed.to_float(game.player.feet_middle());
    const feet_px = engine_fixed.px(game.player.feet_middle());
    try holding(&game, .ragebait, 2);
    for (0..use.toss_px + 1) |down| {
        game.solid[overworld.tile_index(feet_px + engine_fixed.Vec{ 0, @intCast(down) })] = false;
    }
    press_interact(&game);
    try t.expectEqual(@as(f32, use.toss_px), engine_vecmath.distance(game.uses.bait.at, feet));
    // a tile apart from the reach point (toss_px - 12 = 16 px past it)
    game.solid[overworld.tile_index(feet_px + engine_fixed.Vec{ 0, use.toss_px })] = true;
    press_interact(&game);
    const tossed = engine_vecmath.distance(game.uses.bait.at, feet);
    try t.expect(tossed >= interact.talk_reach_px and tossed < use.toss_px);
    const bait_px = engine_fixed.px(engine_fixed.from_floats(game.uses.bait.at));
    try t.expect(!game.solid[overworld.tile_index(bait_px)]);
}

test "flares: lit ahead, burn four hours; a fifth takes the one nearest burning out" {
    const t = std.testing;
    var game = quiet_game();
    try holding(&game, .scare_em, 5);
    press_interact(&game);
    try t.expect(game.sounds.contains(.flare_strike));
    try t.expectEqual(@as(u16, use.flare_ticks - 1), game.uses.flares.items[0].left);
    for (0..3) |_| press_interact(&game);
    for (game.uses.flares.items) |flare| try t.expect(flare.left > 0);
    press_interact(&game);
    try t.expectEqual(@as(u8, 0), game.inventory.counts().get(.scare_em));
    try t.expectEqual(@as(u16, use.flare_ticks - 1), game.uses.flares.items[0].left);
    for (game.uses.flares.items[1..]) |flare| try t.expect(flare.left < use.flare_ticks - 1);
    for (0..use.flare_ticks) |_| game.step(.empty);
    for (game.uses.flares.items) |flare| try t.expectEqual(@as(u16, 0), flare.left);
}

fn lone(game: *Game, k: entity_mob.Kind) void {
    test_util.arena(game, overworld.baked.mob_homes[0..1], &.{k});
}

test "by night a crab chasing you breaks off in a flare's light; by day it keeps on" {
    const t = std.testing;
    for ([_]bool{ true, false }) |night| {
        var game = Game.init_plain();
        game.day_tick = if (night) 0 else noon;
        lone(&game, .crab);
        const middle = engine_fixed.to_float(game.mobs.middle(0));
        game.player.place(engine_fixed.from_floats(.{ middle[0] + 40, middle[1] - 26 }));
        for (0..120) |_| {
            if (game.mobs.state[0] == .chase) break;
            game.step(.empty);
        }
        try t.expectEqual(entity_mob.State.chase, game.mobs.state[0]);
        const feet = engine_fixed.to_float(game.player.feet_middle());
        game.uses.flares.items[0] = .{ .at = feet, .left = 600 };
        // a lunge under way finishes first; after that a shied crab only wanders
        for (0..150) |_| game.step(.empty);
        var after: usize = 0;
        const health = game.vitals.health;
        for (0..150) |_| {
            game.vitals.hurt_cool = 0;
            game.step(.empty);
            after += @intFromBool(game.mobs.state[0] != .patrol);
        }
        try t.expectEqual(night, after == 0);
        if (night) try t.expectEqual(health, game.vitals.health);
    }
}

test "the bait: a grazer swings at it, not you, and the blows do nothing; gone, you again" {
    const t = std.testing;
    var game = Game.init_plain();
    game.day_tick = noon;
    lone(&game, .grazer);
    const middle = engine_fixed.to_float(game.mobs.middle(0));
    game.player.place(engine_fixed.from_floats(.{ middle[0] + 60, middle[1] + 30 }));
    game.uses.bait = .{ .at = .{ middle[0] - 40, middle[1] }, .left = use.bait_ticks };
    const player_at = engine_fixed.to_float(game.player.feet_middle());
    try t.expectEqual(FightAnnoy.Aim.bait, aim_of(&game, 0, player_at));
    var nearest: f32 = 1000;
    var swings: usize = 0;
    var swats: usize = 0;
    while (game.uses.bait.left > 0) {
        game.step(.empty);
        const at = engine_fixed.to_float(game.mobs.middle(0));
        nearest = @min(nearest, engine_vecmath.distance(at, game.uses.bait.at));
        swings += @intFromBool(game.mobs.state[0] == .lunge);
        swats += @intFromBool(game.sounds.contains(.bait_swat));
    }
    try t.expect(nearest < 20);
    try t.expect(swings > 0);
    try t.expect(swats > 0);
    try t.expectEqual(FightAnnoy.Aim.player, aim_of(&game, 0, player_at));
}

test "the bait's stacks drop on the status clock, its reach with them" {
    const t = std.testing;
    var game = Game.init_plain();
    game.day_tick = noon;
    lone(&game, .grazer);
    const middle = engine_fixed.to_float(game.mobs.middle(0));
    const player_at = @Vector(2, f32){ 0, 0 };
    game.uses.bait = .{ .at = .{ middle[0] - 56, middle[1] }, .left = use.bait_ticks };
    const every = EntityStatus.rules.get(.annoying).ticks;
    for ([_]u3{ 3, 2, 1, 0 }) |stacks| {
        try t.expectEqual(stacks, game.uses.bait_stacks());
        try t.expectEqual(stacks == 3, aim_of(&game, 0, player_at) == .bait);
        game.uses.bait.left -|= every;
    }
}

test "the bait reaching the collie draws its whole herd, a member far from it too" {
    const t = std.testing;
    var game = Game.init_plain();
    const home = overworld.baked.mob_homes[0];
    const far = @Vector(2, f32){ home[0] + 140, home[1] };
    test_util.arena(&game, &.{ home, far }, &.{ .collie, .grazer });
    try t.expectEqual(@as(?usize, 0), game.mobs.herd.leader(&game.mobs, 1));
    const middle = engine_fixed.to_float(game.mobs.middle(0));
    game.uses.bait = .{ .at = .{ middle[0] - 40, middle[1] }, .left = use.bait_ticks };
    const player_at = @Vector(2, f32){ 0, 0 };
    try t.expectEqual(FightAnnoy.Aim.bait, aim_of(&game, 0, player_at));
    try t.expectEqual(FightAnnoy.Aim.bait, aim_of(&game, 1, player_at));
    game.mobs.state[0] = .down;
    try t.expectEqual(FightAnnoy.Aim.player, aim_of(&game, 1, player_at));
}

test "mobs near an annoying one swing at it, full hits; it takes them and keeps on you" {
    const t = std.testing;
    var game = Game.init_plain();
    game.day_tick = noon;
    const home = overworld.baked.mob_homes[0];
    test_util.arena(&game, &.{ home, .{ home[0] + 30, home[1] } }, &.{ .grazer, .grazer });
    const middle = engine_fixed.to_float(game.mobs.middle(0));
    game.player.place(engine_fixed.from_floats(.{ middle[0] - 50, middle[1] + 20 }));
    const player_at = engine_fixed.to_float(game.player.feet_middle());
    const annoying = EntityStatus.Carrier.mob(0);
    const full = game.mobs.hp[0];
    var opened = false;
    var clashed = false;
    var huffed = false;
    for (0..600) |_| {
        game.statuses.add(annoying, .annoying, EntityStatus.rules.get(.annoying).ticks, 3);
        try t.expectEqual(FightAnnoy.Aim.player, aim_of(&game, 0, player_at));
        if (game.mobs.alive(0)) {
            try t.expectEqual(FightAnnoy.Aim{ .mob = 0 }, aim_of(&game, 1, player_at));
        }
        game.step(.empty);
        game.vitals.hurt_cool = 0;
        opened = opened or game.mobs.state[0] == .open;
        clashed = clashed or game.sounds.contains(.mob_clash);
        huffed = huffed or game.parts.count(.huff) > 0;
    }
    try t.expect(clashed and huffed);
    try t.expect(game.mobs.hp[0] < full and opened);
    try t.expectEqual(game.mobs.hp[1], game.mobs.row(1).hp);
}

fn aim_of(game: *Game, i: usize, player_at: @Vector(2, f32)) FightAnnoy.Aim {
    const at = engine_fixed.from_floats(player_at);
    return FightAnnoy.gather(game.make_scene()).aim(game.make_scene(), i, at);
}
