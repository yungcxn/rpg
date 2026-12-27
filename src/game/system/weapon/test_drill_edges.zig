//! the drill where the world meddles: menus, slowness, walls, boards, water, whirling foes

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_cyborg_drill = @import("../../fight/form/cyborg/drill.zig");
const loose_earth = @import("../../art/form/cyborg/drill/loose_earth.zig");
const Dummy = @import("../../entity/Dummy.zig");
const game_overworld = @import("../../overworld.zig");
const world_grid = @import("../../world/grid.zig");
const input_control = @import("../../input/control.zig");
const health = @import("../../player/health.zig");
const hurt = @import("../fight/hurt.zig");
const fight_carry = @import("../fight/carry.zig");
const interact = @import("../world/interact.zig");
const test_tide = @import("../world/test_tide.zig");
const test_util = @import("../test_util.zig");
const test_rockets = @import("test_rockets.zig");
const test_wheel = @import("test_wheel.zig");
const test_drill = @import("test_drill.zig");
const Burrow = @import("Drill/Burrow.zig");
const spun = @import("spun.zig");

const armed = test_drill.armed;
const wait = test_drill.wait;
const until = test_drill.until;
const toward = test_drill.toward;
const with = test_drill.with;
const ahead = test_drill.ahead;
const stacks = test_drill.stacks;
const dirs = std.enums.values(SheetStrip.Dir);
const levels = [_]u2{ 1, 2, 3 };
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const none: input_control.Actions = .empty;
const bores = fight_form_cyborg_drill.bores;
const burrows = fight_form_cyborg_drill.burrows;
const leaps = fight_form_cyborg_drill.leaps;
const hops = fight_form_cyborg_drill.hops;
const digs = fight_form_cyborg_drill.digs;
const dives = fight_form_cyborg_drill.dives;

// a move begun by itself, as a chain would come to it
fn does(game: *Game, move: combat.Move) void {
    game.player.set_mode(.attack);
    game.player.follow(move);
    const held = move == burrows or move == bores;
    game.player.hold = held;
    game.player.hold_heavy = move == burrows;
}

fn key_of(move: combat.Move) input_control.Actions {
    if (move == bores) return light;
    return if (move == burrows) heavy else none;
}

fn clawed(game: *Game) bool {
    var copy = game.*;
    const full = copy.vitals.health;
    const from = copy.player.feet_middle() + fixed.from_px(.{ 8, 0 });
    if (hurt.allowed(copy.make_scene())) _ = hurt.by_mob(copy.make_scene(), 10, from, .claw);
    return copy.vitals.health < full;
}

fn slowed(game: *Game) void {
    for (0..2) |_| game.statuses.add(.player, .slow, 9000, 3);
}

// boards (or shallow water) with free earth on `side` of them, and what lies farther on
const Edge = struct { at: @Vector(2, i32), side: @Vector(2, i32) };

fn edge(game: *Game, wet: bool, side: @Vector(2, i32)) !Edge {
    const w: i32 = world_grid.w;
    const grids = game_overworld.grids;
    for (0..grids.surface.len) |k| {
        const tile = @Vector(2, i32){ @intCast(k % world_grid.w), @intCast(k / world_grid.w) };
        if (@reduce(.Min, tile) < 6 or tile[0] > w - 6 or tile[1] > world_grid.h - 6) continue;
        const across = @Vector(2, i32){ side[1], side[0] };
        const good = for (0..3) |along| {
            const beside = tile + across * @as(@Vector(2, i32), @splat(@intCast(along)));
            const on = no_earth(game, beside, wet) and
                no_earth(game, beside - side, wet);
            const free = is_earth(game, beside + side) and is_earth(game, beside + side + side);
            if (!on or !free) break false;
        } else true;
        if (good) return .{
            .at = tile * @as(@Vector(2, i32), @splat(16)) + @Vector(2, i32){ 8, 8 },
            .side = side,
        };
    }
    return error.NoSuchPlace;
}

fn no_earth(game: *Game, tile: @Vector(2, i32), wet: bool) bool {
    const k: usize = @intCast(tile[1] * world_grid.w + tile[0]);
    const grids = game_overworld.grids;
    const is_wood = grids.surface[k] == .wood;
    return !game.solid.isSet(k) and (if (wet) grids.shallow.isSet(k) and !is_wood else is_wood);
}

fn is_earth(game: *Game, tile: @Vector(2, i32)) bool {
    const k: usize = @intCast(tile[1] * world_grid.w + tile[0]);
    if (game.solid.isSet(k)) return false;
    const at = tile * @as(@Vector(2, i32), @splat(16)) + @Vector(2, i32){ 8, 8 };
    test_util.feet_at(game, fixed.from_px(at));
    return Burrow.earth(game.make_scene());
}

test "drill: a talk, the bag or a pot is no key let go; below nothing of it even begins" {
    for ([_]enum { bag, talk, pot }{ .bag, .talk, .pot }) |what| {
        for ([_]combat.Move{ bores, burrows }) |move| {
            var game = armed(3, .right);
            const key = if (move == bores) light else heavy;
            try until(&game, key, move);
            errdefer std.debug.print("{t} {t}\n", .{ what, move });
            switch (what) {
                .bag => game.step(with(key, test_util.press(.bag))),
                .talk => interact.talk_to(game.make_scene(), &game.talk, .princess),
                .pot => fight_carry.lift(game.make_scene(), 0),
            }
            const hits = game.runs.drill.bites;
            for (0..3) |_| {
                game.step(key);
                const goes_on = game.player.mode == .attack and game.player.move == move;
                try t.expect(goes_on == (what != .pot or game.carry.held == null));
            }
            // a pot in his hands ends it, no last blow goes off
            if (what == .pot) try t.expect(game.runs.drill.bites == hits);
        }
    }
    const built = game_overworld.built;
    const pot = for (built.obj_pos, 0..) |spot, i| {
        const near = [2]i32{ spot[0] - 4, spot[1] + 8 };
        const free = !armed(1, .right).solid.isSet(game_overworld.tile_index(near));
        if (built.obj_kind[i].liftable() and free) break near;
    } else return error.NoSuchPlace;
    const princess = [2]i32{ built.princess[0] - 4, built.princess[1] + 24 };
    for ([_]combat.Move{ dives, digs, burrows, leaps }) |move| {
        for ([_][2]i32{ pot, princess }) |near| for ([_]bool{ true, false }) |bag| {
            var game = armed(1, .right);
            test_util.feet_at(&game, fixed.from_px(near));
            // he can: the same press as he stands takes it
            var stands = game;
            stands.step(test_util.press(if (bag) .bag else .interact));
            try t.expect(stands.windows.open(.bag) == bag);
            if (!bag) try t.expect(stands.carry.held != null or stands.talk != null);
            does(&game, move);
            game.step(heavy);
            game.step(with(heavy, test_util.press(if (bag) .bag else .interact)));
            errdefer std.debug.print("{t} bag {}\n", .{ move, bag });
            try t.expect(!game.windows.open(.bag));
            try t.expect(game.carry.held == null and game.talk == null);
            try t.expectEqual(move, game.player.move);
            try t.expectEqual(.attack, game.player.mode);
        };
    }
}

test "drill: below he takes nothing he passes under" {
    for ([_]bool{ true, false }) |below| {
        var game = armed(1, .right);
        if (below) does(&game, burrows);
        game.step(if (below) heavy else .empty);
        const piece = game_overworld.built.heart_piece_pos[0];
        test_util.feet_at(&game, fixed.middle(.{ piece[0], piece[1], 16, 16 }));
        const at = game.player.feet_middle() - fixed.from_px(.{ 8, 8 });
        fight_carry.spawn_drop(game.make_scene(), at, .apple);
        for (0..5) |_| game.step(if (below) heavy else .empty);
        try t.expectEqual(!below, game.progress.pieces_taken.isSet(0));
        try t.expectEqual(below, game.carry.drops.items[0].alive);
        if (below) try t.expect(game.player.niche.gone);
    }
}

test "drill: slowed he is below in every tick, and in the air in every tick" {
    var game = armed(1, .right);
    try until(&game, heavy, burrows);
    slowed(&game);
    var lagged: usize = 0;
    for (0..60) |_| {
        game.vitals.stamina = health.in_parts(20);
        game.step(with(heavy, toward(.right)));
        lagged += @intFromBool(game.player.lags);
        try t.expect(game.player.niche.gone);
    }
    try t.expect(lagged > 10);
    try until(&game, .empty, leaps);
    while (game.player.mode_ticks < 4) game.step(.empty);
    while (game.player.mode_ticks < 30) : (game.step(.empty)) {
        try t.expect(game.player.arms.lift > 0);
    }
}

test "drill: no claw finds him in the flight and the leap's first six tenths, then one does" {
    const lasts_from = fight_form_cyborg_drill.gathers;
    const Safe = struct { move: combat.Move, from: u32, to: u32 };
    const safe = [_]Safe{
        .{ .move = .light3, .from = lasts_from, .to = fight_form_cyborg_drill.lands },
        .{ .move = leaps, .from = 1, .to = 25 },
        .{ .move = hops, .from = 1, .to = 19 },
    };
    for ([_]bool{ false, true }) |slow| for (safe) |one| {
        var game = armed(2, .right);
        does(&game, one.move);
        game.player.hold = false;
        if (slow) slowed(&game);
        while (game.player.mode == .attack and game.player.move == one.move) {
            game.step(.empty);
            const tick = game.player.mode_ticks;
            if (game.player.move != one.move or tick == 0 or game.player.mode != .attack) continue;
            errdefer std.debug.print("{t} slow {} {d}\n", .{ one.move, slow, tick });
            try t.expectEqual(tick < one.from or tick >= one.to, clawed(&game));
        }
    };
}

test "drill: the dive costs him, a tap or a way below, on boards nothing; spent he has none" {
    const price = health.in_parts(6);
    for ([_]bool{ true, false }) |tap| {
        var game = armed(1, .right);
        const full = game.vitals.stamina;
        game.step(heavy);
        try t.expectEqual(full - price, game.vitals.stamina);
        for (0..60) |_| {
            game.step(if (tap) .empty else heavy);
            if (game.player.mode != .attack or game.player.move != dives) break;
            try t.expectEqual(full - price, game.vitals.stamina);
        }
        if (tap) try t.expectEqual(digs, game.player.move);
    }
    var refused = armed(1, .right);
    const boards = try edge(&refused, false, .{ -1, 0 });
    test_util.feet_at(&refused, fixed.from_px(boards.at));
    refused.vitals.stamina = health.in_parts(3);
    refused.step(heavy);
    try t.expect(refused.vitals.stamina >= health.in_parts(3));
    try t.expect(refused.player.mode != .attack);
    var tired = armed(1, .right);
    tired.vitals.stamina = 0;
    tired.step(heavy);
    try t.expect(tired.player.mode != .attack);
}

test "drill: from the earth he never dives into boards or water, he goes down before them" {
    for ([_]bool{ false, true }) |wet| for (dirs) |dir| {
        var game = armed(1, dir);
        const there = edge(&game, wet, -dir.way()) catch continue;
        const back = there.side * @as(@Vector(2, i32), @splat(12));
        test_util.feet_at(&game, fixed.from_px(there.at + back));
        errdefer std.debug.print("wet {} {t}\n", .{ wet, dir });
        try t.expect(Burrow.earth(game.make_scene()));
        does(&game, dives);
        for (0..fight_form_cyborg_drill.under + 4) |_| {
            game.step(.empty);
            try t.expect(Burrow.earth(game.make_scene()));
        }
        try t.expect(game.player.niche.gone);
        for (0..60) |_| {
            game.step(.empty);
            if (game.player.niche.gone) try t.expect(Burrow.earth(game.make_scene()));
        }
    };
}

test "drill: below water and boards stop him, slantwise he slides along them as along a wall" {
    for ([_]bool{ false, true }) |wet| {
        var met: usize = 0;
        for (dirs) |dir| {
            var game = armed(1, dir);
            const there = edge(&game, wet, -dir.way()) catch continue;
            met += 1;
            const back = there.side * @as(@Vector(2, i32), @splat(14));
            test_util.feet_at(&game, fixed.from_px(there.at + back));
            game.step(.empty);
            does(&game, burrows);
            game.step(heavy);
            const start = game;
            for (0..30) |_| {
                game.step(with(heavy, toward(dir)));
                try t.expect(game.player.niche.gone and Burrow.earth(game.make_scene()));
            }
            // down or right along the edge, three tiles of it are looked at
            const along: SheetStrip.Dir = if (dir.way()[0] == 0) .right else .down;
            game = start;
            const from = game.player.feet_middle();
            for (0..14) |_| {
                game.step(with(heavy, with(toward(dir), toward(along))));
                try t.expect(Burrow.earth(game.make_scene()));
            }
            const gone = (game.player.feet_middle() - from) * along.way();
            errdefer std.debug.print("wet {} {t}: {d}\n", .{ wet, dir, gone });
            try t.expect(@reduce(.Add, gone) > 16 * fixed.one);
        }
        try t.expect(met >= 2);
    }
}

test "drill: a big one at the edge of boards neither puts him on them nor locks him there" {
    var game = armed(1, .right);
    const there = try edge(&game, false, .{ -1, 0 });
    for ([_]i32{ 9, 12, 20 }) |off| for ([_]i32{ -2, -8, -16 }) |big| {
        var now = armed(1, .right);
        test_util.feet_at(&now, fixed.from_px(there.at - @Vector(2, i32){ off, 0 }));
        test_wheel.placed(&now, test_util.big, 1, .{.{ big, 0 }});
        now.step(.empty);
        if (!Burrow.earth(now.make_scene())) continue;
        does(&now, burrows);
        now.step(heavy);
        errdefer std.debug.print("off {d} big {d}\n", .{ off, big });
        try t.expect(Burrow.earth(now.make_scene()));
        now.mobs.state[0] = .down;
        const from = now.player.feet_middle();
        wait(&now, with(heavy, toward(.left)), 20);
        try t.expect(from[0] - now.player.feet_middle()[0] > 20 * fixed.one);
    };
}

test "drill: no blow of his goes through a wall, thrust, flight or burst; without it each does" {
    const moves = [_]combat.Move{ .light1, .light2, .light3, bores, leaps, hops };
    for (dirs) |dir| for (levels) |level| for (moves) |move| for ([_]bool{ true, false }) |wall| {
        var game = armed(level, dir);
        // off the wall by a few px, the foe right behind it
        const at = fixed.px(game.player.feet_middle());
        const middle = @divFloor(at, @Vector(2, i32){ 16, 16 }) *
            @as(@Vector(2, i32), @splat(16)) + @Vector(2, i32){ 8, 8 };
        test_util.feet_at(&game, fixed.from_px(middle));
        const out: i32 = if (dir.way()[1] == 0) 28 else 24;
        const aside = @Vector(2, i32){ dir.way()[1], dir.way()[0] };
        const across: @Vector(2, i32) = @intCast(@abs(aside));
        if (wall) for (0..9) |k| {
            const beside: i32 = (@as(i32, @intCast(k)) - 4) * 16;
            const tile = middle + dir.way() * @as(@Vector(2, i32), @splat(16)) +
                across * @as(@Vector(2, i32), @splat(beside));
            game.solid.set(game_overworld.tile_index(tile));
        };
        test_wheel.placed(&game, .crab, 1, .{.{ out, 0 }});
        does(&game, move);
        wait(&game, if (move == bores) light else .empty, 45);
        errdefer std.debug.print("{t} {d} {t} wall {}\n", .{ dir, level, move, wall });
        // seen aslant so far up or down is out of a small burst's reach
        const reach = loose_earth.burst_px(level - 1, if (move == hops) 0.55 else 1) + 10;
        const slant: f64 = if (dir.way()[0] == 0) 1.7 else 1;
        const burst = move == leaps or move == hops;
        if (!wall and burst and reach < 1 + slant * @as(f64, @floatFromInt(out))) continue;
        try t.expectEqual(wall, game.mobs.hp[0] == 10_000);
        try t.expectEqual(0, if (wall) stacks(&game, 0) else 0);
    };
}

test "drill: what the spikes cover is struck, tapped and held, by each level its own breadth" {
    const half = 10;
    for (levels) |level| for ([_]bool{ true, false }) |tap| {
        const size: f64 = if (tap) 0.55 else 1;
        const wide: i32 = @intFromFloat(loose_earth.burst_px(level - 1, size));
        // a body stands in them long before its middle does
        try t.expect(wide + half >= 24);
        var game = armed(level, .right);
        does(&game, if (tap) hops else leaps);
        test_wheel.placed(&game, .crab, 3, .{
            .{ wide + half - 2, 0 }, .{ -(wide + half - 2), 0 }, .{ wide + half + 4, 0 },
        });
        try t.expectEqual(half, @divTrunc(game.mobs.row(0).body[2], 2));
        wait(&game, .empty, 12);
        errdefer std.debug.print("level {d} tap {}\n", .{ level, tap });
        try t.expect(game.mobs.hp[0] < 10_000 and game.mobs.hp[1] < 10_000);
        try t.expectEqual(10_000, game.mobs.hp[2]);
    };
}

test "drill: thrown while it whirls it flies as any other, at every level, then whirls on" {
    for (levels) |level| for ([_]u8{ 0, 1 }) |spins| {
        var game = armed(level, .right);
        does(&game, hops);
        test_wheel.placed(&game, .crab, 1, .{.{ 6, 0 }});
        if (spins > 0) spun.give(game.make_scene(), 0, .{ .stacks = spins, .way = .{ 0.5, 0 } });
        const from = game.mobs.feet(0);
        for (0..34) |_| {
            game.step(.empty);
            const up = game.runs.drill.height_of(0, game.tick) > 3;
            try t.expect(!up or !game.statuses.spin.runs(.mob(0)));
        }
        const gone = fixed.px(game.mobs.feet(0) - from);
        errdefer std.debug.print("level {d} spins {d}: {any}\n", .{ level, spins, gone });
        try t.expect(gone[0] < -22 and gone[0] > -40);
        try t.expectEqual(@max(spins, level - 1), stacks(&game, 0));
    };
}

test "drill: a foe that whirls stays on the held bit, bitten as often as one that stands" {
    for (levels) |level| for (dirs) |dir| {
        var bites: [2]usize = @splat(0);
        for ([_]u8{ 0, 3 }, &bites) |spins, *hits| {
            var game = armed(level, dir);
            test_wheel.placed(&game, .crab, 1, .{.{ 34, 0 }});
            if (spins > 0) spun.give(game.make_scene(), 0, .{ .stacks = spins });
            try until(&game, light, bores);
            var hp = game.mobs.hp[0];
            for (0..100) |_| {
                game.vitals.stamina = 200;
                test_rockets.held_back(&game);
                game.step(with(light, toward(dir)));
                hits.* += @intFromBool(game.mobs.hp[0] < hp);
                hp = game.mobs.hp[0];
                const off = fixed.px(game.mobs.feet(0) - game.player.feet_middle());
                const aside = if (dir.way()[0] == 0) off[0] else off[1];
                errdefer std.debug.print("{t} {d} {d}: {any}\n", .{ dir, level, spins, off });
                try t.expect(@abs(aside) <= 3 and ahead(&game, 0) < 46);
            }
            if (spins == 0) continue;
            // let go its stacks are laid anew, not one was lost
            game.mobs.state[0] = .stagger;
            game.player.set_mode(.idle);
            wait(&game, .empty, 6);
            try t.expectEqual(3, stacks(&game, 0));
            try t.expect(game.statuses.spin.runs(.mob(0)));
        }
        errdefer std.debug.print("{t} {d}: {any}\n", .{ dir, level, bites });
        try t.expectEqual(bites[0], bites[1]);
    };
}

test "drill: the bit lets go of one it can not hold" {
    var game = armed(1, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 34, 0 }});
    try until(&game, light, bores);
    wait(&game, light, 4);
    try t.expect(game.runs.drill.bored);
    game.mobs.pos[0] += fixed.from_px(.{ 60, 0 });
    // a hit stop may hold some
    wait(&game, light, 7);
    try t.expect(!game.runs.drill.bored);
}

test "drill: six on his way stop the flight once, at the first; the last blow alone stops too" {
    for (levels) |level| for (dirs) |dir| {
        var game = armed(level, dir);
        test_wheel.placed(&game, .crab, 6, .{
            .{ 26, 0 }, .{ 36, 2 }, .{ 46, -2 }, .{ 56, 0 }, .{ 66, 2 }, .{ 76, -2 },
        });
        does(&game, .light3);
        var stops: usize = 0;
        var stood: usize = 0;
        var stood_still = false;
        var struck: usize = 0;
        var hp: u32 = 60_000;
        for (0..80) |_| {
            const was = game.tick;
            game.step(.empty);
            const still = game.tick == was;
            stops += @intFromBool(still and !stood_still);
            stood_still = still;
            stood += @intFromBool(still);
            var now: u32 = 0;
            for (game.mobs.hp[0..6]) |one| now += one;
            struck += @intFromBool(now < hp);
            hp = now;
        }
        errdefer std.debug.print("{t} {d}: {d} stops {d} ticks, {d} blows\n", .{
            dir, level, stops, stood, struck,
        });
        // at level 1 the first bite's and the last blow's
        try t.expectEqual(@as(usize, if (level == 1) 2 else 1), stops);
        try t.expect(stood <= 8 * stops);
        if (level > 1) try t.expect(struck >= 4);
    };
}

test "drill: at the lowest level one whirls its time out also where others stand by" {
    const rows = [_][2][2]i32{
        .{ .{ 32, 0 }, .{ 64, 0 } },  .{ .{ 32, 0 }, .{ 48, 0 } },
        .{ .{ 34, 0 }, .{ 42, 10 } }, .{ .{ 30, 4 }, .{ 40, -4 } },
    };
    for (dirs) |dir| for (rows) |row| {
        var game = armed(1, dir);
        test_wheel.placed(&game, .crab, 2, row);
        does(&game, .light3);
        while (game.player.mode_ticks < fight_form_cyborg_drill.flings + 1) game.step(.empty);
        try t.expectEqual(1, stacks(&game, 0) + stacks(&game, 1));
        errdefer std.debug.print("{t} {any}\n", .{ dir, row });
        // whom it bored it flings, the other one is not touched
        for (0..2) |i| try t.expectEqual(stacks(&game, i) == 0, game.mobs.hp[i] == 10_000);
        for (0..22) |_| {
            try t.expectEqual(1, stacks(&game, 0) + stacks(&game, 1));
            game.step(.empty);
        }
    };
}

test "drill: flying up or down he throws them to both sides of him, sideways behind him" {
    for ([_]u2{ 2, 3 }) |level| for (dirs) |dir| {
        var game = armed(level, dir);
        test_wheel.placed(&game, .crab, 3, .{ .{ 26, 0 }, .{ 42, 2 }, .{ 58, -2 } });
        does(&game, .light3);
        while (game.player.mode_ticks < fight_form_cyborg_drill.turns_round) game.step(.empty);
        for (0..3) |i| try t.expectEqual(level, stacks(&game, i));
        wait(&game, .empty, 24);
        const upright = dir.way()[0] == 0;
        var sides: [2]usize = @splat(0);
        for (0..3) |i| {
            const off = fixed.px(game.mobs.feet(i) - game.player.feet_middle());
            errdefer std.debug.print("{t} {d} {d}: {any}\n", .{ dir, level, i, off });
            if (upright) {
                try t.expect(@abs(off[0]) >= 30);
                sides[@intFromBool(off[0] > 0)] += 1;
            } else try t.expect(off[0] * dir.way()[0] <= -40);
        }
        if (upright) try t.expect(sides[0] > 0 and sides[1] > 0);
    };
}

test "drill: a roll comes on the tick a move allows it, never out of the ground before he is up" {
    const Want = struct { move: combat.Move, out_of: combat.Move };
    const wants = [_]Want{
        .{ .move = .light1, .out_of = .light1 }, .{ .move = .light2, .out_of = .light2 },
        .{ .move = .light3, .out_of = .light3 }, .{ .move = bores, .out_of = bores },
        .{ .move = dives, .out_of = hops },      .{ .move = digs, .out_of = hops },
        .{ .move = burrows, .out_of = leaps },   .{ .move = leaps, .out_of = leaps },
        .{ .move = hops, .out_of = hops },
    };
    for (levels) |level| for (wants) |want| {
        var game = armed(level, .right);
        does(&game, want.move);
        const key = key_of(want.move);
        var out_of: combat.Move = want.move;
        var at: u32 = 0;
        var cancel: u32 = 0;
        for (0..160) |tick| {
            if (game.player.mode == .roll) break;
            if (game.player.mode == .attack) {
                out_of = game.player.move;
                at = game.player.mode_ticks;
                cancel = game.player.spec().cancel_from;
            }
            game.step(if (tick % 2 == 0) with(key, test_util.press(.roll)) else key);
        }
        errdefer std.debug.print("{d} {t}: out of {t} at {d}\n", .{ level, want.move, out_of, at });
        try t.expectEqual(.roll, game.player.mode);
        try t.expectEqual(want.out_of, out_of);
        try t.expect(at + 1 >= cancel and at <= cancel + 2);
    };
}

test "drill: a flood over him ends it, he is not below as he comes to" {
    var game = armed(1, .right);
    // low water, then a spring tide's height
    game.counters.set_tide(0.5);
    test_util.feet_at(&game, fixed.from_px(.{
        @intCast(test_tide.bank(80) % world_grid.w * 16 + 8),
        @intCast(test_tide.bank(80) / world_grid.w * 16 + 8),
    }));
    game.step(.empty);
    try until(&game, heavy, burrows);
    wait(&game, heavy, 5);
    try t.expect(game.player.niche.gone);
    game.counters.set_tide(0);
    game.step(heavy);
    try t.expect(game.drowning != null);
    wait(&game, heavy, 2);
    try t.expect(!game.player.niche.gone and game.player.mode != .attack);
    try t.expectEqual(null, game.runs.drill.burrow.since);
}

test "drill: he stops before the dummy as before any big one, and strikes it once a blow" {
    for (levels) |level| for (dirs) |dir| for ([_]combat.Move{ .light1, .light3, bores }) |move| {
        var game = armed(level, dir);
        game.solid = .empty;
        const feet = Dummy.feet(game_overworld.built.dummy);
        const off = dir.way() * @as(@Vector(2, i32), @splat(34 * fixed.one));
        test_util.feet_at(&game, feet - off);
        const had = game.dummy.hits;
        does(&game, move);
        const key = if (move == bores) with(light, toward(dir)) else none;
        for (0..60) |_| {
            game.step(key);
            const gone = (feet - game.player.feet_middle()) * dir.way();
            errdefer std.debug.print("{t} {d} {t} {d}\n", .{ dir, level, move, gone });
            try t.expect(@reduce(.Add, gone) >= 9 * fixed.one);
        }
        const hits = game.dummy.hits -% had;
        errdefer std.debug.print("{t} {d} {t}: {d} hits\n", .{ dir, level, move, hits });
        const wanted: u8 = if (move == .light3 and level == 1) 2 else 1;
        if (move == bores) try t.expect(hits >= 4) else try t.expectEqual(wanted, hits);
    };
}

test "drill: a crowd he flies through comes down apart, not in one heap" {
    for ([_]SheetStrip.Dir{ .left, .right }) |dir| {
        var game = armed(2, dir);
        test_wheel.placed(&game, .crab, 4, .{ .{ 40, 0 }, .{ 52, 2 }, .{ 60, -2 }, .{ 68, 0 } });
        does(&game, .light3);
        while (game.player.mode_ticks < fight_form_cyborg_drill.lands) game.step(.empty);
        // the last one is in the air for 30 ticks still
        wait(&game, .empty, 24);
        for (0..4) |i| for (0..i) |j| {
            const off = fixed.px(game.mobs.feet(i) - game.mobs.feet(j));
            errdefer std.debug.print("{t} {d} {d}: {any}\n", .{ dir, i, j, off });
            try t.expect(@abs(off[0]) + @abs(off[1]) >= 8);
        };
        // some to each side of his way
        var sides: [2]usize = @splat(0);
        for (0..4) |i| {
            const aside = fixed.px(game.mobs.feet(i) - game.player.feet_middle())[1];
            sides[@intFromBool(aside > 0)] += @intFromBool(@abs(aside) > 8);
        }
        errdefer std.debug.print("{t} sides {any}\n", .{ dir, sides });
        try t.expect(sides[0] > 0 and sides[1] > 0);
        try t.expectEqual(4, game.runs.drill.threw);
    }
}
