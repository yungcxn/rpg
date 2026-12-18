//! tests: the mob specialties across the game: sounds, particles and the player's hurt

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const overworld = @import("../../overworld.zig");
const Game = @import("../../Game.zig");
const hit = @import("hit.zig");
const recipe = @import("recipe");
const entity_mob = @import("../../entity/mob.zig");
const entity_mob_kind = @import("../../entity/mob/kind.zig");
const test_util = @import("../test_util.zig");
const Skilltree = @import("../../Skilltree.zig");
const t = std.testing;

fn heard(game: *const Game, sound: recipe.Id) bool {
    return game.sounds.contains(sound);
}

test "a grazer skids at its lawn's line, heard, and the player past it stays unhurt" {
    var game = Game.init_plain();
    test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{.grazer});
    test_util.feet_at(&game, engine_fixed.to_float(game.mobs.middle(0)) + @Vector(2, f32){ 70, 0 });
    var skids: u32 = 0;
    for (0..400) |_| {
        game.sounds = .empty;
        game.step(.empty);
        skids += @intFromBool(heard(&game, .grazer_skid));
    }
    try t.expect(skids >= 2);
    try t.expectEqual(@as(u16, Skilltree.start_health), game.vitals.health);
}

test "a hit that knocks a grazer over its line blinds it: the lost signal sound" {
    var game = Game.init_plain();
    const home = overworld.baked.mob_homes[0];
    test_util.arena(&game, &.{home}, &.{.grazer});
    const lawn = entity_mob_kind.table.get(.grazer).lawn.?;
    game.mobs.pos[0][0] += lawn.lone - engine_fixed.sub(4);
    game.mobs.state[0] = .open;
    game.mobs.timer[0] = 50;
    const middle = engine_fixed.to_float(game.mobs.middle(0));
    test_util.feet_at(&game, middle + @Vector(2, f32){ -30, 0 });
    _ = hit.hit_mob(game.make_scene(), 0, .light, 1, 1, game.player.feet_middle(), .clank);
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
    const roll = entity_mob_kind.table.get(.crab).freewheel.?;
    game.mobs.state[0] = .guard;
    game.mobs.timer[0] = 40;
    game.mobs.face[0] = .{ 0, engine_fixed.one };
    const middle = engine_fixed.to_float(game.mobs.middle(0));
    test_util.feet_at(&game, middle + @Vector(2, f32){ -30, 0 });
    game.sounds = .empty;
    _ = hit.hit_mob(game.make_scene(), 0, .light, 1, 1, game.player.feet_middle(), .clank);
    try t.expect(heard(&game, .wheel_roll));
    test_util.feet_at(&game, middle + @Vector(2, f32){ 60, 0 });
    var hurt_at: ?usize = null;
    for (0..120) |k| {
        game.step(.empty);
        if (game.vitals.health < Skilltree.start_health) {
            hurt_at = k;
            break;
        }
    }
    try t.expect(hurt_at != null);
    try t.expectEqual(@as(u16, Skilltree.start_health - roll.hit_harm), game.vitals.health);
    try t.expectEqual(entity_mob.State.recover, game.mobs.state[0]);
    var roll_game = Game.init_plain();
    test_util.arena(&roll_game, &.{home}, &.{.crab});
    roll_game.mobs.state[0] = .roll;
    roll_game.mobs.timer[0] = roll.ticks;
    roll_game.mobs.aim[0] = engine_fixed.from_px(.{ roll.speed, 0 });
    const rolling_at = engine_fixed.to_float(roll_game.mobs.middle(0));
    test_util.feet_at(&roll_game, rolling_at + @Vector(2, f32){ 40, 0 });
    roll_game.player.mode = .roll;
    for (0..4) |_| roll_game.step(.empty);
    try t.expectEqual(@as(u16, Skilltree.start_health), roll_game.vitals.health);
}

test "a bowled crab into a grazer: sparks and the slam sound" {
    var game = Game.init_plain();
    const home = overworld.baked.mob_homes[0];
    test_util.arena(&game, &.{ home, .{ home[0] + 40, home[1] } }, &.{ .crab, .grazer });
    const roll = entity_mob_kind.table.get(.crab).freewheel.?;
    game.mobs.state[0] = .roll;
    game.mobs.timer[0] = roll.ticks;
    game.mobs.aim[0] = engine_fixed.from_px(.{ roll.speed, 0 });
    test_util.still(&game, 1);
    const far = engine_fixed.to_float(game.mobs.middle(0)) + @Vector(2, f32){ 0, -200 };
    test_util.feet_at(&game, far);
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
    const lawn = entity_mob_kind.table.get(.grazer).lawn.?;
    const shed = entity_mob_kind.table.get(.collie).shed.?;
    game.mobs.state[1] = .blind;
    game.mobs.timer[1] = 600;
    game.mobs.pos[1][0] = engine_fixed.sub(home[0] + 24) + lawn.herd;
    game.mobs.herd.set_stray(1, true);
    const below = engine_fixed.to_float(game.mobs.middle(0)) + @Vector(2, f32){ 0, 100 };
    test_util.feet_at(&game, below);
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
            engine_fixed.to_float(game.player.feet_middle()),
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
    const middle = engine_fixed.to_float(game.mobs.middle(0));
    test_util.feet_at(&game, middle + @Vector(2, f32){ 30, 0 });
    game.sounds = .empty;
    _ = hit.hit_mob(game.make_scene(), 0, .light, 1, 1, game.player.feet_middle(), .clank);
    try t.expect(heard(&game, .banger_turn));
    const turn = entity_mob_kind.table.get(.banger).blast.?.turn;
    var waited: u32 = 0;
    while (game.mobs.state[0] == .turn and waited < 4 * turn) : (waited += 1) game.step(.empty);
    try t.expectEqual(entity_mob.State.brace, game.mobs.state[0]);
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
    const middle = engine_fixed.to_float(game.mobs.middle(0));
    test_util.feet_at(&game, middle + @Vector(2, f32){ 30, 0 });
    const from = game.player.feet_middle();
    game.mobs.walked[0] = true;
    game.sounds = .empty;
    _ = hit.hit_mob(game.make_scene(), 0, .light, 1, 1, from, .clank);
    try t.expect(heard(&game, .tripod_slip));
    game.mobs.walked[0] = true;
    game.sounds = .empty;
    _ = hit.hit_mob(game.make_scene(), 0, .light, 1, 1, from, .clank);
    try t.expect(heard(&game, .tripod_slip));
}
