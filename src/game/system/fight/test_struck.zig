//! tests: what the blade strikes besides mobs: the dummy, bushes, pots and rocks

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../overworld.zig");
const class = @import("../../fight/class.zig");
const Game = @import("../../Game.zig");
const fight_hit = @import("hit.zig");
const test_util = @import("../test_util.zig");
const entity_object = @import("../../entity/object.zig");

test "the sword hits the dummy once a swing: it leans, sheds straw, the world holds a moment" {
    const t = std.testing;
    var game = Game.init_plain();
    const dummy = game_overworld.built.dummy;
    game.player.place(fixed.from_floats(.{ dummy[0] - 18, dummy[1] }));
    game.player.dir = .right;
    game.step(test_util.press(.attack));
    var stops: u32 = 0;
    var heard_hit = false;
    for (0..test_util.light1.total() + fight_hit.hit_stop_ticks + 2) |_| {
        if (game.juice.hit_stop > 0) stops += 1;
        game.step(.empty);
        heard_hit = heard_hit or game.sounds.contains(.thwack);
    }
    try t.expectEqual(@as(u32, 1), game.dummy.hits);
    try t.expect(heard_hit);
    try t.expectEqual(@as(i8, 1), game.dummy.side);
    try t.expectEqual(@as(u32, fight_hit.hit_stop_ticks), stops);
    var straw: u32 = 0;
    straw += @intCast(game.parts.count(.straw));
    try t.expect(straw > 0);
    game.player.place(fixed.from_floats(.{ dummy[0] - 80, dummy[1] }));
    game.step(test_util.press(.attack));
    for (0..test_util.light1.total() + 2) |_| game.step(.empty);
    try t.expectEqual(@as(u32, 1), game.dummy.hits);
}

test "the sword cuts bushes and breaks pots in its sweep" {
    const t = std.testing;
    var game = Game.init_plain();
    for ([_]entity_object.Id{ .bush, .pot }) |kind| {
        const i = test_util.first_object(kind);
        const spot = game_overworld.built.obj_pos[i];
        game.player.place(fixed.from_px(.{ spot[0] - 16, spot[1] - 24 + 4 }));
        game.player.dir = .right;
        game.step(.empty);
        game.step(test_util.press(.attack));
        for (0..test_util.light1.total() + fight_hit.hit_stop_ticks) |_| game.step(.empty);
        try t.expect(game.progress.gone.isSet(i));
    }
}

test "a blade rings off a rock: sparks, a clink and the look's hit, once a swing" {
    const t = std.testing;
    var game = Game.init_plain();
    const i = test_util.first_object(.rock);
    const spot = game_overworld.built.obj_pos[i];
    game.player.place(fixed.from_px(.{ spot[0] - 16, spot[1] - 24 + 4 }));
    game.player.dir = .right;
    game.player.weapon = .glowy;
    game.step(test_util.press(.attack));
    var sparks: usize = 0;
    var clinks: u32 = 0;
    var looks: u32 = 0;
    for (0..class.spec(.glowy, .light1).total() + 4) |_| {
        game.step(.empty);
        clinks += @intFromBool(game.sounds.contains(.clink));
        looks += @intFromBool(game.parts.count(.blade_hit) > 0 and looks == 0);
        sparks = @max(sparks, game.parts.count(.spark));
    }
    try t.expectEqual(@as(u32, 1), clinks);
    try t.expectEqual(@as(u32, 1), looks);
    try t.expect(!game.progress.gone.isSet(i));
    try t.expect(sparks > 0);
}

test "a bush is cut with no look's hit: soft things keep their own" {
    const t = std.testing;
    var game = Game.init_plain();
    const i = test_util.first_object(.bush);
    const spot = game_overworld.built.obj_pos[i];
    game.player.place(fixed.from_px(.{ spot[0] - 16, spot[1] - 24 + 4 }));
    game.player.dir = .right;
    game.step(test_util.press(.attack));
    for (0..test_util.light1.total() + 4) |_| {
        game.step(.empty);
        try t.expectEqual(@as(usize, 0), game.parts.count(.blade_hit));
    }
    try t.expect(game.progress.gone.isSet(i));
}

test "rolling into a bush cuts it, leaves fly, the way opens" {
    const t = std.testing;
    var game = Game.init_plain();
    const i = test_util.first_object(.bush);
    const spot = game_overworld.built.obj_pos[i];
    test_util.face_from_below(&game, spot);
    game.step(test_util.press(.roll));
    var cut = game.sounds.contains(.rustle);
    for (0..10) |_| {
        game.step(.empty);
        if (game.sounds.contains(.rustle)) cut = true;
    }
    try t.expect(cut);
    try t.expect(game.progress.gone.isSet(i));
    try t.expect(!game.solid.isSet(game_overworld.tile_index(spot)));
}
