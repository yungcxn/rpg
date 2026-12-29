//! tests: every attack breaks things: where a blow hurts a mob it breaks a pot and a bush too

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Game = @import("../../Game.zig");
const combat = @import("../../fight/combat.zig");
const input_control = @import("../../input/control.zig");
const health = @import("../../player/health.zig");
const game_overworld = @import("../../overworld.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;
const Actions = input_control.Actions;
const built = &game_overworld.built;

const Play = enum {
    light,
    heavy,
    light_held,
    heavy_held,
    lights,
    heavies,
    light_heavy,
    roll_light,
    run_light,

    fn keys(play: Play, tick: usize, ahead: input_control.Action) Actions {
        const light = test_util.press(.attack);
        const heavy = test_util.press(.heavy);
        return switch (play) {
            .light => if (tick == 0) light else .empty,
            .heavy => if (tick == 0) heavy else .empty,
            .light_held => if (tick < held_ticks) light else .empty,
            .heavy_held => if (tick < held_ticks) heavy else .empty,
            .lights => if (tick % 14 == 0) light else .empty,
            .heavies => if (tick % 24 == 0) heavy else .empty,
            .light_heavy => switch (tick) {
                0 => light,
                20 => heavy,
                else => .empty,
            },
            .roll_light => switch (tick) {
                0 => .initMany(&.{ .roll, ahead }),
                14 => light,
                else => .empty,
            },
            .run_light => switch (tick) {
                0...23 => .initMany(&.{ .run, ahead }),
                24, 25 => .initMany(&.{ .run, ahead, .attack }),
                else => .empty,
            },
        };
    }
};

const held_ticks = 100;
const run_ticks = 200;

const Case = struct {
    weapon: combat.Weapon,
    play: Play,
    level: u2,
    dir: SheetStrip.Dir,
    // whole px ahead of his feet
    far: i32 = 0,
};

// what stands there: a crab that takes no harm of it, a pot, one in the other
const Spot = enum { foe, thing, both };

// no wall and no other thing round `at`
fn clear_round(game: *Game, at: @Vector(2, i32), k: usize) void {
    const px = fixed.px(at);
    const far = 14;
    var y: i32 = -far;
    while (y <= far) : (y += 1) {
        var x: i32 = -far;
        while (x <= far) : (x += 1) {
            const spot = px + @Vector(2, i32){ x, y } * @as(@Vector(2, i32), @splat(16));
            if (@reduce(.Or, spot < @as(@Vector(2, i32), @splat(0)))) continue;
            game.solid.unset(game_overworld.tile_index(spot));
        }
    }
    for (0..built.obj_pos.len) |i| if (i != k) game.progress.gone.set(i);
}

const Out = struct { hurt: bool, broke: bool };

fn plays(case: Case, spot: Spot) Out {
    var game = Game.init_plain();
    test_util.wields(&game, case.weapon, case.level);
    const k = test_util.first_object(.pot);
    const middle = fixed.from_px(built.obj_pos[k] + @as(@Vector(2, i32), @splat(8)));
    clear_round(&game, middle, k);
    if (spot == .foe)
        game.progress.gone.set(k)
    else
        game.solid.set(game_overworld.tile_index(built.obj_pos[k]));
    test_util.arena(&game, &.{built.obj_pos[k]}, &.{.crab});
    game.mobs.pos[0] += middle - game.mobs.middle(0);
    const stood = game.mobs.pos[0];
    if (spot == .thing) game.mobs.n = 0;

    const way = case.dir.way();
    // the plough strikes only behind him (kb/design/forms.txt)
    const far = if (case.weapon == .plough) -case.far else case.far;
    const off = way * @as(@Vector(2, i32), @splat(far));
    test_util.feet_at(&game, middle + fixed.from_px(.{ 0, 6 }) - fixed.from_px(off));
    game.player.dir = case.dir;
    game.step(.empty);
    game.player.dir = case.dir;
    const ahead: input_control.Action = switch (case.dir) {
        .down => .down,
        .up => .up,
        .left => .left,
        .right => .right,
    };
    const full = 60_000;
    game.mobs.hp[0] = full;
    var out: Out = .{ .hurt = false, .broke = false };
    for (0..run_ticks) |tick| {
        game.vitals.stamina = 7000;
        game.vitals.health = 100;
        game.vitals.mana = health.in_parts(game.skilltree.vessel);
        game.player.blood.stacks = 5;
        if (spot != .thing) {
            game.mobs.pos[0] = stood;
            test_util.still(&game, 0);
            game.mobs.hp[0] = full;
            game.statuses.clear(.mob(0));
        }
        // his birds are no weapon in his hand
        game.crows.reset();
        game.step(case.play.keys(tick, ahead));
        out.hurt = out.hurt or (spot != .thing and game.mobs.hp[0] < full);
        out.broke = out.broke or (spot != .foe and game.progress.gone.isSet(k));
    }
    return out;
}

const far_most = 9;

fn far_px(nth: usize) i32 {
    return 12 + 14 * @as(i32, @intCast(nth));
}

// a mob is a little wider than a pot: at the edge of a blow it alone is met
fn misses(case: Case, hurts: *usize) usize {
    var one = case;
    var last_missed = false;
    var count: usize = 0;
    for (0..far_most) |nth| {
        one.far = far_px(nth);
        const missed = if (plays(one, .foe).hurt) missed: {
            hurts.* += 1;
            break :missed !plays(one, .thing).broke and !plays(one, .both).broke;
        } else false;
        count += @intFromBool(missed and last_missed);
        last_missed = missed;
    }
    return count;
}

const looks = [_]struct { u2, SheetStrip.Dir }{ .{ 1, .up }, .{ 3, .right } };
const parts = 16;

fn walks(part: usize) !void {
    var red: usize = 0;
    for (std.enums.values(combat.Weapon), 0..) |weapon, w| {
        if (w % parts != part) continue;
        var hurts: usize = 0;
        for (std.enums.values(Play)) |play| for (looks) |look| {
            const case: Case = .{
                .weapon = weapon,
                .play = play,
                .level = look[0],
                .dir = look[1],
            };
            const missed = misses(case, &hurts);
            if (missed == 0) continue;
            red += 1;
            std.debug.print("{t} {t} level {d} {t}: hurts a mob where a pot stays whole\n", .{
                weapon, play, look[0], look[1],
            });
        };
        if (hurts > 0) continue;
        red += 1;
        std.debug.print("{t} hurts nobody here: the walk proves nothing of it\n", .{weapon});
    }
    try t.expectEqual(0, red);
}

test "things: where a move hurts a mob it breaks a pot too, 1 of 16 weapons" {
    try walks(0);
}

test "things: the same, 2 of 16" {
    try walks(1);
}

test "things: the same, 3 of 16" {
    try walks(2);
}

test "things: the same, 4 of 16" {
    try walks(3);
}

test "things: the same, 5 of 16" {
    try walks(4);
}

test "things: the same, 6 of 16" {
    try walks(5);
}

test "things: the same, 7 of 16" {
    try walks(6);
}

test "things: the same, 8 of 16" {
    try walks(7);
}

test "things: the same, 9 of 16" {
    try walks(8);
}

test "things: the same, 10 of 16" {
    try walks(9);
}

test "things: the same, 11 of 16" {
    try walks(10);
}

test "things: the same, 12 of 16" {
    try walks(11);
}

test "things: the same, 13 of 16" {
    try walks(12);
}

test "things: the same, 14 of 16" {
    try walks(13);
}

test "things: the same, 15 of 16" {
    try walks(14);
}

test "things: the same, 16 of 16" {
    try walks(15);
}
