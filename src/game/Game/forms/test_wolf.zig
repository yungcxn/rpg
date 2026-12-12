//! tests: the wolf's kit, its time and its howl

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const Mobs = @import("../../entities/Mobs.zig");
const Player = @import("../../Player.zig");
const controls = @import("../../input/controls.zig");
const calls = @import("../../audio/ambience/calls.zig");
const sfx = @import("../../audio/sfx.zig");
const ambience = @import("../../audio/ambience.zig");
const combat = @import("../../fight/combat.zig");
const kit = @import("../../audio/kit.zig");
const Game = @import("../../Game.zig");
const player_sounds = @import("../world/player_sounds.zig");
const hits = @import("../fight/hits.zig");
const test_util = @import("../test_util.zig");
const recipes = @import("recipes");
const Form = @import("../../player/Form.zig");
const mob_types = @import("../../entities/mobs/types.zig");
const player_look = @import("../../player/look.zig");
const engine = @import("engine");

test "wolf time: a change needs a quarter, drains as a wolf, forces the change back" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    _ = g.inventory.add(.moon_ring, 1);
    g.vitals.wolf_time = Game.wolf_min - 1;
    g.step(test_util.press(.morph));
    try t.expect(g.player.mode != .morph and g.sounds.contains(.tired));
    g.vitals.wolf_time = Game.wolf_max;
    g.step(.empty);
    g.step(test_util.press(.morph));
    try t.expect(g.player.mode == .morph and g.sounds.contains(.morph_in));
    for (0..Player.morph_in_ticks) |_| g.step(.empty);
    try t.expect(g.player.form == .wolf);
    const before = g.vitals.wolf_time;
    for (0..60) |_| g.step(.empty);
    try t.expectEqual(before - 60, g.vitals.wolf_time);
    g.vitals.wolf_time = 1;
    g.step(.empty);
    g.step(.empty);
    try t.expect(g.player.mode == .morph and g.player.morph_to == .human);
    for (0..Player.morph_out_ticks + 1) |_| g.step(.empty);
    try t.expect(g.player.form == .human);
    const low = g.vitals.wolf_time;
    g.step(.empty);
    try t.expect(g.vitals.wolf_time > low);
}

fn heard_over(g: *Game, a: controls.Actions, ticks: usize) std.enums.EnumArray(recipes.Id, u32) {
    var n: std.enums.EnumArray(recipes.Id, u32) = .initFill(0);
    for (0..ticks) |_| {
        g.step(a);
        var it = g.sounds.iterator();
        while (it.next()) |e| n.getPtr(e.sound).* += 1;
    }
    return n;
}

test "the wolf's kit: two paws a lope on its contact frames, each over the step pitched down" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.player.form = .wolf;
    var cycles: u32 = 0;
    var steps: u32 = 0;
    for (0..4 * 32) |_| {
        g.step(test_util.press(.right));
        const ground, const foot = for (std.enums.values(kit.Ground)) |ground| {
            const pair = kit.steps.get(ground);
            if (g.sounds.contains(pair[0])) break .{ ground, pair[0] };
            if (g.sounds.contains(pair[1])) break .{ ground, pair[1] };
        } else continue;
        steps += 1;
        const paw = kit.wolf.step.get(ground);
        try t.expect(g.sounds.contains(paw.layer.?));
        try t.expect(@abs(g.sounds.of(foot).?.pitch - paw.pitch) <= player_sounds.step_wander);
        try t.expect(Form.forms.get(.wolf).look.steps[0] == player_look.frame(&g.player) or
            Form.forms.get(.wolf).look.steps[1] == player_look.frame(&g.player));
        if (foot == kit.steps.get(ground)[0]) cycles += 1;
    }
    try t.expect(steps >= 7 and steps <= 8 and cycles >= 3);
    var h = Game.init_plain(&overworld.baked);
    var pitches: std.StaticBitSet(2 * player_sounds.step_wander + 1) = .empty;
    for (0..600) |_| {
        h.step(test_util.press(.right));
        if (h.sounds.contains(.step)) pitches.set(
            @intCast(h.sounds.of(.step).?.pitch + player_sounds.step_wander),
        );
    }
    try t.expect(pitches.count() >= 3);
}

test "the wolf's kit: its own yelp, pant, swipes from alternate paws, the maul's roar" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.player.form = .wolf;
    g.mobs.n = 0;
    g.vitals.health = 4;
    g.hurt(1, .{ 0, 0 });
    try t.expect(g.sounds.contains(.wolf_yelp) and !g.sounds.contains(.hurt));
    try t.expect(!g.sounds.contains(.wolf_whine));
    g.vitals.hurt_cool = 0;
    g.hurt(1, .{ 0, 0 });
    try t.expect(g.sounds.contains(.wolf_whine));
    g.player.knock = .{ 0, 0 };
    g.player.dir = .up;
    for (0..20) |_| g.step(.empty);
    g.step(test_util.press(.attack));
    try t.expect(g.sounds.contains(.claw) and g.sounds.of(.claw).?.pan > 0);
    _ = heard_over(&g, .empty, 9);
    g.step(test_util.press(.attack));
    const heard = g.sounds;
    try t.expect(
        heard.contains(.claw) and heard.of(.claw).?.pan < 0 and heard.of(.claw).?.pitch > 0,
    );
    _ = heard_over(&g, .empty, 9);
    g.step(test_util.press(.attack));
    try t.expect(g.sounds.contains(.wolf_roar) and g.sounds.of(.claw).?.pitch < 0);
    for (0..60) |_| g.step(.empty);
    g.vitals.stamina = 0;
    g.step(test_util.press(.attack));
    try t.expect(g.sounds.contains(.wolf_pant) and !g.sounds.contains(.tired));
    var h = Game.init_plain(&overworld.baked);
    h.hurt(1, .{ 0, 0 });
    try t.expect(h.sounds.contains(.hurt) and !h.sounds.contains(.wolf_yelp));
}

test "the wolf's kit: the pounce growls, rushes and lands; the charge growls rising" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.player.form = .wolf;
    g.mobs.n = 0;
    g.player.mode = .run;
    g.step(test_util.press(.heavy));
    try t.expect(g.sounds.contains(.wolf_growl) and !g.sounds.contains(.claw));
    const pounce = heard_over(&g, .empty, 60);
    try t.expectEqual(@as(u32, 1), pounce.get(.roll));
    try t.expectEqual(@as(u32, 1), pounce.get(.thud));
    var paws: u32 = 0;
    for ([_]recipes.Id{ .wolf_paw_grass, .wolf_paw_path, .wolf_paw_sand, .wolf_paw_wood }) |s|
        paws += pounce.get(s);
    try t.expect(paws >= 1);
    var c = Game.init_plain(&overworld.baked);
    c.player.form = .wolf;
    c.mobs.n = 0;
    var last: i8 = -1;
    var growls: u32 = 0;
    for (0..combat.charge_max - 4) |_| {
        c.step(test_util.press(.attack));
        if (!c.sounds.contains(.wolf_growl)) continue;
        growls += 1;
        try t.expect(c.sounds.of(.wolf_growl).?.pitch >= last);
        last = c.sounds.of(.wolf_growl).?.pitch;
    }
    try t.expect(growls >= 3 and last == player_sounds.growl_top);
}

test "the wolf's weight: the pounce lands with a jolt, the charged one roars" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.player.form = .wolf;
    g.mobs.n = 0;
    g.player.mode = .run;
    g.step(test_util.press(.heavy));
    var jolted = false;
    for (0..60) |_| {
        g.step(.empty);
        if (g.sounds.contains(.thud)) jolted = g.shake >= Game.leap_shake;
    }
    try t.expect(jolted);
    var c = Game.init_plain(&overworld.baked);
    c.player.form = .wolf;
    c.mobs.n = 0;
    var roars: u32 = 0;
    for (0..combat.charge_max + 40) |k| {
        c.step(if (k < combat.charge_max) test_util.press(.attack) else .empty);
        if (c.sounds.contains(.wolf_roar)) roars += 1;
    }
    try t.expectEqual(@as(u32, 1), roars);
}

// FIXME: from here three tests are the player's sounds in any form (turn and stop steps, hit
// pitch wander, breath; the human checked too), not the wolf's: they belong with the tests of
// world/player_sounds.zig; the import block above aliases eleven Game constants one by one
test "a turn on the move plants a foot (the wolf's claws dig in), a stop the trailing one" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.player.form = .wolf;
    g.mobs.n = 0;
    var right: controls.Actions = .empty;
    right.insert(.right);
    var up: controls.Actions = .empty;
    up.insert(.up);
    for (0..40) |_| g.step(right);
    while (g.tick -% g.stepped_at < player_sounds.step_quiet) g.step(right);
    g.step(up);
    try t.expect(g.sounds.contains(.wolf_scrabble));
    try t.expectEqual(g.tick - 1, g.stepped_at);
    for (0..20) |_| g.step(up);
    while (g.tick -% g.stepped_at < player_sounds.step_quiet) g.step(up);
    const before = g.stepped_at;
    for (0..3) |_| g.step(.empty);
    try t.expect(g.stepped_at != before);
}

test "every hit a little off in pitch: within a semitone, many values" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    var seen: std.StaticBitSet(2 * Game.hit_wander + 1) = .empty;
    for (0..200) |k| {
        g.tick = @intCast(k);
        const w = player_sounds.wander(&g, Game.hit_wander);
        try t.expect(w >= -Game.hit_wander and w <= Game.hit_wander);
        seen.set(@intCast(@as(i16, w) + Game.hit_wander));
    }
    try t.expect(seen.count() > Game.hit_wander);
}

test "the wolf breathes at rest, pants after a long run; the human is silent" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.player.form = .wolf;
    g.mobs.n = 0;
    const still = heard_over(&g, .empty, 10 * engine.layout.ticks_per_second);
    const breaths = still.get(.wolf_breath_in) + still.get(.wolf_breath_out);
    try t.expect(breaths >= 7 and still.get(.wolf_breath_out) >= 4);
    var run = controls.Actions.empty;
    run.insert(.right);
    run.insert(.run);
    _ = heard_over(&g, run, player_sounds.winded_after + 10);
    const after = heard_over(&g, .empty, player_sounds.winded_ticks);
    try t.expect(after.get(.wolf_pant) >= 8 and after.get(.wolf_breath_out) == 0);
    var h = Game.init_plain(&overworld.baked);
    const human = heard_over(&h, .empty, 10 * engine.layout.ticks_per_second);
    try t.expect(human.get(.wolf_breath_in) + human.get(.tired) == 0);
}

test "the forced change back is torn, a chosen one is not" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.player.form = .wolf;
    g.vitals.wolf_time = 1;
    g.step(.empty);
    g.step(.empty);
    try t.expect(g.player.mode == .morph and g.sounds.contains(.wolf_torn));
    try t.expect(!g.sounds.contains(.morph_out));
    var c = Game.init_plain(&overworld.baked);
    c.player.form = .wolf;
    c.step(test_util.press(.morph));
    try t.expect(c.player.mode == .morph and c.sounds.contains(.morph_out));
}

test "the howl comes back off the trees; at night a far fox answers one in three" {
    const t = std.testing;
    var answered: u32 = 0;
    var howls: u32 = 0;
    for (0..12) |i| {
        var g = Game.init_plain(&overworld.baked);
        g.set_hour(23);
        g.weather_forced = .{};
        g.player.form = .wolf;
        g.mobs.n = 0;
        g.tick = @intCast(1000 + i * 977);
        g.step(test_util.press(.heavy));
        var echo = false;
        var fox = false;
        for (0..240) |_| {
            g.step(.empty);
            echo = echo or (g.sounds.contains(
                .howl,
            ) and g.sounds.of(.howl).?.gain == Game.echo_gain);
            for (g.calls.slice()) |c| fox = fox or c.call == &calls.fox;
        }
        try t.expect(echo);
        howls += 1;
        answered += @intFromBool(fox);
    }
    try t.expect(answered >= 2 and answered <= 7);
    var d = Game.init_plain(&overworld.baked);
    d.set_hour(12);
    d.weather_forced = .{};
    d.player.form = .wolf;
    d.mobs.n = 0;
    d.step(test_util.press(.parry));
    for (0..240) |_| {
        d.step(.empty);
        for (d.calls.slice()) |c| try t.expect(c.call != &calls.fox);
    }
}

test "the howl breaks a grazer's bar around and costs wolf time; claws rake" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    _ = test_util.mob_target(&g, 30);
    g.mobs.state[0] = .chase;
    g.player.form = .wolf;
    g.player.weapon = .wren;
    g.player.mode = .attack;
    g.player.move = .howl;
    const before = g.vitals.wolf_time;
    hits.cast(&g, .howl);
    try t.expect(g.mobs.open(0));
    try t.expectEqual(@as(u8, test_util.grazer.hp), g.mobs.hp[0]);
    try t.expect(g.vitals.wolf_time < before and g.sounds.contains(.howl) and g.ring.kind == .howl);
    var c = Game.init_plain(&overworld.baked);
    _ = test_util.mob_target(&c, 22);
    c.mobs.hp[0] = 100;
    c.player.form = .wolf;
    c.player.weapon = .wren;
    c.step(test_util.press(.attack));
    try t.expect(c.sounds.contains(.claw));
    var raked = false;
    for (0..30) |_| {
        c.step(.empty);
        raked = raked or c.sounds.contains(.rake);
    }
    try t.expect(raked);
    try t.expectEqual(@as(u8, 100 - combat.spec(.claws, .light1).damage), c.mobs.hp[0]);
}

test "claws that glance off a guard scrape, they do not ring like the sword" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.mobs = .init(g.overworld.mob_homes[0..1], &.{.crab});
    _ = test_util.mob_target(&g, 22);
    g.player.form = .wolf;
    const from = g.player.feet_middle();
    _ = hits.hit_mob(&g, 0, 1, 1, from, .rake);
    _ = hits.hit_mob(&g, 0, 1, 1, from, .rake);
    try t.expectEqual(mob_types.State.guard, g.mobs.state[0]);
    g.sounds = .empty;
    try t.expectEqual(@as(u8, 0), hits.hit_mob(&g, 0, 1, 1, from, .rake));
    try t.expect(g.sounds.contains(.wolf_scrape));
    try t.expect(!g.sounds.contains(.crab_clink) and !g.sounds.contains(.clink));
}
