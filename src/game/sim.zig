//! the headless part of the game: simulation, world and control, no window or gpu
// what tests and tools reach, a block a folder in rank order (kb/design/dev.txt game folders)

const std = @import("std");

pub const art = @import("art/art.zig");

pub const Player = @import("player/Player.zig");
pub const items = @import("player/items.zig");
pub const health = @import("player/health.zig");
pub const tree = @import("player/tree.zig");
pub const tree_nodes = @import("player/tree/nodes.zig");
pub const cards = @import("player/cards.zig");
pub const card_info = @import("player/cards/info.zig");

pub const combat = @import("fight/combat.zig");

pub const mobs = @import("entities/mobs/Mobs.zig");
pub const mob_rows = @import("entities/mobs/kinds.zig");
pub const Knock = @import("entities/mobs/Roll.zig");
pub const Decoy = @import("entities/mobs/Decoy.zig");
pub const Specials = @import("entities/mobs/Specials.zig");

pub const overworld = @import("world/overworld.zig");
pub const sight = @import("world/overworld/grid.zig").sight;
pub const lighting = @import("world/lighting.zig");
pub const weather = @import("world/weather.zig");
pub const flora = @import("world/flora.zig");
pub const Clouds = @import("world/Clouds.zig");

pub const particles = @import("fx/particles.zig");

pub const controls = @import("input/controls.zig");
pub const pad = @import("input/pad.zig");

pub const sfx = @import("audio/sfx.zig");
pub const ambience = @import("audio/ambience.zig");
pub const speakers = @import("audio/speakers.zig");
pub const kit = @import("audio/kit.zig");

pub const dialogue = @import("ui/dialogue.zig");
pub const text = @import("ui/text.zig");
pub const fit = @import("ui/text/fit.zig");
pub const motion = @import("ui/motion.zig");
pub const CardsMenu = @import("ui/cards_menu.zig");

pub const Game = @import("Game.zig");
pub const laps = @import("Game/laps.zig");

pub const scene = @import("view/scene.zig");

pub const control = @import("dev/control.zig");
pub const Recorder = @import("dev/Recorder.zig");
pub const debug = @import("dev/debug.zig");

pub const Band = @import("engine").Band;

test {
    std.testing.refAllDecls(@This());
}
