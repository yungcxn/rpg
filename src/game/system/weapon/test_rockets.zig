//! the rockets on his back in the real game: fed by every arm, dealt, flown, what ends them

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const recipe = @import("recipe");
const Meter = @import("engine:dev/Meter.zig");
const audio_synth = @import("engine:audio/synth.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Held = @import("engine:audio/Held.zig");
const audio_sfx = @import("../../audio/sfx.zig");
const back_fin = @import("../../art/form/cyborg/rockets/back_fin.zig");
const fixed = @import("engine:fixed.zig");
const arc = @import("../../art/form/cyborg/rockets/arc.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const arm_band = @import("../../art/form/cyborg/arm_band.zig");
const fight_form_cyborg_rockets = @import("../../fight/form/cyborg/rockets.zig");
const fight_hit = @import("../fight/hit.zig");
const test_util = @import("../test_util.zig");
const Dummy = @import("../../entity/Dummy.zig");
const game_overworld = @import("../../overworld.zig");
const foe = @import("foe.zig");
const test_wheel = @import("test_wheel.zig");
const test_heard = @import("test_heard.zig");
const arm_sound = @import("arm_sound.zig");
const Rockets = @import("Rockets.zig");
const rockets_voice = @import("Rockets/voice.zig");
const system_form_cyborg = @import("../form/cyborg.zig");

const light = test_util.press(.attack);
const levels = [_]u2{ 1, 2, 3 };
const dirs = std.enums.values(SheetStrip.Dir);

pub fn armed(arm: arm_band.Arm, level: u2, dir: SheetStrip.Dir) Game {
    var game: Game = Game.init();
    game.mobs.n = 0;
    for (std.enums.values(arm_band.Arm)) |each| game.skilltree.put_arm_level(each, level);
    game.skilltree.put_track(.chassis, level);
    game.player.form = .cyborg;
    game.player.arms.held = arm;
    game.player.dir = dir;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    return game;
}

/// a full row that never leaves: what the arm in his hand does by itself
pub fn held_back(game: *Game) void {
    const own = &game.runs.rockets;
    own.reset();
    own.fins = 1;
    own.full = 0;
    own.ready = std.math.maxInt(u32);
}

pub fn wait(game: *Game, ticks: usize) void {
    for (0..ticks) |_| game.step(.empty);
}

// the first blow of the staff at who stands before him, waited out
fn stab(game: *Game) void {
    game.step(light);
    for (0..80) |_| {
        game.step(.empty);
        if (game.player.mode != .attack) return;
    }
}

// a swing of his that hits the first foe, between two ticks
pub fn hit(game: *Game) void {
    const from = game.player.feet_middle();
    const scene = game.make_scene();
    _ = fight_hit.hit_mob(scene, 0, .flown, 1, 0, from, null);
    game.runs.rockets.owed = game.tick;
    game.runs.rockets.feeds(scene);
}

// a row as if his blows had filled it
pub fn fill(game: *Game, level: u2) void {
    const own = &game.runs.rockets;
    own.fins = fight_form_cyborg_rockets.rows[level - 1];
    own.gone = 0;
    own.full = level - 1;
    own.level = level - 1;
    own.out = @splat(game.tick);
    own.full_at = game.tick;
    own.ready = game.tick;
}

pub fn in_air(game: *const Game) usize {
    var n: usize = 0;
    for (&game.runs.rockets.list) |*rocket| n += @intFromBool(rocket.flying());
    return n;
}

fn left(game: *const Game) usize {
    var n: usize = 0;
    for (&game.runs.rockets.list) |*rocket| n += @intFromBool(rocket.phase != .none);
    return n;
}

test "rockets: a swing that hits brings one fin, one that misses none, however many it hits" {
    var game = armed(.staff, 3, .right);
    test_wheel.placed(&game, .crab, 3, .{ .{ 24, 0 }, .{ 27, 2 }, .{ 30, -2 } });
    stab(&game);
    try t.expectEqual(1, game.runs.rockets.fins);
    game.mobs.n = 0;
    stab(&game);
    try t.expectEqual(1, game.runs.rockets.fins);
}

test "rockets: every arm feeds them, a blow a fin" {
    var each = system_form_cyborg.drawn.iterator();
    while (each.next()) |arm| for (levels) |level| {
        var game = armed(arm, level, .right);
        test_wheel.placed(&game, test_util.big, 1, .{.{ 24, 0 }});
        const full = game.mobs.hp[0];
        var swings: usize = 0;
        for (0..240) |tick| {
            game.step(if (tick % 40 == 0) light else .empty);
            swings += @intFromBool(game.player.events.started != null);
        }
        errdefer std.debug.print("M {t} level {d}: {d} swings\n", .{ arm, level, swings });
        try t.expect(game.mobs.hp[0] < full);
        const own = &game.runs.rockets;
        const rows = @as(usize, own.volley) * fight_form_cyborg_rockets.rows[level - 1];
        try t.expect(rows + own.fins > 0 and rows + own.fins <= swings);
    };
}

test "rockets: a held move that goes on hitting is a swing each beat" {
    var game = armed(.wheel, 3, .right);
    test_wheel.placed(&game, test_util.big, 1, .{.{ 30, 0 }});
    const heavy = test_util.press(.heavy);
    var ticks: usize = 0;
    while (game.runs.rockets.fins == 0) : (ticks += 1) {
        try t.expect(ticks < 90);
        game.step(heavy);
    }
    const first = game.tick;
    while (game.runs.rockets.fins == 1) : (ticks += 1) {
        try t.expect(ticks < 300);
        game.step(heavy);
    }
    try t.expectEqual(.attack, game.player.mode);
    try t.expect(game.tick - first >= fight_form_cyborg_rockets.held_beat);
}

test "rockets: a blow a guard turns aside brings none" {
    var game = armed(.staff, 1, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 24, 0 }});
    game.mobs.state[0] = .guard;
    game.mobs.face[0] = .{ -fixed.one, 0 };
    const scene = game.make_scene();
    game.runs.rockets.owed = game.tick;
    const from = game.player.feet_middle();
    try t.expect(!fight_hit.hit_mob(scene, 0, .light, 5, 0, from, null));
    game.runs.rockets.feeds(scene);
    try t.expectEqual(0, game.runs.rockets.fins);
    game.mobs.state[0] = .recover;
    try t.expect(fight_hit.hit_mob(scene, 0, .light, 5, 0, from, null));
    game.runs.rockets.feeds(scene);
    // at level 1 the one fin is the whole row
    try t.expectEqual(1, game.runs.rockets.fins);
    try t.expectEqual(@as(?u2, 0), game.runs.rockets.full);
}

test "rockets: full at 1, 3, 5 the row stands a moment, leaves one by one, takes none till then" {
    for (levels) |level| {
        var game = armed(.staff, level, .right);
        test_wheel.placed(&game, test_util.big, 1, .{.{ 60, 0 }});
        const own = &game.runs.rockets;
        const most = fight_form_cyborg_rockets.rows[level - 1];
        for (0..most) |n| {
            try t.expectEqual(null, own.full);
            try t.expectEqual(n, own.fins);
            hit(&game);
        }
        try t.expectEqual(@as(?u2, level - 1), own.full);
        const filled = game.tick;
        while (in_air(&game) == 0) game.step(.empty);
        const stands = fight_form_cyborg_rockets.stands[level - 1];
        const waits = fight_form_cyborg_rockets.snap + stands;
        try t.expectEqual(waits, game.tick - 1 - filled);
        for (1..most) |n| {
            // a blow while the row leaves brings no fin
            hit(&game);
            try t.expectEqual(most, own.fins);
            wait(&game, fight_form_cyborg_rockets.kicks[level - 1][n] - 1);
            try t.expectEqual(n, own.gone);
            game.step(.empty);
            try t.expectEqual(n + 1, in_air(&game));
        }
        try t.expectEqual(0, own.fins);
        try t.expectEqual(null, own.full);
        try t.expectEqual(most, in_air(&game));
        hit(&game);
        try t.expectEqual(1, own.fins);
    }
}

// the foes a volley struck, in the order of its bangs
fn struck_by(game: *Game, out: []u8, ticks: usize) []u8 {
    var n: usize = 0;
    for (0..ticks) |_| {
        // a swing of his is under way all the time
        game.runs.rockets.owed = game.tick;
        game.step(.empty);
        for (&game.runs.rockets.list) |*rocket| {
            if (rocket.phase != .spent or rocket.bang + 1 != game.tick) continue;
            const target = rocket.struck orelse continue;
            out[n] = target.mob;
            n += 1;
        }
    }
    return out[0..n];
}

test "rockets: dealt round the foes in range, the weakest first, each takes what its level deals" {
    for (levels) |level| for (dirs) |dir| {
        var game = armed(.staff, level, dir);
        test_wheel.placed(&game, .crab, 4, .{ .{ 40, 0 }, .{ 60, 30 }, .{ 70, -30 }, .{ 190, 0 } });
        const full = [4]u16{ 500, 300, 400, 10 };
        game.mobs.hp[0..4].* = full;
        fill(&game, level);
        var room: [fight_form_cyborg_rockets.row_most]u8 = undefined;
        const struck = struck_by(&game, &room, 200);
        const most = fight_form_cyborg_rockets.rows[level - 1];
        errdefer std.debug.print("M level {d} {t}: {any}\n", .{ level, dir, struck });
        try t.expectEqualSlices(u8, ([_]u8{ 1, 2, 0, 1, 2 })[0..most], struck);
        for (full, game.mobs.hp[0..4], 0..) |was, now, i| {
            const n = std.mem.countScalar(u8, struck, @intCast(i));
            try t.expectEqual(n * fight_form_cyborg_rockets.harm[level - 1], was - now);
        }
        // their own blows bring no fin
        try t.expectEqual(0, game.runs.rockets.fins);
    };
}

test "rockets: bangs come one after another, none too near the one before" {
    for (levels[1..]) |level| {
        var game = armed(.staff, level, .right);
        test_wheel.placed(&game, test_util.big, 3, .{ .{ 146, 70 }, .{ 40, 10 }, .{ 40, -10 } });
        // the weakest is the farthest: its rocket comes late
        game.mobs.hp[0] = 400;
        fill(&game, level);
        const own = &game.runs.rockets;
        var last: ?u32 = null;
        for (0..220) |_| {
            game.step(.empty);
            for (&own.list) |*rocket| {
                if (rocket.phase != .spent or rocket.bang + 1 != game.tick) continue;
                const least = fight_form_cyborg_rockets.bangs_least;
                if (last) |before| try t.expect(rocket.bang - before >= least);
                last = rocket.bang;
                try t.expect(rocket.bang - rocket.lit < Rockets.trail_most);
                try t.expect(rocket.lit - rocket.born >= fight_form_cyborg_rockets.hang_least);
            }
        }
        try t.expect(last != null);
    }
}

test "rockets: nobody he can see: the full row waits, one who comes is struck; the dummy is last" {
    var game = armed(.staff, 3, .right);
    test_wheel.placed(&game, .crab, 2, .{ .{ 200, 0 }, .{ 0, 110 } });
    fill(&game, 3);
    wait(&game, 200);
    try t.expectEqual(5, game.runs.rockets.fins);
    try t.expectEqual(0, left(&game));
    game.mobs.pos[0][0] -= fixed.from_px(.{ 110, 0 })[0];
    game.step(.empty);
    try t.expectEqual(1, in_air(&game));
    // it goes before the first is hit: the rest of the row waits on
    game.mobs.pos[0][0] += fixed.from_px(.{ 110, 0 })[0];
    wait(&game, 60);
    try t.expectEqual(1, game.runs.rockets.gone);
    try t.expectEqual(5, game.runs.rockets.fins);
}

test "rockets: the foe falls while it climbs: the next one takes it; nobody left: it bursts there" {
    for ([_]bool{ true, false }) |another| {
        var game = armed(.staff, 1, .right);
        test_wheel.placed(&game, .crab, 2, .{ .{ 60, 0 }, .{ 90, 30 } });
        game.mobs.hp[0] = 5;
        if (!another) game.mobs.n = 1;
        fill(&game, 1);
        wait(&game, 6);
        const rocket = &game.runs.rockets.list[0];
        try t.expectEqual(@as(?u8, 0), rocket.target.?.mob);
        game.mobs.fall(0);
        const full = game.mobs.hp[1];
        while (rocket.flying()) game.step(.empty);
        try t.expectEqual(another, game.mobs.hp[1] < full);
        try t.expectEqual(another, rocket.struck != null);
        const off = rocket.at[0] - rocket.goal[0];
        try t.expect(@abs(off) < 1 and @abs(rocket.at[2] - rocket.goal[2]) < 1);
    }
}

test "rockets: past the top it goes down where it was going and strikes who stands there" {
    for ([_]i32{ 4, 24 }) |beside| {
        var game = armed(.staff, 1, .right);
        test_wheel.placed(&game, .crab, 2, .{ .{ 60, 0 }, .{ 60 + beside, 0 } });
        game.mobs.hp[0] = 5;
        fill(&game, 1);
        const rocket = &game.runs.rockets.list[0];
        game.step(.empty);
        while (rocket.phase != .flies) game.step(.empty);
        while (rocket.bang - game.tick > 5) game.step(.empty);
        game.mobs.fall(0);
        const full = game.mobs.hp[1];
        while (rocket.flying()) game.step(.empty);
        try t.expectEqual(beside == 4, game.mobs.hp[1] < full);
        try t.expectEqual(null, if (beside == 4) null else rocket.struck);
    }
}

test "rockets: it goes with a foe that walks, over walls and water" {
    for (levels) |level| for (dirs) |dir| {
        var game = armed(.staff, level, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ 64, 0 }});
        const full = game.mobs.hp[0];
        test_util.wall_by(&game, dir.way(), -2);
        fill(&game, level);
        const step = fixed.from_px(.{ dir.way()[1], dir.way()[0] });
        for (0..90) |_| {
            game.step(.empty);
            if (game.mobs.hp[0] == full) game.mobs.pos[0] += step;
        }
        try t.expect(game.mobs.hp[0] < full);
    };
}

test "rockets: one volley of an umbrella is one swing, however long its drops fall" {
    var game = armed(.umbrella, 3, .right);
    const heavy = test_util.press(.heavy);
    for (0..20) |_| game.step(heavy);
    // four blows kept on the cloth, let go they fly one by one
    game.runs.umbrella.drops = 4;
    test_wheel.placed(&game, test_util.big, 1, .{.{ 100, 0 }});
    var landed: usize = 0;
    var first: ?u32 = null;
    var last: u32 = 0;
    for (0..160) |_| {
        const was = game.mobs.hp[0];
        game.step(.empty);
        if (game.mobs.hp[0] == was) continue;
        landed += 1;
        last = game.tick;
        if (first == null) first = game.tick;
    }
    try t.expectEqual(4, landed);
    try t.expect(last - first.? > 20);
    try t.expectEqual(1, game.runs.rockets.fins);
    // one that lands later yet, in a move that is no held one: no beat of its own
    game.player.mode = .attack;
    game.player.move = .light1;
    game.runs.rockets.fed_at = game.tick - fight_form_cyborg_rockets.held_beat;
    const from = game.player.feet_middle();
    _ = fight_hit.hit_mob(game.make_scene(), 0, .flown, 1, 0, from, null);
    game.runs.rockets.feeds(game.make_scene());
    try t.expectEqual(1, game.runs.rockets.fins);
}

test "rockets: a blow that comes late still brings its swing's fin" {
    var game = armed(.staff, 3, .right);
    game.step(light);
    while (game.player.mode == .attack) game.step(.empty);
    test_wheel.placed(&game, .crab, 1, .{.{ 60, 0 }});
    const from = game.player.feet_middle();
    for (0..2) |_| {
        _ = fight_hit.hit_mob(game.make_scene(), 0, .flown, 1, 0, from, null);
        game.runs.rockets.feeds(game.make_scene());
    }
    try t.expectEqual(1, game.runs.rockets.fins);
}

test "rockets: a hurt, a roll and a swap leave the fins on his back" {
    var game = armed(.staff, 3, .right);
    test_wheel.placed(&game, test_util.big, 1, .{.{ 60, 0 }});
    for (0..4) |_| hit(&game);
    game.hurt_player(1, game.player.feet_middle() + fixed.from_px(.{ 10, 0 }));
    wait(&game, 40);
    game.step(test_util.press(.roll));
    wait(&game, 60);
    try t.expectEqual(4, game.runs.rockets.fins);
    // an arm of the first level: the row goes on as his body has it
    game.player.arms.held = .fork;
    game.skilltree.put_arm_level(.fork, 1);
    wait(&game, 10);
    try t.expectEqual(4, game.runs.rockets.fins);
    try t.expectEqual(null, game.runs.rockets.full);
    hit(&game);
    try t.expectEqual(@as(?u2, 2), game.runs.rockets.full);
    // full it stays as it was filled, whatever he takes in hand
    game.player.arms.held = .staff;
    wait(&game, 60);
    try t.expectEqual(5, in_air(&game));
    for (game.runs.rockets.list[0..5]) |*rocket| try t.expectEqual(2, rocket.level);
}

test "rockets: his body says how many, not the arm" {
    for (levels) |body| for (levels[0..body]) |arm| {
        var game = armed(.staff, arm, .right);
        game.skilltree.put_track(.chassis, body);
        test_wheel.placed(&game, .banger, 1, .{.{ 60, 0 }});
        game.step(.empty);
        const row = fight_form_cyborg_rockets.rows[body - 1];
        for (0..row) |n| {
            try t.expectEqual(n, game.runs.rockets.fins);
            hit(&game);
        }
        try t.expectEqual(@as(?u2, body - 1), game.runs.rockets.full);
    };
}

test "rockets: he changes back: the fins are gone, what flies strikes; a respawn clears all" {
    for ([_]bool{ true, false }) |back| {
        var game = armed(.staff, 3, .right);
        test_wheel.placed(&game, test_util.big, 1, .{.{ 60, 0 }});
        fill(&game, 3);
        wait(&game, 10);
        try t.expectEqual(2, in_air(&game));
        const full = game.mobs.hp[0];
        if (back) game.step(test_util.press(.morph)) else game.respawn();
        game.step(.empty);
        try t.expectEqual(0, game.runs.rockets.fins);
        try t.expectEqual(null, game.runs.rockets.full);
        try t.expectEqual(@as(usize, if (back) 2 else 0), in_air(&game));
        wait(&game, 90);
        if (back) try t.expectEqual(2 * fight_form_cyborg_rockets.harm[2], full - game.mobs.hp[0]);
    }
}

test "rockets: a small foe is thrown over, a big one not, gripped or on guard it stays" {
    for ([_]enum { small, big, gripped, guards }{ .small, .big, .gripped, .guards }) |case| {
        var game = armed(.staff, 2, .right);
        test_wheel.placed(&game, if (case == .big) test_util.big else .crab, 1, .{.{ 60, 0 }});
        fill(&game, 2);
        const full = game.mobs.hp[0];
        const rocket = &game.runs.rockets.list[0];
        while (rocket.phase != .spent) {
            if (case == .guards) {
                game.mobs.state[0] = .guard;
                game.mobs.timer[0] = 90;
                game.mobs.face[0] = .{ -fixed.one, 0 };
            }
            if (case == .gripped) foe.hold(game.make_scene(), 0, game.mobs.middle(0), 0);
            game.step(.empty);
        }
        for (0..6) |_| {
            if (case == .gripped) foe.hold(game.make_scene(), 0, game.mobs.middle(0), 0);
            game.step(.empty);
        }
        try t.expectEqual(case == .small, game.runs.rockets.tosses.height(0, game.tick) > 0);
        try t.expectEqual(case == .guards, game.mobs.hp[0] == full);
        if (case == .big) try t.expectEqual(.recover, game.mobs.state[0]);
    }
}

test "rockets: row after row never waits for room, and twice the same is the same" {
    var ends: [2][3][4]u32 = undefined;
    for (&ends) |*both| for (levels, both) |level, *end| {
        var game = armed(.staff, level, .right);
        test_wheel.placed(&game, test_util.big, 2, .{ .{ 60, 0 }, .{ 130, 60 } });
        var most: usize = 0;
        var sum: f32 = 0;
        for (0..600) |tick| {
            game.step(.empty);
            if (tick % 6 == 0) hit(&game);
            most = @max(most, in_air(&game));
            if (game.runs.rockets.full != null) {
                try t.expect(game.tick <= game.runs.rockets.ready + 1);
            }
            for (&game.runs.rockets.list) |*rocket| sum += rocket.at[0] + rocket.at[2];
        }
        errdefer std.debug.print("M level {d}: {d} in the air\n", .{ level, most });
        // the next row leaves while the last one flies
        try t.expect(most > fight_form_cyborg_rockets.rows[level - 1]);
        end.* = .{ @intCast(most), game.mobs.hp[0], game.mobs.hp[1], @bitCast(sum) };
    };
    try t.expectEqual(ends[0], ends[1]);
}

test "rockets: mashed at one foe they never deal two thirds of what the arm in his hand does" {
    var each = system_form_cyborg.drawn.iterator();
    while (each.next()) |arm| for (levels) |level| {
        var game = armed(arm, level, .right);
        test_wheel.placed(&game, test_util.big, 1, .{.{ 24, 0 }});
        const ahead = game.mobs.pos[0] - game.player.pos;
        const stamina = game.vitals.stamina;
        var lost: u32 = 0;
        var theirs: u32 = 0;
        for (0..1200) |tick| {
            const was = game.mobs.hp[0];
            const now = game.tick;
            game.step(if (tick % 6 == 0) light else .empty);
            lost += was - game.mobs.hp[0];
            game.mobs.hp[0] = 10_000;
            game.vitals.stamina = stamina;
            // it stays before him, whatever his blows did
            game.mobs.pos[0] = game.player.pos + ahead;
            test_util.still(&game, 0);
            // a hit stop holds the clock
            if (game.tick != now) for (&game.runs.rockets.list) |*rocket| {
                if (rocket.phase != .spent or rocket.bang != now) continue;
                if (rocket.struck != null) theirs += fight_form_cyborg_rockets.harm[level - 1];
            };
        }
        const own = lost - theirs;
        errdefer std.debug.print("M {t} {d}: arm {d}, they {d}\n", .{ arm, level, own, theirs });
        try t.expect(theirs > 0 or game.runs.rockets.fins > 0);
        try t.expect(3 * theirs < 2 * own);
    };
}

test "rockets: the dummy is struck only where no foe is" {
    for ([_]bool{ true, false }) |another| {
        var game = armed(.staff, 2, .right);
        const dummy = Dummy.feet(game_overworld.built.dummy);
        test_util.feet_at(&game, dummy - fixed.from_px(.{ 50, 0 }));
        test_wheel.placed(&game, test_util.big, 1, .{.{ 20, 50 }});
        if (!another) game.mobs.n = 0;
        const hits = game.dummy.hits;
        fill(&game, 2);
        wait(&game, 130);
        try t.expectEqual(@as(u32, if (another) 0 else 3), game.dummy.hits - hits);
    }
}

test "rockets: it rolls once, then turns by little; facing down its way goes round his face" {
    for (dirs) |dir| {
        var game = armed(.staff, 3, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ 44, 0 }});
        fill(&game, 3);
        var was: [Rockets.most]f32 = @splat(0);
        var struck: usize = 0;
        for (0..260) |_| {
            game.mobs.hp[0] = 10_000;
            game.step(.empty);
            const feet = fixed.to_float(game.player.feet_middle());
            for (&game.runs.rockets.list, &was) |*rocket, *deg| {
                defer deg.* = rocket.deg;
                if (rocket.phase == .spent and rocket.bang == game.tick - 1) struck += 1;
                const frames = @as(f64, @floatFromInt(game.tick -% rocket.born)) / 2 - 1;
                const over = arc.hop(frames).up == 1;
                // hanging it lifts its nose too, then it is off along its way
                const most: f32 = if (rocket.phase == .hangs) 14.6 else 13.1;
                const lights = @as(f32, @floatFromInt(@intFromBool(rocket.lit == game.tick - 1)));
                const by = @abs(rocket.deg - deg.*);
                if (rocket.flying() and over) try t.expect(by <= most + 3 * lights);
                if (rocket.phase != .flies) continue;
                const high = rocket.at[1] - rocket.at[2] - feet[1];
                const before_face = dir == .down and high > -26 and high < -8;
                if (before_face) try t.expect(@abs(rocket.at[0] - feet[0]) > 14);
            }
        }
        try t.expectEqual(5, struck);
    }
}

test "rockets: to one foe or to three: no two hang on each other, none in another's flame" {
    for (levels[1..]) |level| for ([_]SheetStrip.Dir{ .right, .left }) |dir| {
        for ([_]i32{ 34, 64, 90 }) |far| inline for (.{ 1, 3 }) |foes| {
            var game = armed(.staff, level, dir);
            const off = [_][2]i32{ .{ far, 0 }, .{ far + 32, 0 }, .{ far + 64, 0 } };
            test_wheel.placed(&game, .crab, foes, off[0..foes].*);
            fill(&game, level);
            for (0..90) |_| {
                for (0..foes) |i| game.mobs.hp[i] = 10_000;
                game.step(.empty);
                try hang_apart(&game);
            }
        };
    };
}

// a hull is 11 px long and 5 high, the flame it lights with 15 more
fn hang_apart(game: *const Game) !void {
    const list = &game.runs.rockets.list;
    for (list, 0..) |*one, i| for (list[0..i]) |*other| {
        if (one.phase != .hangs or other.phase != .hangs) continue;
        const across = @abs(one.hang[0] - other.hang[0]);
        const down = @abs(one.hang[1] - one.hang[2] - other.hang[1] + other.hang[2]);
        errdefer std.debug.print("M {d} {d}: {d} {d}\n", .{ one.nth, other.nth, across, down });
        try t.expect(across >= 25 or down >= 5);
    };
}

const arm_set = "cyborg_rockets";
const hum_voice = rockets_voice.hum_voice;

fn starts(sound: recipe.Id, comptime word: []const u8) bool {
    return std.mem.startsWith(u8, @tagName(sound), arm_set ++ "_" ++ word);
}

// the sounds of this tick whose name goes on with `word`
fn heard(game: *const Game, comptime word: []const u8) usize {
    var n: usize = 0;
    for (game.sounds.slice()) |entry| n += @intFromBool(starts(entry.sound, word));
    return n;
}

fn hums(game: *const Game, comptime word: []const u8) bool {
    const want = game.sounds.held[hum_voice];
    if (want.loop == Held.none or want.gain == 0) return false;
    return starts(@fromBackingInt(want.loop), word);
}

// one more blow each few ticks until the row is full, its rockets heard to the last
fn feeds_on(game: *Game, set: *test_heard.Heard) !void {
    while (game.runs.rockets.full == null) {
        hit(game);
        for (0..8) |_| try test_heard.listens(game, .empty, arm_set, set);
    }
    while (game.runs.rockets.full != null or in_air(game) > 0) {
        try test_heard.listens(game, .empty, arm_set, set);
    }
    for (0..20) |_| try test_heard.listens(game, .empty, arm_set, set);
}

fn plays_all(level: u2, set: *test_heard.Heard) !void {
    // fins left from a higher arm, one more blow with this one
    for (0..fight_form_cyborg_rockets.row_most) |fins| {
        var game = armed(.staff, level, .right);
        test_wheel.placed(&game, .crab, 1, .{.{ 60, 0 }});
        game.mobs.hp[0] = 10_000;
        game.runs.rockets.fins = @intCast(fins);
        hit(&game);
        for (0..200) |_| try test_heard.listens(&game, .empty, arm_set, set);
    }
    for ([_]bool{ true, false }) |big| {
        var game = armed(.staff, level, .right);
        test_wheel.placed(&game, if (big) test_util.big else .crab, 1, .{.{ 60, 0 }});
        game.mobs.hp[0] = 10_000;
        try feeds_on(&game, set);
        try feeds_on(&game, set);
        fill(&game, level);
        game.mobs.hp[0] = 1;
        game.mobs.shield[0].heat();
        try feeds_on(&game, set);
    }
}

// in the strips his dash, his blade's blow, his leap clear and his landing: an arm has its own
// blow, the game its own dash and step
const never = [_]recipe.Id{
    .cyborg_rockets_dash_1, .cyborg_rockets_dash_2, .cyborg_rockets_dash_3,
    .cyborg_rockets_cut_1,  .cyborg_rockets_cut_2,  .cyborg_rockets_cut_3,
    .cyborg_rockets_hop_1,  .cyborg_rockets_hop_2,  .cyborg_rockets_hop_3,
    .cyborg_rockets_land_1, .cyborg_rockets_land_2, .cyborg_rockets_land_3,
};

test "rockets: every sound is heard, a level only its own, never over the arm's gain" {
    var all: test_heard.Heard = .empty;
    for (levels) |level| {
        var own: test_heard.Heard = .empty;
        try plays_all(level, &own);
        try test_heard.only_its_own(own, level);
        all.setUnion(own);
    }
    try test_heard.all_but(all, arm_set, &never);
}

test "rockets: each moment sounds on the tick it is seen, and on no other" {
    for (levels) |level| for ([_]i32{ 30, 90, 146 }) |far| {
        var game = armed(.staff, level, .right);
        test_wheel.placed(&game, .crab, 2, .{ .{ far, 0 }, .{ 40, 30 } });
        const rows = fight_form_cyborg_rockets.rows[level - 1];
        const own = &game.runs.rockets;
        for (0..rows) |seat| {
            game.mobs.hp[0..2].* = @splat(10_000);
            hit(&game);
            for (0..fight_form_cyborg_rockets.snap + 1) |tick| {
                game.step(.empty);
                const snaps = tick == fight_form_cyborg_rockets.snap;
                try t.expectEqual(@intFromBool(snaps), heard(&game, "fin"));
                try t.expectEqual(seat + 1 == rows, own.full != null);
            }
        }
        const shivers = own.full_at + back_fin.whole * Rockets.frame_ticks;
        var overs: usize = 0;
        for (0..260) |_| {
            game.mobs.hp[0..2].* = @splat(10_000);
            const was = own.*;
            const tick = game.tick;
            game.step(.empty);
            try t.expectEqual(@intFromBool(tick == shivers), heard(&game, "full"));
            const trembles = own.full != null and own.gone == 0 and tick >= shivers;
            try t.expectEqual(trembles, hums(&game, "full_hold"));
            var kicked: usize = 0;
            var lit: usize = 0;
            var burst: usize = 0;
            var tops: usize = 0;
            for (&was.list, &own.list) |*before, *now| {
                kicked += @intFromBool(before.phase == .none and now.phase == .hangs);
                lit += @intFromBool(before.phase == .hangs and now.phase == .flies);
                burst += @intFromBool(before.phase == .flies and now.phase == .spent);
                const age = tick -% now.lit;
                tops += @intFromBool(now.phase == .flies and age == now.climbs());
            }
            try t.expectEqual(kicked, heard(&game, "kick"));
            try t.expectEqual(@min(1, lit), heard(&game, "light"));
            try t.expectEqual(@min(1, tops), heard(&game, "over"));
            try t.expectEqual(burst, heard(&game, "bang"));
            overs += tops;
        }
        try t.expectEqual(rows, overs);
    };
}

test "rockets: one who stands fast, the last of a row, who falls by it: each its own bang" {
    for (levels) |level| for ([_]bool{ false, true }) |big| for ([_]bool{ false, true }) |dies| {
        var game = armed(.staff, level, .right);
        test_wheel.placed(&game, if (big) test_util.big else .crab, 1, .{.{ 60, 0 }});
        fill(&game, level);
        const rows = fight_form_cyborg_rockets.rows[level - 1];
        var bangs: usize = 0;
        var falls_at: ?u32 = null;
        for (0..260) |_| {
            game.mobs.hp[0] = if (dies) 1 else 10_000;
            if (dies) game.mobs.shield[0].heat();
            const tick = game.tick;
            const lived = game.mobs.alive(0);
            game.step(.empty);
            if (lived and !game.mobs.alive(0)) falls_at = tick;
            const apart = if (falls_at) |at| tick == at + 3 * Rockets.frame_ticks else false;
            try t.expectEqual(@intFromBool(apart), heard(&game, "burst"));
            if (heard(&game, "bang") == 0) continue;
            bangs += 1;
            const great = bangs == rows and (rows > 1 or dies);
            const stood = big and !(dies and bangs > 1);
            try t.expectEqual(@intFromBool(great), heard(&game, "bang_great"));
            try t.expectEqual(@intFromBool(!great and stood), heard(&game, "bang2"));
        }
        try t.expectEqual(rows, bangs);
        try t.expectEqual(dies, falls_at != null);
    };
}

test "rockets: the next to strike hums alone, higher and higher into its own bang, then no more" {
    for (levels) |level| for ([_]i32{ 30, 146 }) |far| for (dirs) |dir| {
        var game = armed(.staff, level, dir);
        const way = dir.way();
        const at = [2]i32{ way[0] * @min(far, 146), way[1] * @min(far, 76) };
        test_wheel.placed(&game, .crab, 2, .{ at, .{ 60, 30 } });
        fill(&game, level);
        var was: Held.Want = .{};
        var bangs: usize = 0;
        for (0..260) |_| {
            game.mobs.hp[0..2].* = @splat(10_000);
            game.step(.empty);
            const now = game.sounds.held[hum_voice];
            defer was = now;
            var first: ?*const Rockets.Rocket = null;
            for (&game.runs.rockets.list) |*rocket| {
                if (rocket.phase == .spent and rocket.bang + 1 == game.tick) {
                    bangs += 1;
                    // the last tick of its fall is at the top of its bend
                    try t.expect(was.pitch >= Mixer.pitch_of(6.5));
                    try t.expect(was.take != now.take or now.loop == Held.none);
                }
                if (rocket.phase != .flies) continue;
                if (first == null or rocket.bang < first.?.bang) first = rocket;
            }
            try t.expectEqual(first != null, hums(&game, "light_hold") or hums(&game, "over_hold"));
            const rocket = first orelse continue;
            const falls = game.tick - 1 - rocket.lit >= rocket.climbs();
            try t.expectEqual(falls, hums(&game, "over_hold"));
            const goes_on = was.take == now.take and was.loop == now.loop;
            if (goes_on) try t.expect(now.pitch >= was.pitch);
            if (goes_on and far == 30) try t.expect(now.gain > was.gain);
        }
        try t.expectEqual(fight_form_cyborg_rockets.rows[level - 1], bangs);
    };
}

test "rockets: the nose's whistle swells into the bang, bent up only as far as a short fall asks" {
    for (levels) |level| for ([_]i32{ 14, 60, 146 }) |far| for (dirs) |dir| {
        var game = armed(.staff, level, dir);
        const way = dir.way();
        test_wheel.placed(&game, .crab, 1, .{.{ way[0] * far, way[1] * @min(far, 74) }});
        fill(&game, level);
        var n: usize = 0;
        for (0..260) |_| {
            game.mobs.hp[0] = 10_000;
            game.step(.empty);
            for (game.sounds.slice()) |entry| if (starts(entry.sound, "over")) {
                n += 1;
                const bang = for (&game.runs.rockets.list) |*rocket| {
                    if (rocket.phase != .flies) continue;
                    if (rocket.lit + rocket.climbs() + 1 == game.tick) break rocket.bang;
                } else return error.NoneTips;
                const falls: f32 = @floatFromInt(bang + 1 - game.tick);
                const speed = 1 + @as(f32, @floatFromInt(entry.pitch)) / Mixer.pitch_unit;
                const samples = audio_sfx.bank.decoded(entry.sound);
                const past: usize = @trunc(falls * speed * Mixer.tick_frames_most);
                const rest = energy(samples[@min(past, samples.len)..]) / energy(samples);
                // the shortest falls bend it as far as a voice can
                const bends_most = entry.pitch == std.math.maxInt(i8);
                try t.expect(rest < @as(f64, if (bends_most) 0.07 else 0.01));
                const plain: usize = @trunc(falls * Mixer.tick_frames_most);
                const long = energy(samples[@min(plain, samples.len)..]) < energy(samples) / 200;
                try t.expectEqual(long, entry.pitch == 0);
            };
        }
        try t.expect(n > 0);
    };
}

fn energy(samples: []const i16) f64 {
    var sum: f64 = 0;
    for (samples) |sample| sum += @as(f64, @floatFromInt(sample)) * @as(f64, @floatFromInt(sample));
    return sum;
}

test "rockets: nobody there: the tremble sinks, never ends; changed back the row coughs once" {
    var game = armed(.staff, 3, .right);
    fill(&game, 3);
    wait(&game, 30);
    const loud = game.sounds.held[hum_voice].gain;
    try t.expect(hums(&game, "full_hold"));
    wait(&game, 200);
    try t.expect(hums(&game, "full_hold"));
    try t.expect(game.sounds.held[hum_voice].gain * 3 < loud);
    game.step(test_util.press(.morph));
    var coughs: usize = 0;
    for (0..60) |_| {
        for (game.sounds.slice()) |entry| if (starts(entry.sound, "kick")) {
            try t.expect(entry.pitch < 0);
            coughs += 1;
        };
        try t.expect(!hums(&game, ""));
        game.step(.empty);
    }
    try t.expectEqual(1, coughs);
}

test "rockets: a bang comes from where it is, a fin from him; two in one tick are the greater" {
    for ([_]SheetStrip.Dir{ .left, .right }) |dir| {
        var game = armed(.staff, 1, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ 140, 0 }});
        hit(&game);
        var n: usize = 0;
        var hum: Held.Want = .{};
        for (0..140) |_| {
            game.step(.empty);
            for (game.sounds.slice()) |entry| {
                if (starts(entry.sound, "fin")) {
                    try t.expectEqual(0, entry.pan);
                    try t.expectEqual(rockets_voice.loudness(&game.player, 1), entry.gain);
                }
                if (!starts(entry.sound, "bang")) continue;
                n += 1;
                try t.expect(if (dir == .left) entry.pan < -20 else entry.pan > 20);
                // so far off it is fainter, its hum too for all that it swells
                try t.expect(entry.gain < rockets_voice.loudness(&game.player, 0.8));
                try t.expect(hum.gain < rockets_voice.loudness(&game.player, 1));
                try t.expect(if (dir == .left) hum.pan < -20 else hum.pan > 20);
            }
            hum = game.sounds.held[hum_voice];
        }
        try t.expectEqual(1, n);
    }
    for ([_][2]usize{ .{ 0, 1 }, .{ 1, 0 } }) |place| {
        var game = armed(.staff, 3, .right);
        game.sounds.len = 0;
        const list = &game.runs.rockets.list;
        for (place, 0..) |i, k| list[i] = .{
            .phase = .spent,
            .level = 2,
            .nth = if (k == 0) 4 else 1,
            .last = k == 0,
            .bang = game.tick,
            .at = .{ fixed.to_float(game.player.pos)[0], fixed.to_float(game.player.pos)[1], 9 },
        };
        rockets_voice.step(&game.runs.rockets, game.make_scene());
        try t.expectEqual(1, heard(&game, "bang"));
        try t.expect(game.sounds.contains(.cyborg_rockets_bang_great_3));
    }
}

// lufs of one sound alone at the gain it is played with (as game/audio/test_mix.zig)
fn lufs_of(sound: recipe.Id, gain: u8) f32 {
    const block = audio_synth.rate * 2 / 5;
    const samples = audio_sfx.bank.decoded(sound);
    const silence: [block]i16 = @splat(0);
    var meter: Meter.Loudness = .init(audio_synth.rate, 1);
    meter.add(samples);
    meter.add(silence[0..block -| samples.len]);
    return meter.integrated().? + 20 * @log10(@as(f32, @floatFromInt(gain)) / Mixer.full);
}

test "rockets: a bang is softer than any blow of the arm in his hand, the greatest than its best" {
    var each = system_form_cyborg.drawn.iterator();
    while (each.next()) |arm| for (levels) |level| {
        var game = armed(arm, level, .right);
        test_wheel.placed(&game, test_util.big, 1, .{.{ 24, 0 }});
        const ahead = game.mobs.pos[0] - game.player.pos;
        const stamina = game.vitals.stamina;
        var ends = [2]f32{ 0, -99 };
        // the buster's best is its full load, let go
        const loads: [2]usize = if (arm == .buster) .{ 100, 420 } else .{ 0, 0 };
        for (0..@max(300, loads[1] + 60)) |tick| {
            held_back(&game);
            const was = game.tick;
            const presses = tick % 6 == 0 and tick < 300;
            const holds = tick >= loads[0] and tick < loads[1];
            game.step(if (presses or holds) light else .empty);
            game.mobs.hp[0] = 10_000;
            game.vitals.stamina = stamina;
            game.mobs.pos[0] = game.player.pos + ahead;
            test_util.still(&game, 0);
            if (game.combo.since != 0 or game.tick == was) continue;
            var loudest: f32 = -99;
            for (game.sounds.slice()) |entry| {
                const own = std.mem.startsWith(u8, @tagName(entry.sound), "cyborg_");
                if (own) loudest = @max(loudest, lufs_of(entry.sound, entry.gain));
            }
            if (loudest == -99) continue;
            // a full load's bodies are the crumbs of one blow, no soft blow of their own
            if (loads[0] == 0 or tick < loads[0]) ends[0] = @min(ends[0], loudest);
            ends[1] = @max(ends[1], loudest);
        }
        // the body is bought apart from the arm: every pair of the two
        const gain = rockets_voice.loudness(&game.player, 1);
        for (0..levels.len) |body| inline for (.{ "bang", "bang2", "bang_great" }, 0..) |name, n| {
            const own = lufs_of(arm_sound.id(arm_set ++ "_" ++ name, body, 0), gain);
            const over = ends[@intFromBool(n == 2)];
            errdefer std.debug.print("M {t} {d}, body {d}: {s} {d:.1}, blow {d:.1}\n", .{
                arm, level, body + 1, name, own, over,
            });
            try t.expect(own < over);
        };
    };
}

test "rockets: beside any arm at three foes a voice cut short was all but over, theirs are few" {
    const Voice = struct { ends: f32 = 0, ours: bool = false };
    var worst: f32 = 0;
    var most: usize = 0;
    var each = system_form_cyborg.drawn.iterator();
    while (each.next()) |arm| for (levels) |level| {
        var game = armed(arm, level, .right);
        test_wheel.placed(&game, .crab, 3, .{ .{ 24, 0 }, .{ 50, 20 }, .{ 80, -20 } });
        const stamina = game.vitals.stamina;
        var voices: [Mixer.voices]Voice = @splat(.{});
        for (0..600) |tick| {
            if (in_air(&game) == 0) {
                fill(&game, level);
                // its fins snapped out long ago, not all in this tick
                game.runs.rockets.out = @splat(0);
            }
            game.step(if (tick % 6 == 0) light else .empty);
            game.vitals.stamina = stamina;
            game.mobs.hp[0..3].* = @splat(10_000);
            const now: f32 = @floatFromInt(tick);
            for (game.sounds.slice()) |entry| {
                const speed = 1 + @as(f32, @floatFromInt(entry.pitch)) / Mixer.pitch_unit;
                const frames: f32 = @floatFromInt(audio_sfx.bank.clip(entry.sound).len);
                // the one with the least left gives its place up (engine/audio/Mixer.zig start)
                var next: usize = 0;
                for (voices, 0..) |own, i| if (own.ends < voices[next].ends) {
                    next = i;
                };
                worst = @max(worst, voices[next].ends - now);
                voices[next] = .{
                    .ends = now + frames / speed / Mixer.tick_frames_most,
                    .ours = starts(entry.sound, ""),
                };
            }
            var n: usize = 0;
            for (voices) |own| n += @intFromBool(own.ours and own.ends > now);
            most = @max(most, n);
        }
    };
    errdefer std.debug.print("M cut {d:.1} ticks short, theirs {d}\n", .{ worst, most });
    try t.expect(worst < 3);
    try t.expect(most <= 8);
}
