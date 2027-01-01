//! tests: the Colony's line in the running game: its keys, what falls and is taken, every end

const std = @import("std");
const Game = @import("../../Game.zig");
const fight_form_alien_colony = @import("../../fight/form/alien/colony.zig");
const input_control = @import("../../input/control.zig");
const game_overworld = @import("../../overworld.zig");
const Colony = @import("Colony.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;
const BeadLine = @import("../../fight/form/alien/BeadLine.zig");

// a foe `px` before him that takes a lot, `kinds` behind his sting
fn facing(level: u2, px: i32, kinds: []const BeadLine.Kind) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 1000;
    game.player.form = .alien;
    game.skilltree.set_blade_level(.colony, level);
    game.player.alien.held = .{ .set = .colony, .levels = game.skilltree.alien };
    for (kinds) |kind| _ = game.player.alien.colony.line.takes(kind, level);
    return game;
}

// this one alone goes first
fn sends(level: u2, px: i32, kind: BeadLine.Kind) Game {
    var game = facing(level, px, &.{kind});
    game.player.alien.colony.line.first_goes_last();
    return game;
}

// the foe is put back each tick: what is counted is the blow, not where it threw him
fn keeps(game: *Game, input: input_control.Actions, ticks: usize) void {
    const at = game.mobs.pos[0];
    // the hound has whom it brings in its teeth
    const brought = for (line_of(game).beads()) |bead| {
        if (bead.kind == .collie) break true;
    } else false;
    for (0..ticks) |_| {
        if (!brought) game.mobs.pos[0] = at;
        game.step(input);
    }
}
fn waits(game: *Game, ticks: usize) void {
    keeps(game, .empty, ticks);
}
fn hold(game: *Game, key: input_control.Action, ticks: usize) void {
    keeps(game, test_util.press(key), ticks);
}

fn lost(game: *const Game) u16 {
    return 1000 - game.mobs.hp[0];
}

fn line_of(game: *const Game) *const BeadLine {
    return &game.player.alien.colony.line;
}

fn out(game: *const Game) usize {
    var n: usize = 0;
    for (&game.runs.colony.trades) |*trade| n += @intFromBool(trade.live);
    return n;
}

fn lying(game: *const Game) usize {
    var n: usize = 0;
    for (&game.runs.colony.parts.all) |*part| n += @intFromBool(part.live);
    return n;
}

test "colony: every bead strikes at its light, comes home and is last in line, at each level" {
    for (std.enums.values(BeadLine.Kind)) |kind| for (1..4) |level| {
        errdefer std.debug.print("{t} at level {d}\n", .{ kind, level });
        var game = if (kind == .sting)
            facing(@intCast(level), 54, &.{.crab})
        else
            sends(@intCast(level), 54, kind);
        hold(&game, .attack, 1);
        waits(&game, 7);
        try t.expectEqual(0, lost(&game));
        try t.expectEqual(1, out(&game));
        try t.expectEqual(kind, line_of(&game).row[1].kind);
        waits(&game, 90);
        try t.expect(lost(&game) > 0);
        try t.expectEqual(0, out(&game));
        try t.expectEqual(2, line_of(&game).n);
    };
}

test "colony: a foe right before him is struck by every bead and by the line, either way" {
    for (std.enums.values(BeadLine.Kind)) |kind| for ([_]input_control.Action{
        .attack,
        .heavy,
    }) |key| for ([_]bool{ false, true }) |left| {
        errdefer std.debug.print("{t} {t} left {}\n", .{ kind, key, left });
        const px: i32 = if (left) -10 else 10;
        var game = if (kind == .sting) facing(2, px, &.{.crab}) else sends(2, px, kind);
        if (left) game.player.dir = .left;
        hold(&game, key, 1);
        waits(&game, 90);
        try t.expect(lost(&game) > 0);
        var whole = facing(2, px, &.{ .crab, .wolf });
        if (left) whole.player.dir = .left;
        hold(&whole, .heavy, 60);
        waits(&whole, 90);
        try t.expect(lost(&whole) > 0);
    };
}

test "colony: two lights send two beads, the line goes round" {
    var game = facing(2, 44, &.{ .grazer, .wolf });
    for ([_]BeadLine.Kind{ .sting, .grazer, .wolf, .sting }) |kind| {
        try t.expectEqual(kind, line_of(&game).row[0].kind);
        hold(&game, .attack, 1);
        waits(&game, 60);
    }
    try t.expectEqual(3, line_of(&game).n);
}

test "colony: light held the first works on, more than once struck; let go it comes home" {
    for (std.enums.values(BeadLine.Kind)) |kind| {
        errdefer std.debug.print("{t}\n", .{kind});
        var once = sends(3, 44, if (kind == .sting) .crab else kind);
        if (kind == .sting) once.player.alien.colony.line.first_goes_last();
        var held = once;
        hold(&once, .attack, 1);
        waits(&once, 199);
        hold(&held, .attack, 200);
        try t.expectEqual(fight_form_alien_colony.works, held.player.move);
        try t.expect(lost(&held) > lost(&once));
        waits(&held, 110);
        try t.expectEqual(0, out(&held));
        try t.expect(held.player.mode != .attack);
    }
}

test "colony: a heavy is its trade grown big, again for each other of its kind" {
    for (1..4) |level| {
        var light = sends(@intCast(level), 44, .crab);
        hold(&light, .attack, 1);
        waits(&light, 120);
        var alone = sends(@intCast(level), 44, .crab);
        hold(&alone, .heavy, 1);
        waits(&alone, 20);
        try t.expectEqual(.grow, alone.runs.colony.trades[1].phase);
        waits(&alone, 180);
        try t.expect(lost(&alone) > lost(&light));
        var twin = facing(@intCast(level), 44, &.{ .crab, .crab });
        twin.player.alien.colony.line.first_goes_last();
        hold(&twin, .heavy, 1);
        waits(&twin, 200);
        try t.expect(lost(&twin) > lost(&alone));
        try t.expectEqual(0, out(&twin));
        for (line_of(&twin).beads()) |bead| {
            try t.expect(!twin.runs.colony.swims.all[bead.id].inside);
        }
    }
}

test "colony: heavy held wakes the line, let go whole it strikes more than let go early" {
    const kinds = [_]BeadLine.Kind{ .crab, .kite, .wolf, .imp, .grazer, .skeleton };
    for (1..4) |level| {
        const room = BeadLine.holds[level - 1];
        var early = facing(@intCast(level), 40, kinds[0 .. room - 1]);
        var whole = early;
        hold(&early, .heavy, 16);
        const woken = early.runs.colony.woken;
        try t.expect(woken >= 1 and woken < room);
        waits(&early, 20);
        // as many as were awake are out or have gone last
        try t.expectEqual(woken, out(&early));
        hold(&whole, .heavy, 90);
        try t.expectEqual(room, whole.runs.colony.woken);
        waits(&whole, 200);
        waits(&early, 200);
        try t.expect(lost(&early) > 0);
        try t.expect(lost(&whole) > lost(&early));
        try t.expectEqual(0, out(&whole));
        // after all of them the line stands as before
        try t.expectEqual(BeadLine.Kind.sting, line_of(&whole).row[0].kind);
    }
}

test "colony: a felled light mob leaves its bead, he walks over it, the oldest falls out" {
    var game = facing(1, 44, &.{ .kite, .wolf });
    game.mobs.hp[0] = 1;
    for (0..8) |_| game.mobs.shield[0].crack();
    const fell = game.mobs.kind[0];
    for (0..30) |_| if (game.mobs.alive(0)) {
        hold(&game, .attack, 1);
        waits(&game, 40);
    };
    try t.expect(!game.mobs.alive(0));
    try t.expectEqual(1, lying(&game));
    const part = for (&game.runs.colony.parts.all) |*own| {
        if (own.live) break own.*;
    } else unreachable;
    try t.expectEqual(Colony.Parts.trade_of(fell).?, part.kind);
    // it waits for him however long
    for (0..2000) |_| game.step(.empty);
    try t.expectEqual(1, lying(&game));
    test_util.feet_at(&game, part.at);
    for (0..3) |_| game.step(.empty);
    try t.expectEqual(0, lying(&game));
    const line = line_of(&game);
    try t.expectEqual(3, line.n);
    try t.expectEqual(part.kind, line.row[2].kind);
    for (line.beads()) |bead| try t.expect(bead.kind != .kite);
}

test "colony: a bead in the grass outlives him and is still seen, whatever he holds then" {
    var game = facing(1, 44, &.{});
    const colony = &game.runs.colony;
    colony.parts.lay(.crab, game.mobs.feet(0));
    game.step(.empty);
    for ([_]bool{ true, false }) |lies| {
        if (!lies) colony.parts = .{};
        colony.reset(undefined);
        try t.expectEqual(lies, colony.awake);
        try t.expectEqual(@as(usize, @intFromBool(lies)), lying(&game));
    }
}

test "colony: a pack leaves one bead, its last one's" {
    var game = Game.init_plain();
    const home = game_overworld.built.mob_homes[0];
    test_util.arena(&game, &.{ home, .{ home[0] + 20, home[1] } }, &.{ .wolves, .wolves });
    try t.expectEqual(null, Colony.Parts.left_by(&game.mobs, 0));
    game.mobs.state[0] = .down;
    try t.expectEqual(BeadLine.Kind.wolf, Colony.Parts.left_by(&game.mobs, 1).?);
}

test "colony: struck before the throw the bead stays his first; after it, it goes on without him" {
    for ([_]bool{ false, true }) |thrown| {
        var game = facing(2, 44, &.{.wolf});
        hold(&game, .attack, 1);
        waits(&game, if (thrown) 12 else 2);
        game.player.reeled = 1;
        game.player.mode = .idle;
        waits(&game, 1);
        try t.expectEqual(@as(usize, @intFromBool(thrown)), out(&game));
        const first: BeadLine.Kind = if (thrown) .wolf else .sting;
        try t.expectEqual(first, line_of(&game).row[0].kind);
        waits(&game, 60);
        try t.expectEqual(0, out(&game));
    }
}

test "colony: in the middle of any trade he changes the weapon or the body: nothing stays behind" {
    for ([_]input_control.Action{ .attack, .heavy }) |key| for ([_]usize{ 1, 60 }) |held| {
        for ([_]bool{ false, true }) |back| {
            var game = facing(3, 44, &.{ .crab, .kite, .collie, .wolf });
            game.player.alien.colony.line.first_goes_last();
            const line = game.player.alien.colony.line;
            hold(&game, key, held);
            waits(&game, 24);
            if (back) game.player.form = .human else game.player.alien.held.set = .mantis;
            for (0..120) |_| game.step(.empty);
            try t.expectEqual(0, out(&game));
            try t.expectEqual(line.n, line_of(&game).n);
            try t.expectEqual(null, game.runs.colony.juggled);
            try t.expect(game.runs.colony.held.eql(.empty));
            try t.expect(!game.mobs.in_hand.isSet(0));
        }
    };
}

test "colony: what a burn, a fall or another finishes leaves no bead" {
    const fight_hit = @import("../fight/hit.zig");
    var struck = facing(2, 44, &.{.wolf});
    struck.mobs.hp[0] = 1;
    for (0..8) |_| struck.mobs.shield[0].crack();
    const scene = struck.make_scene();
    fight_hit.mob_blow(scene, 0, 50, struck.mobs.feet(0), 0);
    try t.expect(!struck.mobs.alive(0));
    for (0..60) |_| struck.step(.empty);
    try t.expectEqual(0, lying(&struck));
    // thrown up alive by the wind, it dies as it lands
    var thrown = sends(2, 54, .kite);
    hold(&thrown, .attack, 1);
    for (0..160) |_| {
        thrown.step(.empty);
        if (!thrown.runs.colony.gusted.isSet(0)) continue;
        // no bead meets it on its way home
        thrown.runs.colony.trades = @splat(.{});
        for (0..8) |_| thrown.mobs.shield[0].crack();
    }
    try t.expect(!thrown.mobs.alive(0));
    try t.expectEqual(0, lying(&thrown));
}

test "colony: the foe dies in the middle of each trade and nothing breaks" {
    for (std.enums.values(BeadLine.Kind)[1..]) |kind| for ([_]input_control.Action{
        .attack,
        .heavy,
    }) |key| {
        var game = sends(2, 44, kind);
        hold(&game, key, 1);
        waits(&game, if (key == .attack) 24 else 46);
        game.mobs.state[0] = .down;
        for (0..200) |_| game.step(.empty);
        try t.expectEqual(0, lying(&game));
        try t.expectEqual(0, out(&game));
    };
}
