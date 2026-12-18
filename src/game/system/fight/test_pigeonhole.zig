//! tests: the pigeonhole in the game: a throw into the open V caught and filed, the post's grip

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const overworld = @import("../../overworld.zig");
const Game = @import("../../Game.zig");
const PlayerGrip = @import("../../player/Grip.zig");
const grip = @import("grip.zig");
const entity_mob_decoy = @import("../../entity/mob/decoy.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const entity_mob_kind = @import("../../entity/mob/kind.zig");
const entity_mob = @import("../../entity/mob.zig");
const world_grid = @import("../../world/grid.zig");
const test_util = @import("../test_util.zig");
const decoy = entity_mob_kind.table.get(.pigeonhole).decoy.?;
const post = entity_mob_kind.table.get(.pigeonhole).attacks[0];

fn winding(game: *Game) void {
    test_util.arena(game, overworld.baked.mob_homes[0..1], &.{.pigeonhole});
    const middle = engine_fixed.to_float(game.mobs.middle(0));
    game.player.place(engine_fixed.from_floats(.{ middle[0] - 8, middle[1] + 24 }));
    game.mobs.face[0] = .{ 0, engine_fixed.one };
    game.mobs.state[0] = .windup;
    game.mobs.pick[0] = 0;
    game.mobs.timer[0] = post.windup;
}

fn throw_at(game: *Game, to: @Vector(2, f32)) void {
    const from = engine_fixed.to_float(game.player.feet_middle());
    const offset = to - from;
    const len = engine_vecmath.len(offset);
    const way = @Vector(2, f32){ offset[0] / len, offset[1] / len };
    const speed = 3.2;
    const vel = @Vector(2, f32){ way[0] * speed, way[1] * speed };
    const pot = test_util.first_object(.pot);
    game.carry.shot = .{
        .obj = pot,
        .pos = game.player.feet_middle(),
        .vel = engine_fixed.from_floats(vel),
        .z = engine_fixed.sub(18),
        .vz = 0,
    };
}

test "a pot thrown into the open V is caught and filed, back turned, the slot grid weak" {
    const t = std.testing;
    var game = Game.init_plain();
    winding(&game);
    throw_at(&game, engine_fixed.to_float(entity_mob_decoy.mouth(&game.mobs, 0, decoy)));
    for (0..12) |_| {
        game.step(.empty);
        if (game.mobs.state[0] == .file) break;
    }
    try t.expectEqual(entity_mob.State.file, game.mobs.state[0]);
    try t.expect(game.carry.shot == null);
    try t.expect(game.mobs.face[0][1] < 0);
    const full = entity_mob_kind.table.get(.pigeonhole).poise;
    try t.expectEqual(full, 1 * 2 * decoy.weak);
    try t.expectEqual(
        entity_mob.Hit.broke,
        game.mobs.hit(0, game.player.feet_middle(), 0, 1),
    );
    for (0..decoy.file) |_| game.step(.empty);
    try t.expect(game.mobs.state[0] != .file);
}

fn posting(game: *Game) void {
    winding(game);
    game.solid = @splat(false);
    game.mobs.state[0] = .lunge;
    game.mobs.timer[0] = post.active;
    test_util.feet_at(game, engine_fixed.to_float(entity_mob_decoy.mouth(&game.mobs, 0, decoy)));
}

test "the post grips the player, shakes it for its harm once, throws it 64 px, lands untouchable" {
    const t = std.testing;
    var game = Game.init_plain();
    posting(&game);
    const health = game.vitals.health;
    game.step(.empty);
    try t.expect(game.grip != null);
    try t.expect(game.player.grip != null);
    try t.expect(game.player.invulnerable());
    var at_throw: engine_fixed.Vec = undefined;
    const throw_tick = PlayerGrip.hoist_ticks + PlayerGrip.shake_ticks;
    while (game.grip) |held| {
        if (held.tick == throw_tick) at_throw = game.player.pos;
        game.step(.empty);
    }
    try t.expectEqual(health - PlayerGrip.harm, game.vitals.health);
    const thrown = engine_fixed.to_float(game.player.pos - at_throw);
    try t.expectApproxEqAbs(0, thrown[0], 0.01);
    try t.expectApproxEqAbs(PlayerGrip.throw_px, thrown[1], 0.01);
    try t.expect(game.player.grip == null and game.player.hop_lift() == 0);
    try t.expect(game.vitals.hurt_cool > 0 and game.vitals.hurt_cool <= PlayerGrip.land_cool);
}

test "a rolling player slips the post; a post knocked out of its hold drops the player" {
    const t = std.testing;
    var game = Game.init_plain();
    posting(&game);
    game.player.set_mode(.roll);
    game.player.mode_ticks = 5;
    game.step(.empty);
    try t.expect(game.grip == null);

    posting(&game);
    game.player.set_mode(.idle);
    game.step(.empty);
    try t.expect(game.grip != null);
    for (0..PlayerGrip.hoist_ticks + 4) |_| game.step(.empty);
    const held = game.player.pos;
    game.mobs.state[0] = .open;
    game.mobs.timer[0] = decoy.jam;
    while (game.grip != null) game.step(.empty);
    try t.expect(@abs(game.player.pos[1] - held[1]) <= engine_fixed.sub(1.01));
}

test "a player standing just inside the post's reach, any side, is gripped by its lunge" {
    const t = std.testing;
    const sides = [_]@Vector(2, f32){
        .{ 1, 0 },           .{ -1, 0 },           .{ 0, 1 },            .{ 0, -1 },
        .{ 0.7071, 0.7071 }, .{ -0.7071, 0.7071 }, .{ 0.7071, -0.7071 }, .{ -0.7071, -0.7071 },
    };
    for (sides) |side| {
        var game = Game.init_plain();
        test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{.pigeonhole});
        game.solid = @splat(false);
        const reach: @Vector(2, f32) = @splat(engine_fixed.float_of(post.reach) - 0.5);
        test_util.feet_at(&game, engine_fixed.to_float(game.mobs.middle(0)) + side * reach);
        game.mobs.state[0] = .chase;
        game.mobs.face[0] = engine_fixed.from_floats(side);
        var ticks: u32 = 0;
        const most = post.windup + post.lock + post.active + 4;
        while (game.grip == null and ticks < most) : (ticks += 1) game.step(.empty);
        t.expect(game.grip != null) catch |err| {
            std.debug.print("not gripped from side {any}\n", .{side});
            return err;
        };
    }
}

test "fuzz: thrown at walls from beside them, the gripped feet never stand in solid" {
    const t = std.testing;
    const tile: f32 = @floatFromInt(@import("engine:shader/layout.zig").tile_px);
    var prng = std.Random.DefaultPrng.init(31);
    const rand = prng.random();
    var cases: u32 = 0;
    while (cases < 200) {
        var game = Game.init_plain();
        const wall = rand.uintLessThan(usize, world_grid.w * world_grid.h);
        if (!game.solid[wall]) continue;
        const wall_at = @Vector(2, f32){
            @as(f32, @floatFromInt(wall % world_grid.w)) * tile + tile / 2,
            @as(f32, @floatFromInt(wall / world_grid.w)) * tile + tile / 2,
        };
        const turn = rand.float(f32) * 2 * std.math.pi;
        const near = tile * (0.6 + rand.float(f32) * 1.5);
        const feet: @Vector(2, f32) = .{
            wall_at[0] - @cos(turn) * near,
            wall_at[1] - @sin(turn) * near,
        };
        test_util.feet_at(&game, feet);
        if (world_grid.Tiles.first_solid_in(&game.solid, game.player.feet()) != null) continue;
        cases += 1;
        test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{.pigeonhole});
        const face = @Vector(2, f32){ @cos(turn), @sin(turn) };
        const middle = engine_fixed.to_float(game.mobs.middle(0));
        const out = engine_fixed.float_of(decoy.mouth_out);
        game.mobs.pos[0] += engine_fixed.from_floats(.{
            feet[0] - face[0] * out - middle[0],
            feet[1] - face[1] * out - middle[1],
        });
        game.mobs.face[0] = engine_fixed.from_floats(face);
        grip.grab(game.make_scene(), 0);
        while (game.grip != null) {
            game.step(.empty);
            try t.expectEqual(
                null,
                world_grid.Tiles.first_solid_in(&game.solid, game.player.feet()),
            );
        }
    }
}
