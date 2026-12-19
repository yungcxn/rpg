//! tests: shots launched, flying, striking mobs, the dummy and the player

const EntityShots = @import("../../entity/Shots.zig");
const engine_fixed = @import("engine:fixed.zig");
const EntityStatus = @import("../../entity/Status.zig");
const Game = @import("../../Game.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const shot = @import("shot.zig");
const std = @import("std");
const test_util = @import("../test_util.zig");
const overworld = @import("../../overworld.zig");

const t = std.testing;
const one = engine_fixed.one;
const rightward = engine_fixed.Vec{ one, 0 };

// the first mob's middle
fn two_grazers(game: *Game) engine_fixed.Vec {
    _ = test_util.mob_target(game, 70);
    game.mobs.n = 2;
    game.mobs.kind[1] = game.mobs.kind[0];
    game.mobs.hp[1] = game.mobs.hp[0];
    test_util.still(game, 1);
    game.mobs.pos[1] = game.mobs.pos[0] + engine_fixed.from_px(.{ 24, 0 });
    return game.mobs.middle(0);
}

test "shots: the moon slash passes two mobs, hits each once and slows them" {
    var game = Game.init_plain();
    const mob_at = two_grazers(&game);
    const hp = game.mobs.hp[0];
    game.shots.spawn(.moon, .player, mob_at - engine_fixed.from_px(.{ 40, 0 }), rightward, 10);
    for (0..EntityShots.specs.get(.moon).speeds.len) |_| shot.step(game.make_scene());
    for (0..2) |mob| {
        try t.expectEqual(hp - 10, game.mobs.hp[mob]);
        const most = EntityStatus.max_for(game.mobs.kind[mob], .slow);
        try t.expectEqual(@min(most, 1), game.statuses.stacks(.mob(mob), .slow));
    }
}

test "shots: the mist hisses as it slows a mob, never over one immune to it" {
    var game = Game.init_plain();
    const mob_at = two_grazers(&game);
    game.mobs.kind[1] = .kite;
    try t.expectEqual(0, EntityStatus.max_for(.kite, .slow));
    game.shots.spawn(.mist, .player, game.mobs.middle(1), rightward, 0);
    shot.step(game.make_scene());
    try t.expect(!game.sounds.contains(.mist_hiss));

    game.shots.spawn(.mist, .player, mob_at, rightward, 0);
    shot.step(game.make_scene());
    try t.expect(game.sounds.contains(.mist_hiss));
    try t.expectEqual(1, game.statuses.stacks(.mob(0), .slow));
}

test "shots: a fireball stops at the first mob" {
    var game = Game.init_plain();
    const mob_at = two_grazers(&game);
    const hp = game.mobs.hp[0];
    const from = mob_at - engine_fixed.from_px(.{ 40, 0 });
    game.shots.spawn(.fire_ball, .player, from, rightward, 10);
    for (0..EntityShots.specs.get(.fire_ball).speeds.len) |_| shot.step(game.make_scene());
    try t.expectEqual(hp - 10, game.mobs.hp[0]);
    try t.expectEqual(hp, game.mobs.hp[1]);
    try t.expectEqual(@as(usize, 0), game.shots.n);
}

test "shots: a mob's shot hurts the player, not while the player is spared" {
    var game = Game.init_plain();
    const up = EntityShots.specs.get(.fire_ball).up;
    const from = game.player.feet_middle() - engine_fixed.from_px(.{ 20, up });
    const health = game.vitals.health;
    game.vitals.hurt_cool = 60_000;
    game.shots.spawn(.fire_ball, .mob, from, rightward, 20);
    for (0..12) |_| shot.step(game.make_scene());
    try t.expectEqual(health, game.vitals.health);
    try t.expectEqual(@as(usize, 1), game.shots.n);

    game.vitals.hurt_cool = 0;
    game.shots.n = 0;
    game.shots.spawn(.fire_ball, .mob, from, rightward, 20);
    for (0..12) |_| shot.step(game.make_scene());
    try t.expectEqual(health - 20, game.vitals.health);
    try t.expectEqual(@as(usize, 0), game.shots.n);
}

test "shots: fuzz, a live shot's bodies hit and its pierce left always sum to its kind's pierce" {
    var game = Game.init_plain();
    var prng = std.Random.DefaultPrng.init(0x5407);
    const random = prng.random();
    const around = game.player.feet_middle();
    for (0..game.mobs.n) |mob| {
        test_util.still(&game, mob);
        const dx = random.intRangeAtMost(i32, -60 * one, 60 * one);
        const dy = random.intRangeAtMost(i32, -40 * one, 40 * one);
        game.mobs.pos[mob] = around + engine_fixed.Vec{ dx, dy };
    }

    const kinds = std.enums.values(EntityShots.Kind);
    for (0..400) |tick| {
        if (tick % 3 == 0) {
            const way = engine_fixed.turn_of(random.float(f32) * std.math.tau);
            const dx = random.intRangeAtMost(i32, -20 * one, 20 * one);
            const at = around + engine_fixed.Vec{ dx, -10 * one };
            const kind = kinds[random.uintLessThan(usize, kinds.len)];
            game.shots.spawn(kind, .player, at, way, 10);
        }
        shot.step(game.make_scene());
        for (0..game.shots.n) |i| {
            const spec = EntityShots.specs.get(game.shots.kind[i]);
            if (spec.cloud or spec.home.len > 0) continue;
            const bodies = game.shots.struck[i].count();
            try t.expectEqual(spec.pierce, bodies + game.shots.pierce[i]);
        }
    }
}

test "shots: a wall beside the crescent's line lets it pass, a wall on the line stops it" {
    var game = Game.init_plain();
    game.solid = @splat(false);
    game.progress.gone = .full;
    game.mobs.n = 0;
    const tile = engine_shader_layout.tile_px;
    const row = 20;
    const ground_y = row * tile + tile / 2;
    const up = EntityShots.specs.get(.moon).up;
    const above = overworld.tile_index(.{ 10 * tile, (row - 1) * tile });
    const start = engine_fixed.from_px(.{ 7 * tile, ground_y - up });
    game.solid[above] = true;
    game.shots.spawn(.moon, .player, start, rightward, 10);
    for (0..40) |_| shot.step(game.make_scene());
    try t.expectEqual(@as(usize, 1), game.shots.n);

    game.solid[overworld.tile_index(.{ 10 * tile, row * tile })] = true;
    game.shots.n = 0;
    game.shots.spawn(.moon, .player, start, rightward, 10);
    for (0..40) |_| shot.step(game.make_scene());
    try t.expectEqual(@as(usize, 0), game.shots.n);
}
