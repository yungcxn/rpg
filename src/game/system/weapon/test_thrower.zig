//! the thrower in the real game: the grab, the four blows, the drag, the heels, the tower

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const hurt = @import("../fight/hurt.zig");
const fight_form_cyborg_thrower = @import("../../fight/form/cyborg/thrower.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");
const recipe = @import("recipe");
const test_heard = @import("test_heard.zig");
const foe = @import("foe.zig");
const world_grid = @import("../../world/grid.zig");
const Kind = @import("../../entity/mob.zig").Kind;
const test_wheel = @import("test_wheel.zig");
const test_rockets = @import("test_rockets.zig");
const Tower = @import("Thrower/Tower.zig");

const dirs = std.enums.values(SheetStrip.Dir);
const levels = [_]u2{ 1, 2, 3 };
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);

fn armed(level: u2, dir: SheetStrip.Dir) Game {
    var game: Game = Game.init();
    game.mobs.n = 0;
    game.skilltree.arms_undrawn = true;
    game.skilltree.put_arm_level(.thrower, level);
    game.player.form = .cyborg;
    game.player.arms.held = .thrower;
    game.player.dir = dir;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    return game;
}

fn wait(game: *Game, down: input_control.Actions, ticks: usize) void {
    for (0..ticks) |_| game.step(down);
}

// taps the key until the move runs, at most a second
fn tapped(game: *Game, key: input_control.Actions, move: @TypeOf(game.player.move)) !void {
    for (0..60) |tick| {
        game.step(if (tick % 4 == 0) key else .empty);
        if (game.player.mode == .attack and game.player.move == move) return;
    }
    return error.NeverRan;
}

test "thrower: he grabs the small foe before him and strikes the next one with it" {
    for (levels) |level| for (dirs) |dir| {
        var game = armed(level, dir);
        test_wheel.placed(&game, .crab, 2, .{ .{ 22, 0 }, .{ 50, 0 } });
        const full = game.mobs.hp[1];
        const own = game.mobs.hp[0];
        game.step(light);
        wait(&game, .empty, fight_form_cyborg_thrower.grab_tick + 2);
        try t.expectEqual(@as(?u8, 0), game.runs.thrower.weapon);
        wait(&game, .empty, fight_form_cyborg_thrower.first_blow + 6);
        errdefer std.debug.print("{t} level {d}\n", .{ dir, level });
        try t.expect(game.mobs.hp[1] < full);
        try t.expect(game.mobs.hp[0] < own);
        try t.expect(full - game.mobs.hp[1] > own - game.mobs.hp[0]);
        // at the last level the one struck hangs on
        try t.expectEqual(level == 3, game.runs.thrower.hooked != null);
        // not pressed on, both are free
        wait(&game, .empty, 60);
        try t.expectEqual(null, game.runs.thrower.weapon);
        try t.expectEqual(null, game.runs.thrower.hooked);
    };
}

test "thrower: nobody near, his heels go round and the first one struck lands in his hand" {
    for (levels) |level| for (dirs) |dir| {
        var game = armed(level, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ 44, 0 }});
        const full = game.mobs.hp[0];
        game.step(light);
        game.step(.empty);
        try t.expectEqual(fight_form_cyborg_thrower.heels, game.player.move);
        // his body goes round the hand, never farther than its round
        for (0..fight_form_cyborg_thrower.heels_catch + 2) |_| {
            game.step(.empty);
            for (game.player.arms.aside) |px| try t.expect(@abs(px) <= 26);
        }
        errdefer std.debug.print("{t} level {d}\n", .{ dir, level });
        try t.expect(game.mobs.hp[0] < full);
        try t.expectEqual(@as(?u8, 0), game.runs.thrower.weapon);
    };
}

test "thrower: held he drags it behind him, let go it is thrown and he is empty handed" {
    for (dirs) |dir| {
        var game = armed(1, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ 22, 0 }});
        wait(&game, light, fight_form_cyborg_thrower.grab_tick + 40);
        try t.expectEqual(fight_form_cyborg_thrower.drags, game.player.move);
        const behind = (game.mobs.feet(0) - game.player.feet_middle()) * dir.way();
        errdefer std.debug.print("{t} {d}\n", .{ dir, behind });
        try t.expect(@reduce(.Add, behind) < -8 * fixed.one);
        wait(&game, .empty, fight_form_cyborg_thrower.last_blow + 4);
        try t.expectEqual(null, game.runs.thrower.weapon);
        wait(&game, .empty, 30);
        const before = (game.mobs.feet(0) - game.player.feet_middle()) * dir.way();
        try t.expect(@reduce(.Add, before) > 20 * fixed.one);
    }
}

test "thrower: a big foe is never in his hand nor on his palm" {
    for ([_]input_control.Actions{ light, heavy }) |key| {
        var game = armed(3, .right);
        test_wheel.placed(&game, test_util.big, 1, .{.{ 24, 0 }});
        for (0..200) |tick| {
            game.step(if (tick % 50 < 30) key else .empty);
            try t.expectEqual(null, game.runs.thrower.weapon);
            try t.expectEqual(0, game.runs.thrower.tower.n);
        }
    }
}

// px over his feet a held foe is seen, whatever of it is height and whatever ground
fn seen_up(game: *const Game, mob: u8) f32 {
    const off = fixed.px_float(game.player.feet_middle() - game.mobs.feet(mob));
    return off[1] + game.runs.thrower.height(mob, game.tick);
}

test "thrower: the third blow of level two breaks the held one, the next one falls into his hand" {
    for (dirs) |dir| {
        var game = armed(2, dir);
        test_wheel.placed(&game, .crab, 3, .{ .{ 22, 0 }, .{ 50, 0 }, .{ 58, 0 } });
        for (fight_form_cyborg_thrower.swings[0..3]) |move| try tapped(&game, light, move);
        const first = game.runs.thrower.weapon.?;
        errdefer std.debug.print("{t} {any}\n", .{ dir, game.runs.thrower.weapon });
        wait(&game, .empty, fight_form_cyborg_thrower.rising_blow + 2);
        try t.expectEqual(null, game.runs.thrower.weapon);
        try t.expect(game.runs.thrower.height(first, game.tick) > 0);
        // a hit stop holds the move
        for (0..60) |_| {
            if (!game.runs.thrower.caught) game.step(.empty);
        }
        try t.expect(game.runs.thrower.caught);
        try t.expect(game.runs.thrower.weapon.? != first);
        // the last blow is the new one's
        try tapped(&game, light, .light4);
        try t.expect(game.runs.thrower.weapon != null);
        wait(&game, .empty, fight_form_cyborg_thrower.last_blow + 2);
        try t.expectEqual(null, game.runs.thrower.weapon);
    }
}

test "thrower: at level three the one that hung on goes with the held one, both fly at the end" {
    for (dirs) |dir| {
        var game = armed(3, dir);
        test_wheel.placed(&game, .crab, 2, .{ .{ 22, 0 }, .{ 50, 0 } });
        for (fight_form_cyborg_thrower.swings) |move| try tapped(&game, light, move);
        errdefer std.debug.print("{t}\n", .{dir});
        try t.expect(game.runs.thrower.hooked != null);
        const full = game.mobs.hp;
        wait(&game, .empty, fight_form_cyborg_thrower.last_blow + 3);
        try t.expectEqual(null, game.runs.thrower.weapon);
        try t.expectEqual(null, game.runs.thrower.hooked);
        for (0..2) |i| {
            try t.expect(game.runs.thrower.height(i, game.tick) > 0);
            try t.expect(game.mobs.hp[i] < full[i]);
        }
    }
}

test "thrower: dragging he runs down who stands in his way and keeps the one he drags" {
    for (dirs) |dir| {
        var game = armed(1, dir);
        test_wheel.placed(&game, .crab, 2, .{ .{ 22, 0 }, .{ 75, 0 } });
        wait(&game, light, fight_form_cyborg_thrower.grab_tick + 10);
        const full = game.mobs.hp[1];
        var walks = light;
        walks.insert(switch (dir) {
            .right => .right,
            .left => .left,
            .down => .down,
            .up => .up,
        });
        wait(&game, walks, 110);
        errdefer std.debug.print("{t}\n", .{dir});
        try t.expectEqual(fight_form_cyborg_thrower.drags, game.player.move);
        try t.expect(game.mobs.hp[1] < full);
        try t.expectEqual(@as(?u8, 0), game.runs.thrower.weapon);
    }
}

// four crabs in reach of his hand, one press for each his level holds
fn stacked(level: u2, dir: SheetStrip.Dir) !Game {
    var game = armed(level, dir);
    test_wheel.placed(&game, .crab, 4, .{ .{ 18, 0 }, .{ 21, 0 }, .{ 24, 0 }, .{ 27, 0 } });
    return onto_palm(game, level, dir);
}

fn onto_palm(before: Game, level: u2, dir: SheetStrip.Dir) !Game {
    var game = before;
    for (0..Tower.holds[level - 1]) |k| {
        try tapped(&game, heavy, fight_form_cyborg_thrower.picks);
        const lies = fight_form_cyborg_thrower.picked + fight_form_cyborg_thrower.rises;
        wait(&game, .empty, lies + 12);
        errdefer std.debug.print("{t} level {d} press {d}\n", .{ dir, level, k });
        try t.expectEqual(k + 1, game.runs.thrower.tower.n);
    }
    return game;
}

test "thrower: a press a foe, no more than the level holds, and he walks with them" {
    for (levels) |level| for (dirs) |dir| {
        var game = try stacked(level, dir);
        const most = Tower.holds[level - 1];
        try tapped(&game, heavy, fight_form_cyborg_thrower.picks);
        wait(&game, .empty, 40);
        const tower = &game.runs.thrower.tower;
        try t.expectEqual(most, tower.n);
        for (1..most) |k| try t.expect(tower.up[k] > tower.up[k - 1]);
        try t.expectEqual(.bears, game.player.arms.stance);
        // light does nothing under them
        wait(&game, light, 2);
        wait(&game, .empty, 4);
        try t.expectEqual(most, tower.n);
        const from = game.player.feet_middle();
        const back = test_util.press(switch (dir) {
            .right => .left,
            .left => .right,
            .up => .down,
            .down => .up,
        });
        wait(&game, back, 20);
        try t.expect(@reduce(.Add, @abs(game.player.feet_middle() - from)) > 6 * fixed.one);
        try t.expectEqual(most, tower.n);
        for (tower.mobs[0..most]) |mob| {
            const off = game.mobs.feet(mob) - game.player.feet_middle();
            try t.expect(@reduce(.Max, @abs(off)) < 12 * fixed.one);
        }
    };
}

// holds the heavy until the tower is ripe or, not, until it leans back
fn let_go(game: *Game, ripe: bool) !void {
    const level: u2 = game.player.gain;
    for (0..400) |_| {
        game.step(heavy);
        const tower = &game.runs.thrower.tower;
        if (tower.sways == null) continue;
        const back = !tower.ripe(game.tick + 1) and tower.lean(level, game.tick) < -0.1;
        if (if (ripe) tower.ripe(game.tick) else back) return;
    }
    return error.NeverLeaned;
}

test "thrower: let go as it leans ahead it falls on the row, else on him, and nobody is struck" {
    for (levels) |level| for (dirs) |dir| for ([_]bool{ true, false }) |ripe| {
        var game = try stacked(level, dir);
        test_rockets.held_back(&game);
        try let_go(&game, ripe);
        // who stands in its way
        const last: usize = 3;
        const own = game.runs.thrower.tower.has(last) != null;
        const full = game.mobs.hp;
        const on_palm = game.runs.thrower.tower.n;
        game.step(.empty);
        errdefer std.debug.print("{t} level {d} ripe {}\n", .{ dir, level, ripe });
        const falls = fight_form_cyborg_thrower.fells;
        const move = if (ripe) falls else fight_form_cyborg_thrower.drops;
        try t.expectEqual(move, game.player.move);
        wait(&game, .empty, fight_form_cyborg_thrower.falls + 6 * 4 + 2);
        try t.expectEqual(0, game.runs.thrower.tower.n);
        for (0..on_palm) |k| try t.expectEqual(ripe, game.mobs.hp[k] < full[k]);
        if (!own) try t.expectEqual(ripe, game.mobs.hp[last] < full[last]);
        // free again, on the ground
        wait(&game, .empty, 80);
        for (0..4) |i| {
            try t.expectEqual(0, game.runs.thrower.height(i, game.tick));
            try t.expect(!game.mobs.held.isSet(i) or game.mobs.state[i] != .stagger);
        }
    };
}

test "thrower: felled away from the viewer no foe is seen higher than where it stood or lies" {
    for (levels) |level| {
        var game = try stacked(level, .up);
        try let_go(&game, true);
        const tower = &game.runs.thrower.tower;
        const n = tower.n;
        var highest: [Tower.most]f32 = @splat(-1000);
        var stood: [Tower.most]f32 = undefined;
        for (tower.mobs[0..n], stood[0..n]) |mob, *up| up.* = seen_up(&game, mob);
        for (0..fight_form_cyborg_thrower.falls) |_| {
            game.step(.empty);
            for (tower.mobs[0..n], highest[0..n]) |mob, *up| up.* = @max(up.*, seen_up(&game, mob));
        }
        for (tower.mobs[0..n], 0..) |mob, k| {
            errdefer std.debug.print("level {d} body {d}: {d} {d} {d}\n", .{
                level, k, stood[k], highest[k], seen_up(&game, mob),
            });
            try t.expect(highest[k] <= @max(stood[k], seen_up(&game, mob)) + 2);
        }
    }
}

test "thrower: a big foe under the falling tower takes a blow a body, then a shove" {
    for (levels) |level| {
        const big: usize = 4;
        var row = armed(level, .right);
        const near: [5][2]i32 = .{ .{ 18, 0 }, .{ 21, 0 }, .{ 24, 0 }, .{ 27, 0 }, .{ 50, 0 } };
        test_wheel.placed(&row, .crab, 5, near);
        test_util.become(&row, big, test_util.big);
        row.mobs.join_tables(big);
        var game = try onto_palm(row, level, .right);
        const tower = &game.runs.thrower.tower;
        try let_go(&game, true);
        const n = tower.n;
        const from = game.mobs.feet(big);
        var blows: usize = 0;
        for (0..fight_form_cyborg_thrower.falls + 6 * Tower.most + 20) |_| {
            const full = game.mobs.hp[big];
            game.step(.empty);
            if (game.mobs.hp[big] < full) blows += 1;
        }
        errdefer std.debug.print("level {d} blows {d}\n", .{ level, blows });
        try t.expectEqual(n, blows);
        const pushed = fixed.len(game.mobs.feet(big) - from);
        try t.expect(pushed < 24 * fixed.one);
    }
}

// px mob is ahead of him
fn ahead_px(game: *const Game, mob: usize) i32 {
    const off = fixed.px(game.mobs.feet(mob)) - fixed.px(game.player.feet_middle());
    return @reduce(.Add, off * game.player.dir.way());
}

test "thrower: what comes down on him tumbles to all sides, he lies, nobody costs him a heart" {
    for (levels) |level| for (dirs) |dir| for ([_]bool{ false, true }) |struck| {
        var game = try stacked(level, dir);
        const most = Tower.holds[level - 1];
        const mobs = game.runs.thrower.tower.mobs;
        for (0..4) |i| if (game.runs.thrower.tower.has(i) == null) game.mobs.fall(i);
        if (struck) {
            game.vitals.hurt_cool = 0;
            const from = game.player.feet_middle() - fixed.from_px(.{ 12, 0 });
            try t.expect(hurt.by_mob(game.make_scene(), 5, from, .claw));
        } else {
            try let_go(&game, false);
            wait(&game, .empty, fight_form_cyborg_thrower.floored + 1);
        }
        game.step(.empty);
        errdefer std.debug.print("{t} level {d} struck {}\n", .{ dir, level, struck });
        try t.expectEqual(0, game.runs.thrower.tower.n);
        try t.expectEqual(fight_form_cyborg_thrower.drops, game.player.move);
        // they come from where they lay, not from the grass
        const top = game.runs.thrower.height(mobs[most - 1], game.tick);
        try t.expect(top > 18);
        const health = game.vitals.health;
        var down: [Tower.most]usize = @splat(0);
        var highest: f32 = 0;
        for (0..100) |tick| {
            game.step(.empty);
            highest = @max(highest, game.player.hop_lift());
            for (mobs[0..most], down[0..most]) |mob, *at| {
                if (at.* == 0 and game.runs.thrower.height(mob, game.tick) == 0) at.* = tick;
            }
        }
        try t.expect(highest > 3);
        try t.expectEqual(health, game.vitals.health);
        for (1..most) |k| try t.expect(down[k] >= down[k - 1] + 3);
        try t.expect(down[most - 1] <= 30);
        for (mobs[0..most]) |mob| {
            try t.expect(!game.mobs.held.isSet(mob) or game.mobs.state[mob] != .stagger);
        }
    };
}

// all he holds is alive, reels in his grip and is by him; `far`: ticks each was not
fn check_held(game: *const Game, far: *[8]u8) !void {
    const run = &game.runs.thrower;
    if (run.weapon != null) try t.expect(run.weapon != run.hooked and run.weapon != run.falling);
    if (run.weapon == null) try t.expectEqual(null, run.hooked);
    for (0..game.mobs.n) |mob| {
        const own: u8 = @intCast(mob);
        const palm = if (run.tower.has(mob)) |k| k >= run.tower.sprang else false;
        if (run.weapon != own and run.hooked != own and !palm) {
            far[mob] = 0;
            continue;
        }
        errdefer std.debug.print("mob {d} {t} {t} {t}+{d}\n", .{
            mob,
            game.mobs.kind[mob],
            game.mobs.state[mob],
            game.player.move,
            game.player.mode_ticks,
        });
        const off = game.mobs.feet(mob) - game.player.feet_middle();
        const near = fixed.within(off, .{ 0, 0 }, 60 * fixed.one);
        far[mob] = if (near and foe.gripped(&game.mobs, mob)) 0 else far[mob] + 1;
        // a hit stop holds his hand too
        try t.expect(far[mob] < 20);
    }
}

test "thrower: whom no grab takes is never in his hand, whom a wall holds back he lets go" {
    for ([_]Kind{ .grazer, .collie, .kite, .crab }) |kind| for ([_]bool{ false, true }) |palm| {
        var game = armed(2, .right);
        test_wheel.placed(&game, kind, 1, .{.{ 22, 0 }});
        var far: [8]u8 = @splat(0);
        const key = if (palm) heavy else light;
        var walks = if (palm) input_control.Actions.empty else light;
        walks.insert(.right);
        var ever = false;
        for (0..300) |tick| {
            game.vitals.stamina = 7000;
            game.step(if (tick < 24) key else walks);
            try check_held(&game, &far);
            ever = ever or game.runs.thrower.weapon != null or game.runs.thrower.bears_any();
        }
        errdefer std.debug.print("{t} palm {}\n", .{ kind, palm });
        if (kind == .kite) try t.expect(!ever);
        if (kind == .crab) try t.expect(ever);
    };
    // a way one tile wide: he goes through, the crabs on his palm do not
    var game = try stacked(2, .down);
    const feet = fixed.px(game.player.feet_middle());
    const at = @divFloor(feet, @as(@Vector(2, i32), @splat(16)));
    for (2..8) |down| for ([_]i32{ -5, -4, -3, -2, -1, 1, 2, 3, 4, 5 }) |x| {
        const row = at[1] + @as(i32, @intCast(down));
        game.solid.set(@intCast(row * world_grid.w + at[0] + x));
    };
    game.player.pos[0] += (at[0] * 16 + 8 - feet[0]) * fixed.one;
    var far: [8]u8 = @splat(0);
    for (0..300) |_| {
        game.step(test_util.press(.down));
        try check_held(&game, &far);
    }
    try t.expect(!game.runs.thrower.bears_any());
}

test "thrower: any keys, any foes: nobody is in his hand twice, dead, or far from it" {
    for (0..36) |seed| {
        var random = std.Random.DefaultPrng.init(seed);
        const roll = random.random();
        var game = armed(@intCast(1 + seed / 4 % 3), dirs[seed % 4]);
        const near: [6][2]i32 = .{
            .{ 22, 0 }, .{ 40, 4 }, .{ 55, -6 }, .{ -30, 0 }, .{ 70, 10 }, .{ 90, 0 },
        };
        test_wheel.placed(&game, .crab, 6, near);
        for (0..6) |i| {
            game.mobs.hp[i] = 100;
            game.mobs.timer[i] = 5;
            if (seed % 2 == 0) for (0..8) |_| game.mobs.shield[i].crack();
        }
        var keys: input_control.Actions = .empty;
        var far: [8]u8 = @splat(0);
        for (0..700) |tick| {
            if (roll.uintLessThan(u8, 6) == 0) {
                keys = .empty;
                switch (roll.uintLessThan(u8, 10)) {
                    0, 1, 2 => keys.insert(.attack),
                    3, 4, 5 => keys.insert(.heavy),
                    6 => keys.insert(.roll),
                    else => {},
                }
                const ways = [_]input_control.Action{ .left, .right, .up, .down };
                const way = roll.uintLessThan(u8, 8);
                if (way < ways.len) keys.insert(ways[way]);
            }
            game.vitals.stamina = 7000;
            game.vitals.health = @max(game.vitals.health, 80);
            game.step(keys);
            errdefer std.debug.print("seed {d} tick {d}\n", .{ seed, tick });
            try check_held(&game, &far);
        }
    }
}

test "thrower: the held one dies, the one that hung on is the one he holds" {
    for (dirs) |dir| {
        var game = armed(3, dir);
        test_wheel.placed(&game, .crab, 2, .{ .{ 22, 0 }, .{ 50, 0 } });
        try tapped(&game, light, fight_form_cyborg_thrower.brings);
        for (0..60) |_| if (game.runs.thrower.hooked == null) game.step(.empty);
        const next = game.runs.thrower.hooked.?;
        game.mobs.fall(game.runs.thrower.weapon.?);
        for (0..20) |_| if (game.runs.thrower.hooked != null) game.step(.empty);
        try t.expectEqual(next, game.runs.thrower.weapon.?);
        try t.expectEqual(null, game.runs.thrower.hooked);
    }
}

test "thrower: whom he threw strikes nobody until it stands again, and lands ahead of him" {
    for (levels) |level| for (dirs) |dir| for ([_]i32{ 4, 8, 12, 16 }) |near| {
        var game = armed(level, dir);
        const row: [4][2]i32 = .{
            .{ near, 0 }, .{ near + 16, 0 }, .{ near + 32, 0 }, .{ near + 48, 0 },
        };
        test_wheel.placed(&game, .crab, 4, row);
        // the farthest each was in its flight
        var farthest: [4]i32 = @splat(0);
        for (0..220) |tick| {
            game.step(if (tick % 36 < 3 and tick < 119) light else .empty);
            const run = &game.runs.thrower;
            for (&run.tosses.list) |*toss| {
                if (!toss.live or !game.mobs.alive(toss.mob)) continue;
                errdefer std.debug.print("{t} level {d} tick {d} mob {d} {t} ahead {d}\n", .{
                    dir,
                    level,
                    tick,
                    toss.mob,
                    game.mobs.state[toss.mob],
                    ahead_px(&game, toss.mob),
                });
                const age = game.tick -| toss.tick;
                if (age < toss.ticks + (toss.lies orelse 0)) {
                    try t.expect(foe.gripped(&game.mobs, toss.mob));
                }
                // whatever it flies into, it does not come back at him
                const at = @reduce(.Add, game.mobs.feet(toss.mob) * dir.way());
                const own = &farthest[toss.mob];
                own.* = if (age <= 1) at else @max(own.*, at);
                if (run.falling != toss.mob and age < toss.ticks) {
                    try t.expect(at >= own.* - 4 * fixed.one);
                }
                // nor does he walk over one that lies
                if (run.falling != toss.mob and age > 3) {
                    try t.expect(ahead_px(&game, toss.mob) >= 8);
                }
                const landed = age == toss.ticks;
                if (!landed or run.falling == toss.mob) continue;
                try t.expect(ahead_px(&game, toss.mob) >= 14);
            }
        }
    };
}

test "thrower: hurt once the first body struck he stays up, the others are paid and free" {
    for (levels) |level| {
        var game = try stacked(level, .right);
        try let_go(&game, true);
        const run = &game.runs.thrower;
        const mobs = run.tower.mobs;
        const n = run.tower.n;
        const full = game.mobs.hp;
        for (0..80) |_| if (!run.tower.lies_felled) game.step(.empty);
        try t.expect(run.tower.sprang < n);
        game.vitals.hurt_cool = 0;
        const from = game.player.feet_middle() - fixed.from_px(.{ 12, 0 });
        try t.expect(hurt.by_mob(game.make_scene(), 5, from, .claw));
        // past the blow's hit stop
        for (0..20) |_| if (run.tower.n > 0) game.step(.empty);
        try t.expectEqual(0, run.tower.n);
        try t.expect(run.tumbling.eql(.empty));
        try t.expect(game.player.move != fight_form_cyborg_thrower.drops);
        for (mobs[0..n]) |mob| try t.expect(game.mobs.hp[mob] < full[mob]);
    }
}

test "thrower: felled they spring up again, the farther the higher" {
    var game = try stacked(3, .right);
    try let_go(&game, true);
    const mobs = game.runs.thrower.tower.mobs;
    var highest: [Tower.most]f32 = @splat(0);
    wait(&game, .empty, fight_form_cyborg_thrower.falls + 2);
    for (0..80) |_| {
        game.step(.empty);
        const run = &game.runs.thrower;
        for (mobs, &highest) |mob, *up| {
            if (run.tower.has(mob)) |k| if (k >= run.tower.sprang) continue;
            up.* = @max(up.*, run.height(mob, game.tick));
        }
    }
    for (1..Tower.most) |k| try t.expect(highest[k] > highest[k - 1] + 2);
}

test "thrower: under the tower light costs nothing and he walks; all dead he has nothing to sway" {
    var game = try stacked(1, .right);
    wait(&game, .empty, 200);
    const stamina = game.vitals.stamina;
    game.step(light);
    try t.expect(game.vitals.stamina >= stamina);
    var runs = test_util.press(.run);
    runs.insert(.right);
    for (0..40) |_| {
        game.step(runs);
        try t.expect(game.player.mode != .run);
    }
    try let_go(&game, true);
    for (0..4) |i| game.mobs.fall(i);
    wait(&game, heavy, 3);
    try t.expect(game.player.mode != .attack);
}

test "thrower: hurt he lets go of all, though the next press is on its way" {
    for ([_]usize{ 19, 24, 30 }) |at| {
        var game = armed(2, .right);
        test_wheel.placed(&game, .crab, 2, .{ .{ 44, 0 }, .{ 78, 0 } });
        game.step(light);
        wait(&game, .empty, at);
        try t.expect(game.runs.thrower.falling != null);
        game.step(light);
        game.vitals.hurt_cool = 0;
        const from = game.player.feet_middle() + fixed.from_px(.{ 12, 0 });
        try t.expect(hurt.by_mob(game.make_scene(), 5, from, .claw));
        // past the blow's hit stop
        wait(&game, .empty, 10);
        try t.expectEqual(null, game.runs.thrower.falling);
        try t.expectEqual(null, game.runs.thrower.weapon);
    }
}

test "thrower: hurt with one in his hand it is free, though the next press is on its way" {
    var game = armed(1, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 22, 0 }});
    try tapped(&game, light, fight_form_cyborg_thrower.brings);
    wait(&game, .empty, 8);
    try t.expect(game.runs.thrower.weapon != null);
    game.step(light);
    game.vitals.hurt_cool = 0;
    const from = game.player.feet_middle() + fixed.from_px(.{ 12, 0 });
    try t.expect(hurt.by_mob(game.make_scene(), 5, from, .claw));
    var freed = false;
    for (0..12) |_| {
        game.step(.empty);
        freed = freed or game.runs.thrower.weapon == null;
    }
    try t.expect(freed);
}

test "thrower: at level two a blow from below that meets nobody keeps the held one" {
    for (dirs) |dir| {
        var game = armed(2, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ 22, 0 }});
        for (fight_form_cyborg_thrower.swings[0..3]) |move| try tapped(&game, light, move);
        const full = game.mobs.hp[0];
        wait(&game, .empty, fight_form_cyborg_thrower.rising_blow + 3);
        try t.expectEqual(full, game.mobs.hp[0]);
        try t.expectEqual(@as(?u8, 0), game.runs.thrower.weapon);
        try tapped(&game, light, .light4);
        wait(&game, .empty, fight_form_cyborg_thrower.last_blow + 3);
        try t.expectEqual(null, game.runs.thrower.weapon);
    }
}

test "thrower: a round that meets nobody costs the held one nothing" {
    for (dirs) |dir| {
        var game = armed(1, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ 22, 0 }});
        try tapped(&game, light, .light2);
        const full = game.mobs.hp[0];
        wait(&game, .empty, fight_form_cyborg_thrower.round_blow + 3);
        try t.expectEqual(full, game.mobs.hp[0]);
    }
}

const arm = "cyborg_thrower";
const near_row: [5][2]i32 = .{ .{ 18, 0 }, .{ 21, 0 }, .{ 50, 0 }, .{ 54, 0 }, .{ 58, 0 } };

// the key tapped every `apart` ticks, held for `down` of them
fn taps(
    game: *Game,
    key: input_control.Actions,
    down: usize,
    apart: usize,
    ticks: usize,
    set: *test_heard.Heard,
) !void {
    for (0..ticks) |tick| {
        const keys = if (tick % apart < down) key else input_control.Actions.empty;
        try test_heard.listens(game, keys, arm, set);
    }
}

// the chain, his heels first, the long drag past who stands there, the tower onto a big one
fn plays_all(level: u2, set: *test_heard.Heard) !void {
    var chain = armed(level, .right);
    test_wheel.placed(&chain, .crab, 5, near_row);
    try taps(&chain, light, 3, 12, 900, set);
    var round = armed(level, .right);
    test_wheel.placed(&round, .crab, 1, .{.{ 44, 0 }});
    try taps(&round, light, 1, 200, 100, set);
    var drag = armed(level, .right);
    const way: [5][2]i32 = .{ .{ 22, 0 }, .{ 70, 0 }, .{ 96, 0 }, .{ 122, 0 }, .{ 148, 0 } };
    test_wheel.placed(&drag, .crab, 5, way);
    var walks = light;
    walks.insert(.right);
    try taps(&drag, light, 1, 1, 30, set);
    try taps(&drag, walks, 1, 1, 200, set);
    try taps(&drag, .empty, 1, 1, 60, set);
    var row = armed(level, .right);
    const small: [5][2]i32 = .{ .{ 18, 0 }, .{ 21, 0 }, .{ 24, 0 }, .{ 27, 0 }, .{ 50, 0 } };
    test_wheel.placed(&row, .crab, 5, small);
    test_util.become(&row, 4, test_util.big);
    row.mobs.join_tables(4);
    try taps(&row, heavy, 3, 36, 36 * @as(usize, Tower.holds[level - 1]), set);
    for (0..400) |_| {
        const tower = &row.runs.thrower.tower;
        if (tower.sways != null and tower.ripe(row.tick)) break;
        try test_heard.listens(&row, heavy, arm, set);
    }
    try taps(&row, heavy, 1, 1, 4, set);
    try taps(&row, .empty, 1, 1, 100, set);
}

// a shell breaks at the second level only, bursts and burns at the third, two foes are no third one
const never = [_]recipe.Id{
    .cyborg_thrower_break_1,  .cyborg_thrower_break_3,  .cyborg_thrower_burst_1,
    .cyborg_thrower_burst_2,  .cyborg_thrower_scorch_1, .cyborg_thrower_scorch_2,
    .cyborg_thrower_stack2_1,
};

test "thrower: every sound is heard, a level only its own, never over the arm's gain" {
    var all: test_heard.Heard = .empty;
    for (levels) |level| {
        var heard: test_heard.Heard = .empty;
        try plays_all(level, &heard);
        try test_heard.only_its_own(heard, level);
        all.setUnion(heard);
    }
    try test_heard.all_but(all, arm, &never);
}
