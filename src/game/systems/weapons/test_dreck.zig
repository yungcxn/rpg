//! tests: Dreck: gunk on its cuts, the stuck twist

const EntitiesStatus = @import("../../entities/Status.zig");
const Game = @import("../../Game.zig");
const fight_classes = @import("../../fight/classes.zig");
const std = @import("std");
const test_util = @import("../test_util.zig");
const overworld = @import("../../overworld.zig");
const fight_weapons_dreck = @import("../../fight/weapons/dreck.zig");

const t = std.testing;

fn gunked(game: *const Game) u3 {
    return game.statuses.stacks(EntitiesStatus.Carrier.mob(0), .gunk);
}

test "dreck: a stab gunks by chance, never past the level; many stabs gunk at least once" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 12);
    game.player.weapon = .dreck;
    game.player.move = .light1;
    var cuts: u32 = 0;
    for (0..40) |k| {
        game.tick = @intCast(k * 13);
        game.runs.dreck.cut(test_util.context(&game), test_util.blow(0, .{ 0, 0 }));
        cuts += gunked(&game);
        try t.expect(gunked(&game) <= 1);
        _ = game.statuses.spend(EntitiesStatus.Carrier.mob(0));
    }
    try t.expect(cuts >= 3 and cuts <= 16);
}

test "dreck: the rip out of the twist fills the gunk to the max, none on the immune kite" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 12);
    game.player.weapon = .dreck;
    game.player.move = .rip;
    game.runs.dreck.cut(test_util.context(&game), test_util.blow(0, .{ 0, 0 }));
    try t.expectEqual(1, gunked(&game));
    game.mobs.kind[0] = .kite;
    _ = game.statuses.spend(EntitiesStatus.Carrier.mob(0));
    game.runs.dreck.cut(test_util.context(&game), test_util.blow(0, .{ 0, 0 }));
    try t.expectEqual(0, gunked(&game));
}

test "dreck: the twist sticks in a struck mob, a heavy press rips it out for +2 damage" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 12);
    game.player.weapon = .dreck;
    game.mobs.hp[0] = 2000;
    game.step(test_util.press(.heavy));
    const twist = fight_classes.spec(.dreck, .heavy);
    for (0..twist.windup + twist.active + 10) |_| game.step(.empty);
    try t.expectEqual(.heavy, game.player.move);
    try t.expect(game.player.stuck_in(twist));
    const at = game.mobs.middle(0);
    for (0..10) |_| game.step(.empty);
    try t.expectEqual(at, game.mobs.middle(0));
    game.step(test_util.press(.heavy));
    try t.expectEqual(.rip, game.player.move);
    for (0..30) |_| game.step(.empty);
    const rip = fight_classes.spec(.dreck, .rip);
    try t.expectEqual(2000 - twist.damage - rip.damage, game.mobs.hp[0]);
}

test "dreck: a twist left alone slips out after its window" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 12);
    game.player.weapon = .dreck;
    game.mobs.hp[0] = 2000;
    game.step(test_util.press(.heavy));
    const twist = fight_classes.spec(.dreck, .heavy);
    var ticks: u32 = 0;
    while (game.player.mode == .attack and ticks < 200) : (ticks += 1) game.step(.empty);
    try t.expect(game.player.mode != .attack);
    try t.expect(ticks > twist.total() + fight_weapons_dreck.rip_window);
    try t.expectEqual(2000 - twist.damage, game.mobs.hp[0]);
}

test "gunk: a gunked mob's lunge misfires, stalls and hurts itself by the stacks it held" {
    var game = Game.init_plain();
    const carrier = EntitiesStatus.Carrier.mob(0);
    for (0..2) |_| game.statuses.add(carrier, .gunk, 1, 3);
    const hp = game.mobs.hp[0];
    const health = game.vitals.health;
    const home = overworld.baked.mob_homes[0];
    game.player.place(.{ home[0] + 24, home[1] - 14 });
    game.player.dir = .left;
    for (0..200) |_| {
        try t.expect(game.mobs.state[0] != .lunge);
        if (game.statuses.stacks(carrier, .gunk) < 2) break;
        game.step(.empty);
    }
    try t.expectEqual(.recover, game.mobs.state[0]);
    try t.expectEqual(1, game.statuses.stacks(carrier, .gunk));
    const harm: f32 = @floatFromInt(test_util.grazer.attack(0).harm);
    try t.expectEqual(hp - @as(u16, @intFromFloat(@round(harm * 0.75))), game.mobs.hp[0]);
    try t.expect(game.sounds.contains(.gunk_misfire));
    for (0..60) |_| game.step(.empty);
    try t.expectEqual(health, game.vitals.health);
}
