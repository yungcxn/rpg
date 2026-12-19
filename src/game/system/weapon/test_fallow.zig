//! tests: Fallow: poison in its cuts, the hook's drag

const EntityStatus = @import("../../entity/Status.zig");
const Game = @import("../../Game.zig");
const entity_mob = @import("../../entity/mob.zig");
const fallow = @import("fallow.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_class = @import("../../fight/class.zig");
const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const test_util = @import("../test_util.zig");
const fight_weapon_fallow = @import("../../fight/weapon/fallow.zig");

const t = std.testing;

fn poisoned(game: *const Game) u3 {
    return game.statuses.stacks(EntityStatus.Carrier.mob(0), .poison);
}

fn cut_once(game: *Game) void {
    _ = test_util.mob_target(game, 20);
    game.step(test_util.press(.attack));
    for (0..60) |_| game.step(.empty);
}

test "fallow: a landed cut poisons up to its level: level 1 one stack, level 2 two" {
    var game = Game.init_plain();
    game.player.weapon = .fallow;
    game.mobs.hp[0] = 2000;
    cut_once(&game);
    try t.expectEqual(1, poisoned(&game));
    cut_once(&game);
    try t.expectEqual(1, poisoned(&game));
    game.skilltree.set_blade_level(.fallow, 2);
    cut_once(&game);
    try t.expectEqual(2, poisoned(&game));
}

test "fallow: a cut spurts poison out of the body, more a level, most away from the player" {
    var last: usize = 0;
    for (1..4) |level| for ([_]entity_mob.Kind{ .grazer, .crab }) |kind| {
        var game = Game.init_plain();
        _ = test_util.mob_target(&game, 20);
        game.mobs.kind[0] = kind;
        game.skilltree.set_blade_level(.fallow, @intCast(level));
        const blow = test_util.blow(0, engine_fixed.to_float(game.player.feet_middle()));
        game.runs.fallow.cut(test_util.context(&game), blow);
        const drops = game.parts.count(.poison_spurt);
        if (kind == .crab) {
            try t.expectEqual(0, drops);
            continue;
        }
        try t.expect(drops > last);
        last = drops;
        var toward_away: i32 = 0;
        for (0..game.parts.n) |i| if (game.parts.kind[i] == .poison_spurt) {
            try t.expect(game.parts.vz[i] > 0);
            toward_away += game.parts.vx[i];
        };
        try t.expect(toward_away > 0);
    };
}

test "fallow: the hook drags a staggered mob its px toward the player" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 30);
    game.player.weapon = .fallow;
    game.player.move = .light3;
    const feet = engine_fixed.to_float(game.player.feet_middle());
    try t.expect(game.mobs.stagger(0, engine_fixed.from_floats(feet)));
    const before = @abs(engine_fixed.to_float(game.mobs.middle(0))[0] - feet[0]);
    game.runs.fallow.cut(test_util.context(&game), test_util.blow(0, .{ 0, 0 }));
    for (0..@import("../../entity/Mobs.zig").stagger_ticks) |_| game.step(.empty);
    const gap = game.mobs.middle(0)[0] - game.player.feet_middle()[0];
    const after = @abs(engine_fixed.float_of(gap));
    const hook = engine_fixed.float_of(fallow.hook);
    try t.expect(before - after > hook - 2 and before - after < hook + 2);
}

test "fallow: the heavy dashes the player through a mob, cutting it once" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 24);
    game.player.weapon = .fallow;
    game.mobs.hp[0] = 2000;
    const start_x = engine_fixed.to_float(game.player.pos)[0];
    game.step(test_util.press(.heavy));
    for (0..80) |_| game.step(.empty);
    const dashed = engine_fixed.to_float(game.player.pos)[0];
    try t.expectApproxEqAbs(start_x + fight_weapon_fallow.dash_px, dashed, 1);
    try t.expectEqual(2000 - fight_class.spec(.fallow, .heavy).damage, game.mobs.hp[0]);
    try t.expectEqual(1, poisoned(&game));
}

test "fallow: the charged spin reaps at its start and each later turn, a turn and px more a level" {
    for ([_]u32{ 3, 4, 5 }, [_]f32{ 80, 100, 120 }, 1..) |want, spin_px, level| {
        var game = Game.init_plain();
        game.player.weapon = .fallow;
        game.skilltree.set_blade_level(.fallow, @intCast(level));
        for (0..fight_combat.charge_full + 2) |_| game.step(test_util.press(.heavy));
        var reaps: u32 = 0;
        for (0..100) |_| {
            game.step(.empty);
            if (game.sounds.contains(.fallow_reap)) reaps += 1;
        }
        try t.expectEqual(.charged, game.player.move);
        try t.expectEqual(want, reaps);
        const spec = game.player.spec();
        const ticks: f32 = @floatFromInt(spec.active);
        const spun = engine_fixed.float_of(spec.step * @as(i32, spec.active));
        try t.expectApproxEqAbs(spin_px, spun, ticks / engine_fixed.one);
    }
}

test "fallow: at level 3 one heavy press dashes there and straight back, cutting twice" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 24);
    game.player.weapon = .fallow;
    game.skilltree.set_blade_level(.fallow, 3);
    game.mobs.hp[0] = 2000;
    const start_x = engine_fixed.to_float(game.player.pos)[0];
    game.step(test_util.press(.heavy));
    var went: f32 = 0;
    for (0..120) |_| {
        game.step(.empty);
        went = @max(went, engine_fixed.to_float(game.player.pos)[0] - start_x);
    }
    try t.expectApproxEqAbs(fight_weapon_fallow.dash_px, went, 1);
    try t.expectApproxEqAbs(start_x, engine_fixed.to_float(game.player.pos)[0], 1);
    try t.expectEqual(2, poisoned(&game));
}
