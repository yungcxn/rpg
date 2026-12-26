//! tests: the gunslinger in play: his shots, one off a wall, one sent home, the open coat, his end

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const Loose = @import("../../../entity/Loose.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const entity_mob_gunslinger = @import("../../../entity/mob/gunslinger.zig");
const fight_mob_gunslinger = @import("gunslinger.zig");
const fight_hit = @import("../hit.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

const rounds = entity_mob_gunslinger.rounds;

// him awake, the player so many px beside him
fn room(off: i32) Game {
    var game = Game.init_plain();
    test_util.arena(&game, &.{game_overworld.built.mob_homes[0]}, &.{.gunslinger});
    game.solid = .empty;
    test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(.{ off, 0 }));
    game.mobs.state[0] = .chase;
    return game;
}

fn step(game: *Game) void {
    game.vitals.health = 100;
    game.step(.empty);
}

fn thing(game: *const Game, kind: Loose.Kind) ?usize {
    return std.mem.findScalar(Loose.Kind, game.loose.kind[0..game.loose.n], kind);
}

fn until_shot(game: *Game) !usize {
    for (0..600) |_| {
        step(game);
        if (thing(game, .slug)) |k| return k;
    }
    return error.NeverShot;
}

fn blade_at(game: *const Game, k: usize) [4]i32 {
    const high: i32 = @intFromFloat(fight_mob_gunslinger.high_of(&game.loose, k, .slug));
    const at = fixed.px(game.loose.at[k]);
    return .{ at[0] - 6, at[1] - high - 6, 12, 12 };
}

test "who stands still is hit, far off or in his arms" {
    for ([_]i32{ 110, 60, 24, -90 }) |off| {
        var game = room(off);
        _ = try until_shot(&game);
        var hurts: u32 = 0;
        for (0..80) |_| {
            game.step(.empty);
            if (game.vitals.health < 100) hurts += 1;
            game.vitals.health = 100;
        }
        try t.expect(hurts >= 1);
    }
}

test "a shot sent home puts three pipes out and gunks a gun: the next pull is no shot" {
    var game = room(110);
    const k = try until_shot(&game);
    for (0..8) |_| step(&game);
    fight_mob_gunslinger.cut_back(game.make_scene(), blade_at(&game, k));
    try t.expectEqual(.slug_sent, game.loose.kind[k]);
    for (0..60) |_| {
        step(&game);
        if (entity_mob_gunslinger.does(&game.mobs, 0, .jolted)) break;
    }
    try t.expect(entity_mob_gunslinger.does(&game.mobs, 0, .jolted));
    const left = entity_mob_gunslinger.lit(&game.mobs, 0);
    try t.expect(left <= rounds - 4);
    try t.expectEqual(1, game.statuses.stacks(.mob(0), .gunk));
    game.loose.n = 0;
    for (0..200) |_| {
        step(&game);
        if (entity_mob_gunslinger.lit(&game.mobs, 0) < left) break;
    }
    try t.expectEqual(0, game.statuses.stacks(.mob(0), .gunk));
    try t.expectEqual(null, thing(&game, .slug));
}

test "no shot gets through the shovel's hill, and it leaves no wall behind" {
    var game = room(110);
    const free = game.solid;
    _ = try until_shot(&game);
    const at = game.mobs.feet(0) + fixed.from_px(.{ 60, 0 });
    game.shots.mound = .{ .at = at, .wide = 25, .deep = 15 };
    const whole = game.vitals.health;
    for (0..80) |_| {
        game.step(.empty);
        try t.expectEqual(whole, game.vitals.health);
    }
    try t.expectEqualDeep(free, game.solid);
}

test "a shot flies off a wall twice, back into him it is as good as sent" {
    var game = room(110);
    const from = fixed.px(game.mobs.feet(0));
    const tile = [2]i32{ @divFloor(from[0] + 72, 16), @divFloor(from[1], 16) };
    const k = try until_shot(&game);
    for ([_]i32{ -1, 0, 1 }) |down| game.solid.set(Mobs.tile_index(.{ tile[0], tile[1] + down }));
    const way = game.loose.step[k][0];
    for (0..40) |_| {
        step(&game);
        if (game.loose.n == 0 or game.loose.step[0][0] == -way) break;
    }
    try t.expectEqual(-way, game.loose.step[0][0]);
    for (0..60) |_| {
        step(&game);
        if (game.statuses.stacks(.mob(0), .gunk) > 0) return;
    }
    return error.NeverHome;
}

test "three cuts into the open coat, then any blow: his hat, his eye and a gun are left" {
    var game = room(110);
    for (0..3) |_| {
        for (0..900) |_| {
            step(&game);
            if (entity_mob_gunslinger.does(&game.mobs, 0, .loads)) break;
        }
        const from = game.mobs.middle(0) + fixed.from_px(.{ 20, 0 });
        fight_hit.mob_blow(game.make_scene(), 0, 30, from, 1);
    }
    try t.expect(game.mobs.shield[0].hot() and game.mobs.alive(0));
    fight_hit.mob_blow(game.make_scene(), 0, 1, game.player.feet_middle(), 1);
    try t.expect(!game.mobs.alive(0));
    for (0..fight_mob_gunslinger.End.bursts + 1) |_| step(&game);
    for ([_]Loose.Kind{ .hat, .eye, .iron }) |kind| try t.expect(thing(&game, kind) != null);
}
