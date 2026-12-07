//! tests: the mob specialties across the game: sounds, particles and the player's hurt

const std = @import("std");
const world_mod = @import("../land/world.zig");
const robots_mod = @import("../machines/robots.zig");
const Game = @import("../Game.zig");
const Tree = @import("../player/tree.zig");
const sfx = @import("../audio/sfx.zig");
const Hits = @import("Hits.zig");
const util = @import("test_util.zig");
const max_health = Tree.start_health;
const creatures = robots_mod.creatures;
const t = std.testing;

fn arena(g: *Game, homes: []const [2]f32, kinds: []const robots_mod.Kind) void {
    g.robots = .init(homes, kinds);
    g.robots.cover = &g.world.cover;
}

fn player_at(g: *Game, m: [2]f32, dx: f32, dy: f32) void {
    g.player.place(m);
    const e = g.player.feet_middle();
    g.player.place(.{ 2 * m[0] - e[0] + dx, 2 * m[1] - e[1] + dy });
}

fn heard(g: *const Game, s: sfx.Sfx) bool {
    return g.sounds.contains(s);
}

test "a grazer on its lawn skids at the line and never crosses it; the player stays unhurt" {
    var g = Game.init_plain(&world_mod.overworld);
    const h = g.world.robot_homes[0];
    arena(&g, &.{h}, &.{.grazer});
    const lawn = creatures.get(.grazer).lawn.?;
    const center = [2]f32{ h[0] + 8, h[1] + 8 };
    player_at(&g, g.robots.middle(0), 70, 0);
    var skids: u32 = 0;
    var far: f32 = 0;
    for (0..400) |_| {
        g.sounds = .empty;
        g.step(.empty);
        skids += @intFromBool(heard(&g, .grazer_skid));
        const m = g.robots.middle(0);
        far = @max(far, std.math.hypot(m[0] - center[0], m[1] - center[1]));
    }
    try t.expect(skids >= 2);
    try t.expect(far <= lawn.lone_px);
    try t.expectEqual(@as(u8, max_health), g.health);
}

test "a hit that knocks a grazer over its line blinds it: lost signal sound and a spark" {
    var g = Game.init_plain(&world_mod.overworld);
    const h = g.world.robot_homes[0];
    arena(&g, &.{h}, &.{.grazer});
    const lawn = creatures.get(.grazer).lawn.?;
    g.robots.pos[0][0] += lawn.lone_px - 4;
    g.robots.state[0] = .open;
    g.robots.timer[0] = 50;
    const m = g.robots.middle(0);
    player_at(&g, m, -30, 0);
    _ = Hits.hit_robot(&g, 0, 1, 1, g.player.feet_middle(), .clank);
    var lost = false;
    for (0..40) |_| {
        g.sounds = .empty;
        g.step(.empty);
        lost = lost or heard(&g, .grazer_lost);
    }
    try t.expect(lost);
    try t.expectEqual(robots_mod.State.blind, g.robots.state[0]);
    try t.expect(g.robots.open(0));
}

test "a crab hit on its rim rolls; into the player it hurts more than a clamp; a roll passes it" {
    var g = Game.init_plain(&world_mod.overworld);
    const h = g.world.robot_homes[0];
    arena(&g, &.{h}, &.{.crab});
    const roll = creatures.get(.crab).freewheel.?;
    g.robots.state[0] = .guard;
    g.robots.timer[0] = 40;
    g.robots.face[0] = .{ 0, 1 };
    const m = g.robots.middle(0);
    player_at(&g, m, -30, 0);
    g.sounds = .empty;
    _ = Hits.hit_robot(&g, 0, 1, 1, g.player.feet_middle(), .clank);
    try t.expectEqual(robots_mod.State.roll, g.robots.state[0]);
    try t.expect(heard(&g, .wheel_roll));
    try t.expect(g.robots.aim[0][0] > 0 and g.robots.aim[0][1] == 0);
    player_at(&g, m, 60, 0);
    var hurt_at: ?usize = null;
    for (0..120) |k| {
        g.step(.empty);
        if (g.health < max_health) {
            hurt_at = k;
            break;
        }
    }
    try t.expect(hurt_at != null);
    try t.expectEqual(@as(u8, max_health - roll.hit_harm), g.health);
    try t.expectEqual(robots_mod.State.recover, g.robots.state[0]);
    var r = Game.init_plain(&world_mod.overworld);
    arena(&r, &.{h}, &.{.crab});
    r.robots.state[0] = .roll;
    r.robots.timer[0] = roll.ticks;
    r.robots.aim[0] = .{ roll.speed, 0 };
    player_at(&r, r.robots.middle(0), 40, 0);
    r.player.mode = .roll;
    for (0..4) |_| r.step(.empty);
    try t.expectEqual(@as(u8, max_health), r.health);
}

test "a bowled crab into a grazer: both hurt, sparks and the slam sound" {
    var g = Game.init_plain(&world_mod.overworld);
    const h = g.world.robot_homes[0];
    arena(&g, &.{ h, .{ h[0] + 40, h[1] } }, &.{ .crab, .grazer });
    const roll = creatures.get(.crab).freewheel.?;
    g.robots.state[0] = .roll;
    g.robots.timer[0] = roll.ticks;
    g.robots.aim[0] = .{ roll.speed, 0 };
    g.robots.state[1] = .recover;
    g.robots.timer[1] = 60_000;
    player_at(&g, g.robots.middle(0), 0, -200);
    var slammed = false;
    const sparks_before = g.parts.n;
    for (0..60) |_| {
        g.sounds = .empty;
        g.step(.empty);
        if (heard(&g, .slam)) {
            slammed = true;
            break;
        }
    }
    try t.expect(slammed);
    try t.expect(g.parts.n > sparks_before);
    try t.expectEqual(creatures.get(.grazer).hp - roll.slam_harm, g.robots.hp[1]);
    try t.expectEqual(creatures.get(.crab).hp - roll.slam_harm, g.robots.hp[0]);
}

test "a collie breaks off for a stray, drives into it, and the stray goes home" {
    var g = Game.init_plain(&world_mod.overworld);
    const h = g.world.robot_homes[0];
    arena(&g, &.{ h, .{ h[0] + 60, h[1] } }, &.{ .collie, .grazer });
    const lawn = creatures.get(.grazer).lawn.?;
    const shed = creatures.get(.collie).shed.?;
    g.robots.state[1] = .blind;
    g.robots.timer[1] = 600;
    g.robots.pos[1][0] = h[0] + lawn.herd_px + 24;
    g.robots.herd.set_stray(1, true);
    player_at(&g, g.robots.middle(0), 0, 100);
    var fetched = false;
    var bumped = false;
    for (0..shed.ticks) |_| {
        g.sounds = .empty;
        g.step(.empty);
        fetched = fetched or heard(&g, .collie_gallop);
        if (heard(&g, .collie_bump)) {
            bumped = true;
            break;
        }
    }
    if (!(fetched and bumped)) {
        const c = g.robots;
        std.debug.print("collie {any} {t} t{d} p{any}; stray {any} {t} f{} b{}\n", .{
            c.pos[0], c.state[0], c.timer[0], g.player.feet_middle(), c.pos[1], c.state[1],
            fetched,  bumped,
        });
    }
    try t.expect(fetched and bumped);
    try t.expect(!g.robots.herd.is_stray(1));
    try t.expectEqual(creatures.get(.grazer).hp - shed.stray_harm, g.robots.hp[1]);
    try t.expectEqual(creatures.get(.collie).hp - shed.self_harm, g.robots.hp[0]);
}

test "a side hit turns a banger and its next bang fires into its own herd" {
    var g = Game.init_plain(&world_mod.overworld);
    const h = g.world.robot_homes[0];
    arena(&g, &.{ h, .{ h[0] - 44, h[1] } }, &.{ .banger, .grazer });
    g.robots.state[0] = .brace;
    g.robots.timer[0] = 600;
    g.robots.state[1] = .recover;
    g.robots.timer[1] = 60_000;
    const m = g.robots.middle(0);
    player_at(&g, m, 30, 0);
    g.sounds = .empty;
    _ = Hits.hit_robot(&g, 0, 1, 1, g.player.feet_middle(), .clank);
    try t.expect(heard(&g, .banger_turn));
    try t.expectEqual(robots_mod.State.turn, g.robots.state[0]);
    const turn = creatures.get(.banger).blast.?.turn;
    var waited: u32 = 0;
    while (g.robots.state[0] == .turn and waited < 4 * turn) : (waited += 1) g.step(.empty);
    try t.expectEqual(robots_mod.State.brace, g.robots.state[0]);
    g.robots.state[0] = .hiss;
    g.robots.timer[0] = 1;
    const hp = g.robots.hp[1];
    for (0..8) |_| g.step(.empty);
    try t.expect(g.robots.hp[1] < hp);
}

test "a tripod knocked off its stepping legs slips, then topples on the second knock" {
    var g = Game.init_plain(&world_mod.overworld);
    const h = g.world.robot_homes[0];
    arena(&g, &.{h}, &.{.tripod});
    const m = g.robots.middle(0);
    player_at(&g, m, 30, 0);
    const from = g.player.feet_middle();
    g.robots.walked[0] = true;
    g.sounds = .empty;
    _ = Hits.hit_robot(&g, 0, 1, 1, from, .clank);
    try t.expect(heard(&g, .tripod_slip));
    try t.expectEqual(@as(u8, 1), g.robots.tripods.of(0).legs);
    g.robots.walked[0] = true;
    g.sounds = .empty;
    _ = Hits.hit_robot(&g, 0, 1, 1, from, .clank);
    try t.expectEqual(robots_mod.State.flipped, g.robots.state[0]);
    try t.expect(heard(&g, .tripod_slip));
}
