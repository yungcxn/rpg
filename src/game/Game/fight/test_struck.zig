//! tests: what the blade strikes besides mobs: the dummy, bushes, pots and rocks

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const fight_hits = @import("hits.zig");
const test_util = @import("../test_util.zig");
const objects = @import("../../entities/objects.zig");

test "the sword hits the dummy once a swing: it leans, sheds straw, the world holds a moment" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const d = g.overworld.dummy;
    g.player.place(.{ d[0] - 18, d[1] });
    g.player.dir = .right;
    g.step(test_util.press(.attack));
    var stops: u32 = 0;
    var heard_hit = false;
    for (0..test_util.light1.total() + fight_hits.hit_stop_ticks + 2) |_| {
        if (g.hit_stop > 0) stops += 1;
        g.step(.empty);
        heard_hit = heard_hit or g.sounds.contains(.thwack);
    }
    try t.expectEqual(@as(u32, 1), g.dummy.hits);
    try t.expect(heard_hit);
    try t.expectEqual(@as(i8, 1), g.dummy.side);
    try t.expectEqual(@as(u32, fight_hits.hit_stop_ticks), stops);
    var straw: u32 = 0;
    straw += @intCast(g.parts.count(.straw));
    try t.expect(straw > 0);
    g.player.place(.{ d[0] - 80, d[1] });
    g.step(test_util.press(.attack));
    for (0..test_util.light1.total() + 2) |_| g.step(.empty);
    try t.expectEqual(@as(u32, 1), g.dummy.hits);
}

test "the sword cuts bushes and breaks pots in its sweep" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    for ([_]objects.Object{ .bush, .pot }) |kind| {
        const i = test_util.first_object(&g, kind);
        const p = g.overworld.obj_pos[i];
        g.player.place(.{ p[0] - 16, p[1] - 24 + 4 });
        g.player.dir = .right;
        g.step(.empty);
        g.step(test_util.press(.attack));
        for (0..test_util.light1.total() + fight_hits.hit_stop_ticks) |_| g.step(.empty);
        try t.expect(g.progress.gone.isSet(i));
    }
}

test "the sword rings off a rock: sparks, a clink and the look's hit, once a swing" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const i = test_util.first_object(&g, .rock);
    const p = g.overworld.obj_pos[i];
    g.player.place(.{ p[0] - 16, p[1] - 24 + 4 });
    g.player.dir = .right;
    g.step(test_util.press(.attack));
    var sparks: usize = 0;
    var clinks: u32 = 0;
    var looks: u32 = 0;
    for (0..test_util.light1.total() + 4) |_| {
        g.step(.empty);
        clinks += @intFromBool(g.sounds.contains(.clink));
        looks += @intFromBool(g.parts.count(.blade_hit) > 0 and looks == 0);
        sparks = @max(sparks, g.parts.count(.spark));
    }
    try t.expectEqual(@as(u32, 1), clinks);
    try t.expectEqual(@as(u32, 1), looks);
    try t.expect(!g.progress.gone.isSet(i));
    try t.expect(sparks > 0);
}

test "a bush is cut with no look's hit: soft things keep their own" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const i = test_util.first_object(&g, .bush);
    const p = g.overworld.obj_pos[i];
    g.player.place(.{ p[0] - 16, p[1] - 24 + 4 });
    g.player.dir = .right;
    g.step(test_util.press(.attack));
    for (0..test_util.light1.total() + 4) |_| {
        g.step(.empty);
        try t.expectEqual(@as(usize, 0), g.parts.count(.blade_hit));
    }
    try t.expect(g.progress.gone.isSet(i));
}

test "rolling into a bush cuts it, leaves fly, the way opens" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const i = test_util.first_object(&g, .bush);
    const p = g.overworld.obj_pos[i];
    test_util.face_from_below(&g, p);
    g.step(test_util.press(.roll));
    var cut = false;
    for (0..10) |_| {
        g.step(.empty);
        if (g.sounds.contains(.rustle)) cut = true;
    }
    try t.expect(cut and g.progress.gone.isSet(i) and !g.solid[overworld.tile_index(p)]);
}
