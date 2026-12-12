//! tests: the cyborg's dash on the world (landing ring, its sounds) and its morph key

const std = @import("std");
const forms_cyborg = @import("cyborg.zig");
const overworld = @import("../../world/overworld.zig");
const Player = @import("../../Player.zig");
const Game = @import("../../Game.zig");
const test_util = @import("../test_util.zig");
const items = @import("../../items.zig");
const Form = @import("../../player/Form.zig");

// no line on the ground, the circle only on landing (the user 2026-12-04)
test "the cyborg dash leaves no line while it runs and rings the ground where it lands" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.player.form = .cyborg;
    g.step(test_util.press(.roll));
    try t.expect(g.player.mode == .roll);
    while (g.player.mode == .roll) {
        try t.expectEqual(@as(usize, 0), g.parts.count(.trail));
        g.step(.empty);
    }
    try t.expect(g.parts.count(.trail) >= forms_cyborg.ring_count);
}

test "the cyborg dash: the jet and its servo at the start, the small landing once at the end" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.player.form = .cyborg;
    g.step(test_util.press(.roll));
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
    h.step(test_util.press(.roll));
    while (h.player.mode == .roll) h.step(.empty);
    try t.expect(!h.sounds.contains(.cyborg_land));
}

test "the human roll and the wolf dash leave no line and no ring" {
    const t = std.testing;
    for ([_]Form.FormId{ .human, .wolf }) |form| {
        var g = Game.init_plain(&overworld.baked);
        g.player.form = form;
        g.step(test_util.press(.roll));
        while (g.player.mode == .roll) g.step(.empty);
        try t.expectEqual(@as(usize, 0), g.parts.count(.trail));
    }
}

test "the plated-ring in the active left slot: a tap changes into the cyborg, gauge shared" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    _ = g.inventory.add(.moon_ring, 1);
    _ = g.inventory.add(.plated_ring, 1);
    g.step(test_util.press(.left_hand));
    try t.expectEqual(@as(?items.Id, .plated_ring), g.inventory.held());
    try t.expectEqual(Game.Hint.cycle, g.hint);
    g.step(.empty);
    g.step(test_util.press(.morph));
    try t.expectEqual(Form.FormId.cyborg, g.player.morph_to);
    while (g.player.mode == .morph) g.step(.empty);
    try t.expect(g.player.form == .cyborg and g.vitals.wolf_time < Game.wolf_max);
    g.step(test_util.press(.morph));
    try t.expectEqual(Form.FormId.human, g.player.morph_to);
}

// FIXME: this file is the cyborg's, but the no ring hint and the dev start tests below are the
// morph key's and the inventory's: they go to the file of their topic; the dev start test
// returns early, testing nothing, whenever dev_start is off
test "no ring in hand: the morph key huffs, the left slot blinks, a hint says why" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    _ = g.inventory.add(.lantern, 1);
    g.step(test_util.press(.morph));
    try t.expect(g.player.mode != .morph and g.player.form == .human);
    try t.expect(g.sounds.contains(.tired) and g.hint == .no_ring and g.hint_t <= 1);
    _ = g.inventory.add(.animal_ring, 1);
    g.step(test_util.press(.left_hand));
    g.step(.empty);
    g.step(test_util.press(.morph));
    try t.expect(g.player.mode == .morph and g.player.morph_to == .leopard);
}

test "dev start: every ring and scroll, the moon-ring active; a fresh start owns none" {
    const t = std.testing;
    const g = Game.init(&overworld.baked);
    if (!@import("build_options").dev_start) return;
    try t.expectEqual(@as(?items.Id, .moon_ring), g.inventory.held());
    try t.expect(g.inventory.arms().contains(.thunder) and g.inventory.arms().contains(.fire));
    try t.expect(g.skilltree.branch_open(.vampire));
    var f = Game.init_plain(&overworld.baked);
    f.step(.empty);
    try t.expect(f.inventory.ring() == null and !f.skilltree.branch_open(.wolf));
    try t.expect(f.skilltree.branch_open(.blade));
}

test "the skill tree's arm levels reach the cyborg only for arms already drawn" {
    const t = std.testing;
    const cyborg = @import("../../fight/forms/cyborg.zig");
    var g = Game.init(&overworld.baked);
    g.player.form = .cyborg;
    g.step(.empty);
    for (std.enums.values(cyborg.Arm)) |a| {
        const level = g.player.arms.levels.get(a);
        try t.expect(forms_cyborg.drawn.contains(a) == (level > 0));
    }
    try t.expectEqual(forms_cyborg.drawn.count() > 0, g.player.armed());
    if (!g.player.armed()) {
        g.step(test_util.press(.attack));
        try t.expect(g.player.mode != .attack and g.player.arms.charge == 0);
    }
}
