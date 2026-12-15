//! tests: the cyborg's dash on the world (landing ring, its sounds) and its morph key

const std = @import("std");
const player_health = @import("../../player/health.zig");
const cyborg = @import("cyborg.zig");
const Game = @import("../../Game.zig");
const ui_hint = @import("../../ui/hint.zig");
const test_util = @import("../test_util.zig");
const items = @import("../../items.zig");
const fight_forms = @import("../../fight/forms.zig");

// no line on the ground, the circle only on landing (the user 2026-12-04)
test "the cyborg dash leaves no line while it runs and rings the ground where it lands" {
    const t = std.testing;
    var game = Game.init_plain();
    game.player.form = .cyborg;
    game.step(test_util.press(.roll));
    try t.expect(game.player.mode == .roll);
    while (game.player.mode == .roll) {
        try t.expectEqual(@as(usize, 0), game.parts.count(.trail));
        game.step(.empty);
    }
    try t.expect(game.parts.count(.trail) >= cyborg.ring_count);
}

test "the cyborg dash: the jet and its servo at the start, the small landing once at the end" {
    const t = std.testing;
    var game = Game.init_plain();
    game.player.form = .cyborg;
    game.step(test_util.press(.roll));
    try t.expect(game.sounds.contains(.cyborg_dash) and game.sounds.contains(.cyborg_servo));
    try t.expect(!game.sounds.contains(.roll) and !game.sounds.contains(.cyborg_land));
    var lands: usize = 0;
    while (game.player.mode == .roll) {
        game.step(.empty);
        lands += @intFromBool(game.sounds.contains(.cyborg_land));
    }
    for (0..10) |_| {
        game.step(.empty);
        lands += @intFromBool(game.sounds.contains(.cyborg_land));
    }
    try t.expectEqual(@as(usize, 1), lands);
    var human_game = Game.init_plain();
    human_game.step(test_util.press(.roll));
    while (human_game.player.mode == .roll) human_game.step(.empty);
    try t.expect(!human_game.sounds.contains(.cyborg_land));
}

test "the human roll and the wolf dash leave no line and no ring" {
    const t = std.testing;
    for ([_]fight_forms.Id{ .human, .wolf }) |form| {
        var game = Game.init_plain();
        game.player.form = form;
        game.step(test_util.press(.roll));
        while (game.player.mode == .roll) game.step(.empty);
        try t.expectEqual(@as(usize, 0), game.parts.count(.trail));
    }
}

test "the plated-ring in the active left slot: a tap changes into the cyborg, gauge shared" {
    const t = std.testing;
    var game = Game.init_plain();
    _ = game.inventory.add(.moon_ring, 1);
    _ = game.inventory.add(.plated_ring, 1);
    game.step(test_util.press(.left_hand));
    try t.expectEqual(@as(?items.Id, .plated_ring), game.inventory.held());
    try t.expectEqual(ui_hint.Hint.cycle, game.hint);
    game.step(.empty);
    game.step(test_util.press(.morph));
    try t.expectEqual(fight_forms.Id.cyborg, game.player.morph_to);
    while (game.player.mode == .morph) game.step(.empty);
    try t.expect(game.player.form == .cyborg and game.vitals.form_time < player_health.form_max);
    game.step(test_util.press(.morph));
    try t.expectEqual(fight_forms.Id.human, game.player.morph_to);
}

test "the skill tree's arm levels reach the cyborg only for arms already drawn" {
    const t = std.testing;
    const fight_forms_cyborg = @import("../../fight/forms/cyborg.zig");
    var game = Game.init();
    game.player.form = .cyborg;
    game.step(.empty);
    for (std.enums.values(fight_forms_cyborg.Arm)) |arm| {
        const level = game.player.arms.levels.get(arm);
        try t.expect(cyborg.drawn.contains(arm) == (level > 0));
    }
    try t.expectEqual(cyborg.drawn.count() > 0, game.player.armed());
    if (!game.player.armed()) {
        game.step(test_util.press(.attack));
        try t.expect(game.player.mode != .attack and game.player.arms.charge == 0);
    }
}
