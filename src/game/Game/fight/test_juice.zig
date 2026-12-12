//! tests: the juice of a hit: hit stop, shake, flash, sounds and scrap per weapon

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const controls = @import("../../input/controls.zig");
const combat = @import("../../fight/combat.zig");
const Game = @import("../../Game.zig");
const fight_hits = @import("hits.zig");
const test_util = @import("../test_util.zig");
const recipes = @import("recipes");

test "a level's damage is taken, not felt: a light stays a light in stop, shake and flash" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    _ = test_util.mob_target(&g, 20);
    g.mobs.hp[0] = 100;
    _ = fight_hits.hit_mob(&g, 0, 1, 0, .{ 0, 0 }, .clank);
    const light = .{ g.hit_stop, g.shake };
    g.hit_stop = 0;
    g.shake = 0;
    const taken = fight_hits.hit_mob_plain(&g, 0, .push, 3, 2, 0, .{ 0, 0 }, .clank);
    try t.expectEqual(@as(u8, 3), taken);
    try t.expectEqual(light, .{ g.hit_stop, g.shake });
    try t.expectEqual(@as(u8, 0), g.impact);
    fight_hits.hit_dummy(&g, 1, 3, 2);
    try t.expectEqual(light, .{ g.hit_stop, g.shake });
    try t.expectEqual(@as(u8, 0), g.impact);
}

test "juice: harder hits hold longer and flash; a mob going down bursts into scrap" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    _ = test_util.mob_target(&g, 20);
    g.mobs.hp[0] = 100;
    _ = fight_hits.hit_mob(&g, 0, 1, 0, .{ 0, 0 }, .clank);
    const light_stop = g.hit_stop;
    try t.expect(g.impact == 0 and g.sounds.contains(.clank));
    _ = fight_hits.hit_mob(&g, 0, 3, 0, .{ 0, 0 }, .clank_heavy);
    try t.expect(g.hit_stop > light_stop and g.impact == fight_hits.impact_ticks);
    try t.expect(g.sounds.contains(.clank_heavy));
    var oil: usize = 0;
    oil += g.parts.count(.oil);
    try t.expect(oil > 0);
    g.mobs.hp[0] = 1;
    g.impact = 0;
    _ = fight_hits.hit_mob(&g, 0, 1, 0, .{ 0, 0 }, .clank);
    try t.expect(!g.mobs.alive(0) and g.impact == fight_hits.impact_ticks);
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
        .{ .swing_wren, .sizzle_hit, .sizzle_hit },
        .{ .moon_swing, .moon_hit, .moon_hit },
        .{ .fallow_reap, .fallow_hit, .fallow_hit },
        .{ .dreck_shiv, .dreck_hit, .dreck_hit },
    };
    for (std.enums.values(combat.Weapon)[0..combat.blades], want) |w, snd| {
        var g = Game.init_plain(&overworld.baked);
        _ = test_util.mob_target(&g, 22);
        g.mobs.hp[0] = 100;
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
        .{ .w = .wren, .stick = .up, .want = .wren_flick },
        .{ .w = .wren, .stick = .left, .want = .wren_whirl },
        .{ .w = .wren, .late = 4, .want = .wren_late },
        .{ .w = .bridgebreaker, .key = .heavy, .stick = .down, .want = .lunge_bridgebreaker },
        .{ .w = .moon, .key = .heavy, .stick = .down, .want = .moon_lunge },
    };
    for (cases) |c| {
        var g = Game.init_plain(&overworld.baked);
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
    var g = Game.init_plain(&overworld.baked);
    test_util.until_lunge(&g);
    g.step(test_util.press(.parry));
    var flashed = false;
    var clang = false;
    for (0..20) |_| {
        g.step(.empty);
        flashed = flashed or g.impact > 0;
        clang = clang or g.sounds.contains(.parry);
        if (g.mobs.open(0)) break;
    }
    try t.expect(flashed and clang);
    var b = Game.init_plain(&overworld.baked);
    b.player.weapon = .thunder;
    b.step(test_util.press(.attack));
    var crackled = false;
    for (0..80) |_| {
        b.step(.empty);
        crackled = crackled or b.sounds.contains(.fork_crackle);
    }
    try t.expect(crackled and b.shots.n == 0);
}
