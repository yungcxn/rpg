//! tests: the wolf's kit, its time and its howl

const std = @import("std");
const FxJuice = @import("../../fx/Juice.zig");
const player_health = @import("../../player/health.zig");
const fight_hp = @import("../../fight/hp.zig");
const overworld = @import("../../overworld.zig");
const Player = @import("../../Player.zig");
const world_ambience_calls = @import("../../world/ambience/calls.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_classes = @import("../../fight/classes.zig");
const audio_kit = @import("../../audio/kit.zig");
const player_form_human = @import("../../player/form/human.zig");
const player_form_wolf = @import("../../player/form/wolf.zig");
const Game = @import("../../Game.zig");
const player_sounds = @import("../player/sounds.zig");
const fight_hits = @import("../fight/hits.zig");
const weapons = @import("../weapons.zig");
const test_util = @import("../test_util.zig");
const recipes = @import("recipes");
const PlayerForm = @import("../../player/Form.zig");
const entities_mobs_types = @import("../../entities/mobs/types.zig");
const player_look = @import("../../player/look.zig");
const world_ambience_call_ids = @import("../../world/ambience/call_ids.zig");

test "wolf time: a change needs a quarter, drains as a wolf, forces the change back" {
    const t = std.testing;
    var game = Game.init_plain();
    _ = game.inventory.add(.moon_ring, 1);
    game.vitals.form_time = player_health.form_min - 1;
    game.step(test_util.press(.morph));
    try t.expect(game.player.mode != .morph and game.sounds.contains(.tired));
    game.vitals.form_time = player_health.form_max;
    game.step(.empty);
    game.step(test_util.press(.morph));
    try t.expect(game.player.mode == .morph and game.sounds.contains(.morph_in));
    for (0..Player.morph_in_ticks) |_| game.step(.empty);
    try t.expect(game.player.form == .wolf);
    const before = game.vitals.form_time;
    for (0..60) |_| game.step(.empty);
    try t.expectEqual(before - 60, game.vitals.form_time);
    game.vitals.form_time = 1;
    game.step(.empty);
    game.step(.empty);
    try t.expect(game.player.mode == .morph and game.player.morph_to == .human);
    for (0..Player.morph_out_ticks + 1) |_| game.step(.empty);
    try t.expect(game.player.form == .human);
    const low = game.vitals.form_time;
    game.step(.empty);
    try t.expect(game.vitals.form_time > low);
}

test "the wolf's kit: two paws a lope on its contact frames, each over the step pitched down" {
    const t = std.testing;
    var game = Game.init_plain();
    game.player.form = .wolf;
    var cycles: u32 = 0;
    var steps: u32 = 0;
    for (0..4 * 32) |_| {
        game.step(test_util.press(.right));
        const ground, const foot = for (std.enums.values(audio_kit.Ground)) |ground| {
            const pair = player_form_human.steps.get(ground);
            if (game.sounds.contains(pair[0])) break .{ ground, pair[0] };
            if (game.sounds.contains(pair[1])) break .{ ground, pair[1] };
        } else continue;
        steps += 1;
        const paw = player_form_wolf.kit.step.get(ground);
        try t.expect(game.sounds.contains(paw.layer.?));
        try t.expect(@abs(game.sounds.of(foot).?.pitch - paw.pitch) <=
            player_sounds.step_wander);
        try t.expect(PlayerForm.forms.get(.wolf).look.steps[0] == player_look.frame(&game.player) or
            PlayerForm.forms.get(.wolf).look.steps[1] == player_look.frame(&game.player));
        if (foot == player_form_human.steps.get(ground)[0]) cycles += 1;
    }
    try t.expect(steps >= 7);
    try t.expect(steps <= 8);
    try t.expect(cycles >= 3);
    var human_game = Game.init_plain();
    var pitches: std.StaticBitSet(2 * player_sounds.step_wander + 1) = .empty;
    for (0..600) |_| {
        human_game.step(test_util.press(.right));
        if (human_game.sounds.contains(.step)) pitches.set(
            @intCast(human_game.sounds.of(.step).?.pitch + player_sounds.step_wander),
        );
    }
    try t.expect(pitches.count() >= 3);
}

test "the wolf's kit: its own yelp, pant, swipes from alternate paws, the maul's roar" {
    const t = std.testing;
    var game = Game.init_plain();
    game.player.form = .wolf;
    game.mobs.n = 0;
    game.vitals.health = 2 * fight_hp.heart;
    game.hurt(fight_hp.half_heart, .{ 0, 0 });
    try t.expect(game.sounds.contains(.wolf_yelp) and !game.sounds.contains(.hurt));
    try t.expect(!game.sounds.contains(.wolf_whine));
    game.vitals.hurt_cool = 0;
    game.hurt(fight_hp.half_heart, .{ 0, 0 });
    try t.expect(game.sounds.contains(.wolf_whine));
    game.player.knock = .{ 0, 0 };
    game.player.dir = .up;
    for (0..20) |_| game.step(.empty);
    game.step(test_util.press(.attack));
    try t.expect(game.sounds.contains(.claw) and game.sounds.of(.claw).?.pan > 0);
    _ = test_util.heard_over(&game, .empty, 9);
    game.step(test_util.press(.attack));
    const heard = game.sounds;
    try t.expect(
        heard.contains(.claw) and heard.of(.claw).?.pan < 0 and heard.of(.claw).?.pitch > 0,
    );
    _ = test_util.heard_over(&game, .empty, 9);
    game.step(test_util.press(.attack));
    try t.expect(game.sounds.contains(.wolf_roar) and game.sounds.of(.claw).?.pitch < 0);
    for (0..60) |_| game.step(.empty);
    game.vitals.stamina = 0;
    game.step(test_util.press(.attack));
    try t.expect(game.sounds.contains(.wolf_pant) and !game.sounds.contains(.tired));
    var human_game = Game.init_plain();
    human_game.hurt(fight_hp.half_heart, .{ 0, 0 });
    try t.expect(human_game.sounds.contains(.hurt) and !human_game.sounds.contains(.wolf_yelp));
}

test "the wolf's kit: the pounce growls, rushes and lands; the charge growls rising" {
    const t = std.testing;
    var game = Game.init_plain();
    game.player.form = .wolf;
    game.mobs.n = 0;
    game.player.mode = .run;
    game.step(test_util.press(.heavy));
    try t.expect(game.sounds.contains(.wolf_growl) and !game.sounds.contains(.claw));
    const pounce = test_util.heard_over(&game, .empty, 60);
    try t.expectEqual(@as(u32, 1), pounce.get(.roll));
    try t.expectEqual(@as(u32, 1), pounce.get(.thud));
    var paws: u32 = 0;
    for ([_]recipes.Id{ .wolf_paw_grass, .wolf_paw_path, .wolf_paw_sand, .wolf_paw_wood }) |paw|
        paws += pounce.get(paw);
    try t.expect(paws >= 1);
    var second = Game.init_plain();
    second.player.form = .wolf;
    second.mobs.n = 0;
    var last: i8 = -1;
    var growls: u32 = 0;
    for (0..fight_combat.charge_max - 4) |_| {
        second.step(test_util.press(.attack));
        if (!second.sounds.contains(.wolf_growl)) continue;
        growls += 1;
        try t.expect(second.sounds.of(.wolf_growl).?.pitch >= last);
        last = second.sounds.of(.wolf_growl).?.pitch;
    }
    try t.expect(growls >= 3 and last == player_sounds.growl_top);
}

test "the wolf's weight: the pounce lands with a jolt, the charged one roars" {
    const t = std.testing;
    var game = Game.init_plain();
    game.player.form = .wolf;
    game.mobs.n = 0;
    game.player.mode = .run;
    game.step(test_util.press(.heavy));
    var jolted = false;
    for (0..60) |_| {
        game.step(.empty);
        if (game.sounds.contains(.thud)) jolted = game.juice.shake >= FxJuice.leap_shake;
    }
    try t.expect(jolted);
    var second = Game.init_plain();
    second.player.form = .wolf;
    second.mobs.n = 0;
    var roars: u32 = 0;
    for (0..fight_combat.charge_max + 40) |k| {
        second.step(if (k < fight_combat.charge_max) test_util.press(.attack) else .empty);
        if (second.sounds.contains(.wolf_roar)) roars += 1;
    }
    try t.expectEqual(@as(u32, 1), roars);
}

test "the forced change back is torn, a chosen one is not" {
    const t = std.testing;
    var game = Game.init_plain();
    game.player.form = .wolf;
    game.vitals.form_time = 1;
    game.step(.empty);
    game.step(.empty);
    try t.expect(game.player.mode == .morph and game.sounds.contains(.wolf_torn));
    try t.expect(!game.sounds.contains(.morph_out));
    var second = Game.init_plain();
    second.player.form = .wolf;
    second.step(test_util.press(.morph));
    try t.expect(second.player.mode == .morph and second.sounds.contains(.morph_out));
}

test "the howl comes back off the trees; at night a far fox answers one in three" {
    const t = std.testing;
    var answered: u32 = 0;
    var howls: u32 = 0;
    for (0..12) |i| {
        var game = Game.init_plain();
        game.set_hour(23);
        game.weather_forced = .{};
        game.player.form = .wolf;
        game.mobs.n = 0;
        game.tick = @intCast(1000 + i * 977);
        game.step(test_util.press(.heavy));
        var echo = false;
        var fox = false;
        for (0..240) |_| {
            game.step(.empty);
            echo = echo or (game.sounds.contains(
                .howl,
            ) and game.sounds.of(.howl).?.gain == Game.echo_gain);
            for (game.calls.slice()) |heard| fox =
                fox or heard.call == world_ambience_call_ids.id(&world_ambience_calls.fox);
        }
        try t.expect(echo);
        howls += 1;
        answered += @intFromBool(fox);
    }
    try t.expect(answered >= 2 and answered <= 7);
    var noon = Game.init_plain();
    noon.set_hour(12);
    noon.weather_forced = .{};
    noon.player.form = .wolf;
    noon.mobs.n = 0;
    noon.step(test_util.press(.parry));
    const fox = world_ambience_call_ids.id(&world_ambience_calls.fox);
    for (0..240) |_| {
        noon.step(.empty);
        for (noon.calls.slice()) |heard| try t.expect(heard.call != fox);
    }
}

test "the howl breaks a grazer's bar around and costs wolf time; claws rake" {
    const t = std.testing;
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 30);
    game.mobs.state[0] = .chase;
    game.player.form = .wolf;
    game.player.weapon = .glowy;
    game.player.mode = .attack;
    game.player.move = .howl;
    const before = game.vitals.form_time;
    weapons.cast(game.make_scene(), &game.runs, .howl);
    try t.expect(game.mobs.open(0));
    try t.expectEqual(test_util.grazer.hp, game.mobs.hp[0]);
    try t.expect(game.vitals.form_time < before);
    try t.expect(game.sounds.contains(.howl));
    try t.expect(game.ring.kind == .howl);
    var second = Game.init_plain();
    _ = test_util.mob_target(&second, 22);
    second.mobs.hp[0] = 1000;
    second.player.form = .wolf;
    second.player.weapon = .glowy;
    second.step(test_util.press(.attack));
    try t.expect(second.sounds.contains(.claw));
    var raked = false;
    for (0..30) |_| {
        second.step(.empty);
        raked = raked or second.sounds.contains(.rake);
    }
    try t.expect(raked);
    try t.expectEqual(
        @as(u16, 1000 - fight_classes.spec(.claws, .light1).damage),
        second.mobs.hp[0],
    );
}

test "claws that glance off a guard scrape, they do not ring like the sword" {
    const t = std.testing;
    var game = Game.init_plain();
    test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{.crab});
    _ = test_util.mob_target(&game, 22);
    game.player.form = .wolf;
    const from = game.player.feet_middle();
    _ = fight_hits.hit_mob(game.make_scene(), 0, .light, 1, 1, from, .rake);
    _ = fight_hits.hit_mob(game.make_scene(), 0, .light, 1, 1, from, .rake);
    try t.expectEqual(entities_mobs_types.State.guard, game.mobs.state[0]);
    game.sounds = .empty;
    try t.expectEqual(
        @as(u8, 0),
        fight_hits.hit_mob(game.make_scene(), 0, .light, 1, 1, from, .rake),
    );
    try t.expect(game.sounds.contains(.wolf_scrape));
    try t.expect(!game.sounds.contains(.crab_clink) and !game.sounds.contains(.clink));
}
