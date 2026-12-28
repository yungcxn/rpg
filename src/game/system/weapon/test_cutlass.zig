//! tests: the cutlass and pistols in the run: lights and the x, the coin, the volley, what is left

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const dump = @import("engine:dump.zig");
const layout = @import("engine:shader/layout.zig");
const Dir = @import("engine:sheet/Strip.zig").Dir;
const Game = @import("../../Game.zig");
const Action = @import("../../input/control.zig").Action;
const Actions = @import("../../input/control.zig").Actions;
const entity_mob = @import("../../entity/mob.zig");
const Kind = entity_mob.Kind;
const Dummy = @import("../../entity/Dummy.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_pirate_cutlass = @import("../../fight/form/pirate/cutlass.zig");
const flip = @import("../../art/form/pirate/pistol/flip.zig");
const health = @import("../../player/health.zig");
const game_overworld = @import("../../overworld.zig");
const test_util = @import("../test_util.zig");
const test_wheel = @import("test_wheel.zig");
const Cutlass = @import("Cutlass.zig");
const BladeInHands = @import("Cutlass/BladeInHands.zig");
const Brands = @import("Cutlass/Brands.zig");
const Litter = @import("Cutlass/Litter.zig");
const Volley = @import("Cutlass/Volley.zig");
const coin_volley = @import("Cutlass/coin_volley.zig");
const Doomed = @import("Doomed.zig");

const t = std.testing;
const Throw = fight_form_pirate_cutlass.Throw;
const Pull = fight_form_pirate_cutlass.Pull;
const attack = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const dirs = std.enums.values(Dir);
const whole_hp = 10_000;

pub fn duelist(level: u2, dir: Dir) Game {
    var game = Game.init();
    game.mobs.n = 0;
    game.player.form = .pirate;
    game.player.hats.set = .feather;
    game.skilltree.set_blade_level(.cutlass, level);
    game.player.hats.levels.set(.feather, level);
    game.player.gain = level - 1;
    game.player.dir = dir;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    // nothing in the way round him
    const at = fixed.px(game.player.feet_middle());
    for (0..21 * 21) |k| {
        const x: i32 = @intCast(k % 21);
        const y: i32 = @intCast(k / 21);
        const tile: @Vector(2, i32) = @splat(layout.tile_px);
        const off = @Vector(2, i32){ x - 10, y - 10 } * tile;
        game.solid.unset(game_overworld.tile_index(at + off));
    }
    game.step(.empty);
    return game;
}

// his breath never short
fn ticks(game: *Game, actions: Actions, count: usize) void {
    for (0..count) |_| {
        game.vitals.stamina = (health.Vitals{}).stamina;
        game.step(actions);
    }
}

fn with(actions: Actions, action: Action) Actions {
    var out = actions;
    out.insert(action);
    return out;
}

fn key(dir: Dir) Action {
    return switch (dir) {
        .down => .down,
        .up => .up,
        .left => .left,
        .right => .right,
    };
}

fn feet(game: *const Game) [2]f32 {
    return fixed.px_float(game.player.feet_middle());
}

// foes so many of his own px ahead and to the side
pub fn stands(game: *Game, kind: Kind, comptime n: usize, off: [n][2]f32) void {
    test_wheel.placed(game, kind, n, @splat(.{ 0, 0 }));
    for (0..n) |i| puts(game, i, off[i]);
}

fn puts(game: *Game, i: usize, off: [2]f32) void {
    const ahead: [2]f32 = game.player.dir.ahead();
    const from = feet(game);
    const at = [2]f32{
        from[0] + ahead[0] * off[0] - ahead[1] * off[1],
        from[1] + ahead[1] * off[0] + ahead[0] * off[1],
    };
    game.mobs.pos[i] += fixed.from_floats(at) - game.mobs.feet(i);
}

fn lost(game: *const Game, i: usize) u32 {
    return whole_hp - game.mobs.hp[i];
}

fn parts(game: *const Game, i: usize) u3 {
    return game.statuses.stacks(.mob(i), .x_mark);
}

pub fn marks_all(game: *Game) void {
    for (0..game.mobs.n) |i| {
        while (parts(game, i) < 2) game.statuses.add(.mob(i), .x_mark, 1, 2);
        game.runs.cutlass.brands.of[i] = .{ .struck_at = game.tick };
    }
}

fn until(game: *Game, actions: Actions, move: combat.Move, tick: u32) !void {
    for (0..400) |_| {
        const player = &game.player;
        if (player.mode == .attack and player.move == move and player.mode_ticks >= tick) return;
        ticks(game, actions, 1);
    }
    std.debug.print("never {t} {d}, still {t}\n", .{ move, tick, game.player.move });
    return error.NeverCame;
}

// the coin of a heavy pressed now shows `side`
pub fn sets_side(game: *Game, side: flip.Side) void {
    var clock = game.tick;
    while (true) : (clock += 1) {
        const face = coin_volley.side_of(clock + Throw.known);
        if (face == side) break;
    }
    // the tick alone decides, so the clock may be set
    game.tick = clock;
    game.runs.cutlass.looked = game.player.dir;
}

fn thrown(game: *Game, side: flip.Side) !void {
    sets_side(game, side);
    ticks(game, heavy, 1);
    try until(game, .empty, .heavy, 0);
}

fn volley_of(game: *Game) *?Volley {
    return &game.runs.cutlass.volley;
}

fn count_of(game: *const Game, what: std.meta.Tag(Litter.What)) usize {
    const marks = &game.runs.cutlass.marks;
    var count: usize = 0;
    for (marks.ends, &marks.list) |ends, *one| {
        count += @intFromBool(game.tick < ends and one.what == what);
    }
    return count;
}

// whom the volley shoots, in turn: by the hp each loses
const Told = struct { foes: [128]u8 = undefined, at: [128]u32 = undefined, count: usize = 0 };

fn told(game: *Game) Told {
    var out: Told = .{};
    var was: [entity_mob.max]u16 = game.mobs.hp;
    const known = game.runs.cutlass.volley.?.since;
    for (0..900) |_| {
        const volley = if (volley_of(game).*) |*one| one else break;
        if (volley.phase == .pulls or volley.phase == .catches) break;
        ticks(game, .empty, 1);
        // a pair is told in its order
        const now = if (volley_of(game).*) |*one| one else break;
        for (now.order[0..now.count]) |i| {
            if (game.mobs.hp[i] >= was[i]) continue;
            out.foes[out.count] = i;
            out.at[out.count] = game.tick - 1 - known - Volley.Ball.takes;
            out.count += 1;
        }
        was = game.mobs.hp;
    }
    return out;
}

test "cutlass: a light is one part a press and foe, a level reaches farther and one more" {
    for (dirs) |dir| for (1..4) |level| {
        const gain = level - 1;
        for ([_]bool{ true, false }) |near| {
            var game = duelist(@intCast(level), dir);
            const reach = ([3]f32{ 57, 65, 75 })[gain];
            // his step back in the wind up counts
            const crab_wider = 8;
            const far = reach + crab_wider + @as(f32, if (near) -4 else 4);
            stands(&game, .crab, 4, .{
                .{ far, 0 }, .{ far + 9, 6 }, .{ far + 16, -6 }, .{ far, 40 },
            });
            ticks(&game, attack, 2);
            for (0..34) |_| {
                for (0..4) |i| test_util.still(&game, i);
                ticks(&game, .empty, 1);
                for (0..4) |i| try t.expect(parts(&game, i) <= 1);
            }
            errdefer std.debug.print("{t} level {d} near {}\n", .{ dir, level, near });
            for (0..4) |i| {
                const met = near and i <= gain;
                try t.expectEqual(@as(u3, @intFromBool(met)), parts(&game, i));
                const harm = fight_form_pirate_cutlass.harm.light[gain];
                try t.expectEqual(if (met) harm else 0, lost(&game, i));
            }
        }
    };
}

test "cutlass: who is struck shows white, by a cut and by a ball" {
    var game = duelist(3, .right);
    stands(&game, .crab, 2, .{ .{ 40, 0 }, .{ 70, 0 } });
    ticks(&game, attack, 2);
    var white = [2]bool{ false, false };
    for (0..30) |_| {
        ticks(&game, .empty, 1);
        for (&white, 0..) |*seen, i| seen.* = seen.* or game.mobs.whitened[i].shows(game.tick);
    }
    try t.expectEqual([2]bool{ true, true }, white);
}

test "cutlass: two parts are the whole x, no light spends it, on no kind is it more" {
    for (std.enums.values(Kind)) |kind| {
        var game = duelist(3, .right);
        stands(&game, kind, 1, .{.{ 40, 0 }});
        for (0..500) |tick| {
            test_util.still(&game, 0);
            puts(&game, 0, .{ 40, 0 });
            game.player.dir = .right;
            game.vitals.health = 100;
            game.player.grip = null;
            const was = parts(&game, 0);
            ticks(&game, if (tick % 6 < 2) attack else .empty, 1);
            try t.expect(parts(&game, 0) >= was and parts(&game, 0) <= 2);
        }
        for (0..4) |_| Cutlass.ball_hits.takes_part(&game.runs.cutlass, game.make_scene(), 0);
        try t.expectEqual(2, parts(&game, 0));
    }
}

test "cutlass: on the whole x a light beats and pushes, its first part begins a new brand" {
    var game = duelist(1, .right);
    stands(&game, .crab, 1, .{.{ 40, 0 }});
    game.runs.cutlass.brands.of[0] = .{ .kept_at = 3, .hot_at = 3, .beaten_at = 3 };
    ticks(&game, attack, 2);
    ticks(&game, .empty, 30);
    try t.expectEqual(1, parts(&game, 0));
    const brand = &game.runs.cutlass.brands.of[0];
    try t.expect(brand.kept_at == Brands.never and brand.beaten_at == Brands.never);
    try t.expect(brand.struck_at < game.tick);
    marks_all(&game);
    ticks(&game, .empty, 30);
    const before = game.mobs.feet(0)[0];
    ticks(&game, attack, 2);
    ticks(&game, .empty, 34);
    try t.expect(brand.beaten_at != Brands.never);
    try t.expect(game.mobs.feet(0)[0] - before > 7 * fixed.one);
}

test "cutlass: a wall ends the ball of a light, a volley's goes through" {
    for (dirs) |dir| {
        var game = duelist(3, dir);
        stands(&game, .crab, 1, .{.{ 60, 0 }});
        walled(&game, dir, 34);
        ticks(&game, attack, 2);
        ticks(&game, .empty, 34);
        try t.expectEqual(0, parts(&game, 0));
        marks_all(&game);
        try thrown(&game, .bones);
        try until(&game, .empty, fight_form_pirate_cutlass.hip, 0);
        ticks(&game, .empty, 14);
        try t.expect(lost(&game, 0) > 0);
        try t.expectEqual(0, parts(&game, 0));
    }
}

fn walled(game: *Game, dir: Dir, far: i32) void {
    const way = dir.way();
    const across = @Vector(2, i32){ @intCast(@abs(way[1])), @intCast(@abs(way[0])) };
    const at = fixed.px(game.player.feet_middle());
    for (0..13) |k| {
        const side: @Vector(2, i32) = @splat(layout.tile_px * (@as(i32, @intCast(k)) - 6));
        game.solid.set(game_overworld.tile_index(at + way * @as(@Vector(2, i32), @splat(far)) +
            across * side));
    }
}

test "cutlass: the third light throws one and cuts who else stands before the blade" {
    for (dirs) |dir| for (1..4) |level| {
        var game = duelist(@intCast(level), dir);
        ticks(&game, attack, 1);
        try until(&game, .empty, .light1, 14);
        ticks(&game, attack, 1);
        try until(&game, .empty, .light2, 14);
        ticks(&game, attack, 1);
        try until(&game, .empty, .light3, 0);
        const near = fight_form_pirate_cutlass.cuts_px[level - 1];
        stands(&game, .crab, 3, .{ .{ near - 8, 0 }, .{ near - 4, 5 }, .{ near + 40, 0 } });
        for (0..26) |_| {
            for (0..3) |i| if (lost(&game, i) == 0) test_util.still(&game, i);
            ticks(&game, .empty, 1);
        }
        errdefer std.debug.print("{t} level {d}\n", .{ dir, level });
        try t.expectEqual(1, parts(&game, 0));
        try t.expectEqual(1, parts(&game, 1));
        try t.expectEqual(0, parts(&game, 2));
        try t.expect(game.runs.cutlass.tosses.height(0, game.tick) > 0 or level > 0);
    };
}

test "cutlass: one behind him is cut and shot by one press from the second level on" {
    for (dirs) |dir| for (1..4) |level| {
        var game = duelist(@intCast(level), dir);
        ticks(&game, .empty, 20);
        stands(&game, .crab, 1, .{.{ -30, 0 }});
        const back = key(dir.opposite());
        ticks(&game, with(attack, back), 2);
        try t.expectEqual(dir.opposite(), game.player.dir);
        const about = level > 1;
        const want: combat.Move = if (about) fight_form_pirate_cutlass.about else .light1;
        try t.expectEqual(want, game.player.move);
        ticks(&game, .empty, 45);
        errdefer std.debug.print("{t} level {d}\n", .{ dir, level });
        try t.expectEqual(@as(u3, if (about) 2 else 1), parts(&game, 0));
    };
}

test "cutlass: held it goes round again, let go the running cut ends and he goes home" {
    var game = duelist(3, .right);
    stands(&game, .crab, 1, .{.{ 40, 0 }});
    var struck: u32 = 0;
    var was: u32 = 0;
    for (0..12 + 2 * fight_form_pirate_cutlass.Held.round) |_| {
        test_util.still(&game, 0);
        puts(&game, 0, .{ 40, 0 });
        ticks(&game, attack, 1);
        struck += @intFromBool(lost(&game, 0) > was);
        was = lost(&game, 0);
    }
    try t.expectEqual(6, struck);
    game = duelist(3, .right);
    try until(&game, attack, fight_form_pirate_cutlass.holds, 19);
    ticks(&game, .empty, 2);
    try t.expectEqual(fight_form_pirate_cutlass.holds, game.player.move);
    ticks(&game, .empty, 8);
    try t.expectEqual(fight_form_pirate_cutlass.lets_go, game.player.move);
    try t.expect(game.player.niche.cutlass.second);
    ticks(&game, .empty, 14);
    try t.expect(game.player.mode != .attack);
}

test "cutlass: the side is known on its tick and never before, blade and coin on theirs" {
    for (dirs) |dir| for (1..4) |level| {
        var game = duelist(@intCast(level), dir);
        try thrown(&game, .skull);
        const state = &game.runs.cutlass;
        for (0..200) |_| {
            if (game.player.move != .heavy) break;
            const now = game.player.mode_ticks;
            try t.expectEqual(now >= Throw.stuck, state.blade.where == .stuck);
            try t.expectEqual(now >= Throw.thrown, state.flip != null);
            if (state.flip) |coin| try t.expectEqual(null, coin.side);
            try t.expectEqual(null, state.volley);
            ticks(&game, .empty, 1);
        }
        try t.expectEqual(flip.Side.skull, state.flip.?.side);
        const coin = state.flip.?;
        try t.expectEqual(game.tick - 1, coin.known_at);
        try t.expectEqual(Throw.known - Throw.thrown, coin.known_at - coin.thrown_at);
        // the thumb and the palm of the drawn hands, told in px from his feet
        const at = feet(&game);
        const palm = [2]f32{ coin.palm.at[0] - at[0], coin.palm.up };
        const want: [2]f32 = switch (dir) {
            .right => .{ 19, 16 },
            .left => .{ -19, 16 },
            .down => .{ -20, 17 },
            .up => .{ 20, 20 },
        };
        try t.expect(@abs(palm[0] - want[0]) <= 2 and @abs(palm[1] - want[1]) <= 2);
    };
}

test "cutlass: struck while the coin is up nothing is shot, every x stays, he pulls the blade" {
    for (1..4) |level| for ([_]u32{ 4, 12, 18, 30 }) |at| {
        var game = duelist(@intCast(level), .right);
        stands(&game, .crab, 2, .{ .{ 60, 0 }, .{ -50, 0 } });
        marks_all(&game);
        try thrown(&game, .skull);
        try until(&game, .empty, .heavy, at);
        const up = at >= Throw.thrown;
        try t.expectEqual(up, game.runs.cutlass.flip != null);
        game.hurt_player(4, game.player.pos + fixed.from_px(.{ 20, 0 }));
        ticks(&game, .empty, 1);
        const state = &game.runs.cutlass;
        try t.expectEqual(null, state.flip);
        errdefer std.debug.print("level {d} at {d}\n", .{ level, at });
        try t.expectEqual(up, state.blade.where == .stuck);
        try t.expectEqual(@as(usize, @intFromBool(up)), count_of(&game, .dropped));
        var pulls = false;
        for (0..60) |_| {
            ticks(&game, .empty, 1);
            pulls = pulls or (game.player.mode == .attack and
                game.player.move == fight_form_pirate_cutlass.pull);
            try t.expectEqual(null, state.volley);
        }
        try t.expectEqual(up, pulls);
        try t.expect(state.blade.where == .hand and !game.player.niche.cutlass.away);
        for (0..2) |i| {
            try t.expectEqual(2, parts(&game, i));
            try t.expectEqual(0, lost(&game, i));
        }
    };
}

test "cutlass: bones spend the x of who lives, a skull leaves it and he burns" {
    for (dirs) |dir| for (1..4) |level| for ([_]flip.Side{ .bones, .skull }) |side| {
        for ([_]Kind{ .crab, test_util.big }) |kind| for ([_]f32{ 50, -50 }) |far| {
            var game = duelist(@intCast(level), dir);
            stands(&game, kind, 1, .{.{ far, 0 }});
            marks_all(&game);
            try thrown(&game, side);
            for (0..260) |_| {
                test_util.still(&game, 0);
                ticks(&game, .empty, 1);
            }
            errdefer std.debug.print("{t} {d} {t} {t} {d}\n", .{ dir, level, side, kind, far });
            const state = &game.runs.cutlass;
            const gain = level - 1;
            try t.expect(state.volley == null and state.blade.where == .hand);
            try t.expect(!state.blade.golden and game.player.mode != .attack);
            const kept = side == .skull;
            try t.expectEqual(@as(u3, if (kept) 2 else 0), parts(&game, 0));
            try t.expectEqual(kept, state.brands.of[0].kept_at != Brands.never);
            const whirls = far < 0;
            const balls: u32 = if (whirls and gain > 0) 6 else 4;
            const harm = fight_form_pirate_cutlass.harm;
            const want = if (kept) balls * harm.skull[gain] else harm.bones[gain];
            try t.expectEqual(want, lost(&game, 0));
        };
    };
}

test "cutlass: nearest first from the hip, ahead and behind in turn out of the coat, in time" {
    const Case = struct { off: [5]f32, order: [5]u8, whirls: bool };
    for (dirs) |dir| for ([_]Case{
        .{ .off = .{ 90, 30, 50, 110, 70 }, .order = .{ 1, 2, 4, 0, 3 }, .whirls = false },
        .{ .off = .{ 90, 30, -110, 50, -70 }, .order = .{ 1, 4, 3, 2, 0 }, .whirls = true },
        .{ .off = .{ -90, -30, -50, -110, -70 }, .order = .{ 1, 2, 4, 0, 3 }, .whirls = true },
    }) |one| for (1..4) |level| for ([_]flip.Side{ .bones, .skull }) |side| {
        const gain = level - 1;
        var game = duelist(@intCast(level), dir);
        var off: [5][2]f32 = undefined;
        for (&off, one.off) |*at, far| at.* = .{ far, 0 };
        stands(&game, test_util.big, 5, off);
        marks_all(&game);
        try thrown(&game, side);
        while (volley_of(&game).* == null) ticks(&game, .empty, 1);
        errdefer std.debug.print("{t} {d} {t} {any}\n", .{ dir, level, side, one.off });
        const wild = side == .skull;
        const beats: fight_form_pirate_cutlass.Beats = .{ .whirls = one.whirls, .wild = wild };
        try t.expectEqual(one.whirls, volley_of(&game).*.?.whirls);
        const seen = told(&game);
        const balls = 5 * beats.rounds(gain, 5);
        const hands = beats.hands(gain);
        try t.expectEqual(balls, seen.count);
        var due = beats.first();
        var ball: usize = 0;
        while (ball < balls) : (ball += hands) {
            const pair = @min(balls, ball + hands);
            for (ball..pair) |nth| {
                try t.expectEqual(due, seen.at[nth]);
                // two at once are told in any order
                const met = std.mem.indexOfScalar(u8, seen.foes[ball..pair], one.order[nth % 5]);
                try t.expect(met != null);
            }
            due += beats.after(ball);
        }
    };
}

test "cutlass: he steps on from the blade in the turf and back to it as he pulls it" {
    for (dirs) |dir| {
        var game = duelist(2, dir);
        const from = game.player.pos;
        try thrown(&game, .bones);
        try until(&game, .empty, .heavy, Throw.thrown);
        const on = game.player.pos - from;
        const steps: @Vector(2, i32) = dir.way() * @as(@Vector(2, i32), @splat(fixed.sub(5)));
        const near: @Vector(2, u32) = @splat(@as(u32, fixed.one / 8));
        try t.expect(@reduce(.And, @abs(on - steps) <= near));
        try until(&game, .empty, fight_form_pirate_cutlass.pull, Pull.ticks - 1);
        try t.expect(@reduce(.And, @abs(game.player.pos - from) <= near));
    }
}

test "cutlass: the empty pistols of the whirl fall to the side of the hand that let go" {
    for (dirs) |dir| {
        var game = duelist(3, dir);
        stands(&game, .crab, 2, .{ .{ 60, 0 }, .{ -60, 0 } });
        marks_all(&game);
        try thrown(&game, .skull);
        while (count_of(&game, .thrown) < 2) ticks(&game, .empty, 1);
        const hands = BladeInHands.of(&game.player, &game.runs.cutlass, game.tick).?.hands;
        for (&game.runs.cutlass.marks.list) |*one| if (one.what == .thrown) {
            const hand = one.what.thrown.hand;
            const side: Dir = if (hands[hand][0] > hands[1 - hand][0]) .right else .left;
            try t.expectEqual(side, one.look);
        };
    }
}

test "cutlass: a pair out of the coat has a hand for each side, a lone one that of its side" {
    var game = duelist(3, .right);
    stands(&game, test_util.big, 2, .{ .{ 60, 0 }, .{ -60, 0 } });
    marks_all(&game);
    try thrown(&game, .bones);
    while (game.runs.cutlass.fired_at[1] == null) ticks(&game, .empty, 1);
    const aims = game.runs.cutlass.aims;
    try t.expect(@abs(aims[1].?) < 45 and @abs(aims[0].?) > 135);
    game = duelist(1, .right);
    stands(&game, test_util.big, 1, .{.{ -60, 0 }});
    marks_all(&game);
    try thrown(&game, .bones);
    ticks(&game, .empty, 60);
    try t.expect(game.runs.cutlass.fired_at[0] != null and game.runs.cutlass.fired_at[1] == null);
}

test "cutlass: twelve marked and one asleep, one falls meanwhile: they are passed by" {
    var game = duelist(2, .right);
    var off: [12][2]f32 = undefined;
    for (&off, 0..) |*at, i| at.* = .{ 30 + 10 * @as(f32, @floatFromInt(i)), 0 };
    stands(&game, .crab, 12, off);
    marks_all(&game);
    game.mobs.shield[7].heat();
    // out of sight and home out there too
    game.mobs.pos[11] += fixed.from_px(.{ 700, 0 });
    game.mobs.home[11] += fixed.from_px(.{ 700, 0 });
    try thrown(&game, .bones);
    while (volley_of(&game).* == null) ticks(&game, .empty, 1);
    try t.expect(game.mobs.asleep(11));
    try t.expectEqual(11, volley_of(&game).*.?.count);
    @import("../fight/hit.zig").mob_blow(game.make_scene(), 7, whole_hp, game.mobs.middle(7), 1);
    try t.expect(!game.mobs.alive(7));
    const seen = told(&game);
    try t.expectEqual(10, seen.count);
    // the seventh ball is his who fell: none of its time is waited out
    try t.expectEqualSlices(u32, &.{ 10, 18, 26, 34, 42, 50, 58, 62, 66, 70 }, seen.at[0..10]);
    for (seen.foes[0..10], [_]u8{ 0, 1, 2, 3, 4, 5, 6, 8, 9, 10 }) |foe, want| {
        try t.expectEqual(want, foe);
    }
    // out there it sleeps itself whole again
    try t.expect(parts(&game, 11) == 0);
}

test "cutlass: under bones he waits for his ball stiff, under a skull he walks on" {
    for ([_]flip.Side{ .bones, .skull }) |side| {
        var game = duelist(1, .right);
        stands(&game, .crab, 3, .{ .{ 40, 0 }, .{ 60, 0 }, .{ 90, 0 } });
        marks_all(&game);
        try thrown(&game, side);
        while (volley_of(&game).* == null) ticks(&game, .empty, 1);
        const hot = game.runs.cutlass.brands.of[2].hot_at != Brands.never;
        try t.expectEqual(side == .bones, hot);
        const from = game.mobs.feet(2);
        for (0..18) |_| {
            game.mobs.aim[2] = .{ -fixed.one, 0 };
            ticks(&game, .empty, 1);
            if (hot) try t.expect(game.mobs.reeling(2));
        }
        if (hot) try t.expect(fixed.within(from, game.mobs.feet(2), 5 * fixed.one));
    }
}

test "cutlass: nobody marked: one honest ball, two on a skull, a part each, a wall stops it" {
    for (dirs) |dir| for ([_]flip.Side{ .bones, .skull }) |side| for (0..2) |wall_| {
        const wall = wall_ == 1;
        var game = duelist(2, dir);
        stands(&game, test_util.big, 1, .{.{ 80, 0 }});
        if (wall) walled(&game, dir, 40);
        try thrown(&game, side);
        ticks(&game, .empty, 120);
        const shot: u32 = if (side == .skull) 2 else 1;
        const balls = if (wall) 0 else shot;
        try t.expectEqual(balls, parts(&game, 0));
        try t.expectEqual(balls * fight_form_pirate_cutlass.harm.honest[1], lost(&game, 0));
        try t.expect(game.runs.cutlass.blade.where == .hand and game.runs.cutlass.volley == null);
    };
}

test "cutlass: the dummy takes a light and the honest ball" {
    var game = duelist(1, .right);
    const dummy = Dummy.feet(game_overworld.built.dummy);
    test_util.feet_at(&game, dummy - fixed.from_px(.{ 30, 0 }));
    game.player.dir = .right;
    ticks(&game, .empty, 2);
    const before = game.dummy.hits;
    ticks(&game, attack, 2);
    ticks(&game, .empty, 40);
    try t.expectEqual(before + 1, game.dummy.hits);
    try thrown(&game, .skull);
    ticks(&game, .empty, 120);
    try t.expectEqual(before + 3, game.dummy.hits);
}

test "cutlass: from the thrown coin to the last ball no dash, before and after it one" {
    for ([_]u32{ 6, 12, 17, 30 }) |at| {
        var game = duelist(2, .right);
        stands(&game, test_util.big, 2, .{ .{ 60, 0 }, .{ 80, 0 } });
        marks_all(&game);
        try thrown(&game, .bones);
        try until(&game, .empty, .heavy, at);
        ticks(&game, test_util.press(.roll), 1);
        const early = at < Throw.thrown;
        for (0..60) |_| {
            ticks(&game, .empty, 1);
            const volley = volley_of(&game).* orelse continue;
            if (volley.phase == .pulls) break;
            try t.expect(!early and game.player.mode == .attack);
        }
        if (early) {
            ticks(&game, .empty, 1);
            try t.expect(game.runs.cutlass.blade.where == .hand);
            try t.expectEqual(2, parts(&game, 0));
        } else try t.expectEqual(0, parts(&game, 1));
    }
    var game = duelist(1, .right);
    ticks(&game, attack, 1);
    try until(&game, .empty, .light1, 13);
    ticks(&game, test_util.press(.roll), 1);
    while (game.player.mode == .attack) ticks(&game, .empty, 1);
    try t.expectEqual(combat.Move.light1, game.player.move);
    try t.expectEqual(.roll, game.player.mode);
}

test "cutlass: a blow in the volley hurts him and stops nothing, a grip only holds it up" {
    for (1..4) |level| for ([_]flip.Side{ .bones, .skull }) |side| for (0..2) |grips_| {
        const grips = grips_ == 1;
        var game = duelist(@intCast(level), .right);
        stands(&game, test_util.big, 3, .{ .{ 60, 0 }, .{ 80, 0 }, .{ -60, 0 } });
        marks_all(&game);
        try thrown(&game, side);
        while (volley_of(&game).* == null) ticks(&game, .empty, 1);
        ticks(&game, .empty, 16);
        const had = game.vitals.health;
        if (grips) {
            game.player.set_mode(.idle);
            for (0..30) |_| {
                game.player.grip = .{};
                ticks(&game, .empty, 1);
            }
            try t.expect(volley_of(&game).* != null);
            game.player.grip = null;
        } else {
            const ticks_in = game.player.mode_ticks;
            game.hurt_player(4, game.player.pos + fixed.from_px(.{ 20, 0 }));
            try t.expect(game.vitals.health < had);
            try t.expect(!game.player.flinching() and game.player.mode_ticks == ticks_in);
        }
        ticks(&game, .empty, 1);
        try t.expect(volley_of(&game).* != null and game.player.mode == .attack);
        ticks(&game, .empty, 200);
        for (0..3) |i| {
            try t.expect(lost(&game, i) > 0);
            const kept = side == .skull;
            try t.expectEqual(@as(u3, if (kept) 2 else 0), parts(&game, i));
        }
        try t.expect(game.runs.cutlass.blade.where == .hand);
    };
}

test "cutlass: his time over and the change of hats wait for the blade, in every phase" {
    for ([_]bool{ false, true }) |time| for ([_]u32{ 11, 20, 40, 50, 62, 75, 82 }) |at| {
        for ([_]flip.Side{ .bones, .skull }) |side| {
            var game = duelist(3, .right);
            game.skilltree.set_blade_level(.anchor, 1);
            stands(&game, test_util.big, 2, .{ .{ 60, 0 }, .{ -80, 0 } });
            marks_all(&game);
            try thrown(&game, side);
            const from = game.tick;
            while (game.tick < from + at) ticks(&game, .empty, 1);
            if (!game.player.niche.cutlass.away) continue;
            if (time) game.vitals.form_time = 0 else ticks(&game, test_util.press(.swap), 1);
            if (!time) try t.expect(game.runs.cutlass.swap_waits);
            var waited = false;
            for (0..260) |_| {
                if (time) game.vitals.form_time = 0;
                ticks(&game, .empty, 1);
                const goes = game.player.mode == .morph or game.player.mode == .swap;
                if (goes) {
                    waited = true;
                    break;
                }
            }
            errdefer std.debug.print("time {} at {d} {t}\n", .{ time, at, side });
            try t.expect(waited);
            for (0..2) |i| try t.expect(lost(&game, i) > 0);
            try t.expect(game.runs.cutlass.blade.where == .hand);
        }
    };
}

test "cutlass: his time over as the coin is struck away he pulls the blade, then he changes" {
    var game = duelist(2, .right);
    try thrown(&game, .skull);
    try until(&game, .empty, .heavy, Throw.thrown + 4);
    game.hurt_player(4, game.player.pos + fixed.from_px(.{ 20, 0 }));
    var pulled = false;
    for (0..80) |_| {
        game.vitals.form_time = 0;
        ticks(&game, .empty, 1);
        const pulls = game.player.move == fight_form_pirate_cutlass.pull;
        pulled = pulled or (game.player.mode == .attack and pulls);
        if (game.player.mode == .morph) break;
        try t.expect(pulled or game.runs.cutlass.blade.where == .stuck);
    } else return error.NeverChanged;
    try t.expect(pulled);
}

test "cutlass: a killed small one flies whole and breaks, falls apart, the last into the grave" {
    for (1..4) |level| {
        var game = duelist(@intCast(level), .right);
        stands(&game, .crab, 2, .{ .{ 40, 0 }, .{ 70, 0 } });
        marks_all(&game);
        for (0..2) |i| {
            game.mobs.hp[i] = 5;
            game.mobs.shield[i].heat();
        }
        try thrown(&game, .bones);
        ticks(&game, .empty, Throw.known + 12);
        const state = &game.runs.cutlass;
        try t.expectEqual(level == 1, game.mobs.alive(0) and Doomed.any(&state.doomed));
        // his ball leaves no body but his own; the ground opens once the foe stood dark a while
        if (level > 1) try t.expect(!game.mobs.alive(0) and game.mobs.drowned(0));
        ticks(&game, .empty, 18);
        try t.expectEqual(@as(usize, if (level == 1) 0 else 2), count_of(&game, .broken));
        try t.expectEqual(@as(usize, @intFromBool(level == 3)), count_of(&game, .grave));
        for (&state.marks.list) |*one| if (one.what == .grave) {
            try t.expect(@abs(one.at[0] - fixed.px_float(game.mobs.feet(1))[0]) < 12);
        };
        ticks(&game, .empty, 24);
        for (0..2) |i| try t.expect(!game.mobs.alive(i));
    }
}

test "cutlass: in water no grave opens, the last one falls apart like the rest" {
    for ([_]flip.Side{ .bones, .skull }) |side| {
        var game = duelist(3, .right);
        test_util.feet_at(&game, test_util.open_sea());
        stands(&game, .crab, 1, .{.{ 40, 0 }});
        marks_all(&game);
        game.mobs.hp[0] = 5;
        game.mobs.shield[0].heat();
        try thrown(&game, side);
        var broken: usize = 0;
        for (0..Throw.known + 120) |_| {
            ticks(&game, .empty, 1);
            broken = @max(broken, count_of(&game, .broken));
            try t.expectEqual(0, count_of(&game, .grave));
        }
        try t.expect(broken == 1 and !game.mobs.alive(0));
    }
}

test "cutlass: balls beat the banger's plates off it, off no other foe" {
    for ([_]flip.Side{ .bones, .skull }) |side| for ([_]Kind{ .banger, .crab }) |kind| {
        var game = duelist(3, .right);
        stands(&game, kind, 1, .{.{ 40, 0 }});
        marks_all(&game);
        game.mobs.hp[0] = whole_hp;
        try thrown(&game, side);
        var most: usize = 0;
        for (0..Throw.known + 120) |_| {
            ticks(&game, .empty, 1);
            most = @max(most, count_of(&game, .plates));
        }
        try t.expectEqual(kind == .banger, most > 0);
        if (side == .skull and kind == .banger) try t.expect(most > 1);
    };
}

test "cutlass: under a skull the last small one goes into the one grave, a big one never" {
    for ([_]bool{ false, true }) |late| for (1..4) |level| {
        var game = duelist(@intCast(level), .right);
        const foes = [_]Kind{ .crab, .crab, test_util.big };
        const big = foes.len - 1;
        test_util.arena(&game, &@as([foes.len][2]i32, @splat(.{ 0, 0 })), &foes);
        for (0..foes.len, [_]f32{ 40, 70, 100 }) |i, off| {
            test_util.still(&game, i);
            game.mobs.hp[i] = whole_hp;
            puts(&game, i, .{ off, 0 });
        }
        marks_all(&game);
        // the near one falls first, or only after the far one
        for ([_]bool{ !late, true }, 0..) |falls, i| if (falls) game.mobs.shield[i].heat();
        try thrown(&game, .skull);
        var most: usize = 0;
        for (0..Throw.known + 120) |_| {
            ticks(&game, .empty, 1);
            if (!game.mobs.alive(1)) game.mobs.shield[0].heat();
            most = @max(most, count_of(&game, .grave));
            const at_grave = for (&game.runs.cutlass.marks.list) |*one| {
                if (one.what == .grave) break one.at[0];
            } else continue;
            const second = fixed.px_float(game.mobs.feet(1))[0];
            try t.expect(@abs(at_grave - second) < 14);
        }
        try t.expectEqual(@as(usize, @intFromBool(level == 3)), most);
        try t.expect(game.mobs.alive(big));
        // at level 1 the far one is still in the air as the near one's last ball goes in
        try t.expectEqual(late and level == 1, game.mobs.alive(0));
    };
}

test "cutlass: a big one that falls digs no grave and leaves it to the small one after it" {
    const Case = struct { side: flip.Side, near: Kind, late: bool, graves: usize };
    for ([_]Case{
        .{ .side = .bones, .near = .crab, .late = false, .graves = 0 },
        .{ .side = .skull, .near = test_util.big, .late = false, .graves = 0 },
        .{ .side = .skull, .near = .crab, .late = true, .graves = 1 },
    }) |case| {
        var game = duelist(3, .right);
        test_util.arena(&game, &.{ .{ 0, 0 }, .{ 0, 0 } }, &.{ case.near, test_util.big });
        for (0..2, [_]f32{ 40, 70 }) |i, off| {
            test_util.still(&game, i);
            game.mobs.hp[i] = whole_hp;
            puts(&game, i, .{ off, 0 });
            if (i == 1 or !case.late) game.mobs.shield[i].heat();
        }
        marks_all(&game);
        try thrown(&game, case.side);
        errdefer std.debug.print("{any}\n", .{case});
        var most: usize = 0;
        for (0..Throw.known + 160) |_| {
            ticks(&game, .empty, 1);
            if (!game.mobs.alive(1)) game.mobs.shield[0].heat();
            most = @max(most, count_of(&game, .grave));
        }
        try t.expectEqual(case.graves, most);
        for (0..2) |i| try t.expect(!game.mobs.alive(i));
    }
}

test "cutlass: the grave shoves off who stands on its rim, a big one falls as it always does" {
    var game = duelist(3, .right);
    stands(&game, .crab, 3, .{ .{ 70, 0 }, .{ 88, 6 }, .{ 130, 0 } });
    marks_all(&game);
    for (1..3) |i| game.statuses.clear(.mob(i));
    game.mobs.hp[0] = 5;
    game.mobs.shield[0].heat();
    const before = [2]u32{ lost(&game, 1), lost(&game, 2) };
    try thrown(&game, .bones);
    ticks(&game, .empty, Throw.known + 40);
    try t.expectEqual(@as(usize, 1), count_of(&game, .grave));
    const off = [2]f32{ feet(&game)[0], feet(&game)[1] };
    try t.expect(fixed.px_float(game.mobs.feet(1))[0] - off[0] > 100);
    try t.expect(@abs(fixed.px_float(game.mobs.feet(2))[0] - off[0] - 130) < 1);
    try t.expectEqual(before, [2]u32{ lost(&game, 1), lost(&game, 2) });

    game = duelist(3, .right);
    stands(&game, test_util.big, 1, .{.{ 70, 0 }});
    marks_all(&game);
    game.mobs.hp[0] = 5;
    game.mobs.shield[0].heat();
    try thrown(&game, .bones);
    ticks(&game, .empty, Throw.known + 14);
    try t.expect(!game.mobs.alive(0) and !game.mobs.drowned(0));
    try t.expectEqual(@as(usize, 0), count_of(&game, .broken) + count_of(&game, .grave));
}

test "cutlass: a foe in another's place has none of its brand" {
    var game = duelist(2, .right);
    stands(&game, .crab, 1, .{.{ 40, 0 }});
    marks_all(&game);
    try thrown(&game, .skull);
    ticks(&game, .empty, 130);
    try t.expect(game.runs.cutlass.brands.of[0].kept_at != Brands.never);
    game.statuses.clear(.mob(0));
    const state = &game.runs.cutlass;
    try t.expectEqual(null, state.brands.shown(&game.statuses, 0, game.tick));
    stands(&game, .crab, 1, .{.{ 40, 0 }});
    ticks(&game, attack, 2);
    ticks(&game, .empty, 34);
    const shown = state.brands.shown(&game.statuses, 0, game.tick).?;
    try t.expect(!shown.burns and shown.parts == 1);
}

test "cutlass: nothing of it lives on after a reset, nor with another hat's blade" {
    for ([_]u32{ 14, 30, 55, 70 }) |at| for ([_]bool{ true, false }) |dies| {
        var game = duelist(3, .right);
        stands(&game, .crab, 3, .{ .{ 60, 0 }, .{ 40, 0 }, .{ -80, 0 } });
        marks_all(&game);
        try thrown(&game, .skull);
        ticks(&game, .empty, at);
        const state = &game.runs.cutlass;
        try t.expect(state.awake and state.marks.any(game.tick));
        if (dies) game.hurt_player(5000, game.player.pos) else {
            game.player.hats.set = .navy;
            ticks(&game, .empty, 1);
        }
        try t.expect(state.volley == null and state.flip == null);
        try t.expect(state.blade.where == .hand and !game.player.niche.cutlass.away);
        if (dies) {
            try t.expect(!state.awake and !state.marks.any(game.tick));
            try t.expect(!state.airs.any(game.tick) and !Doomed.any(&state.doomed));
            for (&state.tosses.list) |*toss| try t.expect(!toss.live);
        }
        ticks(&game, .empty, 200);
        try t.expect(dies or !state.awake);
    };
}

test "cutlass: twelve at once and the list full: the newest is in it, all of it ends" {
    for ([_]flip.Side{ .bones, .skull }) |side| try shot_down(side);
}

fn shot_down(side: flip.Side) !void {
    var game = duelist(3, .right);
    var off: [12][2]f32 = undefined;
    for (&off, 0..) |*at, i| {
        const out: f32 = @floatFromInt(30 + 8 * i);
        at.* = .{ if (i % 2 == 0) out else -out, 0 };
    }
    stands(&game, test_util.big, 12, off);
    marks_all(&game);
    for (0..12) |i| game.runs.cutlass.brands.of[i].kept_at = game.tick;
    try thrown(&game, side);
    const state = &game.runs.cutlass;
    while (state.volley == null) ticks(&game, .empty, 1);
    for (state.marks.ends) |_| state.leaves(game.make_scene(), 0, .{
        .what = .{ .pay = 4 },
        .at = feet(&game),
    });
    var most: usize = 0;
    var barks: u32 = 0;
    while (state.volley == null or
        (state.volley.?.phase != .catches and state.volley.?.phase != .pulls))
    {
        const fired = state.fired_at;
        ticks(&game, .empty, 1);
        var live: usize = 0;
        for (state.marks.ends) |ends| live += @intFromBool(game.tick < ends);
        most = @max(most, live);
        if (std.meta.eql(fired, state.fired_at)) continue;
        barks += 1;
        var newest = false;
        for (state.marks.begins, &state.marks.list) |begins, *one| {
            newest = newest or (one.what == .bark and begins == game.tick - 1);
        }
        try t.expect(newest);
    }
    // two at once, under the skull three rounds
    try t.expectEqual(@as(u32, if (side == .skull) 18 else 6), barks);
    try t.expectEqual(state.marks.ends.len, most);
    ticks(&game, .empty, 260);
    try t.expect(!state.marks.any(game.tick) and state.volley == null);
}

test "cutlass: a rock rings once a press" {
    var game = duelist(3, .right);
    const rock = test_util.first_object(.rock);
    const spot = fixed.from_px(game_overworld.built.obj_pos[rock]);
    test_util.feet_at(&game, spot - fixed.from_px(.{ 26, -8 }));
    game.player.dir = .right;
    ticks(&game, .empty, 2);
    ticks(&game, attack, 2);
    var stops: usize = 0;
    var was: u8 = 0;
    for (0..40) |_| {
        ticks(&game, .empty, 1);
        stops += @intFromBool(game.juice.hit_stop > was);
        was = game.juice.hit_stop;
    }
    try t.expectEqual(1, stops);
}

test "cutlass: held it costs a breath a cut, out of breath it ends" {
    var game = duelist(1, .right);
    for (0..900) |_| {
        game.step(attack);
        if (game.player.move == fight_form_pirate_cutlass.lets_go) break;
    } else return error.NeverEnds;
    try t.expect(game.vitals.stamina == 0);
}

const Root = struct { game: *Game };
const keys = [_]Action{ .attack, .attack, .attack, .attack, .heavy, .heavy, .heavy, .roll, .swap };
const sticks = [_]Action{ .left, .right, .up, .down };

fn mashed(random: std.Random, held: *Actions) Actions {
    if (random.uintLessThan(u8, 14) != 0) return held.*;
    held.* = .empty;
    const pressed = random.uintLessThan(usize, 2 * keys.len);
    if (pressed < keys.len) held.insert(keys[pressed]);
    const way = random.uintLessThan(usize, 3 * sticks.len);
    if (way < sticks.len) held.insert(sticks[way]);
    return held.*;
}

test "cutlass: any keys, any foes: what must hold holds; restored it runs on the same" {
    var buf: [dump.size(Root)]u8 = undefined;
    for ([_]Kind{ .crab, test_util.big, .grazer }) |kind| for (0..6) |seed| {
        var random = std.Random.DefaultPrng.init(seed);
        var held: Actions = .empty;
        var game = duelist(@intCast(1 + seed % 3), dirs[seed % 4]);
        test_wheel.placed(&game, kind, 5, .{
            .{ 30, 0 }, .{ 50, 6 }, .{ -30, 0 }, .{ 80, -6 }, .{ -70, 4 },
        });
        if (seed % 2 == 1) walled(&game, .right, 48);
        for (0..5) |i| if (i % 2 == 0) game.mobs.shield[i].heat();
        var restored = Game.init_plain();
        var in_volley = false;
        for (0..900) |tick| {
            // in the middle of a volley, if one comes in time
            const runs = game.runs.cutlass.volley != null;
            if (!in_volley and tick > 300 and (runs or tick == 500)) {
                in_volley = true;
                var writer: std.Io.Writer = .fixed(&buf);
                try dump.write(&writer, Root{ .game = &game });
                _ = try dump.read(writer.buffered(), Root{ .game = &restored });
            }
            game.vitals.health = @max(game.vitals.health, 80);
            if (tick % 150 == 0) {
                wears(&game);
                for (0..3) |i| if (game.mobs.alive(i)) {
                    game.statuses.add(.mob(i), .x_mark, 1, 2);
                    game.runs.cutlass.brands.of[i] = .{ .struck_at = game.tick };
                };
                if (in_volley) {
                    wears(&restored);
                    for (0..3) |i| if (restored.mobs.alive(i)) {
                        restored.statuses.add(.mob(i), .x_mark, 1, 2);
                        restored.runs.cutlass.brands.of[i] = .{ .struck_at = restored.tick };
                    };
                }
            }
            const pressed = mashed(random.random(), &held);
            ticks(&game, pressed, 1);
            errdefer std.debug.print("{t} seed {d} tick {d}\n", .{ kind, seed, tick });
            try holds_true(&game);
            if (!in_volley) continue;
            restored.vitals.health = @max(restored.vitals.health, 80);
            ticks(&restored, pressed, 1);
            try t.expectEqual(game.player.pos, restored.player.pos);
            try t.expectEqual(game.runs.cutlass.volley, restored.runs.cutlass.volley);
            try t.expectEqual(game.mobs.hp, restored.mobs.hp);
        }
    };
}

// back to this hat after a while in another
fn wears(game: *Game) void {
    const mode = game.player.mode;
    if (mode != .swap and mode != .attack) game.player.hats.set = .feather;
}

fn holds_true(game: *Game) !void {
    const state = &game.runs.cutlass;
    const player = &game.player;
    errdefer std.debug.print("{t} {t} {d} blade {t} flip {} volley {any}\n", .{
        player.mode,  player.move, player.mode_ticks, state.blade.where, state.flip != null,
        state.volley,
    });
    for (0..game.mobs.n) |i| try t.expect(parts(game, i) <= 2);
    const attacks = player.mode == .attack;
    if (player.hats.set != .feather) {
        try t.expect(state.volley == null and state.flip == null);
        return try t.expect(state.blade.where == .hand);
    }
    const throws = attacks and player.move == .heavy;
    // broken off it is lost on his next tick
    const broken = player.mode == .idle and player.mode_ticks == 0;
    if (state.flip) |*coin| {
        try t.expectEqual(coin.side != null, state.volley != null);
        if (coin.side == null) try t.expect(throws or broken);
        try t.expect(state.blade.where == .stuck);
    }
    if (state.volley) |*volley| {
        const all = @as(usize, volley.count) * volley.rounds;
        try t.expect(volley.ball <= @max(2, all));
        try t.expect(volley.count <= game.mobs.n and volley.coat <= 24);
        const late = game.tick -| volley.since;
        try t.expect(late < 200);
        if (volley.phase == .shoots) try t.expect(volley.due >= game.tick -| 1);
        try t.expect(volley.phase != .catches or state.blade.where == .loose);
        try t.expect(volley.phase != .pulls or state.blade.where == .stuck);
    } else {
        try t.expect(state.blade.where != .loose);
        const awaits = state.owes_pull or throws or
            (attacks and player.move == fight_form_pirate_cutlass.pull);
        try t.expect(state.blade.where == .hand or awaits or broken);
    }
    for (0..game.mobs.n) |i| {
        if (state.brands.of[i].hot_at == Brands.never or !game.mobs.alive(i)) continue;
        if (parts(game, i) < 2) continue;
        try t.expect(state.volley != null);
    }
    if (attacks and player.move != .heavy) {
        const own = state.volley != null or player.move != fight_form_pirate_cutlass.hip;
        try t.expect(own);
    }
}
