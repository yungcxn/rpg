//! tests: metal fatigue in play: the blade's ways crack a face, a heavy snaps it, rest forgets

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../overworld.zig");
const Fatigue = @import("../../entity/mob/Fatigue.zig");
const Game = @import("../../Game.zig");
const fight_hit = @import("hit.zig");
const test_util = @import("../test_util.zig");
const entity_mob = @import("../../entity/mob.zig");
const t = std.testing;

fn banger_target(game: *Game) void {
    test_util.arena(game, game_overworld.built.mob_homes[0..1], &.{.banger});
    _ = test_util.mob_target(game, 22);
    game.mobs.hp[0] = 1000;
}

fn crack_heard(game: *Game, ticks: usize) bool {
    var heard = false;
    for (0..ticks) |_| {
        game.step(.empty);
        heard = heard or game.sounds.contains(.plate_crack);
    }
    return heard;
}

test "Hedgecutter's swing then its backhand crack the struck face; the crack ticks, pips show it" {
    var game = Game.init_plain();
    banger_target(&game);
    game.step(test_util.press(.attack));
    for (0..test_util.light1.chain_from - 1) |_| game.step(.empty);
    try t.expect(game.mobs.fatigue[0].marked());
    try t.expectEqual(Fatigue.Mark.loaded, game.mobs.fatigue[0].news);
    game.step(test_util.press(.attack));
    try t.expect(crack_heard(&game, 40));
    const fatigue = game.mobs.fatigue[0];
    try t.expectEqual(@as(u2, 1), fatigue.plates.get(fatigue.shown().?).cracks);
    try t.expectEqual(fatigue.last_face, fatigue.shown().?);
}

test "a heavy into a crazed face snaps the plate loud, the bare face takes the snap's hp more" {
    var game = Game.init_plain();
    banger_target(&game);
    game.mobs.fatigue[0].plates = .initFill(.{ .cracks = Fatigue.crazed_at });
    game.step(test_util.press(.heavy));
    var snapped = false;
    for (0..60) |_| {
        game.step(.empty);
        snapped = snapped or game.sounds.contains(.plate_snap);
    }
    try t.expect(snapped);
    const fatigue = game.mobs.fatigue[0];
    try t.expect(fatigue.plates.get(fatigue.last_face).snapped);
    const from = game.player.feet_middle();
    const before = game.mobs.hp[0];
    const taken = fight_hit.hit_mob(game.make_scene(), 0, .light, 10, 0, from, .clank);
    try t.expectEqual(10 + Fatigue.snap_damage, taken);
    try t.expectEqual(before - taken, game.mobs.hp[0]);
}

test "a mob's own slam leaves its plates alone, a clink never reaches them, rest forgets" {
    var game = Game.init_plain();
    banger_target(&game);
    const from = game.player.feet_middle();
    _ = game.mobs.hit(0, from, 10, 0);
    try t.expect(!game.mobs.fatigue[0].marked());
    game.mobs.state[0] = .roll;
    _ = fight_hit.hit_mob(game.make_scene(), 0, .light, 10, 0, from, .clank);
    try t.expect(!game.mobs.fatigue[0].marked());
    game.mobs.state[0] = .recover;
    _ = fight_hit.hit_mob(game.make_scene(), 0, .light, 10, 0, from, .clank);
    try t.expect(game.mobs.fatigue[0].marked());
    game.mobs.rest(0);
    try t.expectEqual(Fatigue{}, game.mobs.fatigue[0]);
}

test "every mob kind keeps fatigue: a crack from a reversal on each" {
    for (std.enums.values(entity_mob.Kind)) |k| {
        var game = Game.init_plain();
        test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{k});
        game.mobs.hp[0] = 1000;
        test_util.still(&game, 0);
        const from = game.mobs.middle(0) + fixed.from_px(.{ 0, 20 });
        game.mobs.face[0] = .{ 0, fixed.one };
        game.sounds = .empty;
        _ = fight_hit.hit_mob_plain(
            game.make_scene(),
            0,
            .{ .way = .left },
            .light,
            1,
            0,
            from,
            .clank,
        );
        _ = fight_hit.hit_mob_plain(
            game.make_scene(),
            0,
            .{ .way = .right },
            .light,
            1,
            0,
            from,
            .clank,
        );
        try t.expectEqual(@as(u2, 1), game.mobs.fatigue[0].plates.get(.front).cracks);
        try t.expect(game.sounds.contains(.plate_crack));
    }
}
