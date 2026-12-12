//! tests: the player's own sounds in any form: steps, turns, rolls, hits, breath

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const sfx = @import("../../audio/sfx.zig");
const Game = @import("../../Game.zig");
const test_util = @import("../test_util.zig");
const items = @import("../../items.zig");
const controls = @import("../../input/controls.zig");
const player_sounds = @import("player_sounds.zig");
const engine = @import("engine");

test "sounds: steps while walking, roll, pickup, bag, item switch" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    var heard: sfx.Set = .empty;
    for (0..60) |_| {
        g.step(test_util.press(.right));
        heard = heard.unionWith(g.sounds.as_set());
    }
    try t.expect(heard.contains(.step) and heard.contains(.step_b) and !heard.contains(.roll));
    g.step(test_util.press(.roll));
    try t.expect(g.sounds.contains(.roll));
    g.step(.empty);
    g.step(test_util.press(.bag));
    try t.expect(g.sounds.contains(.bag_open));
    g.step(.empty);
    g.step(test_util.press(.bag));
    try t.expect(g.sounds.contains(.bag_close));
    _ = g.inventory.add(.lantern, 1);
    g.step(test_util.press(.left_hand));
    try t.expect(g.sounds.contains(.switch_item));
    const i = std.mem.indexOfScalar(items.Id, g.overworld.pickup_item, .apple).?;
    g.player.place(.{ g.overworld.pickup_pos[i][0] - 2, g.overworld.pickup_pos[i][1] - 16 });
    g.step(test_util.press(.interact));
    try t.expect(g.sounds.contains(.pickup));
}

test "a turn on the move plants a foot (the wolf's claws dig in), a stop the trailing one" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.player.form = .wolf;
    g.mobs.n = 0;
    var right: controls.Actions = .empty;
    right.insert(.right);
    var up: controls.Actions = .empty;
    up.insert(.up);
    for (0..40) |_| g.step(right);
    while (g.tick -% g.stepped_at < player_sounds.step_quiet) g.step(right);
    g.step(up);
    try t.expect(g.sounds.contains(.wolf_scrabble));
    try t.expectEqual(g.tick - 1, g.stepped_at);
    for (0..20) |_| g.step(up);
    while (g.tick -% g.stepped_at < player_sounds.step_quiet) g.step(up);
    const before = g.stepped_at;
    for (0..3) |_| g.step(.empty);
    try t.expect(g.stepped_at != before);
}

test "every hit a little off in pitch: within a semitone, many values" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    var seen: std.StaticBitSet(2 * Game.hit_wander + 1) = .empty;
    for (0..200) |k| {
        g.tick = @intCast(k);
        const w = player_sounds.wander(&g, Game.hit_wander);
        try t.expect(w >= -Game.hit_wander and w <= Game.hit_wander);
        seen.set(@intCast(@as(i16, w) + Game.hit_wander));
    }
    try t.expect(seen.count() > Game.hit_wander);
}

test "the wolf breathes at rest, pants after a long run; the human is silent" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.player.form = .wolf;
    g.mobs.n = 0;
    const still = test_util.heard_over(&g, .empty, 10 * engine.layout.ticks_per_second);
    const breaths = still.get(.wolf_breath_in) + still.get(.wolf_breath_out);
    try t.expect(breaths >= 7 and still.get(.wolf_breath_out) >= 4);
    var run = controls.Actions.empty;
    run.insert(.right);
    run.insert(.run);
    _ = test_util.heard_over(&g, run, player_sounds.winded_after + 10);
    const after = test_util.heard_over(&g, .empty, player_sounds.winded_ticks);
    try t.expect(after.get(.wolf_pant) >= 8 and after.get(.wolf_breath_out) == 0);
    var h = Game.init_plain(&overworld.baked);
    const human = test_util.heard_over(&h, .empty, 10 * engine.layout.ticks_per_second);
    try t.expect(human.get(.wolf_breath_in) + human.get(.tired) == 0);
}
