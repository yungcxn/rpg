//! tests: every light lays more on the shovel, what it throws strikes, the hill throws and blocks

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const Shots = @import("../../entity/Shots.zig");
const fight_form_zombie_shovel = @import("../../fight/form/zombie/shovel.zig");
const game_overworld = @import("../../overworld.zig");
const world_ground = @import("../../world/ground.zig");
const input_control = @import("../../input/control.zig");
const Hill = @import("Shovel/Hill.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;
const plenty = 1000;

// a foe `px` before him that takes a lot, the shovel in his hands
fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = plenty;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.shovel, level);
    game.player.zombie.held.set = .shovel;
    game.step(.empty);
    return game;
}

// the foe is put back each tick: what is counted is the blow, not where it threw him
fn waits(game: *Game, ticks: usize) void {
    const at = game.mobs.pos[0];
    for (0..ticks) |_| {
        game.mobs.pos[0] = at;
        game.step(.empty);
    }
}

fn press(game: *Game, key: input_control.Action, ticks: usize) void {
    game.step(test_util.press(key));
    waits(game, ticks);
}

fn hold(game: *Game, key: input_control.Action, ticks: usize) void {
    for (0..ticks) |_| game.step(test_util.press(key));
}

// the hill he let go of, as it breaks out of the ground
fn risen(level: u2, px: i32) Game {
    var game = facing(level, px);
    hold(&game, .heavy, 60);
    for (0..40) |_| if (game.player.move != fight_form_zombie_shovel.drives) game.step(.empty);
    for (0..200) |_| if (standing(&game) == null) game.step(.empty);
    return game;
}

fn standing(game: *const Game) ?*const Hill {
    for (&game.runs.shovel.hills) |*hill| if (hill.mound() != null) return hill;
    return null;
}

test "light: earth, then bones, then a skull lie on it, and each strikes harder" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 30);
        var last: u16 = 0;
        for (1..4) |heap| {
            const before = game.mobs.hp[0];
            press(&game, .attack, 60);
            try t.expectEqual(@as(u2, @intCast(heap)), game.player.zombie.heap);
            const taken = before - game.mobs.hp[0];
            try t.expect(taken > last);
            last = taken;
        }
        press(&game, .attack, 60);
        try t.expectEqual(3, game.player.zombie.heap);
    }
}

test "heavy: the whole load flies, the more lay on it the more it does, then it is empty" {
    for (1..4) |level| {
        var lost: [2]u16 = undefined;
        for (&lost, [_]u2{ 1, 3 }) |*taken, heap| {
            var game = facing(@intCast(level), 70);
            game.player.zombie.heap = heap;
            press(&game, .heavy, fight_form_zombie_shovel.flings_at + 50);
            taken.* = plenty - game.mobs.hp[0];
            try t.expectEqual(0, game.player.zombie.heap);
        }
        try t.expect(lost[0] > 0 and lost[1] >= lost[0]);
    }
}

test "light held: he shovels on till he lets go, the last round whole" {
    var game = facing(2, 60);
    hold(&game, .attack, 100);
    try t.expectEqual(fight_form_zombie_shovel.hails, game.player.move);
    try t.expect(game.mobs.hp[0] < plenty);
    for (0..40) |_| game.step(.empty);
    try t.expectEqual(.idle, game.player.mode);
}

test "heavy held: whoever it passes is struck, let go it ends behind him" {
    var game = facing(3, 34);
    hold(&game, .heavy, 70);
    try t.expectEqual(fight_form_zombie_shovel.whirls, game.player.move);
    try t.expect(game.mobs.hp[0] < plenty);
    var last: u32 = 0;
    while (game.player.move == fight_form_zombie_shovel.whirls) {
        last = game.player.mode_ticks;
        game.step(.empty);
    }
    try t.expectEqual(fight_form_zombie_shovel.drives, game.player.move);
    try t.expect(fight_form_zombie_shovel.round_over(fight_form_zombie_shovel.whirls, last + 1));
}

test "the hill throws who stands there, then nobody gets through it, neither does he" {
    for (1..4) |level| {
        var game = risen(@intCast(level), 50);
        const hill = standing(&game).?;
        const before = game.mobs.hp[0];
        for (0..6) |_| game.step(.empty);
        try t.expect(game.mobs.hp[0] < before);
        const mound = hill.mound().?;
        game.mobs.pos[0] += mound.at - game.mobs.feet(0);
        const him = game.player.feet_middle();
        game.player.pos += mound.at - him - fixed.from_px(.{ mound.wide - 4, 0 });
        for (0..20) |_| game.step(.empty);
        try t.expect(!mound.holds(game.mobs.feet(0)));
        try t.expect(!mound.holds(game.player.feet_middle()));
    }
}

test "it stops every shot, theirs and his" {
    for ([_]Shots.Side{ .player, .mob }) |side| {
        var game = risen(3, 300);
        const mound = standing(&game).?.mound().?;
        const from = mound.at + fixed.from_px(.{ 60, -8 });
        const kind: Shots.Kind = .arrow;
        game.shots.spawn(kind, side, from, .{ -fixed.one, 0 }, 5);
        for (0..60) |_| {
            game.step(.empty);
            for (0..game.shots.n) |i| try t.expect(game.shots.pos[i][0] > mound.at[0]);
        }
    }
}

test "level by level: it sinks back, the ground heals, the next one may rise" {
    for (1..4) |level| {
        var game = risen(@intCast(level), 300);
        for (0..700) |_| game.step(.empty);
        for (&game.runs.shovel.hills) |*hill| try t.expect(!hill.live());
        try t.expectEqual(null, game.shots.mound);
    }
}

test "what he digs is of the ground the blade goes into: no lawn out of sand" {
    const surfaces = &game_overworld.grids.surface;
    // the blade goes in within three tiles of him
    const ahead = 4;
    for ([_]world_ground.Surface{ .grass, .sand }) |surface| {
        const tile = for (0..surfaces.len - ahead) |i| {
            const row = surfaces[i..][0..ahead];
            if (std.mem.allEqual(world_ground.Surface, row, surface)) {
                if (!game_overworld.grids.solid.isSet(i)) break i;
            }
        } else return error.NoSuchGround;
        var game = facing(1, 300);
        const at = game_overworld.tile_corner(tile);
        game.player.pos = fixed.from_floats(at) - game.player.feet_middle() + game.player.pos;
        press(&game, .attack, fight_form_zombie_shovel.lifts_at);
        try t.expectEqual(1, game.player.zombie.heap);
        try t.expectEqual(surface == .sand, game.player.zombie.heap_bare);
    }
}
