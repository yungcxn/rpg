//! tests: Hedge wall, the brambles a honing finisher raises

const Game = @import("../../Game.zig");
const Hedgecutter = @import("Hedgecutter.zig");
const prop = @import("../../art/prop.zig");
const layout = @import("engine:shader/layout.zig");
const tile_grid = @import("engine:tile/grid.zig");
const std = @import("std");
const fixed = @import("engine:fixed.zig");
const test_util = @import("../test_util.zig");
const mob_turn = @import("../fight/mob_turn.zig");
const game_overworld = @import("../../overworld.zig");

const t = std.testing;

// Hedgecutter's light chain swung at the dummy, pressed every other tick
fn chain_at_dummy(blade: u2) Game {
    var game = Game.init_plain();
    game.mobs.n = 0;
    game.skilltree.set_blade_level(.hedgecutter, blade);
    const dummy = game_overworld.built.dummy;
    game.player.place(fixed.from_floats(.{ dummy[0] - 18, dummy[1] }));
    game.player.dir = .right;
    for (0..240) |k| {
        game.step(if (k % 2 == 0) test_util.press(.attack) else .empty);
        if (game.runs.hedgecutter.holding()) break;
    }
    return game;
}

test "hedge wall: a whole Hedgecutter chain lays brambles across the swing, only with the node" {
    const game = chain_at_dummy(3);
    try t.expect(game.runs.hedgecutter.holding());
    const wall = game.runs.hedgecutter.walls.items[oldest_standing(&game.runs.hedgecutter)];
    try t.expectEqual(wall.at[0][0], wall.at[2][0]);
    try t.expectEqual(wall.at[0][1] + 2, wall.at[2][1]);
    const laid = wall.up.count() + wall.waiting.count();
    try t.expect(laid >= 1 and laid <= Hedgecutter.tiles);
    try t.expect(!chain_at_dummy(2).runs.hedgecutter.holding());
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
        mob_turn.step(game.make_scene(), closed, &game.runs.flag.crew.men, &game.runs.flag.hoods);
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
