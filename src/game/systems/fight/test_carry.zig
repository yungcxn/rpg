//! tests: lifting, carrying and throwing pots

const std = @import("std");
const overworld = @import("../../overworld.zig");
const input_controls = @import("../../input/controls.zig");
const Game = @import("../../Game.zig");
const test_util = @import("../test_util.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");

test "lift a pot: its tile opens; throw it: it flies, shatters, the sound plays" {
    const t = std.testing;
    var game = Game.init_plain();
    const i = test_util.first_object(.pot);
    const spot = overworld.baked.obj_pos[i];
    try t.expect(game.solid[overworld.tile_index(spot)]);
    test_util.face_from_below(&game, spot);
    game.step(test_util.press(.interact));
    try t.expectEqual(@as(?usize, i), game.carry.held);
    try t.expect(!game.solid[overworld.tile_index(spot)] and game.sounds.contains(.lift));
    game.step(.empty);
    game.step(test_util.press(.roll));
    try t.expect(game.player.mode != .roll);
    game.step(.empty);
    game.step(test_util.press(.interact));
    try t.expect(game.carry.held == null and game.carry.shot != null);
    var broke = false;
    for (0..60) |_| {
        game.step(.empty);
        if (game.sounds.contains(.shatter)) broke = true;
    }
    try t.expect(broke and game.carry.shot == null);
}

test "a throw leaves the hands at mouth height and lands as far out as the head height throw" {
    const t = std.testing;
    const carry = @import("../fight/carry.zig");
    var game = Game.init_plain();
    const spot = overworld.baked.obj_pos[test_util.first_object(.pot)];
    test_util.face_from_below(&game, spot);
    game.step(test_util.press(.interact));
    game.step(.empty);
    game.player.dir = .right;
    game.step(test_util.press(.interact));
    const flown_its_first_tick = carry.release_height + carry.throw_lift;
    try t.expectApproxEqAbs(flown_its_first_tick, game.carry.shot.?.z, 0.001);
    const mouth_below_sprite_top = 18.5;
    const ink_middle_in_cell = 10.5;
    const release =
        game.player.feet_middle()[1] - engine_shaders_layout.tile_px - carry.release_height;
    const pot_middle = release + ink_middle_in_cell;
    try t.expectApproxEqAbs(game.player.pos[1] + mouth_below_sprite_top, pot_middle, 1);
    const head_height_throw = airborne_ticks(18, 0.7, carry.throw_gravity);
    const g_ = carry.throw_gravity;
    const mouth = airborne_ticks(carry.release_height, carry.throw_lift, g_);
    try t.expectEqual(head_height_throw, mouth);
}

fn airborne_ticks(z0: f32, vz0: f32, gravity: f32) u32 {
    var ticks: u32 = 0;
    var z = z0;
    var vz = vz0;
    while (z > 0) : (ticks += 1) {
        z += vz;
        vz -= gravity;
    }
    return ticks;
}

test "a lift holds the player still, then the carry walks; a throw plays its frames out" {
    const t = std.testing;
    const PlayerCarry = @import("../../player/Carry.zig");
    var game = Game.init_plain();
    const spot = overworld.baked.obj_pos[test_util.first_object(.pot)];
    test_util.face_from_below(&game, spot);
    game.step(test_util.press(.interact));
    try t.expectEqual(PlayerCarry.lift_ticks - 1, game.carry.hold.lift);
    var walk: input_controls.Actions = .empty;
    walk.insert(.down);
    const still = game.player.pos;
    for (0..PlayerCarry.lift_ticks - 1) |_| game.step(walk);
    try t.expect(game.carry.hold.lift == 0 and game.player.pos[1] == still[1]);
    for (0..4) |_| game.step(walk);
    try t.expect(game.player.pos[1] > still[1] and game.carry.held != null);
    game.step(.empty);
    game.step(test_util.press(.interact));
    try t.expect(game.carry.held == null and game.carry.hold.throw == PlayerCarry.throw_ticks - 1);
    for (0..PlayerCarry.throw_ticks) |_| game.step(.empty);
    try t.expectEqual(0, game.carry.hold.throw);
}
