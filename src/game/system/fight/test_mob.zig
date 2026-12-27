//! tests: the mobs' lunges, parries, crabs, bangers and tripods

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const world_grid = @import("../../world/grid.zig");
const layout = @import("engine:shader/layout.zig");
const Status = @import("../../entity/Status.zig");
const game_overworld = @import("../../overworld.zig");
const Player = @import("../../Player.zig");
const lighting = @import("../../world/lighting.zig");
const Mobs = @import("../../entity/Mobs.zig");
const combat = @import("../../fight/combat.zig");
const class = @import("../../fight/class.zig");
const entity_mob_tripod = @import("../../entity/mob/tripod.zig");
const Game = @import("../../Game.zig");
const listener = @import("../world/listener.zig");
const fight_hit = @import("hit.zig");
const start_parts = health.in_parts(Skilltree.start_vessel);
const test_util = @import("../test_util.zig");
const entity_mob = @import("../../entity/mob.zig");
const mob_turn = @import("mob_turn.zig");
const mob_kind = @import("../../entity/mob/kind.zig");
const Skilltree = @import("../../Skilltree.zig");
const health = @import("../../player/health.zig");

// ticks a parried mob takes to stand open, with room to spare
const parry_wait = 60;

test "a mob's lunge costs a full heart; a roll through it costs nothing" {
    const t = std.testing;
    var game = Game.init_plain();
    const home = game_overworld.built.mob_homes[0];
    game.player.place(fixed.from_floats(.{ home[0] + 24, home[1] - 14 }));
    var hurt_at: ?usize = null;
    for (0..200) |k| {
        game.step(.empty);
        if (game.vitals.health < Skilltree.start_health) {
            hurt_at = k;
            break;
        }
    }
    try t.expect(hurt_at != null);
    try t.expectEqual(
        @as(u16, Skilltree.start_health - test_util.grazer.attacks[0].harm),
        game.vitals.health,
    );
    try t.expectEqual(entity_mob.State.recover, game.mobs.state[0]);
    try t.expect(game.player.flinching());
    var roll_game = Game.init_plain();
    roll_game.player.place(fixed.from_floats(.{ home[0] + 24, home[1] - 14 }));
    var rolled = false;
    for (0..200) |_| {
        if (!rolled and roll_game.mobs.state[0] == .lunge) {
            roll_game.step(test_util.press(.roll));
            rolled = true;
        } else roll_game.step(.empty);
        if (rolled and roll_game.player.mode != .roll) break;
    }
    try t.expect(rolled);
    try t.expectEqual(@as(u16, Skilltree.start_health), roll_game.vitals.health);
}

test "a dull edge jams at each hit, the one on a hot shield puts the mob down with a power down" {
    const t = std.testing;
    var game = Game.init_plain();
    game.mobs.n = 1;
    test_util.still(&game, 0);
    const middle = fixed.to_float(game.mobs.middle(0));
    var jams: u32 = 0;
    var downs: u32 = 0;
    const blows = test_util.grazer.hp / test_util.light1.damage;
    for (0..blows) |k| {
        if (k + 1 == blows) game.mobs.shield[0].heat();
        game.mobs.pos[0] = game.mobs.home[0];
        if (game.mobs.alive(0)) {
            test_util.still(&game, 0);
        }
        game.player.place(fixed.from_floats(.{ middle[0] - 26, middle[1] - 26 }));
        game.player.dir = .right;
        game.vitals.stamina = start_parts;
        game.step(.empty);
        game.step(test_util.press(.attack));
        for (0..test_util.light1.total() + fight_hit.hit_stop_ticks) |_| {
            game.step(.empty);
            const jams_now = game.sounds.contains(.hedge_jams_1) or
                game.sounds.contains(.hedge_jams_1_b);
            jams += @intFromBool(jams_now);
            downs += @intFromBool(game.sounds.contains(.mob_down));
        }
    }
    try t.expectEqual(@as(u32, blows - 1), jams);
    try t.expectEqual(@as(u32, 1), downs);
    try t.expect(!game.mobs.alive(0));
}

test "two light hits break a grazer's bar: a longer hold, no flash, the riposte puts it down" {
    const t = std.testing;
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 26);
    game.step(test_util.press(.attack));
    for (0..test_util.light1.chain_from) |_| game.step(.empty);
    try t.expect(game.mobs.state[0] == .recover and game.mobs.poise_rest[0] > 0);
    try t.expectEqual(test_util.grazer.poise - 1, game.mobs.poise[0]);
    game.step(test_util.press(.attack));
    var held: u8 = 0;
    var flashed = false;
    for (0..30) |_| {
        game.step(.empty);
        held = @max(held, game.juice.hit_stop);
        flashed = flashed or game.juice.impact > 0;
    }
    try t.expect(held > fight_hit.hit_stop_ticks);
    try t.expect(!flashed);
    try t.expect(game.mobs.open(0));
    try t.expectEqual(test_util.grazer.hp - 2 * test_util.light1.damage, game.mobs.hp[0]);
    game.mobs.shield[0].heat();
    game.step(test_util.press(.attack));
    try t.expectEqual(combat.Move.riposte, game.player.move);
    var downs: u32 = 0;
    for (0..class.spec(.hedgecutter, .riposte).total() + 10) |_| {
        game.step(.empty);
        downs += @intFromBool(game.sounds.contains(.mob_down));
    }
    try t.expect(downs == 1 and !game.mobs.alive(0));
}

test "a mob the riposte leaves alive stays staggered past the riposte's end, Kittygun's blast too" {
    const t = std.testing;
    for ([_]combat.Weapon{ .hedgecutter, .kittygun }) |weapon| {
        var game = Game.init_plain();
        game.player.weapon = weapon;
        test_util.until_lunge(&game);
        game.mobs.hp[0] = 600;
        game.step(test_util.press(.parry));
        for (0..parry_wait) |_| {
            if (game.mobs.open(0)) break;
            game.step(.empty);
        }
        try t.expect(game.mobs.open(0));
        for (0..fight_hit.hit_stop_ticks + 3) |_| game.step(.empty);
        game.step(test_util.press(.attack));
        try t.expectEqual(combat.Move.riposte, game.player.move);
        while (game.player.mode == .attack) {
            game.step(.empty);
            try t.expect(game.mobs.state[0] != .windup and game.mobs.state[0] != .lunge);
        }
        try t.expect(game.mobs.alive(0) and game.mobs.hp[0] < 600);
        for (0..combat.riposte_lead - 1) |_| game.step(.empty);
        try t.expectEqual(entity_mob.State.stagger, game.mobs.state[0]);
        game.step(.empty);
        try t.expect(game.mobs.state[0] != .stagger);
    }
}

test "a parried lunge costs nothing and leaves the mob open; hot, the riposte ends it" {
    const t = std.testing;
    var game = Game.init_plain();
    test_util.until_lunge(&game);
    game.step(test_util.press(.parry));
    for (0..20) |_| {
        if (game.mobs.open(0)) break;
        game.step(.empty);
    }
    try t.expect(game.mobs.open(0));
    try t.expectEqual(@as(u16, Skilltree.start_health), game.vitals.health);
    try t.expect(game.player.mode != .attack);
    for (0..fight_hit.hit_stop_ticks + 3) |_| game.step(.empty);
    const before = game.vitals.stamina;
    game.mobs.shield[0].heat();
    game.step(test_util.press(.attack));
    try t.expectEqual(combat.Move.riposte, game.player.move);
    var downs: u32 = 0;
    for (0..class.spec(.hedgecutter, .riposte).total() + 10) |_| {
        game.step(.empty);
        downs += @intFromBool(game.sounds.contains(.mob_down));
    }
    try t.expectEqual(@as(u32, 1), downs);
    try t.expect(!game.mobs.alive(0));
    try t.expectEqual(before, game.vitals.stamina);
}

test "a parry too early is no parry: the lunge lands in its recovery" {
    var game = Game.init_plain();
    const home = game_overworld.built.mob_homes[0];
    game.player.place(fixed.from_floats(.{ home[0] + 24, home[1] - 14 }));
    for (0..200) |_| {
        if (game.mobs.state[0] == .windup) break;
        game.step(.empty);
    }
    game.step(test_util.press(.parry));
    for (0..120) |_| {
        if (game.vitals.health < Skilltree.start_health) break;
        game.step(.empty);
    }
    try std.testing.expectEqual(
        @as(u16, Skilltree.start_health - test_util.grazer.attacks[0].harm),
        game.vitals.health,
    );
    try std.testing.expect(!game.mobs.open(0));
}

const crab = mob_kind.table.get(.crab);

fn lone_crab(game: *Game) void {
    test_util.arena(game, game_overworld.built.mob_homes[0..1], &.{.crab});
    const middle = fixed.to_float(game.mobs.middle(0));
    game.player.place(fixed.from_floats(.{ middle[0] + 4, middle[1] - 26 }));
    game.player.dir = .left;
}

test "a crab's first snap parried costs nothing, opens it and the second never comes" {
    const t = std.testing;
    var game = Game.init_plain();
    lone_crab(&game);
    for (0..200) |_| {
        if (game.mobs.state[0] == .windup and game.mobs.timer[0] <= 3) break;
        game.step(.empty);
    }
    try t.expectEqual(@as(u8, 0), game.mobs.pick[0]);
    game.step(test_util.press(.parry));
    for (0..10) |_| {
        if (game.mobs.open(0)) break;
        game.step(.empty);
    }
    try t.expect(game.mobs.state[0] == .open and game.vitals.health == Skilltree.start_health);
    for (0..Mobs.open_ticks) |_| {
        try t.expect(game.mobs.state[0] != .again);
        game.step(.empty);
    }
}

test "the clamp's gap outlasts a roll's untouchable ticks; unparried, a snap hurts" {
    const t = std.testing;
    var player = Player.init(fixed.from_px(game_overworld.built.spawn));
    player.update(.{ .press = .roll }, &game_overworld.grids.solid);
    var safe: u32 = 0;
    for (0..Player.roll_ticks) |_| {
        safe += @intFromBool(player.invulnerable());
        player.update(.{}, &game_overworld.grids.solid);
    }
    try t.expect(safe > 0 and safe < crab.attacks[0].gap);
    var game = Game.init_plain();
    lone_crab(&game);
    for (0..200) |_| {
        if (game.vitals.health < Skilltree.start_health) break;
        game.step(.empty);
    }
    const pinched = Skilltree.start_health - crab.attacks[0].harm;
    try t.expectEqual(@as(u16, pinched), game.vitals.health);
    try t.expectEqual(entity_mob.State.gap, game.mobs.state[0]);
}

test "a crab's chain: the second hit tucks it, a light clinks off its shell, its hubcap rings" {
    const t = std.testing;
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.crab});
    _ = test_util.mob_target(&game, 22);
    const from = game.player.feet_middle();
    try t.expect(fight_hit.hit_mob(game.make_scene(), 0, .light, 10, 1, from, .clank));
    try t.expect(fight_hit.hit_mob(game.make_scene(), 0, .light, 10, 1, from, .clank));
    try t.expectEqual(entity_mob.State.guard, game.mobs.state[0]);
    game.sounds = .empty;
    try t.expect(!fight_hit.hit_mob(game.make_scene(), 0, .light, 10, 1, from, .clank));
    try t.expect(game.sounds.contains(.crab_clink) and !game.sounds.contains(.clank));
    try t.expectEqual(crab.hp - 20, game.mobs.hp[0]);
    game.mobs.shield[0].heat();
    try t.expect(fight_hit.hit_mob(game.make_scene(), 0, .light, 1, 9, from, .clank));
    try t.expect(game.sounds.contains(.mob_down) and game.sounds.contains(.crab_ring));
    try t.expect(!game.sounds.contains(.scrap));
}

const banger_harm = mob_kind.table.get(.banger).blast.?.harm;

fn lone_banger(game: *Game, offset: @Vector(2, i32)) void {
    test_util.arena(game, game_overworld.built.mob_homes[0..1], &.{.banger});
    test_util.feet_at(game, game.mobs.middle(0) + fixed.from_px(offset));
    game.mobs.state[0] = .brace;
    game.mobs.timer[0] = 1;
}

fn bang(game: *Game, roll: bool) void {
    for (0..200) |_| {
        if (game.mobs.state[0] == .vent) return;
        const now = roll and game.mobs.state[0] == .hiss and game.mobs.timer[0] == 4;
        game.step(if (now) test_util.press(.roll) else .empty);
    }
}

test "a banger's bang hurts the player in its cone once; beside it or rolling, nothing" {
    const t = std.testing;
    var game = Game.init_plain();
    lone_banger(&game, .{ 0, 40 });
    bang(&game, false);
    try t.expectEqual(@as(u16, Skilltree.start_health - banger_harm), game.vitals.health);
    try t.expect(game.hush.age < 10);
    var side = Game.init_plain();
    lone_banger(&side, .{ 40, 0 });
    bang(&side, false);
    try t.expectEqual(@as(u16, Skilltree.start_health), side.vitals.health);
    var rolled = Game.init_plain();
    lone_banger(&rolled, .{ 0, 40 });
    bang(&rolled, true);
    try t.expectEqual(@as(u16, Skilltree.start_health), rolled.vitals.health);
}

test "a guard meets a standing bang as one blow, and takes no harm of its later ticks" {
    const t = std.testing;
    var game = Game.init_plain();
    lone_banger(&game, .{ 0, 40 });
    const guard = &game.player.arms.guard;
    var met: usize = 0;
    for (0..200) |_| {
        if (game.mobs.state[0] == .vent) break;
        // an arm's step sets it each tick, before the mobs; here only the first tick of the bang
        guard.answer = if (met == 0) .catches else .open;
        const scene = game.make_scene();
        mob_turn.step(scene, &.{}, &.{}, &.{}, &.{}, &.{});
        if (guard.taken()) |blow| {
            try t.expectEqual(banger_harm, blow.harm);
            met += 1;
        }
    }
    try t.expectEqual(@as(usize, 1), met);
    try t.expectEqual(@as(u16, Skilltree.start_health), game.vitals.health);
}

test "a bang breaks the bar of a mob in its cone and hurts it; the birds keep quiet" {
    const t = std.testing;
    var game = Game.init_plain();
    lone_banger(&game, .{ 60, 0 });
    const home = game_overworld.built.mob_homes[0];
    test_util.arena(&game, &.{ home, .{ home[0], home[1] + 40 } }, &.{ .banger, .grazer });
    game.mobs.state[0] = .brace;
    game.mobs.timer[0] = 1;
    test_util.still(&game, 1);
    const hp = game.mobs.hp[1];
    try t.expect(!listener.scared(&game.hush, game.player.feet_middle()));
    bang(&game, false);
    try t.expect(game.mobs.open(1) and game.mobs.hp[1] == hp - banger_harm);
    try t.expect(listener.scared(&game.hush, game.player.feet_middle()));
    game.hush.age = mob_kind.table.get(.banger).blast.?.hush_ticks;
    try t.expect(!listener.scared(&game.hush, game.player.feet_middle()));
}

test "at night a banger holds its fire" {
    const t = std.testing;
    var game = Game.init_plain();
    game.counters.day_tick = 23 * lighting.ticks_per_hour;
    lone_banger(&game, .{ 0, 40 });
    for (0..400) |_| game.step(.empty);
    try t.expect(game.mobs.state[0] == .brace and game.vitals.health == Skilltree.start_health);
}

fn lone_tripod(game: *Game, offset: @Vector(2, i32)) void {
    const k = std.mem.indexOfScalar(entity_mob.Kind, game_overworld.built.mob_kinds, .tripod).?;
    test_util.arena(game, game_overworld.built.mob_homes[k .. k + 1], &.{.tripod});
    test_util.feet_at(game, game.mobs.feet(0) + fixed.from_px(offset));
    game.mobs.state[0] = .count;
    game.mobs.tripods.at(0).count = entity_mob_tripod.beam.count - 1;
    game.mobs.tripods.at(0).beam = game.player.feet_middle();
}

// the gunk shortcut (dreck-knife, 2026-12-08): only a lunge and a bang spent it
test "a gunked tripod's beam misfires: no beam, it stalls and takes a share, a stack spent" {
    const t = std.testing;
    var game = Game.init_plain();
    lone_tripod(&game, .{ -96, 0 });
    const carrier = Status.Carrier.mob(0);
    game.statuses.add(carrier, .gunk, 1, 3);
    const hp = game.mobs.hp[0];
    game.step(.empty);
    try t.expectEqual(.recover, game.mobs.state[0]);
    try t.expect(game.sounds.contains(.gunk_misfire) and !game.sounds.contains(.tripod_crack));
    try t.expectEqual(0, game.statuses.stacks(carrier, .gunk));
    try t.expectEqual(Skilltree.start_health, game.vitals.health);
    try t.expect(game.mobs.hp[0] < hp);
}

test "a tripod's beam ends at the shovel's hill, whoever stands behind it" {
    const t = std.testing;
    var game = Game.init_plain();
    lone_tripod(&game, .{ -96, 0 });
    const at = game.mobs.feet(0) + fixed.from_px(.{ -48, 0 });
    game.shots.mound = .{ .at = at, .wide = 16, .deep = 10 };
    for (0..entity_mob_tripod.beam.active) |_| game.step(.empty);
    try t.expect(game.sounds.contains(.tripod_crack) or game.mobs.tripods.at(0).spent);
    try t.expectEqual(Skilltree.start_health, game.vitals.health);
}

test "a tripod's burst hurts the player on its line once; a mob on the line takes it" {
    const t = std.testing;
    var game = Game.init_plain();
    lone_tripod(&game, .{ -96, 0 });
    game.step(.empty);
    try t.expect(game.mobs.state[0] == .burst and game.sounds.contains(.tripod_crack));
    try t.expectEqual(
        @as(u16, Skilltree.start_health - entity_mob_tripod.beam.harm),
        game.vitals.health,
    );
    for (0..entity_mob_tripod.beam.active) |_| game.step(.empty);
    try t.expectEqual(
        @as(u16, Skilltree.start_health - entity_mob_tripod.beam.harm),
        game.vitals.health,
    );
    var pair = Game.init_plain();
    lone_tripod(&pair, .{ -96, 0 });
    const feet = fixed.px(pair.mobs.feet(0));
    const home = fixed.px(pair.mobs.home[0]);
    test_util.arena(&pair, &.{ home, feet }, &.{ .tripod, .grazer });
    const left_of_feet = fixed.from_px(feet) - fixed.from_px(.{ 48, 0 });
    pair.mobs.pos[1] += left_of_feet - pair.mobs.middle(1);
    pair.mobs.state[0] = .count;
    pair.mobs.tripods.at(0).count = entity_mob_tripod.beam.count - 1;
    pair.mobs.tripods.at(0).beam = pair.player.feet_middle();
    const hp = pair.mobs.hp[1];
    pair.step(.empty);
    try t.expect(pair.mobs.hp[1] < hp and pair.vitals.health == Skilltree.start_health);
}

test "hit sparks land on the tripod's own ground, not eleven px above it" {
    const t = std.testing;
    var game = Game.init_plain();
    lone_tripod(&game, .{ 0, 0 });
    game.mobs.hp[0] = 1000;
    const base = fixed.box_to_float(game.mobs.base_of(0));
    _ = fight_hit.hit_mob(game.make_scene(), 0, .light, 1, 0, game.player.feet_middle(), .clank);
    var seen = false;
    for (0..game.parts.n) |i| {
        if (game.parts.kind[i] != .glint) continue;
        seen = true;
        try t.expect(@abs(game.parts.ground(i)[1] - (base[1] + base[3])) <= 3);
    }
    try t.expect(seen);
}

test "every kite the overworld places reaches its gust flight and its wire sweep hurts" {
    const t = std.testing;
    var placed: usize = 0;
    for (game_overworld.built.mob_kinds, 0..) |kind, i| {
        if (kind != .kite) continue;
        placed += 1;
        var game = Game.init_plain();
        const middle = fixed.to_float(game.mobs.middle(i));
        game.player.place(fixed.from_floats(.{ middle[0] + 20, middle[1] - 26 }));
        var swept = false;
        for (0..400) |_| {
            game.step(.empty);
            swept = swept or game.mobs.state[i] == .lunge;
            if (game.vitals.health < Skilltree.start_health) break;
        }
        try t.expect(swept);
        try t.expect(game.vitals.health < Skilltree.start_health);
    }
    try t.expect(placed >= 1);
}

test "poison in the game: a hot mob moved poisoned falls at 0, mob_down heard" {
    const t = std.testing;
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 60);
    for (0..3) |_| game.statuses.add(Status.Carrier.mob(0), .poison, 60_000, 3);
    game.mobs.shield[0].heat();
    var fell = false;
    while (game.mobs.alive(0)) {
        game.mobs.pos[0][0] += fixed.sub(2);
        game.step(.empty);
        fell = game.sounds.contains(.mob_down);
    }
    try t.expect(fell and game.mobs.state[0] == .down);
}

test "poison: a mob left behind rests at home fresh, its stacks gone, the trip not drained" {
    const t = std.testing;
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 60);
    const carrier = Status.Carrier.mob(0);
    for (0..3) |_| game.statuses.add(carrier, .poison, 60_000, 3);
    game.step(.empty);
    game.mobs.pos[0][0] += fixed.sub(120);
    const far = layout.tile_px * @as(f32, @floatFromInt(world_grid.w - 8));
    game.player.place(fixed.from_floats(.{ far, far / 2 }));
    game.step(.empty);
    try t.expect(game.mobs.alive(0));
    try t.expectEqual(game.mobs.row(0).hp, game.mobs.hp[0]);
    try t.expectEqual(0, game.statuses.stacks(carrier, .poison));
}
