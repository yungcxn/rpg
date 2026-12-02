// the simulation: fixed 60 ticks per second, deterministic, no window or gpu involved.
const std = @import("std");
const art = @import("art.zig");
const world_mod = @import("world.zig");
const Player = @import("Player.zig");
const input = @import("input.zig");
const lighting = @import("lighting.zig");
const dialogue = @import("dialogue.zig");
const items = @import("items.zig");
const sfx = @import("sfx.zig");
const ambience = @import("ambience.zig");
const weather_mod = @import("weather.zig");
const robots_mod = @import("robots.zig");
const combat = @import("combat.zig");
const spells = @import("spells.zig");

const Game = @This();

pub const ticks_per_second = 60;
// health in half hearts
pub const max_health = 6;
// after a hit: no more hits for this long (the player blinks)
pub const hurt_ticks = 60;
const knock_speed = 3.0;
const apple_heals = 2;
// a landed hit: world stop and view shake ticks for 1 hp of damage, each more hp adds
// `stop_per_hp` and `shake_per_hp`; a robot going down adds `down_stop`. hits of
// `impact_damage` or more, a robot going down and a parry flash an impact frame
const hit_stop_ticks = 3;
const stop_per_hp = 1;
const shake_per_hp = 2;
const down_stop = 3;
const impact_damage = 3;
pub const impact_ticks = 2;
// a robot's lunge costs a full heart
const robot_hit = 2;
const clink_stop_ticks = 2;
const shake_ticks = 6;
const wobble_ticks = 18;
pub const max_stamina = 100.0;
const roll_cost = 25.0;
const wolf_dash_cost = 15.0;
// a parried lunge: the world holds a little longer than for a hit
const parry_stop_ticks = 5;
// a bolt leaves this far ahead of the feet, this high up (the hand)
const bolt_out = 8.0;
const bolt_up = 10.0;
const nova_sparks = 10;
// wolf time: 40 s full, empty to full in 120 s, a change needs a quarter, a howl costs
// 5 s; the howl staggers robots this close
pub const wolf_max = 40.0 * 60.0;
const wolf_refill = wolf_max / (120.0 * 60.0);
pub const wolf_min = wolf_max / 4.0;
const howl_cost = 5.0 * 60.0;
pub const howl_radius = 56.0;
pub const nova_ticks = 12;
// ticks after a spend before stamina comes back, and how fast it does
const stamina_rest_ticks = 40;
const stamina_regen = 1.2;
// the ground this wet squelches; it soaks up in 10 s of rain, dries in 2 game hours
const wet_ground = 0.3;
const soak_per_tick = 1.0 / 600.0;
const dry_per_tick = 1.0 / (2.0 * lighting.ticks_per_hour);
// how far in front of the feet the player reaches to talk
const reach = 12;

// letters of a page appear one every this many ticks
const reveal_ticks = 2;

// an open dialogue: `page` of the speech is on screen and types itself out, the world waits
pub const Talk = struct {
    speech: *const dialogue.Speech,
    page: u8 = 0,
    // ticks since the page opened
    ticks: u16 = 0,

    fn full_text(t: Talk) []const u8 {
        return t.speech.pages[t.page];
    }

    // the part typed out so far
    pub fn text(t: Talk) []const u8 {
        const all = t.full_text();
        return all[0..@min(all.len, t.ticks / reveal_ticks)];
    }

    pub fn done(t: Talk) bool {
        return t.text().len == t.full_text().len;
    }

    pub fn last_page(t: Talk) bool {
        return t.page + 1 == t.speech.pages.len;
    }

    // E: finish typing, else turn the page, else close (returns false when closed)
    fn press(t: *Talk) bool {
        if (!t.done()) {
            t.ticks = @intCast(t.full_text().len * reveal_ticks);
            return true;
        }
        if (t.last_page()) return false;
        t.page += 1;
        t.ticks = 0;
        return true;
    }
};

// a thrown pot or rock in flight: ground position, speed, height above the ground
pub const Shot = struct {
    obj: usize,
    pos: [2]f32,
    vel: [2]f32,
    z: f32,
    vz: f32,
};

// an item lying where something broke, picked up by walking over it
pub const Drop = struct { pos: [2]f32 = .{ 0, 0 }, item: items.Item = .apple, alive: bool = false };

// a leaf, shard, straw, spark, oil drop or scrap flying off something hit or broken (short
// lived, deterministic)
pub const BitKind = enum { shard, leaf, straw, spark, oil, scrap };
pub const Bit = struct {
    pos: [2]f32 = .{ 0, 0 },
    vel: [2]f32 = .{ 0, 0 },
    z: f32 = 0,
    vz: f32 = 0,
    ticks: u8 = 0,
    kind: BitKind = .shard,
};

const max_drops = 8;
const max_bits = 48;
const throw_speed = 3.2;
const throw_lift = 0.7;
const carry_height = 18.0;
const gravity = 0.12;
const bit_ticks = 30;
const drop_reach = 10;

world: *const world_mod.World,
// collision: the world's grid with the pots, rocks and bushes still standing
solid: world_mod.Solid,
// objects lifted, thrown or cut, by index into `world.obj_kind`
gone: std.StaticBitSet(world_mod.max_objects) = .empty,
// the object held over the head
carry: ?usize = null,
shot: ?Shot = null,
drops: [max_drops]Drop = @splat(.{}),
bits: [max_bits]Bit = @splat(.{}),
next_bit: usize = 0,
tick: u32 = 0,
// ticks since midnight of the current day
day_tick: u32 = lighting.start_hour * lighting.ticks_per_hour,
// days gone by (the weather of a day comes from its number)
day: u32 = 0,
// weather set over the control socket instead of the day's own (tests, showing it)
weather_forced: ?weather_mod.State = null,
// stamina: swings and rolls cost it, nothing starts on an empty bar; it comes back after a
// short rest from the last spend
stamina: f32 = max_stamina,
stamina_rest: u32 = 0,
// mana: spells cost it, landed blade hits fill it
mana: f32 = combat.max_mana,
// the werewolf gauge in ticks of wolf time: it drains while a wolf, refills while human
wolf_time: f32 = wolf_max,
bolts: spells.Bolts = .{},
// the swing in progress has landed on the dummy, or rung on a rock (each once a swing),
// and which robots it hit (bit i: robot i)
swing_landed: bool = false,
swing_rang: bool = false,
swing_robots: u8 = 0,
robots: robots_mod.Robots = .{},
// ticks the world holds still after a hit, ticks the view still shakes, ticks of the
// impact frame (the scene drawn in ink and snow)
hit_stop: u8 = 0,
shake: u8 = 0,
impact: u8 = 0,
// the last nova or howl: where, which, and ticks since it went off (its ring grows for
// `nova_ticks`)
nova_at: [2]f32 = .{ 0, 0 },
nova_age: u8 = nova_ticks,
nova_howl: bool = false,
// the dummy leans away from the last hit: ticks left, and to which side (1 right, -1 left)
dummy_wobble: u8 = 0,
dummy_side: i8 = 1,
dummy_hits: u32 = 0,
// how wet the ground is, 0..1: soaks up quickly in rain, dries slowly after (wet steps,
// puddles)
wetness: f32 = 0,
player: Player,
prev: input.Actions = .empty,
talk: ?Talk = null,
inventory: items.Inventory = .{},
// world pickups already taken, by index into `world.pickup_item`
taken: std.StaticBitSet(world_mod.max_pickups) = .empty,
// chests opened and machines emptied, by index into `world.thing_kind`
used: std.StaticBitSet(world_mod.max_things) = .empty,
// the bag is open: the world waits
bag_open: bool = false,
// the controls menu: the world holds still while it is open; quit asked from it
menu_open: bool = false,
quit: bool = false,
health: u8 = max_health,
hurt_cool: u16 = 0,
// sounds the last tick set off (the loop plays them, tests check them) and how loud
sounds: sfx.Set = .empty,
gain: sfx.Gains = .initFill(sfx.full),
pan: sfx.Pans = .initFill(0),
pitch: sfx.Pitches = .initFill(0),
// the ambience beds' levels and the room around the listener, set every tick
beds: ambience.Levels = .initFill(.{}),
room: ambience.Room = .{},
// drawing only: how far the clock is from the last tick to the next (0..1); the loop sets
// it, so moving things are drawn between ticks on displays faster than 60 hz
draw_t: f32 = 1,

pub fn init(world: *const world_mod.World) Game {
    var solid = world.solid;
    for (world.obj_pos) |p| solid[tile_index(p)] = true;
    return .{
        .world = world,
        .player = .init(world.spawn),
        .solid = solid,
        .robots = .init(world.robot_homes),
    };
}

pub fn tile_index(p: [2]f32) usize {
    const tx: usize = @intFromFloat(@max(p[0], 0) / art.tile_px);
    const ty: usize = @intFromFloat(@max(p[1], 0) / art.tile_px);
    const row: usize = @min(ty, world_mod.h - 1);
    const col: usize = @min(tx, world_mod.w - 1);
    return row * world_mod.w + col;
}

// hands the last tick's sounds, the beds and the room to a sink: the game's `engine.Audio`
// or, in tests, an `engine.Mixer` rendering offline
pub fn hear(self: *const Game, sink: anytype) void {
    var it = self.sounds.iterator();
    while (it.next()) |s| {
        sink.play(sfx.samples.get(s), self.gain.get(s), self.pan.get(s), self.pitch.get(s));
    }
    sink.set_levels(&self.beds.values);
    sink.set_room(self.room);
}

pub fn step(self: *Game, actions: input.Actions) void {
    if (self.menu(actions)) return;
    // a hit holds the world still for a moment (the view keeps shaking)
    self.impact -|= 1;
    if (self.hit_stop > 0) {
        self.hit_stop -= 1;
        self.shake -|= 1;
        self.sounds = .empty;
        return;
    }
    self.shake -|= 1;
    self.nova_age +|= 1;
    self.dummy_wobble -|= 1;
    const interact = actions.contains(.interact) and !self.prev.contains(.interact);
    const cycle = actions.contains(.item) and !self.prev.contains(.item);
    const bag = actions.contains(.bag) and !self.prev.contains(.bag);
    var in: Player.Input = .{
        .x = axis(actions, .left, .right),
        .y = axis(actions, .up, .down),
        .run = actions.contains(.run),
        .press = self.pressed(actions),
        .attack_held = actions.contains(.attack),
        .swap = actions.contains(.swap) and !self.prev.contains(.swap),
        .morph = actions.contains(.morph) and !self.prev.contains(.morph),
    };
    self.prev = actions;
    self.sounds = .empty;
    self.gain = .initFill(sfx.full);
    self.pan = .initFill(0);
    self.pitch = .initFill(0);
    if (cycle and self.talk == null) {
        self.inventory.cycle_held();
        self.sounds.insert(.switch_item);
    }
    if (self.talk) |*t| {
        in = .{};
        const typed = t.text().len;
        t.ticks +|= 1;
        const now = t.text();
        // a blip every second letter typed, none for spaces
        if (now.len > typed and now.len % 2 == 1 and now[now.len - 1] != ' ') {
            self.sounds.insert(if (now.len % 4 == 1) .talk else .talk_b);
        }
        if (interact) {
            const page = t.page;
            if (!t.press()) self.talk = null;
            if (self.talk == null or self.talk.?.page != page) self.sounds.insert(.page);
        }
    } else if (bag or self.bag_open) {
        in = .{};
        if (bag) {
            self.bag_open = !self.bag_open;
            self.sounds.insert(if (self.bag_open) .bag_open else .bag_close);
        } else if (interact and self.health < max_health) {
            if (self.inventory.first_food()) |food| if (self.inventory.take(food)) {
                self.health = @min(max_health, self.health + items.info.get(food).heals);
                self.sounds.insert(.eat);
            };
        }
    } else if (interact and self.carry != null) {
        self.throw();
        in = .{};
    } else if (interact) {
        if (self.object_in_reach()) |i| {
            self.lift(i);
            in = .{};
        } else if (self.pickup_in_reach()) |i| {
            if (self.inventory.add(self.world.pickup_item[i], 1)) {
                self.taken.set(i);
                self.sounds.insert(.pickup);
            }
            in = .{};
        } else if (self.thing_in_reach()) |i| {
            self.use_thing(i);
            in = .{};
        } else if (self.can_talk()) {
            self.talk = .{ .speech = &dialogue.princess };
            self.sounds.insert(.page);
            in = .{};
        }
    }
    // carrying: no rolling or swinging; an empty bar starts nothing; shallow water slows;
    // walking south off a ledge hops down
    if (self.carry != null) in.press = .none;
    in.tired = self.stamina <= 0;
    in.mana = self.mana;
    in.riposte_ok = self.riposte_target() != null;
    // a change needs a quarter of the gauge; an empty one forces the wolf back
    const wolf = self.player.wolf;
    if (in.morph and !wolf and self.wolf_time < wolf_min) {
        in.morph = false;
        self.sounds.insert(.tired);
    }
    if (wolf and self.wolf_time <= 0 and self.player.mode != .morph) in.morph = true;
    const fe = self.player.feet();
    in.wade = self.world.shallow[tile_index(.{ fe[0] + fe[2] / 2, fe[1] + fe[3] / 2 })];
    if (in.y > 0 and self.player.hop == 0 and self.player.mode != .roll) self.ledge_hop();
    const was_rolling = self.player.mode == .roll;
    const frame = self.player.frame();
    self.player.update(in, &self.solid);
    if (self.player.mode == .roll) self.cut_bush();
    self.fly();
    if (self.player.mode == .roll and !was_rolling) {
        self.sounds.insert(.roll);
        self.spend(if (self.player.wolf) wolf_dash_cost else roll_cost);
    }
    if (self.player.morphing) {
        self.sounds.insert(if (self.player.morph_to) .morph_in else .morph_out);
        self.spray(self.ear(), .spark, 8, 1.2);
    }
    self.wolf_gauge();
    // a huff: the player wanted to, the bar is empty
    if (self.player.denied) self.sounds.insert(.tired);
    if (self.player.swapped) self.sounds.insert(.switch_item);
    if (self.player.started) |m| {
        const sp = self.player.spec();
        if (m != .parry and sp.cast == .none) self.sounds.insert(switch (self.player.fighter()) {
            .rusty => .swing,
            .great => .swing_great,
            .saber => .swing_saber,
            .wolf => .claw,
        });
        if (self.player.spend > 0) self.spend(self.player.spend);
        self.mana -= sp.mana;
        self.swing_landed = false;
        self.swing_rang = false;
        self.swing_robots = 0;
    }
    if (self.player.sword_box()) |box| self.strike(box);
    self.cast(self.player.cast_now());
    self.fly_bolts();
    self.machines();
    self.rest();
    // footfalls on the two contact frames of the walk and run cycle
    const moving = self.player.mode == .walk or self.player.mode == .run;
    const now = self.player.frame();
    if (moving and now != frame and (now == 1 or now == 4)) {
        const second = now == 4;
        const f2 = self.player.feet();
        const under = self.world.surface[tile_index(.{ f2[0] + f2[2] / 2, f2[1] + f2[3] / 2 })];
        const wet = self.wetness > wet_ground and under != .wood;
        const s: sfx.Sfx = if (in.wade) .splash else if (wet)
            (if (second) .step_wet_b else .step_wet)
        else switch (under) {
            .grass => if (second) .step_b else .step,
            .path => if (second) .step_path_b else .step_path,
            .sand => if (second) .step_sand_b else .step_sand,
            .wood => if (second) .step_wood_b else .step_wood,
        };
        self.sounds.insert(s);
    }
    self.hazards();
    const f = self.player.feet();
    const tx: usize = @intFromFloat(std.math.clamp(f[0] / art.tile_px, 0, world_mod.w - 1));
    const ty: usize = @intFromFloat(std.math.clamp(f[1] / art.tile_px, 0, world_mod.h - 1));
    const listener = self.ear();
    const heard = ambience.sounds(.{
        .tick = self.tick,
        .hour = self.hour(),
        .water = nearest(self.world.water, listener),
        .buzz = nearest(self.world.buzz, listener),
        .near = self.world.near[ty * world_mod.w + tx],
        .forest_pan = forest_side(tx, ty),
        .weather = self.weather(),
        .at = .{ f[0], f[1] },
    });
    self.sounds = self.sounds.unionWith(heard.set);
    var it = heard.set.iterator();
    while (it.next()) |s| {
        self.gain.set(s, heard.gain.get(s));
        self.pan.set(s, heard.pan.get(s));
        self.pitch.set(s, heard.pitch.get(s));
    }
    self.beds = heard.beds;
    self.room = heard.room;
    self.tick += 1;
    self.day_tick = (self.day_tick + 1) % lighting.ticks_per_day;
    if (self.day_tick == 0) self.day += 1;
    const rain = self.weather().rain();
    const rate: f32 = if (rain > self.wetness) soak_per_tick else -dry_per_tick;
    self.wetness = std.math.clamp(self.wetness + rate, 0, @max(rain, self.wetness));
}

// the blade out: it hits the dummy and each robot once per swing, cuts bushes, breaks pots,
// rings off a rock once
fn strike(self: *Game, box: [4]f32) void {
    const s = self.player.spec();
    if (!self.swing_landed and overlap(box, self.dummy_body())) {
        self.swing_landed = true;
        self.hit_dummy(switch (self.player.dir) {
            .left => -1,
            .right => 1,
            else => if (self.dummy_hits % 2 == 0) -1 else 1,
        }, s.damage);
        self.gain_mana(1);
    }
    for (0..self.robots.n) |i| {
        const bit = @as(u8, 1) << @intCast(i);
        if (self.swing_robots & bit != 0 or !self.robots.alive(i)) continue;
        if (!overlap(box, self.robots.body_of(i))) continue;
        self.swing_robots |= bit;
        const damage = s.damage + combat.robot_bonus(self.player.fighter());
        self.hit_robot(i, damage, self.ear(), switch (self.player.fighter()) {
            .rusty => .clank,
            .great => .clank_heavy,
            .saber => .sizzle_hit,
            .wolf => .rake,
        });
        self.gain_mana(@floatFromInt(damage));
    }
    for (self.world.obj_pos, 0..) |p, i| {
        if (self.gone.isSet(i) or !overlap(box, .{ p[0] + 2, p[1] + 2, 12, 12 })) continue;
        if (self.world.obj_kind[i] == .rock) {
            if (self.swing_rang) continue;
            self.swing_rang = true;
        }
        _ = self.hit_object(i);
    }
}

fn dummy_body(self: *const Game) [4]f32 {
    const d = self.world.dummy;
    return .{ d[0] + 3, d[1] + 4, 10, 26 };
}

// the dummy leans away to `side` (1 right, -1 left), sheds straw, the world holds
fn hit_dummy(self: *Game, side: i8, damage: u8) void {
    const d = self.world.dummy;
    self.dummy_hits += 1;
    self.dummy_wobble = wobble_ticks;
    self.dummy_side = side;
    self.impact_by(damage, false);
    self.spray(.{ d[0] + 8, d[1] + 14 }, .straw, 4 + 2 * @as(usize, damage), 1);
    self.sounds.insert(.thwack);
    self.pan.set(.thwack, sfx.pan_of(d[0] + 8 - self.ear()[0]));
}

// robot i takes `damage` from a hit coming from `from`: sparks and oil, `sound` (by what
// hit it); going down it bursts into scrap with its power down
fn hit_robot(self: *Game, i: usize, damage: u8, from: [2]f32, sound: sfx.Sfx) void {
    const m = self.robots.middle(i);
    const down = self.robots.hit(i, from, damage);
    self.impact_by(damage, down);
    self.burst(m, .spark);
    self.spray(m, .oil, 2 + @as(usize, damage), 0.8);
    const snd: sfx.Sfx = if (down) .robot_down else sound;
    self.sounds.insert(snd);
    self.pan.set(snd, sfx.pan_of(m[0] - self.ear()[0]));
    if (!down) return;
    self.spray(m, .scrap, 8, 1.6);
    self.spray(m, .oil, 4, 1.2);
    self.sounds.insert(.scrap);
    self.pan.set(.scrap, sfx.pan_of(m[0] - self.ear()[0]));
    if (i % 2 == 0) self.drop(.{ m[0] - 8, m[1] - 8 }, .soda);
}

// the world holds and the view shakes by how hard the hit was; big hits flash
fn impact_by(self: *Game, damage: u8, down: bool) void {
    const more = damage -| 1;
    const extra: u8 = if (down) down_stop else 0;
    self.hit_stop = hit_stop_ticks + more * stop_per_hp + extra;
    self.shake = shake_ticks + more * shake_per_hp;
    if (down or damage >= impact_damage) self.impact = impact_ticks;
}

// object i is hit: a bush is cut, a pot breaks, a rock rings (it stays: false)
fn hit_object(self: *Game, i: usize) bool {
    const p = self.world.obj_pos[i];
    switch (self.world.obj_kind[i]) {
        .bush => {
            self.remove_object(i);
            self.burst(.{ p[0] + 8, p[1] + 10 }, .leaf);
            self.sounds.insert(.rustle);
            if (i % 4 == 0) self.drop(p, .apple);
        },
        .pot => {
            self.remove_object(i);
            self.burst(.{ p[0] + 8, p[1] + 10 }, .shard);
            self.sounds.insert(.shatter);
        },
        .rock => {
            // sparks, a clink, a tiny hold
            self.burst(.{ p[0] + 8, p[1] + 8 }, .spark);
            self.sounds.insert(.clink);
            self.pan.set(.clink, sfx.pan_of(p[0] + 8 - self.ear()[0]));
            self.hit_stop = clink_stop_ticks;
            return false;
        },
    }
    return true;
}

// mana for a landed blade hit taking `damage` hp
fn gain_mana(self: *Game, damage: f32) void {
    self.mana = @min(combat.max_mana, self.mana + damage * combat.mana_per_damage);
}

// a spell going off: a bolt from the hand along the facing, or the nova around the feet
fn cast(self: *Game, c: combat.Cast) void {
    const s = self.player.spec();
    const f = self.player.feet();
    const mid = [2]f32{ f[0] + f[2] / 2, f[1] + f[3] / 2 };
    switch (c) {
        .none => {},
        .bolt => {
            const d = facing_vec(self.player.dir);
            const at = [2]f32{ mid[0] + d[0] * bolt_out, mid[1] - bolt_up + d[1] * bolt_out };
            self.bolts.spawn(at, d, s.damage);
            self.sounds.insert(.bolt);
        },
        .nova => {
            const r = spells.nova_radius;
            const near = struct {
                fn in(a: [2]f32, b: [2]f32) bool {
                    const dx = a[0] - b[0];
                    const dy = a[1] - b[1];
                    return dx * dx + dy * dy < r * r;
                }
            }.in;
            self.nova_at = mid;
            self.nova_age = 0;
            self.nova_howl = false;
            self.spray(mid, .spark, nova_sparks, 2);
            self.sounds.insert(.nova);
            self.shake = shake_ticks;
            const b = self.dummy_body();
            if (near(.{ b[0] + b[2] / 2, b[1] + b[3] - 4 }, mid)) {
                self.hit_dummy(if (b[0] + b[2] / 2 > mid[0]) 1 else -1, s.damage);
            }
            for (0..self.robots.n) |i| {
                if (self.robots.alive(i) and near(self.robots.middle(i), mid)) {
                    self.hit_robot(i, s.damage, mid, .clank);
                }
            }
            for (self.world.obj_pos, 0..) |p, i| {
                if (self.gone.isSet(i) or !near(.{ p[0] + 8, p[1] + 10 }, mid)) continue;
                _ = self.hit_object(i);
            }
        },
        // the howl: robots around stagger back, it costs wolf time
        .howl => {
            self.nova_at = mid;
            self.nova_age = 0;
            self.nova_howl = true;
            self.sounds.insert(.howl);
            self.shake = shake_ticks;
            self.wolf_time = @max(0, self.wolf_time - howl_cost);
            const r2 = howl_radius * howl_radius;
            for (0..self.robots.n) |i| {
                const m = self.robots.middle(i);
                const dx = m[0] - mid[0];
                const dy = m[1] - mid[1];
                if (!self.robots.alive(i) or dx * dx + dy * dy >= r2) continue;
                _ = self.robots.hit(i, mid, 0);
            }
        },
    }
}

// wolf time drains while a wolf (not while the change plays), refills while human
fn wolf_gauge(self: *Game) void {
    if (self.player.mode == .morph) return;
    if (self.player.wolf) {
        self.wolf_time = @max(0, self.wolf_time - 1);
    } else {
        self.wolf_time = @min(wolf_max, self.wolf_time + wolf_refill);
    }
}

// bolts fly; one stops on the first thing it meets: a wall, the dummy, a robot, an object
fn fly_bolts(self: *Game) void {
    self.bolts.fly();
    var i: usize = 0;
    while (i < self.bolts.n) {
        if (self.bolt_hits(i)) self.bolts.kill(i) else i += 1;
    }
}

fn bolt_hits(self: *Game, i: usize) bool {
    const box = self.bolts.box(i);
    const at = self.bolts.pos[i];
    const back = [2]f32{ at[0] - self.bolts.vel[i][0], at[1] - self.bolts.vel[i][1] };
    const hit = self.bolt_target(i, box, back);
    if (!hit) return false;
    self.burst(at, .spark);
    self.sounds.insert(.bolt_hit);
    self.pan.set(.bolt_hit, sfx.pan_of(at[0] - self.ear()[0]));
    return true;
}

fn bolt_target(self: *Game, i: usize, box: [4]f32, back: [2]f32) bool {
    if (world_mod.first_solid_in(&self.solid, box) != null) return true;
    if (overlap(box, self.dummy_body())) {
        self.hit_dummy(if (self.bolts.vel[i][0] < 0) -1 else 1, self.bolts.damage[i]);
        return true;
    }
    for (0..self.robots.n) |r| {
        if (!self.robots.alive(r) or !overlap(box, self.robots.body_of(r))) continue;
        self.hit_robot(r, self.bolts.damage[i], back, .bolt_hit);
        return true;
    }
    for (self.world.obj_pos, 0..) |p, o| {
        if (self.gone.isSet(o) or !overlap(box, .{ p[0] + 2, p[1] + 2, 12, 12 })) continue;
        _ = self.hit_object(o);
        return true;
    }
    return false;
}

fn facing_vec(d: art.Dir) [2]f32 {
    return switch (d) {
        .down => .{ 0, 1 },
        .up => .{ 0, -1 },
        .right => .{ 1, 0 },
        .left => .{ -1, 0 },
    };
}

fn overlap(a: [4]f32, b: [4]f32) bool {
    return a[0] < b[0] + b[2] and a[0] + a[2] > b[0] and a[1] < b[1] + b[3] and a[1] + a[3] > b[1];
}

fn spend(self: *Game, cost: f32) void {
    self.stamina = @max(0, self.stamina - cost);
    self.stamina_rest = stamina_rest_ticks;
}

// stamina comes back after a rest, not while swinging or rolling
fn rest(self: *Game) void {
    if (self.player.mode == .attack or self.player.mode == .roll) return;
    if (self.stamina_rest > 0) {
        self.stamina_rest -= 1;
        return;
    }
    self.stamina = @min(max_stamina, self.stamina + stamina_regen);
}

// a liftable object right in front of the player
pub fn object_in_reach(self: *const Game) ?usize {
    const ahead = self.feet_and_reach()[1];
    for (self.world.obj_pos, self.world.obj_kind, 0..) |p, k, i| {
        if (self.gone.isSet(i) or !k.liftable()) continue;
        if (in_tile(ahead, p)) return i;
    }
    return null;
}

fn remove_object(self: *Game, i: usize) void {
    self.gone.set(i);
    const t = tile_index(self.world.obj_pos[i]);
    self.solid[t] = self.world.solid[t];
}

fn lift(self: *Game, i: usize) void {
    self.remove_object(i);
    self.carry = i;
    self.sounds.insert(.lift);
}

fn throw(self: *Game) void {
    const i = self.carry.?;
    self.carry = null;
    const at = self.feet_and_reach();
    const dir = [2]f32{ (at[1][0] - at[0][0]) / reach, (at[1][1] - at[0][1]) / reach };
    self.shot = .{
        .obj = i,
        .pos = at[0],
        .vel = .{ dir[0] * throw_speed, dir[1] * throw_speed },
        .z = carry_height,
        .vz = throw_lift,
    };
    self.sounds.insert(.throw);
}

// the thrown object flies until it lands or hits something solid, then breaks
fn fly(self: *Game) void {
    for (&self.bits) |*b| if (b.ticks > 0) {
        b.ticks -= 1;
        b.pos = .{ b.pos[0] + b.vel[0], b.pos[1] + b.vel[1] };
        b.z = @max(b.z + b.vz, 0);
        b.vz -= gravity * 1.5;
        if (b.z == 0) b.vel = .{ b.vel[0] * 0.5, b.vel[1] * 0.5 };
    };
    const f = self.player.feet();
    const mid = [2]f32{ f[0] + f[2] / 2, f[1] + f[3] / 2 };
    for (&self.drops) |*d| if (d.alive) {
        const dx = d.pos[0] + 8 - mid[0];
        const dy = d.pos[1] + 8 - mid[1];
        if (dx * dx + dy * dy < drop_reach * drop_reach and self.inventory.add(d.item, 1)) {
            d.alive = false;
            self.sounds.insert(.pickup);
        }
    };
    var s = &(self.shot orelse return);
    s.pos = .{ s.pos[0] + s.vel[0], s.pos[1] + s.vel[1] };
    s.z += s.vz;
    s.vz -= gravity;
    if (s.z > 0 and !self.solid[tile_index(s.pos)]) return;
    const kind = self.world.obj_kind[s.obj];
    self.burst(s.pos, .shard);
    const landed: sfx.Sfx = if (kind == .rock) .thud else .shatter;
    self.sounds.insert(landed);
    self.pan.set(landed, sfx.pan_of(s.pos[0] - self.ear()[0]));
    // every third pot holds an apple
    if (kind == .pot and s.obj % 3 == 0) self.drop(.{ s.pos[0] - 8, s.pos[1] - 8 }, .apple);
    self.shot = null;
}

fn burst(self: *Game, at: [2]f32, kind: BitKind) void {
    self.spray(at, kind, 6, 1);
}

// `n` bits flying out around `at`, `speed` times the usual push
fn spray(self: *Game, at: [2]f32, kind: BitKind, n: usize, speed: f32) void {
    const count: f32 = @floatFromInt(n);
    for (0..n) |k| {
        const turn: f32 = @floatFromInt(self.tick % 7);
        const a = @as(f32, @floatFromInt(k)) * std.math.tau / count + turn;
        self.bits[self.next_bit] = .{
            .pos = at,
            .vel = .{ @cos(a) * 0.9 * speed, @sin(a) * 0.5 * speed },
            .z = 4,
            .vz = 1.2,
            .ticks = bit_ticks,
            .kind = kind,
        };
        self.next_bit = (self.next_bit + 1) % max_bits;
    }
}

fn drop(self: *Game, at: [2]f32, item: items.Item) void {
    for (&self.drops) |*d| if (!d.alive) {
        d.* = .{ .pos = at, .item = item, .alive = true };
        return;
    };
}

// rolling into a bush cuts it; every fourth one hides an apple
fn cut_bush(self: *Game) void {
    const ahead = self.feet_and_reach()[1];
    for (self.world.obj_pos, self.world.obj_kind, 0..) |p, k, i| {
        if (k != .bush or self.gone.isSet(i) or !in_tile(ahead, p)) continue;
        self.remove_object(i);
        self.burst(.{ p[0] + 8, p[1] + 10 }, .leaf);
        self.sounds.insert(.rustle);
        if (i % 4 == 0) self.drop(p, .apple);
    }
}

// the controls menu opens and closes on its key; while open nothing else moves, the item
// key quits. true while the menu holds the world
fn menu(self: *Game, actions: input.Actions) bool {
    const toggle = actions.contains(.menu) and !self.prev.contains(.menu);
    const quit = actions.contains(.item) and !self.prev.contains(.item);
    if (!toggle and !self.menu_open) return false;
    self.sounds = .empty;
    if (toggle) {
        self.menu_open = !self.menu_open;
        self.sounds.insert(if (self.menu_open) .bag_open else .bag_close);
    } else if (quit) {
        self.quit = true;
    }
    self.prev = actions;
    return self.menu_open or toggle;
}

// walking south onto a ledge: hop over it and land below
fn ledge_hop(self: *Game) void {
    const f = self.player.feet();
    const below = [2]f32{ f[0] + f[2] / 2, f[1] + f[3] + 1 };
    const i = tile_index(below);
    if (!self.world.ledge[i]) return;
    const ty: f32 = @floatFromInt(i / world_mod.w);
    const land_feet_top = (ty + 1) * art.tile_px + 1;
    self.player.start_hop(land_feet_top - 24);
    self.sounds.insert(.hop);
}

// a thing whose standing tile is in front of the player (signs, chests, machines)
pub fn thing_in_reach(self: *const Game) ?usize {
    const ahead = self.feet_and_reach()[1];
    for (self.world.thing_pos, self.world.thing_kind, 0..) |p, k, i| {
        const r = world_mod.thing_foot(k, p);
        const inside = ahead[0] >= r[0] and ahead[0] < r[0] + r[2] and
            ahead[1] >= r[1] and ahead[1] < r[1] + r[3];
        if (inside) return i;
    }
    return null;
}

fn use_thing(self: *Game, i: usize) void {
    const arg = self.world.thing_arg[i];
    switch (self.world.thing_kind[i]) {
        .sign => {
            self.talk = .{ .speech = &dialogue.signs[arg] };
            self.sounds.insert(.page);
        },
        .chest => if (!self.used.isSet(i) and self.inventory.add(.apple, arg)) {
            self.used.set(i);
            self.sounds.insert(.pickup);
        },
        .well => {
            self.health = max_health;
            self.talk = .{ .speech = &dialogue.signs[arg] };
            self.sounds.insert(.bucket);
        },
        .dish, .door => {
            self.talk = .{ .speech = &dialogue.signs[arg] };
            self.sounds.insert(.page);
        },
        .vending => if (!self.used.isSet(i) and self.inventory.add(.soda, 1)) {
            self.used.set(i);
            self.sounds.insert(.clunk);
        } else {
            self.talk = .{ .speech = &dialogue.vending_empty };
            self.sounds.insert(.clunk);
        },
    }
}

// where the player hears from: the middle of the feet
fn ear(self: *const Game) [2]f32 {
    const f = self.player.feet();
    return .{ f[0] + f[2] / 2, f[1] + f[3] / 2 };
}

// offset from `from` to the nearest of `points`, none for no points
fn nearest(points: []const [2]f32, from: [2]f32) ?[2]f32 {
    var best: ?[2]f32 = null;
    var best_d: f32 = std.math.floatMax(f32);
    for (points) |p| {
        const d = [2]f32{ p[0] - from[0], p[1] - from[1] };
        const dd = d[0] * d[0] + d[1] * d[1];
        if (dd < best_d) {
            best_d = dd;
            best = d;
        }
    }
    return best;
}

// the forest the player is nearest to lies left or right (a side), above or below (middle)
fn forest_side(tx: usize, ty: usize) i8 {
    const to_side = @min(tx, world_mod.w - 1 - tx);
    const to_end = @min(ty, world_mod.h - 1 - ty);
    if (to_end <= to_side) return 0;
    return sfx.pan_of(if (tx < world_mod.w / 2) -1000 else 1000);
}

// touching a hazard costs half a heart and pushes the player away; at 0 back to the start
fn hazards(self: *Game) void {
    if (self.hurt_cool > 0) {
        self.hurt_cool -= 1;
        return;
    }
    if (self.player.invulnerable()) return;
    const f = self.player.feet();
    for (self.world.hazards) |r| {
        const touch = f[0] < r[0] + r[2] and f[0] + f[2] > r[0] and
            f[1] < r[1] + r[3] and f[1] + f[3] > r[1];
        if (!touch) continue;
        self.hurt(1, .{ r[0] + r[2] / 2, r[1] + r[3] / 2 });
        return;
    }
}

// half hearts off, a push away from `from`, a blink; at 0 back to the start
fn hurt(self: *Game, half_hearts: u8, from: [2]f32) void {
    const f = self.player.feet();
    self.health -|= half_hearts;
    self.hurt_cool = hurt_ticks;
    self.sounds.insert(.hurt);
    const dx = (f[0] + f[2] / 2) - from[0];
    const dy = (f[1] + f[3] / 2) - from[1];
    const len = @max(@sqrt(dx * dx + dy * dy), 0.01);
    self.player.knock = .{ dx / len * knock_speed, dy / len * knock_speed };
    // a hit breaks a swing (the flinch shows instead), not an armored one
    if (self.player.armored()) {
        self.player.knock = .{ 0, 0 };
    } else if (self.player.mode == .attack) self.player.set_mode(.idle);
    if (self.health == 0) {
        const w = self.player.weapon;
        self.player = .init(self.world.spawn);
        self.player.weapon = w;
        self.health = max_health;
        self.mana = combat.max_mana;
        self.wolf_time = wolf_max;
        self.sounds.insert(.respawn);
    }
}

// the newest press this tick, one per tick: a roll first, then a parry, heavy, spell, light
fn pressed(self: *const Game, actions: input.Actions) combat.Press {
    const order = [_]struct { input.Action, combat.Press }{
        .{ .roll, .roll },   .{ .parry, .parry },  .{ .heavy, .heavy },
        .{ .spell, .spell }, .{ .attack, .light },
    };
    for (order) |o| if (actions.contains(o[0]) and !self.prev.contains(o[0])) return o[1];
    return .none;
}

// a parried robot standing where a riposte would reach
fn riposte_target(self: *const Game) ?usize {
    const box = self.player.reach_box(combat.spec(self.player.fighter(), .riposte));
    for (0..self.robots.n) |i| {
        if (self.robots.open(i) and overlap(box, self.robots.body_of(i))) return i;
    }
    return null;
}

// the robots move; a lunging one that meets the player costs a full heart (not through a
// roll's i-frames, a riposte or the blink after a hurt) and stops there. met in the parry
// window, the lunge is turned aside: the robot stands open for a riposte
fn machines(self: *Game) void {
    const me = self.ear();
    for (0..self.robots.n) |i| {
        if (self.robots.update(i, me, self.tick, &self.solid)) |e| {
            const s: sfx.Sfx = switch (e) {
                .alert => .robot_beep,
                .windup => .robot_whine,
                .lunge => .robot_lunge,
            };
            self.sounds.insert(s);
            self.pan.set(s, sfx.pan_of(self.robots.middle(i)[0] - me[0]));
        }
        if (!self.robots.lunging(i)) continue;
        if (!overlap(self.robots.body_of(i), self.player.feet())) continue;
        if (self.player.parrying()) {
            const m = self.robots.middle(i);
            self.robots.parried(i, self.ear());
            // a clean parry ends at once: the riposte can follow
            self.player.set_mode(.idle);
            self.spray(m, .spark, 10, 1.4);
            self.sounds.insert(.parry);
            self.pan.set(.parry, sfx.pan_of(m[0] - me[0]));
            self.hit_stop = parry_stop_ticks;
            self.shake = shake_ticks;
            self.impact = impact_ticks;
            continue;
        }
        if (self.hurt_cool > 0 or self.player.invulnerable()) continue;
        self.hurt(robot_hit, self.robots.middle(i));
        self.robots.landed(i);
    }
}

// middle of the feet, and the point `reach` px ahead of it
fn feet_and_reach(self: *const Game) [2][2]f32 {
    const f = self.player.feet();
    const dir: [2]f32 = switch (self.player.dir) {
        .down => .{ 0, 1 },
        .up => .{ 0, -1 },
        .right => .{ 1, 0 },
        .left => .{ -1, 0 },
    };
    const mid = [2]f32{ f[0] + f[2] / 2, f[1] + f[3] / 2 };
    return .{ mid, .{ mid[0] + dir[0] * reach, mid[1] + dir[1] * reach } };
}

fn in_tile(p: [2]f32, top_left: [2]f32) bool {
    return p[0] >= top_left[0] and p[0] < top_left[0] + art.tile_px and
        p[1] >= top_left[1] and p[1] < top_left[1] + art.tile_px;
}

// the princess stands in front of the player's feet, within reach
pub fn can_talk(self: *const Game) bool {
    const pr = self.world.princess;
    return in_tile(self.feet_and_reach()[1], .{ pr[0], pr[1] + art.tile_px });
}

// an item lying under the player's feet or just in front, not taken yet
pub fn pickup_in_reach(self: *const Game) ?usize {
    const at = self.feet_and_reach();
    for (self.world.pickup_pos, 0..) |p, i| {
        if (self.taken.isSet(i)) continue;
        if (in_tile(at[0], p) or in_tile(at[1], p)) return i;
    }
    return null;
}

fn axis(a: input.Actions, neg: input.Action, pos: input.Action) i2 {
    return @as(i2, @intFromBool(a.contains(pos))) - @intFromBool(a.contains(neg));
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

test "roll needs a fresh press" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    var roll: input.Actions = .empty;
    roll.insert(.roll);
    g.step(roll);
    try t.expectEqual(Player.Mode.roll, g.player.mode);
    for (0..Player.roll_ticks + 5) |_| g.step(roll);
    try t.expectEqual(Player.Mode.idle, g.player.mode);
}

fn press(a: input.Action) input.Actions {
    var acts: input.Actions = .empty;
    acts.insert(a);
    return acts;
}

test "talk to the princess: E opens, finishes the typing, pages on, closes" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.step(press(.interact));
    try t.expect(g.talk == null);
    g.step(.empty);
    // stand left of her feet tile, facing right
    const pr = g.world.princess;
    g.player.pos = .{ pr[0] - 13, pr[1] };
    g.player.dir = .right;
    try t.expect(g.can_talk());
    g.step(press(.interact));
    try t.expectEqual(@as(u8, 0), g.talk.?.page);
    // the page types itself out; holding E does nothing, walking does nothing
    for (0..4) |_| g.step(press(.interact));
    try t.expect(!g.talk.?.done() and g.talk.?.text().len > 0);
    const before = g.player.pos;
    g.step(press(.left));
    try t.expectEqual(before, g.player.pos);
    // a press finishes the typing, the next one turns the page
    for (1..dialogue.princess.pages.len) |page| {
        g.step(press(.interact));
        try t.expect(g.talk.?.done());
        g.step(.empty);
        g.step(press(.interact));
        try t.expectEqual(@as(u8, @intCast(page)), g.talk.?.page);
        g.step(.empty);
    }
    // the last page: finish, then close
    g.step(press(.interact));
    g.step(.empty);
    g.step(press(.interact));
    try t.expect(g.talk == null);
    // facing away: nobody to talk to
    g.player.dir = .left;
    try t.expect(!g.can_talk());
}

test "pick up the lantern: E takes it into the hand, Q puts it away and back" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const i = std.mem.indexOfScalar(items.Item, g.world.pickup_item, .lantern).?;
    g.player.place(.{ g.world.pickup_pos[i][0] - 2, g.world.pickup_pos[i][1] - 16 });
    try t.expectEqual(@as(?usize, i), g.pickup_in_reach());
    g.step(press(.interact));
    try t.expect(g.taken.isSet(i) and g.inventory.held == .lantern);
    try t.expectEqual(@as(?usize, null), g.pickup_in_reach());
    g.step(press(.item));
    try t.expectEqual(@as(?items.Item, null), g.inventory.held);
    g.step(.empty);
    g.step(press(.item));
    try t.expectEqual(@as(?items.Item, .lantern), g.inventory.held);
}

test "the bag opens and closes with I, the world waits meanwhile" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.step(press(.bag));
    try t.expect(g.bag_open);
    const before = g.player.pos;
    var walk = press(.right);
    walk.insert(.bag);
    for (0..5) |_| g.step(walk);
    try t.expectEqual(before, g.player.pos);
    g.step(.empty);
    g.step(press(.bag));
    try t.expect(!g.bag_open);
}

test "sounds: steps while walking, roll, pickup, bag, item switch" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    var heard: sfx.Set = .empty;
    for (0..60) |_| {
        g.step(press(.right));
        heard = heard.unionWith(g.sounds);
    }
    try t.expect(heard.contains(.step) and heard.contains(.step_b) and !heard.contains(.roll));
    g.step(press(.roll));
    try t.expect(g.sounds.contains(.roll));
    g.step(.empty);
    g.step(press(.bag));
    try t.expect(g.sounds.contains(.bag_open));
    g.step(.empty);
    g.step(press(.bag));
    try t.expect(g.sounds.contains(.bag_close));
    _ = g.inventory.add(.lantern, 1);
    g.step(press(.item));
    try t.expect(g.sounds.contains(.switch_item));
    const i = std.mem.indexOfScalar(items.Item, g.world.pickup_item, .apple).?;
    g.player.place(.{ g.world.pickup_pos[i][0] - 2, g.world.pickup_pos[i][1] - 16 });
    g.step(press(.interact));
    try t.expect(g.sounds.contains(.pickup));
}

test "thorns hurt: half a heart, knockback, blink, then hurt again; apples heal" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const r = g.world.hazards[0];
    // stand just below the hazard and walk into it
    g.player.place(.{ r[0] + r[2] / 2 - 8, r[1] + r[3] - 24 - 3 });
    g.step(.empty);
    try t.expectEqual(@as(u8, max_health - 1), g.health);
    try t.expect(g.sounds.contains(.hurt) and g.hurt_cool > 0);
    const before = g.player.pos;
    g.step(.empty);
    try t.expect(g.player.pos[1] > before[1]);
    _ = g.inventory.add(.apple, 1);
    g.step(press(.bag));
    g.step(.empty);
    g.step(press(.interact));
    try t.expectEqual(@as(u8, max_health), g.health);
    try t.expect(g.sounds.contains(.eat));
}

test "a hit breaks a swing and the player flinches, then stands again" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.step(press(.attack));
    try t.expectEqual(Player.Mode.attack, g.player.mode);
    g.hurt(1, .{ g.player.pos[0] + 8, g.player.pos[1] + 40 });
    try t.expect(g.player.mode != .attack and g.player.flinching());
    for (0..20) |_| g.step(.empty);
    try t.expect(!g.player.flinching());
}

test "falling to 0 hearts: back at the start, full health" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const r = g.world.hazards[0];
    g.health = 1;
    g.player.place(.{ r[0] + r[2] / 2 - 8, r[1] + r[3] - 24 - 3 });
    g.step(.empty);
    try t.expectEqual(@as(u8, max_health), g.health);
    try t.expectEqual(g.world.spawn, g.player.pos);
    try t.expect(g.sounds.contains(.respawn));
}

test "things: a sign talks, a chest gives apples once, the machine one soda" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const kinds = g.world.thing_kind;
    for ([_]world_mod.Thing{ .sign, .chest, .vending }) |kind| {
        const i = std.mem.indexOfScalar(world_mod.Thing, kinds, kind).?;
        const p = g.world.thing_pos[i];
        const below: f32 = if (kind == .vending) art.tile_px else 0;
        const foot_y = p[1] + below;
        // stand right below its tile, facing up
        g.talk = null;
        g.player.place(.{ p[0], foot_y + art.tile_px - 24 });
        g.player.dir = .up;
        try t.expectEqual(@as(?usize, i), g.thing_in_reach());
        g.step(.empty);
        g.step(press(.interact));
        switch (kind) {
            .sign => try t.expect(g.talk != null),
            .chest => {
                try t.expect(g.used.isSet(i) and g.inventory.has(.apple));
                const apples = g.inventory.count[0];
                g.step(.empty);
                g.step(press(.interact));
                try t.expectEqual(apples, g.inventory.count[0]);
            },
            .vending => try t.expect(g.used.isSet(i) and g.inventory.has(.soda)),
            else => unreachable,
        }
    }
}

fn first_object(g: *const Game, kind: world_mod.Object) usize {
    return std.mem.indexOfScalar(world_mod.Object, g.world.obj_kind, kind).?;
}

// stand right below a tile's top left `p`, facing up
fn face_from_below(g: *Game, p: [2]f32) void {
    g.player.place(.{ p[0], p[1] + art.tile_px - 24 + 1 });
    g.player.dir = .up;
}

test "lift a pot: its tile opens; throw it: it flies, shatters, the sound plays" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const i = first_object(&g, .pot);
    const p = g.world.obj_pos[i];
    try t.expect(g.solid[tile_index(p)]);
    face_from_below(&g, p);
    g.step(press(.interact));
    try t.expectEqual(@as(?usize, i), g.carry);
    try t.expect(!g.solid[tile_index(p)] and g.sounds.contains(.lift));
    // no rolling while carrying
    g.step(.empty);
    g.step(press(.roll));
    try t.expect(g.player.mode != .roll);
    g.step(.empty);
    g.step(press(.interact));
    try t.expect(g.carry == null and g.shot != null);
    var broke = false;
    for (0..60) |_| {
        g.step(.empty);
        if (g.sounds.contains(.shatter)) broke = true;
    }
    try t.expect(broke and g.shot == null);
}

test "rolling into a bush cuts it, leaves fly, the way opens" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const i = first_object(&g, .bush);
    const p = g.world.obj_pos[i];
    face_from_below(&g, p);
    g.step(press(.roll));
    var cut = false;
    for (0..10) |_| {
        g.step(.empty);
        if (g.sounds.contains(.rustle)) cut = true;
    }
    try t.expect(cut and g.gone.isSet(i) and !g.solid[tile_index(p)]);
}

test "a ledge: walking south hops down it, from below it is a wall" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const li = std.mem.indexOfScalar(bool, &g.world.ledge, true).?;
    const lx: f32 = @floatFromInt(li % world_mod.w * art.tile_px);
    const ly: f32 = @floatFromInt(li / world_mod.w * art.tile_px);
    // feet just above the ledge tile
    g.player.place(.{ lx + 16, ly - 32 });
    var hopped = false;
    for (0..40) |_| {
        g.step(press(.down));
        if (g.sounds.contains(.hop)) hopped = true;
    }
    try t.expect(hopped and g.player.pos[1] > ly);
    // walking back up stops at the ledge
    for (0..80) |_| g.step(press(.up));
    try t.expect(g.player.feet()[1] >= ly + art.tile_px - 0.01);
}

test "shallow water slows the player down" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const si = std.mem.indexOfScalar(bool, &g.world.shallow, true).?;
    const sx: f32 = @floatFromInt(si % world_mod.w * art.tile_px);
    const sy: f32 = @floatFromInt(si / world_mod.w * art.tile_px);
    // find a shallow tile in the puddle's middle row with water on the right
    g.player.place(.{ sx + 16, sy + 16 - 28 });
    const x0 = g.player.pos[0];
    for (0..10) |_| g.step(press(.right));
    const in_water = g.player.pos[0] - x0;
    g.player.place(g.world.spawn);
    const x1 = g.player.pos[0];
    for (0..10) |_| g.step(press(.right));
    try t.expect(in_water < g.player.pos[0] - x1);
}

test "the well heals fully" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const i = std.mem.indexOfScalar(world_mod.Thing, g.world.thing_kind, .well).?;
    const p = g.world.thing_pos[i];
    g.health = 1;
    face_from_below(&g, .{ p[0], p[1] + art.tile_px });
    g.step(press(.interact));
    try t.expectEqual(@as(u8, max_health), g.health);
    try t.expect(g.sounds.contains(.bucket));
}

test "same input, same result" {
    var a = Game.init(&world_mod.overworld);
    var b = Game.init(&world_mod.overworld);
    var acts: input.Actions = .empty;
    for (0..300) |i| {
        acts = .empty;
        if (i % 7 < 4) acts.insert(.right);
        if (i % 11 < 3) acts.insert(.up);
        if (i % 50 == 0) acts.insert(.roll);
        if (i % 3 == 0) acts.insert(.run);
        a.step(acts);
        b.step(acts);
    }
    try std.testing.expectEqual(a.player.pos, b.player.pos);
    try std.testing.expectEqual(a.tick, b.tick);
}

test "the pond is heard from its nearest water tile, nothing without sources" {
    const t = std.testing;
    try t.expect(world_mod.overworld.water.len > 0);
    const w0 = world_mod.overworld.water[0];
    const d = nearest(world_mod.overworld.water, .{ w0[0] - 30, w0[1] }).?;
    try t.expect(d[0] <= 30 and d[0] > 0);
    try t.expectEqual(@as(?[2]f32, null), nearest(&.{}, .{ 0, 0 }));
}

test "the ground soaks up in rain and dries slowly after" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.weather_forced = .{ .kind = .rain, .strength = 1 };
    for (0..700) |_| g.step(.empty);
    try t.expect(g.wetness > 0.95);
    g.weather_forced = .{};
    for (0..lighting.ticks_per_hour) |_| g.step(.empty);
    try t.expect(g.wetness > 0.3 and g.wetness < 0.7);
    for (0..2 * lighting.ticks_per_hour) |_| g.step(.empty);
    try t.expectEqual(@as(f32, 0), g.wetness);
}

const light1 = combat.spec(.rusty, .light1);

test "a sword swing: wind up, the blade out for its middle ticks, then back to idle" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.step(press(.attack));
    try t.expectEqual(Player.Mode.attack, g.player.mode);
    try t.expect(g.sounds.contains(.swing));
    var out: u32 = 0;
    for (0..light1.total()) |_| {
        if (g.player.sword_box() != null) out += 1;
        g.step(.empty);
    }
    try t.expectEqual(@as(u32, light1.active), out);
    try t.expectEqual(Player.Mode.idle, g.player.mode);
    // facing right, the blade sweeps right of the feet
    g.player.dir = .right;
    g.step(.empty);
    g.step(press(.attack));
    for (0..light1.windup) |_| g.step(.empty);
    const box = g.player.sword_box().?;
    const f = g.player.feet();
    try t.expect(box[0] >= f[0] + f[2] - 0.01);
}

test "the controls menu holds the world, closes on its key, quits on the item key" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const esc = input.Actions.initOne(.menu);
    const right = input.Actions.initOne(.right);
    g.step(esc);
    try t.expect(g.menu_open and g.sounds.contains(.bag_open));
    const tick = g.tick;
    const at = g.player.pos;
    for (0..30) |_| g.step(right);
    try t.expectEqual(tick, g.tick);
    try t.expectEqual(at, g.player.pos);
    g.step(.empty);
    g.step(esc);
    try t.expect(!g.menu_open);
    for (0..30) |_| g.step(right);
    try t.expect(g.tick > tick and g.player.pos[0] > at[0]);
    try t.expect(!g.quit);
    g.step(esc);
    g.step(.empty);
    g.step(input.Actions.initOne(.item));
    try t.expect(g.quit);
    // outside the menu the item key cycles the held item and never quits
    var h = Game.init(&world_mod.overworld);
    h.step(input.Actions.initOne(.item));
    try t.expect(!h.quit);
}

test "stamina: swings and rolls spend it, an empty bar starts nothing, rest refills it" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.step(press(.attack));
    try t.expectEqual(@as(f32, max_stamina - light1.stamina), g.stamina);
    for (0..light1.total()) |_| g.step(.empty);
    g.stamina = 10;
    g.step(press(.attack));
    try t.expectEqual(@as(f32, 0), g.stamina);
    for (0..light1.total()) |_| g.step(.empty);
    g.step(press(.attack));
    try t.expect(g.player.mode != .attack);
    try t.expect(g.sounds.contains(.tired));
    g.step(.empty);
    g.step(press(.roll));
    try t.expect(g.player.mode != .roll);
    for (0..stamina_rest_ticks + 100) |_| g.step(.empty);
    try t.expectEqual(@as(f32, max_stamina), g.stamina);
    g.step(press(.roll));
    try t.expectEqual(@as(f32, max_stamina - roll_cost), g.stamina);
}

test "rolling through thorns: the middle of the roll takes no harm" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const r = g.world.hazards[0];
    g.player.place(.{ r[0] + r[2] / 2 - 8, r[1] + r[3] - 24 - 3 });
    g.player.mode = .roll;
    g.player.mode_ticks = 5;
    g.player.roll_vel = .{ 0, 0 };
    g.step(.empty);
    try t.expectEqual(@as(u8, max_health), g.health);
}

test "the sword hits the dummy once a swing: it leans, sheds straw, the world holds a moment" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const d = g.world.dummy;
    // stand left of the dummy, facing it
    g.player.place(.{ d[0] - 18, d[1] });
    g.player.dir = .right;
    g.step(press(.attack));
    var stops: u32 = 0;
    var heard_hit = false;
    for (0..light1.total() + hit_stop_ticks + 2) |_| {
        if (g.hit_stop > 0) stops += 1;
        g.step(.empty);
        heard_hit = heard_hit or g.sounds.contains(.thwack);
    }
    try t.expectEqual(@as(u32, 1), g.dummy_hits);
    try t.expect(heard_hit);
    try t.expectEqual(@as(i8, 1), g.dummy_side);
    try t.expectEqual(@as(u32, hit_stop_ticks), stops);
    var straw: u32 = 0;
    for (g.bits) |b| straw += @intFromBool(b.kind == .straw);
    try t.expect(straw > 0);
    // a swing into the air hits nothing
    g.player.place(.{ d[0] - 80, d[1] });
    g.step(press(.attack));
    for (0..light1.total() + 2) |_| g.step(.empty);
    try t.expectEqual(@as(u32, 1), g.dummy_hits);
}

test "the sword cuts bushes and breaks pots in its sweep" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    for ([_]world_mod.Object{ .bush, .pot }) |kind| {
        const i = std.mem.indexOfScalar(world_mod.Object, g.world.obj_kind, kind).?;
        const p = g.world.obj_pos[i];
        g.player.place(.{ p[0] - 16, p[1] - 24 + 4 });
        g.player.dir = .right;
        g.step(.empty);
        g.step(press(.attack));
        for (0..light1.total() + hit_stop_ticks) |_| g.step(.empty);
        try t.expect(g.gone.isSet(i));
    }
}

test "the sword rings off a rock: sparks and a clink, once a swing, the rock stays" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const i = std.mem.indexOfScalar(world_mod.Object, g.world.obj_kind, .rock).?;
    const p = g.world.obj_pos[i];
    g.player.place(.{ p[0] - 16, p[1] - 24 + 4 });
    g.player.dir = .right;
    g.step(press(.attack));
    var clinks: u32 = 0;
    for (0..light1.total() + 4) |_| {
        g.step(.empty);
        clinks += @intFromBool(g.sounds.contains(.clink));
    }
    try t.expectEqual(@as(u32, 1), clinks);
    try t.expect(!g.gone.isSet(i));
    var sparks: u32 = 0;
    for (g.bits) |b| sparks += @intFromBool(b.kind == .spark and b.ticks > 0);
    try t.expect(sparks > 0);
}

test "a robot's lunge costs a full heart; a roll through it costs nothing" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const h = g.world.robot_homes[0];
    // stand just right of the robot, it spots, chases, winds up and lunges
    g.player.place(.{ h[0] + 24, h[1] - 14 });
    var hurt_at: ?usize = null;
    for (0..200) |k| {
        g.step(.empty);
        if (g.health < max_health) {
            hurt_at = k;
            break;
        }
    }
    try t.expect(hurt_at != null);
    try t.expectEqual(@as(u8, max_health - robot_hit), g.health);
    // the lunge stops on the player, who flinches
    try t.expectEqual(robots_mod.State.recover, g.robots.state[0]);
    try t.expect(g.player.flinching());
    // again, but roll the moment the lunge starts
    var r = Game.init(&world_mod.overworld);
    r.player.place(.{ h[0] + 24, h[1] - 14 });
    var rolled = false;
    for (0..200) |_| {
        if (!rolled and r.robots.state[0] == .lunge) {
            r.step(press(.roll));
            rolled = true;
        } else r.step(.empty);
        if (rolled and r.player.mode != .roll) break;
    }
    try t.expect(rolled);
    try t.expectEqual(@as(u8, max_health), r.health);
}

test "four sword hits put a robot down with a clank each and a power down" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.robots.n = 1;
    g.robots.state[0] = .recover;
    g.robots.timer[0] = 60_000;
    const m = g.robots.middle(0);
    var clanks: u32 = 0;
    var downs: u32 = 0;
    for (0..robots_mod.max_hp) |_| {
        // stand left of it facing it, swing
        g.robots.pos[0] = g.robots.home[0];
        if (g.robots.alive(0)) {
            g.robots.state[0] = .recover;
            g.robots.timer[0] = 60_000;
        }
        g.player.place(.{ m[0] - 26, m[1] - 26 });
        g.player.dir = .right;
        g.stamina = max_stamina;
        g.step(.empty);
        g.step(press(.attack));
        for (0..light1.total() + hit_stop_ticks) |_| {
            g.step(.empty);
            clanks += @intFromBool(g.sounds.contains(.clank));
            downs += @intFromBool(g.sounds.contains(.robot_down));
        }
    }
    try t.expectEqual(@as(u32, robots_mod.max_hp - 1), clanks);
    try t.expectEqual(@as(u32, 1), downs);
    try t.expect(!g.robots.alive(0));
}

// steps until robot 0 lunges, with the player standing just right of it facing it
fn until_lunge(g: *Game) void {
    const h = g.world.robot_homes[0];
    g.player.place(.{ h[0] + 24, h[1] - 14 });
    g.player.dir = .left;
    for (0..200) |_| {
        if (g.robots.state[0] == .lunge) return;
        g.step(.empty);
    }
}

test "a parried lunge costs nothing and leaves the robot open; the riposte puts it down" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    until_lunge(&g);
    g.step(press(.parry));
    for (0..20) |_| {
        if (g.robots.open(0)) break;
        g.step(.empty);
    }
    try t.expect(g.robots.open(0));
    try t.expectEqual(@as(u8, max_health), g.health);
    try t.expect(g.player.mode != .attack);
    for (0..hit_stop_ticks + 3) |_| g.step(.empty);
    const before = g.stamina;
    g.step(press(.attack));
    try t.expectEqual(Player.Move.riposte, g.player.move);
    var downs: u32 = 0;
    for (0..combat.spec(.rusty, .riposte).total() + 10) |_| {
        g.step(.empty);
        downs += @intFromBool(g.sounds.contains(.robot_down));
    }
    try t.expectEqual(@as(u32, 1), downs);
    try t.expect(!g.robots.alive(0));
    try t.expectEqual(before, g.stamina);
}

test "a parry too early is no parry: the lunge lands in its recovery" {
    var g = Game.init(&world_mod.overworld);
    const h = g.world.robot_homes[0];
    g.player.place(.{ h[0] + 24, h[1] - 14 });
    for (0..200) |_| {
        if (g.robots.state[0] == .windup) break;
        g.step(.empty);
    }
    g.step(press(.parry));
    for (0..120) |_| {
        if (g.health < max_health) break;
        g.step(.empty);
    }
    try std.testing.expectEqual(@as(u8, max_health - robot_hit), g.health);
    try std.testing.expect(!g.robots.open(0));
}

test "the light chain spends stamina per hit; the heavy key swings heavy" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.step(press(.attack));
    for (0..light1.chain_from - 1) |_| g.step(.empty);
    g.step(press(.attack));
    g.step(.empty);
    try t.expectEqual(Player.Move.light2, g.player.move);
    try t.expect(g.sounds.contains(.swing));
    const l2 = combat.spec(.rusty, .light2).stamina;
    try t.expectEqual(@as(f32, max_stamina - light1.stamina - l2), g.stamina);
    var h = Game.init(&world_mod.overworld);
    h.step(press(.heavy));
    try t.expectEqual(Player.Move.heavy, h.player.move);
    try t.expectEqual(@as(f32, max_stamina - combat.spec(.rusty, .heavy).stamina), h.stamina);
}

// robot 0 alone, standing still (a long recovery) at its home; the player `dx` px left of
// it facing right
fn robot_target(g: *Game, dx: f32) [2]f32 {
    g.robots.n = 1;
    g.robots.state[0] = .recover;
    g.robots.timer[0] = 60_000;
    const m = g.robots.middle(0);
    g.player.place(.{ m[0] - dx, m[1] - 26 });
    g.player.dir = .right;
    return m;
}

test "a bolt flies from the hand and hits a robot down the line; it costs mana" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    _ = robot_target(&g, 70);
    g.step(press(.spell));
    try t.expectEqual(Player.Move.bolt1, g.player.move);
    try t.expectEqual(@as(f32, combat.max_mana - combat.spec(.rusty, .bolt1).mana), g.mana);
    var flew = false;
    for (0..60) |_| {
        g.step(.empty);
        flew = flew or g.bolts.n > 0;
        if (g.robots.hp[0] < robots_mod.max_hp) break;
    }
    try t.expect(flew);
    try t.expectEqual(@as(u8, robots_mod.max_hp - 1), g.robots.hp[0]);
    try t.expectEqual(@as(usize, 0), g.bolts.n);
}

test "blade hits fill mana; the saber takes more from robots" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    _ = robot_target(&g, 26);
    g.mana = 0;
    g.player.weapon = .saber;
    g.step(press(.attack));
    for (0..30) |_| g.step(.empty);
    const dealt = combat.spec(.saber, .light1).damage + combat.robot_bonus(.saber);
    try t.expectEqual(@as(u8, robots_mod.max_hp - dealt), g.robots.hp[0]);
    const dealt_f: f32 = @floatFromInt(dealt);
    try t.expectEqual(dealt_f * combat.mana_per_damage, g.mana);
}

test "the nova hits every robot around the player" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    _ = robot_target(&g, 20);
    g.player.mode = .attack;
    g.player.move = .nova;
    g.player.mode_ticks = combat.spec(.rusty, .nova).windup;
    g.cast(.nova);
    const left = robots_mod.max_hp - combat.spec(.rusty, .nova).damage;
    try t.expectEqual(@as(u8, left), g.robots.hp[0]);
}

test "hit during a greatsword swing: hearts lost, the swing goes on; swaps keep on respawn" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.step(press(.swap));
    try t.expect(g.sounds.contains(.switch_item) and g.player.weapon == .great);
    g.step(.empty);
    g.step(press(.attack));
    g.hurt(1, .{ g.player.pos[0] + 8, g.player.pos[1] + 40 });
    try t.expectEqual(@as(u8, max_health - 1), g.health);
    try t.expect(g.player.mode == .attack and !g.player.flinching());
    g.hurt(max_health, .{ 0, 0 });
    try t.expectEqual(Player.Weapon.great, g.player.weapon);
}

test "juice: harder hits hold longer and flash; a robot going down bursts into scrap" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    _ = robot_target(&g, 20);
    g.robots.hp[0] = 100;
    g.hit_robot(0, 1, .{ 0, 0 }, .clank);
    const light_stop = g.hit_stop;
    try t.expect(g.impact == 0 and g.sounds.contains(.clank));
    g.hit_robot(0, 3, .{ 0, 0 }, .clank_heavy);
    try t.expect(g.hit_stop > light_stop and g.impact == impact_ticks);
    try t.expect(g.sounds.contains(.clank_heavy));
    var oil: usize = 0;
    for (g.bits) |b| oil += @intFromBool(b.kind == .oil and b.ticks > 0);
    try t.expect(oil > 0);
    g.robots.hp[0] = 1;
    g.impact = 0;
    g.hit_robot(0, 1, .{ 0, 0 }, .clank);
    try t.expect(!g.robots.alive(0) and g.impact == impact_ticks);
    try t.expect(g.sounds.contains(.robot_down) and g.sounds.contains(.scrap));
    var scrap: usize = 0;
    for (g.bits) |b| scrap += @intFromBool(b.kind == .scrap and b.ticks > 0);
    try t.expect(scrap >= 6);
}

test "juice: each weapon swings and hits robots with its own sound" {
    const t = std.testing;
    const want = [_][3]sfx.Sfx{
        .{ .swing, .clank, .clank },
        .{ .swing_great, .clank_heavy, .clank_heavy },
        .{ .swing_saber, .sizzle_hit, .sizzle_hit },
    };
    for (std.enums.values(Player.Weapon)[0..combat.weapons], want) |w, snd| {
        var g = Game.init(&world_mod.overworld);
        _ = robot_target(&g, 22);
        g.robots.hp[0] = 100;
        g.player.weapon = w;
        g.step(press(.attack));
        try t.expect(g.sounds.contains(snd[0]));
        var heard = false;
        for (0..40) |_| {
            g.step(.empty);
            heard = heard or g.sounds.contains(snd[1]);
        }
        try t.expect(heard);
    }
}

test "juice: a parry clangs and flashes, a bolt bursts where it lands, the nova rings" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    until_lunge(&g);
    g.step(press(.parry));
    var flashed = false;
    var clang = false;
    for (0..20) |_| {
        g.step(.empty);
        flashed = flashed or g.impact > 0;
        clang = clang or g.sounds.contains(.parry);
        if (g.robots.open(0)) break;
    }
    try t.expect(flashed and clang);
    var b = Game.init(&world_mod.overworld);
    b.step(press(.spell));
    var popped = false;
    for (0..80) |_| {
        b.step(.empty);
        popped = popped or b.sounds.contains(.bolt_hit);
    }
    try t.expect(popped and b.bolts.n == 0);
    b.cast(.nova);
    try t.expect(b.nova_age == 0 and b.sounds.contains(.nova));
}

test "wolf time: a change needs a quarter, drains as a wolf, forces the change back" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.wolf_time = wolf_min - 1;
    g.step(press(.morph));
    try t.expect(g.player.mode != .morph and g.sounds.contains(.tired));
    g.wolf_time = wolf_max;
    g.step(.empty);
    g.step(press(.morph));
    try t.expect(g.player.mode == .morph and g.sounds.contains(.morph_in));
    for (0..Player.morph_in) |_| g.step(.empty);
    try t.expect(g.player.wolf);
    const before = g.wolf_time;
    for (0..60) |_| g.step(.empty);
    try t.expectEqual(before - 60, g.wolf_time);
    g.wolf_time = 1;
    g.step(.empty);
    g.step(.empty);
    try t.expect(g.player.mode == .morph and !g.player.morph_to);
    for (0..Player.morph_out + 1) |_| g.step(.empty);
    try t.expect(!g.player.wolf);
    const low = g.wolf_time;
    g.step(.empty);
    try t.expect(g.wolf_time > low);
}

test "the howl staggers robots around and costs wolf time; claws rake" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    _ = robot_target(&g, 30);
    g.robots.state[0] = .chase;
    g.player.wolf = true;
    g.player.weapon = .saber;
    const before = g.wolf_time;
    g.cast(.howl);
    try t.expectEqual(robots_mod.State.stagger, g.robots.state[0]);
    try t.expectEqual(@as(u8, robots_mod.max_hp), g.robots.hp[0]);
    try t.expect(g.wolf_time < before and g.sounds.contains(.howl) and g.nova_howl);
    // claws take the wolf's damage (no saber bonus) with a rake
    var c = Game.init(&world_mod.overworld);
    _ = robot_target(&c, 22);
    c.robots.hp[0] = 100;
    c.player.wolf = true;
    c.player.weapon = .saber;
    c.step(press(.attack));
    try t.expect(c.sounds.contains(.claw));
    var raked = false;
    for (0..30) |_| {
        c.step(.empty);
        raked = raked or c.sounds.contains(.rake);
    }
    try t.expect(raked);
    try t.expectEqual(@as(u8, 100 - combat.spec(.wolf, .light1).damage), c.robots.hp[0]);
}
