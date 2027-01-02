//! tests: Shepherd's Reach: the hold off, the run, the bell, the rake

const Annoy = @import("../fight/Annoy.zig");
const Game = @import("../../Game.zig");
const Reach = @import("Reach.zig");
const Wellchain = @import("Wellchain.zig");
const entity_mob = @import("../../entity/mob.zig");
const combat = @import("../../fight/combat.zig");
const class = @import("../../fight/class.zig");
const fight_weapon_reach = @import("../../fight/weapon/reach.zig");
const player_look = @import("../../player/look.zig");
const wield = @import("../../player/wield.zig");
const reach_beats = @import("../../art/weapon/reach/beats.zig");
const quick = @import("engine:quick.zig");
const Dir = @import("engine:sheet/Strip.zig").Dir;
const recipe = @import("recipe");
const std = @import("std");
const fixed = @import("engine:fixed.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;

fn reach_at(kind: entity_mob.Kind, dx: i32, level: u2) Game {
    var game = Game.init_plain();
    test_util.become(&game, 0, kind);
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
    const jab_reach = class.spec(.reach, .light1).reach;
    try t.expect(game.mobs.hp[0] < 2000);
    const gap = Wellchain.out_to(game.make_scene(), game.mobs.body_of(0));
    try t.expect(@abs(gap - (jab_reach - fight_weapon_reach.bay_short)) <= 3);
    var big = reach_at(test_util.big, 22, 1);
    const home = fixed.to_float(big.mobs.middle(0));
    hold(&big, .attack, 1, 30);
    try t.expect(big.mobs.hp[0] < 2000);
    try t.expectApproxEqAbs(home[0], fixed.to_float(big.mobs.middle(0))[0], 3);
}

test "reach: a tap jabs, light held levels and runs while stamina lasts, let go it thrusts" {
    var tap = reach_at(.grazer, 200, 1);
    hold(&tap, .attack, 4, 1);
    for (0..20) |_| {
        try t.expect(tap.player.move == .light1);
        tap.step(.empty);
    }
    var game = reach_at(.grazer, 200, 1);
    hold(&game, .attack, combat.charge_min + 2, 0);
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
    try t.expect(ticks > 120 and game.vitals.stamina == 0);
}

test "reach: the run throws a light mob aside and passes, a heavy one is only struck" {
    for ([_]entity_mob.Kind{ .grazer, test_util.big }, [_]bool{ true, false }) |kind, thrown| {
        for ([_]u2{ 1, 3 }) |level| {
            var game = reach_at(kind, 40, level);
            const home = fixed.to_float(game.mobs.middle(0));
            var keys = test_util.press(.attack);
            keys.insert(.right);
            for (0..50) |_| game.step(keys);
            try t.expect(game.mobs.hp[0] < 2000);
            const off = @abs(fixed.to_float(game.mobs.middle(0))[1] - home[1]);
            try t.expectEqual(thrown, off > 8);
            try t.expectEqual(thrown and level == 3, annoying(&game, 0) > 0);
        }
    }
}

test "reach: the heavy makes its target annoying by blade level and hops back out" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = reach_at(test_util.big, 30, level);
        const from = fixed.to_float(game.player.feet_middle())[0];
        hold(&game, .heavy, 1, 45);
        try t.expectEqual(@as(u3, level), annoying(&game, 0));
        try t.expect(fixed.to_float(game.player.feet_middle())[0] < from - 18);
    }
}

test "reach: the second heavy springs in only over the ground a hop back gave" {
    for ([_]entity_mob.Kind{ test_util.big, .grazer }) |kind| {
        var game = reach_at(kind, 30, 1);
        game.step(test_util.press(.heavy));
        const chain_from = class.spec(.reach, .heavy).chain_from;
        while (game.player.mode_ticks < chain_from) game.step(.empty);
        game.step(test_util.press(.heavy));
        try t.expectEqual(combat.Move.heavy2, game.player.move);
        const from = fixed.to_float(game.player.feet_middle())[0];
        const spec = class.spec(.reach, .heavy2);
        while (game.player.mode_ticks < spec.windup + spec.active) game.step(.empty);
        const went = fixed.to_float(game.player.feet_middle())[0] - from;
        try t.expect(if (kind == test_util.big) went > 15 else went < 6);
    }
}

// three light mobs round the player and one heavy, all awake and standing
fn ring(level: u2) Game {
    var game = reach_at(.grazer, 0, level);
    const at = fixed.to_float(game.mobs.middle(0));
    const places = [_]@Vector(2, f32){ .{ -28, 0 }, .{ 0, -26 }, .{ 4, 28 }, .{ -20, -20 } };
    const kinds = [_]entity_mob.Kind{ .grazer, .collie, .grazer, test_util.big };
    var homes: [places.len][2]i32 = undefined;
    for (places, &homes) |offset, *home| {
        const whole: @Vector(2, i32) = @intFromFloat(@floor(at + offset));
        home.* = whole;
    }
    test_util.arena(&game, &homes, &kinds);
    for (0..places.len) |i| {
        const middle = fixed.to_float(game.mobs.middle(i));
        game.mobs.pos[i] += fixed.from_floats(at + places[i] - middle);
        test_util.still(&game, i);
        game.mobs.hp[i] = 2000;
    }
    game.player.place(fixed.from_floats(.{ at[0] - 8, at[1] - 28 }));
    game.player.dir = .right;
    return game;
}

test "reach: the rounds drive the light ones out, only the last blow makes annoying and calls" {
    var game = ring(2);
    hold(&game, .heavy, combat.charge_full + 4, 1);
    const Rounds = reach_beats.Rounds;
    const feet = fixed.to_float(game.player.feet_middle());
    const before = game.mobs.hp[0];
    while (game.player.mode_ticks + 1 < Rounds.windup + Rounds.blow_at) {
        game.step(.empty);
        try t.expect(!game.runs.reach.flock.runs());
    }
    const middle = fixed.to_float(game.mobs.middle(0));
    try t.expect(feet[0] - middle[0] > 30 and game.mobs.hp[0] < before);
    for (0..4) |i| try t.expectEqual(0, annoying(&game, i));
    // who stands before him as it comes down has it
    const ahead = fixed.from_floats(.{ feet[0] + 30, feet[1] });
    game.mobs.pos[1] += ahead - game.mobs.middle(1);
    while (game.player.move == .charged and game.player.mode == .attack) game.step(.empty);
    try t.expectEqual(@as(u3, 2), annoying(&game, 1));
    try t.expect(game.runs.reach.flock.runs());
}

test "reach: a round strikes where the pole is drawn in that tick, on both sides of him" {
    const Rounds = reach_beats.Rounds;
    for ([_]Dir{ .right, .left, .up, .down }) |dir| for (0..Rounds.active) |tick| {
        const passed: u32 = @intCast(tick);
        if (!Rounds.at(passed).strikes) continue;
        const now = wield.turning(dir, passed);
        const box = Reach.swept(dir, passed, .{ 0, 0 }, 1);
        const turn = std.math.degreesToRadians(@as(f32, @floatCast(now.degrees)));
        const mirror: f32 = if (dir == .left) -1 else 1;
        const along = quick.cos(turn) * mirror * 25 * @as(f32, @floatCast(now.share));
        const left: f32 = @floatFromInt(box[0]);
        const right: f32 = @floatFromInt(box[0] + box[2]);
        try t.expect(along > left - 5 and along < right + 5);
    };
}

test "reach: a bell on a foe calls the flock, a miss calls nobody" {
    for ([_]u2{ 1, 2, 3 }, [_]usize{ 1, 3, 6 }) |level, count| {
        var game = reach_at(test_util.big, 26, level);
        press_lights(&game);
        var rams: usize = 0;
        for (&game.runs.reach.flock.rams) |*ram| rams += @intFromBool(ram.state != .none);
        try t.expectEqual(count, rams);
        const before = game.mobs.hp[0];
        for (0..120) |_| game.step(.empty);
        try t.expect(game.mobs.hp[0] < before);
        try t.expect(!game.runs.reach.flock.runs());

        var alone = reach_at(.grazer, 200, level);
        press_lights(&alone);
        try t.expect(!alone.runs.reach.flock.runs());
    }
}

test "reach: after the first thrusts that hit they stand behind him, one he misses calls none" {
    for ([_]usize{ 26, 200 }) |gap| {
        var game = reach_at(test_util.big, @intCast(gap), 3);
        var most: u8 = 0;
        for (0..30) |i| {
            game.step(if (i == 0) test_util.press(.attack) else .empty);
            most = @max(most, game.runs.reach.flock.waiting.count);
        }
        try t.expectEqual(@as(u8, if (gap == 26) 3 else 0), most);
        const waiting = &game.runs.reach.flock.waiting;
        const feet = fixed.px_float(game.player.feet_middle());
        for (0..most) |i| {
            try t.expect(waiting.spot(@intCast(i))[0] < feet[0]);
        }
        for (0..60) |_| game.step(.empty);
        try t.expectEqual(0, game.runs.reach.flock.waiting.ticks);
    }
}

test "reach: the flock is heard at its own moments, a blow that met nobody only rattles" {
    for ([_]struct { at: i32, rattles: usize, flocks: usize }{
        .{ .at = 26, .rattles = 0, .flocks = 1 },
        .{ .at = 200, .rattles = 1, .flocks = 0 },
    }) |case| {
        var game = reach_at(test_util.big, case.at, 2);
        var rattles: usize = 0;
        var flocks: usize = 0;
        var butts: usize = 0;
        for (0..140) |i| {
            game.step(if (i == 0) test_util.press(.heavy) else .empty);
            rattles += @intFromBool(game.sounds.contains(.reach_rattle_2));
            flocks += @intFromBool(game.sounds.contains(.reach_flock_2));
            butts += @intFromBool(game.sounds.contains(.reach_butt_2) or
                game.sounds.contains(.reach_butt_2_b));
        }
        try t.expectEqual(case.rattles, rattles);
        try t.expectEqual(case.flocks, flocks);
        try t.expectEqual(case.flocks > 0, butts > 0);
    }
}

test "reach: after the rounds one breath is still, then the ground breaks and all come" {
    var game = reach_at(test_util.big, 200, 3);
    const flock = &game.runs.reach.flock;
    flock.call(game.make_scene(), .held, 2, 1);
    for (0..19) |_| {
        game.step(.empty);
        try t.expect(!game.sounds.contains(.reach_thunder_3));
        for (&flock.rams) |*ram| try t.expect(ram.state == .none or ram.state == .hidden);
    }
    game.step(.empty);
    try t.expect(game.sounds.contains(.reach_thunder_3) and game.sounds.contains(.reach_tears2_3));
    var heaps: usize = 0;
    for (&flock.heaps) |*heap| heaps += @intFromBool(heap.ticks > 0);
    try t.expect(heaps > 0);
    for (0..300) |_| game.step(.empty);
    for (&flock.heaps) |*heap| try t.expectEqual(0, heap.ticks);
}

test "reach: a flock keeps its way when the next one is called to another side" {
    var game = reach_at(test_util.big, 200, 1);
    const flock = &game.runs.reach.flock;
    flock.call(game.make_scene(), .light, 0, 1);
    for (0..10) |_| game.step(.empty);
    const before = flock.rams[0].at;
    game.player.dir = .up;
    flock.call(game.make_scene(), .light, 0, 1);
    game.step(.empty);
    try t.expect(flock.rams[0].at[0] > before[0]);
    try t.expectEqual(before[1], flock.rams[0].at[1]);
}

// the three lights, until the long one has struck
fn press_lights(game: *Game) void {
    for (0..200) |_| {
        const done = game.player.move == .light3 and game.player.mode_ticks > 14;
        if (done and game.player.mode == .attack) return;
        game.step(if (game.tick % 4 == 0) test_util.press(.attack) else .empty);
    }
}

test "reach: his body turns with the pole through every facing each round" {
    var game = ring(1);
    hold(&game, .heavy, combat.charge_full + 4, 1);
    const clockwise = [_]Dir{ .left, .up, .right, .down };
    var turns: usize = 0;
    var last: ?Dir = null;
    while (wield.facing(&game.player)) |_| : (game.step(.empty)) {
        const shown = player_look.shown_dir(&game.player);
        if (last != shown) {
            try t.expectEqual(clockwise[turns % 4], shown);
            turns += 1;
        }
        last = shown;
    }
    try t.expect(turns >= 4 * fight_weapon_reach.rake_rounds);
}

test "reach: each round and the blow whoosh, each round higher" {
    var game = ring(1);
    hold(&game, .heavy, combat.charge_full + 4, 1);
    var whooshes: usize = 0;
    var last_pitch: i8 = std.math.minInt(i8);
    while (game.player.mode == .attack) : (game.step(.empty)) {
        const whoosh = game.sounds.of(.reach_rake) orelse continue;
        try t.expect(whoosh.pitch > last_pitch);
        last_pitch = whoosh.pitch;
        whooshes += 1;
    }
    // the last blow has its own
    try t.expectEqual(fight_weapon_reach.rake_rounds + 1, whooshes);
}

test "reach: the levelled run strides through its six frames, on along the facing unsteered" {
    var game = reach_at(.grazer, 200, 1);
    var keys = test_util.press(.attack);
    hold(&game, .attack, combat.charge_min + 4, 0);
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
    const ran_down = game.player.pos[1] > at[1] + 20 * fixed.one;
    try t.expect(game.player.move == .reach_run and ran_down);
    try t.expectEqual(at[0], game.player.pos[0]);
    try t.expect(strode & ~@as(u8, 1) != 0);
}

test "reach: annoying mobs heaped together go for each other, a lone one for the player" {
    var game = ring(1);
    game.statuses.add(.mob(0), .annoying, 600, 1);
    const feet = fixed.to_float(game.player.feet_middle());
    const feet_at = fixed.from_floats(feet);
    var annoy: Annoy = .{};
    annoy.gather(game.make_scene());
    try t.expectEqual(Annoy.Aim.player, annoy.aim(game.make_scene(), 0, feet_at));
    game.statuses.add(.mob(3), .annoying, 600, 1);
    annoy.gather(game.make_scene());
    const got = annoy.aim(game.make_scene(), 0, feet_at);
    try t.expectEqual(Annoy.Aim{ .mob = 3 }, got);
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
        var game = reach_at(test_util.big, 30, level);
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

        var heavy = reach_at(test_util.big, 30, level);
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
    const levelled = heard(&game, keys, combat.charge_min + 2, .reach_level);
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
    var game = reach_at(test_util.big, 22, 1);
    game.step(test_util.press(.heavy));
    const spec = class.spec(.reach, .heavy);
    const hop_at = spec.windup + spec.active + combat.hop_wait;
    while (game.player.mode_ticks + 1 < hop_at) game.step(.empty);
    try t.expectEqual(@as(u32, 1), heard(&game, .empty, 1, .reach_hop));
    const before_land = combat.back_hop_ticks - 2;
    try t.expectEqual(@as(u32, 0), heard(&game, .empty, before_land, .reach_land));
    const last = game.steps.at;
    try t.expectEqual(@as(u32, 1), heard(&game, .empty, 1, .reach_land));
    try t.expect(game.steps.at != last);
}

test "reach: the heavy stands its ground on a miss and off a light body: no hop" {
    const Case = struct { entity_mob.Kind, i32 };
    const cases = [_]Case{ .{ test_util.big, 200 }, .{ .grazer, 22 } };
    for (cases) |case| {
        var game = reach_at(case[0], case[1], 1);
        const at = game.player.pos;
        game.step(test_util.press(.heavy));
        const spec = class.spec(.reach, .heavy);
        const end = spec.windup + spec.active + combat.hop_wait + combat.back_hop_ticks;
        try t.expectEqual(@as(u32, 0), heard(&game, .empty, end, .reach_hop));
        try t.expect(game.player.pos[0] >= at[0]);
    }
}

test "reach: the run stops short of a heavy body and hops back, unhurt" {
    var game = reach_at(test_util.big, 70, 1);
    const hp = game.vitals.health;
    var hopped = false;
    for (0..120) |_| {
        game.step(test_util.press(.attack));
        try t.expect(!fixed.overlaps(game.player.feet(), game.mobs.body_of(0)));
        if (game.player.move == .run_hop) hopped = true;
        if (hopped) break;
    }
    try t.expect(hopped);
    for (0..40) |_| game.step(.empty);
    try t.expectEqual(hp, game.vitals.health);
    const feet = game.player.feet();
    try t.expect(game.mobs.body_of(0)[0] - (feet[0] + feet[2]) > fight_weapon_reach.bump_px);
}

test "reach: whoever small the rounds drive out stands where the last blow finds it" {
    const kinds = [_]entity_mob.Kind{ .grazer, .skeleton };
    for ([_]Dir{ .right, .left, .down, .up }) |dir| for ([_]u2{ 1, 2, 3 }) |level| {
        for ([_]i32{ 14, 20, 26, 32 }) |away| for (kinds) |kind| {
            errdefer std.debug.print("{t} {d} {d} px {t}\n", .{ dir, level, away, kind });
            var game = reach_at(kind, 26, level);
            game.player.dir = dir;
            const spot = game.player.feet_middle() + fixed.from_px(dir.way()) *
                @as(@Vector(2, i32), @splat(away));
            game.mobs.pos[0] += spot - game.mobs.middle(0);
            hold(&game, .heavy, combat.charge_full + 4, 1);
            while (game.player.move == .charged and game.player.mode == .attack) game.step(.empty);
            try t.expect(annoying(&game, 0) > 0);
        };
    };
}
