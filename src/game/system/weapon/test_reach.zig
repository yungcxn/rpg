//! tests: Shepherd's Reach: the hold off, the run, the bell, the rake

const FightAnnoy = @import("../fight/Annoy.zig");
const Game = @import("../../Game.zig");
const Reach = @import("Reach.zig");
const Wellchain = @import("Wellchain.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const entity_mob = @import("../../entity/mob.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_class = @import("../../fight/class.zig");
const fight_weapon_reach = @import("../../fight/weapon/reach.zig");
const player_look = @import("../../player/look.zig");
const recipe = @import("recipe");
const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;

fn reach_at(kind: entity_mob.Kind, dx: f32, level: u2) Game {
    var game = Game.init_plain();
    game.mobs.kind[0] = kind;
    _ = test_util.mob_target(&game, dx);
    game.mobs.hp[0] = 2000;
    game.mobs.poise[0] = 200;
    game.player.weapon = .reach;
    game.skilltree.set_blade_level(.reach, level);
    return game;
}

fn annoying(game: *const Game, i: usize) u3 {
    return game.statuses.stacks(.mob(i), .annoying);
}

// the key held `held` ticks, then let go for `after`
fn hold(
    game: *Game,
    key: @import("../../input/control.zig").Action,
    held: usize,
    after: usize,
) void {
    for (0..held) |_| game.step(test_util.press(key));
    for (0..after) |_| game.step(.empty);
}

test "reach: a jab holds a light mob off at the point, a heavy one stays" {
    var game = reach_at(.grazer, 22, 1);
    hold(&game, .attack, 1, 30);
    const jab_reach = fight_class.spec(.reach, .light1).reach;
    try t.expect(game.mobs.hp[0] < 2000);
    const gap = Wellchain.out_to(game.make_scene(), game.mobs.body_of(0));
    const held_at: f32 = @floatFromInt(jab_reach - fight_weapon_reach.bay_short);
    try t.expectApproxEqAbs(held_at, gap, 3);
    var big = reach_at(.banger, 22, 1);
    const home = engine_fixed.to_float(big.mobs.middle(0));
    hold(&big, .attack, 1, 30);
    try t.expect(big.mobs.hp[0] < 2000);
    try t.expectApproxEqAbs(home[0], engine_fixed.to_float(big.mobs.middle(0))[0], 3);
}

test "reach: a tap jabs, light held levels and runs while stamina lasts, let go it thrusts" {
    var tap = reach_at(.grazer, 200, 1);
    hold(&tap, .attack, 4, 1);
    for (0..20) |_| {
        try t.expect(tap.player.move == .light1);
        tap.step(.empty);
    }
    var game = reach_at(.grazer, 200, 1);
    hold(&game, .attack, fight_combat.charge_min + 2, 0);
    try t.expectEqual(.reach_run, game.player.move);
    var run = game;
    run.step(.empty);
    run.step(.empty);
    try t.expectEqual(.sprint_attack, run.player.move);
    var ticks: usize = 0;
    while (game.player.move == .reach_run and game.player.mode == .attack) : (ticks += 1) {
        game.step(test_util.press(.attack));
        try t.expect(ticks < 2000);
    }
    try t.expect(ticks > 120 and game.vitals.stamina <= 0);
}

test "reach: the run throws a light mob aside and passes, a heavy one is only struck" {
    for ([_]entity_mob.Kind{ .grazer, .banger }, [_]bool{ true, false }) |kind, thrown| {
        for ([_]u2{ 1, 3 }) |level| {
            var game = reach_at(kind, 40, level);
            const home = engine_fixed.to_float(game.mobs.middle(0));
            var keys = test_util.press(.attack);
            keys.insert(.right);
            for (0..50) |_| game.step(keys);
            try t.expect(game.mobs.hp[0] < 2000);
            const off = @abs(engine_fixed.to_float(game.mobs.middle(0))[1] - home[1]);
            try t.expectEqual(thrown, off > 8);
            try t.expectEqual(thrown and level == 3, annoying(&game, 0) > 0);
        }
    }
}

test "reach: the heavy makes its target annoying by blade level and hops back out" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = reach_at(.banger, 30, level);
        const from = engine_fixed.to_float(game.player.feet_middle())[0];
        hold(&game, .heavy, 1, 45);
        try t.expectEqual(@as(u3, level), annoying(&game, 0));
        try t.expect(engine_fixed.to_float(game.player.feet_middle())[0] < from - 18);
    }
}

test "reach: the second heavy springs in only over the ground a hop back gave" {
    for ([_]entity_mob.Kind{ .banger, .grazer }) |kind| {
        var game = reach_at(kind, 30, 1);
        game.step(test_util.press(.heavy));
        const chain_from = fight_class.spec(.reach, .heavy).chain_from;
        while (game.player.mode_ticks < chain_from) game.step(.empty);
        game.step(test_util.press(.heavy));
        try t.expectEqual(fight_combat.Move.heavy2, game.player.move);
        const from = engine_fixed.to_float(game.player.feet_middle())[0];
        const spec = fight_class.spec(.reach, .heavy2);
        while (game.player.mode_ticks < spec.windup + spec.active) game.step(.empty);
        const went = engine_fixed.to_float(game.player.feet_middle())[0] - from;
        try t.expect(if (kind == .banger) went > 15 else went < 6);
    }
}

// three light mobs round the player and one heavy, all awake and standing
fn ring(level: u2) Game {
    var game = reach_at(.grazer, 0, level);
    const at = engine_fixed.to_float(game.mobs.middle(0));
    const places = [_]@Vector(2, f32){ .{ -28, 0 }, .{ 0, -26 }, .{ 4, 28 }, .{ -20, -20 } };
    const kinds = [_]entity_mob.Kind{ .grazer, .collie, .grazer, .banger };
    var homes: [places.len][2]i32 = undefined;
    for (places, &homes) |offset, *home| {
        const whole: @Vector(2, i32) = @intFromFloat(@floor(at + offset));
        home.* = whole;
    }
    test_util.arena(&game, &homes, &kinds);
    for (0..places.len) |i| {
        const middle = engine_fixed.to_float(game.mobs.middle(i));
        game.mobs.pos[i] += engine_fixed.from_floats(at + places[i] - middle);
        test_util.still(&game, i);
        game.mobs.hp[i] = 2000;
    }
    game.player.place(engine_fixed.from_floats(.{ at[0] - 8, at[1] - 28 }));
    game.player.dir = .right;
    return game;
}

test "reach: the held heavy rakes the light ones round into one annoying heap ahead" {
    var game = ring(2);
    hold(&game, .heavy, fight_combat.charge_full + 4, 0);
    const feet = engine_fixed.to_float(game.player.feet_middle());
    const spec = fight_class.spec(.reach, .charged);
    game.step(.empty);
    var ticks: usize = 0;
    while (game.player.mode_ticks < spec.windup + spec.active) : (ticks += 1) {
        game.step(.empty);
        try t.expect(game.player.move == .charged and ticks < 200);
    }
    for (0..3) |i| {
        const middle = engine_fixed.to_float(game.mobs.middle(i));
        try t.expect(middle[0] > feet[0] + 12 and @abs(middle[1] - feet[1]) < 22);
        try t.expectEqual(@as(u3, 2), annoying(&game, i));
    }
    const heap_x = engine_fixed.float_of(game.mobs.middle(3)[0]);
    try t.expect(heap_x < feet[0] and annoying(&game, 3) == 2);
    for (0..fight_combat.hop_wait + fight_combat.back_hop_ticks + 2) |_| game.step(.empty);
    try t.expect(engine_fixed.to_float(game.player.feet_middle())[0] < feet[0] - 18);
}

test "reach: the raking body turns through every facing each round, then hops up and lands" {
    var game = ring(1);
    hold(&game, .heavy, fight_combat.charge_full + 4, 1);
    const spec = fight_class.spec(.reach, .charged);
    while (game.player.mode_ticks < spec.windup) game.step(.empty);
    const Dir = @import("engine:sheet/Strip.zig").Dir;
    const quarters = 4 * fight_weapon_reach.rake_rounds + 1;
    var seen: [quarters]Dir = undefined;
    var turns: usize = 0;
    var highest: f32 = 0;
    while (game.player.mode == .attack) : (game.step(.empty)) {
        const shown = player_look.shown_dir(&game.player);
        if (turns == 0 or seen[turns - 1] != shown) {
            try t.expect(turns < seen.len);
            seen[turns] = shown;
            turns += 1;
        }
        const lift = game.player.hop_lift();
        const hopping = spec.hopped(game.player.mode_ticks) != null;
        try t.expectEqual(hopping, player_look.frame(&game.player) == 2);
        highest = @max(highest, lift);
    }
    try t.expectEqual(quarters, turns);
    const clockwise = [_]Dir{ .right, .down, .left, .up };
    for (seen, 0..) |dir, k| try t.expectEqual(clockwise[k % 4], dir);
    try t.expect(highest > 5 and game.player.hop_lift() == 0);
}

test "reach: the rake whooshes once a round, each round higher" {
    var game = ring(1);
    hold(&game, .heavy, fight_combat.charge_full + 4, 1);
    var whooshes: usize = 0;
    var last_pitch: i8 = std.math.minInt(i8);
    while (game.player.mode == .attack) : (game.step(.empty)) {
        const whoosh = game.sounds.of(.reach_rake) orelse continue;
        try t.expect(whoosh.pitch > last_pitch);
        last_pitch = whoosh.pitch;
        whooshes += 1;
    }
    try t.expectEqual(fight_weapon_reach.rake_rounds, whooshes);
}

test "reach: the levelled run strides through its six frames, on along the facing unsteered" {
    var game = reach_at(.grazer, 200, 1);
    var keys = test_util.press(.attack);
    hold(&game, .attack, fight_combat.charge_min + 4, 0);
    keys.insert(.right);
    var seen: u8 = 0;
    for (0..40) |_| {
        game.step(keys);
        seen |= @as(u8, 1) << @intCast(player_look.frame(&game.player));
    }
    try t.expectEqual(0b111_1110, seen);
    game.player.dir = .down;
    const at = game.player.pos;
    var strode: u8 = 0;
    for (0..20) |_| {
        game.step(test_util.press(.attack));
        strode |= @as(u8, 1) << @intCast(player_look.frame(&game.player));
    }
    const ran_down = game.player.pos[1] > at[1] + 20 * engine_fixed.one;
    try t.expect(game.player.move == .reach_run and ran_down);
    try t.expectEqual(at[0], game.player.pos[0]);
    try t.expect(strode & ~@as(u8, 1) != 0);
}

test "reach: the rake leaves a fresh light herd alive at every level" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = ring(level);
        for (0..3) |i| game.mobs.hp[i] = game.mobs.row(i).hp;
        const round = fight_class.spec(.reach, .charged);
        hold(&game, .heavy, fight_combat.charge_full + 4, round.windup + round.active + 10);
        for (0..3) |i| try t.expect(game.mobs.alive(i) and annoying(&game, i) > 0);
    }
}

test "reach: annoying mobs heaped together go for each other, a lone one for the player" {
    var game = ring(1);
    game.statuses.add(.mob(0), .annoying, 600, 1);
    const feet = engine_fixed.to_float(game.player.feet_middle());
    const feet_at = engine_fixed.from_floats(feet);
    try t.expectEqual(
        FightAnnoy.Aim.player,
        FightAnnoy.gather(game.make_scene()).aim(game.make_scene(), 0, feet_at),
    );
    game.statuses.add(.mob(3), .annoying, 600, 1);
    const got = FightAnnoy.gather(game.make_scene()).aim(game.make_scene(), 0, feet_at);
    try t.expectEqual(FightAnnoy.Aim{ .mob = 3 }, got);
}

// the ticks out of the next `ticks` that play `sound`
fn heard(
    game: *Game,
    keys: @import("../../input/control.zig").Actions,
    ticks: usize,
    sound: recipe.Id,
) u32 {
    var count: u32 = 0;
    for (0..ticks) |_| {
        game.step(keys);
        count += @intFromBool(game.sounds.contains(sound));
    }
    return count;
}

test "reach: a jab stabs, the thrust pierces, the heavy rings the bell of its blade level" {
    var jab = reach_at(.grazer, 22, 1);
    jab.step(test_util.press(.attack));
    try t.expect(heard(&jab, .empty, 30, .reach_stab) == 1);
    const bells_of = [_]recipe.Id{ .reach_bell_1, .reach_bell_2, .reach_bell_3 };
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = reach_at(.banger, 30, level);
        game.step(test_util.press(.heavy));
        for (0..45) |_| {
            game.step(.empty);
            for (bells_of, 1..) |bell, bell_level| {
                if (game.sounds.contains(bell)) try t.expectEqual(level, bell_level);
            }
        }
        try t.expect(annoying(&game, 0) == level);
    }
}

test "reach: under a jab the level's bell taps, under the heavy only its own bell rings" {
    for ([_]u2{ 1, 2, 3 }, Reach.taps) |level, tap| {
        var jab = reach_at(.grazer, 22, level);
        jab.step(test_util.press(.attack));
        try t.expectEqual(@as(u32, 1), heard(&jab, .empty, 30, tap));

        var heavy = reach_at(.banger, 30, level);
        heavy.step(test_util.press(.heavy));
        for (0..45) |_| {
            heavy.step(.empty);
            for (Reach.taps ++ Reach.rings) |small| try t.expect(!heavy.sounds.contains(small));
        }
    }
}

test "reach: the run is heard once as it levels, then only its strides' footfalls" {
    var game = reach_at(.grazer, 200, 1);
    var keys = test_util.press(.attack);
    keys.insert(.right);
    const levelled = heard(&game, keys, fight_combat.charge_min + 2, .reach_level);
    try t.expectEqual(@as(u32, 1), levelled);
    try t.expectEqual(.reach_run, game.player.move);
    var steps: u32 = 0;
    for (0..60) |_| {
        const last = game.steps.at;
        game.step(keys);
        try t.expect(!game.sounds.contains(.reach_level) and !game.sounds.contains(.reach_jab));
        steps += @intFromBool(game.steps.at != last);
    }
    // two footfalls a six frame cycle of five ticks each
    try t.expectEqual(@as(u32, 4), steps);
}

test "reach: the heavy hops back off a heavy body with a scuff and lands on both feet" {
    var game = reach_at(.banger, 22, 1);
    game.step(test_util.press(.heavy));
    const spec = fight_class.spec(.reach, .heavy);
    const hop_at = spec.windup + spec.active + fight_combat.hop_wait;
    while (game.player.mode_ticks + 1 < hop_at) game.step(.empty);
    try t.expectEqual(@as(u32, 1), heard(&game, .empty, 1, .reach_hop));
    const before_land = fight_combat.back_hop_ticks - 2;
    try t.expectEqual(@as(u32, 0), heard(&game, .empty, before_land, .reach_land));
    const last = game.steps.at;
    try t.expectEqual(@as(u32, 1), heard(&game, .empty, 1, .reach_land));
    try t.expect(game.steps.at != last);
}

test "reach: the heavy stands its ground on a miss and off a light body: no hop" {
    const Case = struct { entity_mob.Kind, f32 };
    const cases = [_]Case{ .{ .banger, 200 }, .{ .grazer, 22 } };
    for (cases) |case| {
        var game = reach_at(case[0], case[1], 1);
        const at = game.player.pos;
        game.step(test_util.press(.heavy));
        const spec = fight_class.spec(.reach, .heavy);
        const end = spec.windup + spec.active + fight_combat.hop_wait + fight_combat.back_hop_ticks;
        try t.expectEqual(@as(u32, 0), heard(&game, .empty, end, .reach_hop));
        try t.expect(game.player.pos[0] >= at[0]);
    }
}

test "reach: the run stops short of a heavy body and hops back, unhurt" {
    var game = reach_at(.banger, 70, 1);
    const hp = game.vitals.health;
    var hopped = false;
    for (0..120) |_| {
        game.step(test_util.press(.attack));
        try t.expect(!engine_vecmath.overlaps(game.player.feet(), game.mobs.body_of(0)));
        if (game.player.move == .run_hop) hopped = true;
        if (hopped) break;
    }
    try t.expect(hopped);
    for (0..40) |_| game.step(.empty);
    try t.expectEqual(hp, game.vitals.health);
    const feet = game.player.feet();
    try t.expect(game.mobs.body_of(0)[0] - (feet[0] + feet[2]) > fight_weapon_reach.bump_px);
}
