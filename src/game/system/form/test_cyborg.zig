//! tests: the cyborg's dash on the world (landing ring, its sounds) and its morph key

const std = @import("std");
const health = @import("../../player/health.zig");
const system_form_cyborg = @import("cyborg.zig");
const Game = @import("../../Game.zig");
const hint = @import("../../ui/hint.zig");
const test_util = @import("../test_util.zig");
const game_item = @import("../../item.zig");
const fight_form = @import("../../fight/form.zig");
const load = @import("../../fight/form/cyborg/load.zig");
const Held = @import("engine:audio/Held.zig");
const fight_hit = @import("../fight/hit.zig");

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
    try t.expect(game.parts.count(.trail) >= system_form_cyborg.ring_count);
}

test "the cyborg dash: the jet and its servo at the start, the small landing once at the end" {
    const t = std.testing;
    var game = Game.init_plain();
    game.player.form = .cyborg;
    game.step(test_util.press(.roll));
    try t.expect(game.sounds.contains(.cyborg_dash) and game.sounds.contains(.cyborg_body_dash_1));
    try t.expect(!game.sounds.contains(.roll) and !game.sounds.contains(.cyborg_body_land_1));
    var lands: usize = 0;
    while (game.player.mode == .roll) {
        game.step(.empty);
        lands += @intFromBool(game.sounds.contains(.cyborg_body_land_1));
    }
    for (0..10) |_| {
        game.step(.empty);
        lands += @intFromBool(game.sounds.contains(.cyborg_body_land_1));
    }
    try t.expectEqual(@as(usize, 1), lands);
    var human_game = Game.init_plain();
    human_game.step(test_util.press(.roll));
    while (human_game.player.mode == .roll) human_game.step(.empty);
    try t.expect(!human_game.sounds.contains(.cyborg_body_land_1));
}

test "the human roll and the wolf dash leave no line and no ring" {
    const t = std.testing;
    for ([_]fight_form.Id{ .human, .wolf }) |form| {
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
    try t.expectEqual(@as(?game_item.Id, .plated_ring), game.inventory.held());
    try t.expectEqual(hint.Id.cycle, game.hint_id);
    game.step(.empty);
    game.step(test_util.press(.morph));
    try t.expectEqual(fight_form.Id.cyborg, game.player.morph_to);
    while (game.player.mode == .morph) game.step(.empty);
    try t.expect(game.player.form == .cyborg and game.vitals.form_time < health.form_max);
    game.step(test_util.press(.morph));
    try t.expectEqual(fight_form.Id.human, game.player.morph_to);
}

test "the skill tree's arm levels reach the cyborg only for arms already drawn" {
    const t = std.testing;
    const arm_band = @import("../../art/form/cyborg/arm_band.zig");
    var game = Game.init();
    game.player.form = .cyborg;
    game.step(.empty);
    for (std.enums.values(arm_band.Arm)) |arm| {
        const level = game.player.arms.levels.get(arm);
        try t.expect(system_form_cyborg.drawn.contains(arm) == (level > 0));
    }
    try t.expectEqual(system_form_cyborg.drawn.count() > 0, game.player.armed());
    if (!game.player.armed()) {
        game.step(test_util.press(.attack));
        try t.expect(game.player.mode != .attack and game.player.arms.charge == 0);
    }
}

test "his load sounds while it is held, a stage at a time, and the shot or a menu cuts it" {
    const t = std.testing;
    var game = Game.init();
    game.player.form = .cyborg;
    game.step(.empty);
    while (game.player.fighter() != .punch) {
        game.step(test_util.press(.swap));
        game.step(.empty);
    }
    const cap = game.player.arms.levels.get(.punch);
    var takes: usize = 0;
    var last: u8 = 0;
    for (0..load.top(cap) + 2) |_| {
        game.step(test_util.press(.attack));
        const take = game.sounds.held[0].take;
        if (take == last) continue;
        try t.expectEqual(last + 1, take);
        last = take;
        takes += 1;
    }
    try t.expectEqual(@as(usize, load.cap(cap)), takes);
    game.step(.empty);
    try t.expectEqual(Held.silent, game.sounds.held);

    while (game.player.charge_stage() == 0) game.step(test_util.press(.attack));
    try t.expect(game.sounds.held[0].take == 1);
    game.step(test_util.press(.menu));
    try t.expectEqual(Held.silent, game.sounds.held);
}

test "every arm: a light held on goes where its keys say, never into the sword's charge" {
    const t = std.testing;
    const arm_band = @import("../../art/form/cyborg/arm_band.zig");
    for (std.enums.values(arm_band.Arm)) |arm| {
        var game = Game.init();
        game.mobs.n = 0;
        game.player.form = .cyborg;
        game.skilltree.arms_undrawn = true;
        game.skilltree.put_arm_level(arm, 1);
        game.player.arms.held = arm;
        errdefer std.debug.print("{t}\n", .{arm});
        for (0..80) |_| {
            game.step(test_util.press(.attack));
            try t.expect(game.player.move != .charge and game.player.move != .charged);
        }
    }
}

test "a blow of the cyborg turns the foe and the dummy white, a man's blow does not" {
    const t = std.testing;
    for ([_]fight_form.Id{ .cyborg, .human }) |form| {
        var game = Game.init_plain();
        const from = test_util.mob_target(&game, 20);
        game.player.form = form;
        game.tick = 100;
        const scene = game.make_scene();
        const his = form == .cyborg;
        try t.expect(fight_hit.hit_mob(scene, 0, .light, 1, 0, from, null));
        try t.expectEqual(his, game.mobs.whitened[0].shows(game.tick));
        fight_hit.hit_dummy(scene, 1, 1, .light);
        try t.expectEqual(his, game.dummy.whitened.shows(game.tick));
        game.tick += 10;
        try t.expect(!game.mobs.whitened[0].shows(game.tick));
    }
}
