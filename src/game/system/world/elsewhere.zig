//! he stands somewhere else at once, not walked there: what held to the old place lets go

const Scene = @import("../Scene.zig");

pub fn put(scene: Scene, pos: @Vector(2, i32)) void {
    const player = scene.player;
    player.set_mode(.idle);
    player.trail_len = 0;
    player.place(pos);
    scene.statuses.carried(.player);
    scene.mobs.target_was = null;
    // a rewind never runs through what lies between
    scene.worn.home.forget();
    scene.lamp.* = .{};
}
