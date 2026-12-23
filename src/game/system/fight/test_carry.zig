//! tests: lifting, carrying and throwing pots

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../overworld.zig");
const input_control = @import("../../input/control.zig");
const Game = @import("../../Game.zig");
const test_util = @import("../test_util.zig");
const layout = @import("engine:shader/layout.zig");

test "lift a pot: its tile opens; throw it: it flies, shatters, the sound plays" {
    const t = std.testing;
    var game = Game.init_plain();
    const i = test_util.first_object(.pot);
    const spot = game_overworld.built.obj_pos[i];
    try t.expect(game.solid.isSet(game_overworld.tile_index(spot)));
    test_util.face_from_below(&game, spot);
    game.step(test_util.press(.interact));
    try t.expectEqual(@as(?u16, i), game.carry.held);
    try t.expect(!game.solid.isSet(game_overworld.tile_index(spot)));
    try t.expect(game.sounds.contains(.lift));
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
    const fight_carry = @import("carry.zig");
    var game = Game.init_plain();
    const spot = game_overworld.built.obj_pos[test_util.first_object(.pot)];
    test_util.face_from_below(&game, spot);
    game.step(test_util.press(.interact));
    game.step(.empty);
    game.player.dir = .right;
    game.step(test_util.press(.interact));
    const flown_its_first_tick = fight_carry.release_height + fight_carry.throw_lift;
    try t.expectEqual(flown_its_first_tick, game.carry.shot.?.z);
    const mouth_below_sprite_top = 18.5;
    const ink_middle_in_cell = 10.5;
    const release_px = @as(f32, fight_carry.release_height) / fixed.one;
    const feet_y = fixed.float_of(game.player.feet_middle()[1]);
    const release = feet_y - layout.tile_px - release_px;
    const pot_middle = release + ink_middle_in_cell;
    const mouth_y = fixed.to_float(game.player.pos)[1] + mouth_below_sprite_top;
    try t.expectApproxEqAbs(mouth_y, pot_middle, 1);
    const head_height_throw =
        airborne_ticks(fixed.sub(18), fixed.sub(0.7), fight_carry.throw_gravity);
    const g_ = fight_carry.throw_gravity;
    const mouth = airborne_ticks(fight_carry.release_height, fight_carry.throw_lift, g_);
    try t.expectEqual(head_height_throw, mouth);
}

fn airborne_ticks(z0: i32, vz0: i32, gravity: i32) u32 {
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
    const Carry = @import("../../player/Carry.zig");
    var game = Game.init_plain();
    const spot = game_overworld.built.obj_pos[test_util.first_object(.pot)];
    test_util.face_from_below(&game, spot);
    game.step(test_util.press(.interact));
    try t.expectEqual(Carry.lift_ticks - 1, game.carry.hold.lift);
    var walk: input_control.Actions = .empty;
    walk.insert(.down);
    const still = game.player.pos;
    for (0..Carry.lift_ticks - 1) |_| game.step(walk);
    try t.expect(game.carry.hold.lift == 0 and game.player.pos[1] == still[1]);
    for (0..4) |_| game.step(walk);
    try t.expect(game.player.pos[1] > still[1] and game.carry.held != null);
    game.step(.empty);
    game.step(test_util.press(.interact));
    try t.expect(game.carry.held == null and game.carry.hold.throw == Carry.throw_ticks - 1);
    for (0..Carry.throw_ticks) |_| game.step(.empty);
    try t.expectEqual(0, game.carry.hold.throw);
}
