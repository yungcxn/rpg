//! tests: the menus over the world: the bag, the controls menu, the skill tree

const std = @import("std");
const cards = @import("../cards.zig");
const SkilltreeMenu = @import("../ui/SkilltreeMenu.zig");
const overworld = @import("../world/overworld.zig");
const Player = @import("../Player.zig");
const controls = @import("../input/controls.zig");
const Game = @import("../Game.zig");
const test_util = @import("test_util.zig");
const items = @import("../items.zig");
const Bag = @import("../ui/Bag.zig");

test "the bag opens and closes with I, the world waits meanwhile" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.step(test_util.press(.bag));
    try t.expect(g.open(.bag));
    const before = g.player.pos;
    var walk = test_util.press(.right);
    walk.insert(.bag);
    for (0..5) |_| g.step(walk);
    try t.expectEqual(before, g.player.pos);
    g.step(.empty);
    g.step(test_util.press(.bag));
    try t.expect(!g.open(.bag));
}

test "the bag: opens on the first grid thing, E lifts it onto a slot, food is eaten, Esc closes" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    _ = g.inventory.add(.lantern, 1);
    _ = g.inventory.add(.apple, 2);
    g.inventory.left = @splat(null);
    g.vitals.health = 1;
    g.step(test_util.press(.bag));
    try t.expectEqual(@as(u8, Bag.first_grid), g.windows.bag.at);
    try t.expectEqual(@as(u8, 2), g.ui.hud.toast_n);
    g.step(.empty);
    g.step(test_util.press(.interact));
    try t.expectEqual(@as(?u8, Bag.first_grid), g.windows.bag.lift);
    g.step(.empty);
    g.step(test_util.press(.up));
    try t.expect(g.ui.cursor.dy != 0);
    g.step(.empty);
    g.step(test_util.press(.interact));
    try t.expectEqual([3]?items.Id{ .lantern, null, null }, g.inventory.left);
    g.step(.empty);
    g.step(test_util.press(.down));
    try t.expectEqual(@as(u8, Bag.first_grid), g.windows.bag.at);
    g.step(.empty);
    g.step(test_util.press(.interact));
    try t.expect(g.sounds.contains(.eat) and g.ui.cursor.used == 1);
    try t.expectEqual(@as(u8, 3), g.vitals.health);
    try t.expectEqual(@as(u8, 1), g.inventory.count_of(.apple));
    g.step(test_util.press(.right));
    g.step(.empty);
    g.step(test_util.press(.interact));
    try t.expect(!g.sounds.contains(.eat) and g.inventory.count_of(.apple) == 1);
    g.step(.empty);
    g.step(test_util.press(.menu));
    try t.expect(!g.open(.bag) and !g.open(.menu) and g.sounds.contains(.bag_close));
}

test "the controls menu lists a Tree row bound to the skilltree action" {
    var found = false;
    for (controls.menu_groups) |g| for (g.entries) |e| {
        found = found or e.act == .skilltree;
    };
    try std.testing.expect(found);
}

test "the skill tree opens from the world and the controls menu, walks, refuses, buys and closes" {
    const t = std.testing;
    var g = Game.init(&overworld.baked);
    test_util.tap(&g, .skilltree);
    try t.expect(g.open(.skilltree) and !g.open(.menu));
    try t.expectEqual(Player.Mode.idle, g.player.mode);
    test_util.tap(&g, .skilltree);
    try t.expect(!g.open(.skilltree) and !g.open(.menu));
    test_util.tap(&g, .menu);
    try t.expect(g.open(.menu) and !g.open(.skilltree));
    const tick = g.tick;
    g.step(.initOne(.skilltree));
    try t.expect(g.open(.skilltree) and g.open(.menu) and g.windows.skilltree.rising());
    try t.expect(g.sounds.contains(.skilltree_rise) and g.sounds.contains(.skilltree_breath));
    g.step(.empty);
    test_util.tap(&g, .right);
    try t.expect(!g.windows.skilltree.rising());
    try t.expect(g.windows.skilltree.node != .blade_root);
    g.windows.skilltree.node = .hedgecutter_rule;
    g.step(.initOne(.interact));
    try t.expect(g.sounds.contains(.skilltree_knock));
    try t.expectEqual(@as(?SkilltreeMenu.Status, .locked), g.windows.skilltree.note);
    g.step(.empty);
    g.windows.skilltree.node = .blade_root;
    const before = g.skilltree.enhancers;
    for (0..SkilltreeMenu.hold_ticks - 1) |_| g.step(.initOne(.interact));
    try t.expectEqual(before, g.skilltree.enhancers);
    g.step(.initOne(.interact));
    try t.expect(g.sounds.contains(.level_up));
    try t.expectEqual(before - 1, g.skilltree.enhancers);
    try t.expect(g.skilltree.owned.contains(.blade_root));
    g.step(.empty);
    test_util.tap(&g, .menu);
    try t.expect(!g.open(.skilltree) and g.open(.menu));
    test_util.tap(&g, .menu);
    try t.expect(!g.open(.menu));
    try t.expectEqual(tick + 1, g.tick);
}

test "the controls menu holds the world, closes on its key, quits on the item key" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const esc = controls.Actions.initOne(.menu);
    const right = controls.Actions.initOne(.right);
    g.step(esc);
    try t.expect(g.open(.menu) and g.sounds.contains(.bag_open));
    const tick = g.tick;
    const at = g.player.pos;
    for (0..30) |_| g.step(right);
    try t.expectEqual(tick, g.tick);
    try t.expectEqual(at, g.player.pos);
    g.step(.empty);
    g.step(esc);
    try t.expect(!g.open(.menu));
    for (0..30) |_| g.step(right);
    try t.expect(g.tick > tick and g.player.pos[0] > at[0]);
    try t.expect(!g.windows.quit);
    g.step(esc);
    g.step(.empty);
    g.step(controls.Actions.initOne(.quit));
    try t.expect(g.windows.quit);
    var h = Game.init_plain(&overworld.baked);
    h.step(controls.Actions.initOne(.quit));
    try t.expect(!h.windows.quit);
}

test "the controls menu lists a Cards row bound to the cards action" {
    var found = false;
    for (controls.menu_groups) |g| for (g.entries) |e| {
        found = found or e.act == .cards;
    };
    try std.testing.expect(found);
}
