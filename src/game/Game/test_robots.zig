//! tests: the machines' lunges, parries, crabs, bangers and tripods

const std = @import("std");
const art = @import("../art/art.zig");
const world_mod = @import("../land/world.zig");
const Player = @import("../player/Player.zig");
const input = @import("../player/input.zig");
const lighting = @import("../land/lighting.zig");
const dialogue = @import("../ui/dialogue.zig");
const voice = @import("../audio/voice.zig");
const items = @import("../player/items.zig");
const sfx = @import("../audio/sfx.zig");
const ambience = @import("../audio/ambience.zig");
const robots_mod = @import("../machines/robots.zig");
const combat = @import("../fight/combat.zig");
const particles = @import("../land/particles.zig");
const tripod = @import("../machines/tripod.zig");
const Game = @import("../Game.zig");
const Tree = @import("../player/tree.zig");
const Steps = @import("Steps.zig");
const Hits = @import("Hits.zig");
const hit_stop_ticks = Game.hit_stop_ticks;
const max_health = Tree.start_health;
const max_stamina: f32 = Tree.start_stamina;
const util = @import("test_util.zig");
const light1 = util.light1;
const press = util.press;
const robot_target = util.robot_target;
const until_lunge = util.until_lunge;
const grazer = util.grazer;

test "a robot's lunge costs a full heart; a roll through it costs nothing" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    const h = g.world.robot_homes[0];
    g.player.place(.{ h[0] + 24, h[1] - 14 });
    var hurt_at: ?usize = null;
    for (0..200) |k| {
        g.step(.empty);
        if (g.health < max_health) {
            hurt_at = k;
            break;
        }
    }
    try t.expect(hurt_at != null);
    try t.expectEqual(@as(u8, max_health - grazer.attacks[0].harm), g.health);
    try t.expectEqual(robots_mod.State.recover, g.robots.state[0]);
    try t.expect(g.player.flinching());
    var r = Game.init_plain(&world_mod.overworld);
    r.player.place(.{ h[0] + 24, h[1] - 14 });
    var rolled = false;
    for (0..200) |_| {
        if (!rolled and r.robots.state[0] == .lunge) {
            r.step(press(.roll));
            rolled = true;
        } else r.step(.empty);
        if (rolled and r.player.mode != .roll) break;
    }
    try t.expect(rolled);
    try t.expectEqual(@as(u8, max_health), r.health);
}

test "four sword hits put a robot down with a clank each and a power down" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    g.robots.n = 1;
    g.robots.state[0] = .recover;
    g.robots.timer[0] = 60_000;
    const m = g.robots.middle(0);
    var clanks: u32 = 0;
    var downs: u32 = 0;
    for (0..grazer.hp) |_| {
        g.robots.pos[0] = g.robots.home[0];
        if (g.robots.alive(0)) {
            g.robots.state[0] = .recover;
            g.robots.timer[0] = 60_000;
        }
        g.player.place(.{ m[0] - 26, m[1] - 26 });
        g.player.dir = .right;
        g.stamina = max_stamina;
        g.step(.empty);
        g.step(press(.attack));
        for (0..light1.total() + hit_stop_ticks) |_| {
            g.step(.empty);
            clanks += @intFromBool(g.sounds.contains(.clank));
            downs += @intFromBool(g.sounds.contains(.robot_down));
        }
    }
    try t.expectEqual(@as(u32, grazer.hp - 1), clanks);
    try t.expectEqual(@as(u32, 1), downs);
    try t.expect(!g.robots.alive(0));
}

test "two light hits break a grazer's bar: it stands open, the riposte puts it down" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    _ = robot_target(&g, 26);
    g.mana = 0;
    g.step(press(.attack));
    for (0..light1.chain_from) |_| g.step(.empty);
    try t.expect(g.robots.state[0] == .recover and g.robots.poise_rest[0] > 0);
    try t.expectEqual(grazer.poise - 1, g.robots.poise[0]);
    g.step(press(.attack));
    var flashed = false;
    for (0..30) |_| {
        g.step(.empty);
        flashed = flashed or g.impact > 0;
    }
    try t.expect(flashed and g.robots.open(0));
    try t.expectEqual(@as(u8, grazer.hp - 2), g.robots.hp[0]);
    g.step(press(.attack));
    try t.expectEqual(Player.Move.riposte, g.player.move);
    var downs: u32 = 0;
    for (0..combat.spec(.hedgecutter, .riposte).total() + 10) |_| {
        g.step(.empty);
        downs += @intFromBool(g.sounds.contains(.robot_down));
    }
    try t.expect(downs == 1 and !g.robots.alive(0));
    try t.expectEqual(@as(f32, grazer.hp) * combat.mana_per_damage, g.mana);
}

test "a parried lunge costs nothing and leaves the robot open; the riposte puts it down" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    until_lunge(&g);
    g.step(press(.parry));
    for (0..20) |_| {
        if (g.robots.open(0)) break;
        g.step(.empty);
    }
    try t.expect(g.robots.open(0));
    try t.expectEqual(@as(u8, max_health), g.health);
    try t.expect(g.player.mode != .attack);
    for (0..hit_stop_ticks + 3) |_| g.step(.empty);
    const before = g.stamina;
    g.step(press(.attack));
    try t.expectEqual(Player.Move.riposte, g.player.move);
    var downs: u32 = 0;
    for (0..combat.spec(.hedgecutter, .riposte).total() + 10) |_| {
        g.step(.empty);
        downs += @intFromBool(g.sounds.contains(.robot_down));
    }
    try t.expectEqual(@as(u32, 1), downs);
    try t.expect(!g.robots.alive(0));
    try t.expectEqual(before, g.stamina);
}

test "a parry too early is no parry: the lunge lands in its recovery" {
    var g = Game.init_plain(&world_mod.overworld);
    const h = g.world.robot_homes[0];
    g.player.place(.{ h[0] + 24, h[1] - 14 });
    for (0..200) |_| {
        if (g.robots.state[0] == .windup) break;
        g.step(.empty);
    }
    g.step(press(.parry));
    for (0..120) |_| {
        if (g.health < max_health) break;
        g.step(.empty);
    }
    try std.testing.expectEqual(@as(u8, max_health - grazer.attacks[0].harm), g.health);
    try std.testing.expect(!g.robots.open(0));
}

const crab = robots_mod.creatures.get(.crab);

fn lone_crab(g: *Game) void {
    g.robots = .init(g.world.robot_homes[0..1], &.{.crab});
    const m = g.robots.middle(0);
    g.player.place(.{ m[0] + 4, m[1] - 26 });
    g.player.dir = .left;
}

test "a crab's first snap parried costs nothing, opens it and the second never comes" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    lone_crab(&g);
    for (0..200) |_| {
        if (g.robots.state[0] == .windup and g.robots.timer[0] <= 3) break;
        g.step(.empty);
    }
    try t.expectEqual(@as(u8, 0), g.robots.pick[0]);
    g.step(press(.parry));
    for (0..10) |_| {
        if (g.robots.open(0)) break;
        g.step(.empty);
    }
    try t.expect(g.robots.state[0] == .open and g.health == max_health);
    for (0..robots_mod.open_ticks) |_| {
        try t.expect(g.robots.state[0] != .again);
        g.step(.empty);
    }
}

test "the clamp's gap outlasts a roll's untouchable ticks; unparried, a snap hurts" {
    const t = std.testing;
    var p = Player.init(world_mod.overworld.spawn);
    p.update(.{ .press = .roll }, &world_mod.overworld.solid);
    var safe: u32 = 0;
    for (0..Player.roll_ticks) |_| {
        safe += @intFromBool(p.invulnerable());
        p.update(.{}, &world_mod.overworld.solid);
    }
    try t.expect(safe > 0 and safe < crab.attacks[0].gap);
    var g = Game.init_plain(&world_mod.overworld);
    lone_crab(&g);
    for (0..200) |_| {
        if (g.health < max_health) break;
        g.step(.empty);
    }
    try t.expectEqual(@as(u8, max_health - crab.attacks[0].harm), g.health);
    try t.expectEqual(robots_mod.State.gap, g.robots.state[0]);
}

test "a crab's chain: the second hit tucks it, a light clinks off its shell, its hubcap rings" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    g.robots = .init(g.world.robot_homes[0..1], &.{.crab});
    _ = robot_target(&g, 22);
    const from = g.player.feet_middle();
    try t.expectEqual(@as(u8, 1), Hits.hit_robot(&g, 0, 1, 1, from, .clank));
    try t.expectEqual(@as(u8, 1), Hits.hit_robot(&g, 0, 1, 1, from, .clank));
    try t.expectEqual(robots_mod.State.guard, g.robots.state[0]);
    g.sounds = .empty;
    try t.expectEqual(@as(u8, 0), Hits.hit_robot(&g, 0, 1, 1, from, .clank));
    try t.expect(g.sounds.contains(.crab_clink) and !g.sounds.contains(.clank));
    try t.expectEqual(@as(u8, crab.hp - 2), g.robots.hp[0]);
    try t.expectEqual(@as(u8, crab.hp - 2), Hits.hit_robot(&g, 0, crab.hp, 9, from, .clank));
    try t.expect(g.sounds.contains(.robot_down) and g.sounds.contains(.crab_ring));
    try t.expect(!g.sounds.contains(.scrap));
}

const banger_harm = robots_mod.creatures.get(.banger).blast.?.harm;

fn lone_banger(g: *Game, d: [2]f32) void {
    g.robots = .init(g.world.robot_homes[0..1], &.{.banger});
    const m = g.robots.middle(0);
    g.player.place(m);
    const e = g.player.feet_middle();
    g.player.place(.{ 2 * m[0] - e[0] + d[0], 2 * m[1] - e[1] + d[1] });
    g.robots.state[0] = .brace;
    g.robots.timer[0] = 1;
}

fn bang(g: *Game, roll: bool) void {
    for (0..200) |_| {
        if (g.robots.state[0] == .vent) return;
        const now = roll and g.robots.state[0] == .hiss and g.robots.timer[0] == 4;
        g.step(if (now) press(.roll) else .empty);
    }
}

test "a banger's bang hurts the player in its cone once; beside it or rolling, nothing" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    lone_banger(&g, .{ 0, 40 });
    bang(&g, false);
    try t.expectEqual(@as(u8, max_health - banger_harm), g.health);
    try t.expect(g.hush.age < 10);
    var side = Game.init_plain(&world_mod.overworld);
    lone_banger(&side, .{ 40, 0 });
    bang(&side, false);
    try t.expectEqual(@as(u8, max_health), side.health);
    var rolled = Game.init_plain(&world_mod.overworld);
    lone_banger(&rolled, .{ 0, 40 });
    bang(&rolled, true);
    try t.expectEqual(@as(u8, max_health), rolled.health);
}

test "a bang breaks the bar of a machine in its cone and hurts it; the birds keep quiet" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    lone_banger(&g, .{ 60, 0 });
    const h = g.world.robot_homes[0];
    g.robots = .init(&.{ h, .{ h[0], h[1] + 40 } }, &.{ .banger, .grazer });
    g.robots.state[0] = .brace;
    g.robots.timer[0] = 1;
    g.robots.state[1] = .recover;
    g.robots.timer[1] = 60_000;
    const hp = g.robots.hp[1];
    try t.expect(!Steps.scared(&g, g.player.feet_middle()));
    bang(&g, false);
    try t.expect(g.robots.open(1) and g.robots.hp[1] == hp - banger_harm);
    try t.expect(Steps.scared(&g, g.player.feet_middle()));
    g.hush.age = robots_mod.creatures.get(.banger).blast.?.hush_ticks;
    try t.expect(!Steps.scared(&g, g.player.feet_middle()));
}

test "at night a banger holds its fire" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    g.day_tick = 23 * lighting.ticks_per_hour;
    lone_banger(&g, .{ 0, 40 });
    for (0..400) |_| g.step(.empty);
    try t.expect(g.robots.state[0] == .brace and g.health == max_health);
}

fn lone_tripod(g: *Game, d: [2]f32) void {
    const k = std.mem.indexOfScalar(robots_mod.Kind, g.world.robot_kinds, .tripod).?;
    g.robots = .init(g.world.robot_homes[k .. k + 1], &.{.tripod});
    g.robots.cover = &g.world.cover;
    const f = g.robots.feet(0);
    g.player.place(f);
    const e = g.player.feet_middle();
    g.player.place(.{ 2 * f[0] - e[0] + d[0], 2 * f[1] - e[1] + d[1] });
    g.robots.state[0] = .count;
    g.robots.tripods.at(0).count = tripod.beam.count - 1;
    g.robots.tripods.at(0).beam = g.player.feet_middle();
}

test "a tripod's burst hurts the player on its line once; a machine on the line takes it" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    lone_tripod(&g, .{ -96, 0 });
    g.step(.empty);
    try t.expect(g.robots.state[0] == .burst and g.sounds.contains(.tripod_crack));
    try t.expectEqual(@as(u8, max_health - tripod.beam.harm), g.health);
    for (0..tripod.beam.active) |_| g.step(.empty);
    try t.expectEqual(@as(u8, max_health - tripod.beam.harm), g.health);
    var m = Game.init_plain(&world_mod.overworld);
    lone_tripod(&m, .{ -96, 0 });
    const f = m.robots.feet(0);
    const home = m.robots.home[0];
    m.robots = .init(&.{ home, f }, &.{ .tripod, .grazer });
    m.robots.cover = &m.world.cover;
    const mid = m.robots.middle(1);
    m.robots.pos[1] = .{ 2 * f[0] - mid[0] - 48, 2 * f[1] - mid[1] };
    m.robots.state[0] = .count;
    m.robots.tripods.at(0).count = tripod.beam.count - 1;
    m.robots.tripods.at(0).beam = m.player.feet_middle();
    const hp = m.robots.hp[1];
    m.step(.empty);
    try t.expect(m.robots.hp[1] < hp and m.health == max_health);
}

test "hit sparks land on the tripod's own ground, not eleven px above it" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    lone_tripod(&g, .{ 0, 0 });
    g.robots.hp[0] = 100;
    const base = g.robots.base_of(0);
    _ = Hits.hit_robot(&g, 0, 1, 0, g.player.feet_middle(), .clank);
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
    for (world_mod.overworld.robot_kinds, 0..) |kind, i| {
        if (kind != .kite) continue;
        placed += 1;
        var g = Game.init_plain(&world_mod.overworld);
        const m = g.robots.middle(i);
        g.player.place(.{ m[0] + 20, m[1] - 26 });
        var swept = false;
        for (0..400) |_| {
            g.step(.empty);
            swept = swept or g.robots.state[i] == .lunge;
            if (g.health < max_health) break;
        }
        try t.expect(swept);
        try t.expect(g.health < max_health);
    }
    try t.expect(placed >= 1);
}

// a tucked crab facing the player takes Bridgebreaker's heavy: the open ticks as it breaks
// FIXME: the last two tests (Long collapse, Fire swift) are blade class perks, not machine
// rules: they belong with test_fight.zig's blade tests; lone_crab, lone_banger and lone_tripod
// are more hand made arenas (test_util.zig FIXME)
fn broken_open_ticks(blade: u2) !struct { u16, bool } {
    var g = Game.init_plain(&world_mod.overworld);
    g.robots = .init(g.world.robot_homes[0..1], &.{.crab});
    _ = robot_target(&g, 22);
    g.robots.hp[0] = 100;
    g.robots.state[0] = .guard;
    g.robots.face[0] = .{ -1, 0 };
    g.player.weapon = .bridgebreaker;
    g.tree.set_blade_level(.bridgebreaker, blade);
    g.step(press(.heavy));
    for (0..120) |_| {
        g.step(.empty);
        if (g.robots.open(0)) return .{ g.robots.timer[0], g.sounds.contains(.long_collapse) };
    }
    return error.NeverBroke;
}

test "Long collapse: a guard the Bridgebreaker's heavy breaks stays open twice as long" {
    const t = std.testing;
    const plain, const plain_heard = try broken_open_ticks(2);
    const long, const long_heard = try broken_open_ticks(3);
    try t.expect(!plain_heard and long_heard);
    // the machine's own tick runs one off after the hit set it
    try t.expectEqual((plain + 1) * Hits.collapse_hold, long + 1);
}

// a crab struck by Wren's lunge: whether it came out of a parry, whether Wren's art is bought
fn swift_burn(far: bool, bought: bool) u3 {
    var g = Game.init_plain(&world_mod.overworld);
    g.robots = .init(g.world.robot_homes[0..1], &.{.crab});
    g.robots.hp[0] = 100;
    g.player.weapon = .wren;
    g.player.move = .lunge;
    g.tree.set_blade_level(.wren, if (bought) 3 else 2);
    g.edge.lunge_far = far;
    Hits.strike(&g, g.robots.body_of(0));
    return g.statuses.stacks(Game.Status.Carrier.robot(0), .burn);
}

test "Fire swift: only the lunge out of a parry, with Wren's art, sets the machine burning" {
    const t = std.testing;
    try t.expectEqual(@as(u3, 1), swift_burn(true, true));
    try t.expectEqual(@as(u3, 0), swift_burn(false, true));
    try t.expectEqual(@as(u3, 0), swift_burn(true, false));
}
