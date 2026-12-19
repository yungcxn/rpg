//! tests: the player's moves: swings, chains, stamina, mana, blade levels, presses in hit stop

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const health = @import("../../player/health.zig");
const hp = @import("../../fight/hp.zig");
const Player = @import("../../Player.zig");
const combat = @import("../../fight/combat.zig");
const class = @import("../../fight/class.zig");
const Game = @import("../../Game.zig");
const start_parts = health.in_parts(Skilltree.start_vessel);
const test_util = @import("../test_util.zig");
const art_player = @import("../../art/player.zig");
const engine_input = @import("engine:input.zig");
const layout = @import("engine:shader/layout.zig");
const Form = @import("../../player/Form.zig");
const input_control = @import("../../input/control.zig");
const Skilltree = @import("../../Skilltree.zig");

test "a sword swing: wind up, the blade out for its middle ticks, then back to idle" {
    const t = std.testing;
    var game = Game.init_plain();
    game.step(test_util.press(.attack));
    try t.expectEqual(Player.Mode.attack, game.player.mode);
    try t.expect(game.sounds.contains(.swing));
    var out: u32 = 0;
    for (0..test_util.light1.total()) |_| {
        if (game.player.sword_box() != null) out += 1;
        game.step(.empty);
    }
    try t.expectEqual(@as(u32, test_util.light1.active), out);
    try t.expectEqual(Player.Mode.idle, game.player.mode);
    game.player.dir = .right;
    game.step(.empty);
    game.step(test_util.press(.attack));
    for (0..test_util.light1.windup) |_| game.step(.empty);
    const box = game.player.sword_box().?;
    const feet = game.player.feet();
    try t.expect(box[0] >= feet[0] + feet[2]);
}

test "stamina: swings and rolls spend it, an empty bar starts nothing, rest refills it" {
    const t = std.testing;
    var game = Game.init_plain();
    game.step(test_util.press(.attack));
    try t.expectEqual(start_parts - health.in_parts(test_util.light1.stamina), game.vitals.stamina);
    for (0..test_util.light1.total()) |_| game.step(.empty);
    game.vitals.stamina = health.in_parts(test_util.light1.stamina) - 1;
    game.step(test_util.press(.attack));
    try t.expectEqual(0, game.vitals.stamina);
    for (0..test_util.light1.total()) |_| game.step(.empty);
    game.step(test_util.press(.attack));
    try t.expect(game.player.mode != .attack);
    try t.expect(game.sounds.contains(.tired));
    game.step(.empty);
    game.step(test_util.press(.roll));
    try t.expect(game.player.mode != .roll);
    for (0..health.stamina_rest_ticks + 100) |_| game.step(.empty);
    try t.expectEqual(start_parts, game.vitals.stamina);
    game.step(test_util.press(.roll));
    const dash_cost = Form.forms.get(.human).dash_cost;
    try t.expectEqual(start_parts - health.in_parts(dash_cost), game.vitals.stamina);

    for (0..health.stamina_rest_ticks + 100) |_| game.step(.empty);
    game.player.weapon = .boulderhead;
    game.step(test_util.press(.roll));
    try t.expectEqual(
        start_parts - health.in_parts(combat.heavy_roll.stamina),
        game.vitals.stamina,
    );
}

test "the light chain spends stamina per hit; the heavy key swings heavy" {
    const t = std.testing;
    var game = Game.init_plain();
    game.step(test_util.press(.attack));
    for (0..test_util.light1.chain_from - 1) |_| game.step(.empty);
    game.step(test_util.press(.attack));
    game.step(.empty);
    try t.expectEqual(combat.Move.light2, game.player.move);
    try t.expect(game.sounds.contains(.swing));
    const light2_cost = class.spec(.hedgecutter, .light2).stamina;
    const spent = health.in_parts(test_util.light1.stamina + light2_cost);
    const left = start_parts - spent;
    try t.expectEqual(left, game.vitals.stamina);
    var heavy_game = Game.init_plain();
    heavy_game.step(test_util.press(.heavy));
    try t.expectEqual(combat.Move.heavy, heavy_game.player.move);
    const heavy = class.spec(.hedgecutter, .heavy).stamina;
    try t.expectEqual(start_parts - health.in_parts(heavy), heavy_game.vitals.stamina);
}

test "a cast pays its mana as it goes off, not at the press" {
    const t = std.testing;
    var game = Game.init_plain();
    game.player.weapon = .thunder;
    game.step(test_util.press(.attack));
    try t.expectEqual(combat.Cast.fork, game.player.spec().cast);
    while (game.player.cast_now() == .none) {
        try t.expectEqual(start_parts, game.vitals.mana);
        game.step(.empty);
    }
    const price = health.in_parts(class.spec(.thunder, .light1).mana);
    try t.expect(game.vitals.mana < start_parts - price + health.part);
}

test "a refused cast flashes the mana bar, never the stamina bar or the tired sound" {
    const t = std.testing;
    var game = Game.init_plain();
    game.player.weapon = .fire;
    game.vitals.mana = health.in_parts(2);
    game.step(test_util.press(.attack));
    try t.expect(game.ui.hud.mana_red > 0);
    try t.expect(game.ui.hud.red == 0);
    try t.expect(!game.sounds.contains(.tired));
}

test "the lit fire circle goes out for free, even with an empty bar" {
    const t = std.testing;
    var game = Game.init_plain();
    game.player.weapon = .fire;
    game.step(test_util.press(.heavy));
    for (0..30) |_| game.step(.empty);
    try t.expect(game.runs.fire.on);
    game.vitals.mana = 0;
    game.step(test_util.press(.heavy));
    for (0..30) |_| game.step(.empty);
    try t.expect(!game.runs.fire.on);
}

test "a blade hit gives no mana, hit stop holds the refill" {
    const t = std.testing;
    var game = Game.init_plain();
    var idle = Game.init_plain();
    _ = test_util.mob_target(&game, 26);
    game.vitals.mana = 0;
    idle.vitals.mana = 0;
    game.player.weapon = .glowy;
    game.step(test_util.press(.attack));
    idle.step(.empty);
    for (0..30) |_| {
        game.step(.empty);
        idle.step(.empty);
    }
    try t.expectEqual(
        test_util.grazer.hp - class.spec(.glowy, .light1).damage,
        game.mobs.hp[0],
    );
    try t.expect(game.vitals.mana > 0 and game.vitals.mana < idle.vitals.mana);
}

test "mana refills by itself, empty to full in mana_refill_s seconds" {
    const t = std.testing;
    var game = Game.init_plain();
    game.vitals.mana = 0;
    const ticks = combat.mana_refill_s * layout.ticks_per_second;
    for (0..ticks - 1) |_| game.step(.empty);
    try t.expect(game.vitals.mana < start_parts);
    game.step(.empty);
    game.step(.empty);
    try t.expectEqual(start_parts, game.vitals.mana);
}

test "a blade level deals a tenth more and shows its next look, on its own class only" {
    const t = std.testing;
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 26);
    game.skilltree.owned.insert(.blade_root);
    game.skilltree.owned.insert(.glowy_rule);
    game.skilltree.owned.insert(.glowy_art);
    game.player.weapon = .glowy;
    try t.expectEqual(@as(art_player.sword.BladeLook, 2), game.blade_look());
    game.player.weapon = .hedgecutter;
    try t.expectEqual(@as(art_player.sword.BladeLook, 0), game.blade_look());
    game.player.weapon = .glowy;
    game.step(test_util.press(.attack));
    for (0..30) |_| game.step(.empty);
    const dealt = combat.leveled(class.spec(.glowy, .light1).damage, 2);
    try t.expectEqual(test_util.grazer.hp - dealt, game.mobs.hp[0]);
}

test "hit during a Bridgebreaker swing: hearts lost, the swing goes on; swaps keep on respawn" {
    const t = std.testing;
    var game = Game.init_plain();
    game.inventory.put_right_at(.bridgebreaker, 1);
    game.step(test_util.press(.swap));
    try t.expect(game.sounds.contains(.switch_item) and game.player.weapon == .bridgebreaker);
    game.step(.empty);
    game.step(test_util.press(.attack));
    const below = fixed.to_float(game.player.pos) + @Vector(2, f32){ 8, 40 };
    game.hurt_player(hp.half_heart, fixed.from_floats(below));
    const left = Skilltree.start_health - hp.half_heart;
    try t.expectEqual(@as(u16, left), game.vitals.health);
    try t.expect(game.player.mode == .attack and !game.player.flinching());
    game.hurt_player(Skilltree.start_health, .{ 0, 0 });
    try t.expectEqual(combat.Weapon.bridgebreaker, game.player.weapon);
}

test "a tap's roll lands when its release falls in the longest hit stop" {
    const pad = @import("../../input/pad.zig");
    var game = Game.init();
    var reader = pad.plugged(.world);
    const circle = engine_input.Pad.of(&.{.circle});
    for (0..3) |_| game.step(reader.sample(circle, .world, .empty));
    game.juice.hit_stop = 14;
    for (0..pad.roll_ticks) |_| game.step(reader.sample(.{}, .world, .empty));
    try std.testing.expectEqual(Player.Mode.roll, game.player.mode);
}

test "a press tapped in the hit stop starts its move as the stop ends" {
    const t = std.testing;
    var game = Game.init_plain();
    game.juice.hit_stop = 4;
    game.step(test_util.press(.attack));
    game.step(.empty);
    try t.expect(game.player.mode != .attack);
    for (0..4) |_| game.step(.empty);
    try t.expectEqual(Player.Mode.attack, game.player.mode);
    try t.expectEqual(combat.Move.light1, game.player.move);
}

test "roll needs a fresh press" {
    const t = std.testing;
    var game = Game.init_plain();
    var roll: input_control.Actions = .empty;
    roll.insert(.roll);
    game.step(roll);
    try t.expectEqual(Player.Mode.roll, game.player.mode);
    for (0..Player.roll_ticks + 5) |_| game.step(roll);
    try t.expectEqual(Player.Mode.idle, game.player.mode);
}
