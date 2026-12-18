//! the hit numbers' tick and their one way in: the hp a mob lost, by its source

const FxNumbers = @import("../../fx/Numbers.zig");
const engine_fixed = @import("engine:fixed.zig");
const Scene = @import("../Scene.zig");

pub fn step(scene: Scene) void {
    scene.numbers.step();
    for (&scene.numbers.chains) |*chain| {
        if (!FxNumbers.just_ended(chain.*)) continue;
        chain.at = engine_fixed.to_float(scene.mobs.middle(chain.mob));
    }
}

/// mob i lost `hp` to `source`, a blow pushing it along `away` (a way `one` long or zero)
pub fn lost(
    scene: Scene,
    i: usize,
    source: FxNumbers.Source,
    hp: u16,
    away: engine_fixed.Vec,
) void {
    const middle = scene.mobs.middle(i);
    const style = FxNumbers.style_of(i, engine_fixed.to_float(scene.mobs.home[i]));
    const foot_dy = engine_fixed.float_of(scene.mobs.foot_y(i) - middle[1]);
    const shown = engine_fixed.to_float(middle);
    scene.numbers.add(@intCast(i), style, source, hp, shown, engine_fixed.to_float(away), foot_dy);
}

test "a blow and a burn reach a mob's numbers with the hp they took" {
    const std = @import("std");
    const t = std.testing;
    const Game = @import("../../Game.zig");
    const EntityStatus = @import("../../entity/Status.zig");
    const test_util = @import("../test_util.zig");
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 26);
    const full = game.mobs.hp[0];
    game.step(test_util.press(.attack));
    for (0..test_util.light1.chain_from) |_| game.step(.empty);
    const blown = full - game.mobs.hp[0];
    try t.expect(blown > 0);
    const style = FxNumbers.style_of(0, engine_fixed.to_float(game.mobs.home[0]));
    var shown: u16 = 0;
    for (game.numbers.chains) |chain| {
        if (chain.mob == 0 and chain.source == .blow) shown += chain.total;
    }
    for (game.numbers.pops) |pop| {
        if (pop.age < FxNumbers.pop_ticks) shown += pop.amount;
    }
    try t.expectEqual(blown, shown);
    try t.expectEqual(style == .shrapnel, game.numbers.pops[0].amount == blown);

    const before = game.mobs.hp[0];
    game.statuses.add(EntityStatus.Carrier.mob(0), .burn, 60, 3);
    for (0..20) |_| game.step(.empty);
    var burnt: u16 = 0;
    for (game.numbers.chains) |chain| {
        if (chain.mob == 0 and chain.source == .burn) burnt += chain.total;
    }
    try t.expect(burnt > 0);
    try t.expectEqual(before - game.mobs.hp[0], burnt);
}
