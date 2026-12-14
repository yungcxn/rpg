//! the headless part of the game: simulation, world and control, no window or gpu
// what tests and tools reach, a block a folder in rank order (kb/design/dev.txt game folders)

const std = @import("std");

pub const art_sheet = @import("art/base/sheet.zig");
pub const art_menu_cards = @import("art/menu/cards.zig");
pub const art_mobs = @import("art/mobs.zig");
pub const art_player = @import("art/player.zig");
pub const art_crab = @import("art/mobs/crab.zig");
pub const art_collie = @import("art/mobs/collie.zig");
pub const art_banger = @import("art/mobs/banger.zig");
pub const art_pigeonhole = @import("art/mobs/pigeonhole.zig");
pub const art_tripod = @import("art/mobs/tripod.zig");
pub const art_kite = @import("art/mobs/kite.zig");
pub const art_wolf = @import("art/forms/wolf.zig");
pub const art_cyborg = @import("art/forms/cyborg.zig");
pub const art_vampire = @import("art/forms/vampire.zig");
pub const art_leopard = @import("art/forms/leopard.zig");

pub const Player = @import("Player.zig");
pub const items = @import("items.zig");
pub const catalog = @import("items/catalog.zig");
pub const Inventory = @import("player/Inventory.zig");
pub const player_health = @import("player/health.zig");
pub const Skilltree = @import("Skilltree.zig");
pub const nodes = @import("skilltree/nodes.zig");
pub const cards = @import("cards.zig");
pub const Binder = @import("cards/Binder.zig");

pub const combat = @import("fight/combat.zig");
pub const fight_classes = @import("fight/classes.zig");
pub const fight_hp = @import("fight/hp.zig");

pub const Mobs = @import("entities/Mobs.zig");
pub const mob_kinds = @import("entities/mobs/kinds.zig");
pub const Roll = @import("entities/mobs/Roll.zig");
pub const decoy = @import("entities/mobs/decoy.zig");
pub const mob_specials = @import("entities/mobs/specials.zig");

pub const overworld = @import("overworld.zig");
pub const lighting = @import("world/lighting.zig");
pub const weather = @import("world/weather.zig");
pub const flora = @import("world/flora.zig");
pub const Clouds = @import("world/Clouds.zig");

pub const particles = @import("fx/particles.zig");

pub const controls = @import("input/controls.zig");
pub const pad = @import("input/pad.zig");

pub const sfx = @import("audio/sfx.zig");
pub const recipes = @import("recipes");
pub const ambience = @import("audio/ambience.zig");
pub const speakers = @import("ui/speakers.zig");
pub const kit = @import("audio/kit.zig");

pub const dialogue = @import("ui/dialogue.zig");
pub const reactions = @import("ui/dialogue/reactions.zig");
pub const EntitiesOnlooker = @import("entities/Onlooker.zig");
pub const Talk = @import("ui/dialogue/Talk.zig");
pub const audio_tables = @import("audio/tables.zig");
pub const call_ids = @import("audio/ambience/call_ids.zig");
pub const mob_types = @import("entities/mobs/types.zig");
pub const text = @import("ui/text.zig");
pub const measure = @import("art/base/measure.zig");
pub const motion = @import("ui/motion.zig");
pub const CardsMenu = @import("ui/CardsMenu.zig");

pub const Game = @import("Game.zig");
pub const laps = @import("systems/laps.zig");
pub const systems_world_heart_pieces = @import("systems/world/heart_pieces.zig");

pub const scene = @import("view/scene.zig");
pub const view_camera = @import("view/camera.zig");

pub const Control = @import("dev/Control.zig");
pub const Recorder = @import("dev/Recorder.zig");
pub const give = @import("dev/give.zig");
pub const debug = @import("dev/debug.zig");
pub const Form = @import("player/Form.zig");
pub const fight_forms = @import("fight/forms.zig");
pub const beds = @import("audio/ambience/beds.zig");
pub const overworld_types = @import("overworld/types.zig");
pub const world_ground = @import("world/ground.zig");
pub const grid = @import("world/grid.zig");
pub const lights = @import("view/world/lights.zig");
pub const cyborg = @import("fight/forms/cyborg.zig");
pub const branches = @import("fight/branches.zig");
pub const Grip = @import("player/Grip.zig");
pub const Worn = @import("cards/Worn.zig");
pub const objects = @import("entities/objects.zig");
pub const mob_cues = @import("entities/mobs/cues.zig");
pub const calls = @import("audio/ambience/calls.zig");
pub const Heard = @import("audio/ambience/Heard.zig");
pub const AudioAmbienceWhere = @import("audio/ambience/Where.zig");
pub const map = @import("overworld/map.zig");
pub const SlowSoul = @import("cards/SlowSoul.zig");
pub const Homesick = @import("cards/Homesick.zig");

pub const Band = @import("engine").Band;

test {
    std.testing.refAllDecls(@This());
    _ = @import("art/test_catalog.zig");
}
