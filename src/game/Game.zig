const std = @import("std");
const art = @import("art.zig");
const world_mod = @import("world.zig");
const Player = @import("Player.zig");
const input = @import("input.zig");
const lighting = @import("lighting.zig");
const dialogue = @import("dialogue.zig");
const voice = @import("voice.zig");
const items = @import("items.zig");
const sfx = @import("sfx.zig");
const ambience = @import("ambience.zig");
const weather_mod = @import("weather.zig");
const robots_mod = @import("robots.zig");
const combat = @import("combat.zig");
const spells = @import("spells.zig");
const particles = @import("particles.zig");
const air = @import("air.zig");
const scene = @import("scene.zig");
const tripod = @import("tripod.zig");
const sight = @import("sight.zig");
const ui_mod = @import("ui.zig");
const kit_mod = @import("kit.zig");

const Game = @This();

pub const ticks_per_second = 60;
pub const max_health = 6;
const last_heart = 2;
pub const hurt_ticks = 60;
const knock_speed = 3.0;
const apple_heals = 2;
const hit_stop_ticks = 3;
const stop_per_hp = 1;
const shake_per_hp = 2;
const down_stop = 3;
const impact_damage = 3;
pub const impact_ticks = 2;
const clink_stop_ticks = 2;
const shake_ticks = 6;
const wobble_ticks = 18;
pub const max_stamina = 100.0;
const parry_stop_ticks = 5;
const bolt_out = 8.0;
const bolt_up = 10.0;
const nova_sparks = 10;
pub const wolf_max = 40.0 * 60.0;
pub const wolf_min = wolf_max / 4.0;
const howl_cost = 5.0 * 60.0;
pub const howl_radius = 56.0;
pub const nova_ticks = 12;
const stamina_rest_ticks = 40;
const stamina_regen = 1.2;
const wet_ground = 0.3;
const soak_per_tick = 1.0 / 600.0;
const dry_per_tick = 1.0 / (2.0 * lighting.ticks_per_hour);
const step_wander = 5;
const step_pan = 6;
const foot_b_pitch = 6;
const turn_gain = 170;
const settle_gain = 140;
const pivot_gain = 90;
const step_quiet = 6;
const hit_wander = 16;
const leap_shake = 4;
const leap_shake_charged = 7;
const growl_every = 30;
const growl_rise = 10;
const growl_top = 40;
const growl_gain = 200;
const idle_growl_odds = 6;
const idle_growl_gain = 110;
const idle_growl_pitch = -20;
const winded_after = 3 * ticks_per_second;
const winded_ticks = 3 * ticks_per_second;
const pant_every = 18;
const echo_ticks = 24;
const echo_gain = 101;
const echo_pitch = -15;
const reach = 12;

pub const Talk = struct {
    speech: *const dialogue.Speech,
    page: u8 = 0,
    ticks: u16 = 0,
    wait: u8 = ui_mod.open_ticks,

    fn full_text(t: Talk) []const u8 {
        return t.speech.pages[t.page];
    }

    pub fn text(t: Talk) []const u8 {
        const all = t.full_text();
        return all[0..dialogue.shown(all, t.ticks, t.speech.pace())];
    }

    pub fn done(t: Talk) bool {
        return t.text().len == t.full_text().len;
    }

    pub fn last_page(t: Talk) bool {
        return t.page + 1 == t.speech.pages.len;
    }

    pub fn turning(t: Talk) ?u8 {
        if (t.page == 0 or t.wait == 0) return null;
        return ui_mod.turn_ticks - t.wait;
    }

    fn step(t: *Talk) ?usize {
        if (t.wait > 0) {
            t.wait -= 1;
            return null;
        }
        const before = t.text().len;
        t.ticks +|= 1;
        return if (t.text().len > before) before else null;
    }

    fn press(t: *Talk) bool {
        if (!t.done()) {
            t.wait = 0;
            t.ticks = dialogue.type_ticks(t.full_text(), t.speech.pace());
            return true;
        }
        if (t.last_page()) return false;
        t.page += 1;
        t.ticks = 0;
        t.wait = ui_mod.turn_ticks;
        return true;
    }
};

pub const Shot = struct {
    obj: usize,
    pos: [2]f32,
    vel: [2]f32,
    z: f32,
    vz: f32,
};

pub const Drop = struct { pos: [2]f32 = .{ 0, 0 }, item: items.Item = .apple, alive: bool = false };

const max_drops = 8;
const throw_speed = 3.2;
const throw_lift = 0.7;
const carry_height = 18.0;
const gravity = 0.12;
const drop_reach = 10;
const robot_feet_dy = 8;
const banger_from = 6;
const banger_until = 20;
const banger_mouth_px: f32 = 10;
const banger_mouth_z: f32 = 20;
const banger_dust_speed: f32 = 4.5;
const banger_front_rings = 3;
const banger_front_rays = 5;
const banger_blast = robots_mod.creatures.get(.banger).blast.?;
const tripod_dust_px = 16;
const tripod_chest = 12;
comptime {
    const follow = tripod.beam.follow;
    if (!(follow > Player.run_speed and follow < Player.roll_speed))
        @compileError("the beam must outrun a run and lose a roll");
}
const drip_reach = [2]f32{ 240, 140 };
const drip_rate = 0.08;
const crown_bottom = 31;
const ember_every = 30;
const zap_extra = 4;
const arc_z = 5;
const roll_kick_ticks = 4;
const bolt_glow_z = 20;
pub const cable_end = [2]f32{ 5, 4 };
const contact_px = 6;
const heel_px = 3;

world: *const world_mod.World,
solid: world_mod.Solid,
gone: std.StaticBitSet(world_mod.max_objects) = .empty,
carry: ?usize = null,
shot: ?Shot = null,
drops: [max_drops]Drop = @splat(.{}),
parts: particles.Pool = .{},
blade_was_out: bool = false,
swing_kicked: bool = false,
tick: u32 = 0,
day_tick: u32 = lighting.start_hour * lighting.ticks_per_hour,
day: u32 = 0,
weather_forced: ?weather_mod.State = null,
stamina: f32 = max_stamina,
stamina_rest: u32 = 0,
mana: f32 = combat.max_mana,
wolf_time: f32 = wolf_max,
bolts: spells.Bolts = .{},
swing_landed: bool = false,
swing_rang: bool = false,
swing_robots: u16 = 0,
robots: robots_mod.Robots = .{},
hit_stop: u8 = 0,
shake: u8 = 0,
impact: u8 = 0,
nova_at: [2]f32 = .{ 0, 0 },
nova_age: u8 = nova_ticks,
nova_howl: bool = false,
bang_at: [2]f32 = .{ 0, 0 },
bang_age: u16 = std.math.maxInt(u16),
dummy_wobble: u8 = 0,
dummy_side: i8 = 1,
dummy_hits: u32 = 0,
wetness: f32 = 0,
player: Player,
prev: input.Actions = .empty,
talk: ?Talk = null,
inventory: items.Inventory = .{},
taken: std.StaticBitSet(world_mod.max_pickups) = .empty,
used: std.StaticBitSet(world_mod.max_things) = .empty,
bag_open: bool = false,
ui: ui_mod.State = .{},
counts: std.enums.EnumArray(items.Item, u8) = .initFill(0),
menu_open: bool = false,
quit: bool = false,
health: u8 = max_health,
hurt_cool: u16 = 0,
winded: u16 = 0,
stepped_at: u32 = 0,
foot_next: u1 = 0,
sounds: sfx.Set = .empty,
gain: sfx.Gains = .initFill(sfx.full),
pan: sfx.Pans = .initFill(0),
pitch: sfx.Pitches = .initFill(0),
beds: ambience.Levels = .initFill(.{}),
room: ambience.Room = .{},
calls: ambience.Calls = .{},
draw_t: f32 = 1,
pad_glyphs: bool = false,

pub fn init(world: *const world_mod.World) Game {
    var solid = world.solid;
    for (world.obj_pos) |p| solid[tile_index(p)] = true;
    var robots: robots_mod.Robots = .init(world.robot_homes, world.robot_kinds);
    robots.cover = &world.cover;
    return .{
        .world = world,
        .player = .init(world.spawn),
        .solid = solid,
        .robots = robots,
    };
}

pub fn tile_index(p: [2]f32) usize {
    const tx: usize = @intFromFloat(@max(p[0], 0) / art.tile_px);
    const ty: usize = @intFromFloat(@max(p[1], 0) / art.tile_px);
    const row: usize = @min(ty, world_mod.h - 1);
    const col: usize = @min(tx, world_mod.w - 1);
    return row * world_mod.w + col;
}

pub fn hear(self: *const Game, sink: anytype) void {
    var it = self.sounds.iterator();
    while (it.next()) |s| {
        sink.play(sfx.samples.get(s), self.gain.get(s), self.pan.get(s), self.pitch.get(s));
    }
    sink.set_levels(&self.beds.values);
    sink.set_room(self.room);
    for (self.calls.slice()) |c| sink.play_call(c);
}

pub fn step(self: *Game, actions: input.Actions) void {
    defer self.step_ui();
    if (self.menu(actions)) return;
    self.impact -|= 1;
    if (self.hit_stop > 0) {
        self.hit_stop -= 1;
        self.shake -|= 1;
        self.sounds = .empty;
        self.calls = .{};
        return;
    }
    self.shake -|= 1;
    self.nova_age +|= 1;
    self.bang_age +|= 1;
    self.dummy_wobble -|= 1;
    self.parts.seed(self.tick);
    self.parts.step();
    const interact = actions.contains(.interact) and !self.prev.contains(.interact);
    const cycle = actions.contains(.item) and !self.prev.contains(.item);
    const bag = actions.contains(.bag) and !self.prev.contains(.bag);
    const nav = [2]i8{
        self.edge_axis(actions, .left, .right),
        self.edge_axis(actions, .up, .down),
    };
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
    self.calls = .{};
    self.gain = .initFill(sfx.full);
    self.pan = .initFill(0);
    self.pitch = .initFill(0);
    if (cycle and self.talk == null) {
        self.inventory.cycle_held();
        self.sounds.insert(.switch_item);
    }
    if (self.talk) |*t| {
        in = .{};
        if (t.step()) |i| if (voice.blip(t.speech.speaker, t.full_text(), i)) |b| {
            self.sounds.insert(b.sound);
            self.gain.set(b.sound, b.gain);
            self.pitch.set(b.sound, b.pitch);
        };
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
            if (self.bag_open) self.ui.cursor = .{ .slot = self.first_filled_slot() };
        } else if (nav[0] != 0 or nav[1] != 0) {
            self.ui.cursor.move(nav, scene.bag_pitch);
        } else if (interact) {
            self.use_slot();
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
    if (self.carry != null) in.press = .none;
    in.tired = self.stamina <= 0;
    in.mana = self.mana;
    in.riposte_ok = self.riposte_target() != null;
    const changed = self.player.form != .human;
    if (in.morph and !changed and self.wolf_time < wolf_min) {
        in.morph = false;
        self.cue(.tired, self.kit().tired, 0);
    }
    const forced = changed and self.wolf_time <= 0 and self.player.mode != .morph;
    if (forced) in.morph = true;
    const fe = self.player.feet();
    in.wade = self.world.shallow[tile_index(.{ fe[0] + fe[2] / 2, fe[1] + fe[3] / 2 })];
    if (in.y > 0 and self.player.hop == null and self.player.mode != .roll) self.ledge_hop();
    const frame = self.player.frame();
    const strode = self.player.mode == .walk or self.player.mode == .run;
    const was_facing = self.player.dir;
    const rolling = self.player.mode == .roll;
    const hopping = self.player.hop != null;
    const ran = self.player.running;
    self.player.update(in, &self.solid);
    const k = self.kit();
    if (self.player.mode == .roll) self.cut_bush();
    self.fly();
    const dash_over = rolling and (self.player.mode != .roll or self.player.events.rolled);
    const hop_over = hopping and self.player.hop == null;
    if (k.lands and (dash_over or hop_over)) self.step_sound(1, sfx.full);
    if (self.player.events.rolled) {
        self.cue(.roll, k.roll, 0);
        self.spend(self.player.shape().dash_cost);
        self.kick(self.ear(), self.behind_roll(), 0.7, 3);
    } else if (self.player.mode == .roll and self.player.mode_ticks % roll_kick_ticks == 0) {
        self.kick(self.ear(), self.behind_roll(), 0.5, 1);
    }
    if (self.player.events.morphing) {
        const change: sfx.Sfx = if (self.player.morph_to == .human) .morph_out else .morph_in;
        self.sounds.insert((if (forced) k.torn else null) orelse change);
        const me = self.player.sprite();
        const mid = [2]f32{ me.x + art.tile_px / 2, me.y + art.tile_px };
        self.shed(.tuft, mid, world_mod.bottom(me), 10, 0.8);
    }
    self.wolf_gauge();
    if (self.player.events.denied) self.cue(.tired, k.tired, 0);
    if (self.player.events.swapped) self.sounds.insert(.switch_item);
    if (self.player.events.started) |m| {
        const sp = self.player.spec();
        if (m != .parry and sp.cast == .none) self.cue(switch (self.player.fighter()) {
            .rusty => .swing,
            .great => .swing_great,
            .saber => .swing_saber,
            .claws => .claw,
        }, k.strike.get(m), 0);
        if (self.player.events.spend > 0) self.spend(self.player.events.spend);
        self.mana -= sp.mana;
        self.swing_landed = false;
        self.swing_rang = false;
        self.swing_robots = 0;
        self.swing_kicked = false;
    }
    const blade = self.player.sword_box();
    if (blade) |box| self.strike(box);
    const pounce = self.player.spec().motion == .pounce;
    if (pounce and blade != null and !self.blade_was_out) {
        if (k.leap) |c| self.cue(.roll, c, 0);
        const roar = if (self.player.move == .charged) k.roar else null;
        if (roar) |r| self.put(r, sfx.full, 0, self.wander(hit_wander));
    }
    const charging = self.player.move == .charge;
    if (self.blade_was_out and blade == null and pounce and !charging) {
        const f = self.player.feet();
        const paws = [2]f32{ f[0] + f[2] / 2, f[1] + f[3] + 1 };
        self.kick(paws, 0, std.math.pi, 4);
        self.parts.burst(.clod, paws, 1, 5, 1.3, 1.3);
        if (k.landing) |c| self.cue(.thud, c, 0);
        if (k.lands) self.step_sound(0, sfx.full);
        const jolt: u8 = if (self.player.move == .charged) leap_shake_charged else leap_shake;
        self.shake = @max(self.shake, jolt);
    }
    self.blade_was_out = blade != null;
    self.charge_growl();
    self.cast(self.player.cast_now());
    self.fly_bolts();
    self.machines();
    self.rest();
    self.breathe(ran);
    const moving = self.player.mode == .walk or self.player.mode == .run;
    const now = self.player.frame();
    const contacts = self.player.shape().look.steps;
    const footfall = moving and strode and now != frame and
        (now == contacts[0] or now == contacts[1]);
    const quiet = self.tick -% self.stepped_at >= step_quiet;
    if (!footfall and quiet and moving and strode and self.player.dir != was_facing) {
        self.step_sound(self.foot_next, turn_gain);
        if (k.pivot) |p| self.put(p, pivot_gain, self.body_pan(0), self.wander(step_wander));
    }
    if (!footfall and quiet and strode and !moving and self.player.mode == .idle)
        self.step_sound(self.foot_next, settle_gain);
    if (footfall) {
        const second = now == contacts[1];
        self.step_sound(@intFromBool(second), sfx.full);
        const f2 = self.player.feet();
        const side: f32 = if (second) 2 else -2;
        const across = self.player.dir == .up or self.player.dir == .down;
        const foot = [2]f32{
            f2[0] + f2[2] / 2 + (if (across) side else 0),
            f2[1] + f2[3] - 1 + (if (across) 0 else side / 2),
        };
        const back = facing_angle(self.player.dir) + std.math.pi;
        self.kick(foot, back, 0.6, if (self.player.mode == .run) 2 else 1);
    }
    const crowns = self.ambient_particles();
    self.hazards();
    const f = self.player.feet();
    const tx: usize = @intFromFloat(std.math.clamp(f[0] / art.tile_px, 0, world_mod.w - 1));
    const ty: usize = @intFromFloat(std.math.clamp(f[1] / art.tile_px, 0, world_mod.h - 1));
    const listener = self.ear();
    if (self.nova_howl and self.nova_age == echo_ticks)
        self.put(.howl, echo_gain, forest_side(tx, ty), echo_pitch);
    const heard = ambience.sounds(.{
        .tick = self.tick,
        .hour = self.hour(),
        .water = nearest(self.world.water, listener),
        .buzz = nearest(self.world.buzz, listener),
        .near = self.world.near[ty * world_mod.w + tx],
        .forest_pan = forest_side(tx, ty),
        .weather = self.weather(),
        .at = .{ f[0], f[1] },
        .still = self.player.mode == .idle,
        .crowns = crowns,
        .scared = self.scared(listener),
        .howled = if (self.nova_howl) self.nova_age else ambience.long_ago,
    });
    for (heard.shots.slice()) |s| self.put(s.sound, s.gain, s.pan, s.pitch);
    self.beds = heard.beds;
    self.room = heard.room;
    self.calls = heard.calls;
    self.tick += 1;
    self.day_tick = (self.day_tick + 1) % lighting.ticks_per_day;
    if (self.day_tick == 0) self.day += 1;
    const rain = self.weather().rain();
    const rate: f32 = if (rain > self.wetness) soak_per_tick else -dry_per_tick;
    self.wetness = std.math.clamp(self.wetness + rate, 0, @max(rain, self.wetness));
}

fn strike(self: *Game, box: [4]f32) void {
    const s = self.player.spec();
    if (!self.swing_kicked) {
        self.swing_kicked = true;
        self.graze(box);
    }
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
        comptime std.debug.assert(robots_mod.max <= @bitSizeOf(u16));
        const bit = @as(u16, 1) << @intCast(i);
        if (self.swing_robots & bit != 0 or !self.robots.alive(i)) continue;
        if (!overlap(box, self.robots.body_of(i))) continue;
        self.swing_robots |= bit;
        const damage = s.damage + combat.classes.get(self.player.fighter()).robot_bonus;
        const sound: sfx.Sfx = switch (self.player.fighter()) {
            .rusty => .clank,
            .great => .clank_heavy,
            .saber => .sizzle_hit,
            .claws => .rake,
        };
        self.gain_mana(@floatFromInt(self.hit_robot(i, damage, s.poise, self.ear(), sound)));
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

pub fn dummy_body(self: *const Game) [4]f32 {
    const d = self.world.dummy;
    return .{ d[0] + 3, d[1] + 4, 10, 26 };
}

fn hit_dummy(self: *Game, side: i8, damage: u8) void {
    const d = self.world.dummy;
    self.dummy_hits += 1;
    self.dummy_wobble = wobble_ticks;
    self.dummy_side = side;
    self.impact_by(damage, false);
    const at = [2]f32{ d[0] + 8, d[1] + 14 };
    const foot = d[1] + 2 * art.tile_px - 1;
    const from = [2]f32{ at[0] - @as(f32, @floatFromInt(side)) * art.tile_px, at[1] };
    self.fling(.straw, at, foot, from, 4 + 2 * @as(usize, damage));
    self.fling(.chaff, at, foot, from, 3 + @as(usize, damage));
    self.hit_cue(.thwack, self.kit().hit.get(.dummy), sfx.pan_of(d[0] + 8 - self.ear()[0]));
}

fn hit_robot(self: *Game, i: usize, damage: u8, poise: u8, from: [2]f32, sound: sfx.Sfx) u8 {
    const m = self.robots.middle(i);
    const before = self.robots.hp[i];
    const hit = self.robots.hit(i, from, damage, poise);
    const taken = before - self.robots.hp[i];
    const foot = m[1] + robot_feet_dy;
    if (hit == .clink) {
        const clink: sfx.Sfx = if (self.robots.kind[i] == .crab) .crab_clink else .clink;
        self.spark_off(m, foot, from, 8);
        self.sounds.insert(clink);
        self.pan.set(clink, sfx.pan_of(m[0] - self.ear()[0]));
        self.hit_stop = clink_stop_ticks;
        return 0;
    }
    const down = hit == .down;
    self.impact_by(taken, down or hit == .broke);
    self.spark_off(m, foot, from, 5 + taken);
    self.fling(.oil, m, foot, from, 2 + @as(usize, taken));
    const pan = sfx.pan_of(m[0] - self.ear()[0]);
    if (!down) {
        self.hit_cue(sound, self.kit().hit.get(.robot), pan);
        return taken;
    }
    self.put(.robot_down, sfx.full, pan, 0);
    self.shed(.scrap, m, foot, 8, 1.4);
    self.shed(.oil, m, foot, 4, 1.1);
    self.parts.burst(.spark, .{ m[0], foot + 1 }, foot - m[1], 10, 1.4, 1.6);
    const wreck = wreck_sound(self.robots.kind[i]);
    if (self.robots.kind[i] == .tripod) {
        const lens = tripod.lens_at(&self.robots, i);
        const ground = self.robots.feet(i);
        self.parts.burst(.fleck, ground, ground[1] - lens[1], 9, 1.3, 1.2);
    }
    self.sounds.insert(wreck);
    self.pan.set(wreck, sfx.pan_of(m[0] - self.ear()[0]));
    if (i % 2 == 0) self.drop(.{ m[0] - 8, m[1] - 8 }, .soda);
    return taken;
}

fn impact_by(self: *Game, damage: u8, felled: bool) void {
    const more = damage -| 1;
    const extra: u8 = if (felled) down_stop else 0;
    self.hit_stop = hit_stop_ticks + more * stop_per_hp + extra;
    self.shake = shake_ticks + more * shake_per_hp;
    if (felled or damage >= impact_damage) self.impact = impact_ticks;
}

fn hit_object(self: *Game, i: usize) bool {
    const p = self.world.obj_pos[i];
    switch (self.world.obj_kind[i]) {
        .bush => {
            self.remove_object(i);
            self.bush_bits(p);
            self.hit_cue(.rustle, self.kit().hit.get(.bush), 0);
            if (i % 4 == 0) self.drop(p, .apple);
        },
        .pot => {
            self.remove_object(i);
            self.shed(.shard, .{ p[0] + 8, p[1] + 10 }, p[1] + art.tile_px - 1, 6, 1);
            self.parts.burst(.dust, .{ p[0] + 8, p[1] + art.tile_px }, 1, 3, 0.4, 0.2);
            self.sounds.insert(.shatter);
        },
        .rock => {
            const at = [2]f32{ p[0] + 8, p[1] + 8 };
            self.spark_off(at, p[1] + art.tile_px - 1, self.ear(), 8);
            self.hit_cue(.clink, self.kit().hit.get(.rock), sfx.pan_of(p[0] + 8 - self.ear()[0]));
            self.hit_stop = clink_stop_ticks;
            return false;
        },
    }
    return true;
}

fn gain_mana(self: *Game, damage: f32) void {
    self.mana = @min(combat.max_mana, self.mana + damage * combat.mana_per_damage);
}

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
            self.parts.burst(.spark, mid, 4, nova_sparks, 1.8, 1.2);
            self.sounds.insert(.nova);
            self.shake = shake_ticks;
            const b = self.dummy_body();
            if (near(.{ b[0] + b[2] / 2, b[1] + b[3] - 4 }, mid)) {
                self.hit_dummy(if (b[0] + b[2] / 2 > mid[0]) 1 else -1, s.damage);
            }
            for (0..self.robots.n) |i| {
                if (self.robots.alive(i) and near(self.robots.middle(i), mid)) {
                    _ = self.hit_robot(i, s.damage, s.poise, mid, .clank);
                }
            }
            for (self.world.obj_pos, 0..) |p, i| {
                if (self.gone.isSet(i) or !near(.{ p[0] + 8, p[1] + 10 }, mid)) continue;
                _ = self.hit_object(i);
            }
        },
        .howl => {
            self.nova_at = mid;
            self.nova_age = 0;
            self.nova_howl = true;
            self.sounds.insert(.howl);
            self.bang_at = mid;
            self.bang_age = 0;
            self.shake = shake_ticks;
            self.wolf_time = @max(0, self.wolf_time - howl_cost);
            const r2 = howl_radius * howl_radius;
            for (0..self.robots.n) |i| {
                const m = self.robots.middle(i);
                const dx = m[0] - mid[0];
                const dy = m[1] - mid[1];
                if (!self.robots.alive(i) or dx * dx + dy * dy >= r2) continue;
                _ = self.robots.hit(i, mid, 0, s.poise);
            }
        },
    }
}

fn wolf_gauge(self: *Game) void {
    if (self.player.mode == .morph) return;
    self.wolf_time = std.math.clamp(self.wolf_time - self.player.shape().drain, 0, wolf_max);
}

fn fly_bolts(self: *Game) void {
    self.bolts.fly();
    if (self.tick % 2 == 0) for (self.bolts.pos[0..self.bolts.n]) |b| {
        const p = &self.parts;
        const v = [3]f32{ p.range(-0.2, 0.2), p.range(-0.1, 0.1), p.range(-0.1, 0.1) };
        p.emit(.trail, .{ b[0], b[1] + bolt_up }, bolt_glow_z, v);
    };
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
    const ground = [2]f32{ at[0], at[1] + bolt_up };
    self.parts.burst(.trail, ground, bolt_glow_z, 8, 1.2, 0);
    self.parts.burst(.spark, ground, bolt_glow_z, 3, 1, 0.8);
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
        _ = self.hit_robot(r, self.bolts.damage[i], combat.bolt_poise, back, .bolt_hit);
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

fn facing_angle(d: art.Dir) f32 {
    const v = facing_vec(d);
    return std.math.atan2(v[1], v[0]);
}

fn overlap(a: [4]f32, b: [4]f32) bool {
    return a[0] < b[0] + b[2] and a[0] + a[2] > b[0] and a[1] < b[1] + b[3] and a[1] + a[3] > b[1];
}

fn spend(self: *Game, cost: f32) void {
    self.stamina = @max(0, self.stamina - cost);
    self.stamina_rest = stamina_rest_ticks;
}

fn rest(self: *Game) void {
    if (self.player.mode == .attack or self.player.mode == .roll) return;
    if (self.stamina_rest > 0) {
        self.stamina_rest -= 1;
        return;
    }
    self.stamina = @min(max_stamina, self.stamina + stamina_regen);
}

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

fn fly(self: *Game) void {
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
    self.parts.burst(.shard, s.pos, 1, 6, 1, 1.2);
    self.parts.burst(.dust, s.pos, 1, 3, 0.4, 0.2);
    const landed: sfx.Sfx = if (kind == .rock) .thud else .shatter;
    self.sounds.insert(landed);
    self.pan.set(landed, sfx.pan_of(s.pos[0] - self.ear()[0]));
    if (kind == .pot and s.obj % 3 == 0) self.drop(.{ s.pos[0] - 8, s.pos[1] - 8 }, .apple);
    self.shot = null;
}

fn shed(self: *Game, kind: particles.Kind, at: [2]f32, foot: f32, n: usize, speed: f32) void {
    self.parts.burst(kind, .{ at[0], foot + 1 }, foot - at[1], n, speed, 1.2);
}

fn fling(self: *Game, kind: particles.Kind, at: [2]f32, foot: f32, from: [2]f32, n: usize) void {
    const dir = std.math.atan2(at[1] - from[1], at[0] - from[0]);
    self.parts.spray(kind, .{ at[0], foot + 1 }, foot - at[1], n, dir, 0.9, 1.1, 1.2);
}

fn spark_off(self: *Game, at: [2]f32, foot: f32, from: [2]f32, n: usize) void {
    const dir = std.math.atan2(from[1] - at[1], from[0] - at[0]);
    const meet = [2]f32{ at[0] + @cos(dir) * contact_px, at[1] + @sin(dir) * contact_px / 2 };
    const ground = [2]f32{ meet[0], foot + 3 };
    self.parts.emit(.glint, ground, foot - meet[1], .{ 0, 0, 0 });
    self.parts.spray(.spark, ground, foot - meet[1], n, dir + std.math.pi, 1.3, 1.5, 1.7);
}

fn kick(self: *Game, at: [2]f32, dir: f32, spread: f32, n: usize) void {
    const t = tile_index(at);
    const p = &self.parts;
    const heel = [2]f32{ at[0] + @cos(dir) * heel_px, at[1] + @sin(dir) * heel_px / 2 };
    if (self.world.shallow[t]) return p.spray(.drop, heel, 1, n + 4, dir, spread + 0.9, 0.7, 1.8);
    const under = self.world.surface[t];
    if (under == .wood) return;
    if (self.wetness > wet_ground) return p.spray(.drop, heel, 0, n, dir, spread, 0.5, 0.9);
    switch (under) {
        .path => p.spray(.dust, heel, 0.5, n + 2, dir, spread + 0.3, 0.9, 0.35),
        .sand => {
            p.spray(.grain, heel, 0, n + 3, dir, spread, 1.0, 1.1);
            p.spray(.dust, heel, 0.5, 1, dir, spread, 0.6, 0.3);
        },
        .grass => if (n >= 2 or p.chance(3))
            p.spray(.blade, heel, 0, 1 + n / 3, dir, spread, 0.6, 1.3),
        .wood => {},
    }
}

fn behind_roll(self: *const Game) f32 {
    const v = self.player.roll_vel;
    if (v[0] == 0 and v[1] == 0) return facing_angle(self.player.dir) + std.math.pi;
    return std.math.atan2(-v[1], -v[0]);
}

fn graze(self: *Game, box: [4]f32) void {
    const at = [2]f32{ box[0] + box[2] / 2, box[1] + box[3] / 2 };
    const t = tile_index(at);
    if (self.solid[t] or self.world.shallow[t]) return;
    const out = facing_angle(self.player.dir);
    if (self.player.shape().digs) {
        self.parts.spray(.clod, at, 1, 3, out, 0.8, 0.7, 1.1);
        self.kick(at, out, 0.8, 2);
        return;
    }
    if (self.world.surface[t] != .grass) return;
    self.parts.spray(.blade, at, 2, 3, out, 1.2, 0.5, 1.1);
}

fn bush_bits(self: *Game, p: [2]f32) void {
    const foot = p[1] + art.tile_px - 1;
    self.shed(.leaf, .{ p[0] + 8, p[1] + 9 }, foot, 6, 1);
    self.shed(.blade, .{ p[0] + 8, p[1] + 9 }, foot, 4, 0.7);
}

fn ambient_particles(self: *Game) air.Crowns {
    const me = self.ear();
    const p = &self.parts;
    if (ambience.cable_spark(self.tick)) for (self.world.buzz) |b| {
        if (!close_by(b, me, drip_reach)) continue;
        const end = [2]f32{ b[0] + cable_end[0], b[1] + cable_end[1] };
        p.emit(.arc, end, arc_z, .{ 0, 0, 0 });
        p.burst(.zap, end, arc_z, 4 + p.rand() % (zap_extra + 1), 1, 2.3);
    };
    const wet = @max(self.weather().rain(), self.wetness);
    if (wet > 0) for (self.world.trees) |t| {
        if (!close_by(.{ t[0] + art.tile_px, t[1] + 3 * art.tile_px }, me, drip_reach)) continue;
        if (p.range(0, 1) > wet * drip_rate) continue;
        const edge = if (p.chance(2)) p.range(1, 8) else p.range(25, 31);
        const at = [2]f32{ t[0] + edge, t[1] + p.range(56, 66) };
        p.emit(.drip, at, at[1] - t[1] - crown_bottom, .{ 0, 0, 0 });
    };
    const h = self.hour();
    const dark = h >= 19.5 or h < 5.5;
    if (dark and self.tick % ember_every == 0) if (scene.lantern_flame(self)) |fl| {
        const v = [3]f32{ p.range(-0.2, 0.2), 0, p.range(0.25, 0.4) };
        p.emit(.ember, .{ fl.at[0] + p.range(-1, 1), fl.foot }, fl.foot - fl.at[1], v);
    };
    const now: air.Now = .{ .tick = self.tick, .at = me, .hour = h, .weather = self.weather() };
    return air.spawn(p, self.world, now);
}

fn close_by(a: [2]f32, b: [2]f32, box: [2]f32) bool {
    return @abs(a[0] - b[0]) < box[0] and @abs(a[1] - b[1]) < box[1];
}

fn drop(self: *Game, at: [2]f32, item: items.Item) void {
    for (&self.drops) |*d| if (!d.alive) {
        d.* = .{ .pos = at, .item = item, .alive = true };
        return;
    };
}

fn cut_bush(self: *Game) void {
    const ahead = self.feet_and_reach()[1];
    for (self.world.obj_pos, self.world.obj_kind, 0..) |p, k, i| {
        if (k != .bush or self.gone.isSet(i) or !in_tile(ahead, p)) continue;
        self.remove_object(i);
        self.bush_bits(p);
        self.hit_cue(.rustle, self.kit().hit.get(.bush), 0);
        if (i % 4 == 0) self.drop(p, .apple);
    }
}

fn menu(self: *Game, actions: input.Actions) bool {
    const toggle = actions.contains(.menu) and !self.prev.contains(.menu);
    const quit = actions.contains(.item) and !self.prev.contains(.item);
    if (!toggle and !self.menu_open) return false;
    self.sounds = .empty;
    self.calls = .{};
    if (toggle) {
        self.menu_open = !self.menu_open;
        self.sounds.insert(if (self.menu_open) .bag_open else .bag_close);
    } else if (quit) {
        self.quit = true;
    }
    self.prev = actions;
    return self.menu_open or toggle;
}

fn step_ui(self: *Game) void {
    const u = &self.ui;
    u.talk.set(self.talk != null);
    u.bag.set(self.bag_open);
    u.menu.set(self.menu_open);
    u.step();
    u.hud.stamina(scene.stamina_px(self.stamina), self.player.events.denied);
    u.hud.hearts(self.health);
    u.hud.wield(@backingInt(self.player.weapon));
    for (std.enums.values(items.Item)) |it| {
        const n = self.inventory.count_of(it);
        const was = self.counts.get(it);
        if (n > was) u.hud.got(@backingInt(it), n - was);
        self.counts.set(it, n);
    }
}

fn edge_axis(self: *const Game, actions: input.Actions, neg: input.Action, pos: input.Action) i8 {
    const n = actions.contains(neg) and !self.prev.contains(neg);
    const p = actions.contains(pos) and !self.prev.contains(pos);
    return @as(i8, @intFromBool(p)) - @intFromBool(n);
}

pub fn bag_item(self: *const Game, s: u8) ?items.Item {
    const inv = &self.inventory;
    if (s < ui_mod.bag_cols) {
        var k: u8 = 0;
        for (std.enums.values(items.Item)) |it| {
            if (items.info.get(it).kind != .key or !inv.keys.contains(it)) continue;
            if (k == s) return it;
            k += 1;
        }
        return null;
    }
    const i = s - ui_mod.bag_cols;
    return if (i < inv.len) inv.item[i] else null;
}

fn first_filled_slot(self: *const Game) u8 {
    for (0..ui_mod.bag_slots) |s| if (self.bag_item(@intCast(s)) != null) return @intCast(s);
    return 0;
}

fn use_slot(self: *Game) void {
    const it = self.bag_item(self.ui.cursor.slot) orelse return;
    const info = items.info.get(it);
    if (info.kind == .key) {
        self.inventory.held = if (self.inventory.held == it) null else it;
        self.sounds.insert(.switch_item);
    } else if (info.heals > 0 and self.health < max_health and self.inventory.take(it)) {
        self.health = @min(max_health, self.health + info.heals);
        self.sounds.insert(.eat);
    } else return;
    self.ui.cursor.used = 0;
}

fn ledge_hop(self: *Game) void {
    const f = self.player.feet();
    const below = [2]f32{ f[0] + f[2] / 2, f[1] + f[3] + 1 };
    const i = tile_index(below);
    if (!self.world.ledge[i]) return;
    const ty: f32 = @floatFromInt(i / world_mod.w);
    const land_feet_top = (ty + 1) * art.tile_px + 1;
    self.player.start_hop(land_feet_top - 24);
    self.cue(.hop, self.kit().hop, 0);
}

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

fn ear(self: *const Game) [2]f32 {
    const f = self.player.feet();
    return .{ f[0] + f[2] / 2, f[1] + f[3] / 2 };
}

fn kit(self: *const Game) *const kit_mod.Kit {
    return self.player.shape().kit;
}

fn put(self: *Game, s: sfx.Sfx, gain: u8, pan: i8, pitch: i8) void {
    self.sounds.insert(s);
    self.gain.set(s, gain);
    self.pan.set(s, pan);
    self.pitch.set(s, pitch);
}

fn cue(self: *Game, base: sfx.Sfx, c: kit_mod.Cue, pan: i8) void {
    self.cue_off(base, c, pan, 0);
}

fn hit_cue(self: *Game, base: sfx.Sfx, c: kit_mod.Cue, pan: i8) void {
    self.cue_off(base, c, pan, self.wander(hit_wander));
}

fn cue_off(self: *Game, base: sfx.Sfx, c: kit_mod.Cue, pan: i8, off: i8) void {
    const side = @as(i16, pan) + self.body_pan(c.pan);
    const p: i8 = @intCast(std.math.clamp(side, -sfx.side, sfx.side));
    const pitch: i8 = @intCast(std.math.clamp(@as(i16, c.pitch) + off, -127, 127));
    if (c.gain > 0) self.put(c.own orelse base, c.gain, p, pitch);
    if (c.layer) |l| self.put(l, sfx.full, p, off);
}

fn wander(self: *const Game, comptime most: u8) i8 {
    const v = std.hash.int(self.tick *% 31 +% @as(u32, @intCast(self.sounds.count())));
    return @intCast(@as(i16, @intCast(v % (2 * most + 1))) - most);
}

fn body_pan(self: *const Game, p: i8) i8 {
    return switch (self.player.dir) {
        .up => p,
        .down => -p,
        .left, .right => 0,
    };
}

fn step_sound(self: *Game, foot: u1, scale: u8) void {
    self.stepped_at = self.tick;
    self.foot_next = ~foot;
    const f = self.player.feet();
    const t = tile_index(.{ f[0] + f[2] / 2, f[1] + f[3] / 2 });
    const wet = self.wetness > wet_ground;
    const g = kit_mod.ground_of(self.world.surface[t], wet, self.world.shallow[t]);
    const c = self.kit().step.get(g);
    const off: i16 = self.wander(step_wander);
    const pan = self.body_pan(if (foot == 0) -step_pan else step_pan);
    const pitch: i8 = @intCast(std.math.clamp(c.pitch + off, -127, 127));
    const gain: u8 = @intCast(@as(u16, c.gain) * scale / sfx.full);
    if (gain > 0) self.put(c.own orelse kit_mod.steps.get(g)[foot], gain, pan, pitch);
    const low = @as(i16, foot) * foot_b_pitch;
    if (c.layer) |l| self.put(l, scale, pan, @intCast(off - low));
}

fn charge_growl(self: *Game) void {
    const p = &self.player;
    const growl = self.kit().growl orelse return;
    if (p.mode != .attack or p.move != .charge) return;
    const held = p.mode_ticks - combat.spec(p.fighter(), p.charge_from).windup;
    if (held % growl_every != 0) return;
    self.put(growl, growl_gain, 0, @intCast(@min(held / growl_every * growl_rise, growl_top)));
}

fn breathe(self: *Game, ran: u16) void {
    const k = self.kit();
    if (self.player.mode != .idle) {
        self.winded = 0;
        return;
    }
    if (k.pants and ran >= winded_after) self.winded = winded_ticks;
    if (self.winded > 0) {
        self.winded -= 1;
        if (self.winded % pant_every == 0) self.cue(.tired, k.tired, 0);
        return;
    }
    const t = self.player.mode_ticks;
    const per = self.player.shape().idle_ticks;
    if (t == 0 or t % per != 0) return;
    const out = t / per % 2 == 1;
    if (!out and std.hash.int(self.tick) % idle_growl_odds == 0) if (k.growl) |g|
        return self.put(g, idle_growl_gain, 0, idle_growl_pitch);
    if (k.breath[@intFromBool(out)]) |b| self.put(b, sfx.full, 0, 0);
}

fn scared(self: *const Game, at: [2]f32) bool {
    const dx = at[0] - self.bang_at[0];
    const dy = at[1] - self.bang_at[1];
    const r = banger_blast.hush_px;
    return self.bang_age < banger_blast.hush_ticks and dx * dx + dy * dy < r * r;
}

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

fn forest_side(tx: usize, ty: usize) i8 {
    const to_side = @min(tx, world_mod.w - 1 - tx);
    const to_end = @min(ty, world_mod.h - 1 - ty);
    if (to_end <= to_side) return 0;
    return sfx.pan_of(if (tx < world_mod.w / 2) -1000 else 1000);
}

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

fn hurt(self: *Game, half_hearts: u8, from: [2]f32) void {
    const f = self.player.feet();
    self.health -|= half_hearts;
    self.hurt_cool = hurt_ticks;
    const k = self.kit();
    self.cue(.hurt, k.hurt, 0);
    const last = self.health > 0 and self.health <= last_heart;
    if (last) if (k.hurt_last) |l| self.put(l, sfx.full, 0, 0);
    const dx = (f[0] + f[2] / 2) - from[0];
    const dy = (f[1] + f[3] / 2) - from[1];
    const len = @max(@sqrt(dx * dx + dy * dy), 0.01);
    self.player.knock = .{ dx / len * knock_speed, dy / len * knock_speed };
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

fn pressed(self: *const Game, actions: input.Actions) combat.Press {
    const order = [_]struct { input.Action, combat.Press }{
        .{ .roll, .roll },   .{ .parry, .parry },  .{ .heavy, .heavy },
        .{ .spell, .spell }, .{ .attack, .light },
    };
    for (order) |o| if (actions.contains(o[0]) and !self.prev.contains(o[0])) return o[1];
    return .none;
}

fn riposte_target(self: *const Game) ?usize {
    const box = self.player.reach_box(combat.spec(self.player.fighter(), .riposte));
    for (0..self.robots.n) |i| {
        if (self.robots.open(i) and overlap(box, self.robots.body_of(i))) return i;
    }
    return null;
}

pub const robot_sounds = std.EnumArray(robots_mod.Event, sfx.Sfx).init(.{
    .alert = .robot_beep,
    .windup = .robot_whine,
    .lunge = .robot_lunge,
    .hiss = .banger_hiss,
    .bang = .banger_bang,
    .vent = .banger_vent,
    .ring = .banger_ring,
    .plant = .tripod_plant,
    .burst = .tripod_crack,
    .lost = .tripod_lost,
    .cool = .tripod_cool,
    .fold = .tripod_fold,
    .wake = .tripod_unfold,
});

pub fn wreck_sound(kind: robots_mod.Kind) sfx.Sfx {
    return switch (kind) {
        .crab => .crab_ring,
        .tripod => .tripod_death,
        .grazer, .collie, .banger => .scrap,
    };
}

pub fn machine_sound(
    r: *const robots_mod.Robots,
    i: usize,
    e: ?robots_mod.Event,
    tick: u32,
) ?tripod.Heard {
    const s = switch (r.kind[i]) {
        .tripod => return tripod.sound(r, i, e, tick),
        .crab => scene.crab_sound(r, i, e, tick),
        .collie => scene.collie_sound(r, i, e, tick),
        .banger => scene.banger_sound(e),
        .grazer => if (e) |ev| robot_sounds.get(ev) else null,
    } orelse return null;
    return .{ .s = s };
}

fn machines(self: *Game) void {
    const me = self.ear();
    const h = self.hour();
    self.robots.quiet = h < banger_from or h >= banger_until;
    self.robots.track(me);
    for (0..self.robots.n) |i| {
        const e = self.robots.update(i, me, self.tick, &self.solid);
        if (machine_sound(&self.robots, i, e, self.tick + 1)) |hd| {
            const m = self.robots.middle(i);
            const d = [2]f32{ m[0] - me[0], m[1] - me[1] };
            const falls = switch (self.robots.kind[i]) {
                .tripod, .collie, .banger => true,
                .grazer, .crab => false,
            };
            const gain = if (falls) sfx.gain_of(@sqrt(d[0] * d[0] + d[1] * d[1])) else sfx.full;
            if (gain > 0) {
                self.sounds.insert(hd.s);
                self.gain.set(hd.s, gain);
                self.pan.set(hd.s, sfx.pan_of(d[0]));
                self.pitch.set(hd.s, hd.pitch);
            }
            if (e) |ev| if (ev == .bang or ev == .ring) self.blast(i, ev == .ring);
        }
        self.steam(i);
        if (self.robots.kind[i] == .tripod) self.tripod_tick(i, e);
        if (self.robots.state[i] == .bang and self.robots.in_blast(i, me)) {
            if (self.hurt_cool > 0 or self.player.invulnerable()) continue;
            self.hurt(self.robots.row(i).blast.?.harm, self.robots.middle(i));
            continue;
        }
        if (!self.robots.lunging(i)) continue;
        if (!overlap(self.robots.strike_box(i), self.player.feet())) continue;
        if (self.player.parrying() and self.robots.strike(i).parry) {
            const m = self.robots.middle(i);
            self.robots.parried(i, self.ear());
            self.player.set_mode(.idle);
            const foot = m[1] + robot_feet_dy;
            self.parts.burst(.spark, .{ m[0], foot + 1 }, robot_feet_dy, 12, 1.8, 1.4);
            self.sounds.insert(.parry);
            self.pan.set(.parry, sfx.pan_of(m[0] - me[0]));
            self.hit_stop = parry_stop_ticks;
            self.shake = shake_ticks;
            self.impact = impact_ticks;
            continue;
        }
        if (self.hurt_cool > 0 or self.player.invulnerable()) continue;
        self.hurt(self.robots.strike(i).harm, self.robots.middle(i));
        self.robots.landed(i);
    }
}

fn blast(self: *Game, i: usize, ring: bool) void {
    const r = &self.robots;
    const b = r.row(i).blast.?;
    const m = r.middle(i);
    const harm = if (ring) b.ring_harm else b.harm;
    for (0..r.n) |j| {
        if (j == i or !r.alive(j)) continue;
        const at = r.middle(j);
        if (!(if (ring) r.in_ring(i, at) else r.in_blast(i, at))) continue;
        const foot = at[1] + robot_feet_dy;
        self.spark_off(at, foot, m, 6);
        if (r.hit(j, m, harm, r.row(j).poise) == .down) self.shed(.scrap, at, foot, 8, 1.4);
    }
    const foot = m[1] + robot_feet_dy;
    self.shake = shake_ticks;
    if (ring) {
        self.parts.burst(.dust, .{ m[0], foot }, 1, 18, banger_dust_speed / 2, 0.3);
        self.parts.burst(.zap, .{ m[0], foot }, banger_mouth_z / 2, 10, 1.6, 1.4);
        if (r.in_ring(i, self.ear()) and self.hurt_cool == 0 and !self.player.invulnerable())
            self.hurt(harm, m);
        return;
    }
    const c = r.blasters.cone(i);
    const dir = std.math.atan2(c[1], c[0]);
    const quarter: f32 = std.math.pi / 4.0;
    const mouth = [2]f32{ m[0] + c[0] * banger_mouth_px, foot + c[1] * banger_mouth_px };
    self.parts.spray(.dust, mouth, 1, 8, dir, quarter, banger_dust_speed, 0.2);
    for (1..banger_front_rings + 1) |k| for (0..banger_front_rays) |j| {
        const out = b.depth * @as(f32, @floatFromInt(k)) / banger_front_rings;
        const spread = @as(f32, @floatFromInt(j)) / (banger_front_rays - 1) * 2 - 1;
        const a = dir + spread * quarter;
        const at = [2]f32{ m[0] + @cos(a) * out, foot + @sin(a) * out * 0.6 };
        self.parts.emit(.dust, at, 1, .{ @cos(a) * 0.8, @sin(a) * 0.5, 0.15 });
    };
    self.parts.spray(.zap, mouth, banger_mouth_z, 10, dir, quarter * 0.5, 2.4, 0.6);
    self.parts.burst(.arc, mouth, banger_mouth_z, 2, 0.2, 0);
    self.bang_at = m;
    self.bang_age = 0;
}

fn tripod_tick(self: *Game, i: usize, e: ?robots_mod.Event) void {
    const r = &self.robots;
    const f = r.feet(i);
    const p = &self.parts;
    if (e == .plant) for (tripod.feet_px) |o| {
        p.burst(.dust, .{ f[0] + o[0], f[1] + o[1] }, 1, 2, 0.35, 0.15);
    };
    if (tripod.stepped(r, i, self.tick + 1)) |leg| {
        const o = tripod.feet_px[leg];
        p.burst(.dust, .{ f[0] + o[0], f[1] + o[1] }, 1, 1, 0.3, 0.1);
    }
    const lens = tripod.lens_at(r, i);
    const height = f[1] - lens[1];
    if (r.state[i] == .cool and r.timer[i] > tripod.beam.cool / 3 and self.tick % 5 == 0) {
        const v = [3]f32{ p.range(-0.1, 0.1), 0, p.range(0.15, 0.3) };
        p.emit(.dust, .{ lens[0] + p.range(-3, 3), f[1] }, height + 4, v);
    }
    if (r.state[i] != .burst) return;
    if (!r.tripods.of(i).spent) self.tripod_hit(i);
    if (e != .burst) return;
    const line = r.beam_line(i);
    const d = [2]f32{ line[1][0] - line[0][0], line[1][1] - line[0][1] };
    const len = @sqrt(d[0] * d[0] + d[1] * d[1]);
    var s: f32 = tripod_dust_px;
    while (s < len) : (s += tripod_dust_px) {
        const at = [2]f32{ line[0][0] + d[0] * s / len, line[0][1] + d[1] * s / len };
        p.emit(.dust, at, 1, .{ d[0] / len * 0.3, d[1] / len * 0.2, 0.12 });
    }
    p.burst(.spark, line[1], 2, 10, 1.6, 1.2);
    p.burst(.zap, .{ f[0], f[1] }, height, 6, 1.2, 0.4);
    self.shake = shake_ticks;
}

fn tripod_hit(self: *Game, i: usize) void {
    const r = &self.robots;
    const f = r.feet(i);
    const line = r.beam_line(i);
    var first: f32 = 2;
    var machine: ?usize = null;
    for (0..r.n) |j| {
        if (j == i or !r.alive(j)) continue;
        const s = sight.enters(line[0], line[1], r.body_of(j)) orelse continue;
        if (s >= first) continue;
        first = s;
        machine = j;
    }
    const fe = self.player.feet();
    const open = self.hurt_cool == 0 and !self.player.invulnerable();
    const grown = [4]f32{ fe[0] - 2, fe[1] - 2, fe[2] + 4, fe[3] + 4 };
    const on_player = if (open) sight.enters(line[0], line[1], grown) else null;
    const player = if (on_player) |s| s < first else false;
    if (!player and machine == null) return;
    const d = [2]f32{ line[1][0] - line[0][0], line[1][1] - line[0][1] };
    const at_s = if (player) on_player.? else first;
    r.tripods.at(i).beam = .{ line[0][0] + d[0] * at_s, line[0][1] + d[1] * at_s };
    r.tripods.at(i).spent = true;
    if (player) {
        const me = self.ear();
        const u = 1 / @max(@sqrt(d[0] * d[0] + d[1] * d[1]), 0.01);
        self.parts.burst(.spark, me, tripod_chest, 8, 1.4, 1);
        self.hurt(tripod.beam.harm, .{ me[0] - d[0] * u, me[1] - d[1] * u });
        return;
    }
    const j = machine.?;
    const at = r.middle(j);
    const foot = at[1] + robot_feet_dy;
    self.spark_off(at, foot, f, 8);
    if (r.hit(j, f, tripod.beam.harm, r.row(j).poise) == .down) self.shed(.scrap, at, foot, 8, 1.4);
}

fn steam(self: *Game, i: usize) void {
    const r = &self.robots;
    const b = r.row(i).blast orelse return;
    const every: u32 = switch (r.state[i]) {
        .hiss => if (r.timer[i] <= b.hiss / 3) 3 else 8,
        .vent => 8,
        .down => if (r.timer[i] > 0) 3 else return,
        else => return,
    };
    if (self.tick % every != 0) return;
    const m = r.middle(i);
    const face = r.blasters.cone(i);
    const c = if (r.state[i] == .vent) [2]f32{ -face[0], -face[1] } else face;
    const out: f32 = if (r.state[i] == .down) 0 else banger_mouth_px;
    const at = [2]f32{ m[0] + c[0] * out, m[1] + robot_feet_dy + c[1] * out };
    const p = &self.parts;
    const v = [3]f32{ c[0] * 0.4 + p.range(-0.2, 0.2), c[1] * 0.3, p.range(0.1, 0.3) };
    p.emit(.dust, at, banger_mouth_z, v);
}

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

pub fn can_talk(self: *const Game) bool {
    const pr = self.world.princess;
    return in_tile(self.feet_and_reach()[1], .{ pr[0], pr[1] + art.tile_px });
}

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
    const pr = g.world.princess;
    g.player.pos = .{ pr[0] - 13, pr[1] };
    g.player.dir = .right;
    try t.expect(g.can_talk());
    g.step(press(.interact));
    try t.expectEqual(@as(u8, 0), g.talk.?.page);
    for (0..ui_mod.open_ticks + 4) |_| g.step(press(.interact));
    try t.expect(!g.talk.?.done() and g.talk.?.text().len > 0);
    const before = g.player.pos;
    g.step(press(.left));
    try t.expectEqual(before, g.player.pos);
    for (1..dialogue.princess.pages.len) |page| {
        g.step(press(.interact));
        try t.expect(g.talk.?.done());
        g.step(.empty);
        g.step(press(.interact));
        try t.expectEqual(@as(u8, @intCast(page)), g.talk.?.page);
        g.step(.empty);
    }
    g.step(press(.interact));
    g.step(.empty);
    g.step(press(.interact));
    try t.expect(g.talk == null);
    g.player.dir = .left;
    try t.expect(!g.can_talk());
}

test "talk: a voice blips on the tick its letter types, rests on spaces and pauses" {
    const t = std.testing;
    const all = [_]*const dialogue.Speech{
        &dialogue.princess, &dialogue.signs[0], &dialogue.signs[1],
        &dialogue.signs[3], &dialogue.signs[5], &dialogue.vending_empty,
    };
    for (all) |sp| {
        var g = Game.init(&world_mod.overworld);
        g.talk = .{ .speech = sp, .wait = 0 };
        const every = sp.speaker.on == .letter;
        var blips: usize = 0;
        while (!g.talk.?.done()) {
            const before = g.talk.?.text().len;
            g.step(.empty);
            const now = g.talk.?.text();
            const said = g.sounds.intersectWith(voice.sounds).count();
            try t.expect(said <= 1);
            const typed = now.len > before;
            const letter = typed and std.ascii.isAlphabetic(now[before]);
            if (said == 1) try t.expect(letter);
            if (every and letter) try t.expect(said == 1);
            blips += said;
        }
        try t.expect(blips > 0);
    }
    var g = Game.init(&world_mod.overworld);
    g.talk = .{ .speech = &dialogue.signs[0], .wait = 0 };
    for (0..10) |_| g.step(.empty);
    g.step(press(.interact));
    try t.expect(g.talk.?.done());
    for (0..30) |_| {
        g.step(.empty);
        try t.expectEqual(@as(usize, 0), g.sounds.intersectWith(voice.sounds).count());
    }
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

test "the bag: the cursor opens on the first item, arrows move it, E uses what it is on" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    _ = g.inventory.add(.lantern, 1);
    _ = g.inventory.add(.apple, 2);
    g.inventory.held = null;
    g.health = 1;
    g.step(press(.bag));
    try t.expectEqual(@as(u8, 0), g.ui.cursor.slot);
    try t.expectEqual(@as(u8, 2), g.ui.hud.toast_n);
    g.step(.empty);
    g.step(press(.interact));
    try t.expectEqual(@as(?items.Item, .lantern), g.inventory.held);
    g.step(.empty);
    g.step(press(.down));
    try t.expectEqual(@as(u8, ui_mod.bag_cols), g.ui.cursor.slot);
    try t.expect(g.ui.cursor.dy != 0);
    g.step(.empty);
    g.step(press(.interact));
    try t.expect(g.sounds.contains(.eat) and g.ui.cursor.used == 1);
    try t.expectEqual(@as(u8, 3), g.health);
    try t.expectEqual(@as(u8, 1), g.inventory.count_of(.apple));
    g.step(press(.right));
    g.step(.empty);
    g.step(press(.interact));
    try t.expect(!g.sounds.contains(.eat) and g.inventory.count_of(.apple) == 1);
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
    g.player.place(.{ lx + 16, ly - 32 });
    var hopped = false;
    for (0..40) |_| {
        g.step(press(.down));
        if (g.sounds.contains(.hop)) hopped = true;
    }
    try t.expect(hopped and g.player.pos[1] > ly);
    for (0..80) |_| g.step(press(.up));
    try t.expect(g.player.feet()[1] >= ly + art.tile_px - 0.01);
}

test "shallow water slows the player down" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const si = std.mem.indexOfScalar(bool, &g.world.shallow, true).?;
    const sx: f32 = @floatFromInt(si % world_mod.w * art.tile_px);
    const sy: f32 = @floatFromInt(si / world_mod.w * art.tile_px);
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
    try t.expectEqual(@as(f32, max_stamina - Player.forms.get(.human).dash_cost), g.stamina);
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
    straw += @intCast(g.parts.count(.straw));
    try t.expect(straw > 0);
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
    var sparks: usize = 0;
    var clinks: u32 = 0;
    for (0..light1.total() + 4) |_| {
        g.step(.empty);
        clinks += @intFromBool(g.sounds.contains(.clink));
        sparks = @max(sparks, g.parts.count(.spark));
    }
    try t.expectEqual(@as(u32, 1), clinks);
    try t.expect(!g.gone.isSet(i));
    try t.expect(sparks > 0);
}

const grazer = robots_mod.creatures.get(.grazer);

test "a robot's lunge costs a full heart; a roll through it costs nothing" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const h = g.world.robot_homes[0];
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
    try t.expectEqual(@as(u8, max_health - grazer.attacks[0].harm), g.health);
    try t.expectEqual(robots_mod.State.recover, g.robots.state[0]);
    try t.expect(g.player.flinching());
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
    for (0..grazer.hp) |_| {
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
    try t.expectEqual(@as(u32, grazer.hp - 1), clanks);
    try t.expectEqual(@as(u32, 1), downs);
    try t.expect(!g.robots.alive(0));
}

test "two light hits break a grazer's bar: it stands open, the riposte puts it down" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    _ = robot_target(&g, 26);
    g.mana = 0;
    g.step(press(.attack));
    for (0..light1.chain_from) |_| g.step(.empty);
    try t.expect(g.robots.state[0] == .recover and g.robots.poise_rest[0] > 0);
    try t.expectEqual(grazer.poise - 1, g.robots.poise[0]);
    g.step(press(.attack));
    var flashed = false;
    for (0..30) |_| {
        g.step(.empty);
        flashed = flashed or g.impact > 0;
    }
    try t.expect(flashed and g.robots.open(0));
    try t.expectEqual(@as(u8, grazer.hp - 2), g.robots.hp[0]);
    g.step(press(.attack));
    try t.expectEqual(Player.Move.riposte, g.player.move);
    var downs: u32 = 0;
    for (0..combat.spec(.rusty, .riposte).total() + 10) |_| {
        g.step(.empty);
        downs += @intFromBool(g.sounds.contains(.robot_down));
    }
    try t.expect(downs == 1 and !g.robots.alive(0));
    try t.expectEqual(@as(f32, grazer.hp) * combat.mana_per_damage, g.mana);
}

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
    try std.testing.expectEqual(@as(u8, max_health - grazer.attacks[0].harm), g.health);
    try std.testing.expect(!g.robots.open(0));
}

const crab = robots_mod.creatures.get(.crab);

fn lone_crab(g: *Game) void {
    g.robots = .init(g.world.robot_homes[0..1], &.{.crab});
    const m = g.robots.middle(0);
    g.player.place(.{ m[0] + 4, m[1] - 26 });
    g.player.dir = .left;
}

test "a crab's first snap parried costs nothing, opens it and the second never comes" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    lone_crab(&g);
    for (0..200) |_| {
        if (g.robots.state[0] == .windup and g.robots.timer[0] <= 3) break;
        g.step(.empty);
    }
    try t.expectEqual(@as(u8, 0), g.robots.pick[0]);
    g.step(press(.parry));
    for (0..10) |_| {
        if (g.robots.open(0)) break;
        g.step(.empty);
    }
    try t.expect(g.robots.state[0] == .open and g.health == max_health);
    for (0..robots_mod.open_ticks) |_| {
        try t.expect(g.robots.state[0] != .again);
        g.step(.empty);
    }
}

test "the clamp's gap outlasts a roll's untouchable ticks; unparried, a snap hurts" {
    const t = std.testing;
    var p = Player.init(world_mod.overworld.spawn);
    p.update(.{ .press = .roll }, &world_mod.overworld.solid);
    var safe: u32 = 0;
    for (0..Player.roll_ticks) |_| {
        safe += @intFromBool(p.invulnerable());
        p.update(.{}, &world_mod.overworld.solid);
    }
    try t.expect(safe > 0 and safe < crab.attacks[0].gap);
    var g = Game.init(&world_mod.overworld);
    lone_crab(&g);
    for (0..200) |_| {
        if (g.health < max_health) break;
        g.step(.empty);
    }
    try t.expectEqual(@as(u8, max_health - crab.attacks[0].harm), g.health);
    try t.expectEqual(robots_mod.State.gap, g.robots.state[0]);
}

test "a crab's chain: the second hit tucks it, a light clinks off its shell, its hubcap rings" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.robots = .init(g.world.robot_homes[0..1], &.{.crab});
    _ = robot_target(&g, 22);
    const from = g.ear();
    try t.expectEqual(@as(u8, 1), g.hit_robot(0, 1, 1, from, .clank));
    try t.expectEqual(@as(u8, 1), g.hit_robot(0, 1, 1, from, .clank));
    try t.expectEqual(robots_mod.State.guard, g.robots.state[0]);
    g.sounds = .empty;
    try t.expectEqual(@as(u8, 0), g.hit_robot(0, 1, 1, from, .clank));
    try t.expect(g.sounds.contains(.crab_clink) and !g.sounds.contains(.clank));
    try t.expectEqual(@as(u8, crab.hp - 2), g.robots.hp[0]);
    try t.expectEqual(@as(u8, crab.hp - 2), g.hit_robot(0, crab.hp, 9, g.ear(), .clank));
    try t.expect(g.sounds.contains(.robot_down) and g.sounds.contains(.crab_ring));
    try t.expect(!g.sounds.contains(.scrap));
}

const banger_harm = robots_mod.creatures.get(.banger).blast.?.harm;

fn lone_banger(g: *Game, d: [2]f32) void {
    g.robots = .init(g.world.robot_homes[0..1], &.{.banger});
    const m = g.robots.middle(0);
    g.player.place(m);
    const e = g.ear();
    g.player.place(.{ 2 * m[0] - e[0] + d[0], 2 * m[1] - e[1] + d[1] });
    g.robots.state[0] = .brace;
    g.robots.timer[0] = 1;
}

fn bang(g: *Game, roll: bool) void {
    for (0..200) |_| {
        if (g.robots.state[0] == .vent) return;
        const now = roll and g.robots.state[0] == .hiss and g.robots.timer[0] == 4;
        g.step(if (now) press(.roll) else .empty);
    }
}

test "a banger's bang hurts the player in its cone once; beside it or rolling, nothing" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    lone_banger(&g, .{ 0, 40 });
    bang(&g, false);
    try t.expectEqual(@as(u8, max_health - banger_harm), g.health);
    try t.expect(g.bang_age < 10);
    var side = Game.init(&world_mod.overworld);
    lone_banger(&side, .{ 40, 0 });
    bang(&side, false);
    try t.expectEqual(@as(u8, max_health), side.health);
    var rolled = Game.init(&world_mod.overworld);
    lone_banger(&rolled, .{ 0, 40 });
    bang(&rolled, true);
    try t.expectEqual(@as(u8, max_health), rolled.health);
}

test "a bang breaks the bar of a machine in its cone and hurts it; the birds keep quiet" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    lone_banger(&g, .{ 60, 0 });
    const h = g.world.robot_homes[0];
    g.robots = .init(&.{ h, .{ h[0], h[1] + 40 } }, &.{ .banger, .grazer });
    g.robots.state[0] = .brace;
    g.robots.timer[0] = 1;
    g.robots.state[1] = .recover;
    g.robots.timer[1] = 60_000;
    const hp = g.robots.hp[1];
    try t.expect(!g.scared(g.ear()));
    bang(&g, false);
    try t.expect(g.robots.open(1) and g.robots.hp[1] == hp - banger_harm);
    try t.expect(g.scared(g.ear()));
    g.bang_age = robots_mod.creatures.get(.banger).blast.?.hush_ticks;
    try t.expect(!g.scared(g.ear()));
}

test "at night a banger holds its fire" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.day_tick = 23 * lighting.ticks_per_hour;
    lone_banger(&g, .{ 0, 40 });
    for (0..400) |_| g.step(.empty);
    try t.expect(g.robots.state[0] == .brace and g.health == max_health);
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
        if (g.robots.hp[0] < grazer.hp) break;
    }
    try t.expect(flew);
    try t.expectEqual(@as(u8, grazer.hp - 1), g.robots.hp[0]);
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
    const dealt = combat.spec(.saber, .light1).damage + combat.classes.get(.saber).robot_bonus;
    try t.expectEqual(@as(u8, grazer.hp - dealt), g.robots.hp[0]);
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
    const left = grazer.hp - combat.spec(.rusty, .nova).damage;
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
    _ = g.hit_robot(0, 1, 0, .{ 0, 0 }, .clank);
    const light_stop = g.hit_stop;
    try t.expect(g.impact == 0 and g.sounds.contains(.clank));
    _ = g.hit_robot(0, 3, 0, .{ 0, 0 }, .clank_heavy);
    try t.expect(g.hit_stop > light_stop and g.impact == impact_ticks);
    try t.expect(g.sounds.contains(.clank_heavy));
    var oil: usize = 0;
    oil += g.parts.count(.oil);
    try t.expect(oil > 0);
    g.robots.hp[0] = 1;
    g.impact = 0;
    _ = g.hit_robot(0, 1, 0, .{ 0, 0 }, .clank);
    try t.expect(!g.robots.alive(0) and g.impact == impact_ticks);
    try t.expect(g.sounds.contains(.robot_down) and g.sounds.contains(.scrap));
    var scrap: usize = 0;
    scrap += g.parts.count(.scrap);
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
    for (0..Player.morph_in_ticks) |_| g.step(.empty);
    try t.expect(g.player.form == .wolf);
    const before = g.wolf_time;
    for (0..60) |_| g.step(.empty);
    try t.expectEqual(before - 60, g.wolf_time);
    g.wolf_time = 1;
    g.step(.empty);
    g.step(.empty);
    try t.expect(g.player.mode == .morph and g.player.morph_to == .human);
    for (0..Player.morph_out_ticks + 1) |_| g.step(.empty);
    try t.expect(g.player.form == .human);
    const low = g.wolf_time;
    g.step(.empty);
    try t.expect(g.wolf_time > low);
}

fn heard_over(g: *Game, a: input.Actions, ticks: usize) std.enums.EnumArray(sfx.Sfx, u32) {
    var n: std.enums.EnumArray(sfx.Sfx, u32) = .initFill(0);
    for (0..ticks) |_| {
        g.step(a);
        var it = g.sounds.iterator();
        while (it.next()) |s| n.getPtr(s).* += 1;
    }
    return n;
}

test "the wolf's kit: two paws a lope on its contact frames, each over the step pitched down" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.player.form = .wolf;
    var cycles: u32 = 0;
    var steps: u32 = 0;
    for (0..4 * 32) |_| {
        g.step(press(.right));
        const ground, const foot = for (std.enums.values(kit_mod.Ground)) |ground| {
            const pair = kit_mod.steps.get(ground);
            if (g.sounds.contains(pair[0])) break .{ ground, pair[0] };
            if (g.sounds.contains(pair[1])) break .{ ground, pair[1] };
        } else continue;
        steps += 1;
        const paw = kit_mod.wolf.step.get(ground);
        try t.expect(g.sounds.contains(paw.layer.?));
        try t.expect(@abs(g.pitch.get(foot) - paw.pitch) <= step_wander);
        try t.expect(Player.forms.get(.wolf).look.steps[0] == g.player.frame() or
            Player.forms.get(.wolf).look.steps[1] == g.player.frame());
        if (foot == kit_mod.steps.get(ground)[0]) cycles += 1;
    }
    try t.expect(steps >= 7 and steps <= 8 and cycles >= 3);
    var h = Game.init(&world_mod.overworld);
    var pitches: std.StaticBitSet(2 * step_wander + 1) = .empty;
    for (0..600) |_| {
        h.step(press(.right));
        if (h.sounds.contains(.step)) pitches.set(@intCast(h.pitch.get(.step) + step_wander));
    }
    try t.expect(pitches.count() >= 3);
}

test "the wolf's kit: its own yelp, pant, swipes from alternate paws, the maul's roar" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.player.form = .wolf;
    g.robots.n = 0;
    g.health = 4;
    g.hurt(1, .{ 0, 0 });
    try t.expect(g.sounds.contains(.wolf_yelp) and !g.sounds.contains(.hurt));
    try t.expect(!g.sounds.contains(.wolf_whine));
    g.hurt_cool = 0;
    g.hurt(1, .{ 0, 0 });
    try t.expect(g.sounds.contains(.wolf_whine));
    g.player.knock = .{ 0, 0 };
    g.player.dir = .up;
    for (0..20) |_| g.step(.empty);
    g.step(press(.attack));
    try t.expect(g.sounds.contains(.claw) and g.pan.get(.claw) > 0);
    _ = heard_over(&g, .empty, 9);
    g.step(press(.attack));
    try t.expect(g.sounds.contains(.claw) and g.pan.get(.claw) < 0 and g.pitch.get(.claw) > 0);
    _ = heard_over(&g, .empty, 9);
    g.step(press(.attack));
    try t.expect(g.sounds.contains(.wolf_roar) and g.pitch.get(.claw) < 0);
    for (0..60) |_| g.step(.empty);
    g.stamina = 0;
    g.step(press(.attack));
    try t.expect(g.sounds.contains(.wolf_pant) and !g.sounds.contains(.tired));
    var h = Game.init(&world_mod.overworld);
    h.hurt(1, .{ 0, 0 });
    try t.expect(h.sounds.contains(.hurt) and !h.sounds.contains(.wolf_yelp));
}

test "the wolf's kit: the pounce growls, rushes and lands; the charge growls rising" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.player.form = .wolf;
    g.robots.n = 0;
    g.step(press(.heavy));
    try t.expect(g.sounds.contains(.wolf_growl) and !g.sounds.contains(.claw));
    const pounce = heard_over(&g, .empty, 60);
    try t.expectEqual(@as(u32, 1), pounce.get(.roll));
    try t.expectEqual(@as(u32, 1), pounce.get(.thud));
    var paws: u32 = 0;
    for ([_]sfx.Sfx{ .wolf_paw_grass, .wolf_paw_path, .wolf_paw_sand, .wolf_paw_wood }) |s|
        paws += pounce.get(s);
    try t.expect(paws >= 1);
    var c = Game.init(&world_mod.overworld);
    c.player.form = .wolf;
    c.robots.n = 0;
    var last: i8 = -1;
    var growls: u32 = 0;
    for (0..combat.charge_max - 4) |_| {
        c.step(press(.attack));
        if (!c.sounds.contains(.wolf_growl)) continue;
        growls += 1;
        try t.expect(c.pitch.get(.wolf_growl) >= last);
        last = c.pitch.get(.wolf_growl);
    }
    try t.expect(growls >= 3 and last == growl_top);
}

test "the wolf's weight: the pounce lands with a jolt, the charged one roars" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.player.form = .wolf;
    g.robots.n = 0;
    g.step(press(.heavy));
    var jolted = false;
    for (0..60) |_| {
        g.step(.empty);
        if (g.sounds.contains(.thud)) jolted = g.shake >= leap_shake;
    }
    try t.expect(jolted);
    var c = Game.init(&world_mod.overworld);
    c.player.form = .wolf;
    c.robots.n = 0;
    var roars: u32 = 0;
    for (0..combat.charge_max + 40) |k| {
        c.step(if (k < combat.charge_max) press(.attack) else .empty);
        if (c.sounds.contains(.wolf_roar)) roars += 1;
    }
    try t.expectEqual(@as(u32, 1), roars);
}

test "a turn on the move plants a foot (the wolf's claws dig in), a stop the trailing one" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.player.form = .wolf;
    g.robots.n = 0;
    var right: input.Actions = .empty;
    right.insert(.right);
    var up: input.Actions = .empty;
    up.insert(.up);
    for (0..40) |_| g.step(right);
    while (g.tick -% g.stepped_at < step_quiet) g.step(right);
    g.step(up);
    try t.expect(g.sounds.contains(.wolf_scrabble));
    try t.expectEqual(g.tick - 1, g.stepped_at);
    for (0..20) |_| g.step(up);
    while (g.tick -% g.stepped_at < step_quiet) g.step(up);
    const before = g.stepped_at;
    for (0..3) |_| g.step(.empty);
    try t.expect(g.stepped_at != before);
}

test "every hit a little off in pitch: within a semitone, many values" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    var seen: std.StaticBitSet(2 * hit_wander + 1) = .empty;
    for (0..200) |k| {
        g.tick = @intCast(k);
        const w = g.wander(hit_wander);
        try t.expect(w >= -hit_wander and w <= hit_wander);
        seen.set(@intCast(@as(i16, w) + hit_wander));
    }
    try t.expect(seen.count() > hit_wander);
}

test "the wolf breathes at rest, pants after a long run; the human is silent" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.player.form = .wolf;
    g.robots.n = 0;
    const still = heard_over(&g, .empty, 10 * ticks_per_second);
    const breaths = still.get(.wolf_breath_in) + still.get(.wolf_breath_out);
    try t.expect(breaths >= 7 and still.get(.wolf_breath_out) >= 4);
    var run = input.Actions.empty;
    run.insert(.right);
    run.insert(.run);
    _ = heard_over(&g, run, winded_after + 10);
    const after = heard_over(&g, .empty, winded_ticks);
    try t.expect(after.get(.wolf_pant) >= 8 and after.get(.wolf_breath_out) == 0);
    var h = Game.init(&world_mod.overworld);
    const human = heard_over(&h, .empty, 10 * ticks_per_second);
    try t.expect(human.get(.wolf_breath_in) + human.get(.tired) == 0);
}

test "the forced change back is torn, a chosen one is not" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.player.form = .wolf;
    g.wolf_time = 1;
    g.step(.empty);
    g.step(.empty);
    try t.expect(g.player.mode == .morph and g.sounds.contains(.wolf_torn));
    try t.expect(!g.sounds.contains(.morph_out));
    var c = Game.init(&world_mod.overworld);
    c.player.form = .wolf;
    c.step(press(.morph));
    try t.expect(c.player.mode == .morph and c.sounds.contains(.morph_out));
}

test "the howl comes back off the trees; at night a far fox answers one in three" {
    const t = std.testing;
    var answered: u32 = 0;
    var howls: u32 = 0;
    for (0..12) |i| {
        var g = Game.init(&world_mod.overworld);
        g.set_hour(23);
        g.weather_forced = .{};
        g.player.form = .wolf;
        g.robots.n = 0;
        g.tick = @intCast(1000 + i * 977);
        g.step(press(.spell));
        var echo = false;
        var fox = false;
        for (0..240) |_| {
            g.step(.empty);
            echo = echo or (g.sounds.contains(.howl) and g.gain.get(.howl) == echo_gain);
            for (g.calls.slice()) |c| fox = fox or c.call == &@import("calls.zig").fox;
        }
        try t.expect(echo);
        howls += 1;
        answered += @intFromBool(fox);
    }
    try t.expect(answered >= 2 and answered <= 7);
    var d = Game.init(&world_mod.overworld);
    d.set_hour(12);
    d.weather_forced = .{};
    d.player.form = .wolf;
    d.robots.n = 0;
    d.step(press(.spell));
    for (0..240) |_| {
        d.step(.empty);
        for (d.calls.slice()) |c| try t.expect(c.call != &@import("calls.zig").fox);
    }
}

test "the howl breaks a grazer's bar around and costs wolf time; claws rake" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    _ = robot_target(&g, 30);
    g.robots.state[0] = .chase;
    g.player.form = .wolf;
    g.player.weapon = .saber;
    g.player.mode = .attack;
    g.player.move = .howl;
    const before = g.wolf_time;
    g.cast(.howl);
    try t.expect(g.robots.open(0));
    try t.expectEqual(@as(u8, grazer.hp), g.robots.hp[0]);
    try t.expect(g.wolf_time < before and g.sounds.contains(.howl) and g.nova_howl);
    var c = Game.init(&world_mod.overworld);
    _ = robot_target(&c, 22);
    c.robots.hp[0] = 100;
    c.player.form = .wolf;
    c.player.weapon = .saber;
    c.step(press(.attack));
    try t.expect(c.sounds.contains(.claw));
    var raked = false;
    for (0..30) |_| {
        c.step(.empty);
        raked = raked or c.sounds.contains(.rake);
    }
    try t.expect(raked);
    try t.expectEqual(@as(u8, 100 - combat.spec(.claws, .light1).damage), c.robots.hp[0]);
}

test "particles: a run kicks up the ground behind the feet, by what it is made of" {
    const t = std.testing;
    const Case = struct { tile: [2]i32, kind: particles.Kind };
    for ([_]Case{
        .{ .tile = .{ 26, 30 }, .kind = .dust },
        .{ .tile = .{ 13, 11 }, .kind = .grain },
        .{ .tile = .{ 40, 26 }, .kind = .blade },
        .{ .tile = .{ 32, 17 }, .kind = .drop },
    }) |c| {
        var g = Game.init(&world_mod.overworld);
        g.weather_forced = .{};
        g.teleport(c.tile[0], c.tile[1]);
        var run = press(.right);
        run.insert(.run);
        var seen: usize = 0;
        var behind = true;
        for (0..60) |_| {
            g.step(run);
            seen = @max(seen, g.parts.count(c.kind));
            const x = g.ear()[0];
            for (0..g.parts.n) |i| {
                const k = g.parts.kind[i];
                if (k == c.kind and k != .drop) behind = behind and g.parts.ground(i)[0] < x + 4;
            }
        }
        try t.expect(seen > 0);
        try t.expect(behind);
    }
    var g = Game.init(&world_mod.overworld);
    g.teleport(26, 30);
    g.step(press(.roll));
    try t.expect(g.parts.count(.dust) >= 2);
}

test "particles: the same inputs give the same particles (replays, golden frames)" {
    var a = Game.init(&world_mod.overworld);
    var b = Game.init(&world_mod.overworld);
    for ([_]*Game{ &a, &b }) |g| {
        g.teleport(26, 30);
        g.day_tick = 22 * lighting.ticks_per_hour;
        _ = g.inventory.add(.lantern, 1);
        g.weather_forced = .{ .kind = .rain, .strength = 1 };
    }
    var run = press(.right);
    run.insert(.run);
    for (0..240) |i| {
        const in: input.Actions = if (i % 50 == 10) press(.roll) else if (i < 120) run else .empty;
        a.step(in);
        b.step(in);
        try std.testing.expectEqual(a.parts.n, b.parts.n);
        for (0..a.parts.n) |k| try std.testing.expectEqual(a.parts.sprite(k), b.parts.sprite(k));
    }
}

test "particles: a pounce lands in earth, a swing cuts grass, the cable sparks with its crackle" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.weather_forced = .{};
    g.teleport(40, 26);
    g.player.form = .wolf;
    g.step(press(.heavy));
    var clods: usize = 0;
    for (0..60) |_| {
        g.step(.empty);
        clods = @max(clods, g.parts.count(.clod));
    }
    try t.expect(clods >= 4);
    var h = Game.init(&world_mod.overworld);
    h.weather_forced = .{};
    h.teleport(40, 26);
    h.step(press(.attack));
    var blades: usize = 0;
    for (0..20) |_| {
        h.step(.empty);
        blades = @max(blades, h.parts.count(.blade));
    }
    try t.expect(blades >= 2);
    var c = Game.init(&world_mod.overworld);
    c.weather_forced = .{};
    c.teleport(61, 29);
    while (!ambience.cable_spark(c.tick)) c.step(.empty);
    c.step(.empty);
    try t.expect(c.sounds.contains(.spark));
    try t.expectEqual(@as(usize, 1), c.parts.count(.arc));
    try t.expect(c.parts.count(.zap) >= 4 and c.parts.count(.zap) <= 4 + zap_extra);
}

test "particles: wet crowns drip after rain, the lantern spits embers after dark" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.weather_forced = .{ .kind = .rain, .strength = 1 };
    g.teleport(47, 24);
    for (0..480) |_| g.step(.empty);
    g.weather_forced = .{};
    var drips: usize = 0;
    for (0..72) |_| {
        g.step(.empty);
        drips += g.parts.count(.drip);
    }
    try t.expect(drips > 0);
    g.wetness = 0;
    g.day_tick = 23 * lighting.ticks_per_hour;
    for (0..60) |_| g.step(.empty);
    try t.expectEqual(@as(usize, 0), g.parts.count(.ember));
    _ = g.inventory.add(.lantern, 1);
    var embers: usize = 0;
    for (0..120) |_| {
        g.step(.empty);
        embers = @max(embers, g.parts.count(.ember));
    }
    try t.expect(embers > 0);
    var m = Game.init(&world_mod.overworld);
    m.weather_forced = .{};
    m.teleport(37, 29);
    m.day_tick = 9 * lighting.ticks_per_hour;
    for (0..400) |_| m.step(.empty);
    try t.expect(m.parts.count(.mote) >= 3);
    m.weather_forced = .{ .kind = .rain, .strength = 1 };
    for (0..400) |_| m.step(.empty);
    try t.expectEqual(@as(usize, 0), m.parts.count(.mote));
}

fn lone_tripod(g: *Game, d: [2]f32) void {
    const k = std.mem.indexOfScalar(robots_mod.Kind, g.world.robot_kinds, .tripod).?;
    g.robots = .init(g.world.robot_homes[k .. k + 1], &.{.tripod});
    g.robots.cover = &g.world.cover;
    const f = g.robots.feet(0);
    g.player.place(f);
    const e = g.ear();
    g.player.place(.{ 2 * f[0] - e[0] + d[0], 2 * f[1] - e[1] + d[1] });
    g.robots.state[0] = .count;
    g.robots.tripods.at(0).count = tripod.beam.count - 1;
    g.robots.tripods.at(0).beam = g.ear();
}

test "a tripod's burst hurts the player on its line once; a machine on the line takes it" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    lone_tripod(&g, .{ -96, 0 });
    g.step(.empty);
    try t.expect(g.robots.state[0] == .burst and g.sounds.contains(.tripod_crack));
    try t.expectEqual(@as(u8, max_health - tripod.beam.harm), g.health);
    for (0..tripod.beam.active) |_| g.step(.empty);
    try t.expectEqual(@as(u8, max_health - tripod.beam.harm), g.health);
    var m = Game.init(&world_mod.overworld);
    lone_tripod(&m, .{ -96, 0 });
    const f = m.robots.feet(0);
    const home = m.robots.home[0];
    m.robots = .init(&.{ home, f }, &.{ .tripod, .grazer });
    m.robots.cover = &m.world.cover;
    const mid = m.robots.middle(1);
    m.robots.pos[1] = .{ 2 * f[0] - mid[0] - 48, 2 * f[1] - mid[1] };
    m.robots.state[0] = .count;
    m.robots.tripods.at(0).count = tripod.beam.count - 1;
    m.robots.tripods.at(0).beam = m.ear();
    const hp = m.robots.hp[1];
    m.step(.empty);
    try t.expect(m.robots.hp[1] < hp and m.health == max_health);
}
