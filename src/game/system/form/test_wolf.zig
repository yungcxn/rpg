//! tests: the wolf's kit, its time and its howl

const std = @import("std");
const health = @import("../../player/health.zig");
const hp = @import("../../fight/hp.zig");
const game_overworld = @import("../../overworld.zig");
const Kit = @import("../../audio/Kit.zig");
const human = @import("../../player/form/human.zig");
const player_form_wolf = @import("../../player/form/wolf.zig");
const Game = @import("../../Game.zig");
const sound = @import("../player/sound.zig");
const fight_hit = @import("../fight/hit.zig");
const test_util = @import("../test_util.zig");
const entity_mob = @import("../../entity/mob.zig");
const player_look = @import("../../player/look.zig");

test "wolf time: a change needs a quarter, drains as a wolf, forces the change back" {
    const t = std.testing;
    var game = Game.init_plain();
    _ = game.inventory.add(.moon_ring, 1);
    game.vitals.form_time = health.form_min - 1;
    game.step(test_util.press(.morph));
    try t.expect(game.player.mode != .morph and game.sounds.contains(.tired));
    game.vitals.form_time = health.form_max;
    game.step(.empty);
    game.step(test_util.press(.morph));
    try t.expect(game.player.mode == .morph and game.sounds.contains(.wolf_change_bends_1));
    while (game.player.mode == .morph) game.step(.empty);
    try t.expect(game.player.form == .wolf);
    const before = game.vitals.form_time;
    for (0..60) |_| game.step(.empty);
    try t.expectEqual(before - health.parts(60), game.vitals.form_time);
    game.vitals.form_time = health.part;
    game.step(.empty);
    game.step(.empty);
    try t.expect(game.player.mode == .morph and game.player.morph_to == .human);
    while (game.player.mode == .morph) game.step(.empty);
    try t.expect(game.player.form == .human);
    const low = game.vitals.form_time;
    game.step(.empty);
    try t.expect(game.vitals.form_time > low);
}

test "each body level the wolf lasts a tenth longer" {
    const t = std.testing;
    var game = Game.init_plain();
    game.player.form = .wolf;
    for ([_]i32{ 10, 9, 8 }, 1..) |tenths, level| {
        game.player.scariness = @intCast(level);
        try t.expectEqual(@divExact(health.part * tenths, 10), game.player.form_drain());
    }
}

test "the wolf's kit: two paws a stride on its contact frames, each over the step pitched down" {
    const t = std.testing;
    var game = Game.init_plain();
    game.player.form = .wolf;
    var cycles: u32 = 0;
    var steps: u32 = 0;
    for (0..4 * 32) |_| {
        game.step(test_util.press(.right));
        const ground, const foot = for (std.enums.values(Kit.Ground)) |ground| {
            const pair = human.steps.get(ground);
            if (game.sounds.contains(pair[0])) break .{ ground, pair[0] };
            if (game.sounds.contains(pair[1])) break .{ ground, pair[1] };
        } else continue;
        steps += 1;
        const paw = player_form_wolf.kit.step.get(ground);
        try t.expect(game.sounds.contains(paw.layer.?));
        try t.expect(@abs(game.sounds.of(foot).?.pitch - paw.pitch) <=
            sound.step_wander);
        const contacts = player_look.contacts(&game.player);
        try t.expect(
            std.mem.indexOfScalar(u8, &contacts, @intCast(player_look.frame(&game.player))) != null,
        );
        if (foot == human.steps.get(ground)[0]) cycles += 1;
    }
    try t.expect(steps >= 11 and steps <= 13);
    try t.expect(cycles >= 5);
    var human_game = Game.init_plain();
    var pitches: std.StaticBitSet(2 * sound.step_wander + 1) = .empty;
    for (0..600) |_| {
        human_game.step(test_util.press(.right));
        if (human_game.sounds.contains(.step)) pitches.set(
            @intCast(human_game.sounds.of(.step).?.pitch + sound.step_wander),
        );
    }
    try t.expect(pitches.count() >= 3);
}

test "the wolf's kit: its own yelp, pant and whine" {
    const t = std.testing;
    var game = Game.init_plain();
    game.player.form = .wolf;
    game.mobs.n = 0;
    game.vitals.health = 2 * hp.heart;
    game.hurt_player(hp.half_heart, .{ 0, 0 });
    try t.expect(game.sounds.contains(.wolf_yelp) and !game.sounds.contains(.hurt));
    try t.expect(!game.sounds.contains(.wolf_whine));
    game.vitals.hurt_cool = 0;
    game.hurt_player(hp.half_heart, .{ 0, 0 });
    try t.expect(game.sounds.contains(.wolf_whine));
    game.player.knock = .{ 0, 0 };
    for (0..20) |_| game.step(.empty);
    game.vitals.stamina = 0;
    game.step(test_util.press(.attack));
    try t.expect(game.sounds.contains(.wolf_pant) and !game.sounds.contains(.tired));
    var human_game = Game.init_plain();
    human_game.hurt_player(hp.half_heart, .{ 0, 0 });
    try t.expect(human_game.sounds.contains(.hurt) and !human_game.sounds.contains(.wolf_yelp));
}

test "the forced change back is torn, a chosen one is not" {
    const t = std.testing;
    var game = Game.init_plain();
    game.player.form = .wolf;
    game.vitals.form_time = health.part;
    game.step(.empty);
    game.step(.empty);
    try t.expect(game.player.mode == .morph and game.sounds.contains(.wolf_torn));
    try t.expect(!game.sounds.contains(.morph_out));
    var second = Game.init_plain();
    second.player.form = .wolf;
    second.step(test_util.press(.morph));
    try t.expect(second.player.mode == .morph and !second.sounds.contains(.wolf_torn));
    try t.expect(!second.sounds.contains(.morph_out));
}

test "claws that glance off a guard scrape, they do not ring like the sword" {
    const t = std.testing;
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.crab});
    _ = test_util.mob_target(&game, 22);
    game.player.form = .wolf;
    const from = game.player.feet_middle();
    _ = fight_hit.hit_mob(game.make_scene(), 0, .light, 1, 1, from, .rake);
    _ = fight_hit.hit_mob(game.make_scene(), 0, .light, 1, 1, from, .rake);
    try t.expectEqual(entity_mob.State.guard, game.mobs.state[0]);
    game.sounds = .empty;
    try t.expect(!fight_hit.hit_mob(game.make_scene(), 0, .light, 1, 1, from, .rake));
    try t.expect(game.sounds.contains(.wolf_scrape));
    try t.expect(!game.sounds.contains(.crab_clink) and !game.sounds.contains(.clink));
}
