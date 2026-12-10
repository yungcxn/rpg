//! the whole game state of one run: player, world, machines, menus and the tick that steps them
// FIXME: a hub of 962 lines that also holds what other files own: the tick, the menus, the
// sound helpers, weapon tables, hud math, tile math, respawn; each FIXME below moves one out,
// so Game keeps its state and the phase order of the tick

const std = @import("std");
const art = @import("art/art.zig");
// FIXME: five _mod suffixes (world_mod, weather_mod, robots_mod, ui_mod, kit_mod) because a
// field or method took the module's name; and Game/Robots.zig beside machines/robots.zig: two
// files, one name. Plain module names, the fields and Game/ files named for what they hold
const world_mod = @import("land/world.zig");
const Player = @import("player/Player.zig");
const input = @import("player/input.zig");
const lighting = @import("land/lighting.zig");
const dialogue = @import("ui/dialogue.zig");
const voice = @import("audio/voice.zig");
const items = @import("player/items.zig");
const sfx = @import("audio/sfx.zig");
const ambience = @import("audio/ambience.zig");
const weather_mod = @import("land/weather.zig");
const robots_mod = @import("machines/robots.zig");
const combat = @import("fight/combat.zig");
const particles = @import("land/particles.zig");
const air = @import("land/air.zig");
const tripod = @import("machines/tripod.zig");
const sight = @import("machines/sight.zig");
const ui_mod = @import("ui/ui.zig");
const kit_mod = @import("audio/kit.zig");
const Tree = @import("player/tree.zig");
const health_rules = @import("player/health.zig");
const flora = @import("land/flora.zig");
const perf = @import("dev/perf.zig");
pub const Cards = @import("player/cards.zig");
const Drift = @import("land/Drift.zig");
pub const Perks = @import("Game/Perks.zig");

const Game = @This();
pub const Reach = @import("Game/Reach.zig");
pub const Bag = @import("player/Bag.zig");
const Steps = @import("Game/Steps.zig");
const DashFx = @import("Game/DashFx.zig");
const VampireChange = @import("Game/VampireChange.zig");
const Leopard = @import("Game/Leopard.zig");
const Cyborg = @import("Game/Cyborg.zig");
const Hits = @import("Game/Hits.zig");
// FIXME: re-exports with one or no outside user turn Game into a namespace: overlap (only
// Game/Robots), cable_end (only scene/lights), robot_sounds (none), wreck_sound and
// machine_sound (Hits, tests/machines): the users import the owner; Spear, Talk, Sounds are
// pub with no user outside Game
pub const overlap = Hits.overlap;
const Effects = @import("Game/Effects.zig");
pub const cable_end = Effects.cable_end;
const Carry = @import("Game/Carry.zig");
pub const Grip = Carry.Grip;
const HeartPieces = @import("Game/HeartPieces.zig");
const Robots = @import("Game/Robots.zig");
pub const Uses = @import("Game/Uses.zig");
pub const Annoy = @import("Game/Annoy.zig");
pub const Status = @import("Game/Status.zig");
pub const Shots = @import("Game/Shots.zig");
const Moon = @import("Game/Moon.zig");
const Fallow = @import("Game/Fallow.zig");
const Dreck = @import("Game/Dreck.zig");
const Shears = @import("Game/Shears.zig");
pub const Boulderhead = @import("Game/Boulderhead.zig");
const Knocks = @import("Game/Knocks.zig");
pub const WellChain = @import("Game/WellChain.zig");
pub const Spear = @import("Game/Spear.zig");
pub const Clouds = @import("Game/Clouds.zig");
pub const Hedge = @import("Game/Hedge.zig");
pub const Zaps = @import("Game/Zaps.zig");
pub const Fire = @import("Game/Fire.zig");
pub const Thunder = @import("Game/Thunder.zig");
const robot_sound_table = @import("machines/robots/sounds.zig");
pub const robot_sounds = robot_sound_table.robot_sounds;
pub const wreck_sound = robot_sound_table.wreck_sound;
pub const machine_sound = robot_sound_table.machine_sound;

// FIXME: 31 tuning constants, many of other files, sit in the hub: step_wander, step_quiet,
// winded_after, winded_ticks (Steps), apple_every_bush, apple_every_pot (Carry), howl_radius
// (Hits), wet_ground (Effects, Steps), talk_reach_px (Reach), the shake and stop ticks (Hits,
// Robots): each moves to its owner, Game keeps only what the tick itself uses; well_reach_px
// and tripod_feet_dy are pub with no outside user
pub const ticks_per_second = 60;
const last_heart = 2;
pub const hurt_ticks = 60;
const hurt_knock_speed = 3.0;
pub const hit_stop_ticks = 3;
pub const impact_ticks = 2;
pub const shake_ticks = 6;
pub const parry_stop_ticks = 5;
pub const wolf_max = 40.0 * 60.0;
pub const wolf_min = wolf_max / 4.0;
pub const howl_radius = 56.0;
pub const stamina_rest_ticks = 40;
const stamina_regen = 1.2;
pub const wet_ground = 0.3;
const soak_per_tick = 1.0 / 600.0;
const dry_per_tick = 1.0 / (2.0 * lighting.ticks_per_hour);
pub const step_wander = 5;
pub const step_quiet = 6;
pub const hit_wander = 16;
pub const leap_shake = 4;
pub const leap_shake_charged = 7;
pub const winded_after = 3 * ticks_per_second;
pub const winded_ticks = 3 * ticks_per_second;
const echo_ticks = 24;
pub const echo_gain = 101;
const echo_pitch = -15;
pub const talk_reach_px = 12;
pub const well_reach_px = 40;
const hop_height = 24;
pub const apple_every_bush = 4;
pub const apple_every_pot = 3;

pub const Talk = @import("Game/Talk.zig");
pub const Sounds = @import("Game/Sounds.zig");
const Swing = @import("Game/Swing.zig");
pub const Ring = @import("Game/Ring.zig");
const Hush = @import("Game/Hush.zig");
pub const Dummy = @import("Game/Dummy.zig");
pub const Onlooker = @import("Game/Onlooker.zig");

// FIXME: imports resume after the constants (Talk, Sounds, Swing ...) and machine body data
// (feet_dy, read by Hits, Robots, Perks, Zaps, Hedge) lives here: feet_dy belongs to the
// robot kind table in machines/, the imports in one block at the top
pub const robot_feet_dy = 8;
pub const tripod_feet_dy = 17;

pub fn feet_dy(kind: robots_mod.Kind) f32 {
    return if (kind == .tripod) tripod_feet_dy else robot_feet_dy;
}
comptime {
    const follow = tripod.beam.follow;
    if (!(follow > Player.run_speed and follow < Player.roll_speed))
        @compileError("the beam must outrun a run and lose a roll");
}
const roll_kick_ticks = 4;

// FIXME: 75 fields in one flat list in no order: menus, the player's vitals (health, stamina,
// stamina_rest, mana, wolf_time, wetness, winded, hurt_cool), one field per weapon system,
// world progress (gone, taken, pieces_taken, used, gifts), the tick's sound out (sounds,
// beds, room, calls): group them into a few named structs, so the coming state dump and a
// reader see the parts
world: *const world_mod.World,
solid: world_mod.Solid,
gone: std.StaticBitSet(world_mod.max_objects) = .empty,
carry: ?usize = null,
shot: ?Carry.Shot = null,
grip: ?Carry.Grip = null,
hold: Carry.Hold = .{},
drops: [Carry.max_drops]Carry.Drop = @splat(.{}),
parts: particles.Pool = .{},
drift: Drift = .{},
blade_was_out: bool = false,
swing: Swing = .{},
edge: combat.Edge = .{},
tick: u32 = 0,
day_tick: u32 = lighting.start_hour * lighting.ticks_per_hour,
day: u32 = 0,
weather_forced: ?weather_mod.State = null,
stamina: f32 = Tree.start_stamina,
stamina_rest: u32 = 0,
mana: f32 = combat.max_mana,
wolf_time: f32 = wolf_max,
shots: Shots = .{},
hedge: Hedge = .{},
well: WellChain = .{},
// the machines the spear's rake has caught this round (Game/Spear.zig)
spear: Spear = .{},
shears: Shears.Run = .{},
boulder: Boulderhead = .{},
knocks: Knocks = .{},
zaps: Zaps = .{},
thunder: Thunder = .{},
fire_circle: Fire.Circle = .{},
robots: robots_mod.Robots = .{},
hit_stop: u8 = 0,
// a combat press tapped while the hit stop froze the hands: it goes in as the stop ends
stop_press: combat.Press = .none,
shake: u8 = 0,
impact: u8 = 0,
ring: Ring = .{},
hush: Hush = .{},
dummy: Dummy = .{},
princess: Onlooker = .{},
gifts: std.EnumSet(dialogue.reactions.Person) = .empty,
wetness: f32 = 0,
player: Player,
prev: input.Actions = .empty,
talk: ?Talk = null,
inventory: items.Inventory = .{},
// the one line hint under the pickup toast: what a new hand thing does, or why the morph key
// did nothing; the teaching ones show once
hint: Hint = .ring,
hint_t: u8 = ui_mod.toast_ticks,
taught: std.EnumSet(Hint) = .empty,
tree: Tree = .start(),
taken: std.StaticBitSet(world_mod.max_pickups) = .empty,
pieces_taken: std.StaticBitSet(world_mod.max_heart_pieces) = .empty,
used: std.StaticBitSet(world_mod.max_things) = .empty,
// FIXME: four open flags (bag_open, menu_open, tree_open, cards_open) that with_arrows, menu(),
// step_ui and main's pad.context each test by hand; menu() lets the tree and the cards open
// over the pause menu, else they are one at a time: one window: ?Window (bag, menu, tree,
// cards), plus the menu under it if that stacking is meant (ask)
bag_open: bool = false,
bag: Bag = .{},
ui: ui_mod.State = .{},
menu_open: bool = false,
tree_open: bool = false,
tree_menu: Tree.Menu = .{},
cards: Cards = .start(),
cards_open: bool = false,
cards_menu: Cards.Menu = .{},
perks: Perks = .{},
quit: bool = false,
health: u8 = Tree.start_health,
hurt_cool: u16 = 0,
winded: u16 = 0,
stepped_at: u32 = 0,
foot_next: u1 = 0,
sounds: Sounds = .empty,
beds: ambience.Levels = .initFill(.{}),
room: ambience.Room = .{},
calls: ambience.Calls = .{},
uses: Uses = .{},
statuses: Status = .{},

pub const Hint = enum { ring, scroll, cycle, use, no_ring, cold_ring };

pub fn init(world: *const world_mod.World) Game {
    var game = init_with(world, .start());
    if (Tree.dev_start) game.dev_items();
    return game;
}

// every hand thing for play and tests: the lantern, all rings (three in the quickslots, the
// rest in the bag) and the scrolls, no toast for them
fn dev_items(self: *Game) void {
    const all = [_]items.Item{
        .moon_ring,   .plated_ring,    .lantern,     .blood_ring,
        .animal_ring, .thunder_scroll, .fire_scroll,
    };
    for (all) |it| _ = self.inventory.add(it, 1);
    self.sync_strains();
    for (all) |it| self.ui.hud.counts.set(it, 1);
}

// the tree opens a form's branch once its ring is owned
fn sync_strains(self: *Game) void {
    for (std.enums.values(Tree.Form)) |strain| {
        self.tree.strains.setPresent(strain, self.inventory.has(items.ring_of(strain)));
    }
}

pub fn teach(self: *Game, h: Hint) void {
    const once = h != .no_ring and h != .cold_ring;
    if (once and self.taught.contains(h)) return;
    self.taught.insert(h);
    self.hint = h;
    self.hint_t = 0;
}

pub fn step(self: *Game, raw: input.Actions) void {
    self.step_hands(self.with_arrows(raw));
}

// in a window the arrows browse, as the d-pad does; in the world up and down do nothing yet
fn with_arrows(self: *const Game, raw: input.Actions) input.Actions {
    if (!(self.menu_open or self.bag_open or self.tree_open or self.cards_open)) return raw;
    var out = raw;
    if (raw.contains(.left_hand)) out.insert(.left);
    if (raw.contains(.swap)) out.insert(.right);
    if (raw.contains(.browse_up)) out.insert(.up);
    if (raw.contains(.browse_down)) out.insert(.down);
    return out;
}

// the bag key opens it; in it the bag key and Esc go back (a carried thing first), the
// arrows move the cursor, E lifts and drops or eats food
fn step_bag(self: *Game, key: bool, esc: bool, nav: [2]i8, use: bool) void {
    if (!self.bag_open) {
        self.bag_open = true;
        self.bag = .opened(&self.inventory);
        self.ui.cursor = .{};
        self.sounds.insert(.bag_open);
        return;
    }
    const was = Bag.px_of(self.bag.at);
    const ev: Bag.Event = if (key or esc)
        self.bag.back()
    else if (nav[0] != 0 or nav[1] != 0)
        self.bag.nav(nav, &self.inventory)
    else if (use)
        self.bag.press(&self.inventory)
    else
        .none;
    switch (ev) {
        .none => {},
        .moved => {
            const now = Bag.px_of(self.bag.at);
            self.ui.cursor.glide(.{ now[0] - was[0], now[1] - was[1] });
        },
        .lifted, .dropped, .put_back => {
            self.sounds.insert(.switch_item);
            self.ui.cursor.used = 0;
        },
        .refused => self.sounds.insert(.clunk),
        .use => Reach.eat(self, Bag.food_index(&self.inventory, self.bag.at).?),
        .close => {
            self.bag_open = false;
            self.sounds.insert(.bag_close);
        },
    }
}

pub fn init_plain(world: *const world_mod.World) Game {
    return init_with(world, .{});
}

fn init_with(world: *const world_mod.World, tree: Tree) Game {
    var solid = world.solid;
    for (world.obj_pos) |p| solid[tile_index(p)] = true;
    var robots: robots_mod.Robots = .init(world.robot_homes, world.robot_kinds);
    robots.cover = &world.cover;
    return .{
        .world = world,
        .player = .init(world.spawn),
        .solid = solid,
        .robots = robots,
        .tree = tree,
        .health = tree.max_health,
        .stamina = @floatFromInt(tree.stamina_max),
    };
}

pub fn add_heart_piece(self: *Game) void {
    const was = self.tree.max_health;
    self.tree.add_heart_piece();
    if (self.tree.max_health > was) self.health = self.tree.max_health;
}

pub fn add_stamina_piece(self: *Game) void {
    const was = self.tree.stamina_max;
    self.tree.add_stamina_piece();
    if (self.tree.stamina_max > was) self.stamina = @floatFromInt(self.tree.stamina_max);
}

pub fn bar_fill_total(stamina_max: u16) u8 {
    const middles = health_rules.bar_middles(stamina_max);
    return art.stamina.fill_px[0] + art.stamina.fill_px[2] + middles * art.stamina.fill_px[1];
}

pub fn stamina_px(stamina: f32, stamina_max: u16) u8 {
    const share = std.math.clamp(stamina / @as(f32, @floatFromInt(stamina_max)), 0, 1);
    return @intFromFloat(@round(share * @as(f32, @floatFromInt(bar_fill_total(stamina_max)))));
}

pub fn tile_index(p: [2]f32) usize {
    const tx: usize = @intFromFloat(@max(p[0], 0) / art.tile_px);
    const ty: usize = @intFromFloat(@max(p[1], 0) / art.tile_px);
    const row: usize = @min(ty, world_mod.h - 1);
    const col: usize = @min(tx, world_mod.w - 1);
    return row * world_mod.w + col;
}

pub fn tile_under_feet(self: *const Game) usize {
    return tile_index(self.player.feet_middle());
}

pub fn hear(self: *const Game, sink: anytype) void {
    const sound = &self.sounds;
    var it = sound.iterator();
    while (it.next()) |s| {
        sink.play(sfx.clip(s), sound.gain_of(s), sound.pan_of(s), sound.pitch_of(s));
    }
    sink.set_levels(&self.beds.values);
    sink.set_room(self.room);
    for (self.calls.slice()) |c| sink.play_call(c);
}

// FIXME: step_hands is the whole tick (280 lines: menus, hit stop, input edges, hands, the
// player, nine weapon systems, machines, particles, sound, clock, wetness), not the hands:
// name it tick and split it into its phases, one fn each with its perf lap; the clear of
// sounds and calls is written three times (here, hit stop, menu): once at the tick start
fn step_hands(self: *Game, actions: input.Actions) void {
    defer perf.lap(.world);
    defer self.step_ui();
    if (self.menu(actions)) return;
    self.impact -|= 1;
    if (self.hit_stop > 0) {
        self.hit_stop -= 1;
        const tapped = self.pressed(actions);
        if (tapped != .none) self.stop_press = tapped;
        self.shake -|= 1;
        self.sounds = .empty;
        self.calls = .{};
        return;
    }
    if (Perks.rewinding(self)) return;
    self.shake -|= 1;
    self.ring.step();
    self.hush.step();
    self.dummy.step();
    self.princess.step(.princess, self.player.form, Reach.near_princess(self));
    self.parts.seed(self.tick);
    self.parts.step();
    perf.lap(.particles);
    const interact = actions.contains(.interact) and !self.prev.contains(.interact);
    const cycle = actions.contains(.left_hand) and !self.prev.contains(.left_hand);
    const bag = actions.contains(.bag) and !self.prev.contains(.bag);
    const esc = actions.contains(.menu) and !self.prev.contains(.menu);
    const nav = [2]i8{
        axis(actions, self.prev, .left, .right),
        axis(actions, self.prev, .up, .down),
    };
    var in: Player.Input = .{
        .x = @intCast(axis(actions, .empty, .left, .right)),
        .y = @intCast(axis(actions, .empty, .up, .down)),
        .run = actions.contains(.run),
        .press = self.next_press(actions),
        .attack_held = actions.contains(.attack),
        .heavy_held = actions.contains(.heavy),
        .swap = actions.contains(.swap) and !self.prev.contains(.swap),
        .cycle = self.inventory.right,
        .morph = actions.contains(.morph) and !self.prev.contains(.morph),
        .ring = if (self.inventory.ring()) |r| r.form else null,
    };
    self.prev = actions;
    self.sounds = .empty;
    self.calls = .{};
    if (cycle and self.talk == null and !self.bag_open) {
        self.inventory.cycle_held();
        self.sounds.insert(.switch_item);
        self.teach(.cycle);
    }
    if (self.talk) |*t| {
        in = .{};
        if (t.step()) |i| if (voice.blip(t.speech.speaker, t.full_text(), i)) |b| {
            self.sounds.insert(b.sound);
            self.sounds.set_gain(b.sound, b.gain);
            self.sounds.set_pitch(b.sound, b.pitch);
        };
        if (interact) {
            const page = t.page;
            if (!t.press()) self.talk = null;
            if (self.talk == null or self.talk.?.page != page) self.sounds.insert(.page);
        }
    } else if (bag or self.bag_open) {
        in = .{};
        self.step_bag(bag, esc, nav, interact);
    } else if (interact and self.carry != null) {
        Carry.throw(self);
        in = .{};
    } else if (interact) {
        if (Carry.object_in_reach(self)) |i| {
            Carry.lift(self, i);
            in = .{};
        } else if (Reach.pickup_in_reach(self)) |i| {
            const it = self.world.pickup_item[i];
            const about = items.info.get(it);
            if (self.inventory.add(it, 1)) {
                self.taken.set(i);
                self.sounds.insert(.pickup);
                if (about.ring != null) self.teach(.ring);
                if (about.scroll != null) self.teach(.scroll);
                if (about.effect != .none) self.teach(.use);
            }
            in = .{};
        } else if (Reach.thing_in_reach(self)) |i| {
            Reach.use_thing(self, i);
            in = .{};
        } else if (Reach.can_talk(self)) {
            Reach.talk_to(self, .princess);
            self.sounds.insert(.page);
            in = .{};
        } else if (Uses.use_held(self)) {
            in = .{};
        }
    }
    if (self.carry != null) in.press = .none;
    if (self.grip != null) in = .{};
    if (self.hold.lift > 0) in = .{ .x = 0, .y = 0, .wade = in.wade };
    in.tired = self.stamina <= 0;
    in.mana = self.mana;
    in.riposte_ok = Hits.riposte_target(self) != null;
    const changed = self.player.form != .human;
    if (in.morph and !changed and in.ring != null and self.wolf_time < wolf_min) {
        in.morph = false;
        self.cue(.tired, self.kit().tired, 0);
    }
    const forced = changed and self.wolf_time <= 0 and self.player.mode != .morph;
    if (forced) in.morph = true;
    in.wade = self.world.shallow[self.tile_under_feet()];
    in.carry = Clouds.mist_carry(self);
    if (in.y > 0 and self.player.hop == null and self.player.mode != .roll) self.ledge_hop();
    const frame = self.player.frame();
    const strode = self.player.mode == .walk or self.player.mode == .run;
    const was_facing = self.player.dir;
    const rolling = self.player.mode == .roll;
    const hopping = self.player.hop != null;
    const ran = self.player.running;
    // a striding move held on starts over each stride's time unheard: its footfalls carry it
    const striding: ?combat.Move = if (self.player.mode == .attack and self.player.pose().strides)
        self.player.move
    else
        null;
    self.player.scariness = self.tree.level(.scariness);
    self.player.arm_levels = Cyborg.levels(self);
    Perks.roll_out(self, in.press);
    self.player.update(in, &self.solid);
    DashFx.step(self, rolling);
    Perks.moved(self);
    VampireChange.step(self);
    Leopard.step(self);
    perf.lap(.player);
    const k = self.kit();
    if (self.player.mode == .roll) Carry.cut_bush_ahead(self);
    Carry.collect_drops(self);
    HeartPieces.touch(self);
    Carry.step(self);
    const dash_over = rolling and (self.player.mode != .roll or self.player.events.rolled);
    const hop_over = hopping and self.player.hop == null;
    if (k.lands and (dash_over or hop_over)) Steps.step_sound(self, 1, sfx.full);
    if (dash_over) if (k.dash_land) |c| self.cue(.thud, c, 0);
    if (self.player.events.rolled) {
        self.cue(.roll, k.roll, 0);
        self.spend(self.player.shape().dash_cost);
        Effects.kick_up_ground(self, self.player.feet_middle(), Effects.behind_roll(self), 0.7, 3);
    } else if (self.player.mode == .roll and self.player.mode_ticks % roll_kick_ticks == 0) {
        Effects.kick_up_ground(self, self.player.feet_middle(), Effects.behind_roll(self), 0.5, 1);
    }
    if (self.player.events.morphing and !VampireChange.active(self)) {
        const change: sfx.Sfx = if (self.player.morph_to == .human) .morph_out else .morph_in;
        self.sounds.insert((if (forced) k.torn else null) orelse change);
        const me = self.player.sprite();
        const mid = [2]f32{ me.x + art.tile_px / 2, me.y + art.tile_px };
        Effects.burst_off(self, .tuft, mid, world_mod.bottom(me), 10, 0.8);
    }
    if (self.player.mode != .morph) {
        const drain = self.player.shape().drain;
        self.wolf_time = std.math.clamp(self.wolf_time - drain, 0, wolf_max);
    }
    if (self.player.events.denied) self.cue(.tired, k.tired, 0);
    if (self.player.events.no_ring) {
        self.cue(.tired, k.tired, 0);
        self.teach(if (self.inventory.ring() != null) .cold_ring else .no_ring);
    }
    if (self.player.events.swapped) self.sounds.insert(.switch_item);
    if (self.player.events.started) |m| {
        const spec = self.player.spec();
        const own = Cyborg.release_sound(self.player.fighter(), m);
        const swing = own orelse Hits.swing_of(self.player.fighter(), spec.motion);
        const again = striding == m;
        if (m != .parry and spec.cast == .none and !again) self.cue(swing, k.strike.get(m), 0);
        self.edge.started(self.player.fighter(), m, self.tick);
        if (self.player.events.spend > 0) self.spend(self.player.events.spend);
        self.mana -= spec.mana;
        self.swing = .{};
    }
    // FIXME: each weapon is spread over combat.Weapon, class_of below, a Game/ file, a Game
    // field, a hand placed step call here, the test list and the respawn reset (which resets
    // only boulder.roll): a new weapon touches seven places. A comptime table of weapon
    // systems (state, step, blade, reset) walked by inline for keeps the order in one place
    Shears.step(self);
    const blade = WellChain.blade(self, Spear.blade(self, self.player.sword_box()));
    if (blade) |box| Hits.strike(self, box);
    WellChain.step(self, blade);
    Boulderhead.step(self, blade);
    Spear.step(self);
    const moon = self.player.fighter() == .moon;
    if (moon and !self.blade_was_out) if (blade) |box| {
        Moon.leave_mist(self, box);
        Moon.slam(self, box);
    };
    Fallow.step(self);
    Dreck.step(self);
    Fire.step(self);
    Thunder.step(self);
    const pounce = self.player.spec().motion == .pounce;
    if (pounce and blade != null and !self.blade_was_out) {
        if (k.leap) |c| self.cue(.roll, c, 0);
        const roar = if (self.player.move == .charged) k.roar else null;
        if (roar) |r| self.put(r, sfx.full, 0, Steps.wander(self, hit_wander));
    }
    const charging = self.player.move == .charge;
    if (self.blade_was_out and blade == null and pounce and !charging) {
        const f = self.player.feet();
        const paws = [2]f32{ f[0] + f[2] / 2, f[1] + f[3] + 1 };
        Effects.kick_up_ground(self, paws, 0, std.math.pi, 4);
        self.parts.burst(.clod, paws, 1, 5, 1.3, 1.3);
        if (k.landing) |c| self.cue(.thud, c, 0);
        if (k.lands) Steps.step_sound(self, 0, sfx.full);
        const jolt: u8 = if (self.player.move == .charged) leap_shake_charged else leap_shake;
        self.shake = @max(self.shake, jolt);
    }
    self.blade_was_out = blade != null;
    Steps.charge_growl(self);
    Cyborg.hold(self);
    Hits.cast(self, self.player.cast_now());
    Shots.step(self);
    var drops: [Status.capacity]Status.Drop = undefined;
    for (self.statuses.tick(&drops)) |d| Uses.dropped(self, d);
    Uses.step(self);
    perf.lap(.world);
    Knocks.step(self);
    Robots.step(self);
    Hedge.step(self);
    Zaps.step(self);
    perf.lap(.robots);
    Clouds.step(self);
    perf.lap(.particles);
    self.regen_stamina();
    Steps.breathe(self, ran);
    Steps.footfalls(self, frame, strode, was_facing);
    Effects.spawn_cable_sparks(self);
    Effects.spawn_drips(self);
    Effects.spawn_embers(self);
    Effects.spawn_status_parts(self);
    const crowns = air.spawn(&self.parts, self.world, .{
        .tick = self.tick,
        .at = self.player.feet_middle(),
        .hour = self.hour(),
        .weather = self.weather(),
    });
    perf.lap(.particles);
    self.hazards();
    const f = self.player.feet();
    const tx: usize = @intFromFloat(std.math.clamp(f[0] / art.tile_px, 0, world_mod.w - 1));
    const ty: usize = @intFromFloat(std.math.clamp(f[1] / art.tile_px, 0, world_mod.h - 1));
    const listener = self.player.feet_middle();
    if (self.ring.is_howl and self.ring.age == echo_ticks)
        self.put(.howl, echo_gain, Steps.forest_side(tx, ty), echo_pitch);
    const heard = ambience.sounds(.{
        .tick = self.tick,
        .hour = self.hour(),
        .water = Steps.nearest(self.world.water, listener),
        .buzz = Steps.nearest(self.world.buzz, listener),
        .near = self.world.near[ty * world_mod.w + tx],
        .forest_pan = Steps.forest_side(tx, ty),
        .weather = self.weather(),
        .at = .{ f[0], f[1] },
        .still = self.player.mode == .idle,
        .crowns = crowns,
        .scared = Steps.scared(self, listener),
        .howled = if (self.ring.is_howl) self.ring.age else ambience.long_ago,
    });
    for (heard.shots.slice()) |s| self.put(s.sound, s.gain, s.pan, s.pitch);
    self.beds = heard.beds;
    self.room = heard.room;
    self.calls = heard.calls;
    perf.lap(.ambience);
    self.tick += 1;
    self.day_tick = (self.day_tick + 1) % lighting.ticks_per_day;
    if (self.day_tick == 0) self.day += 1;
    const rain = self.weather().rain();
    const rate: f32 = if (rain > self.wetness) soak_per_tick else -dry_per_tick;
    self.wetness = std.math.clamp(self.wetness + rate, 0, @max(rain, self.wetness));
}

// FIXME: helpers of other types: facing_vec and facing_angle are art.Dir methods (11 and 3
// users), tile_index is the world's (8 users), bar_fill_total and stamina_px are the hud's
// (view/scene/hud.zig and step_ui below): move each to its type
pub fn facing_vec(d: art.Dir) [2]f32 {
    return switch (d) {
        .down => .{ 0, 1 },
        .up => .{ 0, -1 },
        .right => .{ 1, 0 },
        .left => .{ -1, 0 },
    };
}

pub fn facing_angle(d: art.Dir) f32 {
    const v = facing_vec(d);
    return std.math.atan2(v[1], v[0]);
}

fn spend(self: *Game, cost: f32) void {
    self.stamina = @max(0, self.stamina - cost);
    self.stamina_rest = stamina_rest_ticks;
}

fn regen_stamina(self: *Game) void {
    if (self.player.mode == .attack or self.player.mode == .roll) return;
    if (self.stamina_rest > 0) {
        self.stamina_rest -= 1;
        return;
    }
    const full: f32 = @floatFromInt(self.tree.stamina_max);
    self.stamina = @min(full, self.stamina + stamina_regen);
}

fn menu(self: *Game, actions: input.Actions) bool {
    const toggle = actions.contains(.menu) and !self.prev.contains(.menu);
    const quit = actions.contains(.quit) and !self.prev.contains(.quit);
    // in the bag Esc / options is its back key
    if (self.bag_open and !self.menu_open) return false;
    const tree = actions.contains(.tree) and !self.prev.contains(.tree);
    const binder = actions.contains(.cards) and !self.prev.contains(.cards);
    const open = self.menu_open or self.tree_open or self.cards_open;
    if (!toggle and !tree and !binder and !open) return false;
    self.sounds = .empty;
    self.calls = .{};
    if (self.tree_open) {
        self.step_tree(actions, toggle or tree);
    } else if (self.cards_open) {
        self.step_cards(actions, toggle or binder);
    } else if (toggle) {
        self.menu_open = !self.menu_open;
        self.sounds.insert(if (self.menu_open) .bag_open else .bag_close);
    } else if (tree) {
        self.tree_open = true;
        self.tree_menu.open();
        self.sounds.insert(.tree_rise);
        self.sounds.insert(.tree_breath);
    } else if (binder) {
        self.cards_open = true;
        self.cards_menu.open();
        self.sounds.insert(.bag_open);
    } else if (quit) {
        self.quit = true;
    }
    self.prev = actions;
    return self.menu_open or toggle;
}

fn step_tree(self: *Game, actions: input.Actions, leave: bool) void {
    if (leave) {
        self.tree_open = false;
        self.sounds.insert(.bag_close);
        return;
    }
    const confirm = actions.contains(.interact);
    const ev = self.tree_menu.step(&self.tree, .{
        .dir = .{ axis(actions, self.prev, .left, .right), axis(actions, self.prev, .up, .down) },
        .confirm = confirm,
        .confirm_edge = confirm and !self.prev.contains(.interact),
    });
    if (ev.moved) self.sounds.insert(.switch_item);
    if (ev.refused) self.sounds.insert(.tree_knock);
    if (ev.bought != null) self.sounds.insert(.level_up);
}

fn step_cards(self: *Game, actions: input.Actions, leave: bool) void {
    const picking = self.cards_menu.picking != null;
    if (leave and !picking) {
        self.cards_open = false;
        self.sounds.insert(.bag_close);
        return;
    }
    const confirm = actions.contains(.interact) and !self.prev.contains(.interact);
    const ev = self.cards_menu.step(&self.cards, self.near_well(), .{
        .dir = .{ axis(actions, self.prev, .left, .right), axis(actions, self.prev, .up, .down) },
        .confirm = confirm,
        .back = leave,
    });
    if (ev.moved) self.sounds.insert(if (ev.page_turned) .page else .switch_item);
    if (ev.lifted or ev.took_off) self.sounds.insert(.sleeve_crinkle);
    if (ev.snapped) self.sounds.insert(.card_snap);
    if (ev.refused) self.sounds.insert(.tree_knock);
}

pub fn near_well(self: *const Game) bool {
    const feet = self.player.feet_middle();
    for (self.world.thing_pos, self.world.thing_kind) |p, k| {
        if (k != .well) continue;
        const r = world_mod.thing_foot(k, p);
        const dx = feet[0] - (r[0] + r[2] / 2);
        const dy = feet[1] - (r[1] + r[3] / 2);
        if (dx * dx + dy * dy <= well_reach_px * well_reach_px) return true;
    }
    return false;
}

pub fn wade(self: *const Game) flora.Wade {
    if (self.player.hop != null) return .none;

    return flora.wade_at(&self.world.tall, world_mod.w, self.player.feet_middle());
}

pub fn card_context(self: *const Game) Cards.Context {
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

// the tree class a weapon levels with (kb/design.txt blade levels); scrolls and forms have none
fn class_of(w: combat.Weapon) ?Tree.Class {
    return switch (w) {
        .rusty => .hedgecutter,
        .great => .bridgebreaker,
        .saber => .wren,
        .moon => .moon,
        .scythe => .fallow,
        .dreck => .dreck,
        .spear => .reach,
        .daggers => .shears,
        .maul => .boulderhead,
        .chain => .chain,
        .thunder, .fire, .claws, .strikes => null,
        .beam_blue, .beam_red, .beam_green, .cannon, .punch => null,
    };
}

/// the levels a weapon has over its first: each +1 damage and its next look
pub fn blade_gain(self: *const Game, w: combat.Weapon) u2 {
    const class = class_of(w) orelse return 0;
    return self.tree.blade_level(class) - 1;
}

/// the look the player's blade shows: its level's, where the weapon swings its own blade art
pub fn blade_look(self: *const Game) art.sword.BladeLook {
    const w = self.player.fighter();
    if (!self.player.own_blade()) return 0;
    return self.blade_gain(w);
}

fn step_ui(self: *Game) void {
    const u = &self.ui;
    u.talk.set(self.talk != null);
    u.bag.set(self.bag_open);
    u.menu.set(self.menu_open);
    u.step();
    const bar_max = self.tree.stamina_max;
    u.hud.stamina(stamina_px(self.stamina, bar_max), bar_max, self.player.events.denied);
    u.hud.hearts(self.health);
    u.hud.wield(@backingInt(self.player.weapon));
    self.hint_t +|= 1;
    self.sync_strains();
    for (std.enums.values(items.Item)) |it| u.hud.stock(it, self.inventory.count_of(it));
}

fn ledge_hop(self: *Game) void {
    const f = self.player.feet();
    const below = [2]f32{ f[0] + f[2] / 2, f[1] + f[3] + 1 };
    const i = tile_index(below);
    if (!self.world.ledge[i]) return;
    const ty: f32 = @floatFromInt(i / world_mod.w);
    const land_feet_top = (ty + 1) * art.tile_px + 1;
    self.player.start_hop(land_feet_top - hop_height);
    self.cue(.hop, self.kit().hop, 0);
}

pub fn kit(self: *const Game) *const kit_mod.Kit {
    return self.player.shape().kit;
}

// FIXME: the sound helpers (kit, play_at, put, cue, hit_cue, cue_off) are the tick's sound
// out: they belong with Game/Sounds.zig, which holds the set they write
pub fn play_at(self: *Game, s: sfx.Sfx, x: f32) void {
    self.sounds.insert(s);
    self.sounds.set_pan(s, sfx.pan_of(x - self.player.feet_middle()[0]));
}

pub fn put(self: *Game, s: sfx.Sfx, gain: u8, pan: i8, pitch: i8) void {
    self.sounds.put(s, gain, pan, pitch);
}

pub fn cue(self: *Game, base: sfx.Sfx, c: kit_mod.Cue, pan: i8) void {
    self.cue_off(base, c, pan, 0);
}

pub fn hit_cue(self: *Game, base: sfx.Sfx, c: kit_mod.Cue, pan: i8) void {
    self.cue_off(base, c, pan, Steps.wander(self, hit_wander));
}

fn cue_off(self: *Game, base: sfx.Sfx, c: kit_mod.Cue, pan: i8, off: i8) void {
    const side = @as(i16, pan) + Steps.body_pan(self, c.pan);
    const p: i8 = @intCast(std.math.clamp(side, -sfx.side, sfx.side));
    const pitch: i8 = @intCast(std.math.clamp(@as(i16, c.pitch) + off, -127, 127));
    if (c.gain > 0) self.put(c.own orelse base, c.gain, p, pitch);
    if (c.layer) |l| self.put(l, sfx.full, p, off);
}

fn hazards(self: *Game) void {
    if (self.hurt_cool > 0) {
        self.hurt_cool -= 1;
        return;
    }
    if (self.player.invulnerable()) return;
    const f = self.player.feet();
    for (self.world.hazards) |r| {
        if (!Hits.overlap(f, r)) continue;
        self.hurt(1, .{ r[0] + r[2] / 2, r[1] + r[3] / 2 });
        return;
    }
}

// a machine's hit aimed at the player: a worn perk may take it instead
pub fn machine_hit(self: *Game, half_hearts: u8, from: [2]f32) void {
    if (Perks.soaks(self, from)) return;
    self.hurt(half_hearts, from);
}

pub fn hurt(self: *Game, half_hearts: u8, from: [2]f32) void {
    const middle = self.player.feet_middle();
    const struck = health_rules.hit(self.health, half_hearts);
    self.health = struck.left;
    self.hurt_cool = hurt_ticks;
    self.edge.hurt();
    const k = self.kit();
    self.cue(.hurt, k.hurt, 0);
    const last = self.health > 0 and self.health <= last_heart;
    if (last) if (k.hurt_last) |l| self.put(l, sfx.full, 0, 0);
    const dx = middle[0] - from[0];
    const dy = middle[1] - from[1];
    const len = @max(@sqrt(dx * dx + dy * dy), 0.01);
    self.player.knock = .{ dx / len * hurt_knock_speed, dy / len * hurt_knock_speed };
    Perks.knocked(self);
    if (self.player.armored()) {
        self.player.knock = .{ 0, 0 };
    } else if (self.player.mode == .attack) self.player.set_mode(.idle);
    // FIXME: the respawn is inlined in hurt and resets a hand picked few fields: a respawn fn
    // next to init_with, so a new piece of state is reset where the state is made
    if (struck.died) {
        const w = self.player.weapon;
        self.player = .init(self.world.spawn);
        self.player.weapon = w;
        self.health = self.tree.max_health;
        self.mana = combat.max_mana;
        self.wolf_time = wolf_max;
        self.statuses.clear(.player);
        self.boulder.roll = null;
        self.sounds.insert(.respawn);
    }
}

// this tick's press, else the one tapped in the hit stop just over
fn next_press(self: *Game, actions: input.Actions) combat.Press {
    const now = self.pressed(actions);
    defer self.stop_press = .none;
    return if (now != .none) now else self.stop_press;
}

fn pressed(self: *const Game, actions: input.Actions) combat.Press {
    const order = [_]struct { input.Action, combat.Press }{
        .{ .roll, .roll }, .{ .parry, .parry }, .{ .heavy, .heavy }, .{ .attack, .light },
    };
    for (order) |o| if (actions.contains(o[0]) and !self.prev.contains(o[0])) return o[1];
    return .none;
}

fn axis(a: input.Actions, prev: input.Actions, neg: input.Action, pos: input.Action) i8 {
    const n = a.contains(neg) and !prev.contains(neg);
    const p = a.contains(pos) and !prev.contains(pos);
    return @as(i8, @intFromBool(p)) - @intFromBool(n);
}

pub fn hour(self: *const Game) f32 {
    return lighting.hour_of(self.day_tick);
}

pub fn weather(self: *const Game) weather_mod.State {
    return self.weather_forced orelse weather_mod.at(self.day, self.hour());
}

pub fn set_hour(self: *Game, h: f32) void {
    const ticks = @mod(h, 24) * lighting.ticks_per_hour;
    self.day_tick = @intFromFloat(ticks);
}

pub fn teleport(self: *Game, tx: i32, ty: i32) void {
    self.player.place(.{ @floatFromInt(tx * art.tile_px), @floatFromInt(ty * art.tile_px) });
}

// FIXME: the list mixes files the tick already reaches (Status, Shots, Moon, Spear ...) with
// the test_*.zig files only this list reaches: list only the test files (they move with the
// Game/ tests, cx-scan-play)
test {
    _ = Bag;
    _ = Perks;
    _ = Uses;
    _ = Annoy;
    _ = @import("Game/Status.zig");
    _ = @import("Game/test_uses.zig");
    _ = @import("Game/test_util.zig");
    _ = Onlooker;
    _ = @import("Game/test_onlooker.zig");
    _ = @import("Game/test_world.zig");
    _ = @import("Game/test_vampire.zig");
    _ = @import("Game/test_leopard.zig");
    _ = @import("Game/HeartPieces.zig");
    _ = @import("Game/test_fight.zig");
    _ = @import("Game/Shots.zig");
    _ = @import("Game/Moon.zig");
    _ = @import("Game/Fallow.zig");
    _ = @import("Game/Dreck.zig");
    _ = @import("Game/Shears.zig");
    _ = @import("Game/WellChain.zig");
    _ = Spear;
    _ = Boulderhead;
    _ = @import("Game/test_robots.zig");
    _ = @import("Game/test_pigeonhole.zig");
    _ = @import("Game/test_specials.zig");
    _ = @import("Game/test_fatigue.zig");
    _ = @import("Game/test_wolf.zig");
    _ = @import("Game/test_cyborg.zig");
    _ = Cyborg;
    _ = @import("Game/test_particles.zig");
    _ = @import("Game/test_clouds.zig");
}
