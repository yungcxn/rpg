//! tests: the juice of a hit: hit stop, shake, flash, sounds and scrap per weapon

const std = @import("std");
const controls = @import("../../input/controls.zig");
const combat = @import("../../fight/combat.zig");
const Game = @import("../../Game.zig");
const fight_hits = @import("hits.zig");
const mob_turn = @import("mob_turn.zig");
const test_util = @import("../test_util.zig");
const recipes = @import("recipes");

const Felt = struct { stop: u8, shake: u8, flash: bool };

fn felt(g: *Game, weight: combat.Weight, damage: u16, dummy: bool) Felt {
    g.hit_stop = 0;
    g.shake = 0;
    g.impact = 0;
    g.mobs.hp[0] = 1000;
    if (dummy) fight_hits.hit_dummy(g, 1, damage, weight);
    if (!dummy) _ = fight_hits.hit_mob(g, 0, weight, damage, 0, .{ 0, 0 }, .clank);
    return .{ .stop = g.hit_stop, .shake = g.shake, .flash = g.impact > 0 };
}

test "juice: a hit feels its move's weight, never the hp it takes; heavier holds longer" {
    const t = std.testing;
    var g = Game.init_plain();
    _ = test_util.mob_target(&g, 20);
    for ([_]bool{ false, true }) |dummy| {
        var last: ?Felt = null;
        for (std.enums.values(combat.Weight)) |w| {
            const one = felt(&g, w, 10, dummy);
            try t.expectEqual(one, felt(&g, w, 90, dummy));
            try t.expectEqual(w == .heavy or w == .big, one.flash);
            if (last) |l| try t.expect(one.stop > l.stop and one.shake > l.shake);
            last = one;
        }
    }
    const graze = felt(&g, .graze, 30, false);
    try t.expect(graze.stop == 0 and graze.shake == 0 and !graze.flash);
}

test "juice: the moves' weights: lights light, flurry repeats graze, charged and riposte big" {
    const t = std.testing;
    try t.expectEqual(combat.Weight.graze, combat.weight(.flurry));
    for (combat.lights) |m| try t.expectEqual(combat.Weight.light, combat.weight(m));
    for ([_]combat.Move{ .heavy, .heavy2, .late_heavy }) |m| {
        try t.expectEqual(combat.Weight.heavy, combat.weight(m));
    }
    for ([_]combat.Move{ .charged, .riposte, .finisher }) |m| {
        try t.expectEqual(combat.Weight.big, combat.weight(m));
    }
}

test "juice: a felling or breaking blow holds longer, capped; a mob going down bursts into scrap" {
    const t = std.testing;
    var g = Game.init_plain();
    _ = test_util.mob_target(&g, 20);
    const big = felt(&g, .big, 10, false);
    try t.expect(g.sounds.contains(.clank));
    var oil: usize = 0;
    oil += g.parts.count(.oil);
    try t.expect(oil > 0);
    g.mobs.hp[0] = 1;
    g.hit_stop = 0;
    _ = fight_hits.hit_mob(&g, 0, .big, 1, 0, .{ 0, 0 }, .clank);
    try t.expect(!g.mobs.alive(0) and g.hit_stop > big.stop and g.hit_stop <= fight_hits.max_stop);
    try t.expect(g.sounds.contains(.mob_down) and g.sounds.contains(.scrap));
    var scrap: usize = 0;
    scrap += g.parts.count(.scrap);
    try t.expect(scrap >= 6);
}

test "juice: each weapon swings and hits mobs with its own sound" {
    const t = std.testing;
    const want = [_][3]recipes.Id{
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
    };
    for (std.enums.values(combat.Weapon)[0..combat.blades], want) |w, snd| {
        var g = Game.init_plain();
        _ = test_util.mob_target(&g, 22);
        g.mobs.hp[0] = 1000;
        g.player.weapon = w;
        g.step(test_util.press(.attack));
        try t.expect(g.sounds.contains(snd[0]));
        var heard = false;
        for (0..40) |_| {
            g.step(.empty);
            heard = heard or g.sounds.contains(snd[1]);
        }
        try t.expect(heard);
    }
}

test "juice: the old blades' branch moves start with their own swings" {
    const t = std.testing;
    const Case = struct {
        w: combat.Weapon,
        key: controls.Action = .attack,
        stick: ?controls.Action = null,
        late: u16 = 0,
        want: recipes.Id,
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
    for (cases) |c| {
        var g = Game.init_plain();
        g.player.weapon = c.w;
        g.player.dir = .down;
        g.step(test_util.press(.attack));
        while (g.player.mode_ticks < g.player.spec().chain_from + c.late) g.step(.empty);
        var acts = test_util.press(c.key);
        if (c.stick) |s| acts.insert(s);
        g.step(acts);
        try t.expect(g.sounds.contains(c.want));
    }
}

test "juice: a parry clangs and flashes, a fork with nobody ahead crackles into the ground" {
    const t = std.testing;
    var g = Game.init_plain();
    test_util.until_lunge(&g);
    g.step(test_util.press(.parry));
    var flashed = false;
    var clang = false;
    for (0..20) |_| {
        g.step(.empty);
        flashed = flashed or g.impact > 0;
        for (mob_turn.parry_rings) |r| clang = clang or g.sounds.contains(r[0]);
        if (g.mobs.open(0)) break;
    }
    try t.expect(flashed and clang);
    var b = Game.init_plain();
    b.player.weapon = .thunder;
    b.step(test_util.press(.attack));
    var crackled = false;
    for (0..80) |_| {
        b.step(.empty);
        crackled = crackled or b.sounds.contains(.fork_crackle);
    }
    try t.expect(crackled and b.shots.n == 0);
}
