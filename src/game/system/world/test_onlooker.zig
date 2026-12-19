//! tests: the princess takes the player by form: the table's line, the leopard's apple, her stance

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../overworld.zig");
const reaction = @import("../../ui/dialogue/reaction.zig");
const Game = @import("../../Game.zig");
const interact = @import("interact.zig");
const system_world_onlooker = @import("onlooker.zig");
const test_util = @import("../test_util.zig");
const fight_form = @import("../../fight/form.zig");

fn beside_princess(game: *Game) void {
    const princess = game_overworld.built.princess;
    game.player.place(fixed.from_floats(.{ princess[0] - 13, princess[1] }));
    game.player.dir = .right;
}

test "talk: the princess says the table's line for the form, the apple comes once" {
    const t = std.testing;
    var game = Game.init_plain();
    beside_princess(&game);
    const apples = game.inventory.counts().get(.apple);
    for (std.enums.values(fight_form.Id)) |form| {
        game.player.form = form;
        try t.expect(interact.can_talk(&game.player));
        game.step(test_util.press(.interact));
        try t.expectEqual(
            &reaction.reaction(.princess, form).says,
            game.talk.?.speech(),
        );
        game.talk = null;
        game.step(.empty);
    }
    try t.expectEqual(apples + 1, game.inventory.counts().get(.apple));
    game.player.form = .leopard;
    game.step(test_util.press(.interact));
    try t.expectEqual(apples + 1, game.inventory.counts().get(.apple));
}

test "stance: near in the form she steps back, startles and turns as the table says" {
    const t = std.testing;
    var game = Game.init_plain();
    for ([_]fight_form.Id{ .human, .wolf, .vampire, .leopard }) |form| {
        game.player.form = form;
        const princess = game_overworld.built.princess;
        game.player.place(fixed.from_floats(.{ princess[0] + 6 * 16, princess[1] }));
        for (0..30) |_| game.step(.empty);
        try t.expect(!system_world_onlooker.near(&game.player));
        try t.expectEqual(@as(u8, 0), game.princess.back);
        beside_princess(&game);
        game.step(.empty);
        const stance = reaction.stance(.princess, form);
        try t.expectEqual(stance.flinch, game.princess.flinch > 0);
        for (0..20) |_| game.step(.empty);
        try t.expectEqual(stance.back_px, game.princess.back);
        try t.expectEqual(stance.turns, game.princess.turned(stance));
        try t.expectEqual(@as(u8, 0), game.princess.flinch);
    }
}

test "sounds: a gasp on her startle, the swish and a foot on her step back, a foot once home" {
    const t = std.testing;
    var game = Game.init_plain();
    const princess = game_overworld.built.princess;
    const feet_tile = game_overworld.tile_index(.{ princess[0] + 8, princess[1] + 24 });
    // her step is a grass step (recipe/world/people.zig): other ground needs its own
    try t.expectEqual(.grass, game_overworld.built.surface[feet_tile]);
    for (std.enums.values(fight_form.Id)) |form| {
        game.player.form = form;
        const stance = reaction.stance(.princess, form);
        const far = .{
            game_overworld.built.princess[0] + 6 * 16,
            game_overworld.built.princess[1],
        };
        game.player.place(fixed.from_floats(far));
        for (0..30) |_| game.step(.empty);
        var gasps: u8 = 0;
        var swishes: u8 = 0;
        var feet: u8 = 0;
        beside_princess(&game);
        for (0..20) |_| {
            game.step(.empty);
            gasps += @intFromBool(game.sounds.contains(.princess_gasp));
            swishes += @intFromBool(game.sounds.contains(.princess_swish));
            feet += @intFromBool(game.sounds.contains(.princess_step));
        }
        game.player.place(fixed.from_floats(far));
        for (0..20) |_| {
            game.step(.empty);
            feet += @intFromBool(game.sounds.contains(.princess_step));
        }
        const steps: u8 = @intFromBool(stance.back_px > 0);
        try t.expectEqual(@as(u8, @intFromBool(stance.flinch)), gasps);
        try t.expectEqual(steps, swishes);
        try t.expectEqual(2 * steps, feet);
    }
}
