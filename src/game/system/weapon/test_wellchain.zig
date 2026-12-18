//! tests: Well Chain: the hook, the reel, the leap, the slam

const Game = @import("../../Game.zig");
const Player = @import("../../Player.zig");
const Wellchain = @import("Wellchain.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const entity_mob = @import("../../entity/mob.zig");
const entity_object = @import("../../entity/object.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_class = @import("../../fight/class.zig");
const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const test_util = @import("../test_util.zig");
const overworld = @import("../../overworld.zig");

const t = std.testing;

fn wellchain_game(kind: entity_mob.Kind, dx: f32) Game {
    var game = Game.init_plain();
    game.mobs.kind[0] = kind;
    _ = test_util.mob_target(&game, dx);
    game.player.weapon = .wellchain;
    return game;
}

fn hold_heavy(game: *Game) void {
    game.step(test_util.press(.heavy));
}

fn run(game: *Game, ticks: usize) void {
    for (0..ticks) |_| game.step(.empty);
}

test "wellchain: the cast reels a small mob in to the feet, staggered" {
    var game = wellchain_game(.grazer, 44);
    const before = engine_fixed.float_of(game.mobs.middle(0)[0] - game.player.feet_middle()[0]);
    hold_heavy(&game);
    var reeled = false;
    for (0..60) |_| {
        game.step(.empty);
        if (game.player.move == .reel) reeled = true;
    }
    const after = engine_fixed.float_of(game.mobs.middle(0)[0] - game.player.feet_middle()[0]);
    try t.expect(reeled);
    try t.expect(after < before - 16);
}

test "wellchain: the cast draws the player to a big mob, which stays put" {
    var game = wellchain_game(.banger, 44);
    const home = engine_fixed.to_float(game.mobs.middle(0));
    const from = engine_fixed.to_float(game.player.feet_middle())[0];
    hold_heavy(&game);
    var leapt = false;
    for (0..60) |_| {
        game.step(.empty);
        if (game.player.move == .leap) leapt = true;
    }
    try t.expect(leapt);
    try t.expect(engine_fixed.to_float(game.player.feet_middle())[0] > from + 16);
    try t.expectApproxEqAbs(home[1], engine_fixed.to_float(game.mobs.middle(0))[1], 4);
}

test "wellchain: a cast that meets nothing takes no hold" {
    var game = wellchain_game(.grazer, 200);
    hold_heavy(&game);
    for (0..60) |_| {
        game.step(.empty);
        try t.expect(game.player.move != .reel and game.player.move != .leap);
    }
}

test "wellchain: lights in a row quicken, a pause drops the momentum" {
    var game = wellchain_game(.grazer, 200);
    game.step(test_util.press(.attack));
    try t.expectEqual(@as(u2, 0), game.player.niche.momentum);
    var steps: [3]u2 = undefined;
    for (&steps) |*momentum| {
        const at = game.player.move;
        for (0..60) |k| {
            game.step(if (k % 2 == 0) test_util.press(.attack) else .empty);
            if (game.player.move != at) break;
        }
        momentum.* = game.player.niche.momentum;
    }
    try t.expectEqualSlices(u2, &.{ 1, 2, 3 }, &steps);
    const plain = fight_class.spec(.wellchain, game.player.move);
    try t.expect(game.player.spec().windup < plain.windup);
    run(&game, 90);
    game.step(test_util.press(.attack));
    game.step(.empty);
    try t.expectEqual(@as(u2, 0), game.player.niche.momentum);
}

test "wellchain: the whirl hits all around the feet, behind too" {
    var game = wellchain_game(.grazer, -14);
    game.player.dir = .right;
    game.player.move = .whirl;
    game.player.mode = .attack;
    game.player.mode_ticks = fight_class.spec(.wellchain, .whirl).windup;
    const box = game.player.sword_box().?;
    try t.expect(engine_vecmath.overlaps(box, game.mobs.body_of(0)));
}

test "wellchain: the slam lands far ahead, not at the feet" {
    var game = wellchain_game(.grazer, 14);
    game.player.move = .charged;
    game.player.mode = .attack;
    game.player.mode_ticks = fight_class.spec(.wellchain, .charged).windup;
    const box = game.player.sword_box().?;
    try t.expect(!engine_vecmath.overlaps(box, game.mobs.body_of(0)));
    try t.expect(box[0] > game.player.feet()[0] + 20);
}

test "wellchain: the slam's dust wave rings the claw's bite, not the blow's middle" {
    var game = wellchain_game(.grazer, 60);
    game.parts.n = 0;
    game.player.move = .charged;
    game.player.mode = .attack;
    game.player.mode_ticks = fight_class.spec(.wellchain, .charged).windup;
    const middle = engine_vecmath.middle(game.player.sword_box().?);
    game.runs.wellchain.step(test_util.context(&game), game.player.sword_box());
    var sum = @Vector(2, f32){ 0, 0 };
    var motes: f32 = 0;
    for (0..game.parts.n) |i| if (game.parts.kind[i] == .dust) {
        sum += game.parts.ground(i);
        motes += 1;
    };
    try t.expect(motes >= Wellchain.slam_motes);
    const ahead = game.player.dir.ahead();
    const bite = middle + @Vector(2, f32){
        ahead[0] * Wellchain.slam_bite_ahead,
        ahead[1] * Wellchain.slam_bite_ahead + Wellchain.slam_bite_drop,
    };
    const centre = sum / @as(@Vector(2, f32), @splat(motes));
    try t.expectApproxEqAbs(bite[0], centre[0], 0.5);
    try t.expectApproxEqAbs(bite[1], centre[1], 0.5);
}

fn below(game: *Game, kind: entity_object.Object, tiles: f32) @Vector(2, f32) {
    game.mobs.n = 0;
    game.player.weapon = .wellchain;
    const i = test_util.first_object(kind);
    const spot = overworld.baked.obj_pos[i];
    game.player.place(engine_fixed.from_floats(.{
        spot[0],
        spot[1] + engine_shader_layout.tile_px * (1 + tiles) - Player.box_y,
    }));
    game.player.dir = .up;
    return spot;
}

test "wellchain: a hooked pot flies off its tile and breaks at the feet" {
    var game = Game.init_plain();
    const spot = below(&game, .pot, 2);
    hold_heavy(&game);
    var flew = false;
    var broke = false;
    for (0..60) |_| {
        game.step(.empty);
        if (game.carry.shot != null) flew = true;
        if (game.sounds.contains(.shatter)) broke = true;
    }
    try t.expect(flew);
    try t.expect(broke);
    try t.expect(!game.solid[overworld.tile_index(spot)]);
}

test "wellchain: a hooked rock draws the player to it" {
    var game = Game.init_plain();
    _ = below(&game, .rock, 2);
    const from = engine_fixed.to_float(game.player.feet_middle())[1];
    hold_heavy(&game);
    run(&game, 60);
    try t.expect(engine_fixed.to_float(game.player.feet_middle())[1] < from - 16);
}

test "wellchain: light held after the third whirls on, the stick walks it, stamina ends it" {
    var game = wellchain_game(.grazer, 200);
    var k: usize = 0;
    while (game.player.move != .light2) : (k += 1) {
        game.step(if (k % 2 == 0) test_util.press(.attack) else .empty);
        try t.expect(k < 120);
    }
    while (game.player.mode_ticks <= game.player.spec().windup) game.step(.empty);
    while (game.player.move != .whirl) : (k += 1) {
        game.step(test_util.press(.attack));
        try t.expect(k < 240);
    }
    var walk = test_util.press(.attack);
    walk.insert(.right);
    const from = engine_fixed.to_float(game.player.feet_middle())[0];
    for (0..30) |_| game.step(walk);
    const feet_x = engine_fixed.float_of(game.player.feet_middle()[0]);
    try t.expect(game.player.move == .whirl and feet_x > from + 8);
    for (0..600) |_| game.step(walk);
    try t.expect(game.player.mode != .attack or game.player.move != .whirl);
}

test "wellchain: the hook the game holds flies out along the line, then rides the catch in" {
    var game = wellchain_game(.grazer, 44);
    try t.expectEqual(
        @as(?@Vector(2, f32), null),
        game.runs.wellchain.head(&game.player, &game.mobs, &game.skilltree, &game.carry),
    );
    hold_heavy(&game);
    var last: f32 = engine_fixed.to_float(game.player.feet_middle())[0];
    var flew = false;
    while (game.player.move == .heavy) {
        const chain = &game.runs.wellchain;
        const head = chain.head(&game.player, &game.mobs, &game.skilltree, &game.carry);
        if (head) |tip| {
            try t.expect(tip[0] >= last);
            last = tip[0];
            flew = true;
        }
        game.step(.empty);
    }
    try t.expect(flew and game.player.move == .reel);
    try t.expectApproxEqAbs(
        engine_fixed.to_float(game.mobs.middle(0))[0],
        game.runs.wellchain.head(&game.player, &game.mobs, &game.skilltree, &game.carry).?[0],
        0.01,
    );
}

test "wellchain: its own sounds: the lash and its clank, the hook taking hold, the slam landing" {
    var game = wellchain_game(.grazer, 30);
    game.mobs.hp[0] = 1000;
    game.step(test_util.press(.attack));
    try t.expect(game.sounds.contains(.wellchain_lash));
    var heard = false;
    for (0..40) |_| {
        game.step(.empty);
        heard = heard or game.sounds.contains(.wellchain_hit);
    }
    try t.expect(heard);
    run(&game, 60);
    hold_heavy(&game);
    var hooked = false;
    var reeled = false;
    for (0..40) |_| {
        game.step(.empty);
        hooked = hooked or game.sounds.contains(.wellchain_hook);
        reeled = reeled or game.sounds.contains(.wellchain_reel);
    }
    try t.expect(hooked and reeled);
    game.player.move = .charged;
    game.player.mode = .attack;
    game.player.mode_ticks = fight_class.spec(.wellchain, .charged).windup;
    game.blade_was_out = false;
    game.runs.wellchain.step(test_util.context(&game), game.player.sword_box());
    try t.expect(game.sounds.contains(.wellchain_slam_land));
}

test "wellchain: a catch knocked blind stays blind on the reel, a standing one staggers" {
    var game = wellchain_game(.grazer, 44);
    const feet = engine_fixed.to_float(game.player.feet_middle());
    const to = engine_fixed.from_floats(feet);
    game.mobs.reel(0, to, engine_fixed.sub(2), Wellchain.reeled_stagger, &game.solid);
    try t.expectEqual(entity_mob.State.stagger, game.mobs.state[0]);
    game.mobs.state[0] = .blind;
    game.mobs.reel(0, to, engine_fixed.sub(2), Wellchain.reeled_stagger, &game.solid);
    try t.expectEqual(entity_mob.State.blind, game.mobs.state[0]);
}

// a reeled grazer, then the heavy pressed in the reel: the round
fn reel_then_round(game: *Game) !void {
    hold_heavy(game);
    for (0..60) |_| if (game.player.move != .reel) game.step(.empty);
    try t.expectEqual(fight_combat.Move.reel, game.player.move);
    game.step(test_util.press(.heavy));
    for (0..30) |_| if (game.player.move != .heavy2) game.step(.empty);
    try t.expectEqual(fight_combat.Move.heavy2, game.player.move);
}

fn second_mob_above(game: *Game) void {
    const mobs = &game.mobs;
    mobs.n = 2;
    mobs.kind[1] = .crab;
    mobs.state[1] = .recover;
    mobs.timer[1] = 60_000;
    mobs.hp[1] = 2000;
    const feet = engine_fixed.to_float(game.player.feet_middle());
    const middle = engine_fixed.to_float(mobs.middle(1));
    mobs.pos[1] += engine_fixed.from_floats(.{
        feet[0] - middle[0],
        feet[1] - Wellchain.swing_px - middle[1],
    });
}

test "wrecking ball: the round swings the reeled catch into a mob, then flings it" {
    var game = wellchain_game(.grazer, 44);
    game.mobs.hp[0] = 2000;
    game.skilltree.set_blade_level(.wellchain, 3);
    try reel_then_round(&game);
    second_mob_above(&game);
    var clashed = false;
    var angles: u32 = 0;
    var last = engine_fixed.to_float(game.mobs.middle(0));
    const round = fight_class.spec(.wellchain, .heavy2);
    var released: ?f32 = null;
    for (0..60) |_| {
        if (game.player.move != .heavy2 or game.player.mode != .attack) break;
        if (game.player.mode_ticks == round.windup + round.active) {
            released = engine_fixed.float_of(game.mobs.middle(0)[0] - game.player.feet_middle()[0]);
        }
        game.step(.empty);
        clashed = clashed or game.sounds.contains(.mob_clash);
        const now = engine_fixed.to_float(game.mobs.middle(0));
        if (@abs(now[0] - last[0]) + @abs(now[1] - last[1]) > 4) angles += 1;
        last = now;
    }
    try t.expect(clashed and game.runs.wellchain.struck.isSet(1));
    try t.expect(angles >= 4);
    run(&game, 20);
    const gap = engine_fixed.float_of(game.mobs.middle(0)[0] - game.player.feet_middle()[0]);
    try t.expect(gap > released.? + 8);
}

test "wrecking ball: without the perk the round leaves the catch where the reel put it" {
    var game = wellchain_game(.grazer, 44);
    game.mobs.hp[0] = 2000;
    try reel_then_round(&game);
    const at = engine_fixed.to_float(game.mobs.middle(0));
    run(&game, 20);
    const now = engine_fixed.to_float(game.mobs.middle(0));
    try t.expect(@abs(now[1] - at[1]) < 6);
}

test "wellchain: a heavy pressed as the hook bites swings the round after the reel" {
    var game = wellchain_game(.grazer, 44);
    game.mobs.hp[0] = 2000;
    hold_heavy(&game);
    for (0..60) |_| if (game.player.move != .reel) game.step(.empty);
    game.step(test_util.press(.heavy));
    var rounded = false;
    for (0..40) |_| {
        game.step(.empty);
        rounded = rounded or game.player.move == .heavy2;
    }
    try t.expect(rounded);
}
