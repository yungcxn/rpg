//! the whole game state of one run: player, world, mobs, menus and the tick that steps them

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const lighting = @import("world/lighting.zig");
const fight_form_wolf_night = @import("fight/form/wolf/night.zig");
const vecmath = @import("engine:vecmath.zig");
const fight_shot = @import("system/fight/shot.zig");
const game_overworld = @import("overworld.zig");
const Player = @import("Player.zig");
const player_pace = @import("player/pace.zig");
const input_control = @import("input/control.zig");
const pad = @import("input/pad.zig");
const item_catalog = @import("item/catalog.zig");
const Inventory = @import("player/Inventory.zig");
const ambience = @import("world/ambience.zig");
const iron_ear = @import("overworld/iron_ear.zig");
const weather = @import("world/weather.zig");
const Counters = @import("world/Counters.zig");
const Mobs = @import("entity/Mobs.zig");
const combat = @import("fight/combat.zig");
const class = @import("fight/class.zig");
const game_fx_particle = @import("fx/particle.zig");
const air = @import("world/air.zig");
const entity_mob_tripod = @import("entity/mob/tripod.zig");
const motion = @import("ui/motion.zig");
const Skilltree = @import("Skilltree.zig");
const health = @import("player/health.zig");
const Swing = @import("player/Swing.zig");
const Steps = @import("player/Steps.zig");
const Trace = @import("player/Trace.zig");
const Carry = @import("player/Carry.zig");
const Lamp = @import("player/Lamp.zig");
const Passing = @import("player/Passing.zig");
const Wet = @import("overworld/Wet.zig");
const Drowning = @import("player/Drowning.zig");
const lantern = @import("system/world/lantern.zig");
const lap = @import("system/lap.zig");
const Binder = @import("card/Binder.zig");
const Clouds = @import("world/Clouds.zig");
const Worn = @import("card/Worn.zig");
const card_worn = @import("system/card/worn.zig");

const Game = @This();
const Windows = @import("ui/Windows.zig");
const Progress = @import("entity/Progress.zig");
const Juice = @import("fx/Juice.zig");
const interact = @import("system/world/interact.zig");
const system_world_onlooker = @import("system/world/onlooker.zig");
const sound = @import("system/player/sound.zig");
const BootFire = @import("system/player/BootFire.zig");
const Rise = @import("system/player/Rise.zig");
const SystemFormWolfChange = @import("system/form/wolf/Change.zig");
const CyborgChange = @import("system/form/cyborg/Change.zig");
const Silver = @import("system/form/pirate/Silver.zig");
const Under = @import("system/form/pirate/Under.zig");
const Hedge = @import("system/form/pirate/Hedge.zig");
const Holo = @import("system/form/cyborg/Holo.zig");
const isle = @import("overworld/things/isle.zig");
const burnt = @import("overworld/things/burnt.zig");
const CrowField = @import("system/form/zombie/CrowField.zig");
const shambles = @import("overworld/things/shambles.zig");
const Exhaust = @import("system/form/cyborg/Exhaust.zig");
const AlienChange = @import("system/form/alien/Change.zig");
const Word = @import("system/form/wolf/Word.zig");
const Lurch = @import("system/form/zombie/Lurch.zig");
const own_sounds = @import("system/form/zombie/own_sounds.zig");
const Crows = @import("system/form/zombie/Crows.zig");
const Chains = @import("system/form/zombie/Chains.zig");
const OldWound = @import("system/form/zombie/OldWound.zig");
const Bearers = @import("system/form/zombie/Bearers.zig");
const listener = @import("system/world/listener.zig");
const menus = @import("system/menus.zig");
const spun = @import("system/weapon/spun.zig");
const Drill = @import("system/weapon/Drill.zig");
const system_weapon = @import("system/weapon.zig");
const Blinds = @import("entity/Blinds.zig");
const Hedgecutter = @import("system/weapon/Hedgecutter.zig");
const system_form = @import("system/form.zig");
const system_form_cyborg = @import("system/form/cyborg.zig");
const fight_hit = @import("system/fight/hit.zig");
const Scene = @import("system/Scene.zig");
const hurt = @import("system/fight/hurt.zig");
const system_fx_particle = @import("system/fx/particle.zig");
const fx_numbers = @import("system/fx/numbers.zig");
const fx_combo = @import("system/fx/combo.zig");
const particle_sound = @import("system/fx/particle_sound.zig");
const fight_carry = @import("system/fight/carry.zig");
const Grip = @import("player/Grip.zig");
const heart_piece = @import("system/world/heart_piece.zig");
const hollow = @import("system/world/hollow.zig");
const tide = @import("system/world/tide.zig");
const arch = @import("system/world/arch.zig");
const mob_turn = @import("system/fight/mob_turn.zig");
const Uses = @import("item/Uses.zig");
const use = @import("system/world/use.zig");
const Status = @import("entity/Status.zig");
const Shots = @import("entity/Shots.zig");
const Loose = @import("entity/Loose.zig");
const Grove = @import("entity/Grove.zig");
const system_world_cloud = @import("system/world/cloud.zig");
const Glowy = @import("system/weapon/Glowy.zig");
const Kittygun = @import("system/weapon/Kittygun.zig");
const Ebur = @import("system/weapon/Ebur.zig");
const Talk = @import("ui/dialogue/Talk.zig");
const hint = @import("ui/hint.zig");
const dialogue = @import("ui/dialogue.zig");
const Sounds = @import("engine:audio/sounds.zig").Of(recipe.Id);
const FxRing = @import("fx/Ring.zig");
const Numbers = @import("fx/Numbers.zig");
const Combo = @import("fx/Combo.zig");
const Hush = @import("world/ambience/Hush.zig");
const Dummy = @import("entity/Dummy.zig");
const Onlooker = @import("entity/Onlooker.zig");
const art_player = @import("art/player.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Held = @import("engine:audio/Held.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const recipe = @import("recipe");
const game_item = @import("item.zig");
const world_grid = @import("world/grid.zig");
const Heard = @import("world/ambience/Heard.zig");
const ambience_bed = @import("world/ambience/bed.zig");
const player_look = @import("player/look.zig");

const hop_height = 24;

comptime {
    const follow = entity_mob_tripod.beam.follow;
    const slowest_roll = @min(player_pace.roll_speed, combat.heavy_roll.speed);
    if (!(follow > player_pace.run_speed and follow < slowest_roll))
        @compileError("the beam must outrun a run and lose every roll");
}
const roll_kick_ticks = 4;

solid: world_grid.Tiles.Solid,
tick: u32 = 0,
counters: Counters = .{},
weather_forced: ?weather.State = null,
// off: the land is silent (ctl ambience; a perf scene's tail)
ambience_on: bool = true,

player: Player,
vitals: health.Vitals = .{},
prev: input_control.Actions = .empty,
inventory: Inventory = .{},
skilltree: Skilltree = .{},
cards: Binder = .{},
worn: Worn = .{},
progress: Progress = .{},

carry: Carry = .{},
lamp: Lamp = .{},
grip: ?Grip = null,
passing: ?Passing = null,
drowning: ?Drowning = null,
/// the tile he last stood dry on, with room beside it: the flood gives him back there
dry: usize = game_overworld.tile_index(game_overworld.built.spawn),
// every tile lower than this is closed by the tide (system/world/tide.zig)
tide_line: u8 = 0,
steps: Steps = .{},
trace: Trace = .{},

blade_was_out: bool = false,
swing: Swing = .{},
juice: Juice = .{},
// a combat press tapped while the hit stop froze the hands: it goes in as the stop ends
stop_press: combat.Press = .none,
statuses: Status = .{},
uses: Uses = .{},

shots: Shots = .{},
loose: Loose = .{},
grove: Grove = .{},
runs: system_weapon.Runs = .{},
boots: BootFire = .{},
rise: Rise = .{},
change: SystemFormWolfChange = .{},
cyborg_change: CyborgChange = .{},
under: Under = .{},
hedge: Hedge = .{},
holo: Holo = .{},
crow_field: CrowField = .{},
silver: Silver = .{},
exhaust: Exhaust = .{},
alien_change: AlienChange = .{},
word: Word = .{},
lurch: Lurch = .{},
crows: Crows = .{},
zombie_chains: Chains = .{},
old_wound: OldWound = .{},
bearers: Bearers = .{},
ring: FxRing = .{},
numbers: Numbers = .{},
combo: Combo = .{},
hush: Hush = .{},

mobs: Mobs = .{},
dummy: Dummy = .{},
princess: Onlooker = .{},
parts: game_fx_particle.Pool = .{},
clouds: Clouds = .{},

windows: Windows = .{},
ui: motion.State = .{},
talk: ?Talk = null,
// the one line hint under the pickup toast: what a new hand thing does, or why the morph key
// did nothing; the teaching ones show once
hint_id: hint.Id = .ring,
hint_t: u8 = motion.toast_ticks,
taught: std.EnumSet(hint.Id) = .empty,

sounds: Sounds = .empty,
beds: ambience_bed.Levels = .initFill(.{}),
room: Mixer.Room = .{},
calls: Heard.Calls = .{},

pub fn menu_context(self: *Game) menus.Context {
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

/// the clock read once
pub fn make_scene(self: *Game) Scene {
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
        .loose = &self.loose,
        .grove = &self.grove,
        .progress = &self.progress,
        .solid = &self.solid,
        .clouds = &self.clouds,
        .carrying = &self.carry,
        .lamp = &self.lamp,
        .grip = &self.grip,
        .uses = &self.uses,
        .swing = &self.swing,
        .steps = &self.steps,
        .parts = &self.parts,
        .juice = &self.juice,
        .ring = &self.ring,
        .numbers = &self.numbers,
        .combo = &self.combo,
        .hush = &self.hush,
        .sounds = &self.sounds,
        .tick = self.tick,
        .hour = self.hour(),
        .sky = self.weather_now(),
        .wetness = .of(&self.counters),
        .held = self.prev,
        .blade_was_out = self.blade_was_out,
    };
}

pub fn pad_context(self: *const Game) pad.Context {
    const top = self.windows.top orelse return .world;
    return switch (top) {
        .bag => .bag,
        .menu => .menu,
        .skilltree => .skilltree,
        .cards => .cards,
        .map => .map,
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

// every hand thing for play and tests, no toast for them
fn dev_items(self: *Game) void {
    const all = [_]game_item.Id{
        .moon_ring,      .plated_ring,  .lantern,    .blood_ring,
        .salt_ring,      .star_ring,    .thorn_ring, .fire_scroll,
        .thunder_scroll, .hands_scroll, .dusk_ring,
    };
    for (all) |id| _ = self.inventory.add(id, 1);
    for (class.all_blades) |weapon| self.inventory.own(weapon);
    menus.sync_forms(&self.skilltree, &self.inventory.counts());
    for (all) |id| self.ui.hud.counts.set(id, 1);
}

fn teach(self: *Game, lesson: hint.Id) void {
    const once = lesson != .no_ring and lesson != .cold_ring;
    if (once and self.taught.contains(lesson)) return;
    self.taught.insert(lesson);
    self.hint_id = lesson;
    self.hint_t = 0;
}

pub fn step(self: *Game, raw: input_control.Actions) void {
    self.step_tick(menus.arrows(&self.windows, raw));
}

/// back at the spawn after a death: a fresh player keeping the weapon in hand, full vitals, no
/// statuses on the player, no boulder rolling, the lantern in hand; progress (skill tree, bag,
/// cards, world) stays
pub fn respawn(self: *Game) void {
    const weapon = self.player.weapon;
    self.player = .init(fixed.from_px(game_overworld.built.spawn));
    self.player.weapon = weapon;
    self.lamp = .{};
    self.passing = null;
    self.drowning = null;
    self.vitals.health = self.skilltree.max_health;
    self.vitals.mana = health.in_parts(self.skilltree.vessel);
    self.vitals.form_time = health.form_max;
    self.statuses.clear(.player);
    self.loose.n = 0;
    system_weapon.reset(self.make_scene(), &self.runs);
    self.boots.reset();
    self.change.reset();
    self.cyborg_change.reset();
    self.under.reset();
    self.hedge.reset(self.make_scene());
    self.holo.reset(self.make_scene());
    self.crow_field.reset(self.make_scene());
    self.silver.reset();
    self.exhaust.reset();
    self.alien_change.reset();
    self.lurch.reset();
    self.crows.reset();
    self.zombie_chains.reset();
    self.old_wound.reset();
    self.bearers.reset(&self.player);
    self.sounds.insert(.respawn);
}

pub fn init_plain() Game {
    return init_with(.{});
}

// a run before its first tick, copied whole: field by field the release filled it in pieces
const unplayed: Game = .{
    .player = .init(fixed.from_px(game_overworld.built.spawn)),
    .solid = .empty,
    .mobs = .{},
    .skilltree = .{},
    .vitals = .{ .health = 0, .stamina = 0, .mana = 0 },
};

// the tiles the map's objects stand on, solid until one is carried off, and those of the hedge and
// of the wall of light, until they let him through
const under_objects: world_grid.Tiles.Solid = blk: {
    var solid: world_grid.Tiles.Solid = .empty;
    for (game_overworld.built.obj_pos) |pos| solid.set(game_overworld.tile_index(pos));
    isle.way.close(&solid, true);
    burnt.way.close(&solid, true);
    shambles.way.close(&solid, true);
    break :blk solid;
};

inline fn init_with(skilltree: Skilltree) Game {
    const world = &game_overworld.built;
    var game = unplayed;
    const walls = &game_overworld.grids.solid;
    for (&game.solid.words, walls.words, under_objects.words) |*word, wall, object| {
        word.* = wall | object;
    }
    tide.close(&game.solid, &game.tide_line, Wet.of(&game.counters).sea());
    game.mobs.place(world.mob_homes, world.mob_kinds);
    game.skilltree = skilltree;
    game.vitals = .{
        .health = skilltree.max_health,
        .stamina = health.in_parts(skilltree.vessel),
        .mana = health.in_parts(skilltree.vessel),
    };
    return game;
}

/// one tick of a talk: typing blips, a press turns the page (its sound) or ends it (false);
/// the listen tool types its own speeches through it
pub fn talk_tick(
    self: *Game,
    talk: *Talk,
    speech: *const dialogue.Speech,
    press: bool,
) bool {
    if (talk.step(speech)) |blip| self.sounds.put(blip.sound, blip.gain, 0, blip.pitch);
    if (!press) return true;
    const page = talk.page;
    const going = talk.press(speech);
    if (!going or talk.page != page) self.sounds.insert(.page);
    return going;
}

pub fn hear(self: *const Game, sink: anytype) void {
    const queued_sounds = &self.sounds;
    var queued = queued_sounds.iterator();
    while (queued.next()) |entry| {
        sink.play(@backingInt(entry.sound), entry.gain, entry.pan, entry.pitch);
    }
    sink.set_held(&self.sounds.held);
    sink.set_levels(&self.beds.values);
    sink.set_room(self.room);
    for (self.calls.slice()) |call| sink.play_call(call);
}

// the tick in its phases, each with its perf lap; a menu, a hit stop or a rewind holds the world
fn step_tick(self: *Game, actions: input_control.Actions) void {
    defer lap.end(.world);
    defer menus.ui(self.menu_context());
    // a len store, not .empty: that would zero every entry each tick
    self.sounds.len = 0;
    self.calls.len = 0;
    const paused = menus.step(self.menu_context(), actions);
    // a hit stop leaves them sounding, a menu and a rewind cut them
    if (paused or self.juice.hit_stop == 0) self.sounds.held = Held.silent;
    if (paused) return;
    self.juice.impact -|= 1;
    if (self.juice.hit_stop > 0) {
        self.juice.hit_stop -= 1;
        const tapped = self.pressed(actions);
        if (tapped != .none) self.stop_press = tapped;
        self.juice.shake -|= 1;
        return;
    }
    if (card_worn.rewinding(self.make_scene(), &self.calls, &self.beds)) return;
    // input, menus and the rewind check count as world, not as the particles lapped next
    lap.end(.world);
    tide.close(&self.solid, &self.tide_line, Wet.of(&self.counters).sea());
    self.step_props();
    const stride = self.step_player(self.hands(actions));
    self.step_weapons();
    arch.follow(&self.player, &self.solid);
    self.step_mobs();
    self.hedge.step(self.make_scene());
    self.holo.step(self.make_scene());
    self.crow_field.step(self.make_scene());
    const crowns = self.step_body(stride);
    self.player.camera_lag.follow(self.player.pos - self.player.prev_pos);
    self.step_ambience(crowns);
    self.step_clock();
    self.respawn_if_dead();
}

fn step_props(self: *Game) void {
    self.juice.shake -|= 1;
    self.juice.focus.step();
    self.ring.step();
    self.hush.step();
    self.dummy.step();
    system_world_onlooker.step(self.make_scene(), &self.princess);
    self.parts.seed(self.tick);
    var touches: game_fx_particle.Pool.Touches = undefined;
    self.parts.step(self.weather_now().gusts(), &touches);
    particle_sound.hear(self.make_scene(), touches.slice());
    fx_numbers.step(self.make_scene());
    fx_combo.step(self.make_scene());
    lap.end(.particles);
}

// the player's input, emptied when the hands took the press
fn hands(self: *Game, actions: input_control.Actions) Player.Input {
    const interact_pressed = actions.contains(.interact) and !self.prev.contains(.interact);
    const cycle = actions.contains(.left_hand) and !self.prev.contains(.left_hand);
    const bag = actions.contains(.bag) and !self.prev.contains(.bag);
    const esc = actions.contains(.menu) and !self.prev.contains(.menu);
    const nav = [2]i8{
        input_control.axis(actions, self.prev, .left, .right),
        input_control.axis(actions, self.prev, .up, .down),
    };
    var input: Player.Input = .{
        .x = @intCast(input_control.axis(actions, .empty, .left, .right)),
        .y = @intCast(input_control.axis(actions, .empty, .up, .down)),
        .run = actions.contains(.run),
        .press = self.next_press(actions),
        .attack_held = actions.contains(.attack),
        .heavy_held = actions.contains(.heavy),
        .cycle_right = actions.contains(.swap) and !self.prev.contains(.swap),
        .cycle = self.inventory.right_hand,
        .morph = actions.contains(.morph) and !self.prev.contains(.morph),
        .ring = if (self.inventory.ring()) |ring| ring.form else null,
    };
    self.prev = actions;
    if (cycle and self.talk == null and !self.windows.open(.bag)) {
        self.inventory.cycle_held();
        self.sounds.insert(.switch_item);
        self.teach(.cycle);
    }
    const digs_in = Drill.digs_in(&self.player);
    const aloft = self.player.arms.lift > 0;
    if (self.talk) |*talk| {
        input = .{ .blanked = true };
        if (!self.talk_tick(talk, talk.speech(), interact_pressed)) self.talk = null;
    } else if ((bag and !digs_in and !aloft) or self.windows.open(.bag)) {
        input = .{ .blanked = true };
        menus.bag(self.menu_context(), bag, esc, nav, interact_pressed);
    } else if (digs_in) {
        // into the ground, below and out of it his hands reach nothing: no talk, no pot, no item
    } else if (aloft) {
        // nor do they off the ground
    } else if (interact_pressed and self.carry.held != null) {
        fight_carry.throw(self.make_scene());
        input = .{ .blanked = true };
    } else if (interact_pressed) {
        const palm_full = self.runs.thrower.bears_any();
        const lifts = if (palm_full) null else fight_carry.object_in_reach(self.make_scene());
        if (lifts) |object| {
            fight_carry.lift(self.make_scene(), object);
            input = .{ .blanked = true };
        } else if (interact.pickup_in_reach(&self.player, &self.progress)) |pickup| {
            const id = game_overworld.built.pickup_item[pickup];
            const about = item_catalog.table.getPtrConst(id);
            if (self.inventory.add(id, 1)) {
                self.progress.taken.set(pickup);
                self.sounds.insert(.pickup);
                if (about.ring != null) self.teach(.ring);
                if (about.scroll != null) self.teach(.scroll);
                if (about.effect != .none) self.teach(.use);
            }
            input = .{ .blanked = true };
        } else if (interact.interactable_in_reach(&self.player)) |interactable| {
            interact.use_interactable(self.make_scene(), &self.talk, interactable);
            input = .{ .blanked = true };
        } else if (interact.can_talk(&self.player)) {
            interact.talk_to(self.make_scene(), &self.talk, .princess);
            self.sounds.insert(.page);
            input = .{ .blanked = true };
        } else if (use.use_held(self.make_scene())) {
            input = .{ .blanked = true };
        }
    }
    if (self.carry.held != null) input.press = .none;
    input.press = self.runs.glowy.bare(self.make_scene(), input.press);
    input.press = self.runs.buster.bare(self.make_scene(), input.press);
    const held = self.player.fighter();
    input.press = self.runs.kittygun.bare(held, input.press);
    input = self.runs.glove.hands(self.make_scene(), held, input);
    input = self.runs.thrower.hands(&self.player, input);
    if (self.grip != null) input = .{};
    if (self.carry.hold.lift > 0) input = .{ .wade = input.wade, .blanked = true };
    input.drops_load = self.carry.held != null;
    input.tired = self.vitals.stamina == 0;
    const walks_from = class.by_weapon.getPtrConst(self.player.fighter()).walks_from;
    const level = 1 + self.skilltree.blade_gain(self.player.fighter());
    input.charge_walks = if (walks_from) |from| level >= from else false;
    input.mana = @intCast(self.vitals.mana / health.part);
    input.circle_lit = self.runs.fire.on;
    input.riposte_ok = fight_hit.riposte_target(self.make_scene()) != null;
    return input;
}

// the stride before the step, for the footfalls after it
const Stride = struct { frame: u32, strode: bool, was_facing: SheetStrip.Dir, ran: u16 };

// morph gates first
fn step_player(self: *Game, given: Player.Input) Stride {
    const scene = self.make_scene();
    var input = given;
    const changed = self.player.form != .human;
    const too_tired = self.vitals.form_time < health.form_min;
    if (input.morph and !changed and input.ring != null and too_tired) {
        input.morph = false;
        scene.tires();
    }
    const over = changed and self.vitals.form_time == 0 and self.player.mode != .morph;
    // his time over lets go of every key: what was held goes off, then he changes
    if (over) {
        input.attack_held = false;
        input.heavy_held = false;
    }
    const forced = over and !self.player.shot_waits();
    if (forced) input.morph = true;
    input.wade = tide.slows(scene);
    input.carry = system_world_cloud.mist_carry(scene);
    input.pace = self.statuses.pace(.player);
    input.acts = self.statuses.turns(.player, false) > 0;
    const by_night = self.player.fighter() == .night and lighting.is_night(self.hour());
    input.twice = by_night and self.tick % fight_form_wolf_night.twice_every == 0;
    // what his weapons left standing stays on the other side
    if (hollow.step(scene, &self.passing, &input)) system_weapon.reset(scene, &self.runs);
    tide.remember(scene, &self.dry);
    const given_back = tide.drown(scene, &self.drowning, self.dry, &input);
    self.runs.rockets.drowns = self.drowning != null;
    if (given_back) system_weapon.reset(scene, &self.runs);
    const may_hop = input.y > 0 and self.player.ledge_hop == null and self.player.mode != .roll;
    if (may_hop) self.ledge_hop();
    const frame = player_look.frame(&self.player);
    const strode = self.player.mode == .walk or self.player.mode == .run;
    const was_facing = self.player.dir;
    const rolling = self.player.mode == .roll;
    const hopping = self.player.ledge_hop != null;
    const ran = self.player.niche.run_ticks;
    // a striding move held on starts over each stride's time unheard: its footfalls carry it
    const striding: ?combat.Move = if (self.player.mode == .attack and player_look.pose(
        &self.player,
    ).strides)
        self.player.move
    else
        null;
    self.player.scariness = self.skilltree.level(.scariness);
    self.player.coat = self.skilltree.level(.coat);
    self.player.chassis = self.skilltree.level(.chassis);
    self.player.level = self.skilltree.player_level();
    self.player.gain = self.skilltree.blade_gain(self.player.fighter());
    self.player.arms.levels = system_form_cyborg.levels(&self.skilltree);
    self.player.sets.levels = self.skilltree.vampire_sets();
    self.player.hats.levels = self.skilltree.hat_levels();
    self.player.beast.held.levels = self.skilltree.beast_levels();
    self.player.alien.held.levels = self.skilltree.alien;
    self.player.zombie.body = @intCast(self.skilltree.level(.thorn));
    self.player.zombie.held.levels = self.skilltree.zombie_levels();
    card_worn.roll_out(scene, input.press);
    self.player.update(input, &self.solid);
    card_worn.after_update(scene);
    system_form.step(scene, rolling);
    lap.end(.player);
    const kit = scene.kit();
    if (self.player.mode == .roll) fight_carry.cut_bush_ahead(scene);
    // below the ground he passes under what lies there
    if (self.runs.drill.burrow.since == null) {
        fight_carry.collect_drops(scene);
        heart_piece.touch(scene, &self.skilltree);
    }
    fight_carry.step(scene);
    switch (lantern.step(&self.lamp, &self.player, &self.inventory)) {
        .none => {},
        .set_down => self.sounds.insert(.lantern_set),
        .taken_up => self.sounds.insert(.lantern_lift),
    }
    const dash_over = rolling and (self.player.mode != .roll or self.player.events.rolled);
    const hop_over = hopping and self.player.ledge_hop == null;
    const landed = dash_over or hop_over;
    if (kit.step_on_land and landed) sound.step_sound(
        scene,
        1,
        Mixer.full,
    );
    if (dash_over) if (kit.dash_land) |dash_land| scene.cue(.thud, dash_land, 0);
    const whole_turf = self.player.shape().dash_goes == .under;
    if (self.player.events.rolled) {
        scene.cue(.roll, kit.roll, 0);
        self.vitals.spend(self.player.rolling.stamina);
    }
    if (self.player.events.rolled and !whole_turf) {
        const feet = self.player.feet_middle();
        const behind = system_fx_particle.behind_roll(&self.player);
        system_fx_particle.kick_up_ground(&self.parts, .of(&self.counters), feet, behind, 0.7, 3);
    } else if (self.player.mode == .roll and self.player.shape().dash_goes == .even and
        self.player.mode_ticks % roll_kick_ticks == 0)
    {
        const feet = self.player.feet_middle();
        const behind = system_fx_particle.behind_roll(&self.player);
        system_fx_particle.kick_up_ground(&self.parts, .of(&self.counters), feet, behind, 0.5, 1);
    }
    if (self.player.events.morphing and !system_form.own_change(&self.player)) {
        const change: recipe.Id = if (self.player.morph_to == .human) .morph_out else .morph_in;
        self.sounds.insert((if (forced) kit.torn else null) orelse change);
        const sprite = player_look.sprite(&self.player);
        const corner: @Vector(2, i32) = .{ @intFromFloat(sprite.x), @intFromFloat(sprite.y) };
        const bottom: i32 = @intFromFloat(cull.bottom(sprite));
        system_fx_particle.burst_off(
            &self.parts,
            .tuft,
            fixed.from_px(corner + @Vector(2, i32){ layout.tile_px / 2, layout.tile_px }),
            bottom * fixed.one,
            10,
            0.8,
        );
    }
    if (self.player.mode != .morph) {
        const left = @as(i64, self.vitals.form_time) - self.player.form_drain();
        self.vitals.form_time = @intCast(std.math.clamp(left, 0, health.form_max));
    }
    if (self.player.events.denied) scene.tires();
    if (self.player.events.no_ring) {
        scene.tires();
        self.teach(if (self.inventory.ring() != null) .cold_ring else .no_ring);
    }
    // his crows are heard instead
    const silent = self.player.form == .zombie;
    if (self.player.events.swapped and !silent) self.sounds.insert(.switch_item);
    if (self.player.events.started) |move| {
        const spec = self.player.spec();
        const weapon = self.player.fighter();
        const swing = fight_hit.swing_of(weapon, spec.motion);
        const again = striding == move;
        const swings = spec.cast == .none and !class.by_weapon.getPtrConst(weapon).own_swings;
        if (move != .parry and swings and !again) {
            const strike = kit.strike.getPtrConst(move);
            scene.cue(swing, strike.*, 0);
            var burn = strike.*;
            burn.own = null;
            burn.layer = null;
            if (Glowy.fire(scene, swing)) |flame| scene.cue(flame, burn, 0);
            const layer = fight_hit.layer_of(scene, weapon).swing;
            if (layer) |level_swing| scene.cue(level_swing, burn, 0);
        }
        if (self.player.events.spend > 0) self.vitals.spend(self.player.events.spend);
        self.swing = .{};
    }
    return .{ .frame = frame, .strode = strode, .was_facing = was_facing, .ran = ran };
}

fn step_weapons(self: *Game) void {
    self.bearers.step(self.make_scene(), &self.runs);
    if (!self.player.lags) self.step_blade();
    const scene = self.make_scene();
    self.boots.step(scene);
    self.rise.step(scene);
    self.change.step(scene);
    self.cyborg_change.step(scene);
    self.under.step(scene);
    self.silver.step(scene);
    self.exhaust.step(scene);
    self.alien_change.step(scene);
    self.lurch.step(scene, &self.runs.knocks);
    self.crows.step(scene);
    self.zombie_chains.step(&self.player);
    self.old_wound.step(scene);
    fight_shot.step(scene);
    var drops: [Status.capacity]Status.Drop = undefined;
    for (self.statuses.tick(&drops)) |drop| {
        use.dropped(scene, drop);
        self.runs.glove.dropped(scene, drop);
    }
    use.step(scene);
    lap.end(.world);
}

fn step_blade(self: *Game) void {
    const scene = self.make_scene();
    const blade = system_weapon.step(scene, &self.runs);
    self.blade_was_out = blade != null;
    const growl = Kittygun.growl(scene) orelse Ebur.breath(scene);
    sound.charge_growl(scene, growl);
    sound.charge_ready(scene, Ebur.ready(scene));
    system_form.hold(scene);
    const cast = self.player.cast_now();
    if (cast != .none) {
        const price = combat.mana_price(self.player.spec(), self.runs.fire.on);
        self.vitals.mana -|= health.in_parts(price);
    }
    system_weapon.cast(scene, &self.runs, cast);
}

fn step_mobs(self: *Game) void {
    const scene = self.make_scene();
    const runs = &self.runs;
    runs.knocks.step(scene);
    spun.step(scene);
    var brambles: [Hedgecutter.max * Hedgecutter.tiles]u32 = undefined;
    const closed = runs.hedgecutter.brambles(scene.solid, &brambles);
    const flag = &runs.flag;
    mob_turn.step(
        scene,
        closed,
        &flag.crew.men,
        &flag.hoods,
        self.blinds(),
        &runs.ring.bitten,
    );
    system_weapon.after_mobs(scene, runs);
    self.word.step(scene);
    lap.end(.mobs);
    system_world_cloud.step(self.make_scene());
    lap.end(.particles);
}

// whose weapon blinds the foes or draws their eyes
fn blinds(self: *const Game) *const Blinds {
    if (self.player.form != .alien) return &self.runs.night.blinds;
    return switch (self.player.alien.held.set) {
        .arms, .mantis, .colony, .plumb, .nerve, .shard => &self.runs.mantis.blinds,
        .lure => &self.runs.lure.blinds,
    };
}

// returns the crowns the air lifted this tick
fn step_body(self: *Game, stride: Stride) air.Crowns {
    const busy = self.player.mode == .attack or self.player.mode == .roll;
    self.vitals.regen_stamina(busy, self.skilltree.vessel);
    self.vitals.regen_mana(self.skilltree.vessel);
    const scene = self.make_scene();
    sound.breathe(scene, stride.ran);
    sound.footfalls(scene, stride.frame, stride.strode, stride.was_facing);
    own_sounds.limps(scene, stride.frame);
    const feet = fixed.to_float(self.player.feet_middle());
    system_fx_particle.spawn_cable_sparks(&self.parts, &self.clouds, feet, self.tick);
    const wet = @max(scene.sky.rain(), weather.wet_share(self.counters.wetness));
    system_fx_particle.spawn_drips(&self.parts, feet, wet);
    system_fx_particle.spawn_embers(scene);
    system_fx_particle.spawn_status_parts(
        &self.parts,
        &self.mobs,
        self.player.body_box(),
        &self.statuses,
        self.tick,
    );
    const crowns = air.spawn(&self.parts, game_overworld.air_land(), .{
        .tick = self.tick,
        .at = feet,
        .hour = self.hour(),
        .weather = self.weather_now(),
    });
    lap.end(.particles);
    hurt.hazards(scene);
    hurt.ail(scene);
    return crowns;
}

fn step_ambience(self: *Game, crowns: air.Crowns) void {
    const scene = self.make_scene();
    const feet = self.player.feet();
    const tile = layout.tile_px;
    const tile_x: usize = @intCast(std.math.clamp(@divFloor(feet[0], tile), 0, world_grid.w - 1));
    const tile_y: usize = @intCast(std.math.clamp(@divFloor(feet[1], tile), 0, world_grid.h - 1));
    const ear = fixed.to_float(self.player.feet_middle());
    if (!self.ambience_on) {
        self.beds = .initFill(.{});
        lap.end(.ambience);
        return;
    }
    const steps_now = self.steps.at == self.tick;
    if (steps_now) self.trace.tread(.{
        .tick = self.tick,
        .at = ear,
        .dir = self.player.dir,
        .foot = ~self.steps.next,
    });
    const moved = self.player.pos - self.player.prev_pos;
    const back = fixed.px(self.player.prev_pos) - fixed.px(self.player.pos);
    const sets_off = @reduce(.Or, moved != @Vector(2, i32){ 0, 0 }) and
        @reduce(.And, self.player.camera_lag.was == @Vector(2, i32){ 0, 0 });
    const heard = ambience.sounds(.{
        .tick = self.tick,
        .hour = self.hour(),
        .water = listener.nearest_water(ear),
        .buzz = vecmath.nearest_offset(game_overworld.built.buzz, ear),
        .near = game_overworld.grids.near[tile_y * world_grid.w + tile_x],
        .forest_pan = listener.forest_side(tile_x, tile_y),
        .weather = self.weather_now(),
        .at = .{ @floatFromInt(feet[0]), @floatFromInt(feet[1]) },
        .was = .{ @floatFromInt(feet[0] + back[0]), @floatFromInt(feet[1] + back[1]) },
        .still = self.player.mode == .idle,
        .sets_off = sets_off,
        .stepped = steps_now,
        .rested = self.tick -% self.steps.at,
        .sea = Wet.level(&self.counters),
        .iron = iron_ear.near(ear, self.tick, self.weather_now().gusts()),
        .crowns = crowns,
        .scared = listener.scared(&self.hush, self.player.feet_middle()),
        .howled = self.runs.howl.howled,
    });
    for (heard.shots.slice()) |shot| {
        scene.put(shot.sound, shot.gain, shot.pan, shot.pitch);
    }
    self.beds = heard.levels;
    self.room = heard.room;
    self.calls = heard.calls;
    lap.end(.ambience);
}

fn step_clock(self: *Game) void {
    self.tick += 1;
    self.counters.step();
    self.counters.soak(self.weather_now().rain());
}

pub fn card_context(self: *const Game) Binder.Context {
    return Worn.context(&self.player, &self.inventory, self.hour());
}

/// the look the player's blade shows: its level's, where the weapon swings its own blade art
pub fn blade_look(self: *const Game) art_player.sword.BladeLook {
    const weapon = self.player.fighter();
    if (!player_look.draws_own_blade(weapon)) return 0;
    return self.skilltree.blade_gain(weapon);
}

// the px a row past the one just under the feet box, at its middle
fn below_feet(player: *const Player) @Vector(2, i32) {
    const feet = player.feet();
    return .{ feet[0] + @divFloor(feet[2], 2), feet[1] + feet[3] + 1 };
}

fn ledge_hop(self: *Game) void {
    const scene = self.make_scene();
    const index = game_overworld.tile_index(below_feet(&self.player));
    if (!game_overworld.grids.ledge.isSet(index)) return;
    const row: i32 = @intCast(index / world_grid.w);
    const land_feet_top = (row + 1) * layout.tile_px + 1;
    self.player.start_hop((land_feet_top - hop_height) * fixed.one);
    scene.cue(.hop, scene.kit().hop, 0);
}

/// a mob's hit from outside the tick (dev, tests): a death respawns at once
pub fn mob_hit(self: *Game, hp: u16, from: @Vector(2, i32)) void {
    _ = hurt.by_mob(self.make_scene(), hp, from, .claw);
    self.respawn_if_dead();
}

/// a hurt from outside the tick (dev, tests): a death respawns at once
pub fn hurt_player(self: *Game, hp: u16, from: @Vector(2, i32)) void {
    hurt.take(self.make_scene(), hp, from);
    self.respawn_if_dead();
}

// health 0 is a death a system left: back at the spawn
fn respawn_if_dead(self: *Game) void {
    if (self.vitals.health == 0) self.respawn();
}

// this tick's press, else the one tapped in the hit stop just over
fn next_press(self: *Game, actions: input_control.Actions) combat.Press {
    const now = self.pressed(actions);
    defer self.stop_press = .none;
    return if (now != .none) now else self.stop_press;
}

fn pressed(self: *const Game, actions: input_control.Actions) combat.Press {
    const order = [_]struct { input_control.Action, combat.Press }{
        .{ .roll, .roll }, .{ .parry, .parry }, .{ .heavy, .heavy }, .{ .attack, .light },
    };
    for (order) |pair| {
        if (actions.contains(pair[0]) and !self.prev.contains(pair[0])) return pair[1];
    }
    return .none;
}

pub fn hour(self: *const Game) f32 {
    return self.counters.hour();
}

pub fn weather_now(self: *const Game) weather.State {
    return self.weather_forced orelse weather.at(self.counters.day, self.hour());
}

pub fn teleport(self: *Game, tile_x: i32, tile_y: i32) void {
    const tile: @Vector(2, i32) = .{ tile_x, tile_y };
    const tile_px: @Vector(2, i32) = @splat(layout.tile_px);
    self.player.place(fixed.from_px(tile * tile_px));
}

const test_util = @import("system/test_util.zig");

// the system/ tests no tick code reaches; the rest come with the files the tick uses
test {
    _ = @import("system/world/test_use.zig");
    _ = @import("system/world/test_onlooker.zig");
    _ = @import("system/world/test_interact.zig");
    _ = @import("system/world/test_ground.zig");
    _ = @import("system/player/test_sound.zig");
    _ = @import("system/fight/test_carry.zig");
    _ = @import("system/test_menus.zig");
    _ = @import("system/form/test_time_over.zig");
    _ = @import("system/form/test_vampire.zig");
    _ = @import("system/fight/test_swing.zig");
    _ = @import("system/fight/test_juice.zig");
    _ = @import("system/fight/test_struck.zig");
    _ = @import("system/world/test_health.zig");
    _ = @import("system/fight/test_mob.zig");
    _ = @import("system/fight/test_pigeonhole.zig");
    _ = @import("system/fight/test_special.zig");
    _ = @import("system/fight/test_shield.zig");
    _ = @import("system/fight/mob/test_ogre.zig");
    _ = @import("system/fight/mob/test_voice.zig");
    _ = @import("system/fight/mob/test_cobra.zig");
    _ = @import("system/fight/mob/test_suit.zig");
    _ = @import("system/fight/mob/test_demon.zig");
    _ = @import("system/fight/mob/test_berserker.zig");
    _ = @import("system/fight/mob/test_butcher.zig");
    _ = @import("system/fight/mob/test_company.zig");
    _ = @import("system/fight/mob/test_sackman.zig");
    _ = @import("system/fight/mob/test_lumberjack.zig");
    _ = @import("system/fight/mob/test_headless.zig");
    _ = @import("system/fight/mob/test_imp.zig");
    _ = @import("system/fight/mob/test_hellhound.zig");
    _ = @import("system/fight/mob/test_gunslinger.zig");
    _ = @import("system/fight/mob/test_wolves.zig");
    _ = @import("system/fight/mob/test_vultures.zig");
    _ = @import("system/fight/mob/test_beekeeper.zig");
    _ = @import("system/fight/mob/test_skeleton.zig");
    _ = @import("system/fight/mob/test_hag.zig");
    _ = @import("system/fight/mob/test_cursed.zig");
    _ = @import("system/fight/mob/test_mecha.zig");
    _ = @import("system/fight/mob/test_cowboy.zig");
    _ = @import("system/fight/mob/test_gargoyle.zig");
    _ = @import("system/fight/statue.zig");
    _ = @import("system/form/test_wolf.zig");
    _ = @import("system/form/test_cyborg.zig");
    _ = @import("system/form/test_time_over.zig");
    _ = @import("system/fx/test_particle.zig");
    _ = @import("system/fx/test_particle_sound.zig");
    _ = @import("system/world/test_cloud.zig");
    _ = @import("system/test_dump.zig");
    _ = @import("system/weapon/test_thunder.zig");
    _ = @import("system/weapon/test_zap.zig");
    _ = @import("system/weapon/test_fire.zig");
    _ = @import("system/weapon/test_glove.zig");
    _ = @import("system/fight/test_shot.zig");
    _ = @import("system/fight/test_ail.zig");
    _ = @import("system/weapon/test_boulderhead.zig");
    _ = @import("system/weapon/test_glowy.zig");
    _ = @import("system/weapon/test_hedgecutter.zig");
    _ = @import("system/weapon/test_knock.zig");
    _ = @import("system/weapon/test_reach.zig");
    _ = @import("system/weapon/test_seek.zig");
    _ = @import("system/weapon/test_wellchain.zig");
    _ = @import("system/weapon/test_kittygun.zig");
    _ = @import("system/weapon/test_ebur.zig");
    _ = @import("system/weapon/test_dreck.zig");
    _ = @import("system/weapon/test_fallow.zig");
    _ = @import("system/weapon/test_moon.zig");
    _ = @import("system/weapon/test_bridgebreaker.zig");
    _ = @import("system/weapon/test_shears.zig");
    _ = @import("system/weapon/test_talons.zig");
    _ = @import("system/weapon/test_bats.zig");
    _ = @import("system/weapon/test_vein.zig");
    _ = @import("system/weapon/test_stops.zig");
    _ = @import("system/weapon/test_things.zig");
    _ = @import("system/weapon/test_shadow.zig");
    _ = @import("system/weapon/test_bloodslash.zig");
}

test "same inputs, same game: every field of the whole state, particles, sounds and all" {
    var first = test_util.night_walk();
    var second = test_util.night_walk();
    for (0..test_util.night_walk_ticks) |i| {
        first.step(test_util.night_walk_input(i));
        second.step(test_util.night_walk_input(i));
        try std.testing.expect(std.meta.eql(first, second));
    }
}

test "no ring in hand: the morph key huffs, the left slot blinks, a hint says why" {
    const t = std.testing;
    var game = Game.init_plain();
    _ = game.inventory.add(.lantern, 1);
    game.step(test_util.press(.morph));
    try t.expect(game.player.mode != .morph and game.player.form == .human);
    try t.expect(game.sounds.contains(.tired) and game.hint_id == .no_ring and game.hint_t <= 1);
    _ = game.inventory.add(.blood_ring, 1);
    game.step(test_util.press(.left_hand));
    game.step(.empty);
    game.step(test_util.press(.morph));
    try t.expect(game.player.mode == .morph and game.player.morph_to == .vampire);
}

test "dev start: every ring, scroll and class, the moon-ring active, their branches open" {
    const t = std.testing;
    var game = Game.init_plain();
    try t.expect(game.inventory.ring() == null and !game.skilltree.branch_open(.wolf));
    try t.expect(game.skilltree.branch_open(.blade) and !game.inventory.owned.contains(.shears));
    game.dev_items();
    try t.expectEqual(@as(?game_item.Id, .moon_ring), game.inventory.held());
    try t.expectEqual(@as(usize, class.in_hand), game.inventory.owned.count());
    const Weapon = combat.Weapon;
    try t.expectEqual([3]?Weapon{ .hedgecutter, .moon, .fire }, game.inventory.right_hand.slots);
    try t.expect(game.skilltree.branch_open(.vampire));
}
