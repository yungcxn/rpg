//! a foe an arm holds, drags or takes the breath of: what every arm that grips does alike

const fixed = @import("engine:fixed.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Scene = @import("../Scene.zig");

/// ticks a hold lasts past the tick that renewed it
const held_ticks = 3;

/// a body he can grab, lift or drag: every small one and the crab, broad but all legs; a big one
/// stops the move, each move has its own case there
pub fn light(mobs: *const Mobs, i: usize) bool {
    return mobs.row(i).heft == .small or mobs.kind[i] == .crab;
}

/// mob i reeling and drawn to `to` (subpixels) by `step` at most this tick, walls stop it; asked
/// again each tick it is held, let go it stands free by itself
pub fn hold(scene: Scene, i: usize, to: @Vector(2, i32), step: i32) void {
    scene.mobs.grab(i, scene.player.feet_middle(), held_ticks);
    // one on its back slides as it lies
    const state = scene.mobs.state[i];
    if (state != .stagger and state != .flipped and state != .open) return;
    const way = to - scene.mobs.middle(i);
    const length = @min(fixed.len(way), step);
    scene.mobs.aim[i] = fixed.scale(fixed.unit_or(way, .{ 0, 0 }), length);
}

/// no attack of mob i starts for `ticks`, a lifted one is dropped (entity/Status/Breath.zig)
pub fn wind(scene: Scene, i: usize, ticks: u16) void {
    scene.statuses.breath.take(.mob(i), ticks);
}

// whether mob i lifts its weapon right now: a counter's moment
pub fn lifts_weapon(mobs: *const Mobs, i: usize) bool {
    return mobs.state[i] == .windup;
}

test "a held crab comes to the point, a foe without breath starts no blow and drops a lifted one" {
    const t = @import("std").testing;
    const Game = @import("../../Game.zig");
    const test_util = @import("../test_util.zig");
    var game: Game = Game.init();
    const i: usize = 0;
    _ = test_util.mob_target(&game, 20);
    const scene = game.make_scene();
    game.mobs.state[i] = .windup;
    game.mobs.timer[i] = 5;
    try t.expect(lifts_weapon(&game.mobs, i));
    wind(scene, i, 60);
    for (0..60) |_| {
        game.step(.empty);
        try t.expect(game.mobs.state[i] != .windup and game.mobs.state[i] != .lunge);
    }
    const to = game.mobs.middle(i) + fixed.from_px(.{ 6, 0 });
    const before = fixed.len(to - game.mobs.middle(i));
    for (0..12) |_| {
        hold(game.make_scene(), i, to, fixed.one);
        game.step(.empty);
    }
    try t.expect(fixed.len(to - game.mobs.middle(i)) < @divTrunc(before, 2));
}
