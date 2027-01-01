//! tests: the Lure's lamps go through a foe both ways, draw it, the beast takes it, the last one

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const fight_form_alien_lure = @import("../../fight/form/alien/lure.zig");
const input_control = @import("../../input/control.zig");
const Lamps = @import("Lure/Lamps.zig");
const Sun = @import("Lure/Sun.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;

// a foe `px` before him that takes a lot
fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 1000;
    game.player.form = .alien;
    game.skilltree.set_blade_level(.lure, level);
    game.player.alien.held.set = .lure;
    return game;
}

// he takes no blow and is never tired: what is looked at is what his weapon does
fn keeps(game: *Game, key: ?input_control.Action, ticks: usize) void {
    for (0..ticks) |_| {
        game.vitals.health = 100;
        game.vitals.stamina = 7000;
        game.step(if (key) |own| test_util.press(own) else .empty);
    }
}

fn lost(game: *const Game) u16 {
    return 1000 - game.mobs.hp[0];
}

fn out(game: *const Game) u2 {
    return game.runs.lure.lamps.out();
}

test "lure: a lamp strikes on its way out, stays, and with all of them out one comes home" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 40);
        for (0..level) |sent| {
            try t.expectEqual(sent, out(&game));
            keeps(&game, .attack, 1);
            keeps(&game, null, 60);
        }
        try t.expect(lost(&game) >= fight_form_alien_lure.harm.eye[level - 1]);
        try t.expectEqual(level, out(&game));
        keeps(&game, .attack, 1);
        keeps(&game, null, 120);
        try t.expectEqual(level - 1, out(&game));
    }
}

test "lure: a foe that sees a lamp turns from him and goes to it" {
    var game = facing(1, 40);
    game.mobs.state[0] = .chase;
    keeps(&game, .attack, 1);
    keeps(&game, null, 200);
    const lamp = &game.runs.lure.lamps.all[0];
    try t.expect(game.runs.lure.blinds.gropes(0) != null);
    const feet = fixed.to_float(game.mobs.feet(0));
    try t.expect(@abs(feet[0] - lamp.at[0]) < 24 and @abs(feet[1] - lamp.at[1]) < 24);
}

test "lure: what the beast swallows is hidden, struck once and given back alive" {
    for (1..4) |level| {
        var game = facing(@intCast(level), fight_form_alien_lure.sent_px[0]);
        keeps(&game, .attack, 1);
        keeps(&game, null, 150);
        const before = lost(&game);
        keeps(&game, .heavy, 1);
        var hidden = false;
        for (0..200) |_| {
            keeps(&game, null, 1);
            hidden = hidden or game.runs.lure.swallowed(0);
        }
        try t.expect(hidden and !game.runs.lure.swallowed(0));
        try t.expect(lost(&game) >= before + fight_form_alien_lure.harm.bite[level - 1]);
        for (&game.runs.lure.lamps.all) |*lamp| try t.expect(lamp.state != .hid);
    }
}

test "lure: held heavy each lamp is a skin; let go the greatest comes, his lamps are home again" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 66);
        keeps(&game, .heavy, 120);
        try t.expectEqual(level, game.player.alien.lure.skins);
        var came = false;
        for (0..500) |_| {
            keeps(&game, null, 1);
            const beast = &game.runs.lure.beast;
            came = came or (beast.live and beast.kind == .great);
        }
        try t.expect(came);
        try t.expectEqual(0, out(&game));
        try t.expectEqual(.none, game.runs.lure.sun.part);
    }
}

test "lure: struck or gone before the throw nothing is left hanging and no lamp is lost" {
    for ([_]usize{ 46, 60, 80, 100 }) |ticks| {
        var game = facing(3, 200);
        keeps(&game, .heavy, 80);
        keeps(&game, null, ticks - 46);
        game.player.set_mode(.idle);
        keeps(&game, null, 400);
        try t.expectEqual(0, out(&game));
        try t.expectEqual(.none, game.runs.lure.sun.part);
        try t.expectEqual(0, game.player.alien.lure.skins);
    }
}

test "lure: another weapon in his hands puts every lamp out" {
    var game = facing(2, 200);
    keeps(&game, .attack, 1);
    keeps(&game, null, 60);
    try t.expectEqual(1, out(&game));
    keeps(&game, .swap, 1);
    keeps(&game, null, 2);
    try t.expectEqual(0, out(&game));
    for (&game.runs.lure.lamps.all) |*lamp| try t.expectEqual(Lamps.Lamp.State.home, lamp.state);
}

// a crab on its round `px` beyond the great lamp as it lands, by `hour`
fn beyond(level: u2, px: i32, hour: f32) Game {
    var game = facing(level, 66);
    game.counters.set_hour(hour);
    const stood = fixed.px(game.mobs.pos[0]);
    game.mobs.n = 0;
    keeps(&game, .heavy, 120);
    test_util.arena(&game, &.{stood}, &.{.crab});
    const sun = &game.runs.lure.sun;
    while (!sun.lures()) {
        const at = fixed.from_floats(sun.at) + fixed.from_px(.{ px, 0 });
        game.mobs.pos[0] += at - game.mobs.feet(0);
        game.mobs.home[0] = game.mobs.pos[0];
        game.mobs.state[0] = .patrol;
        keeps(&game, null, 1);
    }
    return game;
}

test "lure: the great lamp wakes who is far out in its light, by day and by night" {
    for (1..4) |level| for ([_]f32{ 12, 0 }) |hour| {
        const far: i32 = @intFromFloat(Sun.draws_from[level - 1] - 4);
        var game = beyond(@intCast(level), far, hour);
        const before = game.mobs.feet(0)[0];
        keeps(&game, null, 50);
        try t.expect(game.mobs.state[0] != .patrol);
        try t.expect(before - game.mobs.feet(0)[0] > 4 * fixed.one);
    };
}

test "lure: no foe looks up from the great lamp before the jaws that come for it are shut" {
    for (1..4) |level| {
        var game = beyond(@intCast(level), 60, 0);
        const beast = &game.runs.lure.beast;
        while (!beast.live or beast.part == .rises) {
            try t.expect(game.runs.lure.blinds.gropes(0) != null);
            keeps(&game, null, 1);
        }
        try t.expectEqual(.great, beast.kind);
        keeps(&game, null, 2);
        try t.expectEqual(null, game.runs.lure.blinds.gropes(0));
    }
}
