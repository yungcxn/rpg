//! tests: the player's own sounds in any form: steps, turns, rolls, hits, breath

const std = @import("std");
const overworld = @import("../../overworld.zig");
const audio_sfx = @import("../../audio/sfx.zig");
const Game = @import("../../Game.zig");
const test_util = @import("../test_util.zig");
const items = @import("../../items.zig");
const input_controls = @import("../../input/controls.zig");
const player_sounds = @import("player_sounds.zig");
const Scene = @import("../Scene.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");

test "sounds: steps while walking, roll, pickup, bag, item switch" {
    const t = std.testing;
    var game = Game.init_plain();
    var heard: audio_sfx.Set = .empty;
    for (0..60) |_| {
        game.step(test_util.press(.right));
        heard = heard.unionWith(game.sounds.as_set());
    }
    try t.expect(heard.contains(.step));
    try t.expect(heard.contains(.step_b));
    try t.expect(!heard.contains(.roll));
    game.step(test_util.press(.roll));
    try t.expect(game.sounds.contains(.roll));
    game.step(.empty);
    game.step(test_util.press(.bag));
    try t.expect(game.sounds.contains(.bag_open));
    game.step(.empty);
    game.step(test_util.press(.bag));
    try t.expect(game.sounds.contains(.bag_close));
    _ = game.inventory.add(.lantern, 1);
    game.step(test_util.press(.left_hand));
    try t.expect(game.sounds.contains(.switch_item));
    const i = std.mem.indexOfScalar(items.Id, overworld.baked.pickup_item, .apple).?;
    const at = overworld.baked.pickup_pos[i];
    game.player.place(.{ at[0] - 2, at[1] - 16 });
    game.step(test_util.press(.interact));
    try t.expect(game.sounds.contains(.pickup));
}

test "a turn on the move plants a foot (the wolf's claws dig in), a stop the trailing one" {
    const t = std.testing;
    var game = Game.init_plain();
    game.player.form = .wolf;
    game.mobs.n = 0;
    var right: input_controls.Actions = .empty;
    right.insert(.right);
    var up: input_controls.Actions = .empty;
    up.insert(.up);
    for (0..40) |_| game.step(right);
    while (game.tick -% game.steps.at < player_sounds.step_quiet) game.step(right);
    game.step(up);
    try t.expect(game.sounds.contains(.wolf_scrabble));
    try t.expectEqual(game.tick - 1, game.steps.at);
    for (0..20) |_| game.step(up);
    while (game.tick -% game.steps.at < player_sounds.step_quiet) game.step(up);
    const before = game.steps.at;
    for (0..3) |_| game.step(.empty);
    try t.expect(game.steps.at != before);
}

test "every hit a little off in pitch: within a semitone, many values" {
    const t = std.testing;
    var game = Game.init_plain();
    var seen: std.StaticBitSet(2 * Scene.hit_wander + 1) = .empty;
    for (0..200) |k| {
        game.tick = @intCast(k);
        const wander = game.make_scene().wander(Scene.hit_wander);
        try t.expect(wander >= -Scene.hit_wander and wander <= Scene.hit_wander);
        seen.set(@intCast(@as(i16, wander) + Scene.hit_wander));
    }
    try t.expect(seen.count() > Scene.hit_wander);
}

test "the wolf breathes at rest, pants after a long run; the human is silent" {
    const t = std.testing;
    var game = Game.init_plain();
    game.player.form = .wolf;
    game.mobs.n = 0;
    const still = test_util.heard_over(&game, .empty, 10 * engine_shaders_layout.ticks_per_second);
    const breaths = still.get(.wolf_breath_in) + still.get(.wolf_breath_out);
    try t.expect(breaths >= 7 and still.get(.wolf_breath_out) >= 4);
    var run = input_controls.Actions.empty;
    run.insert(.right);
    run.insert(.run);
    _ = test_util.heard_over(&game, run, player_sounds.winded_after + 10);
    const after = test_util.heard_over(&game, .empty, player_sounds.winded_ticks);
    try t.expect(after.get(.wolf_pant) >= 8 and after.get(.wolf_breath_out) == 0);
    var human_game = Game.init_plain();
    const human =
        test_util.heard_over(&human_game, .empty, 10 * engine_shaders_layout.ticks_per_second);
    try t.expect(human.get(.wolf_breath_in) + human.get(.tired) == 0);
}
