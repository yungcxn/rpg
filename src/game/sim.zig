// the headless part of the game: simulation, world and control protocol, no window or gpu.
// the game binary and the scenario tests in `tests/` both build on this.
pub const art = @import("art.zig");
pub const world = @import("world.zig");
pub const input = @import("input.zig");
pub const Player = @import("Player.zig");
pub const Game = @import("Game.zig");
pub const scene = @import("scene.zig");
pub const control = @import("control.zig");
pub const lighting = @import("lighting.zig");

test {
    _ = art;
    _ = world;
    _ = input;
    _ = Player;
    _ = Game;
    _ = scene;
    _ = control;
    _ = lighting;
}
