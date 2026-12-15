//! the headless part of the game: simulation, world and control, no window or gpu

// what tests and tools reach, a block a folder in rank order (kb/design/code.txt layout)

const std = @import("std");

pub const art_base_sheet = @import("art/base/sheet.zig");
pub const art_menu_card = @import("art/menu/card.zig");
pub const art_mob = @import("art/mob.zig");
pub const art_catalog = @import("art/catalog.zig");

pub const Player = @import("Player.zig");
pub const item = @import("item.zig");
pub const item_catalog = @import("item/catalog.zig");
pub const PlayerInventory = @import("player/Inventory.zig");
pub const player_health = @import("player/health.zig");
pub const Skilltree = @import("Skilltree.zig");
pub const skilltree_node = @import("skilltree/node.zig");
pub const card = @import("card.zig");
pub const CardBinder = @import("card/Binder.zig");

pub const fight_combat = @import("fight/combat.zig");
pub const fight_class = @import("fight/class.zig");
pub const fight_hp = @import("fight/hp.zig");

pub const EntityMobs = @import("entity/Mobs.zig");
pub const entity_mob_kind = @import("entity/mob/kind.zig");
pub const EntityMobRoll = @import("entity/mob/Roll.zig");
pub const entity_mob_decoy = @import("entity/mob/decoy.zig");
pub const entity_mob_special = @import("entity/mob/special.zig");

pub const overworld = @import("overworld.zig");
pub const world_lighting = @import("world/lighting.zig");
pub const world_weather = @import("world/weather.zig");
pub const world_flora = @import("world/flora.zig");
pub const WorldClouds = @import("world/Clouds.zig");

pub const fx_particle = @import("fx/particle.zig");

pub const input_control = @import("input/control.zig");
pub const input_pad = @import("input/pad.zig");

pub const audio_sfx = @import("audio/sfx.zig");
pub const recipe = @import("recipe");
pub const world_ambience = @import("world/ambience.zig");
pub const ui_speaker = @import("ui/speaker.zig");
pub const audio_kit = @import("audio/kit.zig");

pub const ui_dialogue = @import("ui/dialogue.zig");
pub const ui_dialogue_reaction = @import("ui/dialogue/reaction.zig");
pub const EntityOnlooker = @import("entity/Onlooker.zig");
pub const UiDialogueTalk = @import("ui/dialogue/Talk.zig");
pub const world_ambience_table = @import("world/ambience/table.zig");
pub const world_ambience_call_id = @import("world/ambience/call_id.zig");
pub const entity_mob = @import("entity/mob.zig");
pub const ui_text = @import("ui/text.zig");
pub const art_base_measure = @import("art/base/measure.zig");
pub const ui_motion = @import("ui/motion.zig");
pub const UiCardsMenu = @import("ui/CardsMenu.zig");

pub const Game = @import("Game.zig");
pub const system_lap = @import("system/lap.zig");
pub const system_world_heart_piece = @import("system/world/heart_piece.zig");

pub const view_scene = @import("view/scene.zig");
pub const view_camera = @import("view/camera.zig");

pub const DevControl = @import("dev/Control.zig");
pub const DevRecorder = @import("dev/Recorder.zig");
pub const dev_give = @import("dev/give.zig");
pub const dev_debug = @import("dev/debug.zig");
pub const PlayerForm = @import("player/Form.zig");
pub const fight_form = @import("fight/form.zig");
pub const world_ambience_bed = @import("world/ambience/bed.zig");
pub const overworld_baked = @import("overworld/baked.zig");
pub const world_ground = @import("world/ground.zig");
pub const world_grid = @import("world/grid.zig");
pub const view_world_light = @import("view/world/light.zig");
pub const fight_form_cyborg = @import("fight/form/cyborg.zig");
pub const fight_branch = @import("fight/branch.zig");
pub const PlayerGrip = @import("player/Grip.zig");
pub const CardWorn = @import("card/Worn.zig");
pub const entity_object = @import("entity/object.zig");
pub const entity_mob_cue = @import("entity/mob/cue.zig");
pub const world_ambience_call = @import("world/ambience/call.zig");
pub const WorldAmbienceHeard = @import("world/ambience/Heard.zig");
pub const WorldAmbienceWhere = @import("world/ambience/Where.zig");
pub const overworld_map = @import("overworld/map.zig");
pub const CardSlowSoul = @import("card/SlowSoul.zig");
pub const CardHomesick = @import("card/Homesick.zig");

test {
    std.testing.refAllDecls(@This());
    _ = @import("art/test_catalog.zig");
}
