//! the headless part of the game: simulation, world and control, no window or gpu

// what tests and tools reach, a block a folder in rank order (kb/design/code.txt layout)

// QUESTION: is this used in src/game? must it be here? provide alternatives

const std = @import("std");

pub const base_sheet = @import("art/base/sheet.zig");
pub const menu_card = @import("art/menu/card.zig");
pub const art_mob = @import("art/mob.zig");
pub const art_catalog = @import("art/catalog.zig");

pub const Player = @import("Player.zig");
pub const item = @import("item.zig");
pub const item_catalog = @import("item/catalog.zig");
pub const Inventory = @import("player/Inventory.zig");
pub const health = @import("player/health.zig");
pub const Skilltree = @import("Skilltree.zig");
pub const node = @import("skilltree/node.zig");
pub const card = @import("card.zig");
pub const Binder = @import("card/Binder.zig");

pub const combat = @import("fight/combat.zig");
pub const Edge = @import("fight/Edge.zig");
pub const class = @import("fight/class.zig");
pub const hp = @import("fight/hp.zig");

pub const Mobs = @import("entity/Mobs.zig");
pub const mob_kind = @import("entity/mob/kind.zig");
pub const Roll = @import("entity/mob/Roll.zig");
pub const decoy = @import("entity/mob/decoy.zig");
pub const entity_mob_special = @import("entity/mob/special.zig");

pub const overworld = @import("overworld.zig");
pub const lighting = @import("world/lighting.zig");
pub const weather = @import("world/weather.zig");
pub const world_flora = @import("world/flora.zig");
pub const Clouds = @import("world/Clouds.zig");

pub const input_control = @import("input/control.zig");
pub const pad = @import("input/pad.zig");

pub const audio_sfx = @import("audio/sfx.zig");
pub const recipe = @import("recipe");
pub const ambience = @import("world/ambience.zig");
pub const speaker = @import("ui/speaker.zig");
pub const Kit = @import("audio/Kit.zig");

pub const dialogue = @import("ui/dialogue.zig");
pub const reaction = @import("ui/dialogue/reaction.zig");
pub const Onlooker = @import("entity/Onlooker.zig");
pub const Talk = @import("ui/dialogue/Talk.zig");
pub const table = @import("world/ambience/table.zig");
pub const call_id = @import("world/ambience/call_id.zig");
pub const entity_mob = @import("entity/mob.zig");
pub const ui_text = @import("ui/text.zig");
pub const measure = @import("art/base/measure.zig");
pub const motion = @import("ui/motion.zig");
pub const CardsMenu = @import("ui/CardsMenu.zig");

pub const Game = @import("Game.zig");
pub const lap = @import("system/lap.zig");
pub const heart_piece = @import("system/world/heart_piece.zig");

pub const view_scene = @import("view/scene.zig");
pub const camera = @import("view/camera.zig");

pub const Control = @import("dev/Control.zig");
pub const Recorder = @import("dev/Recorder.zig");
pub const give = @import("dev/give.zig");
pub const debug = @import("dev/debug.zig");
pub const Form = @import("player/Form.zig");
pub const fight_form = @import("fight/form.zig");
pub const ambience_bed = @import("world/ambience/bed.zig");
pub const baked = @import("overworld/baked.zig");
pub const world_ground = @import("world/ground.zig");
pub const world_grid = @import("world/grid.zig");
pub const light = @import("view/world/light.zig");
pub const arm_band = @import("art/form/cyborg/arm_band.zig");
pub const fight_form_cyborg = @import("fight/form/cyborg.zig");
pub const load = @import("fight/form/cyborg/load.zig");
pub const fight_form_pirate = @import("fight/form/pirate.zig");
pub const fight_form_wolf = @import("fight/form/wolf.zig");
pub const FightFormWolfChange = @import("fight/form/wolf/Change.zig");
pub const WolfStand = @import("fight/form/wolf/Stand.zig");
pub const weapon_set = @import("fight/form/vampire/weapon_set.zig");
pub const branch = @import("fight/branch.zig");
pub const Grip = @import("player/Grip.zig");
pub const Worn = @import("card/Worn.zig");
pub const entity_object = @import("entity/object.zig");
pub const cue = @import("entity/mob/cue.zig");
pub const ambience_call = @import("world/ambience/call.zig");
pub const Heard = @import("world/ambience/Heard.zig");
pub const Where = @import("world/ambience/Where.zig");
pub const map = @import("overworld/map.zig");
pub const Source = @import("overworld/Source.zig");
pub const shrink = @import("overworld/shrink.zig");
pub const SlowSoul = @import("card/SlowSoul.zig");
pub const Homesick = @import("card/Homesick.zig");

test {
    std.testing.refAllDecls(@This());
    _ = @import("art/test_catalog.zig");
    _ = @import("art/test_land.zig");
}
