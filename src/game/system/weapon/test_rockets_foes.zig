//! the rockets and whom they strike: big ones, neighbours, one in a hand, one in the air, one dead

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const arc = @import("../../art/form/cyborg/rockets/arc.zig");
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const fight_form_cyborg_rockets = @import("../../fight/form/cyborg/rockets.zig");
const entity_mob = @import("../../entity/mob.zig");
const input_control = @import("../../input/control.zig");
const burn = @import("../fight/burn.zig");
const test_util = @import("../test_util.zig");
const system_form_cyborg = @import("../form/cyborg.zig");
const foe = @import("foe.zig");
const test_rockets = @import("test_rockets.zig");
const test_wheel = @import("test_wheel.zig");
const Rockets = @import("Rockets.zig");

const levels = [_]u2{ 1, 2, 3 };
const rows = fight_form_cyborg_rockets.rows;
const throws = fight_form_cyborg_rockets.throws;
const armed = test_rockets.armed;
const fill = test_rockets.fill;
const wait = test_rockets.wait;
const row_most = fight_form_cyborg_rockets.row_most;

// one that burst in the tick just over
fn burst_now(game: *const Game) ?*const Rockets.Rocket {
    return for (&game.runs.rockets.list) |*rocket| {
        if (rocket.phase == .spent and rocket.bang + 1 == game.tick) break rocket;
    } else null;
}

fn high(game: *const Game) f32 {
    return game.runs.rockets.tosses.height(0, game.tick);
}

test "rockets: a big one goes on with its blow through a whole row, its last poise is left" {
    const kinds = [_]entity_mob.Kind{ .ogre, .headless, .suit, .sackman, test_util.big };
    for (kinds) |kind| for (levels) |level| for ([_]entity_mob.State{ .windup, .recover }) |state| {
        var game = armed(.staff, level, .right);
        test_wheel.placed(&game, kind, 1, .{.{ 60, 0 }});
        fill(&game, level);
        game.mobs.state[0] = state;
        game.mobs.timer[0] = 6000;
        const full = game.mobs.hp[0];
        const at = game.mobs.pos[0];
        const poise = game.mobs.row(0).poise;
        var least = poise;
        for (0..200) |_| {
            game.step(.empty);
            least = @min(least, game.mobs.poise[0]);
            errdefer std.debug.print("M {t} {d}: {t}\n", .{ kind, level, game.mobs.state[0] });
            try t.expectEqual(state, game.mobs.state[0]);
        }
        const harm = rows[level - 1] * fight_form_cyborg_rockets.harm[level - 1];
        try t.expectEqual(harm, full - game.mobs.hp[0]);
        try t.expectEqual(at, game.mobs.pos[0]);
        try t.expect(least > 0 and least < poise);
    };
}

test "rockets: one thrown over is thrown into nobody and against no wall" {
    for ([_]entity_mob.Kind{ .crab, test_util.big, .ogre }) |kind| {
        for ([_]i32{ 14, 16, 18, 20, 22, 24 }) |gap| for ([_]bool{ true, false }) |wall| {
            var game = armed(.staff, 1, .right);
            test_wheel.placed(&game, .crab, 2, .{ .{ 60, 0 }, .{ 60 + gap, 0 } });
            test_util.become(&game, 1, kind);
            game.mobs.join_tables(1);
            game.mobs.poise[1] = game.mobs.row(1).poise;
            if (wall) {
                game.mobs.n = 1;
                test_util.wall_by(&game, .{ 1, 0 }, 1);
            }
            game.mobs.hp[0] = 100;
            fill(&game, 1);
            for (0..120) |_| {
                game.step(.empty);
                for (0..game.mobs.n) |i| try t.expect(!game.mobs.open(i));
            }
            try t.expectEqual(10_000, game.mobs.hp[1]);
            try t.expectEqual(100 - fight_form_cyborg_rockets.harm[0], game.mobs.hp[0]);
        };
    }
}

test "rockets: held in any way it stays in the hand, grabbed out of the air too" {
    const states = [_]entity_mob.State{ .stagger, .flipped, .open };
    for (states) |state| for ([_]bool{ true, false }) |late| {
        var game = armed(.staff, 3, .right);
        test_wheel.placed(&game, .crab, 1, .{.{ 60, 0 }});
        fill(&game, 3);
        if (!late) {
            game.mobs.state[0] = state;
            game.mobs.timer[0] = 400;
        }
        const at = game.mobs.middle(0);
        var struck: usize = 0;
        var most: f32 = 0;
        for (0..200) |_| {
            const holds = !late or most > 4;
            if (holds) foe.hold(game.make_scene(), 0, at, fixed.one * 4);
            game.step(.empty);
            struck += @intFromBool(burst_now(&game) != null);
            if (holds) {
                try t.expectEqual(0, high(&game));
            } else most = @max(most, high(&game));
        }
        try t.expectEqual(5, struck);
        try t.expect(fixed.within(at, game.mobs.middle(0), 2 * fixed.one));
    };
}

test "rockets: the thrower's hand takes one out of its toss, none lifts it there" {
    var took: usize = 0;
    for ([_]u32{ 0, 4, 8, 12, 16, 20 }) |late| for ([_]u2{ 1, 3 }) |level| {
        var game = armed(.thrower, level, .right);
        test_wheel.placed(&game, .crab, 1, .{.{ 20, 0 }});
        fill(&game, level);
        const first = &game.runs.rockets.list[0];
        for (0..260) |_| {
            const since = game.tick -% first.bang;
            const presses = first.phase == .spent and (since == late + 1 or since == late + 2);
            game.step(if (presses) test_util.press(.attack) else .empty);
            if (game.runs.thrower.weapon == null) continue;
            took += 1;
            try t.expectEqual(0, high(&game));
        }
    };
    try t.expect(took > 100);
}

test "rockets: struck again in the air it goes on up from there, down as long as one alone" {
    for (levels[1..]) |level| {
        var game = armed(.staff, level, .right);
        test_wheel.placed(&game, .crab, 1, .{.{ 60, 0 }});
        fill(&game, level);
        const throw = throws[level - 1];
        var was: f32 = 0;
        var most: f32 = 0;
        var caught: usize = 0;
        // over and over in the air, by its four sides
        var turns: usize = 0;
        var face = game.mobs.face[0];
        var last: u32 = 0;
        for (0..220) |_| {
            game.step(.empty);
            const now = high(&game);
            most = @max(most, now);
            if (burst_now(&game)) |rocket| {
                last = rocket.bang;
                caught += @intFromBool(was > 4);
                // the burst stands on the grass, not at the foe
                try t.expect(rocket.goal[2] < 12);
                turns = 0;
            }
            if (now > 0 and @reduce(.Or, face != game.mobs.face[0])) turns += 1;
            face = game.mobs.face[0];
            errdefer std.debug.print("M level {d}: {d:.1} to {d:.1}\n", .{ level, was, now });
            try t.expect(was - now < 3);
            was = now;
            const lies = foe.gripped(&game.mobs, 0);
            if (last > 0) try t.expectEqual(game.tick - last <= throw.ticks, lies);
        }
        try t.expect(turns >= 4);
        try t.expect(caught >= rows[level - 1] - 2);
        try t.expect(most > throw.up and most < 2 * throw.up);
    }
}

test "rockets: no kind is seen in the air while it goes its own way, no kite on its wire is" {
    for (std.enums.values(entity_mob.Kind)) |kind| for (levels) |level| {
        var game = armed(.staff, level, .right);
        test_wheel.placed(&game, kind, 1, .{.{ 60, 0 }});
        game.mobs.state[0] = .chase;
        const full = game.mobs.hp[0];
        fill(&game, level);
        var kites_open = false;
        for (0..240) |_| {
            game.vitals.health = 40;
            game.step(.empty);
            errdefer std.debug.print("M {t} {t} {d}\n", .{ kind, game.mobs.state[0], high(&game) });
            if (high(&game) > 0) try t.expect(foe.gripped(&game.mobs, 0));
            kites_open = kites_open or game.mobs.open(0);
            if (kind == .kite and !kites_open) try t.expectEqual(0, high(&game));
        }
        if (kind == .kite) try t.expect(game.mobs.hp[0] < full);
        if (kind == .kite) try t.expect(!kites_open or level > 1);
    };
}

test "rockets: a row that had to wait goes at its own pace, none spins while it hangs" {
    for (levels[1..]) |level| for ([_]usize{ 1, 70, 90, 110, 130, 145 }) |gap| {
        for (std.enums.values(SheetStrip.Dir)) |dir| {
            var game = armed(.staff, level, dir);
            test_wheel.placed(&game, .crab, 1, .{.{ 60, 0 }});
            fill(&game, level);
            game.step(.empty);
            const waits = gap > 1;
            if (waits) {
                game.mobs.fall(0);
                wait(&game, gap);
                try t.expectEqual(1, game.runs.rockets.gone);
                test_wheel.placed(&game, .crab, 1, .{.{ 60, 0 }});
            }
            const from = if (waits) game.tick else game.tick - 1;
            var was: [Rockets.most]f32 = @splat(0);
            var bangs: [row_most]u32 = undefined;
            var n: usize = 0;
            for (0..200) |_| {
                game.step(.empty);
                if (burst_now(&game)) |rocket| if (!waits or rocket.nth > 0) {
                    bangs[n] = rocket.bang - from;
                    n += 1;
                };
                for (&game.runs.rockets.list, &was) |*rocket, *deg| {
                    defer deg.* = rocket.deg;
                    // its one roll as it hops is over
                    const frames = @as(f64, @floatFromInt(game.tick -% rocket.born)) / 2 - 1;
                    if (!rocket.flying() or arc.hop(frames).up < 1) continue;
                    const turned = @abs(@mod(rocket.deg - deg.* + 180, 360) - 180);
                    try t.expect(turned < 15);
                }
            }
            try t.expectEqual(rows[level - 1] - @intFromBool(waits), n);
            var due = fight_form_cyborg_rockets.first_bang[level - 1];
            for (bangs[0..n], @as(usize, if (waits) 1 else 0)..) |bang, nth| {
                const after = fight_form_cyborg_rockets.bangs[level - 1][nth];
                if (nth > @intFromBool(waits)) due += after;
                errdefer std.debug.print("M {d} {t}: {any}\n", .{ gap, dir, bangs[0..n] });
                // a long way may make it a tick or two late
                try t.expect(bang >= due and bang <= due + 2);
            }
        }
    };
}

fn apart(a: [2]f32, b: [2]f32) f64 {
    return trig.hypot(a[0] - b[0], a[1] - b[1]);
}

test "rockets: nobody left, he drowns: each bursts beside the place, no two on one spot" {
    for (levels) |level| for ([_]bool{ true, false }) |drowns| {
        var game = armed(.staff, level, .right);
        test_wheel.placed(&game, .crab, 1, .{.{ 70, 0 }});
        const place = fixed.to_float(game.mobs.feet(0));
        fill(&game, level);
        const own = &game.runs.rockets;
        while (own.full != null) game.step(.empty);
        if (drowns) game.drowning = .{ .at = game.player.pos } else game.mobs.fall(0);
        var spots: [row_most][2]f32 = undefined;
        var n: usize = 0;
        for (0..240) |_| {
            game.step(.empty);
            const rocket = burst_now(&game) orelse continue;
            if (!drowns) try t.expectEqual(null, rocket.struck);
            const spot = [2]f32{ rocket.at[0], rocket.at[1] };
            const off = apart(spot, place);
            errdefer std.debug.print("M {d} {}: {d:.1} off\n", .{ level, drowns, off });
            try t.expect(off > 8 and off < 24);
            for (spots[0..n]) |other| try t.expect(apart(spot, other) > 12);
            spots[n] = spot;
            n += 1;
        }
        try t.expectEqual(rows[level - 1], n);
    };
}

test "rockets: one who comes while they climb to nobody is struck after all" {
    var game = armed(.staff, 3, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 70, 0 }});
    fill(&game, 3);
    while (game.runs.rockets.full != null) game.step(.empty);
    game.mobs.fall(0);
    wait(&game, 8);
    test_wheel.placed(&game, test_util.big, 1, .{.{ 90, 20 }});
    wait(&game, 160);
    const harm = 5 * fight_form_cyborg_rockets.harm[2];
    try t.expectEqual(harm, 10_000 - game.mobs.hp[0]);
}

test "rockets: the flood has him: no more leave his back, dry again the row is gone" {
    var game = armed(.staff, 3, .right);
    test_wheel.placed(&game, test_util.big, 1, .{.{ 60, 0 }});
    fill(&game, 3);
    wait(&game, 4);
    try t.expectEqual(1, game.runs.rockets.gone);
    game.drowning = .{ .at = game.player.pos };
    while (game.drowning != null) {
        game.step(.empty);
        try t.expect(game.runs.rockets.gone < 2);
    }
    try t.expectEqual(0, game.runs.rockets.fins);
    try t.expectEqual(1, game.runs.rockets.volley);
}

test "rockets: five in a row of one's level hang at five places" {
    for ([_]u8{ 0, 1 }) |volley| for (std.enums.values(SheetStrip.Dir)) |dir| {
        var game = armed(.staff, 1, dir);
        const off = [_][2]i32{ .{ 60, 0 }, .{ 70, 30 }, .{ 70, -30 }, .{ 100, 20 }, .{ 100, -20 } };
        test_wheel.placed(&game, test_util.big, 5, off);
        fill(&game, 1);
        const own = &game.runs.rockets;
        own.fins = 5;
        own.volley = volley;
        wait(&game, 38);
        try t.expectEqual(5, test_rockets.in_air(&game));
        for (0..5) |i| for (0..i) |k| {
            const a = own.list[i].hang;
            const b = own.list[k].hang;
            try t.expect(@abs(a[0] - b[0]) > 3 or @abs(a[1] - a[2] - b[1] + b[2]) > 3);
        };
    };
}

test "rockets: a swing that met nobody is forgotten, not before all that an arm sends out is home" {
    const most = fight_form_cyborg_rockets.owed_most;
    for ([_]u32{ most, most + 1 }) |after| {
        var game = armed(.staff, 3, .right);
        game.step(test_util.press(.attack));
        const began = game.runs.rockets.owed.?;
        while (game.tick < began + after) game.step(.empty);
        test_wheel.placed(&game, .crab, 1, .{.{ 60, 0 }});
        burn.blast(game.make_scene(), game.mobs.middle(0), 10);
        game.runs.rockets.feeds(game.make_scene());
        try t.expectEqual(@intFromBool(after == most), game.runs.rockets.fins);
    }
    var latest: u32 = 0;
    var each = system_form_cyborg.drawn.iterator();
    while (each.next()) |arm| for (levels) |level| {
        for ([_]input_control.Action{ .attack, .heavy }) |key| for ([_]i32{ 26, 60, 100 }) |far| {
            for ([_]usize{ 1, 40 }) |held| {
                var game = armed(arm, level, .right);
                test_wheel.placed(&game, test_util.big, 1, .{.{ far, 0 }});
                test_rockets.held_back(&game);
                var began: u32 = game.tick;
                for (0..300) |tick| {
                    const now = game.tick;
                    game.step(if (tick < held) test_util.press(key) else .empty);
                    if (game.tick == now) continue;
                    if (game.player.events.started != null) began = now;
                    if (game.combo.since != 0) continue;
                    latest = @max(latest, now - began);
                }
            }
        };
    };
    try t.expect(latest < most and latest > 30);
}
