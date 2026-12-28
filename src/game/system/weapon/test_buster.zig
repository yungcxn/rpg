//! the buster in the real game: shots by stage, the beat, the sphere in a foe, its burst

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const load = @import("../../fight/form/cyborg/load.zig");
const health = @import("../../player/health.zig");
const hurt = @import("../fight/hurt.zig");
const fight_form_cyborg_buster = @import("../../fight/form/cyborg/buster.zig");
const input_control = @import("../../input/control.zig");
const Kind = @import("../../entity/mob.zig").Kind;
const system_weapon = @import("../weapon.zig");
const test_util = @import("../test_util.zig");
const test_rockets = @import("test_rockets.zig");
const test_wheel = @import("test_wheel.zig");
const Worlds = @import("Buster/Worlds.zig");
const Sphere = @import("Buster/Sphere.zig");
const flown = @import("Buster/flown.zig");

const Beat = fight_form_cyborg_buster.Beat;
const sets = fight_form_cyborg_buster.sets;
const blow = fight_form_cyborg_buster.blow;
const calls = fight_form_cyborg_buster.calls;
const slips = fight_form_cyborg_buster.slips;
const dirs = std.enums.values(SheetStrip.Dir);
const levels = [_]u2{ 1, 2, 3 };
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);

pub fn armed(level: u2, dir: SheetStrip.Dir) Game {
    var game: Game = Game.init();
    game.mobs.n = 0;
    game.skilltree.arms_undrawn = true;
    game.skilltree.set_blade_level(.buster, level);
    game.player.form = .cyborg;
    game.player.arms.held = .buster;
    game.player.dir = dir;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    return game;
}

pub fn wait(game: *Game, down: input_control.Actions, ticks: usize) void {
    for (0..ticks) |_| game.step(down);
}

// a shot of `stage` right out of the muzzle
pub fn shoots(game: *Game, stage: u3) *Worlds.World {
    game.player.set_mode(.attack);
    game.player.follow(load.release(stage));
    while (true) {
        game.step(.empty);
        for (&game.runs.buster.worlds.list) |*world| {
            if (world.phase != .none and world.aloft == 0) return world;
        }
    }
}

// the press he makes as he sees `tick` of the move of jaw k
pub fn press_at(game: *Game, k: u2, tick: u32) !void {
    for (0..200) |_| {
        if (game.player.mode == .attack and game.player.move == Beat.jaws[k] and
            game.player.mode_ticks == tick)
        {
            game.step(heavy);
            return game.step(.empty);
        }
        game.step(.empty);
    }
    return error.NoSuchTick;
}

// the heavy with `rings` presses in time, then none
pub fn beats(game: *Game, rings: u2) !*Sphere {
    game.step(heavy);
    game.step(.empty);
    for (0..rings) |k| try press_at(game, @intCast(k), Beat.touches(@intCast(k)));
    for (0..200) |_| {
        for (&game.runs.buster.spheres) |*sphere| switch (sphere.phase) {
            .held, .flies, .creeps, .sticks, .pops => return sphere,
            .none, .hangs, .bursts, .spent => {},
        };
        game.step(.empty);
    }
    return error.NeverLeft;
}

/// a claw from right before him
pub fn clawed(game: *Game) void {
    clawed_from(game, .{ 12, 0 });
}

pub fn clawed_from(game: *Game, off: [2]i32) void {
    const from = game.player.feet_middle() + fixed.from_px(off);
    _ = hurt.by_mob(game.make_scene(), 5, from, .claw);
}

pub fn lost(game: *const Game, i: usize) u16 {
    return 10_000 - game.mobs.hp[i];
}

test "buster: held the light loads as he walks, runs and dashes, to the stage his level opens" {
    const run = light.unionWith(test_util.press(.right)).unionWith(test_util.press(.run));
    for (levels) |level| {
        var game = armed(level, .right);
        wait(&game, light, 40);
        try t.expectEqual(.idle, game.player.mode);
        const from = game.player.pos[0];
        wait(&game, run, 20);
        try t.expect(game.player.pos[0] > from + fixed.from_px(.{ 10, 0 })[0]);
        game.step(run.unionWith(test_util.press(.roll)));
        try t.expectEqual(.roll, game.player.mode);
        try t.expectEqual(1, game.player.charge_stage());
        wait(&game, light, load.at[load.stages - 1]);
        try t.expectEqual(load.cap(level), game.player.charge_stage());
        const clock = game.runs.buster.load_clock;
        try t.expect(clock > load.at[load.stages - 1]);
        wait(&game, .empty, 4);
        const world = &game.runs.buster.worlds.list[0];
        try t.expectEqual(load.cap(level), world.stage);
        // the bodies go on round it from where they were
        try t.expect(world.clock > clock);
        try t.expectEqual(0, game.runs.buster.load_clock);
    }
}

test "buster: a tap is the small shot; a release costs stamina, a longer load more" {
    var before: u32 = 0;
    for (0..load.stages + 1) |stage| {
        var game = armed(3, .right);
        wait(&game, light, if (stage == 0) 3 else load.at[stage - 1] + 1);
        const stamina = game.vitals.stamina;
        wait(&game, .empty, 3);
        const world = &game.runs.buster.worlds.list[0];
        try t.expectEqual(Worlds.World.Phase.flies, world.phase);
        try t.expectEqual(stage, world.stage);
        const cost = stamina - game.vitals.stamina;
        try t.expect(cost > before);
        before = cost;
    }
}

test "buster: each shot leaves the muzzle, flies slow then fast, and is spent at its range" {
    for (dirs) |dir| for (0..load.stages + 1) |stage| {
        var game = armed(3, dir);
        game.solid = .empty;
        const world = shoots(&game, @intCast(stage));
        const from = world.at;
        const first = blk: {
            game.step(.empty);
            break :blk world.speed();
        };
        var last = first;
        while (world.phase == .flies) {
            last = world.speed();
            game.step(.empty);
        }
        try t.expect(world.phase == .spent and !world.walled);
        try t.expect(last > if (stage == 0) first else 1.5 * first);
        const gone = @abs(world.at[0] - from[0]) + @abs(world.at[1] - from[1]);
        try t.expectApproxEqAbs(flown.ranges[stage], gone, 6);
        const ahead = dir.ahead();
        const on = (world.at[0] - from[0]) * ahead[0] + (world.at[1] - from[1]) * ahead[1];
        try t.expectApproxEqAbs(gone, on, 0.01);
        wait(&game, .empty, 100);
        try t.expectEqual(.none, world.phase);
    };
}

test "buster: a stage's blows take its harm in all, a small and a big foe, the core first" {
    const harms = [_]u16{ 5, 10, 20, 30, 40, 60 };
    const many = [_]u8{ 1, 2, 2, 2, 3, 4 };
    const kinds = [_]Kind{ .crab, test_util.big };
    for (kinds) |kind| for (dirs) |dir| for (harms, many, 0..) |harm, n, stage| {
        var game = armed(3, dir);
        test_wheel.placed(&game, kind, 1, .{.{ 60, 0 }});
        const world = shoots(&game, @intCast(stage));
        while (world.phase == .flies) game.step(.empty);
        try t.expectEqual(.lands, world.phase);
        try t.expect(lost(&game, 0) > 0);
        var seen: u8 = 1;
        var was = lost(&game, 0);
        for (0..40) |_| {
            game.step(.empty);
            if (lost(&game, 0) > was) {
                try t.expectEqual(([_]u16{ 0, 10, 18, 26 })[seen], world.age);
                seen += 1;
            }
            was = lost(&game, 0);
        }
        try t.expectEqual(n, seen);
        try t.expectEqual(harm, was);
    };
}

test "buster: a foe before the muzzle is struck as the shot leaves" {
    for (dirs) |dir| {
        var game = armed(3, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ 12, 0 }});
        _ = shoots(&game, 5);
        try t.expect(lost(&game, 0) > 0);
    }
}

test "buster: the full load goes through a small foe only if another stands behind it" {
    for (dirs) |dir| {
        var game = armed(3, dir);
        test_wheel.placed(&game, .crab, 2, .{ .{ 50, 0 }, .{ 96, 0 } });
        const world = shoots(&game, 5);
        wait(&game, .empty, 90);
        try t.expect(world.passed);
        try t.expectEqual(@as(u16, 12 + 24), lost(&game, 0));
        try t.expectEqual(@as(u16, 60), lost(&game, 1));

        game = armed(3, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ 50, 0 }});
        const alone = shoots(&game, 5);
        wait(&game, .empty, 90);
        try t.expect(!alone.passed);
        try t.expectEqual(@as(u16, 60), lost(&game, 0));

        // a big one stops it
        game = armed(3, dir);
        test_wheel.placed(&game, test_util.big, 2, .{ .{ 50, 0 }, .{ 110, 0 } });
        _ = shoots(&game, 5);
        wait(&game, .empty, 90);
        try t.expectEqual(@as(u16, 60), lost(&game, 0));
        try t.expectEqual(@as(u16, 0), lost(&game, 1));
    }
}

test "buster: taps as fast as they go off never take a shot's place that still flies" {
    var game = armed(3, .right);
    for (0..400) |tick| {
        game.vitals.stamina = health.in_parts(20);
        game.step(if (tick % 6 < 3) light else .empty);
        var left: usize = 0;
        for (&game.runs.buster.worlds.list) |*world| left += @intFromBool(world.phase == .none);
        try t.expect(left > 0);
    }
}

test "buster: a press lands his fist as long as the claws are lit, one just before at their bite" {
    for (Beat.jaws, 0..) |_, at| {
        const k: u2 = @intCast(at);
        // no press mashed out of the last one is kept, the sign can be answered by who waits for it
        try t.expect(Beat.keeps(k) > Beat.opens(k) and Beat.lets_go(k) >= Beat.touches(k) + 18);
        for (Beat.keeps(k) - 3..Beat.lets_go(k) + 3) |tick| {
            var game = armed(3, .right);
            game.step(heavy);
            game.step(.empty);
            for (0..k) |one| try press_at(&game, @intCast(one), Beat.touches(@intCast(one)));
            const sphere = game.runs.buster.held_sphere();
            const good = tick >= Beat.keeps(k) and tick <= Beat.lets_go(k);
            // past the window the jaw is broken before the press comes
            press_at(&game, k, @intCast(tick)) catch |err| {
                try t.expect(tick > Beat.lets_go(k));
                try t.expectEqual(error.NoSuchTick, err);
                continue;
            };
            const own = sphere orelse game.runs.buster.held_sphere();
            if (good) {
                // a kept one lands with the bite, and is seen to wait
                while (game.player.move == Beat.jaws[k]) {
                    try t.expect(game.runs.buster.early);
                    try t.expect(game.player.mode_ticks <= Beat.touches(k));
                    game.step(.empty);
                }
                try t.expect(!game.runs.buster.early);
                try t.expectEqual(k + 1, own.?.rings);
                try t.expect(game.player.move == if (k == 2) blow else Beat.jaws[k + 1]);
            } else try t.expectEqual(slips, game.player.move);
        }
    }
}

test "buster: a hit stop in the beat takes the jaw with it, a press in it counts as seen" {
    for ([_]struct { u16, bool }{ .{ 0, true }, .{ 18, true }, .{ 19, false } }) |row| {
        var game = armed(1, .right);
        game.step(heavy);
        const seen = Beat.touches(0) + row[0];
        while (game.player.mode_ticks < seen and game.player.move == sets) game.step(.empty);
        game.juice.hit_stop = 6;
        wait(&game, .empty, 3);
        game.step(heavy);
        wait(&game, .empty, 4);
        try t.expectEqual(row[1], game.player.move == blow);
    }
}

test "buster: mashed before the jaw stands there nothing breaks; too early in it, it does" {
    var game = armed(2, .right);
    game.step(heavy);
    while (game.player.mode_ticks < Beat.opens(0)) {
        game.step(.empty);
        if (game.player.mode_ticks < Beat.opens(0)) game.step(heavy);
    }
    try t.expectEqual(sets, game.player.move);
    game.step(.empty);
    game.step(heavy);
    try t.expectEqual(slips, game.player.move);
    try t.expect(game.runs.buster.slip.live and game.runs.buster.slip.near < 0.2);
}

test "buster: the last ring of his level brings the blow; feet and sphere stand still till then" {
    for (levels) |level| for (dirs) |dir| {
        var game = armed(level, dir);
        const stood = game.player.pos;
        game.step(heavy);
        game.step(.empty);
        for (0..level) |k| {
            try t.expectEqual(stood, game.player.pos);
            try press_at(&game, @intCast(k), Beat.touches(@intCast(k)));
        }
        const sphere = game.runs.buster.held_sphere().?;
        const hung = sphere.at;
        try t.expectEqual(level, sphere.rings);
        try t.expectEqual(blow, game.player.move);
        while (sphere.phase == .hangs) game.step(.empty);
        try t.expectEqual(.held, sphere.phase);
        try t.expectEqual(@as(u32, Beat.struck), game.player.mode_ticks);
        try t.expectEqual(hung, sphere.at);
        // he went back, out of the way of his own great fist
        const back = (game.player.pos - stood) * dir.way();
        try t.expect(@reduce(.Add, back) < 0);
        while (sphere.phase == .held) game.step(.empty);
        try t.expect(sphere.phase == .flies and !sphere.crept);
    };
}

test "buster: not pressed the jaw breaks, the sphere creeps off with the rings it has" {
    for (0..3) |n| for (dirs) |dir| {
        var game = armed(3, dir);
        const sphere = try beats(&game, @intCast(n));
        try t.expect(sphere.crept);
        try t.expectEqual(n, sphere.rings);
        wait(&game, .empty, 28);
        try t.expect(sphere.way > 1 and sphere.way < 3.5);
        try t.expect(game.runs.buster.mine == null);
        for (0..200) |_| game.step(.empty);
        try t.expectEqual(.none, sphere.phase);
    };
}

// touch, a hammer a ring, the burst; bare it only pushes
fn whole_harm(rings: usize) u16 {
    return ([_]u16{ 6, 6 + 10 + 14, 6 + 20 + 18, 6 + 30 + 26 })[rings];
}

test "buster: in the foe a hammer a ring, then the burst; left to itself as strong as its rings" {
    for ([_]Kind{ .crab, test_util.big }) |kind| for (dirs) |dir| for (0..4) |rings| {
        for ([_]bool{ false, true }) |struck| {
            if (struck and rings == 0 or !struck and rings == 3) continue;
            var game = armed(if (struck) @intCast(rings) else 3, dir);
            test_wheel.placed(&game, kind, 1, .{.{ 62, 0 }});
            const sphere = try beats(&game, @intCast(rings));
            try t.expectEqual(!struck, sphere.crept);
            for (0..260) |_| {
                test_rockets.held_back(&game);
                game.step(.empty);
            }
            try t.expectEqual(whole_harm(rings), lost(&game, 0));
            try t.expectEqual(.none, sphere.phase);
        }
    };
}

test "buster: a big foe is driven back a step by each hammer and never leaves the ground" {
    for (dirs) |dir| {
        var game = armed(3, dir);
        test_wheel.placed(&game, test_util.big, 1, .{.{ 70, 0 }});
        const sphere = try beats(&game, 3);
        while (sphere.phase != .sticks) game.step(.empty);
        var was = game.mobs.pos[0];
        for (1..4) |ring| {
            while (sphere.slammed < ring) game.step(.empty);
            const way = (game.mobs.pos[0] - was) * dir.way();
            if (ring > 1) try t.expect(@reduce(.Add, way) > fixed.sub(3));
            was = game.mobs.pos[0];
        }
        while (sphere.phase != .none) {
            game.step(.empty);
            try t.expectEqual(0, game.runs.buster.height(0, game.tick));
        }
    }
}

test "buster: three rings go through a small foe to the one behind, the burst cuts both sides" {
    for (dirs) |dir| {
        var game = armed(3, dir);
        test_wheel.placed(&game, .crab, 3, .{ .{ 40, 0 }, .{ 78, 0 }, .{ 78, 34 } });
        const sphere = try beats(&game, 3);
        wait(&game, .empty, 260);
        try t.expect(sphere.passed);
        try t.expect(lost(&game, 0) >= 8);
        try t.expect(lost(&game, 1) >= whole_harm(3));
        try t.expect(lost(&game, 2) >= 16);
    }
}

test "buster: a foe thrown back never lands on him nor hurts him as it comes down" {
    for (levels) |level| for (dirs) |dir| {
        var game = armed(level, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ 26, 0 }});
        const had = game.vitals.health;
        const sphere = try beats(&game, level);
        while (sphere.phase != .bursts) game.step(.empty);
        var flew = false;
        for (0..60) |_| {
            game.step(.empty);
            if (game.runs.buster.height(0, game.tick) == 0) continue;
            flew = true;
            const off = fixed.len(game.mobs.feet(0) - game.player.feet_middle());
            try t.expect(off > fixed.sub(14));
        }
        try t.expect(flew);
        try t.expectEqual(had, game.vitals.health);
    };
}

test "buster: a foe gone through close before him comes down clear of him" {
    for (dirs) |dir| {
        var game = armed(3, dir);
        test_wheel.placed(&game, .crab, 2, .{ .{ 20, 0 }, .{ 80, 0 } });
        const sphere = try beats(&game, 3);
        while (!sphere.passed) game.step(.empty);
        for (0..24) |_| {
            game.step(.empty);
            const off = fixed.len(game.mobs.feet(0) - game.player.feet_middle());
            try t.expect(off > fixed.sub(16));
        }
    }
}

test "buster: a foe felled in the middle: shot and sphere run to their end, no blow on the dead" {
    for (dirs) |dir| for (0..4) |after| {
        var game = armed(3, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ 62, 0 }});
        const sphere = try beats(&game, 3);
        // hot, its shield is split by the next blow: touch, hammer or burst
        while (after > 0 and sphere.slammed < after) game.step(.empty);
        game.mobs.shield[0].heat();
        while (game.mobs.alive(0)) game.step(.empty);
        try t.expect(sphere.phase == if (after == 3) Sphere.Phase.bursts else .sticks);
        const at = sphere.at;
        wait(&game, .empty, 40);
        try t.expectEqual(3, sphere.slammed);
        try t.expectEqual(at, sphere.at);
        wait(&game, .empty, 140);
        try t.expectEqual(.none, sphere.phase);

        game = armed(3, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ 62, 0 }});
        const world = shoots(&game, 5);
        while (world.landed < after) game.step(.empty);
        game.mobs.shield[0].heat();
        wait(&game, .empty, 200);
        try t.expectEqual(.none, world.phase);
        try t.expect(!game.mobs.alive(0));
    };
}

test "buster: a foe torn away from the sphere takes no more of it" {
    var game = armed(3, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 62, 0 }});
    const sphere = try beats(&game, 3);
    while (sphere.phase != .sticks) game.step(.empty);
    const at = sphere.at;
    const had = lost(&game, 0);
    game.mobs.pos[0] += fixed.from_px(.{ 0, 100 });
    wait(&game, .empty, 100);
    try t.expectEqual(had, lost(&game, 0));
    try t.expectApproxEqAbs(at[1], sphere.at[1], 1);
    try t.expectEqual(null, sphere.on);
}

test "buster: every kind of foe, awake: sphere and full load run to their end, he is not caught" {
    for (std.enums.values(Kind)) |kind| for ([_]bool{ true, false }) |by_sphere| {
        var game = armed(3, .right);
        test_wheel.placed(&game, kind, 1, .{.{ 62, 0 }});
        game.mobs.timer[0] = 1;
        game.vitals.health = 200;
        if (by_sphere) {
            // it may well strike him out of the beat
            _ = beats(&game, 3) catch {};
        } else _ = shoots(&game, 5);
        for (0..400) |_| {
            game.step(.empty);
            for (&game.runs.buster.spheres) |*sphere| {
                if (sphere.phase != .sticks or sphere.on == null) continue;
                const off = fixed.px_float(game.mobs.feet(0)) - @as(@Vector(2, f32), sphere.at);
                try t.expect(@reduce(.Add, off * off) < 48 * 48);
            }
        }
        for (&game.runs.buster.spheres) |*sphere| try t.expectEqual(.none, sphere.phase);
        try t.expect(!game.runs.buster.worlds.any());
    };
}

test "buster: rolled away, hurt or hurt with a press waiting: the sphere leaves with its rings" {
    const Why = enum { roll, hurt, hurt_pressed, steady_pressed };
    for (std.enums.values(Why)) |why| for (0..3) |rings| {
        var game = armed(3, .right);
        game.step(heavy);
        game.step(.empty);
        for (0..rings) |k| try press_at(&game, @intCast(k), Beat.touches(@intCast(k)));
        wait(&game, .empty, 16);
        const sphere = game.runs.buster.held_sphere().?;
        try t.expectEqual(.hangs, sphere.phase);
        switch (why) {
            .roll => game.step(test_util.press(.roll)),
            .hurt, .hurt_pressed, .steady_pressed => {
                const from = game.player.feet_middle() + fixed.from_px(.{ 12, 0 });
                try t.expect(hurt.by_mob(game.make_scene(), 5, from, .claw));
                if (why != .hurt) game.player.buffered = .heavy;
                // not thrown off his feet: the next press alone tells
                if (why == .steady_pressed) game.player.knock = .{ 0, 0 };
                game.step(.empty);
            },
        }
        wait(&game, .empty, 2);
        try t.expectEqual(.creeps, sphere.phase);
        try t.expectEqual(rings, sphere.rings);
        try t.expect(game.runs.buster.held_sphere() != sphere);
    };
}

test "buster: hurt or rolled in any of its moves he is free of it and what flies flies on" {
    const own = [_]combat.Move{
        .light1,
        .stage5,
        sets,
        Beat.jaws[1],
        Beat.jaws[2],
        blow,
        calls,
        slips,
        fight_form_cyborg_buster.shuts,
        fight_form_cyborg_buster.bursts,
    };
    for (own) |move| for ([_]bool{ true, false }) |by_blow| for ([_]u32{ 1, 8 }) |late| {
        var game = armed(3, .down);
        test_wheel.placed(&game, .crab, 1, .{.{ 96, 0 }});
        const shot = load.stage_of_move(move) > 0 or move == .light1;
        if (shot) _ = shoots(&game, load.stage_of_move(move)) else {
            game.step(heavy);
            for (0..400) |_| {
                if (game.player.move == move and game.player.mode_ticks >= late) break;
                const k = Beat.jaw_of(game.player.move);
                const now = if (k) |jaw| game.player.mode_ticks == Beat.touches(jaw) else false;
                const misses = move == slips and k == 1;
                game.step(if (now and !misses) heavy else .empty);
            }
        }
        // his open hand is called on into the burst before it is that old
        const at_burst = move == calls and game.player.move == fight_form_cyborg_buster.bursts;
        try t.expect(game.player.move == move or at_burst);
        try t.expectEqual(.attack, game.player.mode);
        if (by_blow) clawed_from(&game, .{ 0, 12 }) else game.step(test_util.press(.roll));
        for (0..300) |_| if (game.player.mode != .idle) game.step(.empty);
        try t.expectEqual(.idle, game.player.mode);
        wait(&game, .empty, 300);
        // the sphere is not out of the muzzle yet
        const early = move == sets and late < Beat.born;
        try t.expect(early or lost(&game, 0) > 0);
        try t.expectEqual(null, game.runs.buster.mine);
        for (&game.runs.buster.spheres) |*sphere| try t.expectEqual(.none, sphere.phase);
        try t.expect(!game.runs.buster.worlds.any());
    };
}

test "buster: another arm in the hand: what flies lands, the load is gone" {
    var game = armed(3, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 90, 0 }});
    const world = shoots(&game, 1);
    game.player.set_mode(.idle);
    wait(&game, light, 40);
    game.step(light.unionWith(test_util.press(.swap)));
    try t.expect(game.player.in_hand() != .buster);
    game.step(.empty);
    try t.expectEqual(0, game.runs.buster.load_clock);
    wait(&game, .empty, 40);
    try t.expectEqual(.lands, world.phase);
    try t.expectEqual(@as(u16, 10), lost(&game, 0));
}

test "buster: a respawn or a change back takes shots, sphere and load" {
    for ([_]bool{ true, false }) |respawns| {
        var game = armed(3, .right);
        const world = shoots(&game, 5);
        game.player.set_mode(.idle);
        game.step(heavy);
        wait(&game, .empty, 20);
        const sphere = game.runs.buster.held_sphere().?;
        if (respawns)
            system_weapon.reset(game.make_scene(), &game.runs)
        else {
            game.player.form = .human;
            game.step(.empty);
        }
        try t.expectEqual(.none, sphere.phase);
        try t.expectEqual(.none, world.phase);
        try t.expectEqual(null, game.runs.buster.mine);
        try t.expect(!game.runs.buster.awake or game.player.form == .cyborg);
    }
}

test "buster: after the blow the stick or a load let go frees him, the rings slam on alone" {
    for ([_]bool{ true, false }) |walks| {
        var game = armed(3, .right);
        test_wheel.placed(&game, .crab, 1, .{.{ 70, 0 }});
        const sphere = try beats(&game, 3);
        if (walks) {
            while (game.player.move == blow) game.step(.empty);
            wait(&game, test_util.press(.left), 3);
            try t.expect(game.player.mode == .walk or game.player.mode == .run);
        } else {
            wait(&game, light, 40);
            wait(&game, .empty, 2);
            try t.expectEqual(1, load.stage_of_move(game.player.move));
        }
        try t.expect(sphere.phase == .flies or sphere.phase == .sticks);
        wait(&game, .empty, 200);
        try t.expect(lost(&game, 0) >= whole_harm(3));
    }
}

test "buster: his fist shuts with every ring and opens for the burst on its tick" {
    for (levels) |level| {
        var game = armed(level, .right);
        test_wheel.placed(&game, .crab, 1, .{.{ 80, 0 }});
        const sphere = try beats(&game, level);
        var slams: usize = 0;
        while (sphere.phase != .bursts) {
            const was = sphere.slammed;
            game.step(.empty);
            if (sphere.slammed == was) continue;
            slams += 1;
            try t.expectEqual(fight_form_cyborg_buster.shuts, game.player.move);
        }
        try t.expectEqual(level, slams);
        try t.expectEqual(fight_form_cyborg_buster.bursts, game.player.move);
        try t.expectApproxEqAbs(
            @as(f32, Beat.ahead_of_burst),
            @as(f32, @floatFromInt(game.player.mode_ticks)),
            1,
        );
    }
}

test "buster: slowed he and the jaw go slower alike: the press as it touches still lands" {
    for (levels) |level| {
        var game = armed(level, .right);
        test_wheel.placed(&game, .crab, 1, .{.{ 70, 0 }});
        for (0..2) |_| game.statuses.add(.player, .slow, 9000, 2);
        const from = game.tick;
        const sphere = try beats(&game, level);
        try t.expectEqual(level, sphere.rings);
        try t.expect(!sphere.crept and !game.runs.buster.slip.live);
        // the same beat in more of the world's ticks
        var quick = armed(level, .right);
        test_wheel.placed(&quick, .crab, 1, .{.{ 70, 0 }});
        const began = quick.tick;
        _ = try beats(&quick, level);
        try t.expect(game.tick - from > (quick.tick - began) * 5 / 4);
    }
}

test "buster: at three rings alone it climbs to the hook, up as the blow lands, down in the foe" {
    for (levels) |level| for ([_]bool{ true, false }) |early| {
        var game = armed(level, .right);
        test_wheel.placed(&game, .crab, 1, .{.{ 80, 0 }});
        game.step(heavy);
        game.step(.empty);
        const buster = &game.runs.buster;
        var last: f64 = 0;
        for (0..level) |k| {
            const jaw: u2 = @intCast(k);
            try press_at(&game, jaw, if (early) Beat.keeps(jaw) else Beat.touches(jaw));
            const sphere = &buster.spheres[buster.mine.?];
            if (k + 2 < 3) try t.expectEqual(0, sphere.raised());
        }
        const sphere = &buster.spheres[buster.mine.?];
        while (sphere.phase == .hangs) {
            try t.expect(sphere.raised() >= last);
            last = sphere.raised();
            game.step(.empty);
        }
        const high: f64 = if (level == 3) 6 else 0;
        try t.expectApproxEqAbs(high, sphere.raised(), 0.3);
        while (sphere.phase != .sticks) game.step(.empty);
        wait(&game, .empty, 4);
        try t.expect(sphere.raised() < 1);
    };
}

test "buster: he walks on under a small shot, not under the full one; the shot keeps its way" {
    for (0..load.stages + 1) |stage| {
        var game = armed(3, .right);
        const world = shoots(&game, @intCast(stage));
        const from = game.player.pos;
        const line = world.at[1];
        wait(&game, test_util.press(.down), 10);
        const gone = game.player.pos[1] - from[1];
        try t.expectEqual(stage < load.stages, gone > 0);
        try t.expectEqual(line, world.at[1]);
        try t.expectEqual(SheetStrip.Dir.right, world.dir);
    }
}

test "buster: a new heavy while the rings still slam: both spheres run to their burst" {
    for (levels) |level| {
        var game = armed(level, .right);
        test_wheel.placed(&game, test_util.big, 1, .{.{ 60, 0 }});
        const first = try beats(&game, level);
        while (first.phase != .sticks) game.step(.empty);
        const buster = &game.runs.buster;
        for (0..60) |_| {
            if (game.player.move == sets and game.player.mode_ticks > Beat.born) break;
            game.step(heavy);
            game.step(.empty);
        }
        const second = &buster.spheres[buster.mine.?];
        try t.expect(second != first and second.phase == .hangs);
        var burst = false;
        for (0..200) |_| {
            burst = burst or first.phase == .bursts;
            game.step(.empty);
        }
        try t.expect(burst and lost(&game, 0) >= whole_harm(level));
        try t.expectEqual(null, buster.mine);
    }
}
