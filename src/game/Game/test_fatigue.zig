//! tests: metal fatigue in play: the blade's ways crack a face, a heavy snaps it, rest forgets

const std = @import("std");
const world_mod = @import("../land/world.zig");
const robots_mod = @import("../machines/robots.zig");
const Fatigue = @import("../fight/Fatigue.zig");
const Game = @import("../Game.zig");
const Hits = @import("Hits.zig");
const util = @import("test_util.zig");
const t = std.testing;

fn banger_target(g: *Game) void {
    g.robots = .init(g.world.robot_homes[0..1], &.{.banger});
    g.robots.cover = &g.world.cover;
    _ = util.robot_target(g, 22);
    g.robots.hp[0] = 100;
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
    var g = Game.init_plain(&world_mod.overworld);
    banger_target(&g);
    g.step(util.press(.attack));
    for (0..util.light1.chain_from - 1) |_| g.step(.empty);
    try t.expect(g.robots.fatigue[0].marked());
    try t.expectEqual(Fatigue.Mark.loaded, g.robots.fatigue[0].news);
    g.step(util.press(.attack));
    try t.expect(crack_heard(&g, 40));
    const f = g.robots.fatigue[0];
    try t.expectEqual(@as(u2, 1), f.plates.get(f.shown().?).cracks);
    try t.expectEqual(f.last_face, f.shown().?);
}

test "a heavy into a crazed face snaps the plate loud, and the bare face takes one hp more" {
    var g = Game.init_plain(&world_mod.overworld);
    banger_target(&g);
    g.robots.fatigue[0].plates = .initFill(.{ .cracks = Fatigue.crazed_at });
    g.step(util.press(.heavy));
    var snapped = false;
    for (0..60) |_| {
        g.step(.empty);
        snapped = snapped or g.sounds.contains(.plate_snap);
    }
    try t.expect(snapped);
    const f = g.robots.fatigue[0];
    try t.expect(f.plates.get(f.last_face).snapped);
    const from = g.player.feet_middle();
    const before = g.robots.hp[0];
    try t.expectEqual(@as(u8, 2), Hits.hit_robot(&g, 0, 1, 0, from, .clank));
    try t.expectEqual(before - 2, g.robots.hp[0]);
}

test "a machine's own slam leaves its plates alone, a clink never reaches them, rest forgets" {
    var g = Game.init_plain(&world_mod.overworld);
    banger_target(&g);
    const from = g.player.feet_middle();
    _ = g.robots.hit(0, from, 1, 0);
    try t.expect(!g.robots.fatigue[0].marked());
    g.robots.state[0] = .roll;
    _ = Hits.hit_robot(&g, 0, 1, 0, from, .clank);
    try t.expect(!g.robots.fatigue[0].marked());
    g.robots.state[0] = .recover;
    _ = Hits.hit_robot(&g, 0, 1, 0, from, .clank);
    try t.expect(g.robots.fatigue[0].marked());
    g.robots.rest(0);
    try t.expectEqual(Fatigue{}, g.robots.fatigue[0]);
}

test "every machine kind keeps fatigue: a crack from a reversal on each" {
    for (std.enums.values(robots_mod.Kind)) |k| {
        var g = Game.init_plain(&world_mod.overworld);
        g.robots = .init(g.world.robot_homes[0..1], &.{k});
        g.robots.hp[0] = 100;
        g.robots.state[0] = .recover;
        g.robots.timer[0] = 60_000;
        const m = g.robots.middle(0);
        const from = [2]f32{ m[0], m[1] + 20 };
        g.robots.face[0] = .{ 0, 1 };
        g.sounds = .empty;
        _ = Hits.hit_machine(&g, 0, .{ .way = .left }, 1, 0, 0, from, .clank);
        _ = Hits.hit_machine(&g, 0, .{ .way = .right }, 1, 0, 0, from, .clank);
        try t.expectEqual(@as(u2, 1), g.robots.fatigue[0].plates.get(.front).cracks);
        try t.expect(g.sounds.contains(.plate_crack));
    }
}
