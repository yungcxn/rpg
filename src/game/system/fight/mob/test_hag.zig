//! tests: the hag in play: his facing turns her to stone, his back brings her, the claw, her end

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const Loose = @import("../../../entity/Loose.zig");
const entity_mob_hag = @import("../../../entity/mob/hag.zig");
const input_control = @import("../../../input/control.zig");
const fight_hit = @import("../hit.zig");
const fight_mob_hag = @import("hag.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

// the player `off` px from her, facing `dir`
fn field(off: [2]i32, dir: SheetStrip.Dir) Game {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.hag});
    game.solid = .empty;
    game.mobs.state[0] = .chase;
    test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(off));
    game.player.dir = dir;
    return game;
}

fn step(game: *Game, held: input_control.Actions) void {
    game.vitals.stamina = 100;
    game.step(held);
}

fn until(game: *Game, state: @TypeOf(game.mobs.state[0]), held: input_control.Actions) !void {
    for (0..900) |_| {
        if (game.mobs.state[0] == state) return;
        step(game, held);
    }
    return error.Never;
}

// longer than the tick a hit stop takes
fn turns(game: *Game, way: input_control.Actions) void {
    for (0..4) |_| step(game, way);
}

fn blow(game: *Game, damage: u16) bool {
    const from = game.mobs.middle(0) + fixed.from_px(.{ 0, 20 });
    return fight_hit.hit_mob(game.make_scene(), 0, .light, damage, 0, from, .clank);
}

const Dir = SheetStrip.Dir;

test "each way sees its own quarter, the line between two is seen from both, behind never" {
    for (std.enums.values(Dir)) |dir| {
        const way = dir.way();
        const aside = @Vector(2, i32){ -way[1], way[0] };
        const long: @Vector(2, i32) = @splat(1000);
        try t.expect(fight_mob_hag.sees(dir, way * long));
        try t.expect(fight_mob_hag.sees(dir, (way + aside) * long));
        try t.expect(fight_mob_hag.sees(dir, (way - aside) * long));
        try t.expect(!fight_mob_hag.sees(dir, aside * long));
        try t.expect(!fight_mob_hag.sees(dir, -way * long));
        try t.expect(!fight_mob_hag.sees(dir, .{ 0, 0 }));
    }
}

test "his back to her she comes from every side and claws him, slow, the cracks gone" {
    const sides = [_]struct { off: [2]i32, dir: Dir }{
        .{ .off = .{ -80, 0 }, .dir = .left },
        .{ .off = .{ 80, 0 }, .dir = .right },
        .{ .off = .{ 0, 70 }, .dir = .down },
        .{ .off = .{ 0, -70 }, .dir = .up },
        .{ .off = .{ 80, 0 }, .dir = .up },
    };
    for (sides) |side| {
        var game = field(side.off, side.dir);
        game.mobs.shield[0].crack();
        const whole = game.vitals.health;
        for (0..600) |_| {
            step(&game, .empty);
            if (game.vitals.health < whole) break;
        }
        try t.expect(game.vitals.health < whole);
        try t.expect(game.statuses.stacks(.player, .slow) > 0);
        try t.expectEqual(0, game.mobs.shield[0].cracks);
    }
}

test "his eyes on her she never moves, and who walks off for ever is clawed" {
    var game = field(.{ -80, 0 }, .right);
    const whole = game.vitals.health;
    step(&game, .empty);
    const stood = game.mobs.pos[0];
    for (0..600) |_| step(&game, .empty);
    try t.expectEqual(stood, game.mobs.pos[0]);
    try t.expectEqual(whole, game.vitals.health);
    for (0..1200) |_| {
        step(&game, .initOne(.left));
        if (game.vitals.health < whole) return;
    }
    return error.WalksForEver;
}

test "in her arms no turn of his is a crack: stone, whichever way he looks" {
    for (std.enums.values(Dir)) |dir| {
        var game = field(.{ -9, 4 }, dir);
        for (0..300) |_| step(&game, .empty);
        try t.expect(entity_mob_hag.stone(&game.mobs, 0) > 0);
        try t.expectEqual(0, game.mobs.shield[0].cracks);
    }
}

test "round while the claw is up, three times, round into the leap, a blow: she is in pieces" {
    var game = field(.{ -80, 0 }, .left);
    for (1..4) |cracks| {
        try until(&game, .windup, .empty);
        while (!entity_mob_hag.claw_up(&game.mobs, 0)) step(&game, .empty);
        turns(&game, .initOne(.right));
        for (0..6) |_| step(&game, .empty);
        try t.expectEqual(cracks, game.mobs.shield[0].cracks);
        try t.expect(!blow(&game, 50));
        turns(&game, .initOne(.left));
    }
    try until(&game, .lunge, .initMany(&.{ .left, .run }));
    turns(&game, .initOne(.right));
    for (0..12) |_| step(&game, .empty);
    try t.expect(entity_mob_hag.brittle(&game.mobs, 0));
    try t.expect(blow(&game, 1));
    for (0..12) |_| step(&game, .empty);
    const kinds = game.loose.kind[0..game.loose.n];
    for ([_]Loose.Kind{ .shard, .veil, .stub }) |kind|
        try t.expect(std.mem.findScalar(Loose.Kind, kinds, kind) != null);
}
