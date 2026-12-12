//! tests: metal fatigue in play: the blade's ways crack a face, a heavy snaps it, rest forgets

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const Mobs = @import("../../entities/Mobs.zig");
const Fatigue = @import("../../entities/mobs/Fatigue.zig");
const Game = @import("../../Game.zig");
const hits = @import("hits.zig");
const test_util = @import("../test_util.zig");
const mob_types = @import("../../entities/mobs/types.zig");
const t = std.testing;

fn banger_target(g: *Game) void {
    g.mobs = .init(g.overworld.mob_homes[0..1], &.{.banger});
    g.mobs.cover = &g.overworld.cover;
    _ = test_util.mob_target(g, 22);
    g.mobs.hp[0] = 100;
}

fn crack_heard(g: *Game, ticks: usize) bool {
    var heard = false;
    for (0..ticks) |_| {
        g.step(.empty);
        heard = heard or g.sounds.contains(.plate_crack);
    }
    return heard;
}

test "Hedgecutter's swing then its backhand crack the struck face; the crack ticks, pips show it" {
    var g = Game.init_plain(&overworld.baked);
    banger_target(&g);
    g.step(test_util.press(.attack));
    for (0..test_util.light1.chain_from - 1) |_| g.step(.empty);
    try t.expect(g.mobs.fatigue[0].marked());
    try t.expectEqual(Fatigue.Mark.loaded, g.mobs.fatigue[0].news);
    g.step(test_util.press(.attack));
    try t.expect(crack_heard(&g, 40));
    const f = g.mobs.fatigue[0];
    try t.expectEqual(@as(u2, 1), f.plates.get(f.shown().?).cracks);
    try t.expectEqual(f.last_face, f.shown().?);
}

test "a heavy into a crazed face snaps the plate loud, and the bare face takes one hp more" {
    var g = Game.init_plain(&overworld.baked);
    banger_target(&g);
    g.mobs.fatigue[0].plates = .initFill(.{ .cracks = Fatigue.crazed_at });
    g.step(test_util.press(.heavy));
    var snapped = false;
    for (0..60) |_| {
        g.step(.empty);
        snapped = snapped or g.sounds.contains(.plate_snap);
    }
    try t.expect(snapped);
    const f = g.mobs.fatigue[0];
    try t.expect(f.plates.get(f.last_face).snapped);
    const from = g.player.feet_middle();
    const before = g.mobs.hp[0];
    try t.expectEqual(@as(u8, 2), hits.hit_mob(&g, 0, 1, 0, from, .clank));
    try t.expectEqual(before - 2, g.mobs.hp[0]);
}

test "a mob's own slam leaves its plates alone, a clink never reaches them, rest forgets" {
    var g = Game.init_plain(&overworld.baked);
    banger_target(&g);
    const from = g.player.feet_middle();
    _ = g.mobs.hit(0, from, 1, 0);
    try t.expect(!g.mobs.fatigue[0].marked());
    g.mobs.state[0] = .roll;
    _ = hits.hit_mob(&g, 0, 1, 0, from, .clank);
    try t.expect(!g.mobs.fatigue[0].marked());
    g.mobs.state[0] = .recover;
    _ = hits.hit_mob(&g, 0, 1, 0, from, .clank);
    try t.expect(g.mobs.fatigue[0].marked());
    g.mobs.rest(0);
    try t.expectEqual(Fatigue{}, g.mobs.fatigue[0]);
}

test "every mob kind keeps fatigue: a crack from a reversal on each" {
    for (std.enums.values(mob_types.Kind)) |k| {
        var g = Game.init_plain(&overworld.baked);
        g.mobs = .init(g.overworld.mob_homes[0..1], &.{k});
        g.mobs.hp[0] = 100;
        g.mobs.state[0] = .recover;
        g.mobs.timer[0] = 60_000;
        const m = g.mobs.middle(0);
        const from = @Vector(2, f32){ m[0], m[1] + 20 };
        g.mobs.face[0] = .{ 0, 1 };
        g.sounds = .empty;
        _ = hits.hit_mob_plain(&g, 0, .{ .way = .left }, 1, 0, 0, from, .clank);
        _ = hits.hit_mob_plain(&g, 0, .{ .way = .right }, 1, 0, 0, from, .clank);
        try t.expectEqual(@as(u2, 1), g.mobs.fatigue[0].plates.get(.front).cracks);
        try t.expect(g.sounds.contains(.plate_crack));
    }
}
