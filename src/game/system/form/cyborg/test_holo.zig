//! tests: the wall of light lets the cyborg through both ways, walking and dashing, and nobody else

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Form = @import("../../../fight/form.zig").Id;
const burnt = @import("../../../overworld/things/burnt.zig");
const world_grid = @import("../../../world/grid.zig");
const Game = @import("../../../Game.zig");
const test_util = @import("../../test_util.zig");
const Holo = @import("Holo.zig");

const t = std.testing;
const box = burnt.way.box;
const north = test_util.press(.up);
const south = test_util.press(.down);

// px off its foot that the middle of his feet stands on
fn stands(form: Form, down: i32) Game {
    var game = Game.init();
    game.mobs.n = 0;
    game.step(.empty);
    game.player.form = form;
    test_util.feet_at(&game, fixed.from_px(.{ Holo.foot[0], Holo.foot[1] + down }));
    game.player.dir = if (down > 0) .up else .down;
    return game;
}

fn off(game: *const Game) i32 {
    return fixed.px(game.player.feet_middle())[1] - Holo.foot[1];
}

fn is_shut(game: *const Game) bool {
    return world_grid.Tiles.first_solid_in(&game.solid, box) != null;
}

fn heard(game: *const Game, sound: recipe.Id) bool {
    for (game.sounds.slice()) |entry| if (entry.sound == sound) return true;
    return false;
}

test "the cyborg walks through it both ways without a stop, it rings once and shuts again" {
    for ([_]i32{ 70, -34 }) |from| for ([_]bool{ false, true }) |dashes| {
        var game = stands(.cyborg, from);
        const keys = if (from > 0) north else south;
        var rang: usize = 0;
        for (0..240) |tick| {
            var pressed = keys;
            if (dashes and tick % 30 == 4) pressed.insert(.roll);
            const was = off(&game);
            game.vitals.form_time = 60_000;
            game.step(pressed);
            rang += @intFromBool(heard(&game, .cyborg_holo_lets));
            const at = off(&game);
            if (@abs(at) < 26 and tick > 4) try t.expect(at != was);
            // farther up the way bends
            if (at * std.math.sign(from) < -30) break;
        } else return error.NeverThrough;
        errdefer std.debug.print("from {d} dashes {}: rang {d}\n", .{ from, dashes, rang });
        try t.expectEqual(1, rang);
        test_util.feet_at(&game, fixed.from_px(.{ Holo.foot[0], Holo.foot[1] + 90 }));
        game.step(.empty);
        try t.expect(is_shut(&game));
    };
}

test "no other form gets by from either side, walking, dashing or striking; it rings as it holds" {
    for (std.enums.values(Form)) |form| for ([_]i32{ 24, -24 }) |from| {
        if (form == .cyborg) continue;
        var game = stands(form, from);
        const keys = if (from > 0) north else south;
        var rang = false;
        for (0..300) |tick| {
            var pressed = keys;
            if (tick > 60 and tick % 40 == 0) pressed.insert(.roll);
            if (tick > 60 and tick % 40 == 20) pressed.insert(.attack);
            if (tick > 60 and tick % 70 == 35) pressed.insert(.heavy);
            game.vitals.form_time = 60_000;
            game.vitals.stamina = game.skilltree.max_health;
            game.step(pressed);
            rang = rang or heard(&game, .cyborg_holo_holds);
            errdefer std.debug.print("{t} got to {d}\n", .{ form, off(&game) });
            try t.expect(off(&game) * std.math.sign(from) > 0);
            try t.expect(is_shut(&game));
        }
        errdefer std.debug.print("{t} from {d} heard nothing\n", .{ form, from });
        try t.expect(rang);
    };
}

test "changed back in it he still gets out, then it is shut to him" {
    var game = stands(.cyborg, 40);
    while (off(&game) > 0) game.step(north);
    game.player.form = .human;
    for (0..120) |_| game.step(north);
    try t.expect(off(&game) < -8 and is_shut(&game));
    for (0..240) |_| game.step(south);
    try t.expect(off(&game) < 0 and is_shut(&game));
}

test "it never shuts on a mob" {
    var game = stands(.cyborg, 20);
    game.step(.empty);
    try t.expect(!is_shut(&game));
    test_util.arena(&game, &.{.{ Holo.foot[0] - 8, Holo.foot[1] - 24 }}, &.{.grazer});
    test_util.still(&game, 0);
    test_util.feet_at(&game, fixed.from_px(.{ Holo.foot[0], Holo.foot[1] + 80 }));
    for (0..20) |_| game.step(.empty);
    try t.expect(!is_shut(&game));
    game.mobs.n = 0;
    for (0..2) |_| game.step(.empty);
    try t.expect(is_shut(&game));
}

// his feet are smaller than a tile: where they fit he goes from tile to tile
fn goes_round(solid: *const world_grid.Tiles.Solid, from: [2]i32, to: [2]i32) !bool {
    const gpa = t.allocator;
    var seen: world_grid.Tiles.Solid = solid.*;
    var open: std.ArrayList([2]i32) = .empty;
    defer open.deinit(gpa);
    try open.append(gpa, from);
    while (open.pop()) |at| {
        if (at[0] == to[0] and at[1] == to[1]) return true;
        if (world_grid.Tiles.is_solid_in(&seen, at[0], at[1])) continue;
        seen.set(@intCast(at[1] * world_grid.w + at[0]));
        for ([_][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |way| {
            try open.append(gpa, .{ at[0] + way[0], at[1] + way[1] });
        }
    }
    return false;
}

test "there is no way round it to the burnt clearing" {
    var game = stands(.human, 40);
    const outside = [2]i32{ @divFloor(box[0], 16) + 1, @divFloor(box[1], 16) + 2 };
    const clearing = [2]i32{ 880, 600 };
    try t.expect(is_shut(&game));
    try t.expect(!try goes_round(&game.solid, outside, clearing));
    burnt.way.close(&game.solid, false);
    try t.expect(try goes_round(&game.solid, outside, clearing));
}
