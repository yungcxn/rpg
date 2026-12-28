//! the buster at its edges: walls, blows on him, presses out of time, hands that are not his

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const load = @import("../../fight/form/cyborg/load.zig");
const fight_form_cyborg_buster = @import("../../fight/form/cyborg/buster.zig");
const Dummy = @import("../../entity/Dummy.zig");
const Kind = @import("../../entity/mob.zig").Kind;
const game_overworld = @import("../../overworld.zig");
const fight_carry = @import("../fight/carry.zig");
const system_weapon = @import("../weapon.zig");
const interact = @import("../world/interact.zig");
const test_util = @import("../test_util.zig");
const test_buster = @import("test_buster.zig");
const test_wheel = @import("test_wheel.zig");
const foe = @import("foe.zig");

const armed = test_buster.armed;
const beats = test_buster.beats;
const lost = test_buster.lost;
const press_at = test_buster.press_at;
const shoots = test_buster.shoots;
const wait = test_buster.wait;
const Beat = fight_form_cyborg_buster.Beat;
const sets = fight_form_cyborg_buster.sets;
const dirs = std.enums.values(SheetStrip.Dir);
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const by_heavy = load.stages + 1;

// a wall one tile thick across his way: its near edge, px before his feet
fn walls(game: *Game, off: i32) i32 {
    const dir = game.player.dir;
    const feet = fixed.px(game.player.feet_middle());
    const on = feet + dir.way() * @as(@Vector(2, i32), @splat(off));
    const across: @Vector(2, i32) = if (dir.way()[0] != 0) .{ 0, 16 } else .{ 16, 0 };
    for (0..7) |row| {
        const aside = @as(i32, @intCast(row)) - 3;
        const at = on + across * @as(@Vector(2, i32), @splat(aside));
        game.solid.set(game_overworld.tile_index(at));
    }
    const corner = on - @mod(on, @as(@Vector(2, i32), @splat(16)));
    return switch (dir) {
        .right => corner[0] - feet[0],
        .left => feet[0] - corner[0] - 16,
        .down => corner[1] - feet[1],
        .up => feet[1] - corner[1] - 16,
    };
}

fn strikes(game: *Game, what: usize) !void {
    if (what == by_heavy) _ = try beats(game, 3) else _ = shoots(game, @intCast(what));
    for (0..260) |_| {
        game.step(.empty);
        if (game.runs.buster.worlds.any()) continue;
        for (&game.runs.buster.spheres) |*sphere| {
            if (sphere.phase != .none and sphere.phase != .bursts) break;
        } else return;
    }
    return error.NeverEnds;
}

test "buster: a wall takes shot and sphere: at the muzzle, on their way, the foe before it struck" {
    for (dirs) |dir| for (0..by_heavy + 1) |what| for ([_]i32{ 14, 30, 60 }) |off| {
        // behind the wall, against it
        var game = armed(3, dir);
        var edge = walls(&game, off);
        test_wheel.placed(&game, .crab, 1, .{.{ edge + 16 + 9, 0 }});
        errdefer std.debug.print("M {t} {d} {d} edge {d}\n", .{ dir, what, off, edge });
        // the burst's blades cut round a corner, shot and hammers never
        if (what == by_heavy) {
            const sphere = try beats(&game, 3);
            while (sphere.phase != .bursts) game.step(.empty);
        } else try strikes(&game, what);
        try t.expectEqual(0, lost(&game, 0));

        // it leaves his hand on this side of the wall
        game = armed(3, dir);
        edge = walls(&game, off);
        const feet = fixed.px_float(game.player.feet_middle());
        const out = if (what == by_heavy) blk: {
            const sphere = try beats(&game, 0);
            break :blk sphere.hung;
        } else blk: {
            const world = shoots(&game, @intCast(what));
            while (world.phase == .flies) game.step(.empty);
            try t.expect(world.phase == .spent and world.walled);
            break :blk world.from;
        };
        const ahead = dir.ahead();
        const far = (out[0] - feet[0]) * ahead[0] + (out[1] - feet[1]) * ahead[1];
        try t.expect(far > 0 and far <= @as(f32, @floatFromInt(edge)));

        // before it
        if (off < 60) continue;
        game = armed(3, dir);
        edge = walls(&game, off);
        test_wheel.placed(&game, .crab, 1, .{.{ edge - 9, 0 }});
        try strikes(&game, what);
        try t.expect(lost(&game, 0) >= ([_]u16{ 5, 10, 20, 30, 40, 60, 62 })[what]);
    };
}

test "buster: along a wall at his side shot and sphere go their whole way" {
    for (dirs) |dir| for ([_]i32{ -1, 1 }) |side| for ([_]usize{ 0, 5, by_heavy }) |what| {
        var game = armed(3, dir);
        game.solid = .empty;
        // pressed against it by the stick
        const across: @Vector(2, i32) = if (dir.way()[0] != 0) .{ 0, 16 } else .{ 16, 0 };
        const near = across * @as(@Vector(2, i32), @splat(side));
        const feet = fixed.px(game.player.feet_middle());
        for (0..24) |n| {
            const along = dir.way() * @as(@Vector(2, i32), @splat(@as(i32, @intCast(n)) * 16 - 64));
            game.solid.set(game_overworld.tile_index(feet + near + along));
        }
        game.player.move_by(near * @as(@Vector(2, i32), @splat(fixed.one)), &game.solid);
        const range: f32 = if (what == by_heavy) blk: {
            const sphere = try beats(&game, 0);
            while (sphere.phase == .creeps) game.step(.empty);
            break :blk sphere.way - 100;
        } else blk: {
            const world = shoots(&game, @intCast(what));
            while (world.phase == .flies) game.step(.empty);
            break :blk world.way - 90;
        };
        errdefer std.debug.print("M {t} {d} {d}: {d}\n", .{ dir, side, what, range });
        try t.expect(range > 0);
    };
}

test "buster: it goes through a foe for the next one, not for one behind a wall" {
    for (dirs) |dir| {
        var game = armed(3, dir);
        const edge = walls(&game, 80);
        test_wheel.placed(&game, .crab, 2, .{ .{ 44, 0 }, .{ edge + 16 + 9, 0 } });
        const world = shoots(&game, load.stages);
        wait(&game, .empty, 120);
        try t.expect(!world.passed);
        try t.expectEqual(60, lost(&game, 0));

        game = armed(3, dir);
        _ = walls(&game, 80);
        test_wheel.placed(&game, .crab, 2, .{ .{ 44, 0 }, .{ edge + 16 + 9, 0 } });
        const sphere = try beats(&game, 3);
        wait(&game, .empty, 200);
        try t.expect(!sphere.passed);
        try t.expectEqual(62, lost(&game, 0));
    }
}

test "buster: a heavy waiting as he is hurt hangs a sphere that stays till its press" {
    for ([_][2]i32{ .{ 12, 0 }, .{ 10, 10 }, .{ -12, 0 } }) |off| {
        var game = armed(1, .right);
        game.step(light);
        wait(&game, .empty, 6);
        game.step(heavy);
        test_buster.clawed_from(&game, off);
        try press_at(&game, 0, Beat.touches(0));
        const sphere = game.runs.buster.held_sphere().?;
        try t.expectEqual(1, sphere.rings);
        try t.expectEqual(fight_form_cyborg_buster.blow, game.player.move);
    }
}

test "buster: the sphere gone from under his hands he is free at once" {
    var game = armed(3, .right);
    game.step(heavy);
    wait(&game, .empty, Beat.born + 8);
    system_weapon.reset(game.make_scene(), &game.runs);
    wait(&game, .empty, 3);
    try t.expectEqual(.idle, game.player.mode);
}

test "buster: a jaw missed late or early, the heavy pressed once waits till that sphere is gone" {
    for (0..3) |rings| for (0..8) |how| {
        const late, const foe_near, const mashed = .{ how & 1 > 0, how & 2 > 0, how & 4 > 0 };
        var game = armed(3, .right);
        if (foe_near) test_wheel.placed(&game, .crab, 1, .{.{ 28, 0 }});
        game.step(heavy);
        game.step(.empty);
        for (0..rings) |k| try press_at(&game, @intCast(k), Beat.touches(@intCast(k)));
        const buster = &game.runs.buster;
        while (buster.held_sphere() == null) game.step(.empty);
        const missed = buster.held_sphere().?;
        const k: u2 = @intCast(rings);
        if (!late) try press_at(&game, k, Beat.keeps(k) - 2);
        while (!missed.crept) game.step(.empty);
        // mashed on
        var dead: usize = 0;
        while (buster.mine == null) : (dead += 1) {
            game.step(if (if (mashed) dead % 3 == 0 else dead == 4) heavy else .empty);
            try t.expect(dead < 120);
            if (missed.phase != .creeps and missed.phase != .sticks) continue;
            const off = @abs(missed.at[0] - missed.hung[0]);
            if (game.player.move == sets and game.player.mode == .attack) try t.expect(off >= 12);
        }
        // a bare one pops on the foe at once
        try t.expect(dead > if (foe_near and rings == 0) @as(usize, 2) else 30);
        try t.expect(buster.held_sphere().? != missed);
    };
}

test "buster: a load let go in the beat waits for his hands, no press or dash takes it" {
    for ([_]bool{ true, false }) |rolls| {
        var game = armed(3, .right);
        wait(&game, light, load.at[1] + 1);
        game.step(light.unionWith(heavy));
        wait(&game, light, 20);
        game.step(.empty);
        try t.expectEqual(2, game.player.arms.release_stage.?);
        if (rolls) game.step(test_util.press(.roll)) else {
            try press_at(&game, 0, Beat.touches(0));
        }
        const worlds = &game.runs.buster.worlds;
        for (0..300) |_| {
            if (worlds.any()) break;
            game.step(.empty);
        }
        try t.expectEqual(2, worlds.list[0].stage);
        // spent it is gone for good
        wait(&game, .empty, 200);
        try t.expect(!worlds.any());
        try t.expectEqual(null, game.player.arms.release_stage);
    }
}

test "buster: a load waiting as he changes back is gone" {
    var game = armed(3, .right);
    wait(&game, light, load.at[0] + 1);
    game.player.arms.release_stage = 1;
    game.player.set_mode(.morph);
    game.player.morph_to = .human;
    wait(&game, .empty, 2);
    try t.expectEqual(null, game.player.arms.release_stage);
}

test "buster: a big foe felled between two hammers: the rings left slam in their pace" {
    for (2..4) |level| for (0..46) |at| {
        var game = armed(@intCast(level), .right);
        test_wheel.placed(&game, test_util.big, 1, .{.{ 70, 0 }});
        const sphere = try beats(&game, @intCast(level));
        while (sphere.phase != .sticks) game.step(.empty);
        while (sphere.age < at) game.step(.empty);
        game.mobs.fall(0);
        while (sphere.phase == .sticks) game.step(.empty);
        try t.expectEqual(sphere.rings, sphere.slammed);
        for (1..level) |k| {
            try t.expectEqual(16, sphere.slams[k].clock - sphere.slams[k - 1].clock);
        }
    };
}

test "buster: the foe it went through keeps its blows where it stood, the next has its own" {
    var game = armed(3, .right);
    test_wheel.placed(&game, .crab, 2, .{ .{ 50, 0 }, .{ 78, 0 } });
    const feet = fixed.px_float(game.mobs.feet(0));
    const world = shoots(&game, load.stages);
    while (!world.passed) game.step(.empty);
    while (world.phase != .lands) game.step(.empty);
    try t.expectApproxEqAbs(feet[0], world.foe_through_at.?[0], 6);
    try t.expect(world.foe_at.?[0] > feet[0] + 14);
}

test "buster: a kite no grab takes is never noted as thrown" {
    var game = armed(3, .right);
    test_wheel.placed(&game, .kite, 1, .{.{ 50, 0 }});
    const buster = &game.runs.buster;
    buster.tosses.fling(.of(game.make_scene(), &game.runs.knocks), 0, .{
        .way = .{ fixed.one, 0 },
        .px = 8,
        .up = 20,
        .ticks = 30,
    });
    for (&buster.tosses.list) |*toss| try t.expect(!toss.live);
}

test "buster: only what a grab took is drawn in the air" {
    for (std.enums.values(Kind)) |kind| for (0..by_heavy + 1) |what| {
        var game = armed(3, .right);
        test_wheel.placed(&game, kind, 1, .{.{ 50, 0 }});
        game.mobs.timer[0] = 1;
        game.vitals.health = 200;
        if (what == by_heavy) _ = beats(&game, 3) catch {} else _ = shoots(&game, @intCast(what));
        for (0..260) |_| {
            game.step(.empty);
            if (game.runs.buster.height(0, game.tick) < 2 or !game.mobs.alive(0)) continue;
            try t.expect(foe.gripped(&game.mobs, 0) or game.mobs.state[0] == .blind);
        }
    };
}

test "buster, punch: a talk or the bag holds a load, a pot in his hands drops it" {
    const What = enum { bag, talk, pot };
    for ([_]@TypeOf(armed(1, .right).player.arms.held){ .buster, .punch }) |arm| {
        for (std.enums.values(What)) |what| {
            var game = armed(3, .right);
            game.skilltree.set_blade_level(.punch, 3);
            game.player.arms.held = arm;
            const player = &game.player;
            wait(&game, light, load.at[0] + 8);
            const had = player.arms.charge;
            switch (what) {
                .bag => game.step(light.unionWith(test_util.press(.bag))),
                .talk => interact.talk_to(game.make_scene(), &game.talk, .princess),
                .pot => fight_carry.lift(game.make_scene(), 0),
            }
            for (0..40) |k| {
                game.step(if (k < 20) light else .empty);
                try t.expect(player.mode != .attack);
                if (what == .pot) try t.expectEqual(0, player.arms.charge) else {
                    try t.expectApproxEqAbs(@as(f32, @floatFromInt(had)), @as(
                        f32,
                        @floatFromInt(player.arms.charge),
                    ), 1);
                }
            }
            switch (what) {
                .bag => game.step(test_util.press(.bag)),
                .talk => game.talk = null,
                .pot => {
                    try t.expect(game.carry.held != null);
                    continue;
                },
            }
            wait(&game, .empty, 2);
            try t.expectEqual(1, load.stage_of_move(player.move));
            try t.expectEqual(.attack, player.mode);
        }
    }
}

test "buster: hurt before the shot is out costs him the shot, no stamina" {
    var game = armed(3, .right);
    wait(&game, light, load.at[load.stages - 1] + 1);
    const had = game.vitals.stamina;
    game.step(.empty);
    test_buster.clawed(&game);
    wait(&game, .empty, 40);
    try t.expect(!game.runs.buster.worlds.any());
    try t.expect(game.vitals.stamina >= had);
}

test "buster: hurt with the key still down the load and its clock begin again" {
    var game = armed(3, .right);
    wait(&game, light, load.at[load.stages - 1] + 60);
    const buster = &game.runs.buster;
    try t.expect(buster.load_clock > load.at[load.stages - 1] + 50);
    try t.expectApproxEqAbs(59, @as(f32, @floatFromInt(buster.load_age)), 1);
    test_buster.clawed(&game);
    wait(&game, light, 3);
    try t.expectEqual(game.player.arms.charge, buster.load_clock);
    try t.expect(buster.load_clock <= 3);
}

test "buster: the dummy takes a stage's blows, the sphere's touch, hammers and burst" {
    for (dirs) |dir| for (0..by_heavy + 1) |what| {
        var game = armed(3, dir);
        game.solid = .empty;
        const off = dir.way() * @as(@Vector(2, i32), @splat(fixed.sub(50)));
        test_util.feet_at(&game, Dummy.feet(game_overworld.built.dummy) - off);
        const had = game.dummy.hits;
        try strikes(&game, what);
        try t.expectEqual(([_]u8{ 1, 2, 2, 2, 3, 4, 5 })[what], game.dummy.hits -% had);
    };
}

test "every arm: a talk, the bag or a pot lifted is no key let go, held on he goes on with it" {
    const What = enum { bag, talk, pot };
    for (std.enums.values(@TypeOf(armed(1, .right).player.arms.held))) |arm| {
        for ([_]bool{ true, false }) |by_light| for (std.enums.values(What)) |what| {
            var game = armed(3, .right);
            const player = &game.player;
            player.arms.held = arm;
            game.skilltree.set_blade_level(player.fighter(), 3);
            const own = player.keys() orelse continue;
            const held = (if (by_light) own.light.hold else own.heavy.hold) orelse continue;
            const key = if (by_light) light else heavy;
            for (0..200) |_| {
                if (player.mode == .attack and player.move == held) break;
                game.step(key);
            } else continue;
            errdefer std.debug.print("M {t} {} {t}\n", .{ arm, by_light, what });
            switch (what) {
                .bag => game.step(key.unionWith(test_util.press(.bag))),
                .talk => interact.talk_to(game.make_scene(), &game.talk, .princess),
                .pot => fight_carry.lift(game.make_scene(), 0),
            }
            try t.expect(player.hold);
            const blind: usize = if (what == .pot) 3 else 8;
            for (0..blind) |_| {
                game.step(key);
                try t.expect(player.hold);
            }
            // up while they are not his: let go as they come back
            for (0..60) |_| {
                switch (what) {
                    .bag => if (game.windows.open(.bag)) game.step(test_util.press(.bag)),
                    .talk => game.talk = null,
                    .pot => {},
                }
                game.step(.empty);
                if (!player.hold) break;
            } else return error.NeverLetGo;
        };
    }
}
