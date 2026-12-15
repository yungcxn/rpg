//! the headless part of the game: simulation, world and control, no window or gpu
// what tests and tools reach, a block a folder in rank order (kb/design/dev.txt game folders)

const std = @import("std");

pub const art_base_sheet = @import("art/base/sheet.zig");
pub const art_menu_cards = @import("art/menu/cards.zig");
pub const art_mobs = @import("art/mobs.zig");
pub const art_player = @import("art/player.zig");
pub const art_mobs_crab = @import("art/mobs/crab.zig");
pub const art_mobs_collie = @import("art/mobs/collie.zig");
pub const art_mobs_banger = @import("art/mobs/banger.zig");
pub const art_mobs_pigeonhole = @import("art/mobs/pigeonhole.zig");
pub const art_mobs_tripod = @import("art/mobs/tripod.zig");
pub const art_mobs_kite = @import("art/mobs/kite.zig");
pub const art_forms_wolf = @import("art/forms/wolf.zig");
pub const art_forms_cyborg = @import("art/forms/cyborg.zig");
pub const art_forms_vampire = @import("art/forms/vampire.zig");
pub const art_forms_leopard = @import("art/forms/leopard.zig");

pub const Player = @import("Player.zig");
pub const items = @import("items.zig");
pub const items_catalog = @import("items/catalog.zig");
pub const PlayerInventory = @import("player/Inventory.zig");
pub const player_health = @import("player/health.zig");
pub const Skilltree = @import("Skilltree.zig");
pub const skilltree_nodes = @import("skilltree/nodes.zig");
pub const cards = @import("cards.zig");
pub const CardsBinder = @import("cards/Binder.zig");

pub const fight_combat = @import("fight/combat.zig");
pub const fight_classes = @import("fight/classes.zig");
pub const fight_hp = @import("fight/hp.zig");

pub const EntitiesMobs = @import("entities/Mobs.zig");
pub const entities_mobs_kinds = @import("entities/mobs/kinds.zig");
pub const EntitiesMobsRoll = @import("entities/mobs/Roll.zig");
pub const entities_mobs_decoy = @import("entities/mobs/decoy.zig");
pub const entities_mobs_specials = @import("entities/mobs/specials.zig");

pub const overworld = @import("overworld.zig");
pub const world_lighting = @import("world/lighting.zig");
pub const world_weather = @import("world/weather.zig");
pub const world_flora = @import("world/flora.zig");
pub const WorldClouds = @import("world/Clouds.zig");

pub const fx_particles = @import("fx/particles.zig");

pub const input_controls = @import("input/controls.zig");
pub const input_pad = @import("input/pad.zig");

pub const audio_sfx = @import("audio/sfx.zig");
pub const recipes = @import("recipes");
pub const audio_ambience = @import("audio/ambience.zig");
pub const ui_speakers = @import("ui/speakers.zig");
pub const audio_kit = @import("audio/kit.zig");

pub const ui_dialogue = @import("ui/dialogue.zig");
pub const ui_dialogue_reactions = @import("ui/dialogue/reactions.zig");
pub const EntitiesOnlooker = @import("entities/Onlooker.zig");
pub const UiDialogueTalk = @import("ui/dialogue/Talk.zig");
pub const audio_tables = @import("audio/tables.zig");
pub const audio_ambience_call_ids = @import("audio/ambience/call_ids.zig");
pub const entities_mobs_types = @import("entities/mobs/types.zig");
pub const ui_text = @import("ui/text.zig");
pub const art_base_measure = @import("art/base/measure.zig");
pub const ui_motion = @import("ui/motion.zig");
pub const UiCardsMenu = @import("ui/CardsMenu.zig");

pub const Game = @import("Game.zig");
pub const systems_laps = @import("systems/laps.zig");
pub const systems_world_heart_pieces = @import("systems/world/heart_pieces.zig");

pub const view_scene = @import("view/scene.zig");
pub const view_camera = @import("view/camera.zig");

pub const DevControl = @import("dev/Control.zig");
pub const DevRecorder = @import("dev/Recorder.zig");
pub const dev_give = @import("dev/give.zig");
pub const dev_debug = @import("dev/debug.zig");
pub const PlayerForm = @import("player/Form.zig");
pub const fight_forms = @import("fight/forms.zig");
pub const audio_ambience_beds = @import("audio/ambience/beds.zig");
pub const overworld_types = @import("overworld/types.zig");
pub const world_ground = @import("world/ground.zig");
pub const world_grid = @import("world/grid.zig");
pub const view_world_lights = @import("view/world/lights.zig");
pub const fight_forms_cyborg = @import("fight/forms/cyborg.zig");
pub const fight_branches = @import("fight/branches.zig");
pub const PlayerGrip = @import("player/Grip.zig");
pub const CardsWorn = @import("cards/Worn.zig");
pub const entities_objects = @import("entities/objects.zig");
pub const entities_mobs_cues = @import("entities/mobs/cues.zig");
pub const audio_ambience_calls = @import("audio/ambience/calls.zig");
pub const AudioAmbienceHeard = @import("audio/ambience/Heard.zig");
pub const AudioAmbienceWhere = @import("audio/ambience/Where.zig");
pub const overworld_map = @import("overworld/map.zig");
pub const CardsSlowSoul = @import("cards/SlowSoul.zig");
pub const CardsHomesick = @import("cards/Homesick.zig");

test {
    std.testing.refAllDecls(@This());
    _ = @import("art/test_catalog.zig");
}
