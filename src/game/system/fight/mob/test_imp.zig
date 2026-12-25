//! tests: the imps in play: one fire among three, back at the thrower it goes off in his hands

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const Loose = @import("../../../entity/Loose.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_imp = @import("../../../entity/mob/imp.zig");
const fight_mob_imp = @import("imp.zig");
const fight_hit = @import("../hit.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

const kinds = [_]entity_mob.Kind{ .imp, .imp, .imp };

// so many of them awake, the player beside them
fn room(comptime n: usize) Game {
    var game = Game.init_plain();
    const home = game_overworld.built.mob_homes[0];
    const homes = [_][2]i32{
        home, .{ home[0] + 60, home[1] }, .{ home[0] + 30, home[1] + 50 },
    };
    test_util.arena(&game, homes[0..n], kinds[0..n]);
    game.solid = .empty;
    test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(.{ -80, 10 }));
    for (0..n) |i| game.mobs.state[i] = .chase;
    return game;
}

fn holder(game: *const Game) ?usize {
    for (0..game.mobs.n) |i| if (entity_mob_imp.holds_fire(&game.mobs, i)) return i;
    return null;
}

fn flying(game: *const Game) usize {
    var n: usize = 0;
    for (game.loose.kind[0..game.loose.n]) |kind| {
        n += @intFromBool(kind == .passed or kind == .hurled or kind == .sent or kind == .coal);
    }
    return n;
}

fn fires(game: *const Game) usize {
    var n = flying(game);
    for (0..game.mobs.n) |i| n += @intFromBool(entity_mob_imp.holds_fire(&game.mobs, i));
    return n;
}

fn step(game: *Game) void {
    game.vitals.health = 100;
    game.step(.empty);
}

fn until_held(game: *Game) !usize {
    for (0..400) |_| {
        if (holder(game)) |i| return i;
        step(game);
    }
    return error.NeverLit;
}

fn blow(game: *Game, i: usize) void {
    fight_hit.mob_blow(game.make_scene(), i, 30, game.player.feet_middle(), 1);
}

// cuts every thrown fire back before it is on the player: how often one took until it went off
fn cuts(game: *Game) !usize {
    var n: usize = 0;
    const before = game.mobs.shield[0].cracks;
    for (0..1500) |_| {
        for (0..game.loose.n) |k| {
            const near = game.loose.age[k] >= Loose.life.get(.hurled) - 9;
            if (game.loose.kind[k] != .hurled or !near) continue;
            if (game.loose.look[k] == 0) n = 0;
            const at = fixed.px(game.loose.at[k]);
            fight_mob_imp.cut_back(game.make_scene(), .{ at[0] - 8, at[1] - 24, 16, 20 });
            n += 1;
        }
        step(game);
        try t.expect(fires(game) <= 1);
        if (!game.mobs.alive(0) or game.mobs.shield[0].cracks > before) return n;
    }
    return error.NeverBurst;
}

test "three play with one fire: never two, never none for long, and it comes at the player" {
    var game = room(kinds.len);
    var none: usize = 0;
    var thrown: usize = 0;
    var passed: usize = 0;
    for (0..3000) |_| {
        step(&game);
        const n = fires(&game);
        try t.expect(n <= 1);
        none = if (n == 0) none + 1 else 0;
        try t.expect(none <= 2 * entity_mob_imp.light_ticks);
        for (game.loose.kind[0..game.loose.n], game.loose.age[0..game.loose.n]) |kind, age| {
            if (age != 1) continue;
            thrown += @intFromBool(kind == .hurled);
            passed += @intFromBool(kind == .passed);
        }
    }
    try t.expect(thrown > 5 and passed > 5);
    for (game.mobs.shield[0..3]) |shield| try t.expectEqual(0, shield.cracks);
}

test "blows on the one with the fire: three times and all are hot, one ends and all end" {
    var game = room(kinds.len);
    for (1..4) |cracks| {
        const i = try until_held(&game);
        for (0..kinds.len) |j| if (j != i) blow(&game, j);
        for (game.mobs.shield[0..3]) |shield| try t.expectEqual(cracks - 1, shield.cracks);
        blow(&game, i);
        for (game.mobs.shield[0..3]) |shield| try t.expectEqual(cracks, shield.cracks);
        for (0..60) |_| {
            step(&game);
            try t.expect(fires(&game) <= 1);
        }
    }
    blow(&game, try until_held(&game));
    for (0..3) |_| step(&game);
    for (0..kinds.len) |i| try t.expect(!game.mobs.alive(i));
    for (0..Loose.life.get(.scorch)) |_| step(&game);
    try t.expectEqual(0, flying(&game));
}

test "cut back it is batted off once a crack, then goes off; hot it ends them" {
    var game = room(kinds.len);
    for ([_]usize{ 1, 2, 3, 1 }) |wanted| try t.expectEqual(wanted, try cuts(&game));
    for (0..2) |_| step(&game);
    for (0..kinds.len) |i| try t.expect(!game.mobs.alive(i));
}

test "who stands still is burnt by it, a lone one plays the whole game too" {
    var game = room(1);
    for (0..400) |_| {
        step(&game);
        if (game.statuses.stacks(.player, .burn) > 0) break;
    } else return error.NeverBurnt;
    for (0..4) |_| {
        blow(&game, try until_held(&game));
        step(&game);
    }
    try t.expect(!game.mobs.alive(0));
}

test "set alight by the player an empty one has a fire of his own" {
    var game = room(kinds.len);
    const first = try until_held(&game);
    const other = (first + 1) % kinds.len;
    try t.expect(entity_mob_imp.can_catch(&game.mobs, other));
    try t.expect(game.statuses.inflict(other, .burn, 1, 1));
    step(&game);
    try t.expect(entity_mob_imp.holds_fire(&game.mobs, other));
    try t.expectEqual(2, fires(&game));
}
