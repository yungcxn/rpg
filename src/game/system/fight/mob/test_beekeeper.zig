//! tests: the beekeeper in play: his swarm lured far cracks him, rolled through it is lost, his end

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const Loose = @import("../../../entity/Loose.zig");
const Shield = @import("../../../entity/mob/Shield.zig");
const entity_mob_beekeeper = @import("../../../entity/mob/beekeeper.zig");
const input_control = @import("../../../input/control.zig");
const fight_hit = @import("../hit.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

fn field(off: [2]i32) Game {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.beekeeper});
    game.solid = .empty;
    game.mobs.state[0] = .chase;
    stand(&game, off);
    return game;
}

fn stand(game: *Game, off: [2]i32) void {
    test_util.feet_at(game, game.mobs.feet(0) + fixed.from_px(off));
}

fn step(game: *Game, held: input_control.Actions) void {
    game.vitals.health = 100;
    game.vitals.stamina = 100;
    game.step(held);
}

fn is_out(game: *const Game, kind: Loose.Kind) bool {
    return std.mem.findScalar(Loose.Kind, game.loose.kind[0..game.loose.n], kind) != null;
}

// `off` px from him until he throws, however he walks
fn until_out(game: *Game, off: [2]i32) !void {
    for (0..300) |_| {
        stand(game, off);
        step(game, .empty);
        if (is_out(game, .swarm)) return;
    }
    return error.NeverThrown;
}

// holds `way` until the swarm hunts no more
fn runs(game: *Game, way: input_control.Actions) !void {
    for (0..400) |_| {
        if (!is_out(game, .swarm)) return;
        step(game, way);
    }
    return error.HuntsForEver;
}

const away: input_control.Actions = .initMany(&.{ .right, .run });

fn blow(game: *Game, damage: u16) bool {
    const from = game.mobs.middle(0) + fixed.from_px(.{ 0, 20 });
    return fight_hit.hit_mob(game.make_scene(), 0, .light, damage, 0, from, .clank);
}

test "who stands there is stung, once a throw, and no comb breaks" {
    var game = field(.{ 60, 0 });
    try until_out(&game, .{ 60, 0 });
    try runs(&game, .empty);
    try t.expect(game.vitals.health < 100 and is_out(&game, .swarm_home));
    try t.expect(game.statuses.stacks(.player, .poison) > 0);
    try t.expectEqual(0, game.mobs.shield[0].cracks);
    for (0..Loose.life.get(.swarm_home)) |_| step(&game, .empty);
    try t.expect(!entity_mob_beekeeper.bare(&game.mobs, 0) or is_out(&game, .swarm));
}

test "each swarm lured far out is one crack and the next is quicker; three and he is hot" {
    var game = field(.{ 70, 0 });
    var gaps: [Shield.hot_at]i32 = undefined;
    for (&gaps, 1..) |*gap, cracks| {
        game.statuses.clear(.player);
        try until_out(&game, .{ 70, 0 });
        for (0..60) |_| step(&game, away);
        const at = std.mem.findScalar(Loose.Kind, game.loose.kind[0..game.loose.n], .swarm).?;
        gap.* = fixed.distance(game.loose.at[at], game.player.feet_middle());
        try runs(&game, away);
        try t.expectEqual(cracks, game.mobs.shield[0].cracks);
        for (0..400) |_| {
            if (!entity_mob_beekeeper.bare(&game.mobs, 0)) break;
            step(&game, .empty);
        } else return error.NeverHome;
    }
    try t.expect(gaps[0] > gaps[1] and gaps[1] > gaps[2]);
    try t.expect(game.mobs.shield[0].hot());
}

test "a roll through the swarm loses it" {
    var game = field(.{ 70, 0 });
    try until_out(&game, .{ 70, 0 });
    for (0..200) |_| {
        const at = std.mem.findScalar(Loose.Kind, game.loose.kind[0..game.loose.n], .swarm) orelse
            break;
        const near = fixed.within(game.loose.at[at], game.player.feet_middle(), fixed.sub(26));
        step(&game, if (near) .initMany(&.{ .left, .roll }) else .empty);
        try t.expectEqual(100, game.vitals.health);
    } else return error.NeverMet;
    try t.expect(is_out(&game, .swarm_lost));
}

test "a blow into the swarm glints, hot or cold, and brings it down on who struck" {
    for ([_]bool{ false, true }) |hot| {
        var game = field(.{ 20, 0 });
        if (hot) game.mobs.shield[0].heat();
        try t.expect(!blow(&game, 200) and game.mobs.alive(0));
        for (0..40) |_| {
            step(&game, .empty);
            if (game.vitals.health < 100) break;
        } else return error.NotStung;
    }
}

test "hot and bare any blow bursts the hive: the bees leave, wax flies, he lies in honey" {
    var game = field(.{ 60, 0 });
    try until_out(&game, .{ 60, 0 });
    game.mobs.shield[0].heat();
    try t.expect(blow(&game, 1) and !game.mobs.alive(0));
    // the blow holds the world a moment
    for (0..20) |_| step(&game, .empty);
    try t.expect(is_out(&game, .swarm_gone) and is_out(&game, .wax));
    try t.expect(!is_out(&game, .swarm));
    for (0..entity_mob_beekeeper.row.death) |_| step(&game, .empty);
    try t.expect(!is_out(&game, .swarm_gone));
}

test "asleep and awake again his swarm is on him and none is left in the field" {
    var game = field(.{ 60, 0 });
    try until_out(&game, .{ 60, 0 });
    stand(&game, .{ 2000, 0 });
    for (0..3) |_| step(&game, .empty);
    try t.expect(!entity_mob_beekeeper.bare(&game.mobs, 0) and !is_out(&game, .swarm));
}
