//! tests: the sack man in play: his spin cuts and poisons who stays, a mob stops it, his end

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const Loose = @import("../../../entity/Loose.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_sackman = @import("../../../entity/mob/sackman.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

fn room(kinds: []const entity_mob.Kind, off: [2]i32) Game {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..kinds.len], kinds);
    game.solid = .empty;
    game.mobs.state[0] = .chase;
    test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(off));
    return game;
}

fn until(game: *Game, phase: entity_mob_sackman.Phase) !void {
    for (0..400) |_| {
        if (entity_mob_sackman.phase_of(&game.mobs, 0) == phase) return;
        game.step(.empty);
    }
    return error.NeverCame;
}

test "who stays before him is cut once a spin and poisoned; who is aside is not" {
    for ([_][2]i32{ .{ 44, 0 }, .{ -44, 0 }, .{ 0, 24 }, .{ 0, -24 } }) |off| {
        for ([_]bool{ false, true }) |aside| {
            var game = room(&.{.sackman}, off);
            const whole = game.vitals.health;
            const mobs = &game.mobs;
            while (mobs.state[0] != .windup or mobs.timer[0] > 2) game.step(.empty);
            const across = [2]i32{ -off[1] * 2, off[0] * 2 };
            if (aside) test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(across));
            try until(&game, .spins);
            while (entity_mob_sackman.phase_of(&game.mobs, 0) == .spins) game.step(.empty);
            try t.expectEqual(aside, game.vitals.health == whole);
            try t.expectEqual(aside, game.statuses.stacks(.player, .poison) == 0);
            if (!aside) try t.expect(whole - game.vitals.health < 2 * entity_mob_sackman.spin.harm);
        }
    }
}

test "another mob stops the blade: it takes the blow, he hangs stunned with a crack" {
    var game = room(&.{ .sackman, .ogre }, .{ 44, 0 });
    try until(&game, .spins);
    const mobs = &game.mobs;
    test_util.feet_at(&game, mobs.feet(0) + fixed.from_px(.{ 0, 90 }));
    const hp = mobs.hp[1];
    mobs.pos[1] = mobs.pos[0] + fixed.from_px(.{ 60, 0 });
    try until(&game, .stuck);
    try t.expect(mobs.hp[1] < hp and mobs.shield[0].cracks == 1);
    try t.expect(game.statuses.is_stunned(.mob(0)));
}

test "undone he comes apart: six parts and the four he was sewn from, then nothing is left" {
    var game = room(&.{.sackman}, .{ 90, 0 });
    game.mobs.shield[0].heat();
    _ = game.mobs.hit(0, game.player.feet_middle(), 1, 0);
    var limbs: usize = 0;
    var souls: usize = 0;
    for (0..entity_mob_sackman.row.death + 2) |_| {
        game.step(.empty);
        limbs = 0;
        souls = 0;
        for (game.loose.kind[0..game.loose.n]) |kind| {
            if (kind == .limb) limbs += 1;
            if (kind == .soul) souls += 1;
        }
    }
    try t.expectEqual(6, limbs);
    try t.expectEqual(4, souls);
    for (0..Loose.life.get(.limb)) |_| game.step(.empty);
    try t.expectEqual(0, game.loose.n);
}
