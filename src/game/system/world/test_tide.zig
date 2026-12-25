//! tests: the tide closes and opens tiles, the depth he wades in, the flood that drowns him

const std = @import("std");
const Game = @import("../../Game.zig");
const Drowning = @import("../../player/Drowning.zig");
const Dummy = @import("../../entity/Dummy.zig");
const Mobs = @import("../../entity/Mobs.zig");
const entity_mob = @import("../../entity/mob.zig");
const Wet = @import("../../overworld/Wet.zig");
const shore = @import("../../overworld/shore.zig");
const game_overworld = @import("../../overworld.zig");
const world_grid = @import("../../world/grid.zig");
const tide = @import("tide.zig");
const blink = @import("../../view/blink.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const water = @import("engine:shader/water.zig");

const t = std.testing;
const land = layout.Floor.land;
const low_water = 0.5;
const full_moon = 0.5;

fn stand_on(game: *Game, tile: usize) void {
    const middle = Mobs.tile_mid(.{
        @intCast(tile % world_grid.w),
        @intCast(tile / world_grid.w),
    });
    game.player.place(game.player.pos + middle - game.player.feet_middle());
}

fn tile_of(game: *const Game) usize {
    return game_overworld.tile_index(fixed.px(game.player.feet_middle()));
}

// an open tile about `high`, open sand all round it
pub fn bank(high: u8) usize {
    const grids = game_overworld.grids;
    for (world_grid.w..grids.high.len - world_grid.w) |i| {
        for ([_]usize{ i, i - 1, i + 1, i - world_grid.w, i + world_grid.w }) |at| {
            if (grids.solid.isSet(at) or grids.shallow.isSet(at)) break;
            if (@abs(@as(i32, grids.high[at]) - high) > 4) break;
        } else return i;
    }
    unreachable;
}

fn at_low_water() Game {
    var game = Game.init_plain();
    game.mobs.quiet = true;
    game.counters.set_tide(low_water);
    return game;
}

test "whatever way the sea moved, the closed tiles are those a whole recount closes" {
    const grids = game_overworld.grids;
    var solid = grids.solid;
    var line: u8 = 0;
    var rng = std.Random.DefaultPrng.init(12);
    for (0..60) |round| {
        const steps: i32 = if (round % 20 == 19) 0 else rng.random().intRangeAtMost(i32, -40, 320);
        tide.close(&solid, &line, steps * Wet.step);
        for (grids.high, 0..) |high, i| {
            try t.expectEqual(grids.solid.isSet(i) or high < line, solid.isSet(i));
        }
    }
}

test "a new game starts with the flooded tiles closed" {
    var game = Game.init_plain();
    const before = game.solid;
    game.step(.empty);
    try t.expectEqual(before, game.solid);
}

test "nothing that stands on the land or wakes there is reached by the highest flood" {
    const built = &game_overworld.built;
    const high = &game_overworld.grids.high;
    for (built.obj_pos) |pos| try t.expect(high[game_overworld.tile_index(pos)] >= shore.top);
    const foot = game_overworld.tile_index(built.dummy + Dummy.foot_tile);
    try t.expect(high[foot] >= shore.top);
    try t.expect(high[game_overworld.tile_index(built.spawn)] >= shore.top);
    for (built.interactable_pos) |pos| {
        try t.expect(high[game_overworld.tile_index(pos)] >= shore.top);
    }
}

test "no puddle lies where the tide comes" {
    for (game_overworld.built.puddle_pos) |pos| {
        const tile = game_overworld.tile_index(.{ @intFromFloat(pos[0]), @intFromFloat(pos[1]) });
        try t.expect(game_overworld.grids.high[tile] >= shore.top);
    }
}

test "in a closed tile he can walk out of it or the water takes him" {
    const grids = game_overworld.grids;
    for (grids.high, 0..) |high, i| {
        if (high == land or grids.solid.isSet(i)) continue;
        // the tide closes the last open tile round it
        var last = high;
        for ([_]usize{ i - 1, i + 1, i - world_grid.w, i + world_grid.w }) |beside| {
            if (!grids.solid.isSet(beside)) last = @max(last, grids.high[beside]);
        }
        if (last >= shore.top - tide.deep_from) continue;
        const wet = Wet.sea_at(last + 1 + tide.deep_from);
        const corner: @Vector(2, i32) = .{
            @intCast(i % world_grid.w * layout.tile_px),
            @intCast(i / world_grid.w * layout.tile_px),
        };
        const takes = for (0..layout.tile_px * layout.tile_px) |px| {
            const at = corner + @Vector(2, i32){
                @intCast(px % layout.tile_px),
                @intCast(px / layout.tile_px),
            };
            if (wet.depth(at) > tide.deep_from * Wet.step) break true;
        } else false;
        if (!takes) std.debug.print("held at {} {}\n", .{ i % world_grid.w, i / world_grid.w });
        try t.expect(takes);
    }
}

test "the quay stays dry on top, the flood stands at its foot" {
    const grids = game_overworld.grids;
    const lip = 830;
    const x = 380;
    try t.expectEqual(land, grids.high[lip * world_grid.w + x]);
    const under = grids.floor[(lip + 3) * world_grid.w + x];
    try t.expect(under != @as(u32, @bitCast(layout.Floor.dry)));
}

test "no flood climbs over the top the bake marks" {
    var game = Game.init_plain();
    game.counters.set_tide(0);
    game.counters.set_moon(full_moon);
    try t.expect(Wet.level(&game.counters) < shore.top);
}

test "the depth he wades in is the one the water is drawn by" {
    const floor = &game_overworld.grids.floor;
    const wet = Wet.sea_at(140);
    for (floor, 0..) |corners, i| {
        if (corners == @as(u32, @bitCast(layout.Floor.dry)) or i % 7 != 0) continue;
        const px: [2]usize = .{ i % layout.tile_px, i / 7 % layout.tile_px };
        const at: @Vector(2, i32) = .{
            @intCast(i % world_grid.w * layout.tile_px + px[0]),
            @intCast(i / world_grid.w * layout.tile_px + px[1]),
        };
        const drawn = 140 - water.ground(corners, @floatFromInt(px[0]), @floatFromInt(px[1]));
        const waded = @as(f32, @floatFromInt(wet.depth(at))) / Wet.step;
        try t.expectApproxEqAbs(drawn, waded, 0.001);
    }
}

test "light water slows him on a bank, low water does not; a creek is waded at any tide" {
    var game = at_low_water();
    const sand = bank(100);
    stand_on(&game, sand);
    game.step(.empty);
    try t.expect(!tide.slows(game.make_scene()));
    // 60 at low water, the common flood 142: a quarter turn stands half way
    game.counters.set_moon(0);
    game.counters.set_tide(0.13);
    game.step(.empty);
    try t.expect(tide.slows(game.make_scene()));

    const creek = game_overworld.grids.shallow.next_set(0).?;
    game.counters.set_tide(low_water);
    stand_on(&game, creek);
    try t.expect(tide.slows(game.make_scene()));
}

fn drown(game: *Game) !void {
    for (0..Drowning.whole_ticks + 2) |_| {
        game.step(.initMany(&.{ .attack, .roll, .left }));
        if (game.drowning == null) return;
    }
    return error.NeverCameUp;
}

test "the flood holds him, drowns him and gives him back where he last stood dry, a little poorer" {
    var game = at_low_water();
    for (0..5) |_| game.step(.empty);
    const dry = tile_of(&game);
    try t.expectEqual(dry, game.dry);
    stand_on(&game, bank(80));
    for (0..5) |_| game.step(.empty);
    try t.expect(game.drowning == null and game.dry == dry);
    const life = game.vitals.health;

    game.counters.set_tide(0);
    game.step(.empty);
    try t.expect(game.drowning != null);
    const held = fixed.px(game.player.pos);
    while (game.drowning.?.ticks <= Drowning.comes_up) {
        try t.expectEqual(held, fixed.px(game.player.pos));
        try t.expectEqual(life, game.vitals.health);
        game.step(.initMany(&.{ .attack, .roll, .left }));
    }
    try t.expectEqual(dry, tile_of(&game));
    try drown(&game);

    try t.expectEqual(dry, tile_of(&game));
    try t.expect(game.vitals.health < life and game.vitals.health > 0);
    for (0..30) |_| {
        game.step(.empty);
        try t.expect(game.drowning == null);
    }
    try t.expectEqual(@as(f32, 0), game.juice.focus.strength);
    try t.expectEqual((@import("../../fx/Focus.zig"){}).clear, game.juice.focus.clear);
}

test "he is seen till he goes under and again once he stands dry" {
    var game = at_low_water();
    stand_on(&game, bank(80));
    game.counters.set_tide(0);
    game.step(.empty);
    var was_under = false;
    while (game.drowning) |now| {
        try t.expectEqual(now.is_under(), blink.off(&game));
        was_under = was_under or now.is_under();
        game.step(.empty);
    }
    try t.expect(was_under);
}

test "a press he made just before the flood took him is lost" {
    var game = at_low_water();
    stand_on(&game, bank(80));
    game.step(.empty);
    game.step(.initMany(&.{.attack}));
    game.step(.empty);
    game.step(.initMany(&.{.roll}));
    try t.expect(game.player.mode == .attack and game.player.buffered == .roll);
    game.counters.set_tide(0);
    for (0..Drowning.whole_ticks) |_| {
        game.step(.empty);
        try t.expect(game.player.mode == .idle);
    }
}

test "the ground he comes back to is never half a rail, a wall's side or the shore" {
    const grids = game_overworld.grids;
    var game = at_low_water();
    var rng = std.Random.DefaultPrng.init(7);
    for (0..4000) |_| {
        const tile = rng.random().uintLessThan(usize, grids.high.len);
        if (tile % world_grid.w == 0 or tile % world_grid.w == world_grid.w - 1) continue;
        stand_on(&game, tile);
        tide.remember(game.make_scene(), &game.dry);
        for ([_]usize{ game.dry - 1, game.dry, game.dry + 1 }) |at| {
            try t.expect(!game.solid.isSet(at) and grids.high[at] == land);
        }
    }
}

test "at his last life the flood leaves him that" {
    var game = at_low_water();
    stand_on(&game, bank(80));
    game.step(.empty);
    game.vitals.health = 1;
    game.counters.set_tide(0);
    game.step(.empty);
    try t.expect(game.drowning != null);
    try drown(&game);
    try t.expectEqual(1, game.vitals.health);
}

test "a tide that rises by itself takes him, no jump needed" {
    var game = at_low_water();
    const sand = bank(80);
    stand_on(&game, sand);
    // the level grows from 60 to 142 over half a turn: over 110 after about two thirds of it
    game.counters.set_moon(0);
    game.counters.set_tide(0.76);
    game.step(.empty);
    try t.expect(game.drowning == null);
    for (0..1200) |_| {
        game.step(.empty);
        if (game.drowning != null) return;
    }
    return error.NeverTaken;
}

fn put_mob(game: *Game, i: usize, kind: entity_mob.Kind, tile: usize) void {
    const at = Mobs.tile_mid(.{ @intCast(tile % world_grid.w), @intCast(tile / world_grid.w) });
    game.mobs.kind[i] = kind;
    game.mobs.join_tables(i);
    game.mobs.pos[i] += at - game.mobs.feet(i);
    game.mobs.home[i] = game.mobs.pos[i];
}

// he stays by the mob: brought back to dry land he would leave it asleep
fn step_beside(game: *Game, tile: usize) void {
    game.drowning = null;
    stand_on(game, tile);
    game.step(.empty);
}

test "every kind the flood catches is held, goes under with a splash and is beaten for good" {
    for (std.enums.values(entity_mob.Kind)) |kind| {
        var game = at_low_water();
        const sand = bank(80);
        stand_on(&game, sand);
        put_mob(&game, 0, kind, sand);
        game.step(.empty);
        try t.expect(game.mobs.alive(0) and game.mobs.flood[0] == 0);

        put_mob(&game, 0, kind, sand);
        game.counters.set_tide(0);
        game.step(.empty);
        const held = game.mobs.pos[0];
        for (1..Drowning.held_ticks) |_| {
            step_beside(&game, sand);
            try t.expect(game.mobs.alive(0) and !game.mobs.drowned(0));
            try t.expectEqual(held, game.mobs.pos[0]);
        }
        step_beside(&game, sand);
        try t.expect(!game.mobs.alive(0) and game.mobs.drowned(0));
        for (0..30) |_| {
            step_beside(&game, sand);
            try t.expect(!game.mobs.alive(0) and game.mobs.drowned(0));
        }
        game.mobs.rest(0);
        try t.expect(game.mobs.alive(0) and !game.mobs.drowned(0) and game.mobs.flood[0] == 0);
    }
}

test "a foe on the flat at low water, or dry at the flood, is left alone" {
    var game = at_low_water();
    const sand = bank(80);
    stand_on(&game, sand);
    put_mob(&game, 0, .grazer, sand);
    for (0..60) |_| game.step(.empty);
    try t.expect(game.mobs.alive(0) and game.mobs.flood[0] == 0);
    put_mob(&game, 0, .grazer, game.dry);
    stand_on(&game, game.dry);
    game.counters.set_tide(0);
    for (0..60) |_| game.step(.empty);
    try t.expect(game.mobs.alive(0) and game.mobs.flood[0] == 0);
}
