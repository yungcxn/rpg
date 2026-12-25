//! tests: the menus over the world: the bag, the controls menu, the skill tree

const std = @import("std");
const hp = @import("../fight/hp.zig");
const SkilltreeMenu = @import("../ui/SkilltreeMenu.zig");
const Player = @import("../Player.zig");
const input_control = @import("../input/control.zig");
const controls_menu = @import("../ui/controls_menu.zig");
const Game = @import("../Game.zig");
const test_util = @import("test_util.zig");
const game_item = @import("../item.zig");
const Bag = @import("../ui/Bag.zig");

test "the bag opens and closes with I, the world waits meanwhile" {
    const t = std.testing;
    var game = Game.init_plain();
    game.step(test_util.press(.bag));
    try t.expect(game.windows.open(.bag));
    const before = game.player.pos;
    var walk = test_util.press(.right);
    walk.insert(.bag);
    for (0..5) |_| game.step(walk);
    try t.expectEqual(before, game.player.pos);
    game.step(.empty);
    game.step(test_util.press(.bag));
    try t.expect(!game.windows.open(.bag));
}

test "the bag: opens on the first grid thing, E lifts it onto a slot, food is eaten, Esc closes" {
    const t = std.testing;
    var game = Game.init_plain();
    game.inventory.owned = .initMany(&.{ .hedgecutter, .moon });
    _ = game.inventory.add(.lantern, 1);
    _ = game.inventory.add(.apple, 2);
    game.inventory.left = @splat(null);
    game.vitals.health = 1;
    game.step(test_util.press(.bag));
    try t.expectEqual(@as(u8, Bag.first_grid), game.windows.bag.at);
    try t.expectEqual(@as(u8, 2), game.ui.hud.toast_n);
    game.step(.empty);
    game.step(test_util.press(.interact));
    try t.expectEqual(@as(?u8, Bag.first_grid), game.windows.bag.lift);
    game.step(.empty);
    game.step(test_util.press(.up));
    try t.expect(game.ui.cursor.dy != 0);
    game.step(.empty);
    game.step(test_util.press(.interact));
    try t.expectEqual([3]?game_item.Id{ .lantern, null, null }, game.inventory.left);
    game.step(.empty);
    game.step(test_util.press(.down));
    try t.expectEqual(@as(u8, Bag.first_grid), game.windows.bag.at);
    game.step(.empty);
    game.step(test_util.press(.interact));
    try t.expect(game.sounds.contains(.eat) and game.ui.cursor.used == 1);
    try t.expectEqual(1 + hp.heart, game.vitals.health);
    try t.expectEqual(@as(u8, 1), game.inventory.counts().get(.apple));
    game.step(test_util.press(.right));
    game.step(.empty);
    game.step(test_util.press(.interact));
    try t.expect(!game.sounds.contains(.eat) and game.inventory.counts().get(.apple) == 1);
    game.step(.empty);
    game.step(test_util.press(.menu));
    try t.expect(!game.windows.open(.bag));
    try t.expect(!game.windows.open(.menu));
    try t.expect(game.sounds.contains(.bag_close));
}

test "the controls menu lists a Tree row bound to the skilltree action" {
    var found = false;
    for (controls_menu.menu_groups) |group| for (group.entries) |entry| {
        found = found or entry.act == .skilltree;
    };
    try std.testing.expect(found);
}

test "the skill tree opens from the world and the controls menu, walks, refuses, buys and closes" {
    const t = std.testing;
    var game = Game.init();
    game.skilltree.sell_out();
    test_util.tap(&game, .skilltree);
    try t.expect(game.windows.open(.skilltree) and !game.windows.open(.menu));
    try t.expectEqual(Player.Mode.idle, game.player.mode);
    test_util.tap(&game, .skilltree);
    try t.expect(!game.windows.open(.skilltree) and !game.windows.open(.menu));
    test_util.tap(&game, .menu);
    try t.expect(game.windows.open(.menu) and !game.windows.open(.skilltree));
    const tick = game.tick;
    game.step(.initOne(.skilltree));
    try t.expect(game.windows.open(.skilltree));
    try t.expect(game.windows.open(.menu));
    try t.expect(game.windows.skilltree.rising());
    try t.expect(game.sounds.contains(.skilltree_rise) and game.sounds.contains(.skilltree_breath));
    game.step(.empty);
    test_util.tap(&game, .right);
    try t.expect(!game.windows.skilltree.rising());
    try t.expect(game.windows.skilltree.selected != .blade_root);
    game.windows.skilltree.selected = .hedgecutter_rule;
    game.step(.initOne(.interact));
    try t.expect(game.sounds.contains(.skilltree_knock));
    try t.expectEqual(@as(?SkilltreeMenu.Status, .locked), game.windows.skilltree.note);
    game.step(.empty);
    game.windows.skilltree.selected = .blade_root;
    const before = game.skilltree.enhancers;
    for (0..SkilltreeMenu.hold_ticks - 1) |_| game.step(.initOne(.interact));
    try t.expectEqual(before, game.skilltree.enhancers);
    game.step(.initOne(.interact));
    try t.expect(game.sounds.contains(.level_up));
    try t.expectEqual(before - 1, game.skilltree.enhancers);
    try t.expect(game.skilltree.owned.contains(.blade_root));
    game.step(.empty);
    test_util.tap(&game, .menu);
    try t.expect(!game.windows.open(.skilltree) and game.windows.open(.menu));
    test_util.tap(&game, .menu);
    try t.expect(!game.windows.open(.menu));
    try t.expectEqual(tick + 1, game.tick);
}

test "the map opens from the world and the controls menu, holds the world, closes on M or Esc" {
    const t = std.testing;
    var game = Game.init_plain();
    const map = input_control.Actions.initOne(.map);
    game.step(map);
    try t.expect(game.windows.open(.map) and game.sounds.contains(.page));
    const tick = game.tick;
    const at = game.player.pos;
    for (0..30) |_| game.step(.initOne(.right));
    try t.expectEqual(tick, game.tick);
    try t.expectEqual(at, game.player.pos);
    game.step(map);
    try t.expect(game.windows.top == null and game.sounds.contains(.page));
    game.step(.empty);
    test_util.tap(&game, .map);
    test_util.tap(&game, .menu);
    try t.expectEqual(null, game.windows.top);
    test_util.tap(&game, .menu);
    test_util.tap(&game, .map);
    try t.expect(game.windows.open(.map) and game.windows.open(.menu));
    test_util.tap(&game, .menu);
    try t.expect(!game.windows.open(.map) and game.windows.open(.menu));
}

test "the skill tree and the binder opened from the world hold it as the pause menu does" {
    const t = std.testing;
    for ([_]input_control.Action{ .skilltree, .cards }) |opens| {
        var game = Game.init();
        game.step(.initOne(opens));
        try t.expect(game.windows.top != null and !game.windows.menu_under);
        const tick = game.tick;
        const at = game.player.pos;
        for (0..30) |_| game.step(.initOne(.right));
        try t.expectEqual(tick, game.tick);
        try t.expectEqual(at, game.player.pos);
    }
}

test "the controls menu holds the world, closes on its key, quits on the item key" {
    const t = std.testing;
    var game = Game.init_plain();
    const esc = input_control.Actions.initOne(.menu);
    const right = input_control.Actions.initOne(.right);
    game.step(esc);
    try t.expect(game.windows.open(.menu) and game.sounds.contains(.bag_open));
    const tick = game.tick;
    const at = game.player.pos;
    for (0..30) |_| game.step(right);
    try t.expectEqual(tick, game.tick);
    try t.expectEqual(at, game.player.pos);
    game.step(.empty);
    game.step(esc);
    try t.expect(!game.windows.open(.menu));
    for (0..30) |_| game.step(right);
    try t.expect(game.tick > tick and game.player.pos[0] > at[0]);
    try t.expect(!game.windows.quit);
    game.step(esc);
    game.step(.empty);
    game.step(input_control.Actions.initOne(.quit));
    try t.expect(game.windows.quit);
    var other = Game.init_plain();
    other.step(input_control.Actions.initOne(.quit));
    try t.expect(!other.windows.quit);
}

test "the controls menu lists a Cards row bound to the cards action" {
    var found = false;
    for (controls_menu.menu_groups) |group| for (group.entries) |entry| {
        found = found or entry.act == .cards;
    };
    try std.testing.expect(found);
}
