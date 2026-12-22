//! tests: random play with every vampire set, level and crowd, each tick drawn: nothing breaks

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const Game = @import("../../../Game.zig");
const camera = @import("../../camera.zig");
const view_scene = @import("../../scene.zig");
const entity_mob = @import("../../../entity/mob.zig");
const input_control = @import("../../../input/control.zig");
const weapon_set = @import("../../../fight/form/vampire/weapon_set.zig");
const test_util = @import("../../../system/test_util.zig");
const world_grid = @import("../../../world/grid.zig");

const rounds = 60;
const round_ticks = 400;
const crowd = 12;

// a stretch of play: some keys held for a while, now and then none
fn keys(random: std.Random) input_control.Actions {
    var held: input_control.Actions = .empty;
    const ways = [_]input_control.Action{ .up, .down, .left, .right };
    if (random.boolean()) held.insert(ways[random.uintLessThan(usize, ways.len)]);
    switch (random.uintLessThan(u8, 12)) {
        0...3 => held.insert(.attack),
        4...8 => held.insert(.heavy),
        9 => held.insert(.roll),
        10 => held.insert(.swap),
        else => {},
    }
    return held;
}

fn round(seed: u64) !void {
    var rng = std.Random.DefaultPrng.init(seed);
    const random = rng.random();
    var game = Game.init();
    game.player.form = .vampire;
    for (std.enums.values(weapon_set.Id)) |set| {
        game.player.sets.set = set;
        game.skilltree.set_blade_level(game.player.fighter(), random.intRangeAtMost(u2, 1, 3));
        game.player.sets.levels = game.skilltree.vampire_sets();
    }
    game.player.sets.set = random.enumValue(weapon_set.Id);

    // on any tile of the map, its edges and corners more often than chance has them
    const size = [2]i32{ world_grid.w, world_grid.h };
    var spot: [2]i32 = undefined;
    for (&spot, size) |*at, most| at.* = switch (random.uintLessThan(u8, 6)) {
        0 => 0,
        1 => most - 1,
        else => random.uintLessThan(u31, @intCast(most)),
    };
    const px = @as(@Vector(2, i32), spot) * @as(@Vector(2, i32), @splat(layout.tile_px));
    test_util.feet_at(&game, fixed.from_px(px + @as(@Vector(2, i32), @splat(8))));
    var homes: [crowd][2]i32 = undefined;
    var kinds: [crowd]entity_mob.Kind = undefined;
    for (&homes, &kinds) |*home, *kind| {
        const away = [2]i32{
            random.intRangeAtMost(i32, -90, 90), random.intRangeAtMost(i32, -70, 70),
        };
        for (home, away, spot, size) |*at, off, tile, most| {
            const last = (most - 2) * layout.tile_px;
            at.* = std.math.clamp(tile * layout.tile_px + off, layout.tile_px, last);
        }
        kind.* = random.enumValue(entity_mob.Kind);
    }
    test_util.arena(&game, &homes, &kinds);

    var buf: [layout.max_sprites]layout.Sprite = undefined;
    const view = [2]f32{ camera.min_view_w, camera.view_h };
    var held = keys(random);
    for (0..round_ticks) |tick| {
        if (random.uintLessThan(u8, 24) == 0) held = keys(random);
        if (tick % 50 == 0) game.vitals.mana = random.uintLessThan(u16, 6000);
        if (tick % 90 == 0) game.vitals.health = game.skilltree.max_health;
        game.step(held);
        const cam = camera.corner(&game.player, .{}, view);
        const shown = view_scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
        try std.testing.expect(shown.len > 0 and shown.len <= buf.len);
    }
}

test "every set, level and crowd in random play, drawn each tick, down to the map's corners" {
    for (0..rounds) |seed| round(seed) catch |err| {
        std.debug.print("vampire sets: seed {d}\n", .{seed});
        return err;
    };
}
