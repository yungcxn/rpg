//! tests: the gate that listens opens to the zombie from both sides, and to nobody with a heart

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Form = @import("../../../fight/form.zig").Id;
const shambles = @import("../../../overworld/things/shambles.zig");
const world_grid = @import("../../../world/grid.zig");
const Game = @import("../../../Game.zig");
const test_util = @import("../../test_util.zig");
const PulseGate = @import("PulseGate.zig");

const t = std.testing;
const box = shambles.way.box;
const north = test_util.press(.up);
const south = test_util.press(.down);

// px off its foot that the middle of his feet stands on
fn stands(form: Form, down: i32) Game {
    var game = Game.init();
    game.mobs.n = 0;
    game.step(.empty);
    game.player.form = form;
    moved(&game, down);
    game.player.dir = if (down > 0) .up else .down;
    return game;
}

fn moved(game: *Game, down: i32) void {
    test_util.feet_at(game, fixed.from_px(.{ PulseGate.foot[0], PulseGate.foot[1] + down }));
}

fn off(game: *const Game) i32 {
    return fixed.px(game.player.feet_middle())[1] - PulseGate.foot[1];
}

fn is_shut(game: *const Game) bool {
    return world_grid.Tiles.first_solid_in(&game.solid, box) != null;
}

test "it listens to the zombie, goes up, lets him by either way and falls shut behind him" {
    for ([_]i32{ 60, -50 }) |from| for ([_]bool{ false, true }) |lurches| {
        var game = stands(.zombie, from);
        const side = std.math.sign(from);
        const keys = if (from > 0) north else south;
        var waited: usize = 0;
        for (0..900) |tick| {
            var pressed = keys;
            if (lurches and tick % 90 == 4) pressed.insert(.roll);
            game.vitals.form_time = 60_000;
            game.step(pressed);
            const at = off(&game) * side;
            if (at > 0 and game.pulse_gate.at_it and is_shut(&game)) waited += 1;
            if (at < -40) break;
        } else return error.NeverThrough;
        errdefer std.debug.print("from {d} lurches {}: waited {d}\n", .{ from, lurches, waited });
        try t.expect(waited > 50 and waited < 120);
        for (0..60) |_| game.step(.empty);
        try t.expect(is_shut(&game) and game.pulse_gate.up() == 0);
    };
}

test "no heart gets by from either side, walking, dashing or striking; it beats and turns red" {
    for (std.enums.values(Form)) |form| for ([_]i32{ 24, -24 }) |from| {
        if (form == .zombie) continue;
        var game = stands(form, from);
        const keys = if (from > 0) north else south;
        var beats: usize = 0;
        for (0..300) |tick| {
            var pressed = keys;
            if (tick > 60 and tick % 40 == 0) pressed.insert(.roll);
            if (tick > 60 and tick % 40 == 20) pressed.insert(.attack);
            if (tick > 60 and tick % 70 == 35) pressed.insert(.heavy);
            game.vitals.form_time = 60_000;
            game.vitals.stamina = game.skilltree.max_health;
            game.step(pressed);
            beats += @intFromBool(game.pulse_gate.beats[0] == 0);
            errdefer std.debug.print("{t} got to {d}\n", .{ form, off(&game) });
            try t.expect(off(&game) * std.math.sign(from) > 0);
            try t.expect(is_shut(&game) and game.pulse_gate.up() == 0);
        }
        errdefer std.debug.print("{t} from {d}: {d} beats\n", .{ form, from, beats });
        try t.expect(beats > 8 and beats < 20);
        try t.expect(game.pulse_gate.look().hot);
    };
}

test "changed back under it he still gets out, then it is shut to him" {
    var game = stands(.zombie, 24);
    for (0..400) |_| {
        game.vitals.form_time = 60_000;
        game.step(north);
        if (off(&game) < 0) break;
    }
    game.player.form = .human;
    for (0..4) |_| game.step(.empty);
    try t.expect(!is_shut(&game));
    for (0..90) |_| game.step(north);
    try t.expect(off(&game) < -8 and is_shut(&game));
    for (0..240) |_| game.step(south);
    try t.expect(off(&game) < 0 and is_shut(&game));
}

test "it never falls on a mob" {
    var game = stands(.zombie, 14);
    for (0..160) |_| game.step(.empty);
    try t.expect(!is_shut(&game));
    test_util.arena(&game, &.{.{ PulseGate.foot[0] - 8, PulseGate.foot[1] - 24 }}, &.{.grazer});
    test_util.still(&game, 0);
    moved(&game, 90);
    for (0..40) |_| game.step(.empty);
    try t.expect(!is_shut(&game));
    game.mobs.n = 0;
    for (0..2) |_| game.step(.empty);
    try t.expect(is_shut(&game));
}

test "there is no way round it to the butcher" {
    var game = stands(.human, 40);
    const outside = [2]i32{ @divFloor(box[0], 16) + 1, @divFloor(box[1], 16) + 3 };
    const clearing = [2]i32{ 270, 219 };
    try t.expect(is_shut(&game));
    try t.expect(!try test_util.goes_round(&game.solid, outside, clearing));
    shambles.way.close(&game.solid, false);
    try t.expect(try test_util.goes_round(&game.solid, outside, clearing));
}
