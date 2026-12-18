//! what every weapon system's hook reads: the scene, the bodies knocked flying, the class held

const Scene = @import("../Scene.zig");
const Knocks = @import("Knocks.zig");
const fight_combat = @import("../../fight/combat.zig");
const Context = @This();

scene: Scene,
knocks: *Knocks,
// the player's fighter, worked out once for all the hooks of a step
held: fight_combat.Weapon,

pub fn of(scene: Scene, knocks: *Knocks) Context {
    return .{ .scene = scene, .knocks = knocks, .held = scene.player.fighter() };
}
