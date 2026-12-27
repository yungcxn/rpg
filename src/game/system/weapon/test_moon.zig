//! tests: the Moon Sword's tides: in, out and over them, whom they slow, whom they strike

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const Status = @import("../../entity/Status.zig");
const entity_mob = @import("../../entity/mob.zig");
const test_util = @import("../test_util.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");

const t = std.testing;

// one mob `far` px ahead of him on open ground, his stone at `blade`
fn facing(game: *Game, kind: entity_mob.Kind, dir: SheetStrip.Dir, far: i32, blade: u8) void {
    game.* = Game.init_plain();
    game.solid = .empty;
    game.progress.gone = .full;
    test_util.arena(game, &.{.{ 476, 615 }}, &.{kind});
    test_util.still(game, 0);
    game.mobs.hp[0] = 1000;
    game.player.weapon = .moon;
    game.skilltree.set_blade_level(.moon, @intCast(blade));
    const way = dir.way() * @as(@Vector(2, i32), @splat(far));
    test_util.feet_at(game, game.mobs.feet(0) - fixed.from_px(way));
    game.player.dir = dir;
}

fn along(game: *const Game, dir: SheetStrip.Dir) i32 {
    const off = fixed.px(game.mobs.feet(0) - game.player.feet_middle());
    return @reduce(.Add, off * dir.way());
}

fn slowed(game: *const Game) u3 {
    return game.statuses.stacks(Status.Carrier.mob(0), .slow);
}

// a press as the move under way lets the next one in
fn chains(game: *Game, input: @TypeOf(test_util.press(.attack))) void {
    while (game.player.mode == .attack and
        game.player.mode_ticks < game.player.spec().chain_from) game.step(.empty);
    game.step(input);
}

test "moon: the ebb brings a small foe to him, a blow's length off; the flood takes it out again" {
    for ([_]SheetStrip.Dir{ .right, .left, .down, .up }) |dir| for (1..4) |blade| {
        errdefer std.debug.print("{t} {d}\n", .{ dir, blade });
        var game: Game = undefined;
        const far: i32 = if (dir == .right or dir == .left) 50 else 28;
        facing(&game, .imp, dir, far, @intCast(blade));
        game.step(test_util.press(.attack));
        for (0..45) |_| game.step(.empty);
        const near = along(&game, dir);
        try t.expect(near < far - 4 and near > 10);
        // up and down it is seen short: the stone itself reaches it
        if (far == 50) try t.expectEqual(1000, game.mobs.hp[0]);
        try t.expectEqual(0, slowed(&game));
    };
}

test "moon: whom the flood meets is slowed: not at level 1, once at 2, twice at 3" {
    for (1..4) |blade| {
        var game: Game = undefined;
        facing(&game, .imp, .right, 24, @intCast(blade));
        game.step(test_util.press(.attack));
        chains(&game, test_util.press(.attack));
        try t.expectEqual(.light2, game.player.move);
        const near = along(&game, .right);
        errdefer std.debug.print("{d}: {d} to {d}, {t}\n", .{
            blade, near, along(&game, .right), game.mobs.state[0],
        });
        for (0..40) |_| game.step(.empty);
        try t.expectEqual(@as(u3, @intCast(blade - 1)), slowed(&game));
        try t.expect(along(&game, .right) > near + 8);
    }
}

test "moon: the wave strikes past the stone: half as it meets them, the rest as it falls over" {
    for (1..4) |blade| {
        var game: Game = undefined;
        facing(&game, .crab, .right, 50, @intCast(blade));
        game.step(test_util.press(.heavy));
        var blows: usize = 0;
        var before = game.mobs.hp[0];
        for (0..110) |_| {
            game.step(.empty);
            blows += @intFromBool(game.mobs.hp[0] < before);
            before = game.mobs.hp[0];
        }
        try t.expectEqual(2, blows);
        try t.expect(1000 - before >= 30);
    }
}

test "moon: a big one stands: the tides leave it where it is, the wave strikes it once and whole" {
    var game: Game = undefined;
    facing(&game, test_util.big, .right, 66, 3);
    const stood = game.mobs.pos[0];
    game.step(test_util.press(.attack));
    for (0..40) |_| game.step(.empty);
    try t.expectEqual(stood, game.mobs.pos[0]);
    facing(&game, test_util.big, .right, 66, 3);
    game.step(test_util.press(.heavy));
    var blows: usize = 0;
    var before = game.mobs.hp[0];
    for (0..110) |_| {
        game.step(.empty);
        blows += @intFromBool(game.mobs.hp[0] < before);
        before = game.mobs.hp[0];
    }
    try t.expectEqual(1, blows);
}

test "moon: at level 3 the third light's wave comes home and brings them along" {
    var game: Game = undefined;
    facing(&game, .crab, .right, 24, 3);
    // out of the way of the first two
    const place = game.mobs.pos[0];
    game.mobs.pos[0] = place + fixed.from_px(.{ 0, 200 });
    game.step(test_util.press(.attack));
    chains(&game, test_util.press(.attack));
    chains(&game, test_util.press(.attack));
    try t.expectEqual(.light3, game.player.move);
    game.mobs.pos[0] = place;
    var farthest: i32 = 0;
    for (0..170) |_| {
        game.step(.empty);
        farthest = @max(farthest, along(&game, .right));
    }
    errdefer std.debug.print("{d} {d}, {t}\n", .{
        farthest, along(&game, .right), game.mobs.state[0],
    });
    try t.expect(farthest > 36);
    try t.expect(along(&game, .right) < farthest - 15);
}

test "moon: held, either key draws them in wash by wash; let go full, the wave goes off" {
    for ([_]bool{ true, false }) |heavy| for (1..4) |blade| {
        errdefer std.debug.print("heavy {} {d}\n", .{ heavy, blade });
        var game: Game = undefined;
        facing(&game, .crab, .right, 60, @intCast(blade));
        const held = test_util.press(if (heavy) .heavy else .attack);
        for (0..90) |_| game.step(held);
        try t.expect(along(&game, .right) < 50);
        const before = game.mobs.hp[0];
        game.step(.empty);
        const want: @TypeOf(game.player.move) = if (heavy) .charged else .channeled;
        try t.expectEqual(want, game.player.move);
        for (0..120) |_| game.step(.empty);
        try t.expect(game.mobs.hp[0] < before);
    };
}

// every word in turn as he presses `input`, held `held` ticks
fn hears(input: @TypeOf(test_util.press(.heavy)), held: usize, words: []const recipe.Id) !void {
    var game: Game = undefined;
    facing(&game, test_util.big, .right, 200, 3);
    var next: usize = 0;
    for (0..240) |tick| {
        game.step(if (tick < held) input else .empty);
        while (next < words.len and game.sounds.contains(words[next])) next += 1;
    }
    if (next == words.len) return;
    std.debug.print("never heard in its turn: {t}\n", .{words[next]});
    return error.TestUnexpectedResult;
}

test "moon: heard in its order: the air, the ground, the wave rolls, frost on it, its fall" {
    try hears(test_util.press(.heavy), 1, &.{
        .moon_cleaves_3, .moon_digs1_3, .moon_rolls3_3, .moon_frost1_3, .moon_breaks3_3,
    });
    try hears(test_util.press(.heavy), 90, &.{
        .moon_tow1_3, .moon_tow2_3, .moon_digs2_3, .moon_rolls4_3, .moon_frost2_3, .moon_breaks4_3,
    });
    try hears(test_util.press(.attack), 1, &.{ .moon_reaps_3, .moon_ebb1_3 });
    // the held light: its wave comes home
    try hears(test_util.press(.attack), 90, &.{
        .moon_ebb1_3, .moon_scoops_3, .moon_rolls2_3, .moon_breaks2_3, .moon_home_3,
    });
}
