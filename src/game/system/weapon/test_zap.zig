//! tests: the thunder charge zapping the nearest other mob

const Status = @import("../../entity/Status.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const Zaps = @import("Zaps.zig");
const std = @import("std");
const test_util = @import("../test_util.zig");
const game_overworld = @import("../../overworld.zig");

const t = std.testing;

fn two_mobs(gap: f32) Game {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..2], &.{ .grazer, .grazer });
    const first = fixed.to_float(game.mobs.middle(0));
    const second = fixed.to_float(game.mobs.middle(1));
    const shift = @Vector(2, f32){ first[0] + gap - second[0], first[1] - second[1] };
    game.mobs.pos[1] += fixed.from_floats(shift);
    for (0..2) |i| {
        game.mobs.hp[i] = 1000;
        test_util.still(&game, i);
    }
    return game;
}

test "zaps: one charge stack zaps the mob 30 px off once a second, never itself, with an arc" {
    var game = two_mobs(30);
    game.statuses.add(Status.Carrier.mob(0), .charge, 6000, 3);
    game.sounds = .empty;
    game.runs.thunder.zaps.step(game.make_scene(), &.{});
    try t.expectEqual(@as(u16, 1000 - Zaps.charge_hp), game.mobs.hp[1]);
    try t.expectEqual(@as(u16, 1000), game.mobs.hp[0]);
    try t.expect(game.sounds.contains(.charge_zap));
    var live: usize = 0;
    for (game.runs.thunder.zaps.arcs.items) |zap_arc| live += @intFromBool(zap_arc.live());
    try t.expectEqual(1, live);
    for (0..60) |_| game.runs.thunder.zaps.step(game.make_scene(), &.{});
    try t.expectEqual(@as(u16, 1000 - 2 * Zaps.charge_hp), game.mobs.hp[1]);
}

test "zaps: the reach grows with the stacks, 40 px needs two; nobody near, no zap" {
    var game = two_mobs(40);
    const carrier = Status.Carrier.mob(0);
    game.statuses.add(carrier, .charge, 6000, 3);
    for (0..60) |_| game.runs.thunder.zaps.step(game.make_scene(), &.{});
    try t.expectEqual(@as(u16, 1000), game.mobs.hp[1]);
    game.statuses.add(carrier, .charge, 6000, 3);
    for (0..60) |_| game.runs.thunder.zaps.step(game.make_scene(), &.{});
    try t.expectEqual(@as(u16, 1000 - 2 * Zaps.charge_hp), game.mobs.hp[1]);
}

test "zaps: three stacks zap three times a second; a zap can fell its target" {
    var game = two_mobs(20);
    const carrier = Status.Carrier.mob(0);
    for (0..3) |_| game.statuses.add(carrier, .charge, 6000, 3);
    for (0..60) |_| game.runs.thunder.zaps.step(game.make_scene(), &.{});
    try t.expectEqual(@as(u16, 1000 - 3 * Zaps.charge_hp), game.mobs.hp[1]);
    game.mobs.hp[1] = Zaps.charge_hp;
    game.mobs.shield[1].heat();
    game.sounds = .empty;
    for (0..20) |_| game.runs.thunder.zaps.step(game.make_scene(), &.{});
    try t.expect(!game.mobs.alive(1) and game.sounds.contains(.mob_down));
}
