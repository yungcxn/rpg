//! tests: the wolves in play: the leap at the back, into the scarred one, his end, the werewolf

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_wolves = @import("../../../entity/mob/wolves.zig");
const fight_hit = @import("../hit.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

const kinds = [_]entity_mob.Kind{ .wolves, .wolves, .wolves };

// so many of them awake, the player beside them
fn field(comptime n: usize) Game {
    var game = Game.init_plain();
    const home = game_overworld.built.mob_homes[0];
    const homes = [_][2]i32{
        home, .{ home[0] + 40, home[1] }, .{ home[0] + 20, home[1] + 40 },
    };
    test_util.arena(&game, homes[0..n], kinds[0..n]);
    game.solid = .empty;
    test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(.{ -70, 0 }));
    game.player.dir = .right;
    for (0..n) |i| game.mobs.state[i] = .chase;
    return game;
}

fn step(game: *Game) void {
    game.vitals.health = 100;
    game.step(.empty);
}

fn leaper(game: *const Game) ?usize {
    for (1..game.mobs.n) |i| if (entity_mob_wolves.leaps(&game.mobs, i)) return i;
    return null;
}

fn until_crouch(game: *Game) !usize {
    for (0..1500) |_| {
        if (leaper(game)) |i| return i;
        step(game);
    }
    return error.NeverCalled;
}

// his line drawn straight: the wolf behind the player, the scarred one before him
fn line_up(game: *Game, i: usize, dir: SheetStrip.Dir) void {
    const player_at = game.player.feet_middle();
    const way = fixed.from_px(dir.way());
    const apart = if (way[0] != 0) fixed.sub(64) else fixed.sub(46);
    game.player.dir = dir;
    for ([_]usize{ 0, i }, [_]i32{ apart, -apart }) |j, off| {
        game.mobs.pos[j] += player_at + fixed.scale(way, off) - game.mobs.feet(j);
    }
}

test "who stands still is bitten in the back and poisoned; only the one behind him leaps" {
    var game = field(kinds.len);
    for (0..4) |_| {
        const i = try until_crouch(&game);
        const off = game.mobs.feet(i) - game.player.feet_middle();
        try t.expect(fixed.dot(off, game.player.dir.way()) < 0);
        while (entity_mob_wolves.leaps(&game.mobs, i)) step(&game);
    }
    try t.expect(game.statuses.stacks(.player, .poison) > 0);
    try t.expectEqual(0, game.mobs.shield[0].cracks);
}

test "he steps aside and it flies into its own, from every side; three times and he is hot" {
    for (std.enums.values(SheetStrip.Dir)) |dir| {
        var game = field(kinds.len);
        for (1..4) |cracks| {
            const i = try until_crouch(&game);
            line_up(&game, i, dir);
            while (game.mobs.state[i] == .windup) step(&game);
            // out of the way
            const aside: @Vector(2, i32) = if (dir.way()[0] != 0) .{ 0, 40 } else .{ 40, 0 };
            test_util.feet_at(&game, game.player.feet_middle() + fixed.from_px(aside));
            for (0..entity_mob_wolves.leap.active) |_| step(&game);
            try t.expectEqual(cracks, game.mobs.shield[0].cracks);
        }
        try t.expect(game.mobs.shield[0].hot());
    }
}

test "without him the rest run and are gone, struck on their way they fall" {
    for ([_]bool{ false, true }) |struck| {
        var game = field(kinds.len);
        step(&game);
        game.mobs.shield[0].heat();
        fight_hit.mob_blow(game.make_scene(), 0, 1, game.player.feet_middle(), 1);
        try t.expect(!game.mobs.alive(0));
        step(&game);
        for (1..3) |i| try t.expect(entity_mob_wolves.does(&game.mobs, i, .flees));
        if (struck) fight_hit.mob_blow(game.make_scene(), 1, 1, game.player.feet_middle(), 1);
        try t.expectEqual(!struck, game.mobs.alive(1));
        for (0..entity_mob_wolves.longest) |_| step(&game);
        for (1..3) |i| try t.expect(!game.mobs.alive(i));
    }
}

test "one alone has nobody to call: any blow ends him, he leaps himself" {
    var game = field(1);
    step(&game);
    step(&game);
    try t.expect(game.mobs.shield[0].hot());
    for (0..600) |_| {
        if (entity_mob_wolves.leaps(&game.mobs, 0)) return;
        step(&game);
    }
    return error.NeverLeapt;
}

test "the werewolf is one of them: none is after him, a fight ends as he turns into one" {
    var game = field(kinds.len);
    _ = try until_crouch(&game);
    game.player.form = .wolf;
    for (0..600) |tick| {
        game.step(.empty);
        for (0..3) |i| {
            const calm = game.mobs.state[i] == .patrol;
            // who is in the air comes down first
            try t.expect(calm or tick < 80);
        }
    }
}
