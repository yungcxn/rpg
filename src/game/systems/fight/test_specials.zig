//! tests: the mob specialties across the game: sounds, particles and the player's hurt

const std = @import("std");
const player_health = @import("../../player/health.zig");
const overworld = @import("../../overworld.zig");
const Game = @import("../../Game.zig");
const hits = @import("hits.zig");
const recipes = @import("recipes");
const entities_mobs_types = @import("../../entities/mobs/types.zig");
const entities_mobs_kinds = @import("../../entities/mobs/kinds.zig");
const test_util = @import("../test_util.zig");
const t = std.testing;

fn heard(game: *const Game, sound: recipes.Id) bool {
    return game.sounds.contains(sound);
}

test "a grazer skids at its lawn's line, heard, and the player past it stays unhurt" {
    var game = Game.init_plain();
    test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{.grazer});
    test_util.feet_at(&game, game.mobs.middle(0) + @Vector(2, f32){ 70, 0 });
    var skids: u32 = 0;
    for (0..400) |_| {
        game.sounds = .empty;
        game.step(.empty);
        skids += @intFromBool(heard(&game, .grazer_skid));
    }
    try t.expect(skids >= 2);
    try t.expectEqual(@as(u16, player_health.start_health), game.vitals.health);
}

test "a hit that knocks a grazer over its line blinds it: the lost signal sound" {
    var game = Game.init_plain();
    const home = overworld.baked.mob_homes[0];
    test_util.arena(&game, &.{home}, &.{.grazer});
    const lawn = entities_mobs_kinds.table.get(.grazer).lawn.?;
    game.mobs.pos[0][0] += lawn.lone_px - 4;
    game.mobs.state[0] = .open;
    game.mobs.timer[0] = 50;
    const middle = game.mobs.middle(0);
    test_util.feet_at(&game, middle + @Vector(2, f32){ -30, 0 });
    _ = hits.hit_mob(game.make_scene(), 0, .light, 1, 1, game.player.feet_middle(), .clank);
    var lost = false;
    for (0..40) |_| {
        game.sounds = .empty;
        game.step(.empty);
        lost = lost or heard(&game, .grazer_lost);
    }
    try t.expect(lost);
}

test "a crab hit on its rim rolls; into the player it hurts more than a clamp; a roll passes it" {
    var game = Game.init_plain();
    const home = overworld.baked.mob_homes[0];
    test_util.arena(&game, &.{home}, &.{.crab});
    const roll = entities_mobs_kinds.table.get(.crab).freewheel.?;
    game.mobs.state[0] = .guard;
    game.mobs.timer[0] = 40;
    game.mobs.face[0] = .{ 0, 1 };
    const middle = game.mobs.middle(0);
    test_util.feet_at(&game, middle + @Vector(2, f32){ -30, 0 });
    game.sounds = .empty;
    _ = hits.hit_mob(game.make_scene(), 0, .light, 1, 1, game.player.feet_middle(), .clank);
    try t.expect(heard(&game, .wheel_roll));
    test_util.feet_at(&game, middle + @Vector(2, f32){ 60, 0 });
    var hurt_at: ?usize = null;
    for (0..120) |k| {
        game.step(.empty);
        if (game.vitals.health < player_health.start_health) {
            hurt_at = k;
            break;
        }
    }
    try t.expect(hurt_at != null);
    try t.expectEqual(@as(u16, player_health.start_health - roll.hit_harm), game.vitals.health);
    try t.expectEqual(entities_mobs_types.State.recover, game.mobs.state[0]);
    var roll_game = Game.init_plain();
    test_util.arena(&roll_game, &.{home}, &.{.crab});
    roll_game.mobs.state[0] = .roll;
    roll_game.mobs.timer[0] = roll.ticks;
    roll_game.mobs.aim[0] = .{ roll.speed, 0 };
    test_util.feet_at(&roll_game, roll_game.mobs.middle(0) + @Vector(2, f32){ 40, 0 });
    roll_game.player.mode = .roll;
    for (0..4) |_| roll_game.step(.empty);
    try t.expectEqual(@as(u16, player_health.start_health), roll_game.vitals.health);
}

test "a bowled crab into a grazer: sparks and the slam sound" {
    var game = Game.init_plain();
    const home = overworld.baked.mob_homes[0];
    test_util.arena(&game, &.{ home, .{ home[0] + 40, home[1] } }, &.{ .crab, .grazer });
    const roll = entities_mobs_kinds.table.get(.crab).freewheel.?;
    game.mobs.state[0] = .roll;
    game.mobs.timer[0] = roll.ticks;
    game.mobs.aim[0] = .{ roll.speed, 0 };
    test_util.still(&game, 1);
    test_util.feet_at(&game, game.mobs.middle(0) + @Vector(2, f32){ 0, -200 });
    var slammed = false;
    const sparks_before = game.parts.n;
    for (0..60) |_| {
        game.sounds = .empty;
        game.step(.empty);
        if (heard(&game, .slam)) {
            slammed = true;
            break;
        }
    }
    try t.expect(slammed);
    try t.expect(game.parts.n > sparks_before);
}

test "a collie's fetch of a stray is heard: the gallop out, the bump of its drive" {
    var game = Game.init_plain();
    const home = overworld.baked.mob_homes[0];
    test_util.arena(&game, &.{ home, .{ home[0] + 60, home[1] } }, &.{ .collie, .grazer });
    const lawn = entities_mobs_kinds.table.get(.grazer).lawn.?;
    const shed = entities_mobs_kinds.table.get(.collie).shed.?;
    game.mobs.state[1] = .blind;
    game.mobs.timer[1] = 600;
    game.mobs.pos[1][0] = home[0] + lawn.herd_px + 24;
    game.mobs.herd.set_stray(1, true);
    test_util.feet_at(&game, game.mobs.middle(0) + @Vector(2, f32){ 0, 100 });
    var fetched = false;
    var bumped = false;
    for (0..shed.ticks) |_| {
        game.sounds = .empty;
        game.step(.empty);
        fetched = fetched or heard(&game, .collie_gallop);
        if (heard(&game, .collie_bump)) {
            bumped = true;
            break;
        }
    }
    if (!(fetched and bumped)) {
        const mobs = game.mobs;
        std.debug.print("collie {any} {t} t{d} p{any}; stray {any} {t} f{} b{}\n", .{
            mobs.pos[0],
            mobs.state[0],
            mobs.timer[0],
            game.player.feet_middle(),
            mobs.pos[1],
            mobs.state[1],
            fetched,
            bumped,
        });
    }
    try t.expect(fetched and bumped);
}

test "a side hit turns a banger and its next bang fires into its own herd" {
    var game = Game.init_plain();
    const home = overworld.baked.mob_homes[0];
    test_util.arena(&game, &.{ home, .{ home[0] - 44, home[1] } }, &.{ .banger, .grazer });
    game.mobs.state[0] = .brace;
    game.mobs.timer[0] = 600;
    test_util.still(&game, 1);
    const middle = game.mobs.middle(0);
    test_util.feet_at(&game, middle + @Vector(2, f32){ 30, 0 });
    game.sounds = .empty;
    _ = hits.hit_mob(game.make_scene(), 0, .light, 1, 1, game.player.feet_middle(), .clank);
    try t.expect(heard(&game, .banger_turn));
    const turn = entities_mobs_kinds.table.get(.banger).blast.?.turn;
    var waited: u32 = 0;
    while (game.mobs.state[0] == .turn and waited < 4 * turn) : (waited += 1) game.step(.empty);
    try t.expectEqual(entities_mobs_types.State.brace, game.mobs.state[0]);
    game.mobs.state[0] = .hiss;
    game.mobs.timer[0] = 1;
    const hp = game.mobs.hp[1];
    for (0..8) |_| game.step(.empty);
    try t.expect(game.mobs.hp[1] < hp);
}

test "a tripod's slip is heard on both knocks off its stepping legs, the toppling one too" {
    var game = Game.init_plain();
    const home = overworld.baked.mob_homes[0];
    test_util.arena(&game, &.{home}, &.{.tripod});
    const middle = game.mobs.middle(0);
    test_util.feet_at(&game, middle + @Vector(2, f32){ 30, 0 });
    const from = game.player.feet_middle();
    game.mobs.walked[0] = true;
    game.sounds = .empty;
    _ = hits.hit_mob(game.make_scene(), 0, .light, 1, 1, from, .clank);
    try t.expect(heard(&game, .tripod_slip));
    game.mobs.walked[0] = true;
    game.sounds = .empty;
    _ = hits.hit_mob(game.make_scene(), 0, .light, 1, 1, from, .clank);
    try t.expect(heard(&game, .tripod_slip));
}
