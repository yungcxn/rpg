//! the whole game state of one run: player, world, mobs, menus and the tick that steps them

const std = @import("std");
const engine_vecmath = @import("engine:vecmath.zig");
const systems_fight_shots = @import("systems/fight/shots.zig");
const overworld = @import("overworld.zig");
const Player = @import("Player.zig");
const player_pace = @import("player/pace.zig");
const input_controls = @import("input/controls.zig");
const input_pad = @import("input/pad.zig");
const world_lighting = @import("world/lighting.zig");
const items_catalog = @import("items/catalog.zig");
const PlayerInventory = @import("player/Inventory.zig");
const world_ambience = @import("world/ambience.zig");
const world_weather = @import("world/weather.zig");
const EntitiesMobs = @import("entities/Mobs.zig");
const fight_combat = @import("fight/combat.zig");
const fight_classes = @import("fight/classes.zig");
const fx_particles = @import("fx/particles.zig");
const world_air = @import("world/air.zig");
const entities_mobs_tripod = @import("entities/mobs/tripod.zig");
const ui_motion = @import("ui/motion.zig");
const Skilltree = @import("Skilltree.zig");
const player_health = @import("player/health.zig");
const PlayerSwing = @import("player/Swing.zig");
const PlayerSteps = @import("player/Steps.zig");
const PlayerCarry = @import("player/Carry.zig");
const systems_laps = @import("systems/laps.zig");
const CardsBinder = @import("cards/Binder.zig");
const WorldClouds = @import("world/Clouds.zig");
const CardsWorn = @import("cards/Worn.zig");
const systems_cards_worn = @import("systems/cards/worn.zig");

const Game = @This();
const UiWindows = @import("ui/Windows.zig");
const EntitiesProgress = @import("entities/Progress.zig");
const FxJuice = @import("fx/Juice.zig");
const systems_world_interact = @import("systems/world/interact.zig");
const systems_world_onlooker = @import("systems/world/onlooker.zig");
const systems_player_sounds = @import("systems/player/sounds.zig");
const systems_world_listener = @import("systems/world/listener.zig");
const systems_menus = @import("systems/menus.zig");
const systems_weapons = @import("systems/weapons.zig");
const systems_forms_vampire_change = @import("systems/forms/vampire_change.zig");
const systems_forms_leopard = @import("systems/forms/leopard.zig");
const systems_forms_cyborg = @import("systems/forms/cyborg.zig");
const systems_fight_hits = @import("systems/fight/hits.zig");
const SystemsScene = @import("systems/Scene.zig");
const systems_fight_hurt = @import("systems/fight/hurt.zig");
const systems_fx_particles = @import("systems/fx/particles.zig");
const systems_fx_particle_sounds = @import("systems/fx/particle_sounds.zig");
const systems_fight_carry = @import("systems/fight/carry.zig");
const PlayerGrip = @import("player/Grip.zig");
const systems_world_heart_pieces = @import("systems/world/heart_pieces.zig");
const systems_fight_mob_turn = @import("systems/fight/mob_turn.zig");
const ItemsUses = @import("items/Uses.zig");
const systems_world_uses = @import("systems/world/uses.zig");
const EntitiesStatus = @import("entities/Status.zig");
const EntitiesShots = @import("entities/Shots.zig");
const systems_world_clouds = @import("systems/world/clouds.zig");
const SystemsWeaponsGlowy = @import("systems/weapons/Glowy.zig");
const UiDialogueTalk = @import("ui/dialogue/Talk.zig");
const ui_hint = @import("ui/hint.zig");
const ui_dialogue = @import("ui/dialogue.zig");
const Sounds = @import("engine:audio/Sounds.zig").Sounds(recipes.Id);
const FxRing = @import("fx/Ring.zig");
const WorldAmbienceHush = @import("world/ambience/Hush.zig");
const EntitiesDummy = @import("entities/Dummy.zig");
const EntitiesOnlooker = @import("entities/Onlooker.zig");
const art_player = @import("art/player.zig");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const recipes = @import("recipes");
const items = @import("items.zig");
const world_grid = @import("world/grid.zig");
const FightEdge = @import("fight/Edge.zig");
const WorldAmbienceHeard = @import("world/ambience/Heard.zig");
const world_ambience_beds = @import("world/ambience/beds.zig");
const WorldAmbienceWhere = @import("world/ambience/Where.zig");
const player_look = @import("player/look.zig");

const soak_per_tick = 1.0 / 600.0;
const dry_per_tick = 1.0 / (2.0 * world_lighting.ticks_per_hour);
const echo_ticks = 24;
pub const echo_gain = 101;
const echo_pitch = -15;
const hop_height = 24;

comptime {
    const follow = entities_mobs_tripod.beam.follow;
    const slowest_roll = @min(player_pace.roll_speed, fight_combat.heavy_roll.speed);
    if (!(follow > player_pace.run_speed and follow < slowest_roll))
        @compileError("the beam must outrun a run and lose every roll");
}
const roll_kick_ticks = 4;

solid: world_grid.Tiles.Solid,
tick: u32 = 0,
day_tick: u32 = world_lighting.start_hour * world_lighting.ticks_per_hour,
day: u32 = 0,
weather_forced: ?world_weather.State = null,

player: Player,
vitals: player_health.Vitals = .{},
prev: input_controls.Actions = .empty,
inventory: PlayerInventory = .{},
skilltree: Skilltree = .{},
cards: CardsBinder = .{},
worn: CardsWorn = .{},
progress: EntitiesProgress = .{},

carry: PlayerCarry = .{},
grip: ?PlayerGrip = null,
steps: PlayerSteps = .{},

blade_was_out: bool = false,
swing: PlayerSwing = .{},
edge: FightEdge = .{},
juice: FxJuice = .{},
// a combat press tapped while the hit stop froze the hands: it goes in as the stop ends
stop_press: fight_combat.Press = .none,
statuses: EntitiesStatus = .{},
uses: ItemsUses = .{},

shots: EntitiesShots = .{},
runs: systems_weapons.Runs = .{},
ring: FxRing = .{},
hush: WorldAmbienceHush = .{},

mobs: EntitiesMobs = .{},
dummy: EntitiesDummy = .{},
princess: EntitiesOnlooker = .{},
parts: fx_particles.Pool = .{},
clouds: WorldClouds = .{},

windows: UiWindows = .{},
ui: ui_motion.State = .{},
talk: ?UiDialogueTalk = null,
// the one line hint under the pickup toast: what a new hand thing does, or why the morph key
// did nothing; the teaching ones show once
hint: ui_hint.Hint = .ring,
hint_t: u8 = ui_motion.toast_ticks,
taught: std.EnumSet(ui_hint.Hint) = .empty,

sounds: Sounds = .empty,
beds: world_ambience_beds.Levels = .initFill(.{}),
room: EngineAudioMixer.Room = .{},
calls: WorldAmbienceHeard.Calls = .{},

/// what the menus act on this tick
pub fn menu_context(self: *Game) systems_menus.Context {
    return .{
        .windows = &self.windows,
        .ui = &self.ui,
        .prev = &self.prev,
        .skilltree = &self.skilltree,
        .cards = &self.cards,
        .inventory = &self.inventory,
        .player = &self.player,
        .vitals = &self.vitals,
        .sounds = &self.sounds,
        .calls = &self.calls,
        .hint_t = &self.hint_t,
        .talking = self.talk != null,
    };
}

/// the pieces the wide systems act on this tick, the clock read once
pub fn make_scene(self: *Game) SystemsScene {
    return .{
        .player = &self.player,
        .vitals = &self.vitals,
        .inventory = &self.inventory,
        .skilltree = &self.skilltree,
        .cards = &self.cards,
        .worn = &self.worn,
        .mobs = &self.mobs,
        .dummy = &self.dummy,
        .statuses = &self.statuses,
        .shots = &self.shots,
        .progress = &self.progress,
        .solid = &self.solid,
        .clouds = &self.clouds,
        .carrying = &self.carry,
        .grip = &self.grip,
        .uses = &self.uses,
        .swing = &self.swing,
        .edge = &self.edge,
        .steps = &self.steps,
        .parts = &self.parts,
        .juice = &self.juice,
        .ring = &self.ring,
        .hush = &self.hush,
        .sounds = &self.sounds,
        .tick = self.tick,
        .hour = self.hour(),
        .weather = self.weather(),
        .held = self.prev,
        .blade_was_out = self.blade_was_out,
    };
}

/// what the pad's buttons mean now: the window on top, or the world
pub fn pad_context(self: *const Game) input_pad.Context {
    const top = self.windows.top orelse return .world;
    return switch (top) {
        .bag => .bag,
        .menu => .menu,
        .skilltree => .skilltree,
        .cards => .cards,
    };
}

/// a dev run's start (kb/design/code.txt dev mode): every weapon, upgrade, ring, scroll, the
/// lantern and a hand of cards, no consumables; init_plain starts as a player does
pub fn init() Game {
    var game = init_with(.dev());
    game.cards = .dev();
    game.dev_items();
    return game;
}

// every hand thing for play and tests: the lantern, all rings (three in the quickslots, the
// rest in the bag), the scrolls (fire in the right hand's third slot) and every blade, no toast
// for them
fn dev_items(self: *Game) void {
    const all = [_]items.Id{
        .moon_ring,   .plated_ring, .lantern,        .blood_ring,
        .animal_ring, .fire_scroll, .thunder_scroll,
    };
    for (all) |item| _ = self.inventory.add(item, 1);
    for (fight_classes.all_blades) |weapon| self.inventory.own(weapon);
    systems_menus.sync_strains(&self.skilltree, &self.inventory);
    for (all) |item| self.ui.hud.counts.set(item, 1);
}

pub fn teach(self: *Game, hint: ui_hint.Hint) void {
    const once = hint != .no_ring and hint != .cold_ring;
    if (once and self.taught.contains(hint)) return;
    self.taught.insert(hint);
    self.hint = hint;
    self.hint_t = 0;
}

pub fn step(self: *Game, raw: input_controls.Actions) void {
    self.step_tick(systems_menus.arrows(&self.windows, raw));
}

/// back at the spawn after a death: a fresh player keeping the weapon in hand, full vitals, no
/// statuses on the player, no boulder rolling; progress (skill tree, bag, cards, world) stays
pub fn respawn(self: *Game) void {
    const weapon = self.player.weapon;
    self.player = .init(overworld.baked.spawn);
    self.player.weapon = weapon;
    self.vitals.health = self.skilltree.max_health;
    self.vitals.mana = @floatFromInt(self.skilltree.vessel);
    self.vitals.wolf_time = player_health.wolf_max;
    self.statuses.clear(.player);
    systems_weapons.reset(self.make_scene(), &self.runs);
    self.sounds.insert(.respawn);
}

pub fn init_plain() Game {
    return init_with(.{});
}

fn init_with(skilltree: Skilltree) Game {
    const world = &overworld.baked;
    var solid = world.solid;
    for (world.obj_pos) |pos| solid[overworld.tile_index(pos)] = true;
    const mobs: EntitiesMobs = .init(world.mob_homes, world.mob_kinds);
    return .{
        .player = .init(world.spawn),
        .solid = solid,
        .mobs = mobs,
        .skilltree = skilltree,
        .vitals = .{
            .health = skilltree.max_health,
            .stamina = @floatFromInt(skilltree.vessel),
            .mana = @floatFromInt(skilltree.vessel),
        },
    };
}

/// one tick of a talk: typing blips, a press turns the page (its sound) or ends it (false);
/// the listen tool types its own speeches through it
pub fn talk_tick(
    self: *Game,
    talk: *UiDialogueTalk,
    speech: *const ui_dialogue.Speech,
    press: bool,
) bool {
    if (talk.step(speech)) |blip| self.sounds.put(blip.sound, blip.gain, 0, blip.pitch);
    if (!press) return true;
    const page = talk.page;
    const going = talk.press(speech);
    if (!going or talk.page != page) self.sounds.insert(.page);
    return going;
}

pub fn tile_under_feet(self: *const Game) usize {
    return overworld.tile_index(self.player.feet_middle());
}

pub fn hear(self: *const Game, sink: anytype) void {
    const sound = &self.sounds;
    var queued = sound.iterator();
    while (queued.next()) |entry| {
        sink.play(@backingInt(entry.sound), entry.gain, entry.pan, entry.pitch);
    }
    sink.set_levels(&self.beds.values);
    sink.set_room(self.room);
    for (self.calls.slice()) |call| sink.play_call(call);
}

// the tick in its phases, each with its perf lap; a menu, a hit stop or a rewind holds the world
fn step_tick(self: *Game, actions: input_controls.Actions) void {
    defer systems_laps.lap(.world);
    defer systems_menus.ui(self.menu_context());
    self.sounds = .empty;
    self.calls = .{};
    if (systems_menus.step(self.menu_context(), actions)) return;
    self.juice.impact -|= 1;
    if (self.juice.hit_stop > 0) {
        self.juice.hit_stop -= 1;
        const tapped = self.pressed(actions);
        if (tapped != .none) self.stop_press = tapped;
        self.juice.shake -|= 1;
        return;
    }
    if (systems_cards_worn.rewinding(self.make_scene(), &self.calls, &self.beds)) return;
    self.step_props();
    const stride = self.step_player(self.hands(actions));
    self.step_weapons();
    self.step_mobs();
    const crowns = self.step_body(stride);
    self.step_ambience(crowns);
    self.step_clock();
    self.respawn_if_dead();
}

// what moves on its own: the shake, the ring, the hush, the dummy, the princess, particles
// and the sounds of their touchdowns
fn step_props(self: *Game) void {
    self.juice.shake -|= 1;
    self.ring.step();
    self.hush.step();
    self.dummy.step();
    systems_world_onlooker.step(self.make_scene(), &self.princess);
    self.parts.seed(self.tick);
    const touches = self.parts.step();
    systems_fx_particle_sounds.hear(self.make_scene(), touches.slice());
    systems_laps.lap(.particles);
}

// the input edges and what the hands do this tick (talk, the bag, lift, throw, pick up, use):
// the player's input, emptied when the hands took the press
fn hands(self: *Game, actions: input_controls.Actions) Player.Input {
    const interact = actions.contains(.interact) and !self.prev.contains(.interact);
    const cycle = actions.contains(.left_hand) and !self.prev.contains(.left_hand);
    const bag = actions.contains(.bag) and !self.prev.contains(.bag);
    const esc = actions.contains(.menu) and !self.prev.contains(.menu);
    const nav = [2]i8{
        input_controls.axis(actions, self.prev, .left, .right),
        input_controls.axis(actions, self.prev, .up, .down),
    };
    var input: Player.Input = .{
        .x = @intCast(input_controls.axis(actions, .empty, .left, .right)),
        .y = @intCast(input_controls.axis(actions, .empty, .up, .down)),
        .run = actions.contains(.run),
        .press = self.next_press(actions),
        .attack_held = actions.contains(.attack),
        .heavy_held = actions.contains(.heavy),
        .swap = actions.contains(.swap) and !self.prev.contains(.swap),
        .cycle = self.inventory.right,
        .morph = actions.contains(.morph) and !self.prev.contains(.morph),
        .ring = if (self.inventory.ring()) |ring| ring.form else null,
    };
    self.prev = actions;
    if (cycle and self.talk == null and !self.windows.open(.bag)) {
        self.inventory.cycle_held();
        self.sounds.insert(.switch_item);
        self.teach(.cycle);
    }
    if (self.talk) |*talk| {
        input = .{};
        if (!self.talk_tick(talk, talk.speech(), interact)) self.talk = null;
    } else if (bag or self.windows.open(.bag)) {
        input = .{};
        systems_menus.bag(self.menu_context(), bag, esc, nav, interact);
    } else if (interact and self.carry.held != null) {
        systems_fight_carry.throw(self.make_scene());
        input = .{};
    } else if (interact) {
        if (systems_fight_carry.object_in_reach(self.make_scene())) |object| {
            systems_fight_carry.lift(self.make_scene(), object);
            input = .{};
        } else if (systems_world_interact.pickup_in_reach(&self.player, &self.progress)) |pickup| {
            const item = overworld.baked.pickup_item[pickup];
            const about = items_catalog.table.get(item);
            if (self.inventory.add(item, 1)) {
                self.progress.taken.set(pickup);
                self.sounds.insert(.pickup);
                if (about.ring != null) self.teach(.ring);
                if (about.scroll != null) self.teach(.scroll);
                if (about.effect != .none) self.teach(.use);
            }
            input = .{};
        } else if (systems_world_interact.interactable_in_reach(&self.player)) |interactable| {
            systems_world_interact.use_interactable(self.make_scene(), &self.talk, interactable);
            input = .{};
        } else if (systems_world_interact.can_talk(&self.player)) {
            systems_world_interact.talk_to(self.make_scene(), &self.talk, .princess);
            self.sounds.insert(.page);
            input = .{};
        } else if (systems_world_uses.use_held(self.make_scene())) {
            input = .{};
        }
    }
    if (self.carry.held != null) input.press = .none;
    input.press = self.runs.glowy.bare(self.make_scene(), input.press);
    if (self.grip != null) input = .{};
    if (self.carry.hold.lift > 0) input = .{ .x = 0, .y = 0, .wade = input.wade };
    input.tired = self.vitals.stamina <= 0;
    input.mana = self.vitals.mana;
    input.circle_lit = self.runs.fire.on;
    input.riposte_ok = systems_fight_hits.riposte_target(self.make_scene()) != null;
    return input;
}

// the stride before the step, for the footfalls after it
const Stride = struct { frame: u32, strode: bool, was_facing: EngineSheetStrip.Dir, ran: u16 };

// the player steps (morph gates first), then its moves sound, spend and kick up dust
fn step_player(self: *Game, given: Player.Input) Stride {
    const scene = self.make_scene();
    var input = given;
    const changed = self.player.form != .human;
    const too_tired = self.vitals.wolf_time < player_health.wolf_min;
    if (input.morph and !changed and input.ring != null and too_tired) {
        input.morph = false;
        scene.cue(.tired, scene.kit().tired, 0);
    }
    const forced = changed and self.vitals.wolf_time <= 0 and self.player.mode != .morph;
    if (forced) input.morph = true;
    input.wade = overworld.baked.shallow[self.tile_under_feet()];
    input.carry = systems_world_clouds.mist_carry(scene);
    const may_hop = input.y > 0 and self.player.ledge_hop == null and self.player.mode != .roll;
    if (may_hop) self.ledge_hop();
    const frame = player_look.frame(&self.player);
    const strode = self.player.mode == .walk or self.player.mode == .run;
    const was_facing = self.player.dir;
    const rolling = self.player.mode == .roll;
    const hopping = self.player.ledge_hop != null;
    const ran = self.player.niche.running;
    // a striding move held on starts over each stride's time unheard: its footfalls carry it
    const striding: ?fight_combat.Move = if (self.player.mode == .attack and player_look.pose(
        &self.player,
    ).strides)
        self.player.move
    else
        null;
    self.player.scariness = self.skilltree.level(.scariness);
    self.player.arms.levels = systems_forms_cyborg.levels(&self.skilltree);
    systems_cards_worn.roll_out(scene, input.press);
    self.player.update(input, &self.solid);
    systems_forms_cyborg.landing_ring(scene, rolling);
    systems_cards_worn.moved(scene);
    systems_forms_vampire_change.step(scene);
    systems_forms_leopard.step(scene);
    systems_laps.lap(.player);
    const kit = scene.kit();
    if (self.player.mode == .roll) systems_fight_carry.cut_bush_ahead(scene);
    systems_fight_carry.collect_drops(scene);
    systems_world_heart_pieces.touch(scene, &self.skilltree);
    systems_fight_carry.step(scene);
    const dash_over = rolling and (self.player.mode != .roll or self.player.events.rolled);
    const hop_over = hopping and self.player.ledge_hop == null;
    const landed = dash_over or hop_over;
    if (kit.lands and landed) systems_player_sounds.step_sound(
        scene,
        1,
        EngineAudioMixer.full,
    );
    if (dash_over) if (kit.dash_land) |dash_land| scene.cue(.thud, dash_land, 0);
    if (self.player.events.rolled) {
        scene.cue(.roll, kit.roll, 0);
        self.vitals.spend(self.player.rolling.stamina);
        const feet = self.player.feet_middle();
        const behind = systems_fx_particles.behind_roll(&self.player);
        systems_fx_particles.kick_up_ground(&self.parts, self.vitals.wetness, feet, behind, 0.7, 3);
    } else if (self.player.mode == .roll and self.player.mode_ticks % roll_kick_ticks == 0) {
        const feet = self.player.feet_middle();
        const behind = systems_fx_particles.behind_roll(&self.player);
        systems_fx_particles.kick_up_ground(&self.parts, self.vitals.wetness, feet, behind, 0.5, 1);
    }
    if (self.player.events.morphing and !systems_forms_vampire_change.active(&self.player)) {
        const change: recipes.Id = if (self.player.morph_to == .human) .morph_out else .morph_in;
        self.sounds.insert((if (forced) kit.torn else null) orelse change);
        const sprite = player_look.sprite(&self.player);
        const mid = @Vector(2, f32){
            sprite.x + engine_shaders_layout.tile_px / 2,
            sprite.y + engine_shaders_layout.tile_px,
        };
        systems_fx_particles.burst_off(
            &self.parts,
            .tuft,
            mid,
            engine_cull.bottom(sprite),
            10,
            0.8,
        );
    }
    if (self.player.mode != .morph) {
        const drain = self.player.shape().drain;
        const left = self.vitals.wolf_time - drain;
        self.vitals.wolf_time = std.math.clamp(left, 0, player_health.wolf_max);
    }
    if (self.player.events.denied) scene.cue(.tired, kit.tired, 0);
    if (self.player.events.no_ring) {
        scene.cue(.tired, kit.tired, 0);
        self.teach(if (self.inventory.ring() != null) .cold_ring else .no_ring);
    }
    if (self.player.events.swapped) self.sounds.insert(.switch_item);
    if (self.player.events.started) |move| {
        const spec = self.player.spec();
        const own = systems_forms_cyborg.release_sound(self.player.fighter(), move);
        const swing = own orelse systems_fight_hits.swing_of(self.player.fighter(), spec.motion);
        const again = striding == move;
        if (move != .parry and spec.cast == .none and !again) {
            const strike = kit.strike.get(move);
            scene.cue(swing, strike, 0);
            var burn = strike;
            burn.own = null;
            burn.layer = null;
            if (SystemsWeaponsGlowy.fire(scene, swing)) |flame| scene.cue(flame, burn, 0);
        }
        self.edge.started(self.player.fighter(), move);
        if (self.player.events.spend > 0) self.vitals.spend(self.player.events.spend);
        self.swing = .{};
    }
    return .{ .frame = frame, .strode = strode, .was_facing = was_facing, .ran = ran };
}

// the weapons, casts, shots, statuses and laid items
fn step_weapons(self: *Game) void {
    const scene = self.make_scene();
    const kit = scene.kit();
    const blade = systems_weapons.step(scene, &self.runs);
    const pounce = self.player.spec().motion == .pounce;
    if (pounce and blade != null and !self.blade_was_out) {
        if (kit.leap) |leap| scene.cue(.roll, leap, 0);
        const roar = if (self.player.move == .charged) kit.roar else null;
        if (roar) |roar_sound| scene.put(
            roar_sound,
            EngineAudioMixer.full,
            0,
            scene.wander(SystemsScene.hit_wander),
        );
    }
    const charging = self.player.move == .charge;
    if (self.blade_was_out and blade == null and pounce and !charging) {
        const feet = self.player.feet();
        const paws = @Vector(2, f32){ feet[0] + feet[2] / 2, feet[1] + feet[3] + 1 };
        systems_fx_particles.kick_up_ground(
            &self.parts,
            self.vitals.wetness,
            paws,
            0,
            std.math.pi,
            4,
        );
        self.parts.burst(.clod, paws, 1, 5, 1.3, 1.3);
        if (kit.landing) |landing| scene.cue(.thud, landing, 0);
        if (kit.lands) systems_player_sounds.step_sound(scene, 0, EngineAudioMixer.full);
        const charged = self.player.move == .charged;
        const jolt: u8 = if (charged) FxJuice.leap_shake_charged else FxJuice.leap_shake;
        self.juice.shake = @max(self.juice.shake, jolt);
    }
    self.blade_was_out = blade != null;
    systems_player_sounds.charge_growl(scene);
    systems_player_sounds.charge_ready(scene);
    systems_forms_cyborg.hold(scene);
    const cast = self.player.cast_now();
    if (cast != .none) {
        const price = fight_combat.mana_price(self.player.spec(), self.runs.fire.on);
        self.vitals.mana = @max(0, self.vitals.mana - price);
    }
    systems_weapons.cast(scene, &self.runs, cast);
    systems_fight_shots.step(scene);
    var drops: [EntitiesStatus.capacity]EntitiesStatus.Drop = undefined;
    for (self.statuses.tick(&drops)) |drop| systems_world_uses.dropped(scene, drop);
    systems_world_uses.step(scene);
    systems_laps.lap(.world);
}

fn step_mobs(self: *Game) void {
    const scene = self.make_scene();
    const runs = &self.runs;
    runs.knocks.step(scene);
    var fenced: world_grid.Tiles.Solid = undefined;
    systems_fight_mob_turn.step(scene, runs.hedgecutter.fenced(scene.solid, &fenced));
    systems_weapons.after_mobs(scene, runs);
    systems_laps.lap(.mobs);
    systems_world_clouds.step(self.make_scene());
    systems_laps.lap(.particles);
}

// stamina, breath, footfalls, the hazards and the particles of the world; the crowns the air
// lifted this tick
fn step_body(self: *Game, stride: Stride) world_air.Crowns {
    const busy = self.player.mode == .attack or self.player.mode == .roll;
    self.vitals.regen_stamina(busy, self.skilltree.vessel);
    self.vitals.regen_mana(self.skilltree.vessel);
    const scene = self.make_scene();
    systems_player_sounds.breathe(scene, stride.ran);
    systems_player_sounds.footfalls(scene, stride.frame, stride.strode, stride.was_facing);
    const feet = self.player.feet_middle();
    systems_fx_particles.spawn_cable_sparks(&self.parts, &self.clouds, feet, self.tick);
    const wet = @max(scene.weather.rain(), self.vitals.wetness);
    systems_fx_particles.spawn_drips(&self.parts, feet, wet);
    systems_fx_particles.spawn_embers(scene);
    systems_fx_particles.spawn_status_parts(&self.parts, &self.mobs, &self.statuses, self.tick);
    const crowns = world_air.spawn(&self.parts, overworld.baked.air_land(), .{
        .tick = self.tick,
        .at = self.player.feet_middle(),
        .hour = self.hour(),
        .weather = self.weather(),
    });
    systems_laps.lap(.particles);
    systems_fight_hurt.hazards(scene);
    return crowns;
}

fn step_ambience(self: *Game, crowns: world_air.Crowns) void {
    const scene = self.make_scene();
    const feet = self.player.feet();
    const tile_x: usize = @intFromFloat(
        std.math.clamp(feet[0] / engine_shaders_layout.tile_px, 0, world_grid.w - 1),
    );
    const tile_y: usize = @intFromFloat(
        std.math.clamp(feet[1] / engine_shaders_layout.tile_px, 0, world_grid.h - 1),
    );
    const ear = self.player.feet_middle();
    if (self.ring.kind == .howl and self.ring.age == echo_ticks)
        scene.put(.howl, echo_gain, systems_world_listener.forest_side(tile_x, tile_y), echo_pitch);
    const heard = world_ambience.sounds(.{
        .tick = self.tick,
        .hour = self.hour(),
        .water = engine_vecmath.nearest_offset(overworld.baked.water, ear),
        .buzz = engine_vecmath.nearest_offset(overworld.baked.buzz, ear),
        .near = overworld.baked.near[tile_y * world_grid.w + tile_x],
        .forest_pan = systems_world_listener.forest_side(tile_x, tile_y),
        .weather = self.weather(),
        .at = .{ feet[0], feet[1] },
        .still = self.player.mode == .idle,
        .crowns = crowns,
        .scared = systems_world_listener.scared(&self.hush, ear),
        .howled = if (self.ring.kind == .howl) self.ring.age else WorldAmbienceWhere.long_ago,
    });
    for (heard.shots.slice()) |shot| {
        scene.put(shot.sound, shot.gain, shot.pan, shot.pitch);
    }
    self.beds = heard.levels;
    self.room = heard.room;
    self.calls = heard.calls;
    systems_laps.lap(.ambience);
}

fn step_clock(self: *Game) void {
    self.tick += 1;
    self.day_tick = (self.day_tick + 1) % world_lighting.ticks_per_day;
    if (self.day_tick == 0) self.day += 1;
    const rain = self.weather().rain();
    const rate: f32 = if (rain > self.vitals.wetness) soak_per_tick else -dry_per_tick;
    const vitals = &self.vitals;
    vitals.wetness = std.math.clamp(vitals.wetness + rate, 0, @max(rain, vitals.wetness));
}

pub fn card_context(self: *const Game) CardsBinder.Context {
    return CardsWorn.context(&self.player, &self.inventory, self.hour());
}

/// the look the player's blade shows: its level's, where the weapon swings its own blade art
pub fn blade_look(self: *const Game) art_player.sword.BladeLook {
    const weapon = self.player.fighter();
    if (!player_look.own_blade(&self.player)) return 0;
    return self.skilltree.blade_gain(weapon);
}

fn ledge_hop(self: *Game) void {
    const scene = self.make_scene();
    const feet = self.player.feet();
    const below = @Vector(2, f32){ feet[0] + feet[2] / 2, feet[1] + feet[3] + 1 };
    const index = overworld.tile_index(below);
    if (!overworld.baked.ledge[index]) return;
    const row: f32 = @floatFromInt(index / world_grid.w);
    const land_feet_top = (row + 1) * engine_shaders_layout.tile_px + 1;
    self.player.start_hop(land_feet_top - hop_height);
    scene.cue(.hop, scene.kit().hop, 0);
}

/// a mob's hit from outside the tick (dev, tests): a death respawns at once
pub fn mob_hit(self: *Game, hp: u16, from: @Vector(2, f32)) void {
    systems_fight_hurt.by_mob(self.make_scene(), hp, from);
    self.respawn_if_dead();
}

/// a hurt from outside the tick (dev, tests): a death respawns at once
pub fn hurt(self: *Game, hp: u16, from: @Vector(2, f32)) void {
    systems_fight_hurt.take(self.make_scene(), hp, from);
    self.respawn_if_dead();
}

// health 0 is a death a system left: back at the spawn
fn respawn_if_dead(self: *Game) void {
    if (self.vitals.health == 0) self.respawn();
}

// this tick's press, else the one tapped in the hit stop just over
fn next_press(self: *Game, actions: input_controls.Actions) fight_combat.Press {
    const now = self.pressed(actions);
    defer self.stop_press = .none;
    return if (now != .none) now else self.stop_press;
}

fn pressed(self: *const Game, actions: input_controls.Actions) fight_combat.Press {
    const order = [_]struct { input_controls.Action, fight_combat.Press }{
        .{ .roll, .roll }, .{ .parry, .parry }, .{ .heavy, .heavy }, .{ .attack, .light },
    };
    for (order) |pair| {
        if (actions.contains(pair[0]) and !self.prev.contains(pair[0])) return pair[1];
    }
    return .none;
}

pub fn hour(self: *const Game) f32 {
    return world_lighting.hour_of(self.day_tick);
}

pub fn weather(self: *const Game) world_weather.State {
    return self.weather_forced orelse world_weather.at(self.day, self.hour());
}

pub fn set_hour(self: *Game, hours: f32) void {
    const ticks = @mod(hours, 24) * world_lighting.ticks_per_hour;
    self.day_tick = @intFromFloat(ticks);
}

pub fn teleport(self: *Game, tile_x: i32, tile_y: i32) void {
    self.player.place(
        .{
            @floatFromInt(tile_x * engine_shaders_layout.tile_px),
            @floatFromInt(tile_y * engine_shaders_layout.tile_px),
        },
    );
}

const systems_test_util = @import("systems/test_util.zig");

// the systems/ tests no tick code reaches; the rest come with the files the tick uses
test {
    _ = @import("systems/world/test_uses.zig");
    _ = @import("systems/world/test_onlooker.zig");
    _ = @import("systems/world/test_interact.zig");
    _ = @import("systems/world/test_ground.zig");
    _ = @import("systems/player/test_sounds.zig");
    _ = @import("systems/fight/test_carry.zig");
    _ = @import("systems/test_menus.zig");
    _ = @import("systems/forms/test_vampire.zig");
    _ = @import("systems/forms/test_leopard.zig");
    _ = @import("systems/fight/test_swing.zig");
    _ = @import("systems/fight/test_juice.zig");
    _ = @import("systems/fight/test_struck.zig");
    _ = @import("systems/world/test_health.zig");
    _ = @import("systems/fight/test_mobs.zig");
    _ = @import("systems/fight/test_pigeonhole.zig");
    _ = @import("systems/fight/test_specials.zig");
    _ = @import("systems/fight/test_fatigue.zig");
    _ = @import("systems/forms/test_wolf.zig");
    _ = @import("systems/forms/test_cyborg.zig");
    _ = @import("systems/fx/test_particles.zig");
    _ = @import("systems/fx/test_particle_sounds.zig");
    _ = @import("systems/world/test_clouds.zig");
    _ = @import("systems/test_dump.zig");
    _ = @import("systems/weapons/test_thunder.zig");
    _ = @import("systems/weapons/test_zaps.zig");
    _ = @import("systems/weapons/test_fire.zig");
    _ = @import("systems/fight/test_shots.zig");
    _ = @import("systems/weapons/test_boulderhead.zig");
    _ = @import("systems/weapons/test_glowy.zig");
    _ = @import("systems/weapons/test_hedgecutter.zig");
    _ = @import("systems/weapons/test_knocks.zig");
    _ = @import("systems/weapons/test_reach.zig");
    _ = @import("systems/weapons/test_wellchain.zig");
    _ = @import("systems/weapons/test_dreck.zig");
    _ = @import("systems/weapons/test_fallow.zig");
    _ = @import("systems/weapons/test_moon.zig");
    _ = @import("systems/weapons/test_bridgebreaker.zig");
    _ = @import("systems/weapons/test_shears.zig");
}

test "same inputs, same game: every field of the whole state, particles, sounds and all" {
    var first = systems_test_util.night_walk();
    var second = systems_test_util.night_walk();
    for (0..systems_test_util.night_walk_ticks) |i| {
        first.step(systems_test_util.night_walk_input(i));
        second.step(systems_test_util.night_walk_input(i));
        try std.testing.expect(std.meta.eql(first, second));
    }
}

test "no ring in hand: the morph key huffs, the left slot blinks, a hint says why" {
    const t = std.testing;
    var game = Game.init_plain();
    _ = game.inventory.add(.lantern, 1);
    game.step(systems_test_util.press(.morph));
    try t.expect(game.player.mode != .morph and game.player.form == .human);
    try t.expect(game.sounds.contains(.tired) and game.hint == .no_ring and game.hint_t <= 1);
    _ = game.inventory.add(.animal_ring, 1);
    game.step(systems_test_util.press(.left_hand));
    game.step(.empty);
    game.step(systems_test_util.press(.morph));
    try t.expect(game.player.mode == .morph and game.player.morph_to == .leopard);
}

test "dev start: every ring, scroll and class, the moon-ring active, their branches open" {
    const t = std.testing;
    var game = Game.init_plain();
    try t.expect(game.inventory.ring() == null and !game.skilltree.branch_open(.wolf));
    try t.expect(game.skilltree.branch_open(.blade) and !game.inventory.owned.contains(.shears));
    game.dev_items();
    try t.expectEqual(@as(?items.Id, .moon_ring), game.inventory.held());
    try t.expectEqual(@as(usize, fight_classes.in_hand), game.inventory.owned.count());
    const Weapon = fight_combat.Weapon;
    try t.expectEqual([3]?Weapon{ .hedgecutter, .moon, .fire }, game.inventory.right.slots);
    try t.expect(game.skilltree.branch_open(.vampire));
}
