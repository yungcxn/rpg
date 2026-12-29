//! tests: his arm takes hold, climbs, is dragged, swung and beaten with, comes home by itself

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const Input = @import("../../input/control.zig").Actions;
const fight_form_zombie_arm = @import("../../fight/form/zombie/arm.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;
const plenty = 1000;

// a foe `px` before him that takes a lot, his arm in his hand
fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    return armed(game, level);
}

// and one more `off` from the first
fn with_other(level: u2, px: i32, off: @Vector(2, i32)) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    const kind = game.mobs.kind[0];
    const home = fixed.px(game.mobs.pos[0]);
    test_util.arena(&game, &.{ home, home + off }, &.{ kind, kind });
    for (0..2) |i| test_util.still(&game, i);
    return armed(game, level);
}

fn armed(begun: Game, level: u2) Game {
    var game = begun;
    game.mobs.hp[0] = plenty;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.arm, level);
    game.player.zombie.held.set = .arm;
    game.step(.empty);
    return game;
}

fn waits(game: *Game, input: Input, ticks: usize) void {
    for (0..ticks) |_| {
        // he lives through whatever they do meanwhile
        game.vitals.health = 200;
        game.step(input);
    }
}

fn grabs(game: *Game) !void {
    game.step(test_util.press(.attack));
    waits(game, .empty, 30);
    try t.expectEqual(.on_foe, game.player.zombie.arm.where);
}

// back in front of him, near enough for the next blow
fn stands_before(game: *Game, i: usize, px: f32) void {
    const at = fixed.to_float(game.player.feet_middle());
    const way = game.player.dir.way();
    const x = px * @as(f32, @floatFromInt(way[0]));
    const y = px * @as(f32, @floatFromInt(way[1]));
    game.mobs.pos[i] += fixed.from_floats(.{ at[0] + x, at[1] + y }) - game.mobs.feet(i);
}

test "arm: a miss keeps it in his hand, a grab leaves it on the foe, who is slower for it" {
    var far = facing(1, 90);
    far.step(test_util.press(.attack));
    waits(&far, .empty, 40);
    try t.expectEqual(.in_hand, far.player.zombie.arm.where);
    try t.expectEqual(plenty, far.mobs.hp[0]);

    var game = facing(1, 20);
    try grabs(&game);
    try t.expect(game.mobs.hp[0] < plenty);
    try t.expect(game.statuses.stacks(.mob(0), .slow) > 0);
}

test "arm: each further blow takes it a step higher, to the throat from the second level on" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = facing(level, 20);
        try grabs(&game);
        for (0..3) |nth| {
            stands_before(&game, 0, 14);
            const before = game.mobs.hp[0];
            game.step(test_util.press(.attack));
            waits(&game, .empty, 46);
            try t.expect(game.mobs.hp[0] < before);
            const most = fight_form_zombie_arm.climbs_most[level - 1];
            try t.expectEqual(@min(most, @as(u2, @intCast(nth + 1))), game.runs.arm.climbed);
        }
        try t.expectEqual(level > 1, game.runs.arm.hang > 1.9);
    }
}

test "arm: whom it had dies: it falls, walks home on its fingers and is in his hand again" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = facing(level, 20);
        try grabs(&game);
        game.mobs.hp[0] = 1;
        game.mobs.shield[0] = .{ .cracks = 3 };
        stands_before(&game, 0, 14);
        game.step(test_util.press(.attack));
        waits(&game, .empty, fight_form_zombie_arm.bumps_at + 12);
        try t.expectEqual(.away, game.player.zombie.arm.where);
        var ticks: usize = 0;
        while (game.player.zombie.arm.where == .away) : (ticks += 1) {
            try t.expect(ticks < 200);
            game.step(.empty);
        }
        try t.expectEqual(.in_hand, game.player.zombie.arm.where);
    }
}

test "arm: light held drags him after it, let go each level ends it its own way" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = facing(level, 20);
        try grabs(&game);
        stands_before(&game, 0, 18);
        const from = game.player.feet_middle();
        const looked = game.player.dir;
        var held = test_util.press(.attack);
        held.insert(.left);
        waits(&game, held, 12);
        var hold = Input.initOne(.attack);
        hold.insert(.left);
        waits(&game, hold, 90);
        try t.expectEqual(.dragged, game.player.zombie.arm.where);
        try t.expect(game.player.dir != looked);
        try t.expect(game.player.feet_middle()[0] < from[0]);
        const gap = fixed.to_float(game.mobs.feet(0) - game.player.feet_middle());
        try t.expect(gap[0] > 5 and gap[0] < 60);
        const before = game.mobs.hp[0];
        waits(&game, .empty, 90);
        try t.expect(game.mobs.hp[0] + 10 < before);
        try t.expect(game.runs.arm.on == null);
        if (level > 1) try t.expectEqual(.in_hand, game.player.zombie.arm.where);
    }
}

test "arm: swung round him it throws who stands about" {
    var game = with_other(2, 20, .{ -60, 0 });
    const other = 1;
    try grabs(&game);
    stands_before(&game, 0, 18);
    waits(&game, Input.initOne(.attack), 40);
    try t.expectEqual(.dragged, game.player.zombie.arm.where);
    const at = fixed.to_float(game.player.feet_middle());
    game.mobs.pos[other] += fixed.from_floats(.{ at[0], at[1] + 34 }) - game.mobs.feet(other);
    game.mobs.hp[other] = plenty;
    waits(&game, .empty, 60);
    try t.expect(game.mobs.hp[other] < plenty);
}

test "arm: heavy takes a small one up and down on who has the least life, harder from higher" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = with_other(level, 20, .{ 30, 0 });
        const other = 1;
        game.mobs.hp[other] = plenty / 2;
        game.step(test_util.press(.heavy));
        waits(&game, .empty, fight_form_zombie_arm.reach_ticks + 12);
        try t.expectEqual(fight_form_zombie_arm.smashes, game.player.move);
        try t.expectEqual(.in_hand, game.player.zombie.arm.where);
        waits(&game, .empty, 150);
        const by_ground = fight_form_zombie_arm.held_damage(level - 1, 0, true);
        try t.expect(plenty - game.mobs.hp[0] >= by_ground);
        errdefer std.debug.print("M level {d}: {d}\n", .{ level, game.mobs.hp[other] });
        const by_him = fight_form_zombie_arm.smash_damage(level - 1, 0);
        try t.expect(plenty / 2 - game.mobs.hp[other] >= by_him);
        try t.expect(game.runs.arm.on == null);
    }
}

test "arm: put away it is in his hand at once, whom it had is free" {
    var game = facing(2, 20);
    try grabs(&game);
    game.player.zombie.held.set = .sword;
    waits(&game, .empty, 2);
    try t.expectEqual(.in_hand, game.player.zombie.arm.where);
    try t.expectEqual(null, game.runs.arm.on);
}

test "arm: facing up and down he reaches and drags as to the sides" {
    const SheetStrip = @import("engine:sheet/Strip.zig");
    for (std.enums.values(SheetStrip.Dir)) |dir| for ([_]u2{ 1, 2, 3 }) |level| {
        var game = facing(level, 60);
        game.player.dir = dir;
        stands_before(&game, 0, 24);
        try grabs(&game);
        waits(&game, Input.initOne(.attack), 40);
        errdefer std.debug.print("M {t} {d}\n", .{ dir, level });
        try t.expectEqual(.dragged, game.player.zombie.arm.where);
        // he turned his back on him
        try t.expect(game.player.dir != dir);
        waits(&game, .empty, 80);
        try t.expectEqual(null, game.runs.arm.on);
    };
}

test "arm: whom he swings and throws is in the hand on every tick, however quick it is" {
    const loose = 8;
    for ([_]u2{ 2, 3 }) |level| {
        var game = facing(level, 24);
        try grabs(&game);
        waits(&game, Input.initOne(.attack), 40);
        var held: usize = 0;
        while (game.runs.arm.on != null and held < 100) : (held += 1) {
            game.step(.empty);
            if (held < 4 or game.runs.arm.on == null) continue;
            const wrist = game.runs.arm.bones.joints.wrist();
            const feet = fixed.to_float(game.mobs.feet(0));
            const off = game.runs.arm.apart_of(0);
            try t.expect(@abs(feet[0] + off[0] - wrist[0]) < loose);
            try t.expect(@abs(feet[1] + off[1] - wrist[1]) < loose);
        }
        try t.expect(held > 20 and held < 100);
    }
}
