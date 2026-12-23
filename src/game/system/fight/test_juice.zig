//! tests: the juice of a hit: hit stop, shake, flash, sounds and scrap per weapon

const std = @import("std");
const input_control = @import("../../input/control.zig");
const combat = @import("../../fight/combat.zig");
const class = @import("../../fight/class.zig");
const Game = @import("../../Game.zig");
const fight_hit = @import("hit.zig");
const mob_turn = @import("mob_turn.zig");
const test_util = @import("../test_util.zig");
const recipe = @import("recipe");

const Felt = struct { stop: u8, shake: u8, flash: bool };

fn felt(game: *Game, weight: combat.Weight, damage: u16, dummy: bool) Felt {
    game.juice.hit_stop = 0;
    game.juice.shake = 0;
    game.juice.impact = 0;
    game.mobs.hp[0] = 1000;
    if (dummy) fight_hit.hit_dummy(game.make_scene(), 1, damage, weight);
    if (!dummy) _ = fight_hit.hit_mob(game.make_scene(), 0, weight, damage, 0, .{ 0, 0 }, .clank);
    const juice = game.juice;
    return .{ .stop = juice.hit_stop, .shake = juice.shake, .flash = juice.impact > 0 };
}

test "juice: a hit feels its move's weight, never the hp it takes; heavier holds longer" {
    const t = std.testing;
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 20);
    for ([_]bool{ false, true }) |dummy| {
        var last: ?Felt = null;
        for (std.enums.values(combat.Weight)) |weight| {
            const one = felt(&game, weight, 10, dummy);
            try t.expectEqual(one, felt(&game, weight, 90, dummy));
            try t.expectEqual(weight == .heavy or weight == .big, one.flash);
            if (weight == .flown) {
                try t.expect(one.stop == 0 and one.shake > 0);
                continue;
            }
            if (last) |prev| try t.expect(one.stop > prev.stop and one.shake > prev.shake);
            last = one;
        }
    }
    const graze = felt(&game, .graze, 30, false);
    try t.expect(graze.stop == 0);
    try t.expect(graze.shake == 0);
    try t.expect(!graze.flash);
}

test "juice: the moves' weights: lights light, flurry repeats graze, charged and riposte big" {
    const t = std.testing;
    try t.expectEqual(combat.Weight.graze, combat.weight(.flurry));
    for (combat.lights) |move| try t.expectEqual(
        combat.Weight.light,
        combat.weight(move),
    );
    for ([_]combat.Move{ .heavy, .heavy2, .late_heavy }) |move| {
        try t.expectEqual(combat.Weight.heavy, combat.weight(move));
    }
    for ([_]combat.Move{ .charged, .riposte, .finisher }) |move| {
        try t.expectEqual(combat.Weight.big, combat.weight(move));
    }
}

test "juice: a felling or breaking blow holds longer, capped; a mob going down bursts into scrap" {
    const t = std.testing;
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 20);
    const big = felt(&game, .big, 10, false);
    try t.expect(game.sounds.contains(.clank));
    var oil: usize = 0;
    oil += game.parts.count(.oil);
    try t.expect(oil > 0);
    game.mobs.shield[0].heat();
    game.juice.hit_stop = 0;
    _ = fight_hit.hit_mob(game.make_scene(), 0, .big, 1, 0, .{ 0, 0 }, .clank);
    try t.expect(!game.mobs.alive(0));
    try t.expect(game.juice.hit_stop > big.stop);
    try t.expect(game.juice.hit_stop <= combat.max_stop);
    try t.expect(game.sounds.contains(.mob_down) and game.sounds.contains(.scrap));
    var scrap: usize = 0;
    scrap += game.parts.count(.scrap);
    try t.expect(scrap >= 6);
}

test "juice: each weapon swings and hits mobs with its own sound" {
    const t = std.testing;
    const want = [_][3]recipe.Id{
        .{ .swing, .clank, .clank },
        .{ .swing_bridgebreaker, .clank_heavy, .clank_heavy },
        .{ .swing_glowy, .sizzle_hit, .sizzle_hit },
        .{ .moon_swing, .moon_hit, .moon_hit },
        .{ .fallow_reap, .fallow_hit, .fallow_hit },
        .{ .dreck_shiv, .dreck_hit, .dreck_hit },
        .{ .reach_jab, .reach_stab, .reach_stab },
        .{ .shears_snip, .shears_hit, .shears_hit },
        .{ .boulderhead_swing, .boulderhead_hit, .boulderhead_hit },
        .{ .wellchain_lash, .wellchain_hit, .wellchain_hit },
        .{ .kitty_raise, .kitty_round_hit, .kitty_rake },
        .{ .ebur_nock, .ebur_hit, .ebur_hit },
    };
    for (std.enums.values(combat.Weapon)[0..class.blades], want) |w, snd| {
        var game = Game.init_plain();
        _ = test_util.mob_target(&game, 22);
        game.mobs.hp[0] = 1000;
        game.player.weapon = w;
        game.step(test_util.press(.attack));
        try t.expect(game.sounds.contains(snd[0]));
        var heard = false;
        for (0..40) |_| {
            game.step(.empty);
            heard = heard or game.sounds.contains(snd[1]);
        }
        try t.expect(heard);
    }
}

test "juice: each blade level adds its own layers under the swing and the blow, no other" {
    const t = std.testing;
    for (std.enums.values(combat.Weapon)[0..class.blades]) |w| {
        const levels = fight_hit.sounds_of(w).levels;
        for (levels, 1..) |own, level| {
            var game = Game.init_plain();
            _ = test_util.mob_target(&game, 22);
            game.mobs.hp[0] = 1000;
            game.player.weapon = w;
            game.skilltree.set_blade_level(w, @intCast(level));
            var heard: std.EnumSet(recipe.Id) = .empty;
            game.step(test_util.press(.attack));
            for (0..40) |_| {
                for (game.sounds.slice()) |entry| heard.insert(entry.sound);
                game.step(.empty);
            }
            for (levels) |layer| for ([_]?recipe.Id{ layer.swing, layer.hit }) |sound| {
                const id = sound orelse continue;
                const mine = own.swing == id or own.hit == id;
                try t.expectEqual(mine, heard.contains(id));
            };
        }
    }
}

test "juice: the old blades' branch moves start with their own swings" {
    const t = std.testing;
    const Case = struct {
        w: combat.Weapon,
        key: input_control.Action = .attack,
        stick: ?input_control.Action = null,
        late: u16 = 0,
        want: recipe.Id,
    };
    const cases = [_]Case{
        .{ .w = .hedgecutter, .stick = .up, .want = .swing_flick },
        .{ .w = .hedgecutter, .stick = .right, .want = .swing_whirl },
        .{ .w = .hedgecutter, .late = 4, .want = .swing_late },
        .{ .w = .glowy, .stick = .up, .want = .glowy_flick },
        .{ .w = .glowy, .stick = .left, .want = .glowy_whirl },
        .{ .w = .glowy, .late = 4, .want = .glowy_late },
        .{ .w = .bridgebreaker, .key = .heavy, .stick = .down, .want = .lunge_bridgebreaker },
        .{ .w = .moon, .key = .heavy, .stick = .down, .want = .moon_lunge },
    };
    for (cases) |case| {
        var game = Game.init_plain();
        game.player.weapon = case.w;
        game.player.dir = .down;
        game.step(test_util.press(.attack));
        const press_at = game.player.spec().chain_from + case.late;
        while (game.player.mode_ticks < press_at) game.step(.empty);
        var acts = test_util.press(case.key);
        if (case.stick) |stick| acts.insert(stick);
        game.step(acts);
        try t.expect(game.sounds.contains(case.want));
    }
}

test "juice: a parry clangs and flashes, a fork with nobody ahead crackles into the ground" {
    const t = std.testing;
    var game = Game.init_plain();
    test_util.until_lunge(&game);
    game.step(test_util.press(.parry));
    var flashed = false;
    var clang = false;
    for (0..20) |_| {
        game.step(.empty);
        flashed = flashed or game.juice.impact > 0;
        for (mob_turn.parry_rings) |ring| clang = clang or game.sounds.contains(ring[0]);
        if (game.mobs.open(0)) break;
    }
    try t.expect(flashed and clang);
    var thunder_game = Game.init_plain();
    thunder_game.player.weapon = .thunder;
    thunder_game.step(test_util.press(.attack));
    var crackled = false;
    for (0..80) |_| {
        thunder_game.step(.empty);
        crackled = crackled or thunder_game.sounds.contains(.fork_crackle);
    }
    try t.expect(crackled and thunder_game.shots.n == 0);
}
