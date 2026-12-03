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
pub const sfx = @import("sfx.zig");
pub const ambience = @import("ambience.zig");
pub const items = @import("items.zig");
pub const combat = @import("combat.zig");
pub const dialogue = @import("dialogue.zig");
pub const text = @import("text.zig");
pub const ui = @import("ui.zig");
pub const weather = @import("weather.zig");
pub const robots = @import("robots.zig");
pub const particles = @import("particles.zig");
pub const Recorder = @import("Recorder.zig");

test {
    _ = art;
    _ = world;
    _ = input;
    _ = Player;
    _ = Game;
    _ = scene;
    _ = text;
    _ = ui;
    _ = control;
    _ = lighting;
    _ = sfx;
    _ = ambience;
    _ = items;
    _ = combat;
    _ = dialogue;
    _ = weather;
    _ = robots;
    _ = particles;
    _ = Recorder;
}
