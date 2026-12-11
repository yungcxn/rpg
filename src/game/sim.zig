//! the headless part of the game: simulation, world and control, no window or gpu
// FIXME: 31 exports in no order, a reader gets no map of the game from it: sort them by folder
// rank (art, land, mobs, player, fight, audio, Game, view, ui, dev), one block a folder

pub const art = @import("art/art.zig");
pub const world = @import("land/world.zig");
pub const input = @import("player/input.zig");
pub const pad = @import("player/pad.zig");
pub const Player = @import("player/Player.zig");
pub const Game = @import("Game.zig");
pub const scene = @import("view/scene.zig");
pub const control = @import("dev/control.zig");
pub const lighting = @import("land/lighting.zig");
pub const sfx = @import("audio/sfx.zig");
pub const ambience = @import("audio/ambience.zig");
pub const items = @import("player/items.zig");
pub const combat = @import("fight/combat.zig");
pub const dialogue = @import("ui/dialogue.zig");
pub const voice = @import("audio/voice.zig");
pub const text = @import("ui/text.zig");
pub const fit = @import("ui/fit.zig");
pub const ui = @import("ui/ui.zig");
pub const weather = @import("land/weather.zig");
pub const mobs = @import("entities/mobs/Mobs.zig");
pub const sight = @import("land/world/grid.zig").sight;
pub const particles = @import("land/particles.zig");
pub const Recorder = @import("dev/Recorder.zig");
pub const debug = @import("dev/debug.zig");
pub const perf = @import("dev/perf.zig");
pub const flora = @import("land/flora.zig");
pub const kit = @import("audio/kit.zig");
pub const tree = @import("player/tree.zig");
pub const health = @import("player/health.zig");
pub const cards = @import("player/cards.zig");
pub const Drift = @import("land/Drift.zig");

// FIXME: the hand kept list already misses fit, health and cards, the incomplete change a
// list invites: std.testing.refAllDecls(@This()) is one line and never stale
test {
    _ = tree;
    _ = art;
    _ = world;
    _ = input;
    _ = pad;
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
    _ = voice;
    _ = weather;
    _ = mobs;
    _ = sight;
    _ = particles;
    _ = Recorder;
    _ = debug;
    _ = perf;
    _ = flora;
    _ = kit;
    _ = Drift;
}
