//! tests: the mobs' lunges, parries, crabs, bangers and tripods

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const Player = @import("../../Player.zig");
const lighting = @import("../../world/lighting.zig");
const Mobs = @import("../../entities/Mobs.zig");
const combat = @import("../../fight/combat.zig");
const tripod = @import("../../entities/mobs/tripod.zig");
const Game = @import("../../Game.zig");
const Skilltree = @import("../../Skilltree.zig");
const listener = @import("../audio/listener.zig");
const fight_hits = @import("hits.zig");
const player_health = @import("../../player/health.zig");
const start_vessel: f32 = player_health.start_vessel;
const test_util = @import("../test_util.zig");
const mob_types = @import("../../entities/mobs/types.zig");
const mob_kinds = @import("../../entities/mobs/kinds.zig");

test "a mob's lunge costs a full heart; a roll through it costs nothing" {
    const t = std.testing;
    var g = Game.init_plain();
    const h = overworld.baked.mob_homes[0];
    g.player.place(.{ h[0] + 24, h[1] - 14 });
    var hurt_at: ?usize = null;
    for (0..200) |k| {
        g.step(.empty);
        if (g.vitals.health < Skilltree.start_health) {
            hurt_at = k;
            break;
        }
    }
    try t.expect(hurt_at != null);
    try t.expectEqual(
        @as(u16, Skilltree.start_health - test_util.grazer.attacks[0].harm),
        g.vitals.health,
    );
    try t.expectEqual(mob_types.State.recover, g.mobs.state[0]);
    try t.expect(g.player.flinching());
    var r = Game.init_plain();
    r.player.place(.{ h[0] + 24, h[1] - 14 });
    var rolled = false;
    for (0..200) |_| {
        if (!rolled and r.mobs.state[0] == .lunge) {
            r.step(test_util.press(.roll));
            rolled = true;
        } else r.step(.empty);
        if (rolled and r.player.mode != .roll) break;
    }
    try t.expect(rolled);
    try t.expectEqual(@as(u16, Skilltree.start_health), r.vitals.health);
}

test "four sword hits put a mob down with a clank each and a power down" {
    const t = std.testing;
    var g = Game.init_plain();
    g.mobs.n = 1;
    test_util.still(&g, 0);
    const m = g.mobs.middle(0);
    var clanks: u32 = 0;
    var downs: u32 = 0;
    const blows = test_util.grazer.hp / test_util.light1.damage;
    for (0..blows) |_| {
        g.mobs.pos[0] = g.mobs.home[0];
        if (g.mobs.alive(0)) {
            test_util.still(&g, 0);
        }
        g.player.place(.{ m[0] - 26, m[1] - 26 });
        g.player.dir = .right;
        g.vitals.stamina = start_vessel;
        g.step(.empty);
        g.step(test_util.press(.attack));
        for (0..test_util.light1.total() + fight_hits.hit_stop_ticks) |_| {
            g.step(.empty);
            clanks += @intFromBool(g.sounds.contains(.clank));
            downs += @intFromBool(g.sounds.contains(.mob_down));
        }
    }
    try t.expectEqual(@as(u32, blows - 1), clanks);
    try t.expectEqual(@as(u32, 1), downs);
    try t.expect(!g.mobs.alive(0));
}

test "two light hits break a grazer's bar: a longer hold, no flash, the riposte puts it down" {
    const t = std.testing;
    var g = Game.init_plain();
    _ = test_util.mob_target(&g, 26);
    g.step(test_util.press(.attack));
    for (0..test_util.light1.chain_from) |_| g.step(.empty);
    try t.expect(g.mobs.state[0] == .recover and g.mobs.poise_rest[0] > 0);
    try t.expectEqual(test_util.grazer.poise - 1, g.mobs.poise[0]);
    g.step(test_util.press(.attack));
    var held: u8 = 0;
    var flashed = false;
    for (0..30) |_| {
        g.step(.empty);
        held = @max(held, g.hit_stop);
        flashed = flashed or g.impact > 0;
    }
    try t.expect(held > fight_hits.hit_stop_ticks and !flashed and g.mobs.open(0));
    try t.expectEqual(test_util.grazer.hp - 2 * test_util.light1.damage, g.mobs.hp[0]);
    g.step(test_util.press(.attack));
    try t.expectEqual(combat.Move.riposte, g.player.move);
    var downs: u32 = 0;
    for (0..combat.spec(.hedgecutter, .riposte).total() + 10) |_| {
        g.step(.empty);
        downs += @intFromBool(g.sounds.contains(.mob_down));
    }
    try t.expect(downs == 1 and !g.mobs.alive(0));
}

test "a mob the riposte leaves alive stays staggered past the riposte's end" {
    const t = std.testing;
    var g = Game.init_plain();
    test_util.until_lunge(&g);
    g.mobs.hp[0] = 600;
    g.step(test_util.press(.parry));
    while (!g.mobs.open(0)) g.step(.empty);
    for (0..fight_hits.hit_stop_ticks + 3) |_| g.step(.empty);
    g.step(test_util.press(.attack));
    try t.expectEqual(combat.Move.riposte, g.player.move);
    while (g.player.mode == .attack) {
        g.step(.empty);
        try t.expect(g.mobs.state[0] != .windup and g.mobs.state[0] != .lunge);
    }
    try t.expect(g.mobs.alive(0) and g.mobs.hp[0] < 600);
    for (0..combat.riposte_lead - 1) |_| g.step(.empty);
    try t.expectEqual(mob_types.State.stagger, g.mobs.state[0]);
    g.step(.empty);
    try t.expect(g.mobs.state[0] != .stagger);
}

test "a parried lunge costs nothing and leaves the mob open; the riposte puts it down" {
    const t = std.testing;
    var g = Game.init_plain();
    test_util.until_lunge(&g);
    g.step(test_util.press(.parry));
    for (0..20) |_| {
        if (g.mobs.open(0)) break;
        g.step(.empty);
    }
    try t.expect(g.mobs.open(0));
    try t.expectEqual(@as(u16, Skilltree.start_health), g.vitals.health);
    try t.expect(g.player.mode != .attack);
    for (0..fight_hits.hit_stop_ticks + 3) |_| g.step(.empty);
    const before = g.vitals.stamina;
    g.step(test_util.press(.attack));
    try t.expectEqual(combat.Move.riposte, g.player.move);
    var downs: u32 = 0;
    for (0..combat.spec(.hedgecutter, .riposte).total() + 10) |_| {
        g.step(.empty);
        downs += @intFromBool(g.sounds.contains(.mob_down));
    }
    try t.expectEqual(@as(u32, 1), downs);
    try t.expect(!g.mobs.alive(0));
    try t.expectEqual(before, g.vitals.stamina);
}

test "a parry too early is no parry: the lunge lands in its recovery" {
    var g = Game.init_plain();
    const h = overworld.baked.mob_homes[0];
    g.player.place(.{ h[0] + 24, h[1] - 14 });
    for (0..200) |_| {
        if (g.mobs.state[0] == .windup) break;
        g.step(.empty);
    }
    g.step(test_util.press(.parry));
    for (0..120) |_| {
        if (g.vitals.health < Skilltree.start_health) break;
        g.step(.empty);
    }
    try std.testing.expectEqual(
        @as(u16, Skilltree.start_health - test_util.grazer.attacks[0].harm),
        g.vitals.health,
    );
    try std.testing.expect(!g.mobs.open(0));
}

const crab = mob_kinds.table.get(.crab);

fn lone_crab(g: *Game) void {
    test_util.arena(g, overworld.baked.mob_homes[0..1], &.{.crab});
    const m = g.mobs.middle(0);
    g.player.place(.{ m[0] + 4, m[1] - 26 });
    g.player.dir = .left;
}

test "a crab's first snap parried costs nothing, opens it and the second never comes" {
    const t = std.testing;
    var g = Game.init_plain();
    lone_crab(&g);
    for (0..200) |_| {
        if (g.mobs.state[0] == .windup and g.mobs.timer[0] <= 3) break;
        g.step(.empty);
    }
    try t.expectEqual(@as(u8, 0), g.mobs.pick[0]);
    g.step(test_util.press(.parry));
    for (0..10) |_| {
        if (g.mobs.open(0)) break;
        g.step(.empty);
    }
    try t.expect(g.mobs.state[0] == .open and g.vitals.health == Skilltree.start_health);
    for (0..Mobs.open_ticks) |_| {
        try t.expect(g.mobs.state[0] != .again);
        g.step(.empty);
    }
}

test "the clamp's gap outlasts a roll's untouchable ticks; unparried, a snap hurts" {
    const t = std.testing;
    var p = Player.init(overworld.baked.spawn);
    p.update(.{ .press = .roll }, &overworld.baked.solid);
    var safe: u32 = 0;
    for (0..Player.roll_ticks) |_| {
        safe += @intFromBool(p.invulnerable());
        p.update(.{}, &overworld.baked.solid);
    }
    try t.expect(safe > 0 and safe < crab.attacks[0].gap);
    var g = Game.init_plain();
    lone_crab(&g);
    for (0..200) |_| {
        if (g.vitals.health < Skilltree.start_health) break;
        g.step(.empty);
    }
    try t.expectEqual(@as(u16, Skilltree.start_health - crab.attacks[0].harm), g.vitals.health);
    try t.expectEqual(mob_types.State.gap, g.mobs.state[0]);
}

test "a crab's chain: the second hit tucks it, a light clinks off its shell, its hubcap rings" {
    const t = std.testing;
    var g = Game.init_plain();
    test_util.arena(&g, overworld.baked.mob_homes[0..1], &.{.crab});
    _ = test_util.mob_target(&g, 22);
    const from = g.player.feet_middle();
    try t.expectEqual(@as(u16, 10), fight_hits.hit_mob(&g, 0, .light, 10, 1, from, .clank));
    try t.expectEqual(@as(u16, 10), fight_hits.hit_mob(&g, 0, .light, 10, 1, from, .clank));
    try t.expectEqual(mob_types.State.guard, g.mobs.state[0]);
    g.sounds = .empty;
    try t.expectEqual(@as(u16, 0), fight_hits.hit_mob(&g, 0, .light, 10, 1, from, .clank));
    try t.expect(g.sounds.contains(.crab_clink) and !g.sounds.contains(.clank));
    try t.expectEqual(crab.hp - 20, g.mobs.hp[0]);
    const taken = fight_hits.hit_mob(&g, 0, .light, crab.hp, 9, from, .clank);
    try t.expectEqual(crab.hp - 20, taken);
    try t.expect(g.sounds.contains(.mob_down) and g.sounds.contains(.crab_ring));
    try t.expect(!g.sounds.contains(.scrap));
}

const banger_harm = mob_kinds.table.get(.banger).blast.?.harm;

fn lone_banger(g: *Game, d: @Vector(2, f32)) void {
    test_util.arena(g, overworld.baked.mob_homes[0..1], &.{.banger});
    test_util.feet_at(g, g.mobs.middle(0) + d);
    g.mobs.state[0] = .brace;
    g.mobs.timer[0] = 1;
}

fn bang(g: *Game, roll: bool) void {
    for (0..200) |_| {
        if (g.mobs.state[0] == .vent) return;
        const now = roll and g.mobs.state[0] == .hiss and g.mobs.timer[0] == 4;
        g.step(if (now) test_util.press(.roll) else .empty);
    }
}

test "a banger's bang hurts the player in its cone once; beside it or rolling, nothing" {
    const t = std.testing;
    var g = Game.init_plain();
    lone_banger(&g, .{ 0, 40 });
    bang(&g, false);
    try t.expectEqual(@as(u16, Skilltree.start_health - banger_harm), g.vitals.health);
    try t.expect(g.hush.age < 10);
    var side = Game.init_plain();
    lone_banger(&side, .{ 40, 0 });
    bang(&side, false);
    try t.expectEqual(@as(u16, Skilltree.start_health), side.vitals.health);
    var rolled = Game.init_plain();
    lone_banger(&rolled, .{ 0, 40 });
    bang(&rolled, true);
    try t.expectEqual(@as(u16, Skilltree.start_health), rolled.vitals.health);
}

test "a bang breaks the bar of a mob in its cone and hurts it; the birds keep quiet" {
    const t = std.testing;
    var g = Game.init_plain();
    lone_banger(&g, .{ 60, 0 });
    const h = overworld.baked.mob_homes[0];
    test_util.arena(&g, &.{ h, .{ h[0], h[1] + 40 } }, &.{ .banger, .grazer });
    g.mobs.state[0] = .brace;
    g.mobs.timer[0] = 1;
    test_util.still(&g, 1);
    const hp = g.mobs.hp[1];
    try t.expect(!listener.scared(&g, g.player.feet_middle()));
    bang(&g, false);
    try t.expect(g.mobs.open(1) and g.mobs.hp[1] == hp - banger_harm);
    try t.expect(listener.scared(&g, g.player.feet_middle()));
    g.hush.age = mob_kinds.table.get(.banger).blast.?.hush_ticks;
    try t.expect(!listener.scared(&g, g.player.feet_middle()));
}

test "at night a banger holds its fire" {
    const t = std.testing;
    var g = Game.init_plain();
    g.day_tick = 23 * lighting.ticks_per_hour;
    lone_banger(&g, .{ 0, 40 });
    for (0..400) |_| g.step(.empty);
    try t.expect(g.mobs.state[0] == .brace and g.vitals.health == Skilltree.start_health);
}

fn lone_tripod(g: *Game, d: @Vector(2, f32)) void {
    const k = std.mem.indexOfScalar(mob_types.Kind, overworld.baked.mob_kinds, .tripod).?;
    test_util.arena(g, overworld.baked.mob_homes[k .. k + 1], &.{.tripod});
    test_util.feet_at(g, g.mobs.feet(0) + d);
    g.mobs.state[0] = .count;
    g.mobs.tripods.at(0).count = tripod.beam.count - 1;
    g.mobs.tripods.at(0).beam = g.player.feet_middle();
}

test "a tripod's burst hurts the player on its line once; a mob on the line takes it" {
    const t = std.testing;
    var g = Game.init_plain();
    lone_tripod(&g, .{ -96, 0 });
    g.step(.empty);
    try t.expect(g.mobs.state[0] == .burst and g.sounds.contains(.tripod_crack));
    try t.expectEqual(@as(u16, Skilltree.start_health - tripod.beam.harm), g.vitals.health);
    for (0..tripod.beam.active) |_| g.step(.empty);
    try t.expectEqual(@as(u16, Skilltree.start_health - tripod.beam.harm), g.vitals.health);
    var m = Game.init_plain();
    lone_tripod(&m, .{ -96, 0 });
    const f = m.mobs.feet(0);
    const home = m.mobs.home[0];
    test_util.arena(&m, &.{ home, f }, &.{ .tripod, .grazer });
    const mid = m.mobs.middle(1);
    m.mobs.pos[1] = .{ 2 * f[0] - mid[0] - 48, 2 * f[1] - mid[1] };
    m.mobs.state[0] = .count;
    m.mobs.tripods.at(0).count = tripod.beam.count - 1;
    m.mobs.tripods.at(0).beam = m.player.feet_middle();
    const hp = m.mobs.hp[1];
    m.step(.empty);
    try t.expect(m.mobs.hp[1] < hp and m.vitals.health == Skilltree.start_health);
}

test "hit sparks land on the tripod's own ground, not eleven px above it" {
    const t = std.testing;
    var g = Game.init_plain();
    lone_tripod(&g, .{ 0, 0 });
    g.mobs.hp[0] = 1000;
    const base = g.mobs.base_of(0);
    _ = fight_hits.hit_mob(&g, 0, .light, 1, 0, g.player.feet_middle(), .clank);
    var seen = false;
    for (0..g.parts.n) |i| {
        if (g.parts.kind[i] != .glint) continue;
        seen = true;
        try t.expect(@abs(g.parts.ground(i)[1] - (base[1] + base[3])) <= 3);
    }
    try t.expect(seen);
}

test "every kite the overworld places reaches its gust flight and its wire sweep hurts" {
    const t = std.testing;
    var placed: usize = 0;
    for (overworld.baked.mob_kinds, 0..) |kind, i| {
        if (kind != .kite) continue;
        placed += 1;
        var g = Game.init_plain();
        const m = g.mobs.middle(i);
        g.player.place(.{ m[0] + 20, m[1] - 26 });
        var swept = false;
        for (0..400) |_| {
            g.step(.empty);
            swept = swept or g.mobs.state[i] == .lunge;
            if (g.vitals.health < Skilltree.start_health) break;
        }
        try t.expect(swept);
        try t.expect(g.vitals.health < Skilltree.start_health);
    }
    try t.expect(placed >= 1);
}
