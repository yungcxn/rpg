//! tests: the cyborg's dash on the world (landing ring, its sounds) and its morph key

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const controls = @import("../../input/controls.zig");
const Player = @import("../../player/Player.zig");
const Game = @import("../../Game.zig");
const DashFx = @import("DashFx.zig");
const util = @import("../test_util.zig");

// no line on the ground, the circle only on landing (the user 2026-12-04)
test "the cyborg dash leaves no line while it runs and rings the ground where it lands" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.player.form = .cyborg;
    g.step(util.press(.roll));
    try t.expect(g.player.mode == .roll);
    while (g.player.mode == .roll) {
        try t.expectEqual(@as(usize, 0), g.parts.count(.trail));
        g.step(.empty);
    }
    try t.expect(g.parts.count(.trail) >= DashFx.ring_count);
}

test "the cyborg dash: the jet and its servo at the start, the small landing once at the end" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.player.form = .cyborg;
    g.step(util.press(.roll));
    try t.expect(g.sounds.contains(.cyborg_dash) and g.sounds.contains(.cyborg_servo));
    try t.expect(!g.sounds.contains(.roll) and !g.sounds.contains(.cyborg_land));
    var lands: usize = 0;
    while (g.player.mode == .roll) {
        g.step(.empty);
        lands += @intFromBool(g.sounds.contains(.cyborg_land));
    }
    for (0..10) |_| {
        g.step(.empty);
        lands += @intFromBool(g.sounds.contains(.cyborg_land));
    }
    try t.expectEqual(@as(usize, 1), lands);
    var h = Game.init_plain(&overworld.baked);
    h.step(util.press(.roll));
    while (h.player.mode == .roll) h.step(.empty);
    try t.expect(!h.sounds.contains(.cyborg_land));
}

test "the human roll and the wolf dash leave no line and no ring" {
    const t = std.testing;
    for ([_]Player.FormId{ .human, .wolf }) |form| {
        var g = Game.init_plain(&overworld.baked);
        g.player.form = form;
        g.step(util.press(.roll));
        while (g.player.mode == .roll) g.step(.empty);
        try t.expectEqual(@as(usize, 0), g.parts.count(.trail));
    }
}

test "the plated-ring in the active left slot: a tap changes into the cyborg, gauge shared" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    _ = g.inventory.add(.moon_ring, 1);
    _ = g.inventory.add(.plated_ring, 1);
    g.step(util.press(.left_hand));
    const Item = @import("../../player/items.zig").Item;
    try t.expectEqual(@as(?Item, .plated_ring), g.inventory.held());
    try t.expectEqual(Game.Hint.cycle, g.hint);
    g.step(.empty);
    g.step(util.press(.morph));
    try t.expectEqual(Player.FormId.cyborg, g.player.morph_to);
    while (g.player.mode == .morph) g.step(.empty);
    try t.expect(g.player.form == .cyborg and g.wolf_time < Game.wolf_max);
    g.step(util.press(.morph));
    try t.expectEqual(Player.FormId.human, g.player.morph_to);
}

// FIXME: this file is the cyborg's, but the no ring hint and the dev start tests below are the
// morph key's and the inventory's: they go to the file of their topic; the dev start test
// returns early, testing nothing, whenever dev_start is off
test "no ring in hand: the morph key huffs, the left slot blinks, a hint says why" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    _ = g.inventory.add(.lantern, 1);
    g.step(util.press(.morph));
    try t.expect(g.player.mode != .morph and g.player.form == .human);
    try t.expect(g.sounds.contains(.tired) and g.hint == .no_ring and g.hint_t <= 1);
    _ = g.inventory.add(.animal_ring, 1);
    g.step(util.press(.left_hand));
    g.step(.empty);
    g.step(util.press(.morph));
    try t.expect(g.player.mode == .morph and g.player.morph_to == .leopard);
}

test "dev start: every ring and scroll, the moon-ring active; a fresh start owns none" {
    const t = std.testing;
    const g = Game.init(&overworld.baked);
    if (!@import("../../player/tree.zig").dev_start) return;
    try t.expectEqual(@as(?@import("../../player/items.zig").Item, .moon_ring), g.inventory.held());
    try t.expect(g.inventory.arms().contains(.thunder) and g.inventory.arms().contains(.fire));
    try t.expect(g.tree.branch_open(.vampire));
    var f = Game.init_plain(&overworld.baked);
    f.step(.empty);
    try t.expect(f.inventory.ring() == null and !f.tree.branch_open(.werewolf));
    try t.expect(f.tree.branch_open(.blade));
}

test "the tree's arm levels reach the cyborg only for arms already drawn" {
    const t = std.testing;
    const Cyborg = @import("Cyborg.zig");
    const cyborg = @import("../../fight/combat.zig").cyborg;
    var g = Game.init(&overworld.baked);
    g.player.form = .cyborg;
    g.step(.empty);
    for (std.enums.values(cyborg.Arm)) |a| {
        const level = g.player.arm_levels.get(a);
        try t.expect(Cyborg.drawn.contains(a) == (level > 0));
    }
    try t.expectEqual(Cyborg.drawn.count() > 0, g.player.armed());
    if (!g.player.armed()) {
        g.step(util.press(.attack));
        try t.expect(g.player.mode != .attack and g.player.charge == 0);
    }
}
