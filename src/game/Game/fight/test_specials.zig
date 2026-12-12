//! tests: the mob specialties across the game: sounds, particles and the player's hurt

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const Skilltree = @import("../../Skilltree.zig");
const hits = @import("hits.zig");
const recipes = @import("recipes");
const mob_types = @import("../../entities/mobs/types.zig");
const mob_kinds = @import("../../entities/mobs/kinds.zig");
const test_util = @import("../test_util.zig");
const t = std.testing;

fn heard(g: *const Game, s: recipes.Id) bool {
    return g.sounds.contains(s);
}

test "a grazer skids at its lawn's line, heard, and the player past it stays unhurt" {
    var g = Game.init_plain(&overworld.baked);
    test_util.arena(&g, g.overworld.mob_homes[0..1], &.{.grazer});
    test_util.feet_at(&g, g.mobs.middle(0) + @Vector(2, f32){ 70, 0 });
    var skids: u32 = 0;
    for (0..400) |_| {
        g.sounds = .empty;
        g.step(.empty);
        skids += @intFromBool(heard(&g, .grazer_skid));
    }
    try t.expect(skids >= 2);
    try t.expectEqual(@as(u8, Skilltree.start_health), g.vitals.health);
}

test "a hit that knocks a grazer over its line blinds it: the lost signal sound" {
    var g = Game.init_plain(&overworld.baked);
    const h = g.overworld.mob_homes[0];
    test_util.arena(&g, &.{h}, &.{.grazer});
    const lawn = mob_kinds.table.get(.grazer).lawn.?;
    g.mobs.pos[0][0] += lawn.lone_px - 4;
    g.mobs.state[0] = .open;
    g.mobs.timer[0] = 50;
    const m = g.mobs.middle(0);
    test_util.feet_at(&g, m + @Vector(2, f32){ -30, 0 });
    _ = hits.hit_mob(&g, 0, 1, 1, g.player.feet_middle(), .clank);
    var lost = false;
    for (0..40) |_| {
        g.sounds = .empty;
        g.step(.empty);
        lost = lost or heard(&g, .grazer_lost);
    }
    try t.expect(lost);
}

test "a crab hit on its rim rolls; into the player it hurts more than a clamp; a roll passes it" {
    var g = Game.init_plain(&overworld.baked);
    const h = g.overworld.mob_homes[0];
    test_util.arena(&g, &.{h}, &.{.crab});
    const roll = mob_kinds.table.get(.crab).freewheel.?;
    g.mobs.state[0] = .guard;
    g.mobs.timer[0] = 40;
    g.mobs.face[0] = .{ 0, 1 };
    const m = g.mobs.middle(0);
    test_util.feet_at(&g, m + @Vector(2, f32){ -30, 0 });
    g.sounds = .empty;
    _ = hits.hit_mob(&g, 0, 1, 1, g.player.feet_middle(), .clank);
    try t.expect(heard(&g, .wheel_roll));
    test_util.feet_at(&g, m + @Vector(2, f32){ 60, 0 });
    var hurt_at: ?usize = null;
    for (0..120) |k| {
        g.step(.empty);
        if (g.vitals.health < Skilltree.start_health) {
            hurt_at = k;
            break;
        }
    }
    try t.expect(hurt_at != null);
    try t.expectEqual(@as(u8, Skilltree.start_health - roll.hit_harm), g.vitals.health);
    try t.expectEqual(mob_types.State.recover, g.mobs.state[0]);
    var r = Game.init_plain(&overworld.baked);
    test_util.arena(&r, &.{h}, &.{.crab});
    r.mobs.state[0] = .roll;
    r.mobs.timer[0] = roll.ticks;
    r.mobs.aim[0] = .{ roll.speed, 0 };
    test_util.feet_at(&r, r.mobs.middle(0) + @Vector(2, f32){ 40, 0 });
    r.player.mode = .roll;
    for (0..4) |_| r.step(.empty);
    try t.expectEqual(@as(u8, Skilltree.start_health), r.vitals.health);
}

test "a bowled crab into a grazer: sparks and the slam sound" {
    var g = Game.init_plain(&overworld.baked);
    const h = g.overworld.mob_homes[0];
    test_util.arena(&g, &.{ h, .{ h[0] + 40, h[1] } }, &.{ .crab, .grazer });
    const roll = mob_kinds.table.get(.crab).freewheel.?;
    g.mobs.state[0] = .roll;
    g.mobs.timer[0] = roll.ticks;
    g.mobs.aim[0] = .{ roll.speed, 0 };
    test_util.still(&g, 1);
    test_util.feet_at(&g, g.mobs.middle(0) + @Vector(2, f32){ 0, -200 });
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
}

test "a collie's fetch of a stray is heard: the gallop out, the bump of its drive" {
    var g = Game.init_plain(&overworld.baked);
    const h = g.overworld.mob_homes[0];
    test_util.arena(&g, &.{ h, .{ h[0] + 60, h[1] } }, &.{ .collie, .grazer });
    const lawn = mob_kinds.table.get(.grazer).lawn.?;
    const shed = mob_kinds.table.get(.collie).shed.?;
    g.mobs.state[1] = .blind;
    g.mobs.timer[1] = 600;
    g.mobs.pos[1][0] = h[0] + lawn.herd_px + 24;
    g.mobs.herd.set_stray(1, true);
    test_util.feet_at(&g, g.mobs.middle(0) + @Vector(2, f32){ 0, 100 });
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
        const c = g.mobs;
        std.debug.print("collie {any} {t} t{d} p{any}; stray {any} {t} f{} b{}\n", .{
            c.pos[0], c.state[0], c.timer[0], g.player.feet_middle(), c.pos[1], c.state[1],
            fetched,  bumped,
        });
    }
    try t.expect(fetched and bumped);
}

test "a side hit turns a banger and its next bang fires into its own herd" {
    var g = Game.init_plain(&overworld.baked);
    const h = g.overworld.mob_homes[0];
    test_util.arena(&g, &.{ h, .{ h[0] - 44, h[1] } }, &.{ .banger, .grazer });
    g.mobs.state[0] = .brace;
    g.mobs.timer[0] = 600;
    test_util.still(&g, 1);
    const m = g.mobs.middle(0);
    test_util.feet_at(&g, m + @Vector(2, f32){ 30, 0 });
    g.sounds = .empty;
    _ = hits.hit_mob(&g, 0, 1, 1, g.player.feet_middle(), .clank);
    try t.expect(heard(&g, .banger_turn));
    const turn = mob_kinds.table.get(.banger).blast.?.turn;
    var waited: u32 = 0;
    while (g.mobs.state[0] == .turn and waited < 4 * turn) : (waited += 1) g.step(.empty);
    try t.expectEqual(mob_types.State.brace, g.mobs.state[0]);
    g.mobs.state[0] = .hiss;
    g.mobs.timer[0] = 1;
    const hp = g.mobs.hp[1];
    for (0..8) |_| g.step(.empty);
    try t.expect(g.mobs.hp[1] < hp);
}

test "a tripod's slip is heard on both knocks off its stepping legs, the toppling one too" {
    var g = Game.init_plain(&overworld.baked);
    const h = g.overworld.mob_homes[0];
    test_util.arena(&g, &.{h}, &.{.tripod});
    const m = g.mobs.middle(0);
    test_util.feet_at(&g, m + @Vector(2, f32){ 30, 0 });
    const from = g.player.feet_middle();
    g.mobs.walked[0] = true;
    g.sounds = .empty;
    _ = hits.hit_mob(&g, 0, 1, 1, from, .clank);
    try t.expect(heard(&g, .tripod_slip));
    g.mobs.walked[0] = true;
    g.sounds = .empty;
    _ = hits.hit_mob(&g, 0, 1, 1, from, .clank);
    try t.expect(heard(&g, .tripod_slip));
}
