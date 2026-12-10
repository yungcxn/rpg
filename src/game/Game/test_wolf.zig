//! tests: the wolf's kit, its time and its howl

const std = @import("std");
const art = @import("../art/art.zig");
const world_mod = @import("../land/world.zig");
const robots_mod = @import("../machines/robots.zig");
const Player = @import("../player/Player.zig");
const input = @import("../player/input.zig");
const lighting = @import("../land/lighting.zig");
const dialogue = @import("../ui/dialogue.zig");
const voice = @import("../audio/voice.zig");
const items = @import("../player/items.zig");
const sfx = @import("../audio/sfx.zig");
const ambience = @import("../audio/ambience.zig");
const combat = @import("../fight/combat.zig");
const particles = @import("../land/particles.zig");
const tripod = @import("../machines/tripod.zig");
const kit_mod = @import("../audio/kit.zig");
const Game = @import("../Game.zig");
const Tree = @import("../player/tree.zig");
const Steps = @import("Steps.zig");
const Hits = @import("Hits.zig");
const wolf_max = Game.wolf_max;
const winded_ticks = Game.winded_ticks;
const step_wander = Game.step_wander;
const winded_after = Game.winded_after;
const leap_shake = Game.leap_shake;
const growl_top = @import("Steps.zig").growl_top;
const echo_gain = Game.echo_gain;
const wolf_min = Game.wolf_min;
const ticks_per_second = Game.ticks_per_second;
const step_quiet = Game.step_quiet;
const hit_wander = Game.hit_wander;
const util = @import("test_util.zig");
const light1 = util.light1;
const press = util.press;
const robot_target = util.robot_target;
const grazer = util.grazer;

test "wolf time: a change needs a quarter, drains as a wolf, forces the change back" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    _ = g.inventory.add(.moon_ring, 1);
    g.wolf_time = wolf_min - 1;
    g.step(press(.morph));
    try t.expect(g.player.mode != .morph and g.sounds.contains(.tired));
    g.wolf_time = wolf_max;
    g.step(.empty);
    g.step(press(.morph));
    try t.expect(g.player.mode == .morph and g.sounds.contains(.morph_in));
    for (0..Player.morph_in_ticks) |_| g.step(.empty);
    try t.expect(g.player.form == .wolf);
    const before = g.wolf_time;
    for (0..60) |_| g.step(.empty);
    try t.expectEqual(before - 60, g.wolf_time);
    g.wolf_time = 1;
    g.step(.empty);
    g.step(.empty);
    try t.expect(g.player.mode == .morph and g.player.morph_to == .human);
    for (0..Player.morph_out_ticks + 1) |_| g.step(.empty);
    try t.expect(g.player.form == .human);
    const low = g.wolf_time;
    g.step(.empty);
    try t.expect(g.wolf_time > low);
}

fn heard_over(g: *Game, a: input.Actions, ticks: usize) std.enums.EnumArray(sfx.Sfx, u32) {
    var n: std.enums.EnumArray(sfx.Sfx, u32) = .initFill(0);
    for (0..ticks) |_| {
        g.step(a);
        var it = g.sounds.iterator();
        while (it.next()) |s| n.getPtr(s).* += 1;
    }
    return n;
}

test "the wolf's kit: two paws a lope on its contact frames, each over the step pitched down" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    g.player.form = .wolf;
    var cycles: u32 = 0;
    var steps: u32 = 0;
    for (0..4 * 32) |_| {
        g.step(press(.right));
        const ground, const foot = for (std.enums.values(kit_mod.Ground)) |ground| {
            const pair = kit_mod.steps.get(ground);
            if (g.sounds.contains(pair[0])) break .{ ground, pair[0] };
            if (g.sounds.contains(pair[1])) break .{ ground, pair[1] };
        } else continue;
        steps += 1;
        const paw = kit_mod.wolf.step.get(ground);
        try t.expect(g.sounds.contains(paw.layer.?));
        try t.expect(@abs(g.sounds.pitch_of(foot) - paw.pitch) <= step_wander);
        try t.expect(Player.forms.get(.wolf).look.steps[0] == g.player.frame() or
            Player.forms.get(.wolf).look.steps[1] == g.player.frame());
        if (foot == kit_mod.steps.get(ground)[0]) cycles += 1;
    }
    try t.expect(steps >= 7 and steps <= 8 and cycles >= 3);
    var h = Game.init_plain(&world_mod.overworld);
    var pitches: std.StaticBitSet(2 * step_wander + 1) = .empty;
    for (0..600) |_| {
        h.step(press(.right));
        if (h.sounds.contains(.step)) pitches.set(@intCast(h.sounds.pitch_of(.step) + step_wander));
    }
    try t.expect(pitches.count() >= 3);
}

test "the wolf's kit: its own yelp, pant, swipes from alternate paws, the maul's roar" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    g.player.form = .wolf;
    g.robots.n = 0;
    g.health = 4;
    g.hurt(1, .{ 0, 0 });
    try t.expect(g.sounds.contains(.wolf_yelp) and !g.sounds.contains(.hurt));
    try t.expect(!g.sounds.contains(.wolf_whine));
    g.hurt_cool = 0;
    g.hurt(1, .{ 0, 0 });
    try t.expect(g.sounds.contains(.wolf_whine));
    g.player.knock = .{ 0, 0 };
    g.player.dir = .up;
    for (0..20) |_| g.step(.empty);
    g.step(press(.attack));
    try t.expect(g.sounds.contains(.claw) and g.sounds.pan_of(.claw) > 0);
    _ = heard_over(&g, .empty, 9);
    g.step(press(.attack));
    const heard = g.sounds;
    try t.expect(heard.contains(.claw) and heard.pan_of(.claw) < 0 and heard.pitch_of(.claw) > 0);
    _ = heard_over(&g, .empty, 9);
    g.step(press(.attack));
    try t.expect(g.sounds.contains(.wolf_roar) and g.sounds.pitch_of(.claw) < 0);
    for (0..60) |_| g.step(.empty);
    g.stamina = 0;
    g.step(press(.attack));
    try t.expect(g.sounds.contains(.wolf_pant) and !g.sounds.contains(.tired));
    var h = Game.init_plain(&world_mod.overworld);
    h.hurt(1, .{ 0, 0 });
    try t.expect(h.sounds.contains(.hurt) and !h.sounds.contains(.wolf_yelp));
}

test "the wolf's kit: the pounce growls, rushes and lands; the charge growls rising" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    g.player.form = .wolf;
    g.robots.n = 0;
    g.player.mode = .run;
    g.step(press(.heavy));
    try t.expect(g.sounds.contains(.wolf_growl) and !g.sounds.contains(.claw));
    const pounce = heard_over(&g, .empty, 60);
    try t.expectEqual(@as(u32, 1), pounce.get(.roll));
    try t.expectEqual(@as(u32, 1), pounce.get(.thud));
    var paws: u32 = 0;
    for ([_]sfx.Sfx{ .wolf_paw_grass, .wolf_paw_path, .wolf_paw_sand, .wolf_paw_wood }) |s|
        paws += pounce.get(s);
    try t.expect(paws >= 1);
    var c = Game.init_plain(&world_mod.overworld);
    c.player.form = .wolf;
    c.robots.n = 0;
    var last: i8 = -1;
    var growls: u32 = 0;
    for (0..combat.charge_max - 4) |_| {
        c.step(press(.attack));
        if (!c.sounds.contains(.wolf_growl)) continue;
        growls += 1;
        try t.expect(c.sounds.pitch_of(.wolf_growl) >= last);
        last = c.sounds.pitch_of(.wolf_growl);
    }
    try t.expect(growls >= 3 and last == growl_top);
}

test "the wolf's weight: the pounce lands with a jolt, the charged one roars" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    g.player.form = .wolf;
    g.robots.n = 0;
    g.player.mode = .run;
    g.step(press(.heavy));
    var jolted = false;
    for (0..60) |_| {
        g.step(.empty);
        if (g.sounds.contains(.thud)) jolted = g.shake >= leap_shake;
    }
    try t.expect(jolted);
    var c = Game.init_plain(&world_mod.overworld);
    c.player.form = .wolf;
    c.robots.n = 0;
    var roars: u32 = 0;
    for (0..combat.charge_max + 40) |k| {
        c.step(if (k < combat.charge_max) press(.attack) else .empty);
        if (c.sounds.contains(.wolf_roar)) roars += 1;
    }
    try t.expectEqual(@as(u32, 1), roars);
}

// FIXME: from here three tests are the player's sounds in any form (turn and stop steps, hit
// pitch wander, breath; the human checked too), not the wolf's: they belong with Steps.zig's
// (PlayerSounds) tests; the import block above aliases eleven Game constants one by one
test "a turn on the move plants a foot (the wolf's claws dig in), a stop the trailing one" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    g.player.form = .wolf;
    g.robots.n = 0;
    var right: input.Actions = .empty;
    right.insert(.right);
    var up: input.Actions = .empty;
    up.insert(.up);
    for (0..40) |_| g.step(right);
    while (g.tick -% g.stepped_at < step_quiet) g.step(right);
    g.step(up);
    try t.expect(g.sounds.contains(.wolf_scrabble));
    try t.expectEqual(g.tick - 1, g.stepped_at);
    for (0..20) |_| g.step(up);
    while (g.tick -% g.stepped_at < step_quiet) g.step(up);
    const before = g.stepped_at;
    for (0..3) |_| g.step(.empty);
    try t.expect(g.stepped_at != before);
}

test "every hit a little off in pitch: within a semitone, many values" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    var seen: std.StaticBitSet(2 * hit_wander + 1) = .empty;
    for (0..200) |k| {
        g.tick = @intCast(k);
        const w = Steps.wander(&g, hit_wander);
        try t.expect(w >= -hit_wander and w <= hit_wander);
        seen.set(@intCast(@as(i16, w) + hit_wander));
    }
    try t.expect(seen.count() > hit_wander);
}

test "the wolf breathes at rest, pants after a long run; the human is silent" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    g.player.form = .wolf;
    g.robots.n = 0;
    const still = heard_over(&g, .empty, 10 * ticks_per_second);
    const breaths = still.get(.wolf_breath_in) + still.get(.wolf_breath_out);
    try t.expect(breaths >= 7 and still.get(.wolf_breath_out) >= 4);
    var run = input.Actions.empty;
    run.insert(.right);
    run.insert(.run);
    _ = heard_over(&g, run, winded_after + 10);
    const after = heard_over(&g, .empty, winded_ticks);
    try t.expect(after.get(.wolf_pant) >= 8 and after.get(.wolf_breath_out) == 0);
    var h = Game.init_plain(&world_mod.overworld);
    const human = heard_over(&h, .empty, 10 * ticks_per_second);
    try t.expect(human.get(.wolf_breath_in) + human.get(.tired) == 0);
}

test "the forced change back is torn, a chosen one is not" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    g.player.form = .wolf;
    g.wolf_time = 1;
    g.step(.empty);
    g.step(.empty);
    try t.expect(g.player.mode == .morph and g.sounds.contains(.wolf_torn));
    try t.expect(!g.sounds.contains(.morph_out));
    var c = Game.init_plain(&world_mod.overworld);
    c.player.form = .wolf;
    c.step(press(.morph));
    try t.expect(c.player.mode == .morph and c.sounds.contains(.morph_out));
}

test "the howl comes back off the trees; at night a far fox answers one in three" {
    const t = std.testing;
    var answered: u32 = 0;
    var howls: u32 = 0;
    for (0..12) |i| {
        var g = Game.init_plain(&world_mod.overworld);
        g.set_hour(23);
        g.weather_forced = .{};
        g.player.form = .wolf;
        g.robots.n = 0;
        g.tick = @intCast(1000 + i * 977);
        g.step(press(.heavy));
        var echo = false;
        var fox = false;
        for (0..240) |_| {
            g.step(.empty);
            echo = echo or (g.sounds.contains(.howl) and g.sounds.gain_of(.howl) == echo_gain);
            for (g.calls.slice()) |c| fox = fox or c.call == &@import("../audio/calls.zig").fox;
        }
        try t.expect(echo);
        howls += 1;
        answered += @intFromBool(fox);
    }
    try t.expect(answered >= 2 and answered <= 7);
    var d = Game.init_plain(&world_mod.overworld);
    d.set_hour(12);
    d.weather_forced = .{};
    d.player.form = .wolf;
    d.robots.n = 0;
    d.step(press(.parry));
    for (0..240) |_| {
        d.step(.empty);
        for (d.calls.slice()) |c| try t.expect(c.call != &@import("../audio/calls.zig").fox);
    }
}

test "the howl breaks a grazer's bar around and costs wolf time; claws rake" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    _ = robot_target(&g, 30);
    g.robots.state[0] = .chase;
    g.player.form = .wolf;
    g.player.weapon = .saber;
    g.player.mode = .attack;
    g.player.move = .howl;
    const before = g.wolf_time;
    Hits.cast(&g, .howl);
    try t.expect(g.robots.open(0));
    try t.expectEqual(@as(u8, grazer.hp), g.robots.hp[0]);
    try t.expect(g.wolf_time < before and g.sounds.contains(.howl) and g.ring.is_howl);
    var c = Game.init_plain(&world_mod.overworld);
    _ = robot_target(&c, 22);
    c.robots.hp[0] = 100;
    c.player.form = .wolf;
    c.player.weapon = .saber;
    c.step(press(.attack));
    try t.expect(c.sounds.contains(.claw));
    var raked = false;
    for (0..30) |_| {
        c.step(.empty);
        raked = raked or c.sounds.contains(.rake);
    }
    try t.expect(raked);
    try t.expectEqual(@as(u8, 100 - combat.spec(.claws, .light1).damage), c.robots.hp[0]);
}

test "claws that glance off a guard scrape, they do not ring like the sword" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    g.robots = .init(g.world.robot_homes[0..1], &.{.crab});
    _ = robot_target(&g, 22);
    g.player.form = .wolf;
    const from = g.player.feet_middle();
    _ = Hits.hit_robot(&g, 0, 1, 1, from, .rake);
    _ = Hits.hit_robot(&g, 0, 1, 1, from, .rake);
    try t.expectEqual(robots_mod.State.guard, g.robots.state[0]);
    g.sounds = .empty;
    try t.expectEqual(@as(u8, 0), Hits.hit_robot(&g, 0, 1, 1, from, .rake));
    try t.expect(g.sounds.contains(.wolf_scrape));
    try t.expect(!g.sounds.contains(.crab_clink) and !g.sounds.contains(.clink));
}
