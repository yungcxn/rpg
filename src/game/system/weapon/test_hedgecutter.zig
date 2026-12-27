//! tests: The Whet, whom an edge goes through, the hedge the bright chop raises

const Game = @import("../../Game.zig");
const Hedgecutter = @import("Hedgecutter.zig");
const prop = @import("../../art/prop.zig");
const layout = @import("engine:shader/layout.zig");
const tile_grid = @import("engine:tile/grid.zig");
const std = @import("std");
const fixed = @import("engine:fixed.zig");
const test_util = @import("../test_util.zig");
const mob_turn = @import("../fight/mob_turn.zig");
const hurt = @import("../fight/hurt.zig");
const wield = @import("../../player/wield.zig");
const game_overworld = @import("../../overworld.zig");

const t = std.testing;

// lights pressed every other tick at the dummy until the draw cut has whetted the edge
fn whetted_at_dummy(blade: u2) !Game {
    var game = Game.init_plain();
    game.mobs.n = 0;
    game.skilltree.set_blade_level(.hedgecutter, blade);
    const dummy = game_overworld.built.dummy;
    game.player.place(fixed.from_floats(.{ dummy[0] - 18, dummy[1] }));
    game.player.dir = .right;
    for (0..200) |k| {
        game.step(if (k % 2 == 0) test_util.press(.attack) else .empty);
        if (!game.player.edge.bright()) continue;
        try t.expectEqual(.light3, game.player.move);
        // a press still waiting would swing on
        game.player.buffered = .none;
        return game;
    }
    return error.NeverWhetted;
}

fn rests(game: *Game) void {
    for (0..120) |_| game.step(.empty);
}

test "whet: the draw cut whets the edge, a chain of bright blows leaves it dull" {
    var game = try whetted_at_dummy(1);
    rests(&game);
    var bright: usize = 0;
    for (0..400) |k| {
        game.step(if (k % 2 == 0) test_util.press(.attack) else .empty);
        const move = game.player.events.started orelse continue;
        if (!wield.is_bright(move)) break;
        bright += 1;
    }
    try t.expectEqual(3, bright);
    try t.expect(!game.player.edge.bright());
}

test "whet: the draw cut throws no line of its own, the bright chain after it does" {
    for (1..4) |blade| {
        var game = try whetted_at_dummy(@intCast(blade));
        for (0..10) |_| game.step(.empty);
        try t.expectEqual(0, rays(&game));
        rests(&game);
        game.step(test_util.press(.attack));
        for (0..10) |_| game.step(.empty);
        try t.expectEqual(1, rays(&game));
    }
}

fn rays(game: *const Game) usize {
    var seen: usize = 0;
    for (game.runs.hedgecutter.marks.items) |mark| {
        seen += @intFromBool(mark.kind == .ray and mark.live());
    }
    return seen;
}

test "whet: a blow taken rusts the edge" {
    var game = try whetted_at_dummy(1);
    hurt.take(game.make_scene(), 10, game.player.feet_middle() + fixed.from_px(.{ 9, 0 }));
    try t.expect(!game.player.edge.bright());
}

// three grazers in a row before him, one light struck: how many were hurt
fn row_struck(blade: u2, bright: bool) usize {
    var game = Game.init_plain();
    game.skilltree.set_blade_level(.hedgecutter, blade);
    const homes = game_overworld.built.mob_homes[0..3];
    test_util.arena(&game, homes, &.{ .grazer, .grazer, .grazer });
    const feet = game.mobs.feet(0);
    for (0..3) |i| {
        const off = feet + fixed.from_px(.{ @as(i32, @intCast(i)) * 14, 0 });
        game.mobs.pos[i] += off - game.mobs.feet(i);
        game.mobs.hp[i] = 1000;
    }
    test_util.feet_at(&game, feet - fixed.from_px(.{ 20, 0 }));
    game.player.dir = .right;
    if (bright) game.player.edge.whet();
    game.step(test_util.press(.attack));
    for (0..14) |_| game.step(.empty);
    var struck: usize = 0;
    for (0..3) |i| struck += @intFromBool(game.mobs.hp[i] < 1000);
    return struck;
}

test "whet: a dull edge stops in the first body, a bright one goes through two, later all" {
    for (1..4) |blade| try t.expectEqual(1, row_struck(@intCast(blade), false));
    try t.expectEqual(2, row_struck(1, true));
    try t.expectEqual(3, row_struck(3, true));
}

test "whet: the light held is three strokes of the stone, let go it cuts bright" {
    var game = Game.init_plain();
    game.mobs.n = 0;
    for (0..64) |_| game.step(test_util.press(.attack));
    try t.expectEqual(.channel, game.player.move);
    try t.expect(game.player.edge.bright());
    game.step(.empty);
    try t.expectEqual(.channeled, game.player.move);
}

test "hedge wall: the bright chop lays brambles along the cut, only at the third level" {
    for ([_]u2{ 2, 3 }) |blade| {
        var game = try whetted_at_dummy(blade);
        rests(&game);
        game.step(test_util.press(.heavy));
        for (0..40) |_| game.step(.empty);
        const hedge = &game.runs.hedgecutter;
        try t.expectEqual(blade == 3, hedge.holding());
        if (blade < 3) continue;
        const wall = hedge.walls.items[oldest_standing(hedge)];
        try t.expectEqual(wall.at[0][1], wall.at[2][1]);
        try t.expectEqual(wall.at[0][0] + 2, wall.at[2][0]);
    }
}

fn oldest_standing(hedge: *const Hedgecutter) usize {
    for (hedge.walls.items, 0..) |wall, k| if (wall.stands()) return k;
    unreachable;
}

// one grazer and a wall of one bramble the tile right of its feet
fn grazer_by_wall(game: *Game) void {
    test_util.arena(game, game_overworld.built.mob_homes[0..1], &.{.grazer});
    game.mobs.hp[0] = 1000;
    const base = game.mobs.base_of(0);
    const at = [2]u16{
        @intCast(tile_grid.tile_of(base[0] + base[2]) + 1),
        @intCast(tile_grid.tile_of(base[1] + @divFloor(base[3], 2))),
    };
    var wall: Hedgecutter.Wall = .{ .age = 2 * Hedgecutter.rise_frame };
    wall.at[1] = at;
    wall.up.set(1);
    game.runs.hedgecutter.walls.items[0] = wall;
}

test "hedge wall: a mob cannot walk through, it snags once a wall for thorn damage" {
    var game = Game.init_plain();
    grazer_by_wall(&game);
    var held: [Hedgecutter.max * Hedgecutter.tiles]u32 = undefined;
    for (game.runs.hedgecutter.brambles(&game.solid, &held)) |tile| game.solid.set(tile);
    const wall_x = Hedgecutter.tile_box(game.runs.hedgecutter.walls.items[0].at[1])[0];
    for (0..40) |_| game.mobs.move(0, .{ fixed.one, 0 }, &game.solid);
    const base = game.mobs.base_of(0);
    try t.expect(base[0] + base[2] <= wall_x and base[0] + base[2] > wall_x - 1);
    game.sounds = .empty;
    game.runs.hedgecutter.after_mobs(test_util.context(&game));
    try t.expectEqual(@as(u16, 1000 - Hedgecutter.thorn_hp), game.mobs.hp[0]);
    try t.expect(game.sounds.contains(.thorn_snag));
    for (0..20) |_| game.runs.hedgecutter.after_mobs(test_util.context(&game));
    try t.expectEqual(@as(u16, 1000 - Hedgecutter.thorn_hp), game.mobs.hp[0]);
}

// whether a grazer after the player right of the wall's bramble ever stood on its tile
fn grazer_crosses(game: *Game, closed: []const u32) bool {
    const bramble = Hedgecutter.tile_box(game.runs.hedgecutter.walls.items[0].at[1]);
    const to = fixed.middle(bramble) + fixed.from_px(.{ 2 * layout.tile_px, 0 });
    test_util.feet_at(game, to);
    for (0..240) |_| {
        mob_turn.step(game.make_scene(), closed, &.{}, &.{}, &.{}, &.{});
        game.tick += 1;
        if (fixed.overlaps(bramble, game.mobs.base_of(0))) return true;
    }
    return false;
}

test "hedge wall: closed to a hunting mob, the walls themselves as they were after its turn" {
    var open = Game.init_plain();
    grazer_by_wall(&open);
    open.solid = .empty;
    var shut = open;
    var held: [Hedgecutter.max * Hedgecutter.tiles]u32 = undefined;
    const closed = shut.runs.hedgecutter.brambles(&shut.solid, &held);
    try t.expectEqual(@as(usize, 1), closed.len);
    try t.expect(grazer_crosses(&open, &.{}));
    try t.expect(!grazer_crosses(&shut, closed));
    try t.expectEqual(open.solid, shut.solid);
    shut.solid.set(closed[0]);
    try t.expectEqual(@as(usize, 0), shut.runs.hedgecutter.brambles(&shut.solid, &held).len);
}

test "hedge wall: a bramble on a mob waits, snagging it, and rises once the tile is clear" {
    var game = Game.init_plain();
    grazer_by_wall(&game);
    const base = game.mobs.base_of(0);
    var wall: Hedgecutter.Wall = .{ .age = 0 };
    wall.at[0] = .{
        @intCast(tile_grid.tile_of(base[0])),
        @intCast(tile_grid.tile_of(base[1])),
    };
    wall.waiting.set(0);
    game.runs.hedgecutter.walls.items[0] = wall;
    game.runs.hedgecutter.after_mobs(test_util.context(&game));
    try t.expect(!game.runs.hedgecutter.walls.items[0].up.isSet(0));
    try t.expectEqual(@as(u16, 1000 - Hedgecutter.thorn_hp), game.mobs.hp[0]);
    game.mobs.pos[0][1] += fixed.sub(3 * layout.tile_px);
    game.sounds = .empty;
    game.runs.hedgecutter.after_mobs(test_util.context(&game));
    const risen = game.runs.hedgecutter.walls.items[0].up.isSet(0);
    try t.expect(risen and game.sounds.contains(.hedge_rise));
    const look = Hedgecutter.cell(game.runs.hedgecutter.walls.items[0], 0) & ~flip_bit;
    try t.expectEqual(prop.things.hedge_rise[0], look);
}

const flip_bit: u32 = @bitCast(
    layout.Cell{ .tx = 0, .ty = 0, .present = false, .flip = true },
);

test "hedge wall: the player walks through the brambles" {
    var game = Game.init_plain();
    game.mobs.n = 0;
    const dummy = game_overworld.built.dummy;
    game.player.place(fixed.from_floats(.{ dummy[0] - 64, dummy[1] + 24 }));
    const feet = game.player.feet();
    var wall: Hedgecutter.Wall = .{ .age = 2 * Hedgecutter.rise_frame };
    wall.at[1] = .{
        @intCast(tile_grid.tile_of(feet[0] + feet[2]) + 1),
        @intCast(tile_grid.tile_of(feet[1])),
    };
    wall.up.set(1);
    game.runs.hedgecutter.walls.items[0] = wall;
    const beyond = Hedgecutter.tile_box(wall.at[1])[0] + layout.tile_px;
    for (0..60) |_| game.step(test_util.press(.right));
    try t.expect(game.player.feet()[0] > beyond);
}

test "hedge wall: the brambles dry, sag, stop holding at the stubs and are gone after 5 s" {
    var game = Game.init_plain();
    var wall: Hedgecutter.Wall = .{ .age = 0 };
    wall.at[1] = .{ 4, 4 };
    wall.up.set(1);
    game.runs.hedgecutter.walls.items[0] = wall;
    var heard_dry = false;
    for (0..Hedgecutter.ticks) |k| {
        game.sounds = .empty;
        game.runs.hedgecutter.after_mobs(test_util.context(&game));
        heard_dry = heard_dry or game.sounds.contains(.hedge_wither);
        const age = k + 1;
        try t.expectEqual(age < Hedgecutter.stubs_from, game.runs.hedgecutter.holding());
        const look = Hedgecutter.cell(game.runs.hedgecutter.walls.items[0], 1) & ~flip_bit;
        if (age == Hedgecutter.sag_from) try t.expectEqual(prop.things.hedge_sag, look);
    }
    try t.expect(heard_dry and !game.runs.hedgecutter.walls.items[0].stands());
}
