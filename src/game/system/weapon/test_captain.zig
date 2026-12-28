//! tests: the captain of the seas in the run: pole, balls, arms, spyglass, his ship and its salvos

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const dump = @import("engine:dump.zig");
const layout = @import("engine:shader/layout.zig");
const Dir = @import("engine:sheet/Strip.zig").Dir;
const Game = @import("../../Game.zig");
const Action = @import("../../input/control.zig").Action;
const Actions = @import("../../input/control.zig").Actions;
const Kind = @import("../../entity/mob.zig").Kind;
const combat = @import("../../fight/combat.zig");
const fight_form_pirate_captain = @import("../../fight/form/pirate/captain.zig");
const health = @import("../../player/health.zig");
const game_overworld = @import("../../overworld.zig");
const Ship = @import("../../art/form/pirate/captain/Ship.zig");
const test_util = @import("../test_util.zig");
const test_wheel = @import("test_wheel.zig");
const Captain = @import("Captain.zig");
const Falls = @import("Captain/Falls.zig");
const Strikes = @import("Captain/Strikes.zig");
const arm_calls = @import("Captain/arm_calls.zig");
const foe = @import("foe.zig");

const t = std.testing;
const harm = fight_form_pirate_captain.harm;
const Held = fight_form_pirate_captain.Held;
const attack = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const dirs = std.enums.values(Dir);
const whole_hp = 10_000;

pub fn captain(level: u2, dir: Dir) Game {
    var game = Game.init();
    game.mobs.n = 0;
    game.player.form = .pirate;
    game.player.hats.set = .scarf;
    game.skilltree.set_blade_level(.captain, level);
    game.player.hats.levels.set(.scarf, level);
    game.player.gain = level - 1;
    game.player.dir = dir;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    // nothing in the way round him, dry ground
    const at = fixed.px(game.player.feet_middle());
    for (0..27 * 27) |k| {
        const x: i32 = @intCast(k % 27);
        const y: i32 = @intCast(k / 27);
        const tile: @Vector(2, i32) = @splat(layout.tile_px);
        const off = @Vector(2, i32){ x - 13, y - 13 } * tile;
        game.solid.unset(game_overworld.tile_index(at + off));
    }
    game.step(.empty);
    return game;
}

// his breath never short, his foes stand where they are unless something has them; a stop of the
// world is no tick
fn ticks(game: *Game, actions: Actions, count: usize) void {
    for (0..count) |_| {
        calms(game);
        game.vitals.stamina = (health.Vitals{}).stamina;
        game.vitals.health = 100;
        const was = game.tick;
        for (0..12) |_| {
            game.step(actions);
            if (game.tick != was) break;
        }
    }
}

pub fn calms(game: *Game) void {
    for (0..game.mobs.n) |i| {
        if (game.mobs.alive(i) and !game.mobs.reeling(i)) test_util.still(game, i);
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

fn foe_at(game: *const Game, i: usize) [2]f32 {
    return fixed.px_float(game.mobs.feet(i));
}

// foes so many of his own px ahead and to the side
pub fn stands(game: *Game, kind: Kind, comptime n: usize, off: [n][2]f32) void {
    test_wheel.placed(game, kind, n, @splat(.{ 0, 0 }));
    for (0..n) |i| puts(game, i, off[i]);
}

pub fn puts(game: *Game, i: usize, off: [2]f32) void {
    const ahead: [2]f32 = game.player.dir.ahead();
    const from = feet(game);
    puts_at(game, i, .{
        from[0] + ahead[0] * off[0] - ahead[1] * off[1],
        from[1] + ahead[1] * off[0] + ahead[0] * off[1],
    });
}

fn puts_at(game: *Game, i: usize, at: [2]f32) void {
    game.mobs.pos[i] += fixed.from_floats(at) - game.mobs.feet(i);
}

fn lost(game: *const Game, i: usize) u32 {
    return whole_hp - game.mobs.hp[i];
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

// the lights before `move` pressed through
fn chained_to(game: *Game, move: combat.Move) !void {
    for (0..200) |k| {
        const player = &game.player;
        if (player.mode == .attack and player.move == move) return;
        ticks(game, if (k % 2 == 0) attack else .empty, 1);
    }
    return error.NeverCame;
}

// the key down until the ordered salvo is in
fn falls(game: *Game) !void {
    for (0..60) |_| {
        if (state(game).salvo == null) return;
        ticks(game, heavy, 1);
    }
    return error.NeverFell;
}

fn state(game: *Game) *Captain {
    return &game.runs.captain;
}

fn arms_live(game: *Game) usize {
    var count: usize = 0;
    for (&state(game).arms.list) |*arm| count += @intFromBool(arm.live and arm.deed != .sinks);
    return count;
}

fn balls(game: *Game, kind: Falls.Kind) usize {
    var count: usize = 0;
    for (&state(game).falls.list) |*one| count += @intFromBool(one.live and one.kind == kind);
    return count;
}

fn marked(game: *Game, kind: Strikes.Kind) usize {
    var count: usize = 0;
    for (&state(game).marks.list) |*mark| {
        count += @intFromBool(mark.kind == kind and mark.age(game.tick) != null);
    }
    return count;
}

// up and down the screen a call lies .8 as far
fn far(dir: Dir, px: f32) f32 {
    return if (dir == .left or dir == .right) px else px * 0.8;
}

test "captain: the stab meets with its points, then its ball falls where he points" {
    for (dirs) |dir| for (1..4) |level| {
        const gain = level - 1;
        var game = captain(@intCast(level), dir);
        // under the points | on the first ball's spot | beside both
        stands(&game, .crab, 3, .{ .{ 24, 0 }, .{ far(dir, 60) + 2, 0 }, .{ 24, 40 } });
        ticks(&game, attack, 1);
        try until(&game, .empty, .light1, 12);
        try t.expectEqual(level, balls(&game, .stab) + balls(&game, .small));
        try until(&game, .empty, .light1, 15);
        try t.expectEqual(0, lost(&game, 0));
        try until(&game, .empty, .light1, 16);
        try t.expectEqual(harm.stab[gain], lost(&game, 0));
        const at = state(&game).falls.list[0].at;
        puts_at(&game, 1, at);
        puts(&game, 0, .{ -60, 0 });
        ticks(&game, .empty, 15);
        try t.expectEqual(0, lost(&game, 1));
        ticks(&game, .empty, 1);
        try t.expectEqual(harm.ball[gain], lost(&game, 1));
        try t.expectEqual(0, lost(&game, 2));
        try t.expectEqual(0, balls(&game, .stab));
    };
}

test "captain: the ball takes who walks near where he points, nobody farther off" {
    for ([_]f32{ 0, 12, 21 }) |off| {
        var game = captain(1, .right);
        stands(&game, .crab, 1, .{.{ 48 + off, 0 }});
        ticks(&game, attack, 1);
        try until(&game, .empty, .light1, 12);
        const ahead = state(&game).falls.list[0].at[0] - feet(&game)[0];
        // he drew back 3 px before it
        const want: f32 = if (off > 18) 46 else 48 + off + 3;
        try t.expectApproxEqAbs(want, ahead, 1.1);
    }
}

test "captain: a small ball falls 24 and 46 px on, to one side and the other, for half" {
    for (dirs) |dir| {
        var game = captain(3, dir);
        ticks(&game, attack, 1);
        try until(&game, .empty, .light1, 12);
        const him = feet(&game);
        const look: [2]f32 = dir.ahead();
        const want = [2][2]f32{ .{ 70, 5 }, .{ 92, -7 } };
        for (want, 1..) |off, nth| {
            const one = &state(&game).falls.list[nth];
            const across: [2]f32 = if (look[0] == 0) .{ off[1], 0 } else .{ 0, off[1] };
            try t.expectApproxEqAbs(him[0] + look[0] * off[0] + across[0], one.at[0], 0.1);
            try t.expectApproxEqAbs(
                him[1] + look[1] * far(dir, off[0]) + across[1],
                one.at[1],
                0.1,
            );
            try t.expectEqual(game.tick + 19 + 10 * @as(u32, @intCast(nth)), one.lands_at());
        }
        test_wheel.placed(&game, test_util.big, 2, @splat(.{ 0, 0 }));
        ticks(&game, .empty, 21);
        puts_at(&game, 0, state(&game).falls.list[1].at);
        puts(&game, 1, .{ -80, 0 });
        ticks(&game, .empty, 9);
        try t.expectEqual(harm.small_ball(2), lost(&game, 0));
    }
}

test "captain: an arm lies along his way on its tick, 12 px to each side, one blow a foe" {
    for (dirs) |dir| for (1..4) |level| {
        const gain = level - 1;
        const from = far(dir, ([_]f32{ 42, 48, 58 })[gain]);
        const long = ([_]f32{ 36, 51, 71 })[gain] * @as(f32, switch (dir) {
            .left, .right => 1,
            .up => 0.85,
            .down => 0.6,
        });
        var game = captain(@intCast(level), dir);
        stands(&game, .grazer, 5, @splat(.{ -90, 0 }));
        try chained_to(&game, .light2);
        try until(&game, .empty, .light2, 14);
        try t.expectEqual(1, arms_live(&game));
        const hole = state(&game).arms.list[0].kraken.at;
        const at = [2]f32{ @floatCast(hole[0]), @floatCast(hole[1]) };
        const him = feet(&game);
        const look: [2]f32 = dir.ahead();
        const ahead = (at[0] - him[0]) * look[0] + (at[1] - him[1]) * look[1];
        try t.expectApproxEqAbs(from, ahead, 0.1);
        ticks(&game, .empty, 17);
        const wider = 0.5 * @as(f32, @floatFromInt(@max(0, game.mobs.body_of(0)[2] - 16)));
        const places = [5][2]f32{
            .{ 8, 0 },            .{ long + wider - 2, 0 }, .{ 12, 10 + wider },
            .{ 12, -14 - wider }, .{ long + wider + 2, 0 },
        };
        for (places, 0..) |off, i| {
            puts_at(&game, i, .{
                at[0] + look[0] * off[0] - look[1] * off[1],
                at[1] + look[1] * off[0] + look[0] * off[1],
            });
            game.mobs.hp[i] = whole_hp;
        }
        ticks(&game, .empty, 1);
        for (0..5) |i| {
            errdefer std.debug.print("{t} {d} foe {d}\n", .{ dir, level, i });
            try t.expectEqual(if (i < 3) harm.arm[gain] else 0, lost(&game, i));
        }
        try t.expect(state(&game).pressed.left(0, game.tick) > 0);
        try t.expectEqual(0, state(&game).pressed.left(3, game.tick));
        ticks(&game, .empty, 30);
        try t.expectEqual(harm.arm[gain], lost(&game, 0));
    };
}

test "captain: the butt's arms take one each, up and into the ground on their ticks" {
    for (dirs) |dir| for (1..3) |level| {
        var game = captain(@intCast(level), dir);
        stands(&game, .crab, 2, .{ .{ 40, 0 }, .{ 70, 4 } });
        try chained_to(&game, .light3);
        for (0..2) |i| puts(&game, i, .{ 40 + 30 * @as(f32, @floatFromInt(i)), 0 });
        try until(&game, .empty, .light3, 22);
        for (0..2) |i| game.mobs.hp[i] = whole_hp;
        var called: usize = 0;
        for (&state(&game).arms.list) |*arm| {
            called += @intFromBool(arm.live and arm.by == .butt);
        }
        try t.expectEqual(level, called);
        ticks(&game, .empty, 23);
        try t.expectEqual(null, state(&game).arms.lift_of(0));
        ticks(&game, .empty, 1);
        try t.expect(state(&game).arms.lift_of(0) != null);
        try t.expectEqual(level == 2, state(&game).arms.lift_of(1) != null);
        ticks(&game, .empty, 16);
        try t.expect(state(&game).arms.lift_of(0).? > 3);
        try t.expectEqual(0, lost(&game, 0));
        ticks(&game, .empty, 10);
        try t.expectEqual(harm.beaten[level - 1], lost(&game, 0));
        try t.expectEqual(null, state(&game).arms.lift_of(0));
        try t.expectEqual(if (level == 2) harm.beaten[1] else 0, lost(&game, 1));
    };
}

test "captain: two arms never take one foe, one that died in an arm is let go of" {
    var game = captain(2, .right);
    stands(&game, .crab, 1, .{.{ 60, 0 }});
    try chained_to(&game, .light3);
    puts(&game, 0, .{ 60, 0 });
    try until(&game, .empty, .light3, 22);
    var after: usize = 0;
    for (&state(&game).arms.list) |*arm| {
        if (arm.live and arm.mob != null) after += 1;
    }
    try t.expectEqual(1, after);
    ticks(&game, .empty, 30);
    try t.expect(state(&game).arms.lift_of(0) != null);
    game.mobs.fall(0);
    ticks(&game, .empty, 1);
    try t.expectEqual(null, state(&game).arms.lift_of(0));
    for (&state(&game).arms.list) |*arm| try t.expect(!arm.live or arm.mob == null);

    game = try tied(1);
    game.mobs.fall(0);
    ticks(&game, .empty, 1);
    try t.expect(!state(&game).arms.holds(0));
}

test "captain: the comet falls between the two held, 24 px round it and no farther" {
    for (dirs) |dir| {
        var game = captain(3, dir);
        stands(&game, .crab, 4, .{ .{ 40, 0 }, .{ 62, 0 }, .{ -30, 0 }, .{ -50, 0 } });
        try chained_to(&game, .light3);
        const off = [4][2]f32{ .{ 40, 0 }, .{ 62, 0 }, .{ -30, 0 }, .{ -50, 0 } };
        for (off, 0..) |own, i| puts(&game, i, own);
        try until(&game, .empty, .light3, 22);
        for (0..4) |i| game.mobs.hp[i] = whole_hp;
        try t.expectEqual(1, balls(&game, .comet));
        ticks(&game, .empty, 43);
        try t.expect(state(&game).arms.lift_of(0) != null);
        try t.expect(state(&game).arms.lift_of(1) != null);
        const one = for (&state(&game).falls.list) |*one| {
            if (one.live) break one;
        } else return error.NoComet;
        const wider = 0.5 * @as(f32, @floatFromInt(@max(0, game.mobs.body_of(2)[2] - 16)));
        puts_at(&game, 2, .{ one.at[0] + 22 + wider, one.at[1] });
        puts_at(&game, 3, .{ one.at[0] - 27 - wider, one.at[1] });
        try t.expectEqual(0, lost(&game, 0));
        ticks(&game, .empty, 1);
        for (0..3) |i| try t.expectEqual(harm.beaten[2], lost(&game, i));
        try t.expectEqual(0, lost(&game, 3));
        try t.expectEqual(null, state(&game).arms.lift_of(0));
    }
}

test "captain: a big one nearest is tied and no comet comes" {
    var game = captain(3, .right);
    stands(&game, test_util.big, 1, .{.{ 60, 0 }});
    try chained_to(&game, .light3);
    puts(&game, 0, .{ 60, 0 });
    try until(&game, .empty, .light3, 22);
    try t.expectEqual(0, balls(&game, .comet));
    ticks(&game, .empty, 16);
    try t.expect(state(&game).arms.holds(0));
}

// a big one before him, tied on this very tick
fn tied(level: u2) !Game {
    var game = captain(level, .right);
    stands(&game, test_util.big, 1, .{.{ 60, 0 }});
    try chained_to(&game, .light3);
    puts(&game, 0, .{ 60, 0 });
    try until(&game, .empty, .light3, 22);
    ticks(&game, .empty, 16);
    try t.expect(state(&game).arms.holds(0));
    return game;
}

test "captain: tied for 120 ticks, or three blows, or a salvo, each alone" {
    var game = try tied(2);
    ticks(&game, .empty, 119);
    try t.expect(state(&game).arms.holds(0));
    ticks(&game, .empty, 1);
    try t.expect(!state(&game).arms.holds(0));

    game = try tied(2);
    const arm = state(&game).arms.of(0).?;
    for (0..3) |blow| {
        try t.expect(state(&game).arms.holds(0));
        try t.expectEqual(blow, arm.blows);
        arm_calls.takes_blow(arm, game.tick);
    }
    try t.expect(!state(&game).arms.holds(0));

    game = try tied(2);
    ticks(&game, .empty, 1);
    const since = state(&game).arms.of(0).?.closed.?;
    ticks(&game, heavy, 1);
    try until(&game, heavy, .arm_heavy1, Held.orders[0] + 8);
    state(&game).salvo.?.at = foe_at(&game, 0);
    state(&game).patch.at = .{ foe_at(&game, 0)[0], foe_at(&game, 0)[1] };
    try falls(&game);
    try t.expect(game.tick - since < 120);
    try t.expect(!state(&game).arms.holds(0));
}

test "captain: one tied from the last round gets no second arm" {
    var game = try tied(2);
    for (0..110) |k| {
        ticks(&game, if (k % 2 == 0) attack else .empty, 1);
        var after: usize = 0;
        for (&state(&game).arms.list) |*arm| after += @intFromBool(arm.live and arm.mob == 0);
        try t.expect(after <= 1);
    }
    try t.expect(state(&game).arms.count >= 5);
}

test "captain: a tied one neither walks nor turns, however he goes round it" {
    var game = try tied(1);
    const stood = game.mobs.pos[0];
    const faced = game.mobs.face[0];
    game.mobs.state[0] = .chase;
    game.mobs.timer[0] = 0;
    for (0..80) |k| {
        const off: f32 = if (k < 40) 30 else -30;
        const at = foe_at(&game, 0);
        test_util.feet_at(&game, fixed.from_floats(.{ at[0] + off, at[1] }));
        game.vitals.health = 100;
        game.step(.empty);
        if (!state(&game).arms.holds(0)) break;
        try t.expectEqual(faced, game.mobs.face[0]);
        const away = game.mobs.pos[0] - stood;
        try t.expectEqual(0, fixed.len(away));
    }
}

test "captain: the spyglass's spot keeps to its limits and is struck as the key goes up" {
    for (dirs) |dir| for (1..4) |level| {
        const gain = level - 1;
        for ([_]Dir{ dir, dir.opposite() }) |pushed| {
            var game = captain(@intCast(level), dir);
            ticks(&game, attack, 1);
            try until(&game, attack, .arm_light1, 2);
            try t.expectEqual(0, balls(&game, .stab));
            ticks(&game, with(attack, key(pushed)), 90);
            const him = feet(&game);
            const at = state(&game).spot.?.at;
            const look: [2]f32 = dir.ahead();
            const on = (at[0] - him[0]) * look[0] + (at[1] - him[1]) * look[1];
            const want: f32 = if (pushed == dir) 140 else 24;
            try t.expectApproxEqAbs(far(dir, want), on, 0.6);
            try until(&game, .empty, .arm_light2, 0);
            try t.expectEqual(gain, arms_live(&game));
            test_wheel.placed(&game, .crab, 1, @splat(.{ 0, 0 }));
            game.mobs.hp[0] = whole_hp;
            ticks(&game, .empty, 31);
            puts_at(&game, 0, at);
            // the arms are down two ticks before the ball
            ticks(&game, .empty, 1);
            const slapped = lost(&game, 0);
            puts_at(&game, 0, at);
            ticks(&game, .empty, 2);
            try t.expectEqual(harm.glass_ball[gain], lost(&game, 0) - slapped);
            try t.expect(state(&game).spot == null);
        }
    };
}

test "captain: the spyglass let go at once is raised to his eye before it comes down" {
    for ([_]usize{ 0, 1, 6, 20 }) |held| {
        var game = captain(3, .right);
        ticks(&game, attack, 1);
        try until(&game, attack, .arm_light1, 2);
        ticks(&game, attack, held);
        var raised: u32 = 0;
        while (game.player.move == .arm_light1) {
            raised = game.player.mode_ticks;
            ticks(&game, .empty, 1);
        }
        try t.expectEqual(.arm_light2, game.player.move);
        try t.expect(raised + 1 >= fight_form_pirate_captain.Glass.raises);
    }
}

test "captain: a dash or a blow takes the spot, nothing is struck" {
    for ([_]bool{ true, false }) |dashes| {
        var game = captain(3, .right);
        ticks(&game, attack, 1);
        try until(&game, attack, .arm_light1, 20);
        if (dashes) {
            ticks(&game, with(with(attack, .roll), .up), 2);
            try t.expectEqual(.roll, game.player.mode);
        } else {
            game.player.set_mode(.idle);
            ticks(&game, .empty, 1);
        }
        try t.expectEqual(null, state(&game).spot);
        ticks(&game, .empty, 40);
        try t.expectEqual(0, balls(&game, .glass) + arms_live(&game));
    }
}

test "captain: tapped her bow comes out for one shot on its spot" {
    for (dirs) |dir| for (1..4) |level| {
        const gain = level - 1;
        var game = captain(@intCast(level), dir);
        ticks(&game, heavy, 1);
        try until(&game, .empty, .heavy, 10);
        try t.expect(state(&game).ship_there() != null and !state(&game).steering);
        const him = feet(&game);
        const look: [2]f32 = dir.ahead();
        const px: f32 = if (dir == .up) 50 else far(dir, 70);
        test_wheel.placed(&game, .crab, 2, @splat(.{ 0, 0 }));
        const at = [2]f32{ him[0] + look[0] * px, him[1] + look[1] * px };
        ticks(&game, .empty, 31);
        try t.expect(!state(&game).guns.any(game.tick));
        ticks(&game, .empty, 1);
        try t.expect(state(&game).guns.any(game.tick));
        ticks(&game, .empty, 11);
        puts_at(&game, 0, at);
        puts_at(&game, 1, .{ at[0], at[1] + 32 });
        for (0..2) |i| game.mobs.hp[i] = whole_hp;
        ticks(&game, .empty, 1);
        try t.expectEqual(harm.tap[gain], lost(&game, 0));
        try t.expectEqual(0, lost(&game, 1));
        ticks(&game, .empty, 90);
        try t.expect(state(&game).ship_there() == null and state(&game).patch_there() == null);
    };
}

test "captain: held she fires a salvo a stage as far as his level goes, then she is silent" {
    for (dirs) |dir| for (1..4) |level| {
        var game = captain(@intCast(level), dir);
        ticks(&game, heavy, 1);
        try until(&game, heavy, .arm_heavy1, 0);
        var shots: u32 = 0;
        for (1..260) |tick| {
            ticks(&game, heavy, 1);
            const now = state(&game).guns.count;
            for (Held.orders[0..level], 1..) |order, stage| {
                const count = 1 + 2 * @as(u32, @intCast(stage));
                const last = if (stage < 3) (count - 1) * 4 else 6;
                if (tick == order + 9) try t.expectEqual(shots, now);
                if (tick == order + 10) try t.expect(now > shots);
                if (tick == order + 10 + last) {
                    shots += count;
                    try t.expectEqual(shots, now);
                    try t.expect(state(&game).ship.whole());
                }
            }
        }
        try t.expectEqual(([_]u32{ 3, 8, 15 })[level - 1], state(&game).guns.count);
        try t.expect(state(&game).ship_there() != null and state(&game).steering);
        try t.expectEqual(null, state(&game).patch_there());
        try t.expectEqual(Held.orders.len >= level, state(&game).stage == level);
    };
}

test "captain: a salvo hurts who stands in the patch once, nobody beside it" {
    for (dirs) |dir| for (1..4) |level| {
        var game = captain(@intCast(level), dir);
        stands(&game, .crab, 3, @splat(.{ -90, 0 }));
        ticks(&game, heavy, 1);
        for (Held.orders[0..level], harm.salvo[0..level]) |order, want| {
            try until(&game, heavy, .arm_heavy1, order + 8);
            const salvo = state(&game).salvo.?;
            const wider = 0.5 * @as(f32, @floatFromInt(@max(0, game.mobs.body_of(0)[2] - 16)));
            const edge = salvo.radius + 5 + wider;
            const places = [3][2]f32{
                salvo.at,                                 .{ salvo.at[0] + edge - 2, salvo.at[1] },
                .{ salvo.at[0] - edge - 3, salvo.at[1] },
            };
            for (0..3) |i| game.mobs.hp[i] = whole_hp;
            for (0..60) |_| if (state(&game).salvo != null) {
                for (places, 0..) |at, i| if (lost(&game, i) == 0) puts_at(&game, i, at);
                ticks(&game, heavy, 1);
            };
            try t.expectEqual(want, lost(&game, 0));
            try t.expectEqual(want, lost(&game, 1));
            try t.expectEqual(0, lost(&game, 2));
        }
    };
}

test "captain: the patch goes after the stick and stops at its limits, on every side" {
    const Case = struct { dir: Dir, low: [2]f32, high: [2]f32 };
    const lengths = Ship.lengths;
    for (1..4) |level| {
        const half = 0.5 * @as(f32, @floatFromInt(lengths[level - 1]));
        for ([_]Case{
            .{ .dir = .right, .low = .{ 40, -16 }, .high = .{ 170, 12 } },
            .{ .dir = .left, .low = .{ -170, -16 }, .high = .{ -40, 12 } },
            .{ .dir = .down, .low = .{ -half, 28 }, .high = .{ half, 70 } },
            .{ .dir = .up, .low = .{ -half, -50 }, .high = .{ half, -26 } },
        }) |one| for (dirs) |pushed| {
            var game = captain(@intCast(level), one.dir);
            const stood = feet(&game);
            ticks(&game, heavy, 1);
            try until(&game, with(heavy, key(pushed)), .arm_heavy1, 60);
            const own = state(&game);
            const him = feet(&game);
            // he stands: his step back and on is all
            try t.expect(@abs(him[0] - stood[0]) + @abs(him[1] - stood[1]) < 3);
            const at: @Vector(2, f32) = @floatCast(@as(@Vector(2, f64), own.patch_there().?.at));
            const radius: f32 = @floatCast(own.patch.radius);
            const got: [2]f32 = at - @as(@Vector(2, f32), him);
            const side: usize = if (pushed == .left or pushed == .right) 0 else 1;
            const least = pushed == .left or pushed == .up;
            var want = if (least) one.low[side] else one.high[side];
            if (@abs(want) == 170) want -= std.math.sign(want) * radius;
            // at the far end it needs more ticks than one salvo has
            const slack: f32 = if (@abs(want) > 100) 40 else 1.1;
            try t.expectApproxEqAbs(want, got[side], slack);
            for (0..2) |axis| {
                try t.expect(got[axis] >= one.low[axis] - 1.1);
                try t.expect(got[axis] <= one.high[axis] + 1.1);
            }
        };
    }
}

test "captain: let go on any tick, what is ordered falls and no more" {
    for (0..150) |tick| {
        if (tick % 7 != 0 and tick > 60) continue;
        var game = captain(3, .right);
        ticks(&game, heavy, 1);
        try until(&game, heavy, .arm_heavy1, 0);
        ticks(&game, heavy, tick);
        try until(&game, .empty, .arm_heavy2, 0);
        const held = game.player.niche.held_ticks;
        try t.expect(held >= Held.orders[0]);
        var want: u32 = 0;
        for (Held.orders, [_]u32{ 3, 5, 7 }) |order, count| {
            if (held > order) want += count;
        }
        try t.expect(!state(&game).patch.lit);
        ticks(&game, .empty, 90);
        try t.expectEqual(want, state(&game).guns.count);
        try t.expectEqual(null, state(&game).ship_there());
        try t.expectEqual(null, state(&game).patch_there());
    }
}

test "captain: what a blow leaves is the strips': light under a ball, clods, drops, the scratch" {
    for (dirs) |dir| {
        var game = captain(3, dir);
        ticks(&game, attack, 1);
        var lit: usize = 0;
        var clods: usize = 0;
        var drops: usize = 0;
        for (0..150) |k| {
            ticks(&game, if (k == 19) attack else .empty, 1);
            for (&state(&game).marks.list) |*mark| {
                if (!mark.live or mark.tick + 1 != game.tick) continue;
                if (mark.kind == .flare and mark.high > 0) {
                    try t.expectEqual(44, mark.high);
                    lit += 1;
                }
                clods += @intFromBool(mark.kind == .thud and mark.count == 6);
                drops += @intFromBool(mark.kind == .water and mark.up > 0);
                if (mark.kind != .scratch) continue;
                const him = feet(&game);
                const look: [2]f32 = dir.ahead();
                const off = [2]f32{ mark.at[0] - him[0], mark.at[1] - him[1] };
                const ahead = off[0] * look[0] + off[1] * look[1];
                try t.expect(ahead > 20 and ahead < 44);
            }
        }
        try t.expectEqual(1, lit);
        try t.expectEqual(2, clods);
        try t.expect(drops >= 2);
    }
}

test "captain: her bow points the way he last looked along x, 76 px up as he looks up" {
    for ([_]Dir{ .left, .right }) |side| for ([_]Dir{ .up, .down }) |dir| {
        var game = captain(2, side);
        ticks(&game, .empty, 2);
        game.player.dir = dir;
        ticks(&game, .empty, 2);
        ticks(&game, heavy, 1);
        try until(&game, heavy, .arm_heavy1, 1);
        const ship = state(&game).ship_there().?;
        const him = feet(&game);
        try t.expectEqual(side == .left, ship.left);
        const half: f64 = @as(f64, @floatFromInt(Ship.lengths[1])) / 2;
        const stern = if (side == .left) half else -half;
        try t.expectApproxEqAbs(him[0] + stern, ship.at[0], 1);
        const up: f64 = if (dir == .up) 76 else 46;
        try t.expectApproxEqAbs(him[1] + 4 - up, ship.at[1], 1);
    };
}

test "captain: gold lit the salvo burns and stays lit, blue is used up by the last one" {
    for (1..4) |level| for ([_]Kind{ .crab, test_util.big }) |kind| {
        var game = captain(@intCast(level), .right);
        const own = state(&game);
        stands(&game, kind, 1, .{.{ 66, 0 }});
        ticks(&game, heavy, 1);
        try until(&game, heavy, .arm_heavy1, 2);
        own.strikes_power(game.make_scene(), .ball);
        own.strikes_power(game.make_scene(), .arm);
        const last = Held.orders[level - 1];
        for (0..200) |_| {
            if (game.player.mode_ticks >= last + 10) break;
            const at: @Vector(2, f32) = @floatCast(@as(@Vector(2, f64), own.patch.at));
            if (!own.arms.holds(0)) puts_at(&game, 0, at);
            ticks(&game, heavy, 1);
        }
        try t.expectEqual(level > 1, own.arms.holds(0));
        try t.expectEqual(level > 1 and kind == .crab, own.arms.lift_of(0) != null);
        const before = lost(&game, 0);
        try falls(&game);
        // the fire takes a little beside it
        const took = lost(&game, 0) - before;
        try t.expect(took >= harm.salvo[level - 1] and took < harm.salvo[level - 1] + 12);
        try t.expect(!own.arms.holds(0));
        try t.expectEqual(level > 1, game.statuses.stacks(.mob(0), .burn) > 0);
        try t.expect(own.lit_until[0] > game.tick);
        try t.expectEqual(level > 1, own.lit_until[2] == 0);
    };
}

test "captain: a power stays lit 300 ticks after its last strike, flickers at the end" {
    var game = captain(2, .right);
    const own = state(&game);
    own.strikes_power(game.make_scene(), .ball);
    ticks(&game, .empty, 236);
    try t.expect(own.fires.high[0] > 0.95);
    var low: f64 = 1;
    for (0..60) |_| {
        ticks(&game, .empty, 1);
        low = @min(low, own.fires.high[0]);
    }
    try t.expect(low < 0.6 and own.fires.high[0] > 0.2);
    ticks(&game, .empty, 40);
    try t.expect(own.fires.high[0] < 0.05);
}

const End = enum { swap, back, hurt, ledge, grip, time };

test "captain: every way he is taken off it: she goes, what is ordered falls, arms do no harm" {
    for (std.enums.values(End)) |end| for ([_]u32{ 20, 45 }) |late| {
        errdefer std.debug.print("{t} {d}\n", .{ end, late });
        var game = captain(3, .right);
        const own = state(&game);
        stands(&game, .crab, 1, .{.{ -90, 0 }});
        ticks(&game, heavy, 1);
        try until(&game, heavy, .arm_heavy1, late);
        switch (end) {
            .swap => game.player.hats.set = .tricorn,
            .back => game.player.form = .human,
            .hurt => game.hurt_player(2, game.player.pos + fixed.from_px(.{ 20, 0 })),
            .ledge => game.player.start_hop(game.player.pos[1] + 40 * fixed.one),
            .grip => {
                game.player.set_mode(.idle);
                game.player.grip = .{};
            },
            .time => game.vitals.form_time = 0,
        }
        ticks(&game, if (end == .time) heavy else .empty, if (end == .time) 60 else 1);
        try t.expect(!own.there or !own.ship.whole());
        try t.expect(!own.steering and !(own.lit and own.patch.lit));
        ticks(&game, .empty, 100);
        const want: u32 = if (late > Held.orders[0] or end == .time) 3 else 0;
        try t.expectEqual(want, own.guns.count);
        try t.expectEqual(null, own.ship_there());
        try t.expectEqual(0, lost(&game, 0));
    };
}

test "captain: another hat's arms let go of whom they hold for no harm, then all of it is over" {
    for ([_]bool{ true, false }) |swaps| {
        var game = captain(2, .right);
        stands(&game, .crab, 1, .{.{ 60, 0 }});
        try chained_to(&game, .light3);
        puts(&game, 0, .{ 60, 0 });
        try until(&game, .empty, .light3, 22);
        ticks(&game, .empty, 34);
        try t.expect(state(&game).arms.lift_of(0) != null);
        const before = lost(&game, 0);
        if (swaps) game.player.hats.set = .tricorn else game.player.form = .human;
        ticks(&game, .empty, 1);
        try t.expectEqual(null, state(&game).arms.lift_of(0));
        try t.expect(state(&game).awake);
        ticks(&game, .empty, 260);
        try t.expectEqual(before, lost(&game, 0));
        try t.expect(!state(&game).awake);
    }
}

test "captain: nothing of it is there after a reset" {
    var game = captain(3, .right);
    stands(&game, .crab, 2, .{ .{ 40, 0 }, .{ 70, 0 } });
    try chained_to(&game, .light3);
    try until(&game, .empty, .light3, 30);
    ticks(&game, heavy, 1);
    try until(&game, heavy, .arm_heavy1, 52);
    game.respawn();
    const own = state(&game);
    try t.expect(!own.awake and !own.lives_on(game.tick));

    for ([_]Actions{ attack, heavy }, [_]combat.Move{ .light1, .heavy }) |pressed, move| {
        game = captain(3, .right);
        ticks(&game, pressed, 1);
        try until(&game, .empty, move, 28);
        try t.expect(own.lives_on(game.tick));
        game.respawn();
        try t.expect(!own.awake and !own.lives_on(game.tick));
    }
}

test "captain: hurt before the pole points no shot falls out of the bow, after it one" {
    for ([_]u32{ 14, 30 }, 0..) |late, shots| for ([_]bool{ true, false }) |hurts| {
        var game = captain(2, .right);
        ticks(&game, heavy, 1);
        try until(&game, .empty, .heavy, late);
        if (hurts) {
            game.hurt_player(2, game.player.pos + fixed.from_px(.{ 20, 0 }));
        } else game.player.hats.set = .tricorn;
        ticks(&game, .empty, 130);
        try t.expectEqual(shots, state(&game).guns.count);
        try t.expectEqual(null, state(&game).ship_there());
        try t.expectEqual(null, state(&game).patch_there());
    };
}

test "captain: no arm in a wall nor in water, the ball falls all the same" {
    for ([_]bool{ true, false }) |walls| {
        var game = captain(3, .right);
        const him = fixed.px(game.player.feet_middle());
        const tile: @Vector(2, i32) = @splat(layout.tile_px);
        if (walls) for (2..9) |x| for (0..5) |y| {
            const off = @Vector(2, i32){ @intCast(x), @as(i32, @intCast(y)) - 2 } * tile;
            game.solid.set(game_overworld.tile_index(him + off));
        };
        if (!walls) test_util.feet_at(&game, test_util.open_sea());
        ticks(&game, attack, 1);
        try until(&game, .empty, .light1, 12);
        try t.expectEqual(3, balls(&game, .stab) + balls(&game, .small));
        try chained_to(&game, .light2);
        try until(&game, .empty, .light2, 20);
        try t.expectEqual(0, arms_live(&game));
        try chained_to(&game, .light3);
        try until(&game, .empty, .light3, 22);
        try t.expectEqual(0, arms_live(&game));
        try t.expectEqual(1, balls(&game, .comet));
        ticks(&game, .empty, 60);
        if (!walls) for (&game.runs.captain.marks.list) |*mark|
            try t.expect(!mark.live or !mark.kind.is_of_earth());
    }
}

test "captain: a ball on open water punches a hole: it opens, claps, whips up, its drop is back" {
    const told = [_][4]recipe.Id{
        .{
            .pirate_hole_small_bowl,
            .pirate_hole_small_slam,
            .pirate_hole_small_jet,
            .pirate_hole_small_drop,
        },
        .{ .pirate_hole_bowl3, .pirate_hole_slam3, .pirate_hole_jet3, .pirate_hole_drop3 },
    };
    for (told, [_]Actions{ attack, heavy }) |sounds, pressed| {
        var game = captain(3, .right);
        test_util.feet_at(&game, test_util.open_sea());
        ticks(&game, pressed, 1);
        var heard: usize = 0;
        var holes: usize = 0;
        for (0..200) |_| {
            ticks(&game, .empty, 1);
            if (heard < sounds.len and game.sounds.contains(sounds[heard])) heard += 1;
            for ([_]recipe.Id{ .captain_land_3, .captain_land2_3, .captain_bite_3 }) |dry|
                try t.expect(!game.sounds.contains(dry));
            for (&state(&game).marks.list) |*mark| {
                holes += @intFromBool(mark.kind == .hole and mark.age(game.tick) != null);
                try t.expect(!mark.live or mark.kind != .flare or mark.age(game.tick) == null);
            }
        }
        try t.expectEqual(sounds.len, heard);
        try t.expect(holes > 60);
    }
}

test "captain: held over the sea no hole of her salvos opens in another, all three stages" {
    var game = captain(3, .right);
    test_util.feet_at(&game, test_util.open_sea());
    ticks(&game, heavy, 1);
    var most: usize = 0;
    for (0..700) |_| {
        ticks(&game, heavy, 1);
        var open: [8]*const Strikes.Mark = undefined;
        var count: usize = 0;
        for (&state(&game).marks.list) |*mark| {
            const age = mark.age(game.tick) orelse continue;
            if (mark.kind != .hole or age >= mark.water_hole().claps_at()) continue;
            for (open[0..count]) |other| {
                const wide = mark.water_hole().rim() + other.water_hole().rim();
                try t.expect(@abs(mark.at[0] - other.at[0]) + 1 >= wide);
            }
            open[count] = mark;
            count += 1;
        }
        most = @max(most, count);
    }
    try t.expectEqual(2, most);
}

test "captain: who is nearer than 40 px is thrown away from him, wherever the blow fell" {
    var game = captain(1, .right);
    stands(&game, .crab, 1, .{.{ 30, 0 }});
    ticks(&game, attack, 1);
    try until(&game, .empty, .light1, 17);
    const one = for (&state(&game).falls.list) |*one| {
        if (one.live) break one;
    } else return error.NoBall;
    while (game.tick + 1 < one.lands_at()) ticks(&game, .empty, 1);
    // on his side of the ball
    puts_at(&game, 0, .{ @min(one.at[0] - 10, feet(&game)[0] + 37), one.at[1] });
    const x = foe_at(&game, 0)[0];
    ticks(&game, .empty, 12);
    try t.expect(foe_at(&game, 0)[0] > x + 3);
}

test "captain: called again out of the cloud she is the same ship, one at a time" {
    var game = captain(2, .right);
    ticks(&game, heavy, 1);
    try until(&game, heavy, .arm_heavy1, 45);
    try until(&game, .empty, .arm_heavy2, 9);
    const t_was = state(&game).ship.t;
    ticks(&game, heavy, 1);
    try until(&game, heavy, .arm_heavy1, 2);
    try t.expect(state(&game).ship.t > t_was);
    ticks(&game, heavy, 50);
    try t.expect(state(&game).ship.whole());
}

const sticks = [_]Action{ .up, .down, .left, .right };
const keys = [_]Action{ .attack, .attack, .heavy, .heavy, .roll, .swap };

fn mashed(random: std.Random, held: *Actions) Actions {
    if (random.uintLessThan(u8, 24) != 0) return held.*;
    held.* = .empty;
    const pressed = random.uintLessThan(usize, 2 * keys.len);
    if (pressed < keys.len) held.insert(keys[pressed]);
    const way = random.uintLessThan(usize, 3 * sticks.len);
    if (way < sticks.len) held.insert(sticks[way]);
    return held.*;
}

const Root = struct { game: *Game };

test "captain: any keys, any foes: what must hold holds; restored it runs on the same" {
    const buf = try t.allocator.alloc(u8, dump.size(Root));
    defer t.allocator.free(buf);
    for ([_]Kind{ .crab, test_util.big, .grazer }) |kind| for (0..8) |seed| {
        var random = std.Random.DefaultPrng.init(seed);
        var held: Actions = .empty;
        var game = captain(@intCast(1 + seed % 3), dirs[seed % 4]);
        test_wheel.placed(&game, kind, 5, .{
            .{ 40, 0 }, .{ 60, 6 }, .{ -40, 0 }, .{ 90, -6 }, .{ -70, 4 },
        });
        for (0..5) |i| if (i % 2 == 0) {
            game.mobs.shield[i].heat();
            game.mobs.hp[i] = 60;
        };
        var restored = Game.init_plain();
        var copied = false;
        var was_loose = false;
        for (0..900) |tick| {
            const calls = state(&game).steering or state(&game).arms.any();
            if (!copied and tick > 300 and (calls or tick == 500)) {
                copied = true;
                var writer: std.Io.Writer = .fixed(buf);
                try dump.write(&writer, Root{ .game = &game });
                _ = try dump.read(writer.buffered(), Root{ .game = &restored });
            }
            const pressed = mashed(random.random(), &held);
            errdefer std.debug.print("{t} seed {d} tick {d}\n", .{ kind, seed, tick });
            const was = game.tick;
            both(&game, pressed);
            // a blow falls after his weapon's step: the next one hears of it, a stop is none
            const steers = game.player.mode == .attack and
                game.player.move == fight_form_pirate_captain.steers;
            if (game.tick != was) {
                const loose = state(&game).steering and !steers;
                try t.expect(!loose or !was_loose);
                was_loose = loose;
            }
            try holds_true(&game);
            if (!copied) continue;
            both(&restored, pressed);
            try t.expectEqual(game.player.pos, restored.player.pos);
            try t.expectEqual(game.mobs.hp, restored.mobs.hp);
            try t.expectEqual(state(&game).guns.count, state(&restored).guns.count);
        }
    };
}

fn both(game: *Game, pressed: Actions) void {
    game.vitals.health = @max(game.vitals.health, 80);
    game.vitals.stamina = (health.Vitals{}).stamina;
    if (game.tick % 200 == 0 and game.player.mode == .idle) game.player.hats.set = .scarf;
    game.step(pressed);
}

fn holds_true(game: *Game) !void {
    const own = state(game);
    const player = &game.player;
    errdefer std.debug.print("{t} {t} {d} arms {d} ship {}\n", .{
        player.mode, player.move, player.mode_ticks, arms_live(game), own.there,
    });
    // the list was never full, or a call would not have come
    try t.expect(own.falls.room() != null);
    try t.expect(own.arms.room() != null);
    for (&own.arms.list, 0..) |*arm, a| {
        if (!arm.live) continue;
        const mob = arm.mob orelse continue;
        try t.expect(game.mobs.alive(mob));
        if (arm.deed != .ties) try t.expect(foe.light(&game.mobs, mob));
        for (own.arms.list[a + 1 ..]) |*other| try t.expect(!other.live or other.mob != mob);
    }
    if (player.hats.set != .scarf) try t.expect(!own.steering);
    if (own.steering) try t.expect(own.there);
    try t.expect(own.pasts <= 5);
    if (own.steering) try t.expect(own.stage <= player.gain + 1);
}
