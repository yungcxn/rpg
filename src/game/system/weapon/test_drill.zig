//! the drill in the real game: the thrusts, the bit held in, the last blow, the way below

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Mob = @import("../../entity/mob.zig").Kind;
const combat = @import("../../fight/combat.zig");
const fight_form_cyborg_drill = @import("../../fight/form/cyborg/drill.zig");
const layout = @import("engine:shader/layout.zig");
const world_grid = @import("../../world/grid.zig");
const game_overworld = @import("../../overworld.zig");
const health = @import("../../player/health.zig");
const hurt = @import("../fight/hurt.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");
const test_wheel = @import("test_wheel.zig");
const Burrow = @import("Drill/Burrow.zig");
const Drill = @import("Drill.zig");
const Staff = @import("Staff.zig");

const dirs = std.enums.values(SheetStrip.Dir);
const levels = [_]u2{ 1, 2, 3 };
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const dives = fight_form_cyborg_drill.dives;
const burrows = fight_form_cyborg_drill.burrows;
const digs = fight_form_cyborg_drill.digs;
const leaps = fight_form_cyborg_drill.leaps;
const hops = fight_form_cyborg_drill.hops;

pub fn armed(level: u2, dir: SheetStrip.Dir) Game {
    var game: Game = Game.init();
    game.mobs.n = 0;
    game.skilltree.arms_undrawn = true;
    game.skilltree.put_arm_level(.drill, level);
    game.player.form = .cyborg;
    game.player.arms.held = .drill;
    game.player.dir = dir;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    return game;
}

pub fn wait(game: *Game, down: input_control.Actions, ticks: usize) void {
    for (0..ticks) |_| game.step(down);
}

// `down` until the move runs, a second at most
pub fn until(game: *Game, down: input_control.Actions, move: combat.Move) !void {
    for (0..90) |_| {
        if (game.player.mode == .attack and game.player.move == move) return;
        game.step(down);
    }
    std.debug.print("never {t}, still {t} {t}\n", .{ move, game.player.mode, game.player.move });
    return error.NeverRan;
}

// taps the key until the move runs
pub fn tapped(game: *Game, key: input_control.Actions, move: combat.Move) !void {
    for (0..150) |tick| {
        game.step(if (tick % 4 == 0) key else .empty);
        if (game.player.mode == .attack and game.player.move == move) return;
    }
    return error.NeverRan;
}

pub fn ahead(game: *const Game, i: usize) i32 {
    const off = game.mobs.feet(i) - game.player.feet_middle();
    return @divTrunc(@reduce(.Add, off * game.player.dir.way()), fixed.one);
}

// as the ground is seen, aslant
fn apart(game: *const Game, i: usize) f32 {
    const off = fixed.to_float(game.player.feet_middle() - game.mobs.feet(i));
    return @sqrt(off[0] * off[0] + off[1] * off[1] * 1.7 * 1.7);
}

pub fn stacks(game: *const Game, i: usize) u8 {
    return game.statuses.spin.stacks[i + 1];
}

pub fn with(a: input_control.Actions, b: input_control.Actions) input_control.Actions {
    return a.unionWith(b);
}

pub fn toward(dir: SheetStrip.Dir) input_control.Actions {
    return switch (dir) {
        .left => test_util.press(.left),
        .right => test_util.press(.right),
        .up => test_util.press(.up),
        .down => test_util.press(.down),
    };
}

test "drill: a thrust strikes one more foe a level, none past a big one" {
    for (levels) |level| for (dirs) |dir| {
        var game = armed(level, dir);
        test_wheel.placed(&game, .crab, 3, .{ .{ 30, 0 }, .{ 40, 6 }, .{ 46, -6 } });
        const full = game.mobs.hp[0];
        game.step(light);
        wait(&game, .empty, fight_form_cyborg_drill.thrust_blow[0] + 8);
        var struck: usize = 0;
        for (0..3) |i| struck += @intFromBool(game.mobs.hp[i] < full);
        errdefer std.debug.print("{t} level {d}: {d}\n", .{ dir, level, struck });
        try t.expectEqual(level, struck);
    };
    var game = armed(3, .right);
    test_wheel.placed(&game, test_util.big, 2, .{ .{ 26, 0 }, .{ 40, 4 } });
    game.step(light);
    wait(&game, .empty, fight_form_cyborg_drill.thrust_blow[0] + 8);
    try t.expect(game.mobs.hp[0] < 10_000 and game.mobs.hp[1] == 10_000);
}

test "drill: the chain's last blow leaves its foe whirling, a stack a level, never one before it" {
    for (levels) |level| for (dirs) |dir| {
        var game = armed(level, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ 34, 0 }});
        try tapped(&game, light, .light3);
        try t.expectEqual(0, stacks(&game, 0));
        const from = game.player.feet_middle();
        for (0..90) |_| {
            game.step(.empty);
            if (stacks(&game, 0) > 0) break;
        }
        errdefer std.debug.print("{t} level {d}\n", .{ dir, level });
        try t.expectEqual(level, stacks(&game, 0));
        // from level 2 on it is thrown up first, down again it whirls
        const waits = game.statuses.spin.waits[1];
        try t.expectEqual(level > 1, waits > 0);
        if (level > 1) {
            wait(&game, .empty, 10);
            try t.expect(game.runs.drill.height_of(0, game.tick) > 4);
        }
        wait(&game, .empty, 70);
        try t.expect(game.statuses.spin.whirls[1].perch > 3);
        const gone = fixed.to_float(game.player.feet_middle() - from);
        const far = @abs(gone[0]) + @abs(gone[1]);
        // he flies through, brakes and turns round to it
        try t.expect(if (level == 1) far < 30 else far > 50);
        try t.expectEqual(level > 1, game.player.dir != dir);
    };
}

test "drill: the third level flies farther, everybody on the way goes up" {
    for (dirs) |dir| {
        var game = armed(3, dir);
        test_wheel.placed(&game, .crab, 3, .{ .{ 20, 0 }, .{ 45, 3 }, .{ 70, -3 } });
        game.player.follow(.light1);
        try tapped(&game, light, .light1);
        // the last blow alone, as the chain would come to it
        game.player.follow(.light3);
        test_wheel.placed(&game, .crab, 3, .{ .{ 20, 0 }, .{ 45, 3 }, .{ 70, -3 } });
        wait(&game, .empty, fight_form_cyborg_drill.turns_round + 2);
        errdefer std.debug.print("{t} {d}\n", .{ dir, game.runs.drill.threw });
        try t.expectEqual(3, game.runs.drill.threw);
        for (0..3) |i| try t.expectEqual(3, stacks(&game, i));
        // nobody in his way: the way alone, by level
        var gone: [3]i32 = undefined;
        for (levels, &gone) |level, *far| {
            var free = armed(level, dir);
            const from = free.player.feet_middle();
            free.player.set_mode(.attack);
            free.player.follow(.light3);
            while (free.player.mode_ticks < fight_form_cyborg_drill.lands) free.step(.empty);
            const way = (free.player.feet_middle() - from) * dir.way();
            far.* = @divTrunc(@reduce(.Add, way), fixed.one);
        }
        errdefer std.debug.print("{t} {any}\n", .{ dir, gone });
        try t.expect(gone[0] < 26);
        for (gone[1..], fight_form_cyborg_drill.flight_px[1..]) |far, px| {
            try t.expect(@abs(@as(f32, @floatFromInt(far)) - px) <= 5);
        }
        try t.expect(gone[2] > gone[1] + 15);
    }
}

test "drill: he never flies, steps or thrusts past a big foe, it is turned by quarters" {
    for (levels) |level| for (dirs) |dir| {
        for ([_]combat.Move{ .light1, .light2, .light3 }) |move| {
            var game = armed(level, dir);
            test_wheel.placed(&game, test_util.big, 1, .{.{ 34, 0 }});
            try tapped(&game, light, .light1);
            game.player.follow(move);
            for (0..70) |_| {
                game.step(.empty);
                // off its side by the length of a step
                const on_him = Staff.ahead_of(&game.player, 0, 8, 8);
                try t.expect(!fixed.overlaps(on_him, game.mobs.body_of(0)));
            }
            errdefer std.debug.print("{t} level {d} {t}\n", .{ dir, level, move });
            try t.expect(game.mobs.hp[0] < 10_000);
            try t.expectEqual(0, game.runs.drill.threw);
            const quarters = game.statuses.spin.quarters[1];
            try t.expectEqual(@as(u8, if (move == .light3) @min(level, 2) else 0), quarters);
        }
    };
}

test "drill: the last blow throws him back off a big foe, out of its ring, off no small one" {
    for (levels) |level| for (dirs) |dir| {
        for ([_]Mob{ test_util.big, .crab }) |kind| {
            var game = armed(level, dir);
            const way = game.player.dir.way();
            test_wheel.placed(&game, kind, 1, .{.{ 34, 0 }});
            try tapped(&game, light, .light1);
            game.player.follow(.light3);
            var farthest = game.player.pos;
            var back: i32 = 0;
            while (game.player.mode == .attack) {
                game.step(.empty);
                const on = @reduce(.Add, (game.player.pos - farthest) * way);
                if (on > 0) farthest = game.player.pos;
                back = @max(back, -on);
            }
            errdefer std.debug.print("{t} level {d} {t}: {d} px, {d} off\n", .{
                dir, level, kind, @divTrunc(back, fixed.one), ahead(&game, 0),
            });
            const big = kind == test_util.big;
            try t.expect(if (big) back > 16 * fixed.one else back < fixed.one);
            if (big) try t.expect(ahead(&game, 0) >= 28);
            // the bang is on the near side of it, not behind it
            for (&game.runs.drill.marks) |*mark| if (mark.live and mark.kind == .stopped) {
                const on: @Vector(2, f32) = .{ mark.at[0], mark.ground };
                const off = fixed.to_float(game.mobs.feet(0)) - on;
                const near = @reduce(.Add, off * @as(@Vector(2, f32), @floatFromInt(way)));
                try t.expect(near > 0 and near < 24);
            };
        }
    };
}

test "drill: held the bit stays in the foe, bites in a beat, he shoves it on; let go it whirls" {
    for (levels) |level| for (dirs) |dir| {
        var game = armed(level, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ 34, 0 }});
        try until(&game, light, fight_form_cyborg_drill.bores);
        const start = game.mobs.feet(0);
        var hits: usize = 0;
        var hp = game.mobs.hp[0];
        const on = with(light, toward(dir));
        for (0..100) |_| {
            game.step(on);
            if (game.mobs.hp[0] < hp) hits += 1;
            hp = game.mobs.hp[0];
        }
        errdefer std.debug.print("{t} level {d} hits {d}\n", .{ dir, level, hits });
        try t.expectEqual(fight_form_cyborg_drill.bores, game.player.move);
        // hit stops take some of the ticks
        try t.expect(hits >= 5 and hits <= 11);
        const pushed = (game.mobs.feet(0) - start) * dir.way();
        try t.expect(@reduce(.Add, pushed) > 20 * fixed.one);
        try t.expect(ahead(&game, 0) >= 28);
        try t.expectEqual(0, stacks(&game, 0));
        try until(&game, .empty, fight_form_cyborg_drill.lasts);
        wait(&game, .empty, 60);
        try t.expectEqual(level, stacks(&game, 0));
    };
}

test "drill: the held bit turns a big foe bite by bite, a dead one is let go of" {
    for (levels) |level| {
        var game = armed(level, .right);
        test_wheel.placed(&game, test_util.big, 1, .{.{ 30, 0 }});
        try until(&game, light, fight_form_cyborg_drill.bores);
        const at = game.mobs.feet(0);
        wait(&game, with(light, toward(.right)), 70);
        try t.expectEqual(@min(level, 2), game.statuses.spin.quarters[1]);
        try t.expectEqual(level, stacks(&game, 0));
        try t.expect(ahead(&game, 0) > 10);
        try t.expect(fixed.len(game.mobs.feet(0) - at) < 4 * fixed.one);
    }
    var game = armed(1, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 34, 0 }});
    try until(&game, light, fight_form_cyborg_drill.bores);
    wait(&game, light, 14);
    game.mobs.state[0] = .down;
    wait(&game, light, 2);
    const lies = game.mobs.feet(0);
    wait(&game, with(light, toward(.right)), 40);
    try t.expectEqual(lies, game.mobs.feet(0));
}

test "drill: tapped he dives and is out again farther on, who stood there flies up behind him" {
    for (levels) |level| for (dirs) |dir| {
        var game = armed(level, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ 38, 0 }});
        const from = game.player.feet_middle();
        game.step(heavy);
        try until(&game, .empty, digs);
        game.step(.empty);
        try t.expect(game.player.niche.gone and game.player.invulnerable());
        try t.expect(game.runs.drill.burrow.since != null);
        try until(&game, .empty, hops);
        wait(&game, .empty, 16);
        errdefer std.debug.print("{t} level {d}\n", .{ dir, level });
        try t.expect(!game.player.niche.gone);
        const gone = (game.player.feet_middle() - from) * dir.way();
        const far = @divTrunc(@reduce(.Add, gone), fixed.one);
        try t.expect(far >= 36 and far <= 39);
        try t.expect(game.mobs.hp[0] < 10_000);
        try t.expect(game.runs.drill.height_of(0, game.tick) > 6);
        try t.expect(ahead(&game, 0) < 0);
        // a stack less than the chain gives
        try t.expectEqual(level - 1, stacks(&game, 0));
    };
}

test "drill: held he is under the ground and steers freely, let go he leaps out and all fly up" {
    for (levels) |level| {
        var game = armed(level, .right);
        try until(&game, heavy, burrows);
        const from = game.player.feet_middle();
        var most: i32 = 0;
        for ([_]SheetStrip.Dir{ .right, .down, .left, .up }) |dir| {
            for (0..16) |_| {
                game.step(with(heavy, toward(dir)));
                try t.expect(game.player.niche.gone and game.player.invulnerable());
                try t.expectEqual(0, game.player.arms.lift);
                const off = game.player.feet_middle() - from;
                most = @max(most, fixed.len(off));
            }
            try t.expectEqual(dir, game.player.dir);
        }
        // once round: back where he was, the way he drew is kept
        try t.expect(most > 40 * fixed.one);
        try t.expect(fixed.len(game.player.feet_middle() - from) < 6 * fixed.one);
        try t.expect(game.runs.drill.burrow.n > 25);
        game.player.dir = .right;
        test_wheel.placed(&game, .crab, 1, .{.{ 8, 0 }});
        try until(&game, .empty, leaps);
        wait(&game, .empty, 20);
        try t.expect(!game.player.niche.gone);
        errdefer std.debug.print("level {d}\n", .{level});
        const drill = &game.runs.drill;
        try t.expect(drill.height_of(0, game.tick) > 15);
        try t.expect(game.player.arms.lift > 8 * fixed.one);
        try t.expectEqual(level - 1, stacks(&game, 0));
    }
}

test "drill: at level 3 a blade runs once along the way he drew and cuts who stands on it once" {
    for (levels) |level| {
        var game = armed(level, .right);
        try until(&game, heavy, burrows);
        wait(&game, with(heavy, toward(.right)), 40);
        test_wheel.placed(&game, .crab, 2, .{ .{ -50, 0 }, .{ -50, 30 } });
        try until(&game, .empty, leaps);
        wait(&game, .empty, 80);
        const taken = 10_000 - game.mobs.hp[0];
        try t.expectEqual(level == 3, taken > 0);
        var cuts: usize = 0;
        for (&game.runs.drill.marks) |*mark| {
            if (mark.kind == .struck and mark.live) cuts += 1;
        }
        try t.expectEqual(@as(usize, if (level == 3) 1 else 0), cuts);
        try t.expectEqual(10_000, game.mobs.hp[1]);
        try t.expect(!game.runs.drill.blade.live);
    }
}

test "drill: under the ground nothing strikes him; crouched he is hurt and stays above" {
    var game = armed(1, .right);
    try until(&game, heavy, burrows);
    game.step(heavy);
    const full = game.vitals.health;
    const from = game.player.feet_middle() + fixed.from_px(.{ 8, 0 });
    try t.expect(!hurt.allowed(game.make_scene()));
    test_wheel.placed(&game, .crab, 1, .{.{ 6, 0 }});
    game.mobs.timer[0] = 1;
    for (0..60) |_| {
        game.vitals.stamina = health.in_parts(20);
        game.step(heavy);
        try t.expectEqual(full, game.vitals.health);
    }
    try t.expectEqual(burrows, game.player.move);

    var crouched = armed(1, .right);
    crouched.step(heavy);
    wait(&crouched, heavy, 6);
    try t.expect(hurt.allowed(crouched.make_scene()));
    _ = hurt.by_mob(crouched.make_scene(), 10, from, .claw);
    crouched.step(.empty);
    try t.expect(crouched.player.mode != .attack);
    try t.expectEqual(null, crouched.runs.drill.burrow.since);
}

test "drill: below a wall, water and boards stop him, a big foe is gone round, never under" {
    var walled = armed(1, .right);
    try until(&walled, heavy, burrows);
    const at = fixed.px(walled.player.feet_middle());
    for (0..5) |k| walled.solid.set(
        game_overworld.tile_index(.{ at[0] + 32, at[1] - 32 + @as(i32, @intCast(k)) * 16 }),
    );
    wait(&walled, with(heavy, toward(.right)), 40);
    try t.expect(fixed.px(walled.player.feet_middle())[0] < at[0] + 32);
    try t.expect(walled.player.niche.gone);

    for (dirs) |dir| {
        var game = armed(1, dir);
        try until(&game, heavy, burrows);
        test_wheel.placed(&game, test_util.big, 1, .{.{ 40, 2 }});
        for (0..60) |_| {
            game.vitals.stamina = health.in_parts(20);
            game.step(with(heavy, toward(dir)));
            try t.expect(apart(&game, 0) > 21);
        }
    }
}

test "drill: up beside a big foe it is struck and turned, not lifted; not even the lowest level" {
    for (levels) |level| for ([_]bool{ false, true }) |held| {
        var game = armed(level, .right);
        test_wheel.placed(&game, test_util.big, 1, .{.{ 46, 0 }});
        if (held) {
            try until(&game, heavy, burrows);
            wait(&game, with(heavy, toward(.right)), 16);
            try until(&game, .empty, leaps);
        } else {
            game.step(heavy);
            try until(&game, .empty, hops);
        }
        wait(&game, .empty, 40);
        errdefer std.debug.print("level {d} held {}\n", .{ level, held });
        try t.expect(game.mobs.hp[0] < 10_000);
        try t.expectEqual(0, game.runs.drill.height_of(0, game.tick));
        try t.expectEqual(@min(level, 2), game.statuses.spin.quarters[1]);
        try t.expect(apart(&game, 0) > 21);
    };
}

test "drill: no stamina, a roll, a respawn and a change back all bring him up" {
    var dry = armed(1, .right);
    try until(&dry, heavy, burrows);
    dry.vitals.stamina = 0;
    wait(&dry, heavy, 4);
    try t.expectEqual(leaps, dry.player.move);

    var rolls = armed(1, .right);
    try until(&rolls, heavy, burrows);
    wait(&rolls, heavy, 5);
    rolls.step(with(heavy, test_util.press(.roll)));
    wait(&rolls, heavy, 3);
    try t.expectEqual(.attack, rolls.player.mode);
    try t.expectEqual(leaps, rolls.player.move);

    var gone = armed(1, .right);
    try until(&gone, heavy, burrows);
    wait(&gone, heavy, 5);
    gone.vitals.health = 0;
    wait(&gone, heavy, 3);
    try t.expect(!gone.player.niche.gone);
    try t.expectEqual(null, gone.runs.drill.burrow.since);
    try t.expect(gone.player.mode != .attack);

    var changes = armed(1, .right);
    try until(&changes, heavy, burrows);
    // his time runs out below, the key still down: up as his stamina is gone, then he changes
    changes.vitals.form_time = 0;
    changes.vitals.stamina = health.in_parts(4);
    wait(&changes, heavy, 260);
    try t.expectEqual(.human, changes.player.form);
    try t.expect(!changes.player.niche.gone);
    try t.expectEqual(null, changes.runs.drill.burrow.since);
}

test "drill: from boards or water he does not go down, steered to boards he stays on the earth" {
    const wide = game_overworld.tile_index(.{ 0, 16 });
    const grids = game_overworld.grids;
    var game = armed(1, .right);
    // boards with earth to their left
    const at = for (1..wide * 200) |k| {
        if (grids.surface[k] != .wood or game.solid.isSet(k) or game.solid.isSet(k - 1)) continue;
        const spot = [2]i32{ @intCast(k % wide * 16 + 8), @intCast(k / wide * 16 + 8) };
        test_util.feet_at(&game, fixed.from_px(.{ spot[0] - 14, spot[1] }));
        if (Burrow.earth(game.make_scene())) break spot;
    } else return error.NoSuchPlace;
    test_util.feet_at(&game, fixed.from_px(at));
    wait(&game, heavy, 40);
    try t.expectEqual(null, game.runs.drill.burrow.since);
    wait(&game, .empty, 5);
    test_util.feet_at(&game, fixed.from_px(.{ at[0] - 14, at[1] }));
    game.player.set_mode(.attack);
    game.player.follow(burrows);
    game.player.hold = true;
    game.player.hold_heavy = true;
    wait(&game, with(heavy, test_util.press(.right)), 20);
    try t.expect(game.runs.drill.burrow.since != null);
    const below = game_overworld.tile_index(fixed.px(game.player.feet_middle()));
    try t.expect(grids.surface[below] != .wood);
    try t.expect(fixed.px(game.player.feet_middle())[0] < at[0] - 7);

    var wades = armed(1, .right);
    const wet = for (0..grids.surface.len) |k| {
        if (grids.shallow.isSet(k) and !wades.solid.isSet(k)) break k;
    } else return error.NoSuchPlace;
    const water = [2]i32{ @intCast(wet % wide * 16 + 8), @intCast(wet / wide * 16 + 8) };
    test_util.feet_at(&wades, fixed.from_px(water));
    wait(&wades, heavy, 40);
    try t.expectEqual(null, wades.runs.drill.burrow.since);
}

test "drill: below the light key starts nothing, he lands and stands" {
    var game = armed(1, .right);
    try until(&game, heavy, burrows);
    wait(&game, heavy, 5);
    wait(&game, with(heavy, light), 2);
    try until(&game, .empty, leaps);
    for (0..80) |_| {
        game.step(.empty);
        try t.expect(game.player.mode != .attack or game.player.move == leaps);
    }
}

test "drill: a grazer, a collie and a kite in every move, a hurt or a death: nothing sticks" {
    const bores = fight_form_cyborg_drill.bores;
    const moves = [_]combat.Move{
        .light1, .light2, .light3, bores, dives, burrows, digs, leaps, hops,
    };
    for ([_]@TypeOf(Game.init().mobs.kind[0]){ .grazer, .collie, .kite, .crab }) |kind| {
        for (levels) |level| for (moves) |move| for ([_]u32{ 0, 1, 2 }) |what| {
            var game = armed(level, .right);
            test_wheel.placed(&game, kind, 2, .{ .{ 20, 0 }, .{ 40, 4 } });
            game.player.set_mode(.attack);
            game.player.follow(move);
            const held = move == bores or move == burrows;
            game.player.hold = held;
            game.player.hold_heavy = move == burrows;
            const key = if (move == burrows) heavy else light;
            const at: usize = if (held) 20 else 9;
            const full = game.vitals.health;
            for (0..34) |tick| {
                game.step(if (held or tick % 5 == 0 and tick > at) key else .empty);
                if (tick != at) continue;
                errdefer std.debug.print("{t} {t} level {d} {d}\n", .{ kind, move, level, what });
                // it goes on until something happens
                try t.expectEqual(move, game.player.move);
                try t.expectEqual(.attack, game.player.mode);
                if (what == 2) game.mobs.state[0] = .down;
                if (what != 1) continue;
                const open = hurt.allowed(game.make_scene()) and
                    game.player.arms.guard.answer == .open;
                const safe = move == burrows or move == digs or move == leaps or move == hops;
                try t.expectEqual(!safe, open);
                hurt.take(game.make_scene(), 10, game.mobs.middle(0));
                try t.expect(game.vitals.health < full);
                if (held) try t.expect(!game.player.hold or game.player.mode != .attack);
            }
            for (0..Drill.mark_ticks * 6) |_| game.step(.empty);
            errdefer std.debug.print("{t} {t} level {d} {d}\n", .{ kind, move, level, what });
            try t.expect(!game.player.niche.gone);
            try t.expectEqual(0, game.player.arms.lift);
            for (0..2) |i| {
                try t.expectEqual(0, game.runs.drill.height_of(i, game.tick));
                try t.expect(!game.statuses.spin.on(.mob(i)));
                try t.expect(game.statuses.spin.whirls[i + 1].perch < 0.5);
            }
        };
    }
}

test "drill: a roll out of every move leaves nothing of it, above the ground and whole" {
    const moves = [_]combat.Move{
        .light1, .light2, .light3, fight_form_cyborg_drill.bores, dives, digs, burrows, leaps, hops,
    };
    for (dirs) |dir| for (levels) |level| for (moves) |move| {
        var game = armed(level, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ 30, 0 }});
        errdefer std.debug.print("{t} {d} {t}\n", .{ dir, level, move });
        const heavies = move == dives or move == digs or move == hops;
        const held = move == burrows or move == leaps;
        if (move == .light1 or move == .light2 or move == .light3) {
            try tapped(&game, light, move);
        } else if (move == fight_form_cyborg_drill.bores) {
            try until(&game, light, move);
        } else if (heavies) {
            try tapped(&game, heavy, move);
        } else if (held) {
            try until(&game, heavy, burrows);
            if (move == leaps) try until(&game, .empty, leaps);
        }
        var rolled = false;
        for (0..120) |tick| {
            game.vitals.stamina = 200;
            game.step(if (tick % 6 == 0) test_util.press(.roll) else .empty);
            rolled = rolled or game.player.mode == .roll;
        }
        wait(&game, .empty, 60);
        try t.expect(rolled);
        try t.expect(game.player.mode != .attack and !game.player.niche.gone);
        try t.expectEqual(0, game.player.arms.lift);
        try t.expectEqual(0, game.player.arms.deep);
        try t.expectEqual(null, game.runs.drill.burrow.since);
    };
}

fn flying(game: *const Game) bool {
    for (0..game.mobs.n) |i| if (game.runs.drill.height_of(i, game.tick) > 0) return true;
    return false;
}

test "drill: who he throws up does him no harm as they come down on him" {
    var seen: usize = 0;
    for (dirs) |dir| for (levels) |level| for ([_]bool{ true, false }) |leap| {
        // the lowest level's last blow throws nobody
        if (level == 1 and !leap) continue;
        var game = armed(level, dir);
        errdefer std.debug.print("{t} {d} {}\n", .{ dir, level, leap });
        test_wheel.placed(&game, .crab, 3, .{ .{ 6, 0 }, .{ 16, 4 }, .{ 26, 0 } });
        const whole = game.vitals.health;
        if (leap) {
            try until(&game, heavy, burrows);
            // right over him
            test_wheel.placed(&game, .crab, 3, .{ .{ 4, 0 }, .{ -6, 3 }, .{ 8, -3 } });
            try until(&game, .empty, leaps);
        } else try tapped(&game, light, .light3);
        // a blow of their own before that is no harm of his
        for (0..60) |_| {
            if (flying(&game)) break;
            game.step(.empty);
        }
        // struck by one still on its feet he threw nobody
        if (game.vitals.health != whole) continue;
        try t.expect(flying(&game));
        seen += 1;
        const full = game.vitals.health;
        while (flying(&game)) game.step(.empty);
        try t.expectEqual(full, game.vitals.health);
    };
    try t.expect(seen > 16);
}

test "drill: his head goes in as the hole opens, what is still seen of him is his arm's to draw" {
    var game = armed(2, .right);
    try until(&game, heavy, dives);
    var deep: f32 = 0;
    var opened: ?u32 = null;
    var goes_in: ?u32 = null;
    while (game.player.move == dives) : (game.step(heavy)) {
        deep = @max(deep, game.player.arms.deep);
        if (deep > 0 and goes_in == null) goes_in = game.player.mode_ticks;
        for (&game.runs.drill.marks) |*mark| {
            if (mark.live and mark.kind == .dug and opened == null) opened = game.player.mode_ticks;
        }
    }
    try t.expect(deep > 12);
    try t.expectEqual(Burrow.opens_at, opened.?);
    try t.expect(opened.? < goes_in.?);
    try until(&game, .empty, leaps);
    wait(&game, .empty, 20);
    try t.expectEqual(0, game.player.arms.deep);
    try t.expect(game.runs.drill.height > 20);
}

test "drill: steered over a ledge he comes up and is down the step, not stuck in it" {
    var game = armed(1, .down);
    const at = game_overworld.grids.ledge.next_set(0).?;
    const w = world_grid.w;
    const step_at = [2]i32{ @intCast(at % w * layout.tile_px), @intCast(at / w * layout.tile_px) };
    game.player.place(.{ (step_at[0] + 16) * fixed.one, (step_at[1] - 40) * fixed.one });
    game.step(.empty);
    try until(&game, heavy, burrows);
    for (0..70) |_| {
        game.vitals.stamina = 200;
        game.step(with(heavy, test_util.press(.down)));
        try t.expect(game.runs.drill.burrow.since == null or game.player.niche.gone);
    }
    wait(&game, .empty, 90);
    try t.expect(!game.player.niche.gone and game.player.mode != .attack);
    try t.expectEqual(null, game.runs.drill.burrow.since);
    try t.expect(game.player.feet()[1] > step_at[1]);
}
