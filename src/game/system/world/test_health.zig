//! tests: the player's health: thorns, hits, hearts, the well, caps, falling to 0

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const hp = @import("../../fight/hp.zig");
const game_overworld = @import("../../overworld.zig");
const Game = @import("../../Game.zig");
const health = @import("../../player/health.zig");
const Skilltree = @import("../../Skilltree.zig");
const menus = @import("../menus.zig");
const Player = @import("../../Player.zig");
const interact = @import("interact.zig");
const heart_piece = @import("heart_piece.zig");
const test_util = @import("../test_util.zig");
const layout = @import("engine:shader/layout.zig");
const interactable = @import("../../entity/interactable.zig");

test "rolling through thorns: the middle of the roll takes no harm" {
    const t = std.testing;
    var game = Game.init_plain();
    const hazard = game_overworld.built.hazards[0];
    game.player.place(fixed.from_floats(.{
        hazard[0] + hazard[2] / 2 - 8,
        hazard[1] + hazard[3] - 24 - 3,
    }));
    game.player.mode = .roll;
    game.player.mode_ticks = 5;
    game.player.roll_vel = .{ 0, 0 };
    game.step(.empty);
    try t.expectEqual(@as(u16, Skilltree.start_health), game.vitals.health);
}

test "thorns hurt: half a heart, knockback, blink, then hurt again; apples heal" {
    const t = std.testing;
    var game = Game.init_plain();
    const hazard = game_overworld.built.hazards[0];
    game.player.place(fixed.from_floats(.{
        hazard[0] + hazard[2] / 2 - 8,
        hazard[1] + hazard[3] - 24 - 3,
    }));
    game.step(.empty);
    const left = Skilltree.start_health - hp.half_heart;
    try t.expectEqual(@as(u16, left), game.vitals.health);
    try t.expect(game.sounds.contains(.hurt) and game.vitals.hurt_cool > 0);
    const before = game.player.pos;
    game.step(.empty);
    try t.expect(game.player.pos[1] > before[1]);
    game.inventory.owned = .initMany(&.{ .hedgecutter, .moon });
    _ = game.inventory.add(.apple, 1);
    game.step(test_util.press(.bag));
    game.step(.empty);
    game.step(test_util.press(.interact));
    try t.expectEqual(@as(u16, Skilltree.start_health), game.vitals.health);
    try t.expect(game.sounds.contains(.eat));
}

test "a hit breaks a swing and the player flinches, then stands again" {
    const t = std.testing;
    var game = Game.init_plain();
    game.step(test_util.press(.attack));
    try t.expectEqual(Player.Mode.attack, game.player.mode);
    const below = game.player.pos + fixed.from_px(.{ 8, 40 });
    game.hurt_player(hp.half_heart, below);
    try t.expect(game.player.mode != .attack and game.player.flinching());
    for (0..20) |_| game.step(.empty);
    try t.expect(!game.player.flinching());
}

test "falling to 0 hearts: back at the start, full health, a set down lantern in hand" {
    const t = std.testing;
    var game = Game.init_plain();
    test_util.hold(&game, .lantern);
    game.lamp.spot = .{ 40, 60 };
    const hazard = game_overworld.built.hazards[0];
    game.vitals.health = 1;
    game.player.place(fixed.from_floats(.{
        hazard[0] + hazard[2] / 2 - 8,
        hazard[1] + hazard[3] - 24 - 3,
    }));
    game.step(.empty);
    try t.expectEqual(@as(u16, Skilltree.start_health), game.vitals.health);
    try t.expectEqual(fixed.from_px(game_overworld.built.spawn), game.player.pos);
    try t.expect(game.sounds.contains(.respawn));
    try t.expectEqual(null, game.lamp.spot);
}

test "the well heals fully" {
    const t = std.testing;
    var game = Game.init_plain();
    const i = std.mem.indexOfScalar(
        interactable.Kind,
        game_overworld.built.interactable_kind,
        .well,
    ).?;
    const spot = game_overworld.built.interactable_pos[i];
    game.vitals.health = 1;
    test_util.face_from_below(&game, .{ spot[0], spot[1] + layout.tile_px });
    game.step(test_util.press(.interact));
    try t.expectEqual(@as(u16, Skilltree.start_health), game.vitals.health);
    try t.expect(game.sounds.contains(.bucket));
}

test "a whole new heart or vessel refills to the new max, the vessel both bars; a piece not" {
    const t = std.testing;
    var game = Game.init_plain();
    game.vitals.health = 1;
    game.vitals.stamina = health.in_parts(10);
    game.vitals.mana = health.in_parts(10);
    for (0..Skilltree.pieces_per - 1) |_| {
        heart_piece.add_heart(&game.skilltree, &game.vitals);
        heart_piece.add_vessel(&game.skilltree, &game.vitals);
    }
    try t.expectEqual(@as(u16, 1), game.vitals.health);
    try t.expectEqual(health.in_parts(10), game.vitals.stamina);
    heart_piece.add_heart(&game.skilltree, &game.vitals);
    try t.expectEqual(game.skilltree.max_health, game.vitals.health);
    try t.expectEqual(health.in_parts(10), game.vitals.stamina);
    try t.expectEqual(health.in_parts(10), game.vitals.mana);
    heart_piece.add_vessel(&game.skilltree, &game.vitals);
    try t.expectEqual(health.in_parts(game.skilltree.vessel), game.vitals.stamina);
    try t.expectEqual(health.in_parts(game.skilltree.vessel), game.vitals.mana);
    try t.expect(game.skilltree.max_health > Skilltree.start_health);

    game.skilltree.max_health = Skilltree.heart_cap;
    game.vitals.health = 1;
    for (0..Skilltree.pieces_per) |_| heart_piece.add_heart(&game.skilltree, &game.vitals);
    try t.expectEqual(@as(u16, 1), game.vitals.health);
}

test "health and stamina cap at the skill tree: pieces bought, hurt, heal, well, apple, regen" {
    const t = std.testing;
    const kinds = game_overworld.built.interactable_kind;
    const well = for (kinds, 0..) |kind, i| {
        if (kind == .well) break i;
    } else unreachable;
    for (0..21) |pieces| {
        var game = Game.init_plain();
        for (0..pieces) |_| {
            heart_piece.add_heart(&game.skilltree, &game.vitals);
            heart_piece.add_vessel(&game.skilltree, &game.vitals);
        }
        const full = game.skilltree.max_health;
        const vessel = health.in_parts(game.skilltree.vessel);
        try t.expect(full >= Skilltree.start_health and full <= Skilltree.heart_cap);

        game.vitals.health = 1;
        interact.use_interactable(game.make_scene(), &game.talk, well);
        try t.expectEqual(full, game.vitals.health);

        game.vitals.health = full - 1;
        _ = game.inventory.add(.apple, 2);
        menus.eat(game.menu_context(), 0);
        try t.expectEqual(full, game.vitals.health);
        const left = game.inventory.counts().get(.apple);
        menus.eat(game.menu_context(), 0);
        try t.expectEqual(left, game.inventory.counts().get(.apple));
        try t.expectEqual(full, game.vitals.health);

        game.hurt_player(full, .{ 0, 0 });
        try t.expectEqual(full, game.vitals.health);

        game.vitals.stamina = 0;
        game.vitals.stamina_rest = 0;
        for (0..400) |_| {
            game.step(.empty);
            try t.expect(game.vitals.stamina <= vessel);
        }
        try t.expectEqual(vessel, game.vitals.stamina);
    }
}
