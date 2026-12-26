//! the lurch: who it meets, how far they go, what stays on the ground

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../../Game.zig");
const entity_mob = @import("../../../entity/mob.zig");
const test_util = @import("../../test_util.zig");
const fight_form_zombie = @import("../../../fight/form/zombie.zig");

const t = std.testing;
const lurch = fight_form_zombie.lurch;

// him on open ground, one foe of `kind` standing `dx` px to his right
fn against(kind: entity_mob.Kind, dx: i32, level: u3) Game {
    var game = Game.init_plain();
    const spot = fixed.px(game.player.feet_middle());
    test_util.arena(&game, &.{.{ spot[0] + dx, spot[1] }}, &.{kind});
    game.player.form = .zombie;
    game.skilltree.owned.setPresent(.scariness_2, level >= 2);
    game.skilltree.owned.setPresent(.scariness_3, level >= 3);
    game.player.dir = .right;
    const at = game.mobs.feet(0);
    game.mobs.pos[0] += game.player.feet_middle() + fixed.from_px(.{ dx, 0 }) - at;
    test_util.still(&game, 0);
    return game;
}

fn falls(game: *Game) void {
    game.step(.initMany(&.{ .right, .roll }));
    while (game.player.mode == .roll) game.step(.empty);
}

test "who stands where he falls is struck once and thrown the way he fell" {
    var game = against(.crab, 34, 1);
    const before = game.mobs.hp[0];
    const stood = game.mobs.feet(0)[0];
    falls(&game);
    try t.expectEqual(before - lurch.harm[0], game.mobs.hp[0]);
    try t.expect(game.mobs.feet(0)[0] > stood + 12 * fixed.one);
    var blots: usize = 0;
    for (&game.lurch.marks) |*mark| blots += @intFromBool(mark.move == .blot and mark.age < 999);
    try t.expectEqual(1, blots);
}

test "behind him and out of his reach nobody is met" {
    for ([_]i32{ -30, 90 }) |dx| {
        var game = against(.crab, dx, 1);
        const before = game.mobs.hp[0];
        falls(&game);
        try t.expectEqual(before, game.mobs.hp[0]);
    }
}

test "a big foe holds its ground until his body's last level" {
    var went: [2]i32 = undefined;
    for (&went, [_]u3{ 1, 3 }) |*far, level| {
        var game = against(.ogre, 36, level);
        const stood = game.mobs.feet(0)[0];
        falls(&game);
        far.* = game.mobs.feet(0)[0] - stood;
    }
    try t.expect(went[1] > went[0] + 10 * fixed.one);
}

test "he lies before a big foe that holds its ground, and gets up on the side he came from" {
    for ([_]u3{ 1, 2 }) |level| {
        var game = against(.ogre, 36, level);
        falls(&game);
        try t.expect(game.player.feet_middle()[0] < game.mobs.feet(0)[0] - 8 * fixed.one);
        // the next one goes its whole way again
        game.mobs.pos[0][0] += fixed.from_px(.{ 200, 0 })[0];
        const from = game.player.pos[0];
        falls(&game);
        try t.expect(game.player.pos[0] - from > 30 * fixed.one);
    }
}

test "the blot is on the ground of the foe, its picture holds how high it is" {
    var game = against(.ogre, 36, 1);
    falls(&game);
    const ground = fixed.px(.{ 0, game.mobs.foot_y(0) })[1];
    for (&game.lurch.marks) |*mark| if (mark.move == .blot and mark.age < 999) {
        return t.expectEqual(ground, mark.at[1]);
    };
    return error.TestUnexpectedResult;
}

test "he lands on turf and it is torn, the furrow is gone in a while" {
    var game = Game.init_plain();
    game.player.form = .zombie;
    falls(&game);
    const torn = for (&game.lurch.marks) |*mark| {
        if (mark.move == .furrow1 and mark.frame() != null) break mark;
    } else return error.TestUnexpectedResult;
    for (0..90) |_| game.step(.empty);
    try t.expectEqual(null, torn.frame());
}

test "a blow in the lurch takes its hearts and stops nothing" {
    var game = Game.init_plain();
    game.player.form = .zombie;
    game.step(.initMany(&.{ .right, .roll }));
    for (0..25) |_| game.step(.empty);
    const before = game.vitals.health;
    const scene = game.make_scene();
    const hurt = @import("../../fight/hurt.zig");
    try t.expect(hurt.allowed(scene));
    hurt.take(scene, 20, game.player.feet_middle() + fixed.from_px(.{ 20, 0 }));
    try t.expect(game.vitals.health < before);
    game.step(.empty);
    try t.expectEqual(.roll, game.player.mode);
    try t.expect(!game.player.flinching());
}
