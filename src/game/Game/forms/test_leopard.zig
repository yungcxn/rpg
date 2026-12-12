//! tests: the animal-ring changes into the leopard; its bounds, strikes and night eyes on the world

const std = @import("std");
const t = std.testing;
const overworld = @import("../../world/overworld.zig");
const Player = @import("../../Player.zig");
const Game = @import("../../Game.zig");
const bound = @import("../../player/bound.zig");
const forms_leopard = @import("leopard.zig");
const test_util = @import("../test_util.zig");
const Form = @import("../../player/Form.zig");
const player_look = @import("../../player/look.zig");

fn leopard() Game {
    var g = Game.init_plain(&overworld.baked);
    _ = g.inventory.add(.animal_ring, 1);
    for (0..4) |_| {
        if (g.inventory.held() == .animal_ring) break;
        g.step(test_util.press(.left_hand));
        g.step(.empty);
    }
    g.step(test_util.press(.morph));
    while (g.player.mode == .morph) g.step(.empty);
    return g;
}

test "the animal-ring worn: the morph key changes into the leopard, a tap changes back" {
    var g = leopard();
    try t.expectEqual(Form.FormId.leopard, g.player.form);
    g.step(.empty);
    g.step(test_util.press(.morph));
    try t.expectEqual(Form.FormId.human, g.player.morph_to);
    while (g.player.mode == .morph) g.step(.empty);
    try t.expectEqual(Form.FormId.human, g.player.form);
}

test "the roll on the world: the push, a thump on the first landing, the second push" {
    var g = leopard();
    g.step(test_util.press(.roll));
    try t.expect(g.player.mode == .roll and g.sounds.contains(.leo_bound));
    var thumped = false;
    var pushed = false;
    while (g.player.mode == .roll) {
        g.step(.empty);
        const ticks = g.player.mode_ticks;
        if (ticks == bound.first_landing) thumped = g.sounds.contains(.leo_thump);
        if (ticks == bound.turn_tick) pushed = g.sounds.contains(.leo_bound);
    }
    try t.expect(thumped and pushed);
}

test "a jab plays the punch and draws no sword; a hit taken hisses" {
    var g = leopard();
    g.step(test_util.press(.attack));
    try t.expect(g.player.mode == .attack and g.sounds.contains(.leo_jab));
    g.hurt(1, .{ g.player.pos[0] - 8, g.player.pos[1] });
    try t.expect(g.sounds.contains(.leo_hiss));
}

test "the eyes light only as the leopard, and only by night" {
    var g = leopard();
    const me = player_look.sprite(&g.player);
    const l = forms_leopard.light(&g, me) orelse return error.NoLight;
    try t.expect(l.radius > 0);
    var h = Game.init_plain(&overworld.baked);
    try t.expect(forms_leopard.light(&h, player_look.sprite(&h.player)) == null);
}
