//! the whole game state of one run: player, world, mobs, menus and the tick that steps them

const std = @import("std");
const CardsMenu = @import("ui/CardsMenu.zig");
const nodes = @import("skilltree/nodes.zig");
const SkilltreeMenu = @import("ui/SkilltreeMenu.zig");
const overworld = @import("world/overworld.zig");
const Player = @import("Player.zig");
const controls = @import("input/controls.zig");
const pad = @import("input/pad.zig");
const lighting = @import("world/lighting.zig");
const catalog = @import("items/catalog.zig");
const Inventory = @import("player/Inventory.zig");
const ambience = @import("audio/ambience.zig");
const world_weather = @import("world/weather.zig");
const Mobs = @import("entities/Mobs.zig");
const combat = @import("fight/combat.zig");
const particles = @import("fx/particles.zig");
const air = @import("world/air.zig");
const tripod = @import("entities/mobs/tripod.zig");
const motion = @import("ui/motion.zig");
const Skilltree = @import("Skilltree.zig");
const player_health = @import("player/health.zig");
const flora = @import("world/flora.zig");
const laps = @import("systems/laps.zig");
const Binder = @import("cards/Binder.zig");
const WorldClouds = @import("world/Clouds.zig");
const Worn = @import("systems/cards/Worn.zig");

const Game = @This();
const world_interact = @import("systems/world/interact.zig");
const world_onlooker = @import("systems/world/onlooker.zig");
const Bag = @import("ui/Bag.zig");
const player_sounds = @import("systems/audio/player_sounds.zig");
const listener = @import("systems/audio/listener.zig");
const game_sound = @import("systems/audio/sound.zig");
const menus = @import("systems/menus.zig");
const weapons = @import("systems/weapons.zig");
const vampire_change = @import("systems/forms/vampire_change.zig");
const leopard = @import("systems/forms/leopard.zig");
const cyborg = @import("systems/forms/cyborg.zig");
const hits = @import("systems/fight/hits.zig");
const systems_particles = @import("systems/fx/particles.zig");
const particle_sounds = @import("systems/audio/particle_sounds.zig");
const fight_carry = @import("systems/fight/carry.zig");
const Grip = @import("systems/fight/Grip.zig");
const heart_pieces = @import("systems/world/heart_pieces.zig");
const mob_turn = @import("systems/fight/mob_turn.zig");
const Uses = @import("systems/world/Uses.zig");
const Status = @import("systems/fight/Status.zig");
const Shots = @import("systems/fight/Shots.zig");
const weapons_shears = @import("systems/weapons/shears.zig");
const Reach = @import("systems/weapons/Reach.zig");
const Boulderhead = @import("systems/weapons/Boulderhead.zig");
const Knocks = @import("systems/weapons/Knocks.zig");
const Wellchain = @import("systems/weapons/Wellchain.zig");
const world_clouds = @import("systems/world/clouds.zig");
const Hedge = @import("systems/weapons/Hedge.zig");
const Glowy = @import("systems/weapons/Glowy.zig");
const Zaps = @import("systems/scrolls/Zaps.zig");
const fire = @import("systems/scrolls/fire.zig");
const Thunder = @import("systems/scrolls/Thunder.zig");
const Talk = @import("ui/dialogue/Talk.zig");
const ui_hint = @import("ui/hint.zig");
const dialogue = @import("ui/dialogue.zig");
const Sounds = @import("engine").Sounds(recipes.Id);
const Ring = @import("systems/fight/Ring.zig");
const Hush = @import("systems/fight/Hush.zig");
const Dummy = @import("entities/Dummy.zig");
const Onlooker = @import("entities/Onlooker.zig");
const art_player = @import("art/player.zig");
const engine = @import("engine");
const recipes = @import("recipes");
const items = @import("items.zig");
const objects = @import("entities/objects.zig");
const overworld_types = @import("world/overworld/types.zig");
const interactables = @import("entities/interactables.zig");
const reactions = @import("ui/dialogue/reactions.zig");
const grid = @import("world/overworld/grid.zig");
const Edge = @import("fight/Edge.zig");
const Heard = @import("audio/ambience/Heard.zig");
const ambience_beds = @import("audio/ambience/beds.zig");
const player_look = @import("player/look.zig");

const last_heart = player_health.heart;
pub const hurt_ticks = 60;
const hurt_knock_speed = 3.0;
pub const wolf_max = 40.0 * 60.0;
pub const wolf_min = wolf_max / 4.0;
pub const stamina_rest_ticks = 40;
const stamina_regen = 0.3;
const mana_refill_ticks: f32 = combat.mana_refill_s * engine.layout.ticks_per_second;
pub const mana_per_tick = player_health.start_vessel / mana_refill_ticks;
const soak_per_tick = 1.0 / 600.0;
const dry_per_tick = 1.0 / (2.0 * lighting.ticks_per_hour);
pub const hit_wander = 16;
pub const leap_shake = 4;
pub const leap_shake_charged = 7;
const echo_ticks = 24;
pub const echo_gain = 101;
const echo_pitch = -15;
const well_reach_px = 40;
const hop_height = 24;

comptime {
    const follow = tripod.beam.follow;
    const slowest_roll = @min(Player.roll_speed, combat.heavy_roll.speed);
    if (!(follow > Player.run_speed and follow < slowest_roll))
        @compileError("the beam must outrun a run and lose every roll");
}
const roll_kick_ticks = 4;

pub const Window = enum { bag, menu, skilltree, cards };

pub const Vitals = struct {
    health: u16 = Skilltree.start_health,
    hurt_cool: u16 = 0,
    stamina: f32 = player_health.start_vessel,
    stamina_rest: u32 = 0,
    mana: f32 = player_health.start_vessel,
    wolf_time: f32 = wolf_max,
    wetness: f32 = 0,
    winded: u16 = 0,
};

pub const Progress = struct {
    gone: std.StaticBitSet(objects.max) = .empty,
    taken: std.StaticBitSet(overworld_types.max_pickups) = .empty,
    pieces_taken: std.StaticBitSet(overworld_types.max_heart_pieces) = .empty,
    used: std.StaticBitSet(interactables.max) = .empty,
    gifts: std.EnumSet(reactions.Person) = .empty,
};

pub const Windows = struct {
    /// the window on top, null in the world (kb/design/dev.txt Game windows)
    top: ?Window = null,
    /// the pause menu waits under the skill tree or the binder opened from it
    menu_under: bool = false,
    bag: Bag = .{},
    skilltree: SkilltreeMenu = .{},
    cards: CardsMenu = .{},
    quit: bool = false,
};

solid: grid.Tiles.Solid,
tick: u32 = 0,
day_tick: u32 = lighting.start_hour * lighting.ticks_per_hour,
day: u32 = 0,
weather_forced: ?world_weather.State = null,

player: Player,
vitals: Vitals = .{},
prev: controls.Actions = .empty,
inventory: Inventory = .{},
skilltree: Skilltree = .{},
cards: Binder = .{},
worn: Worn = .{},
progress: Progress = .{},

carry: fight_carry.State = .{},
grip: ?Grip = null,
stepped_at: u32 = 0,
foot_next: u1 = 0,

blade_was_out: bool = false,
swing: hits.Swing = .{},
edge: Edge = .{},
hit_stop: u8 = 0,
// a combat press tapped while the hit stop froze the hands: it goes in as the stop ends
stop_press: combat.Press = .none,
shake: u8 = 0,
impact: u8 = 0,
statuses: Status = .{},
uses: Uses = .{},

shots: Shots = .{},
hedge: Hedge = .{},
well: Wellchain = .{},
reach: Reach = .{},
shears: weapons_shears.Run = .{},
boulder: Boulderhead = .{},
glowy: Glowy = .{},
knocks: Knocks = .{},
zaps: Zaps = .{},
thunder: Thunder = .{},
fire_circle: fire.Circle = .{},
ring: Ring = .{},
hush: Hush = .{},

mobs: Mobs = .{},
dummy: Dummy = .{},
princess: Onlooker = .{},
parts: particles.Pool = .{},
clouds: WorldClouds = .{},

windows: Windows = .{},
ui: motion.State = .{},
talk: ?Talk = null,
// the one line hint under the pickup toast: what a new hand thing does, or why the morph key
// did nothing; the teaching ones show once
hint: ui_hint.Hint = .ring,
hint_t: u8 = motion.toast_ticks,
taught: std.EnumSet(ui_hint.Hint) = .empty,

sounds: Sounds = .empty,
beds: ambience_beds.Levels = .initFill(.{}),
room: engine.Mixer.Room = .{},
calls: Heard.Calls = .{},

/// what the pad's buttons mean now: the window on top, or the world
pub fn pad_context(self: *const Game) pad.Context {
    const top = self.windows.top orelse return .world;
    return switch (top) {
        .bag => .bag,
        .menu => .menu,
        .skilltree => .skilltree,
        .cards => .cards,
    };
}

/// the window is up, or for the menu also waiting under the skill tree or the binder
pub fn open(self: *const Game, window: Window) bool {
    return self.windows.top == window or (window == .menu and self.windows.menu_under);
}

/// a dev run's start (kb/design/dev.txt dev mode): every weapon, upgrade, ring, scroll, the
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
    for (combat.all_blades) |weapon| self.inventory.own(weapon);
    self.sync_strains();
    for (all) |item| self.ui.hud.counts.set(item, 1);
}

// the skill tree opens a form's branch once its ring is owned
pub fn sync_strains(self: *Game) void {
    for (std.enums.values(nodes.Form)) |strain| {
        self.skilltree.strains.setPresent(strain, self.inventory.has(catalog.ring_of(strain)));
    }
}

pub fn teach(self: *Game, hint: ui_hint.Hint) void {
    const once = hint != .no_ring and hint != .cold_ring;
    if (once and self.taught.contains(hint)) return;
    self.taught.insert(hint);
    self.hint = hint;
    self.hint_t = 0;
}

pub fn step(self: *Game, raw: controls.Actions) void {
    self.step_tick(menus.arrows(self, raw));
}

/// back at the spawn after a death: a fresh player keeping the weapon in hand, full vitals, no
/// statuses on the player, no boulder rolling; progress (skill tree, bag, cards, world) stays
pub fn respawn(self: *Game) void {
    const weapon = self.player.weapon;
    self.player = .init(overworld.baked.spawn);
    self.player.weapon = weapon;
    self.vitals.health = self.skilltree.max_health;
    self.vitals.mana = @floatFromInt(self.skilltree.vessel);
    self.vitals.wolf_time = wolf_max;
    self.statuses.clear(.player);
    weapons.reset(self);
    self.sounds.insert(.respawn);
}

pub fn init_plain() Game {
    return init_with(.{});
}

fn init_with(skilltree: Skilltree) Game {
    const world = &overworld.baked;
    var solid = world.solid;
    for (world.obj_pos) |pos| solid[overworld.tile_index(pos)] = true;
    var mobs: Mobs = .init(world.mob_homes, world.mob_kinds);
    mobs.cover = .overworld;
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

pub fn add_heart_piece(self: *Game) void {
    const was = self.skilltree.max_health;
    self.skilltree.add_heart_piece();
    if (self.skilltree.max_health > was) self.vitals.health = self.skilltree.max_health;
}

pub fn add_vessel_piece(self: *Game) void {
    const was = self.skilltree.vessel;
    self.skilltree.add_vessel_piece();
    if (self.skilltree.vessel == was) return;
    const full: f32 = @floatFromInt(self.skilltree.vessel);
    self.vitals.stamina = full;
    self.vitals.mana = full;
}

/// one tick of a talk: typing blips, a press turns the page (its sound) or ends it (false);
/// the listen tool types its own speeches through it
pub fn talk_tick(self: *Game, talk: *Talk, speech: *const dialogue.Speech, press: bool) bool {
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
fn step_tick(self: *Game, actions: controls.Actions) void {
    defer laps.lap(.world);
    defer menus.ui(self);
    self.sounds = .empty;
    self.calls = .{};
    if (menus.step(self, actions)) return;
    self.impact -|= 1;
    if (self.hit_stop > 0) {
        self.hit_stop -= 1;
        const tapped = self.pressed(actions);
        if (tapped != .none) self.stop_press = tapped;
        self.shake -|= 1;
        return;
    }
    if (Worn.rewinding(self)) return;
    self.step_props();
    const stride = self.step_player(self.hands(actions));
    self.step_weapons();
    self.step_mobs();
    const crowns = self.step_body(stride);
    self.step_ambience(crowns);
    self.step_clock();
}

// what moves on its own: the shake, the ring, the hush, the dummy, the princess, particles
// and the sounds of their touchdowns
fn step_props(self: *Game) void {
    self.shake -|= 1;
    self.ring.step();
    self.hush.step();
    self.dummy.step();
    world_onlooker.step(self);
    self.parts.seed(self.tick);
    const touches = self.parts.step();
    particle_sounds.hear(self, touches.slice());
    laps.lap(.particles);
}

// the input edges and what the hands do this tick (talk, the bag, lift, throw, pick up, use):
// the player's input, emptied when the hands took the press
fn hands(self: *Game, actions: controls.Actions) Player.Input {
    const interact = actions.contains(.interact) and !self.prev.contains(.interact);
    const cycle = actions.contains(.left_hand) and !self.prev.contains(.left_hand);
    const bag = actions.contains(.bag) and !self.prev.contains(.bag);
    const esc = actions.contains(.menu) and !self.prev.contains(.menu);
    const nav = [2]i8{
        axis(actions, self.prev, .left, .right),
        axis(actions, self.prev, .up, .down),
    };
    var input: Player.Input = .{
        .x = @intCast(axis(actions, .empty, .left, .right)),
        .y = @intCast(axis(actions, .empty, .up, .down)),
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
    if (cycle and self.talk == null and !self.open(.bag)) {
        self.inventory.cycle_held();
        self.sounds.insert(.switch_item);
        self.teach(.cycle);
    }
    if (self.talk) |*talk| {
        input = .{};
        if (!self.talk_tick(talk, talk.speech(), interact)) self.talk = null;
    } else if (bag or self.open(.bag)) {
        input = .{};
        menus.bag(self, bag, esc, nav, interact);
    } else if (interact and self.carry.held != null) {
        fight_carry.throw(self);
        input = .{};
    } else if (interact) {
        if (fight_carry.object_in_reach(self)) |object| {
            fight_carry.lift(self, object);
            input = .{};
        } else if (world_interact.pickup_in_reach(self)) |pickup| {
            const item = overworld.baked.pickup_item[pickup];
            const about = catalog.table.get(item);
            if (self.inventory.add(item, 1)) {
                self.progress.taken.set(pickup);
                self.sounds.insert(.pickup);
                if (about.ring != null) self.teach(.ring);
                if (about.scroll != null) self.teach(.scroll);
                if (about.effect != .none) self.teach(.use);
            }
            input = .{};
        } else if (world_interact.interactable_in_reach(self)) |interactable| {
            world_interact.use_interactable(self, interactable);
            input = .{};
        } else if (world_interact.can_talk(self)) {
            world_interact.talk_to(self, .princess);
            self.sounds.insert(.page);
            input = .{};
        } else if (Uses.use_held(self)) {
            input = .{};
        }
    }
    if (self.carry.held != null) input.press = .none;
    input.press = Glowy.bare(self, input.press);
    if (self.grip != null) input = .{};
    if (self.carry.hold.lift > 0) input = .{ .x = 0, .y = 0, .wade = input.wade };
    input.tired = self.vitals.stamina <= 0;
    input.mana = self.vitals.mana;
    input.circle_lit = self.fire_circle.on;
    input.riposte_ok = hits.riposte_target(self) != null;
    return input;
}

// the stride before the step, for the footfalls after it
const Stride = struct { frame: u32, strode: bool, was_facing: engine.Strip.Dir, ran: u16 };

// the player steps (morph gates first), then its moves sound, spend and kick up dust
fn step_player(self: *Game, given: Player.Input) Stride {
    var input = given;
    const changed = self.player.form != .human;
    if (input.morph and !changed and input.ring != null and self.vitals.wolf_time < wolf_min) {
        input.morph = false;
        game_sound.cue(self, .tired, game_sound.sound_kit(self).tired, 0);
    }
    const forced = changed and self.vitals.wolf_time <= 0 and self.player.mode != .morph;
    if (forced) input.morph = true;
    input.wade = overworld.baked.shallow[self.tile_under_feet()];
    input.carry = world_clouds.mist_carry(self);
    const may_hop = input.y > 0 and self.player.ledge_hop == null and self.player.mode != .roll;
    if (may_hop) self.ledge_hop();
    const frame = player_look.frame(&self.player);
    const strode = self.player.mode == .walk or self.player.mode == .run;
    const was_facing = self.player.dir;
    const rolling = self.player.mode == .roll;
    const hopping = self.player.ledge_hop != null;
    const ran = self.player.niche.running;
    // a striding move held on starts over each stride's time unheard: its footfalls carry it
    const striding: ?combat.Move = if (self.player.mode == .attack and player_look.pose(
        &self.player,
    ).strides)
        self.player.move
    else
        null;
    self.player.scariness = self.skilltree.level(.scariness);
    self.player.arms.levels = cyborg.levels(self);
    Worn.roll_out(self, input.press);
    self.player.update(input, &self.solid);
    cyborg.landing_ring(self, rolling);
    Worn.moved(self);
    vampire_change.step(self);
    leopard.step(self);
    laps.lap(.player);
    const kit = game_sound.sound_kit(self);
    if (self.player.mode == .roll) fight_carry.cut_bush_ahead(self);
    fight_carry.collect_drops(self);
    heart_pieces.touch(self);
    fight_carry.step(self);
    const dash_over = rolling and (self.player.mode != .roll or self.player.events.rolled);
    const hop_over = hopping and self.player.ledge_hop == null;
    if (kit.lands and (dash_over or hop_over)) player_sounds.step_sound(self, 1, engine.Mixer.full);
    if (dash_over) if (kit.dash_land) |dash_land| game_sound.cue(self, .thud, dash_land, 0);
    if (self.player.events.rolled) {
        game_sound.cue(self, .roll, kit.roll, 0);
        self.spend(self.player.rolling.stamina);
        const feet = self.player.feet_middle();
        systems_particles.kick_up_ground(self, feet, systems_particles.behind_roll(self), 0.7, 3);
    } else if (self.player.mode == .roll and self.player.mode_ticks % roll_kick_ticks == 0) {
        const feet = self.player.feet_middle();
        systems_particles.kick_up_ground(self, feet, systems_particles.behind_roll(self), 0.5, 1);
    }
    if (self.player.events.morphing and !vampire_change.active(self)) {
        const change: recipes.Id = if (self.player.morph_to == .human) .morph_out else .morph_in;
        self.sounds.insert((if (forced) kit.torn else null) orelse change);
        const sprite = player_look.sprite(&self.player);
        const mid = @Vector(2, f32){
            sprite.x + engine.layout.tile_px / 2,
            sprite.y + engine.layout.tile_px,
        };
        systems_particles.burst_off(self, .tuft, mid, engine.cull.bottom(sprite), 10, 0.8);
    }
    if (self.player.mode != .morph) {
        const drain = self.player.shape().drain;
        self.vitals.wolf_time = std.math.clamp(self.vitals.wolf_time - drain, 0, wolf_max);
    }
    if (self.player.events.denied) game_sound.cue(self, .tired, kit.tired, 0);
    if (self.player.events.no_ring) {
        game_sound.cue(self, .tired, kit.tired, 0);
        self.teach(if (self.inventory.ring() != null) .cold_ring else .no_ring);
    }
    if (self.player.events.swapped) self.sounds.insert(.switch_item);
    if (self.player.events.started) |move| {
        const spec = self.player.spec();
        const own = cyborg.release_sound(self.player.fighter(), move);
        const swing = own orelse hits.swing_of(self.player.fighter(), spec.motion);
        const again = striding == move;
        if (move != .parry and spec.cast == .none and !again) {
            const strike = kit.strike.get(move);
            game_sound.cue(self, swing, strike, 0);
            var burn = strike;
            burn.own = null;
            burn.layer = null;
            if (Glowy.fire(self, swing)) |flame| game_sound.cue(self, flame, burn, 0);
        }
        self.edge.started(self.player.fighter(), move);
        if (self.player.events.spend > 0) self.spend(self.player.events.spend);
        self.swing = .{};
    }
    return .{ .frame = frame, .strode = strode, .was_facing = was_facing, .ran = ran };
}

// the weapons, casts, shots, statuses and laid items
fn step_weapons(self: *Game) void {
    const kit = game_sound.sound_kit(self);
    const blade = weapons.step(self);
    const pounce = self.player.spec().motion == .pounce;
    if (pounce and blade != null and !self.blade_was_out) {
        if (kit.leap) |leap| game_sound.cue(self, .roll, leap, 0);
        const roar = if (self.player.move == .charged) kit.roar else null;
        if (roar) |roar_sound| game_sound.put(
            self,
            roar_sound,
            engine.Mixer.full,
            0,
            player_sounds.wander(self, hit_wander),
        );
    }
    const charging = self.player.move == .charge;
    if (self.blade_was_out and blade == null and pounce and !charging) {
        const feet = self.player.feet();
        const paws = @Vector(2, f32){ feet[0] + feet[2] / 2, feet[1] + feet[3] + 1 };
        systems_particles.kick_up_ground(self, paws, 0, std.math.pi, 4);
        self.parts.burst(.clod, paws, 1, 5, 1.3, 1.3);
        if (kit.landing) |landing| game_sound.cue(self, .thud, landing, 0);
        if (kit.lands) player_sounds.step_sound(self, 0, engine.Mixer.full);
        const jolt: u8 = if (self.player.move == .charged) leap_shake_charged else leap_shake;
        self.shake = @max(self.shake, jolt);
    }
    self.blade_was_out = blade != null;
    player_sounds.charge_growl(self);
    player_sounds.charge_ready(self);
    cyborg.hold(self);
    const cast = self.player.cast_now();
    if (cast != .none) {
        const price = combat.mana_price(self.player.spec(), self.fire_circle.on);
        self.vitals.mana = @max(0, self.vitals.mana - price);
    }
    hits.cast(self, cast);
    Shots.step(self);
    var drops: [Status.capacity]Status.Drop = undefined;
    for (self.statuses.tick(&drops)) |drop| Uses.dropped(self, drop);
    Uses.step(self);
    laps.lap(.world);
}

fn step_mobs(self: *Game) void {
    Knocks.step(self);
    mob_turn.step(self);
    Hedge.step(self);
    Zaps.step(self);
    laps.lap(.mobs);
    world_clouds.step(self);
    laps.lap(.particles);
}

// stamina, breath, footfalls, the hazards and the particles of the world; the crowns the air
// lifted this tick
fn step_body(self: *Game, stride: Stride) air.Crowns {
    self.regen_stamina();
    self.regen_mana();
    player_sounds.breathe(self, stride.ran);
    player_sounds.footfalls(self, stride.frame, stride.strode, stride.was_facing);
    systems_particles.spawn_cable_sparks(self);
    systems_particles.spawn_drips(self);
    systems_particles.spawn_embers(self);
    systems_particles.spawn_status_parts(self);
    const crowns = air.spawn(&self.parts, &overworld.baked, .{
        .tick = self.tick,
        .at = self.player.feet_middle(),
        .hour = self.hour(),
        .weather = self.weather(),
    });
    laps.lap(.particles);
    self.hazards();
    return crowns;
}

fn step_ambience(self: *Game, crowns: air.Crowns) void {
    const feet = self.player.feet();
    const tile_x: usize = @intFromFloat(
        std.math.clamp(feet[0] / engine.layout.tile_px, 0, grid.w - 1),
    );
    const tile_y: usize = @intFromFloat(
        std.math.clamp(feet[1] / engine.layout.tile_px, 0, grid.h - 1),
    );
    const ear = self.player.feet_middle();
    if (self.ring.kind == .howl and self.ring.age == echo_ticks)
        game_sound.put(self, .howl, echo_gain, listener.forest_side(tile_x, tile_y), echo_pitch);
    const heard = ambience.sounds(.{
        .tick = self.tick,
        .hour = self.hour(),
        .water = listener.nearest(overworld.baked.water, ear),
        .buzz = listener.nearest(overworld.baked.buzz, ear),
        .near = overworld.baked.near[tile_y * grid.w + tile_x],
        .forest_pan = listener.forest_side(tile_x, tile_y),
        .weather = self.weather(),
        .at = .{ feet[0], feet[1] },
        .still = self.player.mode == .idle,
        .crowns = crowns,
        .scared = listener.scared(self, ear),
        .howled = if (self.ring.kind == .howl) self.ring.age else ambience.long_ago,
    });
    for (heard.shots.slice()) |shot| {
        game_sound.put(self, shot.sound, shot.gain, shot.pan, shot.pitch);
    }
    self.beds = heard.beds;
    self.room = heard.room;
    self.calls = heard.calls;
    laps.lap(.ambience);
}

fn step_clock(self: *Game) void {
    self.tick += 1;
    self.day_tick = (self.day_tick + 1) % lighting.ticks_per_day;
    if (self.day_tick == 0) self.day += 1;
    const rain = self.weather().rain();
    const rate: f32 = if (rain > self.vitals.wetness) soak_per_tick else -dry_per_tick;
    const vitals = &self.vitals;
    vitals.wetness = std.math.clamp(vitals.wetness + rate, 0, @max(rain, vitals.wetness));
}

fn spend(self: *Game, cost: f32) void {
    self.vitals.stamina = @max(0, self.vitals.stamina - cost);
    self.vitals.stamina_rest = stamina_rest_ticks;
}

fn regen_stamina(self: *Game) void {
    if (self.player.mode == .attack or self.player.mode == .roll) return;
    if (self.vitals.stamina_rest > 0) {
        self.vitals.stamina_rest -= 1;
        return;
    }
    const full: f32 = @floatFromInt(self.skilltree.vessel);
    self.vitals.stamina = @min(full, self.vitals.stamina + stamina_regen);
}

fn regen_mana(self: *Game) void {
    const full: f32 = @floatFromInt(self.skilltree.vessel);
    self.vitals.mana = @min(full, self.vitals.mana + mana_per_tick);
}

pub fn near_well(self: *const Game) bool {
    const feet = self.player.feet_middle();
    for (overworld.baked.interactable_pos, overworld.baked.interactable_kind) |pos, kind| {
        if (kind != .well) continue;
        const box = interactables.foot(kind, pos);
        const to_well = feet - engine.vecmath.middle(box);
        if (@reduce(.Add, to_well * to_well) <= well_reach_px * well_reach_px) return true;
    }
    return false;
}

pub fn wade(self: *const Game) flora.Wade {
    if (self.player.ledge_hop != null) return .none;

    return flora.wade_at(&overworld.baked.tall, grid.w, self.player.feet_middle());
}

pub fn card_context(self: *const Game) Binder.Context {
    return .{
        .night = lighting.is_night(self.hour()),
        .tall_plants = self.wade().kind != .none,
        .wolf = self.player.form == .wolf,
        .vampire = self.player.form == .vampire,
        .cyborg = self.player.form == .cyborg,
        .blades = self.player.form == .human and !self.player.casts(),
        .lantern = self.inventory.held() == .lantern,
    };
}

/// the levels a weapon has over its first: each a tenth more damage (combat.leveled), a look
pub fn blade_gain(self: *const Game, weapon: combat.Weapon) u2 {
    return self.skilltree.blade_level(weapon) - 1;
}

/// the look the player's blade shows: its level's, where the weapon swings its own blade art
pub fn blade_look(self: *const Game) art_player.sword.BladeLook {
    const weapon = self.player.fighter();
    if (!player_look.own_blade(&self.player)) return 0;
    return self.blade_gain(weapon);
}

fn ledge_hop(self: *Game) void {
    const feet = self.player.feet();
    const below = @Vector(2, f32){ feet[0] + feet[2] / 2, feet[1] + feet[3] + 1 };
    const index = overworld.tile_index(below);
    if (!overworld.baked.ledge[index]) return;
    const row: f32 = @floatFromInt(index / grid.w);
    const land_feet_top = (row + 1) * engine.layout.tile_px + 1;
    self.player.start_hop(land_feet_top - hop_height);
    game_sound.cue(self, .hop, game_sound.sound_kit(self).hop, 0);
}

/// no hurt cool down running and no move that cannot be hit
pub fn hurtable(self: *const Game) bool {
    return self.vitals.hurt_cool == 0 and !self.player.invulnerable();
}

fn hazards(self: *Game) void {
    if (self.vitals.hurt_cool > 0) {
        self.vitals.hurt_cool -= 1;
        return;
    }
    if (self.player.invulnerable()) return;
    const feet = self.player.feet();
    for (overworld.baked.hazards) |box| {
        if (!engine.vecmath.overlaps(feet, box)) continue;
        self.hurt(player_health.half_heart, .{ box[0] + box[2] / 2, box[1] + box[3] / 2 });
        return;
    }
}

// a mob's hit aimed at the player: a worn perk may take it instead
pub fn mob_hit(self: *Game, hp: u16, from: @Vector(2, f32)) void {
    if (Worn.soaks(self, from)) return;
    self.hurt(hp, from);
}

pub fn hurt(self: *Game, hp: u16, from: @Vector(2, f32)) void {
    const middle = self.player.feet_middle();
    const struck = player_health.hit(self.vitals.health, hp);
    self.vitals.health = struck.left;
    self.vitals.hurt_cool = hurt_ticks;
    self.edge.hurt();
    const kit = game_sound.sound_kit(self);
    game_sound.cue(self, .hurt, kit.hurt, 0);
    const last = self.vitals.health > 0 and self.vitals.health <= last_heart;
    if (last) if (kit.hurt_last) |last_sound| {
        game_sound.put(self, last_sound, engine.Mixer.full, 0, 0);
    };
    const away = middle - from;
    const len: @Vector(2, f32) = @splat(@max(engine.vecmath.len(away), 0.01));
    self.player.knock = engine.vecmath.scale(away / len, hurt_knock_speed);
    Worn.knocked(self);
    if (self.player.armored()) {
        self.player.knock = .{ 0, 0 };
    } else if (self.player.mode == .attack) self.player.set_mode(.idle);
    if (struck.died) self.respawn();
}

// this tick's press, else the one tapped in the hit stop just over
fn next_press(self: *Game, actions: controls.Actions) combat.Press {
    const now = self.pressed(actions);
    defer self.stop_press = .none;
    return if (now != .none) now else self.stop_press;
}

fn pressed(self: *const Game, actions: controls.Actions) combat.Press {
    const order = [_]struct { controls.Action, combat.Press }{
        .{ .roll, .roll }, .{ .parry, .parry }, .{ .heavy, .heavy }, .{ .attack, .light },
    };
    for (order) |pair| {
        if (actions.contains(pair[0]) and !self.prev.contains(pair[0])) return pair[1];
    }
    return .none;
}

pub fn axis(
    actions: controls.Actions,
    prev: controls.Actions,
    negative: controls.Action,
    positive: controls.Action,
) i8 {
    const negative_edge = actions.contains(negative) and !prev.contains(negative);
    const positive_edge = actions.contains(positive) and !prev.contains(positive);
    return @as(i8, @intFromBool(positive_edge)) - @intFromBool(negative_edge);
}

pub fn hour(self: *const Game) f32 {
    return lighting.hour_of(self.day_tick);
}

pub fn weather(self: *const Game) world_weather.State {
    return self.weather_forced orelse world_weather.at(self.day, self.hour());
}

pub fn set_hour(self: *Game, hours: f32) void {
    const ticks = @mod(hours, 24) * lighting.ticks_per_hour;
    self.day_tick = @intFromFloat(ticks);
}

pub fn teleport(self: *Game, tile_x: i32, tile_y: i32) void {
    self.player.place(
        .{
            @floatFromInt(tile_x * engine.layout.tile_px),
            @floatFromInt(tile_y * engine.layout.tile_px),
        },
    );
}

const test_util = @import("systems/test_util.zig");

// the systems/ tests no tick code reaches; the rest come with the files the tick uses
test {
    _ = @import("systems/world/test_uses.zig");
    _ = @import("systems/world/test_onlooker.zig");
    _ = @import("systems/world/test_interact.zig");
    _ = @import("systems/world/test_ground.zig");
    _ = @import("systems/audio/test_player_sounds.zig");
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
    _ = @import("systems/audio/test_particle_sounds.zig");
    _ = @import("systems/world/test_clouds.zig");
    _ = @import("systems/test_dump.zig");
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
    try t.expect(game.sounds.contains(.tired) and game.hint == .no_ring and game.hint_t <= 1);
    _ = game.inventory.add(.animal_ring, 1);
    game.step(test_util.press(.left_hand));
    game.step(.empty);
    game.step(test_util.press(.morph));
    try t.expect(game.player.mode == .morph and game.player.morph_to == .leopard);
}

test "dev start: every ring, scroll and class, the moon-ring active, their branches open" {
    const t = std.testing;
    var game = Game.init_plain();
    try t.expect(game.inventory.ring() == null and !game.skilltree.branch_open(.wolf));
    try t.expect(game.skilltree.branch_open(.blade) and !game.inventory.owned.contains(.shears));
    game.dev_items();
    try t.expectEqual(@as(?items.Id, .moon_ring), game.inventory.held());
    try t.expectEqual(@as(usize, combat.in_hand), game.inventory.owned.count());
    const Weapon = combat.Weapon;
    try t.expectEqual([3]?Weapon{ .hedgecutter, .moon, .fire }, game.inventory.right.slots);
    try t.expect(game.skilltree.branch_open(.vampire));
}
