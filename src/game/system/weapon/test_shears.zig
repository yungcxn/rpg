//! tests: Shears: the second snip, back hits, grip, the run through

const EntityDummy = @import("../../entity/Dummy.zig");
const EntityStatus = @import("../../entity/Status.zig");
const Game = @import("../../Game.zig");
const entity_mob = @import("../../entity/mob.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_class = @import("../../fight/class.zig");
const fight_weapon_shears = @import("../../fight/weapon/shears.zig");
const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const test_util = @import("../test_util.zig");
const overworld = @import("../../overworld.zig");

const t = std.testing;

fn shears_at(game: *Game, dx: f32, mob_faces: @Vector(2, f32)) void {
    _ = test_util.mob_target(game, dx);
    game.player.weapon = .shears;
    game.mobs.hp[0] = 2000;
    game.mobs.face[0] = engine_fixed.from_floats(mob_faces);
}

fn swing(game: *Game, key: @import("../../input/control.zig").Action, ticks: usize) void {
    game.step(test_util.press(key));
    for (0..ticks) |_| game.step(.empty);
}

test "shears: a snip cuts twice, one blade then the other" {
    var game = Game.init_plain();
    shears_at(&game, 18, .{ -1, 0 });
    swing(&game, .attack, 40);
    const first = fight_class.spec(.shears, .light1).damage;
    try t.expect(fight_weapon_shears.second(first) < first);
    try t.expectEqual(2000 - first - fight_weapon_shears.second(first), game.mobs.hp[0]);
}

test "shears: a blow into a mob's back cuts twice as deep, its front as plain" {
    var front = Game.init_plain();
    shears_at(&front, 18, .{ -1, 0 });
    var back = Game.init_plain();
    shears_at(&back, 18, .{ 1, 0 });
    swing(&front, .attack, 40);
    swing(&back, .attack, 40);
    try t.expectEqual(2 * (2000 - front.mobs.hp[0]), 2000 - back.mobs.hp[0]);
}

// a crab chipped by a snip tucks its shell on the snap's blow: the grip pulls it out
test "shears: the scissor snap grips a mob: it stands still for the grip" {
    const kinds = [_]entity_mob.Kind{ .grazer, .crab };
    for (kinds) |kind| for ([_]entity_mob.State{ .chase, .recover }) |state| {
        var game = Game.init_plain();
        game.mobs.kind[0] = kind;
        shears_at(&game, 18, .{ -1, 0 });
        game.mobs.poise[0] = game.mobs.row(0).poise - 1;
        game.mobs.poise_rest[0] = game.mobs.row(0).rest;
        game.mobs.state[0] = state;
        const spec = fight_class.spec(.shears, .heavy);
        game.step(test_util.press(.heavy));
        var caught: usize = 0;
        for (0..spec.total()) |k| {
            game.step(.empty);
            if (game.mobs.hp[0] < 2000) {
                caught = k;
                break;
            }
        }
        try t.expect(caught > 0);
        const at = engine_fixed.to_float(game.mobs.middle(0));
        for (0..fight_weapon_shears.grip_ticks - 1) |_| {
            game.step(.empty);
            try t.expect(game.mobs.state[0] == .stagger or game.mobs.open(0));
        }
        try t.expectEqual(at, engine_fixed.to_float(game.mobs.middle(0)));
    };
}

// holds the heavy key into the charged heavy, then steps to the end of the run's active part
fn charged_run(game: *Game) void {
    for (0..fight_combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
    const spec = fight_class.spec(.shears, .charged);
    game.step(.empty);
    while (game.player.move == .charged and game.player.mode_ticks <= spec.windup + spec.active)
        game.step(.empty);
}

// px the player's back edge ended past mob 0's far edge, run toward the right
fn beyond(game: *const Game) i32 {
    const feet = game.player.feet();
    const body = game.mobs.body_of(0);
    return feet[0] - (body[0] + body[2]);
}

test "shears: the run through ends just past the mob ahead, however wide, and turns round" {
    for ([_]entity_mob.Kind{ .grazer, .crab }) |kind| {
        var game = Game.init_plain();
        game.mobs.kind[0] = kind;
        shears_at(&game, 30, .{ -1, 0 });
        charged_run(&game);
        try t.expect(@abs(beyond(&game) - fight_weapon_shears.run_past) <= 1);
        try t.expectEqual(.left, game.player.dir);
        try t.expect(game.mobs.hp[0] < 2000);
    }
}

test "shears: the run through takes the dummy like a mob: past it, turned round, struck" {
    var game = Game.init_plain();
    game.mobs.n = 0;
    game.player.weapon = .shears;
    const body = EntityDummy.body(overworld.baked.dummy);
    const start = engine_fixed.Vec{ body[0] - 30, body[1] + body[3] - 4 };
    test_util.feet_at(&game, @floatFromInt(start));
    game.player.dir = .right;
    charged_run(&game);
    const feet = game.player.feet();
    try t.expect(@abs(feet[0] - (body[0] + body[2]) - fight_weapon_shears.run_past) <= 1);
    try t.expectEqual(.left, game.player.dir);
    try t.expect(game.dummy.hits >= 1);
    const dummy_foot = overworld.baked.dummy + EntityDummy.foot_tile;
    try t.expect(game.solid[overworld.tile_index(dummy_foot)]);
}

test "shears: with no mob in reach the run through is a plain dash, no turn" {
    var game = Game.init_plain();
    shears_at(&game, 30, .{ -1, 0 });
    game.mobs.n = 0;
    const start_x = game.player.pos[0];
    charged_run(&game);
    const ran = game.player.pos[0] - start_x;
    const active = fight_class.spec(.shears, .charged).active;
    try t.expectEqual(fight_weapon_shears.dash_speed * active, ran);
    try t.expectEqual(.right, game.player.dir);
}

test "shears: with Snap shut a back cut stuns the mob, lamp out; a front cut or level 1 none" {
    const levels = [_]u2{ 3, 3, 1 };
    const faces = [_]@Vector(2, f32){ .{ 1, 0 }, .{ -1, 0 }, .{ 1, 0 } };
    const stuns = [_]bool{ true, false, false };
    for (levels, faces, stuns) |level, face, want| {
        var game = Game.init_plain();
        shears_at(&game, 18, face);
        game.skilltree.set_blade_level(.shears, level);
        game.step(test_util.press(.attack));
        var stunned = false;
        var heard = false;
        for (0..14) |_| {
            game.step(.empty);
            stunned = stunned or game.statuses.is_stunned(EntityStatus.Carrier.mob(0));
            heard = heard or game.sounds.contains(.shears_stun);
        }
        try t.expectEqual(want, stunned);
        try t.expectEqual(want, heard);
    }
}
