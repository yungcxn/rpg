//! tests: a form's time over in a hold lets go of it: the blow lands, then he changes back

const std = @import("std");
const combat = @import("../../fight/combat.zig");
const Game = @import("../../Game.zig");
const Player = @import("../../Player.zig");
const arm_band = @import("../../art/form/cyborg/arm_band.zig");
const fight_form_pirate = @import("../../fight/form/pirate.zig");
const pirate_pack = @import("../../art/form/pirate/pack.zig");
const fight_form_wolf = @import("../../fight/form/wolf.zig");
const test_util = @import("../test_util.zig");
const test_wheel = @import("../weapon/test_wheel.zig");

const top = 3;

fn stands(form: @FieldType(Player, "form")) Game {
    var game = Game.init();
    game.mobs.n = 0;
    game.player.form = form;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    return game;
}

const Seen = struct { held: bool = false, let_go: bool = false, over: bool = false };

// the key held on and on, his time over `late` ticks into the hold
fn held_out(game: *Game, press: combat.Press, late: u32) !Seen {
    const pressed = test_util.press(if (press == .light) .attack else .heavy);
    game.step(.empty);
    const keys = game.player.keys() orelse return .{};
    const key = if (press == .light) keys.light else keys.heavy;
    var seen: Seen = .{};
    var in_hold: u32 = 0;
    for (0..900) |_| {
        game.vitals.stamina = (@TypeOf(game.vitals){}).stamina;
        game.step(pressed);
        const player = &game.player;
        if (player.form == .human) {
            seen.over = true;
            return seen;
        }
        const holds = if (key.loads)
            player.charge_stage() > 0
        else
            player.mode == .attack and key.hold == player.move;
        if (holds) in_hold += 1;
        seen.held = seen.held or in_hold > late;
        if (!seen.held) continue;
        game.vitals.form_time = 0;
        if (player.mode == .attack and !holds) seen.let_go = true;
        const waits = key.let_go != null or key.loads;
        if (player.mode == .morph and waits) try std.testing.expect(seen.let_go);
    }
    return seen;
}

test "time over in a hold: every weapon of every form lets go, then he is a man again" {
    const t = std.testing;
    var held: usize = 0;
    for ([_]combat.Press{ .light, .heavy }) |press| for ([_]u32{ 0, 40 }) |late| {
        for (std.enums.values(arm_band.Arm)) |arm| {
            errdefer std.debug.print("{t} {t}\n", .{ arm, press });
            var game = stands(.cyborg);
            game.skilltree.arms_undrawn = true;
            game.skilltree.put_arm_level(arm, top);
            game.player.arms.held = arm;
            const seen = try held_out(&game, press, late);
            try t.expectEqual(seen.held, seen.over);
            held += @intFromBool(seen.held);
        }
        for (std.enums.values(pirate_pack.Hat)) |hat| {
            errdefer std.debug.print("{t} {t}\n", .{ hat, press });
            var game = stands(.pirate);
            game.player.hats.set = hat;
            game.skilltree.set_blade_level(fight_form_pirate.weapon_of(hat), top);
            const seen = try held_out(&game, press, late);
            try t.expectEqual(seen.held, seen.over);
            held += @intFromBool(seen.held);
        }
        for (std.enums.values(fight_form_wolf.Set)) |set| {
            errdefer std.debug.print("{t} {t}\n", .{ set, press });
            var game = stands(.wolf);
            game.player.beast.held.set = set;
            game.player.beast.held.levels.set(set, top);
            const seen = try held_out(&game, press, late);
            try t.expectEqual(seen.held, seen.over);
            held += @intFromBool(seen.held);
        }
    };
    // no hold of today is left out
    try t.expect(held >= 53);
}
