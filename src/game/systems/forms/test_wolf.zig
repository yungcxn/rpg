//! tests: the wolf's kit, its time and its howl

const std = @import("std");
const player_health = @import("../../player/health.zig");
const overworld = @import("../../world/overworld.zig");
const Player = @import("../../Player.zig");
const calls = @import("../../audio/ambience/calls.zig");
const combat = @import("../../fight/combat.zig");
const kit = @import("../../audio/kit.zig");
const Game = @import("../../Game.zig");
const player_sounds = @import("../audio/player_sounds.zig");
const hits = @import("../fight/hits.zig");
const test_util = @import("../test_util.zig");
const recipes = @import("recipes");
const Form = @import("../../player/Form.zig");
const mob_types = @import("../../entities/mobs/types.zig");
const player_look = @import("../../player/look.zig");
const call_ids = @import("../../audio/ambience/call_ids.zig");

test "wolf time: a change needs a quarter, drains as a wolf, forces the change back" {
    const t = std.testing;
    var g = Game.init_plain();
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

test "the wolf's kit: two paws a lope on its contact frames, each over the step pitched down" {
    const t = std.testing;
    var g = Game.init_plain();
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
    var h = Game.init_plain();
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
    var g = Game.init_plain();
    g.player.form = .wolf;
    g.mobs.n = 0;
    g.vitals.health = 2 * player_health.heart;
    g.hurt(player_health.half_heart, .{ 0, 0 });
    try t.expect(g.sounds.contains(.wolf_yelp) and !g.sounds.contains(.hurt));
    try t.expect(!g.sounds.contains(.wolf_whine));
    g.vitals.hurt_cool = 0;
    g.hurt(player_health.half_heart, .{ 0, 0 });
    try t.expect(g.sounds.contains(.wolf_whine));
    g.player.knock = .{ 0, 0 };
    g.player.dir = .up;
    for (0..20) |_| g.step(.empty);
    g.step(test_util.press(.attack));
    try t.expect(g.sounds.contains(.claw) and g.sounds.of(.claw).?.pan > 0);
    _ = test_util.heard_over(&g, .empty, 9);
    g.step(test_util.press(.attack));
    const heard = g.sounds;
    try t.expect(
        heard.contains(.claw) and heard.of(.claw).?.pan < 0 and heard.of(.claw).?.pitch > 0,
    );
    _ = test_util.heard_over(&g, .empty, 9);
    g.step(test_util.press(.attack));
    try t.expect(g.sounds.contains(.wolf_roar) and g.sounds.of(.claw).?.pitch < 0);
    for (0..60) |_| g.step(.empty);
    g.vitals.stamina = 0;
    g.step(test_util.press(.attack));
    try t.expect(g.sounds.contains(.wolf_pant) and !g.sounds.contains(.tired));
    var h = Game.init_plain();
    h.hurt(player_health.half_heart, .{ 0, 0 });
    try t.expect(h.sounds.contains(.hurt) and !h.sounds.contains(.wolf_yelp));
}

test "the wolf's kit: the pounce growls, rushes and lands; the charge growls rising" {
    const t = std.testing;
    var g = Game.init_plain();
    g.player.form = .wolf;
    g.mobs.n = 0;
    g.player.mode = .run;
    g.step(test_util.press(.heavy));
    try t.expect(g.sounds.contains(.wolf_growl) and !g.sounds.contains(.claw));
    const pounce = test_util.heard_over(&g, .empty, 60);
    try t.expectEqual(@as(u32, 1), pounce.get(.roll));
    try t.expectEqual(@as(u32, 1), pounce.get(.thud));
    var paws: u32 = 0;
    for ([_]recipes.Id{ .wolf_paw_grass, .wolf_paw_path, .wolf_paw_sand, .wolf_paw_wood }) |s|
        paws += pounce.get(s);
    try t.expect(paws >= 1);
    var c = Game.init_plain();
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
    var g = Game.init_plain();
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
    var c = Game.init_plain();
    c.player.form = .wolf;
    c.mobs.n = 0;
    var roars: u32 = 0;
    for (0..combat.charge_max + 40) |k| {
        c.step(if (k < combat.charge_max) test_util.press(.attack) else .empty);
        if (c.sounds.contains(.wolf_roar)) roars += 1;
    }
    try t.expectEqual(@as(u32, 1), roars);
}

test "the forced change back is torn, a chosen one is not" {
    const t = std.testing;
    var g = Game.init_plain();
    g.player.form = .wolf;
    g.vitals.wolf_time = 1;
    g.step(.empty);
    g.step(.empty);
    try t.expect(g.player.mode == .morph and g.sounds.contains(.wolf_torn));
    try t.expect(!g.sounds.contains(.morph_out));
    var c = Game.init_plain();
    c.player.form = .wolf;
    c.step(test_util.press(.morph));
    try t.expect(c.player.mode == .morph and c.sounds.contains(.morph_out));
}

test "the howl comes back off the trees; at night a far fox answers one in three" {
    const t = std.testing;
    var answered: u32 = 0;
    var howls: u32 = 0;
    for (0..12) |i| {
        var g = Game.init_plain();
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
            for (g.calls.slice()) |c| fox = fox or c.call == call_ids.id(&calls.fox);
        }
        try t.expect(echo);
        howls += 1;
        answered += @intFromBool(fox);
    }
    try t.expect(answered >= 2 and answered <= 7);
    var d = Game.init_plain();
    d.set_hour(12);
    d.weather_forced = .{};
    d.player.form = .wolf;
    d.mobs.n = 0;
    d.step(test_util.press(.parry));
    for (0..240) |_| {
        d.step(.empty);
        for (d.calls.slice()) |c| try t.expect(c.call != call_ids.id(&calls.fox));
    }
}

test "the howl breaks a grazer's bar around and costs wolf time; claws rake" {
    const t = std.testing;
    var g = Game.init_plain();
    _ = test_util.mob_target(&g, 30);
    g.mobs.state[0] = .chase;
    g.player.form = .wolf;
    g.player.weapon = .glowy;
    g.player.mode = .attack;
    g.player.move = .howl;
    const before = g.vitals.wolf_time;
    hits.cast(&g, .howl);
    try t.expect(g.mobs.open(0));
    try t.expectEqual(test_util.grazer.hp, g.mobs.hp[0]);
    try t.expect(g.vitals.wolf_time < before and g.sounds.contains(.howl) and g.ring.kind == .howl);
    var c = Game.init_plain();
    _ = test_util.mob_target(&c, 22);
    c.mobs.hp[0] = 1000;
    c.player.form = .wolf;
    c.player.weapon = .glowy;
    c.step(test_util.press(.attack));
    try t.expect(c.sounds.contains(.claw));
    var raked = false;
    for (0..30) |_| {
        c.step(.empty);
        raked = raked or c.sounds.contains(.rake);
    }
    try t.expect(raked);
    try t.expectEqual(@as(u16, 1000 - combat.spec(.claws, .light1).damage), c.mobs.hp[0]);
}

test "claws that glance off a guard scrape, they do not ring like the sword" {
    const t = std.testing;
    var g = Game.init_plain();
    test_util.arena(&g, overworld.baked.mob_homes[0..1], &.{.crab});
    _ = test_util.mob_target(&g, 22);
    g.player.form = .wolf;
    const from = g.player.feet_middle();
    _ = hits.hit_mob(&g, 0, .light, 1, 1, from, .rake);
    _ = hits.hit_mob(&g, 0, .light, 1, 1, from, .rake);
    try t.expectEqual(mob_types.State.guard, g.mobs.state[0]);
    g.sounds = .empty;
    try t.expectEqual(@as(u8, 0), hits.hit_mob(&g, 0, .light, 1, 1, from, .rake));
    try t.expect(g.sounds.contains(.wolf_scrape));
    try t.expect(!g.sounds.contains(.crab_clink) and !g.sounds.contains(.clink));
}
