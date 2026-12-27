//! tests: the particles the world and the player throw up

const fixed = @import("engine:fixed.zig");
const std = @import("std");
const air = @import("../../world/air.zig");
const meadow = @import("../../world/meadow.zig");
const world_grid = @import("../../world/grid.zig");
const game_overworld = @import("../../overworld.zig");
const lighting = @import("../../world/lighting.zig");
const ambience = @import("../../world/ambience.zig");
const combat = @import("../../fight/combat.zig");
const game_fx_particle = @import("../../fx/particle.zig");
const Game = @import("../../Game.zig");
const system_fx_particle = @import("particle.zig");
const test_util = @import("../test_util.zig");
const art_player = @import("../../art/player.zig");
const layout = @import("engine:shader/layout.zig");
const particle_kind = @import("../../fx/particle/kind.zig");

// open tiles of one ground a run test needs ahead of it
const run_tiles = 4;

test "particles: a run kicks up the ground behind the feet, by what it is made of" {
    const t = std.testing;
    const Case = struct { ground: test_util.Ground, kind: particle_kind.Id };
    for ([_]Case{
        .{ .ground = .{ .surface = .path }, .kind = .dust },
        .{ .ground = .{ .surface = .sand }, .kind = .grain },
        .{ .ground = .{ .surface = .grass }, .kind = .blade },
        .{ .ground = .shallow, .kind = .drop },
    }) |case| {
        var game = Game.init();
        game.weather_forced = .{};
        test_util.feet_at(&game, test_util.ground_run(&game, case.ground, run_tiles));
        var run = test_util.press(.right);
        run.insert(.run);
        var seen: usize = 0;
        var behind = true;
        for (0..60) |_| {
            game.step(run);
            seen = @max(seen, game.parts.count(case.kind));
            const x = fixed.to_float(game.player.feet_middle())[0];
            for (0..game.parts.n) |i| {
                const kind = game.parts.kind[i];
                const kicked = kind == case.kind and kind != .drop;
                if (kicked) behind = behind and game.parts.ground(i)[0] < x + 4;
            }
        }
        try t.expect(seen > 0);
        try t.expect(behind);
    }
    var game = Game.init();
    test_util.feet_at(&game, test_util.ground_run(&game, .{ .surface = .path }, run_tiles));
    game.step(test_util.press(.roll));
    try t.expect(game.parts.count(.dust) >= 2);
}

test "particles: a pounce lands in earth, a swing cuts grass, the cable sparks with its crackle" {
    const t = std.testing;
    var game = Game.init();
    game.weather_forced = .{};
    test_util.feet_at(&game, test_util.ground_run(&game, .{ .surface = .grass }, run_tiles));
    game.player.form = .wolf;
    game.player.mode = .run;
    game.step(test_util.press(.heavy));
    var clods: usize = 0;
    for (0..60) |_| {
        game.step(.empty);
        clods = @max(clods, game.parts.count(.clod));
    }
    try t.expect(clods >= 4);
    var grass_game = Game.init();
    grass_game.weather_forced = .{};
    const grass = test_util.ground_run(&grass_game, .{ .surface = .grass }, run_tiles);
    test_util.feet_at(&grass_game, grass);
    grass_game.step(test_util.press(.attack));
    var blades: usize = 0;
    for (0..20) |_| {
        grass_game.step(.empty);
        blades = @max(blades, grass_game.parts.count(.blade));
    }
    try t.expect(blades >= 2);
    var cable_game = Game.init();
    cable_game.weather_forced = .{};
    test_util.feet_at(&cable_game, fixed.from_floats(game_overworld.built.buzz[0]));
    cable_game.mobs.n = 0;
    while (!ambience.cable_spark(cable_game.tick)) cable_game.step(.empty);
    cable_game.step(.empty);
    try t.expect(cable_game.sounds.contains(.spark));
    try t.expectEqual(@as(usize, 1), cable_game.parts.count(.arc));
    const zaps = cable_game.parts.count(.zap);
    try t.expect(zaps >= 4 and zaps <= 4 + system_fx_particle.zap_extra);
}

fn first_meadow() [2]f32 {
    const map = [2]f32{ world_grid.w * layout.tile_px, world_grid.h * layout.tile_px };
    var spots: meadow.Iterator = .over(game_overworld.meadow_ground(), .{ 0, 0 }, map);
    return spots.next().?.at;
}

fn first_crown() [2]f32 {
    const crowns = &game_overworld.grids.crowns;
    const foot = game_overworld.tile_corner(crowns.next_set(0).?);
    var trees: air.CrownIterator = .round(crowns, foot, .{ 1, 1 });
    return trees.next().?;
}

test "particles: wet crowns drip after rain, the lantern spits embers after dark" {
    const t = std.testing;
    var game = Game.init();
    game.weather_forced = .{ .kind = .rain, .strength = 1 };
    const tree = first_crown();
    const tile = layout.tile_px;
    test_util.feet_at(&game, fixed.from_floats(.{ tree[0] + tile, tree[1] + 3 * tile }));
    for (0..480) |_| game.step(.empty);
    game.weather_forced = .{};
    var drips: usize = 0;
    for (0..72) |_| {
        game.step(.empty);
        drips += game.parts.count(.drip);
    }
    try t.expect(drips > 0);
    game.counters.wetness = 0;
    game.counters.day_tick = 23 * lighting.ticks_per_hour;
    for (0..60) |_| game.step(.empty);
    try t.expectEqual(@as(usize, 0), game.parts.count(.ember));
    _ = game.inventory.add(.lantern, 1);
    if (game.inventory.held() != .lantern) game.inventory.put_left(.lantern);
    var embers: usize = 0;
    for (0..120) |_| {
        game.step(.empty);
        embers = @max(embers, game.parts.count(.ember));
    }
    try t.expect(embers > 0);
    var morning = Game.init();
    morning.weather_forced = .{};
    test_util.feet_at(&morning, fixed.from_floats(first_meadow()));
    morning.counters.day_tick = 9 * lighting.ticks_per_hour;
    for (0..400) |_| morning.step(.empty);
    try t.expect(morning.parts.count(.fluff) >= 3);
    morning.weather_forced = .{ .kind = .rain, .strength = 1 };
    for (0..400) |_| morning.step(.empty);
    try t.expectEqual(@as(usize, 0), morning.parts.count(.fluff));
}

test "a blade hit shows its level's look at the contact, three frames, mirrored facing left" {
    const t = std.testing;
    const twigs = [1][2]@import("../../skilltree/node.zig").Id{
        .{ .glowy_rule, .glowy_art },
    };
    const blades = [_]combat.Weapon{.glowy};
    for (blades, twigs) |w, twig| for (0..3) |level| {
        var game = Game.init_plain();
        game.player.weapon = w;
        game.player.dir = if (level == 1) .left else .right;
        for (twig[0..level]) |node| game.skilltree.owned.insert(node);
        system_fx_particle.blade_hit(game.make_scene(), hit_at, hit_foot, hit_from);
        try t.expectEqual(@as(usize, 1), game.parts.count(.blade_hit));
        var i: usize = 0;
        while (game.parts.kind[i] != .blade_hit) i += 1;
        // 6 px from the body toward the blow, on the ground 3 px under the feet
        const ground = game.parts.ground(i);
        try t.expect(ground[0] > 193 and ground[0] < 195);
        try t.expectEqual(@as(f32, 213), ground[1]);
        const height = game.parts.height(i);
        try t.expect(height > 9 and height < 10);
        var cells: [art_player.sword.hit_frames]u32 = undefined;
        for (&cells, 0..) |*cell_slot, frame| {
            game.parts.age[i] = @intCast(frame * game.parts.life[i] / art_player.sword.hit_frames);
            const cell: layout.Cell =
                @bitCast(game_fx_particle.sprite(&game.parts, i).cell);
            try t.expectEqual(level == 1, cell.flip);
            cell_slot.* = game_fx_particle.sprite(&game.parts, i).cell;
        }
        try t.expect(cells[0] != cells[1] and cells[1] != cells[2]);
    };
    // a weapon drawn by rule leaves its bits alone, a scroll nothing
    for ([_]combat.Weapon{ .hedgecutter, .moon, .fire }) |w| {
        var game = Game.init_plain();
        game.player.weapon = w;
        system_fx_particle.blade_hit(game.make_scene(), hit_at, hit_foot, hit_from);
        try t.expectEqual(@as(usize, 0), game.parts.count(.blade_hit));
        const bits = game.parts.count(.spark) + game.parts.count(.grain);
        try t.expectEqual(w != .fire, bits > 0);
    }
}

const hit_at = fixed.from_px(.{ 200, 200 });
const hit_foot = 210 * fixed.one;
const hit_from = fixed.from_px(.{ 180, 204 });

test "Reach's heavies ring the bell's hit at every level, its jabs hit as their level" {
    const t = std.testing;
    for (0..art_player.sword.looks) |level| for (
        [_]combat.Move{ .light1, .heavy, .heavy2 },
    ) |move| {
        var game = Game.init_plain();
        game.player.weapon = .reach;
        game.player.move = move;
        game.player.dir = .right;
        game.skilltree.set_blade_level(.reach, @intCast(level + 1));
        system_fx_particle.blade_hit(game.make_scene(), .{ 200, 200 }, 210, .{ 180, 204 });
        var i: usize = 0;
        while (game.parts.kind[i] != .blade_hit) i += 1;
        const want: art_player.sword.BladeLook = if (move == .light1) @intCast(level) else 1;
        const shown: layout.Cell = @bitCast(game_fx_particle.sprite(
            &game.parts,
            i,
        ).cell);
        const drawn: layout.Cell = @bitCast(
            art_player.sword.hit(art_player.sword.reach, want, 0).cell,
        );
        try t.expectEqual([2]u32{ drawn.tx, drawn.ty }, [2]u32{ shown.tx, shown.ty });
    };
}
