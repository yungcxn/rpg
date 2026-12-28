//! tests: any two of the flesh mobs at once over one player: he is always let go, nothing is left

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
const layout = @import("engine:shader/layout.zig");
const Game = @import("../../../Game.zig");
const Grove = @import("../../../entity/Grove.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_butcher = @import("../../../entity/mob/butcher.zig");
const input_control = @import("../../../input/control.zig");
const game_overworld = @import("../../../overworld.zig");
const world_grid = @import("../../../world/grid.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

const stuck_mobs = [_]entity_mob.Kind{
    .berserker,  .butcher, .sackman,  .lumberjack, .headless, .imp, .hellhound,
    .gunslinger, .wolves,  .vultures, .beekeeper,  .skeleton, .hag, .cursed,
    .mecha,      .cowboy,  .gargoyle,
};
const fight_ticks = 1500;
const turn_ticks = 14;
// past the longest hit stop: nothing goes on in one
const settle_ticks = 20;
const presses = [_]input_control.Action{ .attack, .attack, .roll, .heavy, .parry };

fn any_hauls(game: *const Game) bool {
    for (0..game.mobs.n) |i| {
        if (game.mobs.kind[i] != .butcher) continue;
        if (entity_mob_butcher.phase_of(&game.mobs, i) == .hauls) return true;
    }
    return false;
}

// the shore's tiles are the tide's to close
fn solids(game: *const Game) usize {
    var n: usize = 0;
    for (game_overworld.grids.high, 0..) |high, i| {
        n += @intFromBool(high == layout.Floor.land and game.solid.isSet(i));
    }
    return n;
}

// a way held a while, a press now and then, or he stands
fn wild(tick: usize, seed: u32) input_control.Actions {
    const roll = Rng.hash(@intCast(tick / turn_ticks), seed);
    var held: input_control.Actions = .empty;
    if (roll & 3 == 0) return held;
    held.insert(if (roll & 4 != 0) .left else .right);
    if (roll & 8 != 0) held.insert(if (roll & 16 != 0) .up else .down);
    if (tick % turn_ticks == 0) held.insert(presses[(roll >> 8) % presses.len]);
    return held;
}

// each of these with every one after it: he is held only by a hook, never in a wall
fn in_pairs(from: usize, to: usize) !void {
    var hauled: usize = 0;
    for (stuck_mobs[from..to], from..) |one, a| for (stuck_mobs[a..], a..) |other, b| {
        var game = Game.init_plain();
        const home = game_overworld.built.mob_homes[0];
        const beside = [2]i32{ home[0] + 90, home[1] + 20 };
        test_util.arena(&game, &.{ home, beside }, &.{ one, other });
        game.solid = .empty;
        test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(.{ 45, 30 }));
        const seed: u32 = @intCast(a * stuck_mobs.len + b);
        for (0..fight_ticks) |tick| {
            game.vitals.health = 100;
            game.step(wild(tick, seed));
            if (any_hauls(&game)) hauled += 1;
            // a hook lets go in his turn, the player's hands are free in the next
            if (game.player.grip != null) try t.expect(any_hauls(&game));
            const under = world_grid.Tiles.first_solid_in(&game.solid, game.player.feet());
            try t.expectEqual(null, under);
        }
        const planted = @as(usize, @intFromBool(one == .lumberjack)) +
            @intFromBool(other == .lumberjack);
        try t.expect(game.grove.n <= planted * Grove.each);
        // poison takes its toll by the way gone: so far a jump would kill him
        game.statuses.clear(.player);
        test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(.{ 900, 0 }));
        for (0..settle_ticks) |_| game.step(.empty);
        try t.expectEqual(0, game.grove.n);
        try t.expectEqual(0, solids(&game));
        try t.expectEqual(null, game.player.grip);
    };
    // the butcher's hook
    const hooks = std.mem.indexOfScalar(entity_mob.Kind, stuck_mobs[from..], .butcher) != null;
    try t.expectEqual(hooks, hauled > 0);
}

test "two of them at once: held only by a hook, never in a wall: berserker, butcher, sackman" {
    try in_pairs(0, 3);
}
test "two of them at once: held only by a hook, never in a wall: lumberjack to hellhound" {
    try in_pairs(3, 7);
}
test "two of them at once: held only by a hook, never in a wall: gunslinger to gargoyle" {
    try in_pairs(7, stuck_mobs.len);
}
