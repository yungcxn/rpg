//! tests: lifting, carrying and throwing pots

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const controls = @import("../../input/controls.zig");
const Game = @import("../../Game.zig");
const test_util = @import("../test_util.zig");
const engine = @import("engine");

test "lift a pot: its tile opens; throw it: it flies, shatters, the sound plays" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const i = test_util.first_object(&g, .pot);
    const p = g.overworld.obj_pos[i];
    try t.expect(g.solid[overworld.tile_index(p)]);
    test_util.face_from_below(&g, p);
    g.step(test_util.press(.interact));
    try t.expectEqual(@as(?usize, i), g.carry.held);
    try t.expect(!g.solid[overworld.tile_index(p)] and g.sounds.contains(.lift));
    g.step(.empty);
    g.step(test_util.press(.roll));
    try t.expect(g.player.mode != .roll);
    g.step(.empty);
    g.step(test_util.press(.interact));
    try t.expect(g.carry.held == null and g.carry.shot != null);
    var broke = false;
    for (0..60) |_| {
        g.step(.empty);
        if (g.sounds.contains(.shatter)) broke = true;
    }
    try t.expect(broke and g.carry.shot == null);
}

test "a throw leaves the hands at mouth height and lands as far out as the head height throw" {
    const t = std.testing;
    const Carry = @import("../fight/carry.zig");
    var g = Game.init_plain(&overworld.baked);
    const p = g.overworld.obj_pos[test_util.first_object(&g, .pot)];
    test_util.face_from_below(&g, p);
    g.step(test_util.press(.interact));
    g.step(.empty);
    g.player.dir = .right;
    g.step(test_util.press(.interact));
    const flown_its_first_tick = Carry.release_height + Carry.throw_lift;
    try t.expectApproxEqAbs(flown_its_first_tick, g.carry.shot.?.z, 0.001);
    const mouth_below_sprite_top = 18.5;
    const ink_middle_in_cell = 10.5;
    const release = g.player.feet_middle()[1] - engine.layout.tile_px - Carry.release_height;
    const pot_middle = release + ink_middle_in_cell;
    try t.expectApproxEqAbs(g.player.pos[1] + mouth_below_sprite_top, pot_middle, 1);
    const head_height_throw = airborne_ticks(18, 0.7, Carry.throw_gravity);
    const g_ = Carry.throw_gravity;
    const mouth = airborne_ticks(Carry.release_height, Carry.throw_lift, g_);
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
    const Carry = @import("../fight/carry.zig");
    var g = Game.init_plain(&overworld.baked);
    const p = g.overworld.obj_pos[test_util.first_object(&g, .pot)];
    test_util.face_from_below(&g, p);
    g.step(test_util.press(.interact));
    try t.expectEqual(Carry.lift_ticks - 1, g.carry.hold.lift);
    var walk: controls.Actions = .empty;
    walk.insert(.down);
    const still = g.player.pos;
    for (0..Carry.lift_ticks - 1) |_| g.step(walk);
    try t.expect(g.carry.hold.lift == 0 and g.player.pos[1] == still[1]);
    for (0..4) |_| g.step(walk);
    try t.expect(g.player.pos[1] > still[1] and g.carry.held != null);
    g.step(.empty);
    g.step(test_util.press(.interact));
    try t.expect(g.carry.held == null and g.carry.hold.throw == Carry.throw_ticks - 1);
    for (0..Carry.throw_ticks) |_| g.step(.empty);
    try t.expectEqual(0, g.carry.hold.throw);
}
