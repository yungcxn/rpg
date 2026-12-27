//! a foe an arm holds, drags or takes the breath of: what every arm that grips does alike

const fixed = @import("engine:fixed.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Scene = @import("../Scene.zig");

/// ticks a hold lasts past the tick that renewed it
const held_ticks = 3;

/// a body he can grab, lift or drag; a big one stops the move, each move has its own case there
pub fn light(mobs: *const Mobs, i: usize) bool {
    return mobs.row(i).heft == .small;
}

/// mob i reeling and drawn to `to` (subpixels) by `step` at most this tick, walls stop it; asked
/// again each tick it is held, let go it stands free by itself
pub fn hold(scene: Scene, i: usize, to: @Vector(2, i32), step: i32) void {
    scene.mobs.grab(i, scene.player.feet_middle(), held_ticks);
    // one on its back slides as it lies
    if (!gripped(scene.mobs, i)) return;
    scene.mobs.in_hand.set(i);
    scene.statuses.spin.hangs(.mob(i), held_ticks);
    const way = to - scene.mobs.middle(i);
    const length = @min(fixed.len(way), step);
    scene.mobs.aim[i] = fixed.scale(fixed.unit_or(way, .{ 0, 0 }), length);
}

/// a grab took it and it reels, lies or stands open: else it goes its own way, no hand has it
pub fn gripped(mobs: *const Mobs, i: usize) bool {
    return mobs.reeling(i);
}

/// a grab takes mob i now, false: it is about something no hand stops
pub fn takes(scene: Scene, i: usize) bool {
    hold(scene, i, scene.mobs.middle(i), 0);
    return gripped(scene.mobs, i);
}

/// held it is this near to where the arm has it, or on its way for so many ticks
const arrived = 24 * fixed.one;
pub const strays_most = 12;

/// `hold`, and whether mob i is in the hand: false, let go of it: it is dead, does something of its
/// own or was off for `most` ticks on end (`strays`), a wall between them
pub fn keeps(
    scene: Scene,
    i: usize,
    to: @Vector(2, i32),
    step: i32,
    strays: *u8,
    most: u8,
) bool {
    hold(scene, i, to, step);
    if (!gripped(scene.mobs, i)) return false;
    strays.* = if (fixed.within(scene.mobs.middle(i), to, arrived)) 0 else strays.* + 1;
    return strays.* < most;
}

/// a small one no grab takes: it hangs on a wire, keeps its post or is up in the air (Mobs.stagger)
pub fn slips(mobs: *const Mobs, i: usize) bool {
    return mobs.aloft(i) or mobs.rooted(i);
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

test "a grip takes the braced banger and throws it, never the hissing one" {
    const t = @import("std").testing;
    const Game = @import("../../Game.zig");
    const test_util = @import("../test_util.zig");
    const game_overworld = @import("../../overworld.zig");
    for ([_]bool{ false, true }) |hisses| {
        var game: Game = Game.init();
        test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.banger});
        game.mobs.state[0] = if (hisses) .hiss else .brace;
        game.mobs.timer[0] = 60;
        try t.expect(light(&game.mobs, 0) and !slips(&game.mobs, 0));
        try t.expectEqual(!hisses, takes(game.make_scene(), 0));
        try t.expectEqual(!hisses, game.mobs.hurl(0, .{ fixed.one, 0 }));
    }
}
