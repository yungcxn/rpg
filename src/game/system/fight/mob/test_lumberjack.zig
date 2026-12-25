//! tests: the lumberjack in play: trees hold his saw and fall the way he ran, stumps fell him

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const world_grid = @import("../../../world/grid.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const Grove = @import("../../../entity/Grove.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_lumberjack = @import("../../../entity/mob/lumberjack.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

const ways = std.enums.values(SheetStrip.Dir);

fn unit_of(way: SheetStrip.Dir) @Vector(2, i32) {
    return switch (way) {
        .up => .{ 0, -1 },
        .down => .{ 0, 1 },
        .left => .{ -1, 0 },
        .right => .{ 1, 0 },
    };
}

fn room(kinds: []const entity_mob.Kind) Game {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..kinds.len], kinds);
    game.solid = .empty;
    game.mobs.state[0] = .chase;
    test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(.{ 30, 30 }));
    game.step(.empty);
    return game;
}

// one tree of his alone, `off` px before him the way he looks, the player just before it
fn before_tree(way: SheetStrip.Dir, aside: i32, state: Grove.State) Game {
    var game = room(&.{.lumberjack});
    while (game.grove.n > 0) {
        game.solid.unset(Mobs.tile_index(game.grove.tile[0]));
        game.grove.drop(0);
    }
    const out = unit_of(way);
    const at = fixed.px(game.mobs.feet(0)) + out * @as(@Vector(2, i32), @splat(100)) +
        @Vector(2, i32){ out[1], out[0] } * @as(@Vector(2, i32), @splat(aside));
    const tile = [2]i32{ @divFloor(at[0], Mobs.tile_px), @divFloor(at[1], Mobs.tile_px) };
    game.grove.add(.apple, tile, 0);
    game.grove.state[0] = state;
    game.solid.set(Mobs.tile_index(tile));
    game.mobs.state[0] = .chase;
    test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(out * @Vector(2, i32){ 60, 60 }));
    return game;
}

fn until(game: *Game, phase: entity_mob_lumberjack.Phase) !void {
    for (0..400) |_| {
        if (entity_mob_lumberjack.phase_of(&game.mobs, 0) == phase) return;
        game.vitals.health = 100;
        game.step(.empty);
    }
    return error.NeverCame;
}

fn solids(game: *const Game) usize {
    var n: usize = 0;
    for (game.solid.words) |word| n += @popCount(word);
    return n;
}

test "his four trees stand while he is awake, a solid tile each, and are gone when he sleeps" {
    var game = room(&.{.lumberjack});
    try t.expectEqual(Grove.each, game.grove.n);
    try t.expectEqual(Grove.each, solids(&game));
    test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(.{ 700, 0 }));
    game.step(.empty);
    try t.expectEqual(0, game.grove.n);
    try t.expectEqual(0, solids(&game));
}

test "from every side a tree on his way holds the saw; struck it is a crack and falls on" {
    for (ways) |way| for ([_]i32{ -12, 0, 12 }) |aside| {
        var game = before_tree(way, aside, .stands);
        try until(&game, .stuck);
        try t.expectEqual(way, game.grove.way[0]);
        try t.expectEqual(way, SheetStrip.facing(game.mobs.face[0]));
        _ = game.mobs.hit(0, game.mobs.middle(0), 5, 1);
        try t.expectEqual(1, game.mobs.shield[0].cracks);
        while (game.grove.state[0] == .stands) game.step(.empty);
        try t.expect(entity_mob_lumberjack.phase_of(&game.mobs, 0) == .stalks);
        // it comes down on who stands the way he ran, never on who stands aside
        for ([_]bool{ true, false }) |under| {
            var fell = game;
            const box = fell.grove.lands_on(0);
            const off: i32 = if (under) 0 else 60;
            const across = @Vector(2, i32){ unit_of(way)[1], unit_of(way)[0] };
            const aside_by = across * @as(@Vector(2, i32), @splat(off));
            const spot = fixed.middle(box) + fixed.from_px(aside_by);
            fell.vitals.hurt_cool = 0;
            // the saw's poison takes its share of every step
            fell.statuses.clear(.player);
            fell.vitals.health = 100;
            test_util.still(&fell, 0);
            while (fell.grove.age[0] < Grove.falls_ticks) {
                test_util.feet_at(&fell, spot);
                fell.step(.empty);
            }
            try t.expectEqual(under, fell.vitals.health < 100);
            // the blow's stop holds the world a moment
            for (0..2 * Grove.lies_ticks) |_| fell.step(.empty);
            try t.expect(fell.grove.state[0] == .stump);
        }
    };
}

test "undone he trips over a stump on his way from every side, lies there, one blow ends him" {
    for (ways) |way| {
        var game = before_tree(way, 0, .stump);
        game.mobs.shield[0].heat();
        try until(&game, .lies);
        const past = game.mobs.feet(0) - game.grove.feet(0);
        try t.expect(fixed.dot(past, unit_of(way)) > 0);
        try t.expectEqual(entity_mob.Hit.down, game.mobs.hit(0, game.mobs.middle(0), 1, 0));
        for (0..entity_mob_lumberjack.row.death + 5) |_| game.step(.empty);
        try t.expect(!game.mobs.alive(0));
    }
}

test "with a tree left he runs on over a stump, who stands in his way is cut once and poisoned" {
    var game = before_tree(.right, 0, .stump);
    const from = fixed.px(game.mobs.feet(0));
    const tile = [2]i32{ @divFloor(from[0], Mobs.tile_px) - 8, @divFloor(from[1], Mobs.tile_px) };
    game.grove.add(.pine, tile, 0);
    while (game.mobs.state[0] != .lunge) game.step(.empty);
    const whole = game.vitals.health;
    while (game.mobs.state[0] == .lunge) game.step(.empty);
    try t.expect(game.mobs.state[0] == .recover);
    try t.expect(game.mobs.feet(0)[0] > game.grove.feet(0)[0]);
    const lost = whole - game.vitals.health;
    try t.expect(lost >= entity_mob_lumberjack.run.harm / 2);
    try t.expect(lost < 2 * entity_mob_lumberjack.run.harm);
    try t.expect(game.statuses.stacks(.player, .poison) > 0);
}

fn in_solid(game: *const Game) bool {
    return world_grid.Tiles.first_solid_in(&game.solid, game.mobs.base_of(0)) != null;
}

test "whoever he runs after, he winds up on open ground alone, never in a stump or a tree" {
    var winds_up: usize = 0;
    var in_one: usize = 0;
    for (0..48) |seed| {
        var game = room(&.{.lumberjack});
        for (0..1500) |tick| {
            const roll = Rng.mix(@intCast(tick / 45), @intCast(seed));
            const off = [2]i32{
                @as(i32, @intCast(roll % 180)) - 90,
                @as(i32, @intCast(roll >> 9 & 127)) - 64,
            };
            if (tick % 45 == 0) test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(off));
            // a blow while a tree holds him, else a tree more falls by itself
            if (roll % 3 == 0 and tick % 45 == 20)
                _ = game.mobs.hit(0, game.mobs.middle(0), 1, 0);
            game.vitals.health = 100;
            const was = game.mobs.state[0];
            game.step(.empty);
            if (!game.mobs.alive(0)) break;
            if (game.mobs.state[0] != .windup or was == .windup) continue;
            winds_up += 1;
            in_one += @intFromBool(in_solid(&game));
        }
    }
    try t.expect(winds_up > 400);
    try t.expectEqual(0, in_one);
}
