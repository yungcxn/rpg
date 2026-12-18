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

fn two_grazers(game: *Game) @Vector(2, f32) {
    const mob_at = test_util.mob_target(game, 70);
    game.mobs.n = 2;
    game.mobs.kind[1] = game.mobs.kind[0];
    game.mobs.hp[1] = game.mobs.hp[0];
    test_util.still(game, 1);
    game.mobs.pos[1] = game.mobs.pos[0] + engine_fixed.from_px(.{ 24, 0 });
    return mob_at;
}

test "shots: the moon slash passes two mobs, hits each once and slows them" {
    var game = Game.init_plain();
    const mob_at = two_grazers(&game);
    const hp = game.mobs.hp[0];
    game.shots.spawn(.moon, .player, .{ mob_at[0] - 40, mob_at[1] }, .{ 1, 0 }, 10);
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
    game.shots.spawn(.mist, .player, engine_fixed.to_float(game.mobs.middle(1)), .{ 1, 0 }, 0);
    shot.step(game.make_scene());
    try t.expect(!game.sounds.contains(.mist_hiss));

    game.shots.spawn(.mist, .player, mob_at, .{ 1, 0 }, 0);
    shot.step(game.make_scene());
    try t.expect(game.sounds.contains(.mist_hiss));
    try t.expectEqual(1, game.statuses.stacks(.mob(0), .slow));
}

test "shots: a fireball stops at the first mob" {
    var game = Game.init_plain();
    const mob_at = two_grazers(&game);
    const hp = game.mobs.hp[0];
    game.shots.spawn(.fire_ball, .player, .{ mob_at[0] - 40, mob_at[1] }, .{ 1, 0 }, 10);
    for (0..EntityShots.specs.get(.fire_ball).speeds.len) |_| shot.step(game.make_scene());
    try t.expectEqual(hp - 10, game.mobs.hp[0]);
    try t.expectEqual(hp, game.mobs.hp[1]);
    try t.expectEqual(@as(usize, 0), game.shots.n);
}

test "shots: a mob's shot hurts the player, not while the player is spared" {
    var game = Game.init_plain();
    const feet = engine_fixed.to_float(game.player.feet_middle());
    const up = EntityShots.specs.get(.fire_ball).up;
    const health = game.vitals.health;
    game.vitals.hurt_cool = 60_000;
    game.shots.spawn(.fire_ball, .mob, .{ feet[0] - 20, feet[1] - up }, .{ 1, 0 }, 20);
    for (0..12) |_| shot.step(game.make_scene());
    try t.expectEqual(health, game.vitals.health);
    try t.expectEqual(@as(usize, 1), game.shots.n);

    game.vitals.hurt_cool = 0;
    game.shots.n = 0;
    game.shots.spawn(.fire_ball, .mob, .{ feet[0] - 20, feet[1] - up }, .{ 1, 0 }, 20);
    for (0..12) |_| shot.step(game.make_scene());
    try t.expectEqual(health - 20, game.vitals.health);
    try t.expectEqual(@as(usize, 0), game.shots.n);
}

test "shots: fuzz, a live shot's bodies hit and its pierce left always sum to its kind's pierce" {
    var game = Game.init_plain();
    var prng = std.Random.DefaultPrng.init(0x5407);
    const random = prng.random();
    const around = engine_fixed.to_float(game.player.feet_middle());
    for (0..game.mobs.n) |mob| {
        test_util.still(&game, mob);
        const dx = random.float(f32) * 120 - 60;
        const dy = random.float(f32) * 80 - 40;
        game.mobs.pos[mob] = engine_fixed.from_floats(.{ around[0] + dx, around[1] + dy });
    }

    const kinds = std.enums.values(EntityShots.Kind);
    for (0..400) |tick| {
        if (tick % 3 == 0) {
            const angle = random.float(f32) * std.math.tau;
            const at = @Vector(2, f32){ around[0] + random.float(f32) * 40 - 20, around[1] - 10 };
            const kind = kinds[random.uintLessThan(usize, kinds.len)];
            game.shots.spawn(kind, .player, at, .{ @cos(angle), @sin(angle) }, 10);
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
    game.solid[above] = true;
    game.shots.spawn(.moon, .player, .{ 7 * tile, ground_y - up }, .{ 1, 0 }, 10);
    for (0..40) |_| shot.step(game.make_scene());
    try t.expectEqual(@as(usize, 1), game.shots.n);

    game.solid[overworld.tile_index(.{ 10 * tile, row * tile })] = true;
    game.shots.n = 0;
    game.shots.spawn(.moon, .player, .{ 7 * tile, ground_y - up }, .{ 1, 0 }, 10);
    for (0..40) |_| shot.step(game.make_scene());
    try t.expectEqual(@as(usize, 0), game.shots.n);
}
