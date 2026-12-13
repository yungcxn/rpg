//! tests: the player's moves: swings, chains, stamina, mana, blade levels, presses in hit stop

const std = @import("std");
const player_health = @import("../../player/health.zig");
const Player = @import("../../Player.zig");
const combat = @import("../../fight/combat.zig");
const Game = @import("../../Game.zig");
const Skilltree = @import("../../Skilltree.zig");
const max_stamina: f32 = Skilltree.start_stamina;
const test_util = @import("../test_util.zig");
const art_player = @import("../../art/player.zig");
const engine = @import("engine");
const Form = @import("../../player/Form.zig");
const controls = @import("../../input/controls.zig");

test "a sword swing: wind up, the blade out for its middle ticks, then back to idle" {
    const t = std.testing;
    var g = Game.init_plain();
    g.step(test_util.press(.attack));
    try t.expectEqual(Player.Mode.attack, g.player.mode);
    try t.expect(g.sounds.contains(.swing));
    var out: u32 = 0;
    for (0..test_util.light1.total()) |_| {
        if (g.player.sword_box() != null) out += 1;
        g.step(.empty);
    }
    try t.expectEqual(@as(u32, test_util.light1.active), out);
    try t.expectEqual(Player.Mode.idle, g.player.mode);
    g.player.dir = .right;
    g.step(.empty);
    g.step(test_util.press(.attack));
    for (0..test_util.light1.windup) |_| g.step(.empty);
    const box = g.player.sword_box().?;
    const f = g.player.feet();
    try t.expect(box[0] >= f[0] + f[2] - 0.01);
}

test "stamina: swings and rolls spend it, an empty bar starts nothing, rest refills it" {
    const t = std.testing;
    var g = Game.init_plain();
    g.step(test_util.press(.attack));
    try t.expectEqual(@as(f32, max_stamina - test_util.light1.stamina), g.vitals.stamina);
    for (0..test_util.light1.total()) |_| g.step(.empty);
    g.vitals.stamina = 10;
    g.step(test_util.press(.attack));
    try t.expectEqual(@as(f32, 0), g.vitals.stamina);
    for (0..test_util.light1.total()) |_| g.step(.empty);
    g.step(test_util.press(.attack));
    try t.expect(g.player.mode != .attack);
    try t.expect(g.sounds.contains(.tired));
    g.step(.empty);
    g.step(test_util.press(.roll));
    try t.expect(g.player.mode != .roll);
    for (0..Game.stamina_rest_ticks + 100) |_| g.step(.empty);
    try t.expectEqual(@as(f32, max_stamina), g.vitals.stamina);
    g.step(test_util.press(.roll));
    try t.expectEqual(@as(f32, max_stamina - Form.forms.get(.human).dash_cost), g.vitals.stamina);

    for (0..Game.stamina_rest_ticks + 100) |_| g.step(.empty);
    g.player.weapon = .boulderhead;
    g.step(test_util.press(.roll));
    try t.expectEqual(@as(f32, max_stamina - combat.heavy_roll.stamina), g.vitals.stamina);
}

test "the light chain spends stamina per hit; the heavy key swings heavy" {
    const t = std.testing;
    var g = Game.init_plain();
    g.step(test_util.press(.attack));
    for (0..test_util.light1.chain_from - 1) |_| g.step(.empty);
    g.step(test_util.press(.attack));
    g.step(.empty);
    try t.expectEqual(combat.Move.light2, g.player.move);
    try t.expect(g.sounds.contains(.swing));
    const l2 = combat.spec(.hedgecutter, .light2).stamina;
    try t.expectEqual(@as(f32, max_stamina - test_util.light1.stamina - l2), g.vitals.stamina);
    var h = Game.init_plain();
    h.step(test_util.press(.heavy));
    try t.expectEqual(combat.Move.heavy, h.player.move);
    const heavy = combat.spec(.hedgecutter, .heavy).stamina;
    try t.expectEqual(@as(f32, max_stamina - heavy), h.vitals.stamina);
}

test "a cast pays its mana as it goes off, not at the press" {
    const t = std.testing;
    var g = Game.init_plain();
    g.player.weapon = .thunder;
    g.vitals.mana = 50;
    g.step(test_util.press(.attack));
    try t.expectEqual(combat.Cast.fork, g.player.spec().cast);
    while (g.player.cast_now() == .none) {
        try t.expect(g.vitals.mana >= 50);
        g.step(.empty);
    }
    try t.expect(g.vitals.mana < 50 - combat.spec(.thunder, .light1).mana + 1);
}

test "a refused cast flashes the mana bar, never the stamina bar or the tired sound" {
    const t = std.testing;
    var g = Game.init_plain();
    g.player.weapon = .fire;
    g.vitals.mana = 2;
    g.step(test_util.press(.attack));
    try t.expect(g.ui.hud.mana_red > 0 and g.ui.hud.red == 0 and !g.sounds.contains(.tired));
}

test "the lit fire circle goes out for free, even with an empty bar" {
    const t = std.testing;
    var g = Game.init_plain();
    g.player.weapon = .fire;
    g.step(test_util.press(.heavy));
    for (0..30) |_| g.step(.empty);
    try t.expect(g.fire_circle.on);
    g.vitals.mana = 0;
    g.step(test_util.press(.heavy));
    for (0..30) |_| g.step(.empty);
    try t.expect(!g.fire_circle.on);
}

test "a blade hit gives no mana, hit stop holds the refill; Wren takes more from mobs" {
    const t = std.testing;
    var g = Game.init_plain();
    var idle = Game.init_plain();
    _ = test_util.mob_target(&g, 26);
    g.vitals.mana = 0;
    idle.vitals.mana = 0;
    g.player.weapon = .wren;
    g.step(test_util.press(.attack));
    idle.step(.empty);
    for (0..30) |_| {
        g.step(.empty);
        idle.step(.empty);
    }
    const dealt = combat.spec(.wren, .light1).damage + combat.classes.get(.wren).mob_bonus;
    try t.expectEqual(test_util.grazer.hp - dealt, g.mobs.hp[0]);
    try t.expect(g.vitals.mana > 0 and g.vitals.mana < idle.vitals.mana);
}

test "mana refills by itself, empty to full in mana_refill_s seconds" {
    const t = std.testing;
    var g = Game.init_plain();
    g.vitals.mana = 0;
    const ticks = combat.mana_refill_s * engine.layout.ticks_per_second;
    for (0..ticks - 1) |_| g.step(.empty);
    try t.expect(g.vitals.mana < combat.max_mana);
    g.step(.empty);
    g.step(.empty);
    try t.expectEqual(combat.max_mana, g.vitals.mana);
}

test "a blade level deals a tenth more and shows its next look, on its own class only" {
    const t = std.testing;
    var g = Game.init_plain();
    _ = test_util.mob_target(&g, 26);
    g.skilltree.owned.insert(.blade_root);
    g.skilltree.owned.insert(.wren_rule);
    g.skilltree.owned.insert(.wren_art);
    g.player.weapon = .wren;
    try t.expectEqual(@as(art_player.sword.BladeLook, 2), g.blade_look());
    g.player.weapon = .hedgecutter;
    try t.expectEqual(@as(art_player.sword.BladeLook, 0), g.blade_look());
    g.player.weapon = .wren;
    g.step(test_util.press(.attack));
    for (0..30) |_| g.step(.empty);
    const leveled = combat.leveled(combat.spec(.wren, .light1).damage, 2);
    const dealt = leveled + combat.classes.get(.wren).mob_bonus;
    try t.expectEqual(test_util.grazer.hp - dealt, g.mobs.hp[0]);
}

test "hit during a Bridgebreaker swing: hearts lost, the swing goes on; swaps keep on respawn" {
    const t = std.testing;
    var g = Game.init_plain();
    g.inventory.put_right_at(.bridgebreaker, 1);
    g.step(test_util.press(.swap));
    try t.expect(g.sounds.contains(.switch_item) and g.player.weapon == .bridgebreaker);
    g.step(.empty);
    g.step(test_util.press(.attack));
    g.hurt(player_health.half_heart, .{ g.player.pos[0] + 8, g.player.pos[1] + 40 });
    try t.expectEqual(@as(u16, Skilltree.start_health - player_health.half_heart), g.vitals.health);
    try t.expect(g.player.mode == .attack and !g.player.flinching());
    g.hurt(Skilltree.start_health, .{ 0, 0 });
    try t.expectEqual(combat.Weapon.bridgebreaker, g.player.weapon);
}

test "a tap's roll lands when its release falls in the longest hit stop" {
    const pad = @import("../../input/pad.zig");
    var g = Game.init();
    var r = pad.plugged(.world);
    const c = engine.input.Pad.of(&.{.circle});
    for (0..3) |_| g.step(r.sample(c, .world, .empty));
    g.hit_stop = 14;
    for (0..pad.roll_ticks) |_| g.step(r.sample(.{}, .world, .empty));
    try std.testing.expectEqual(Player.Mode.roll, g.player.mode);
}

test "a press tapped in the hit stop starts its move as the stop ends" {
    const t = std.testing;
    var g = Game.init_plain();
    g.hit_stop = 4;
    g.step(test_util.press(.attack));
    g.step(.empty);
    try t.expect(g.player.mode != .attack);
    for (0..4) |_| g.step(.empty);
    try t.expectEqual(Player.Mode.attack, g.player.mode);
    try t.expectEqual(combat.Move.light1, g.player.move);
}

test "roll needs a fresh press" {
    const t = std.testing;
    var g = Game.init_plain();
    var roll: controls.Actions = .empty;
    roll.insert(.roll);
    g.step(roll);
    try t.expectEqual(Player.Mode.roll, g.player.mode);
    for (0..Player.roll_ticks + 5) |_| g.step(roll);
    try t.expectEqual(Player.Mode.idle, g.player.mode);
}
