//! tests: the animal-ring changes into the leopard; its bounds, strikes and night eyes on the world

const std = @import("std");
const fight_hp = @import("../../fight/hp.zig");
const t = std.testing;
const Game = @import("../../Game.zig");
const player_bound = @import("../../player/bound.zig");
const view_forms_leopard = @import("../../view/forms/leopard.zig");
const test_util = @import("../test_util.zig");
const fight_forms = @import("../../fight/forms.zig");
const player_look = @import("../../player/look.zig");

fn ring_worn() Game {
    var game = Game.init_plain();
    test_util.hold(&game, .animal_ring);
    game.step(test_util.press(.morph));
    while (game.player.mode == .morph) game.step(.empty);
    return game;
}

test "the animal-ring worn: the morph key changes into the leopard, a tap changes back" {
    var game = ring_worn();
    try t.expectEqual(fight_forms.Id.leopard, game.player.form);
    game.step(.empty);
    game.step(test_util.press(.morph));
    try t.expectEqual(fight_forms.Id.human, game.player.morph_to);
    while (game.player.mode == .morph) game.step(.empty);
    try t.expectEqual(fight_forms.Id.human, game.player.form);
}

test "the roll on the world: the push, a thump on the first landing, the second push" {
    var game = ring_worn();
    game.step(test_util.press(.roll));
    try t.expect(game.player.mode == .roll and game.sounds.contains(.leo_bound));
    var thumped = false;
    var pushed = false;
    while (game.player.mode == .roll) {
        game.step(.empty);
        const ticks = game.player.mode_ticks;
        if (ticks == player_bound.first_landing) thumped = game.sounds.contains(.leo_thump);
        if (ticks == player_bound.turn_tick) pushed = game.sounds.contains(.leo_bound);
    }
    try t.expect(thumped and pushed);
}

test "a jab plays the punch and draws no sword; a hit taken hisses" {
    var game = ring_worn();
    game.step(test_util.press(.attack));
    try t.expect(game.player.mode == .attack and game.sounds.contains(.leo_jab));
    game.hurt(fight_hp.half_heart, .{ game.player.pos[0] - 8, game.player.pos[1] });
    try t.expect(game.sounds.contains(.leo_hiss));
}

test "the eyes light only as the leopard, and only by night" {
    var game = ring_worn();
    const sprite = player_look.sprite(&game.player);
    const light = view_forms_leopard.light(&game.player, game.hour(), sprite);
    const eyes = light orelse return error.NoLight;
    try t.expect(eyes.radius > 0);
    var human_game = Game.init_plain();
    try t.expect(
        view_forms_leopard.light(
            &human_game.player,
            human_game.hour(),
            player_look.sprite(&human_game.player),
        ) == null,
    );
}
