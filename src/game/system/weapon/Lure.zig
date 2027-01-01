//! the Lure in the run: whom his lamps strike and draw, the beast that comes up under them

const Lure = @This();

// they were in his hands since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
lamps: Lamps = .{},
pictures: Pictures = .{},
shards: Shards = .{},
sun: Sun = .{},
beast: Beast = .{},
waves: Waves = .{},
gloom: Gloom = .{},
/// the skins of light as they are seen round him, between two while one comes or goes
coat: f32 = 0,
/// ticks since one came or went; till the coat may throw a foe off again
coat_hot: u8 = std.math.maxInt(u8),
coat_rests: u8 = 0,
/// ticks since he let them go and they run up him
climbs: u16 = std.math.maxInt(u16),
/// foes the beast threw
tosses: Tosses = .{},
/// foes a lamp jolts off their feet
lifts: Lifts = .{},
/// foes that see a lamp go to it and nothing else
blinds: Blinds = .{},

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const Rng = @import("engine:Rng.zig");
const fresh = @import("fresh.zig");
const foe = @import("foe.zig");
const Beat = @import("Beat.zig");
const Context = @import("Context.zig");
const Lifts = @import("Lifts.zig");
const Tosses = @import("Tosses.zig");
pub const Beast = @import("Lure/Beast.zig");
pub const Waves = @import("Lure/Waves.zig");
const Gloom = @import("Lure/Gloom.zig");
pub const Sun = @import("Lure/Sun.zig");
pub const Lamps = @import("Lure/Lamps.zig");
pub const Shards = @import("Lure/Shards.zig");
pub const Pictures = @import("pictures.zig").Of(.lurefx, 24);
const Player = @import("../../Player.zig");
const Scene = @import("../Scene.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Dummy = @import("../../entity/Dummy.zig");
const Blinds = @import("../../entity/Blinds.zig");
const entity_mob = @import("../../entity/mob.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_alien_lure = @import("../../fight/form/alien/lure.zig");
const player_form_alien = @import("../../player/form/alien.zig");
const input_control = @import("../../input/control.zig");
const fight_hit = @import("../fight/hit.zig");
const burn = @import("../fight/burn.zig");
const game_overworld = @import("../../overworld.zig");

const Fx = Pictures.Fx;
const harm = fight_form_alien_lure.harm;

/// px from a lamp a foe sees nothing but it
const draws_from = [Lamps.most]f32{ 60, 68, 76 };
/// it looks about there every so many ticks, so many px about it
const gropes_every = 48;
const gropes_px = 9;
/// px a held lamp flares
const flare_px = [Lamps.most]i32{ 0, 27, 32 };
/// px round him the lamp he leads is seen as close
const near_px = 38;

pub fn reset(self: *Lure, context: Context) void {
    if (self.awake) fresh.put(self);
    context.scene.player.alien.lure = .{};
}

pub fn height(self: *const Lure, i: usize, tick: u32) f32 {
    const thrown = @max(self.lifts.height(i, tick), self.tosses.height(i, tick));
    return @max(thrown, self.beast.height(i));
}

/// foe `i` is in the beast: nobody sees it
pub fn swallowed(self: *const Lure, i: usize) bool {
    return self.beast.swallowed(i);
}

pub fn step(self: *Lure, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .alien and context.held == .lure;
    if (!self.awake and !his) return;
    self.awake = true;
    self.pictures.step();
    self.shards.step();
    self.waves.step();
    _ = self.tosses.step(scene);
    const news = self.beat.step(player, his);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(scene, span.move, @intCast(tick));
    };
    self.rises(context);
    self.lies_out(scene);
    self.gloom.step(&self.sun, &self.beast);
    if (!his) return self.puts_out(player);
    const leads = player.mode == .attack and player.move == fight_form_alien_lure.leads;
    self.lamps.step(scene, if (leads) stick(scene) else null);
    if (leads) self.faces(player);
    self.wears(context);
    self.baits();
    for (&self.lamps.all, 0..) |*lamp, j| if (lamp.strikes()) self.goes_through(context, j);
    self.draws(scene);
    player.alien.lure.out = self.lamps.out();
}

fn stick(scene: Scene) [2]f32 {
    return .{
        @floatFromInt(input_control.axis(scene.held, .empty, .left, .right)),
        @floatFromInt(input_control.axis(scene.held, .empty, .up, .down)),
    };
}

// another weapon is in his hands, or he is a man: they go out where they are
fn puts_out(self: *Lure, player: *Player) void {
    for (&self.lamps.all) |*lamp| {
        if (lamp.lures() or lamp.flies()) self.pictures.show(.{
            .move = .mark12,
            .level = player_level(player),
            .at = lamp.at,
            .lies = true,
        });
        lamp.state = .home;
    }
    if (self.sun.part == .grows) self.sun = .{};
    self.coat = 0;
    self.blinds = .{};
    player.alien.lure = .{};
}

fn player_level(player: *const Player) u2 {
    return @max(1, player.alien.held.levels.get(.lure));
}

fn acts(self: *Lure, scene: Scene, move: combat.Move, tick: u32) void {
    const player = scene.player;
    const gain = player.gain;
    switch (fight_form_alien_lure.act_of(move) orelse return) {
        .sends => {
            const j = self.lamps.at_home(gain + 1) orelse return;
            if (tick == fight_form_alien_lure.leaves_at - torn_before) self.lamps.all[j].torn = 0;
            if (tick != fight_form_alien_lure.leaves_at) return;
            self.lamps.send(scene, j);
            scene.sounds.insert(.swing);
        },
        .leads => {},
        .lets => if (fight_form_alien_lure.flares_at(gain)) |at| if (tick == at) self.flares(scene),
        .recalls => if (tick == fight_form_alien_lure.called_at) {
            const j = self.lamps.farthest(scene) orelse return;
            self.lamps.call(scene, j, std.math.maxInt(u16));
            scene.sounds.insert(.swing);
        },
        .bites => self.calls_up(scene, tick),
        .calls => self.calls_home(scene, tick),
        .casts => self.casts(scene, tick),
    }
}
/// ticks its place in the crest flares before it is out
const torn_before = 8;

// it comes up under the lamp led last; with none out he throws one a short way
fn calls_up(self: *Lure, scene: Scene, tick: u32) void {
    if (self.beast.live and tick < fight_form_alien_lure.held_from) return;
    if (tick == throws_at and self.lamps.out() == 0) {
        const j = self.lamps.at_home(scene.player.gain + 1) orelse return;
        const way = scene.player.dir.way() * @as(@Vector(2, i32), @splat(short_px * fixed.one));
        self.lamps.all[j].torn = 0;
        self.lamps.sends(scene, j, Lamps.free_before(scene, way), 0);
    }
    // the key still held then makes it the charge: no beast comes
    if (tick != fight_form_alien_lure.held_from) return;
    const lamp = &self.lamps.all[self.lamps.sent];
    const level = scene.player.gain + 1;
    const at = if (lamp.state == .out) lamp.flight.to else lamp.at;
    if (!lamp.is_out() or lamp.state == .back) return;
    const came = Beast.near(scene, level, at);
    const kind: Beast.Kind = if (came.small + came.big > 1 or came.big > 0) .feast else .bite;
    self.beast.rise(kind, level, at, scene.player.dir == .left, harm.bite[level - 1]);
    if (level == 3) self.rolls(scene, at);
}
const throws_at = 2;
const short_px = 46;

// the land rolls from his hands to the place
fn rolls(self: *Lure, scene: Scene, to: [2]f32) void {
    const from = fixed.to_float(scene.player.feet_middle());
    for (1..rolling + 1) |n| {
        const share = @as(f32, @floatFromInt(n)) / (rolling + 1);
        self.waves.run(.{
            std.math.lerp(from[0], to[0], share),
            std.math.lerp(from[1], to[1], share),
        }, .{ .from = 5, .to = 11, .high = 5, .ticks = 18, .after = @intCast(4 * n) });
    }
}
const rolling = 4;

fn rises(self: *Lure, context: Context) void {
    const scene = context.scene;
    const beast = &self.beast;
    const across: f64 = Beast.half(beast.kind, beast.level);
    const at = beast.at;
    const ground = fixed.from_floats(at);
    const high: f64 = @floatFromInt(@as(u8, 2) + beast.level + @intFromBool(beast.kind == .great));
    switch (beast.step(scene, &self.tosses)) {
        .none => {},
        .breaks => {
            self.waves.run(at, .{
                .from = across * 0.9,
                .to = across * 1.75,
                .high = high,
                .ticks = 30,
            });
            scene.parts.burst(.clod, ground, 2, 6 + 4 * @as(usize, beast.level), 1.5, 2.2);
            scene.juice.shake = @max(scene.juice.shake, 3 + 2 * @as(u8, beast.level));
            scene.play_at(.swing, ground[0]);
        },
        .shuts => {
            scene.parts.burst(.clod, ground, 10, 6, 1.2, 1.4);
            scene.play_at(.wall_slam, ground[0]);
            const jaws: *const Beast = beast;
            fight_hit.hit_objects_where(scene, .heavy, jaws, Beast.reaches);
            for (&self.lamps.all) |*lamp| if (self.is_bait(lamp)) {
                lamp.state = .hid;
            };
        },
        .sinks => self.waves.run(at, .{
            .from = across * 1.1,
            .to = across * 0.3,
            .high = 3,
            .ticks = 24,
        }),
    }
    if (beast.live and beast.part == .gulps) self.gives(scene);
}

fn is_bait(self: *const Lure, lamp: *const Lamps.Lamp) bool {
    if (!lamp.lures()) return false;
    const across = Beast.half(self.beast.kind, self.beast.level) + 14;
    const off = [2]f32{ lamp.at[0] - self.beast.at[0], lamp.at[1] - self.beast.at[1] };
    return @abs(off[0]) < across and @abs(off[1]) < across * 0.7;
}

// the lamps ride up into its mouth before the foes
fn baits(self: *Lure) void {
    if (!self.beast.live) return;
    const up = self.beast.bait() orelse return;
    for (&self.lamps.all) |*lamp| if (self.is_bait(lamp)) {
        for (&lamp.at, self.beast.at) |*own, to| own.* += (to - own.*) * 0.13;
        lamp.up = @max(lamp.up, up);
    };
}

// out of the hole they come up again
fn gives(self: *Lure, scene: Scene) void {
    if (self.beast.ticks < Beast.gives_back) return;
    if ((self.beast.ticks - Beast.gives_back) % Beast.gives_every != 0) return;
    var n: f32 = 0;
    for (&self.lamps.all, 0..) |*lamp, j| {
        if (lamp.state != .hid) {
            n += 1;
            continue;
        }
        lamp.at = .{ self.beast.at[0] + 13 * n - 6, self.beast.at[1] + 2 };
        lamp.up = 2;
        lamp.known = 0;
        lamp.state = .rest;
        lamp.ticks = 0;
        lamp.goes = .{ 0, 0 };
        // the great one took all he had: they go home by themselves
        if (self.beast.kind == .great) self.lamps.call(scene, j, std.math.maxInt(u16));
        return;
    }
}

// held heavy: one after the other shuts round him as a skin, from wherever it is
fn calls_home(self: *Lure, scene: Scene, tick: u32) void {
    if (tick == 0) scene.player.alien.lure.skins = 0;
    if (tick < fight_form_alien_lure.calls_from) return;
    const since = tick - fight_form_alien_lure.calls_from;
    if (since % fight_form_alien_lure.calls_every != 0) return;
    const j = since / fight_form_alien_lure.calls_every;
    if (j > scene.player.gain) return;
    const lamp = &self.lamps.all[j];
    lamp.coats = true;
    const longest = fight_form_alien_lure.first_home - fight_form_alien_lure.calls_from - 4;
    if (lamp.lures()) self.lamps.call(scene, j, longest);
}

// what the coat is and does while he has it
fn wears(self: *Lure, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const carried = &player.alien.lure;
    const holds = player.mode == .attack and player.move == fight_form_alien_lure.calls;
    self.coat_hot +|= 1;
    self.coat_rests -|= 1;
    self.climbs +|= 1;
    for (&self.lamps.all) |*lamp| if (lamp.coats) {
        if (!holds) lamp.coats = false;
        if (!holds or lamp.state != .home) continue;
        lamp.coats = false;
        lamp.lit = 0;
        carried.skins += 1;
        self.coat_hot = 0;
        scene.sounds.insert(.swing);
    };
    // let go they run into the great lamp, cut short they go out
    const casts_now = player.mode == .attack and player.move == fight_form_alien_lure.casts;
    if (!holds and !casts_now) carried.skins = 0;
    if (!casts_now) self.breaks_off();
    const wants: f32 = if (holds) @floatFromInt(carried.skins) else 0;
    self.coat += std.math.clamp(wants - self.coat, -0.17, 0.1);
    if (holds and carried.skins > 0 and self.coat_rests == 0) self.throws_off(context);
}

// struck before he could heave it: the great lamp goes out, his own are back on his crest
fn breaks_off(self: *Lure) void {
    switch (self.sun.part) {
        .none, .grows => {},
        .flies, .lands, .lies, .tugs, .sinks => return,
    }
    if (self.beast.live) return;
    self.sun = .{};
    for (&self.lamps.all) |*lamp| if (lamp.state == .hid) {
        lamp.state = .home;
        lamp.lit = 0;
    };
}

// who comes at him is thrown off and burns, a skin goes with it
fn throws_off(self: *Lure, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const spot = fixed.px(player.feet_middle());
    const box: [4]i32 = .{ spot[0] - 19, spot[1] - 24, 38, 32 };
    var met: Mobs.Set = .empty;
    var each = scene.mobs.meet(box, .body, &met);
    var threw = false;
    while (each.next()) |i| {
        const from = player.feet_middle();
        // off a shell the light glances, thrown it is all the same
        threw = true;
        if (fight_hit.hit_mob(scene, i, .flown, harm.coat, 2, from, .thud)) {
            _ = burn.kindle(scene, i, 1);
        }
        self.tosses.fling(context, @intCast(i), .{
            .way = fixed.unit_or(scene.mobs.feet(i) - from, .{ fixed.one, 0 }),
            .px = 30,
            .up = 7,
            .ticks = 20,
            .lies = 8,
            .turns = null,
        });
    }
    if (!threw) return;
    fight_hit.hit_objects(scene, box, .flown);
    self.coat_rests = coat_waits;
    self.coat_hot = 0;
    player.alien.lure.skins -= 1;
    const level = player.gain + 1;
    const feet = fixed.to_float(player.feet_middle());
    self.pictures.show(.{ .move = .throw, .level = level, .at = feet });
    scene.juice.shake = @max(scene.juice.shake, 4);
}
const coat_waits = 24;

/// ticks from one lamp in his hand to the next
const lamp_beats = [Lamps.most]u16{ 18, 14, 10 };

/// ticks the skins take up him
pub fn climb_ticks(level: u2) u16 {
    return lamp_beats[level - 1] * level;
}

fn casts(self: *Lure, scene: Scene, tick: u32) void {
    const player = scene.player;
    const gain = player.gain;
    const level = gain + 1;
    const skins = player.alien.lure.skins;
    if (skins == 0 and self.sun.part == .none and tick < fight_form_alien_lure.heaves_at(gain)) {
        // the coat is spent: there is nothing to throw
        if (tick >= fight_form_alien_lure.ticks_of(.home_out, gain)) player.set_mode(.idle);
        return;
    }
    const beat = lamp_beats[gain];
    if (tick == fight_form_alien_lure.climbs_at) self.climbs = 0;
    for (self.lamps.all[0..level], 0..) |*lamp, j| {
        if (tick == fight_form_alien_lure.climbs_at + beat * j) lamp.state = .hid;
    }
    if (tick == fight_form_alien_lure.climbs_at + beat) self.sun.grows(level, skins);
    if (tick < fight_form_alien_lure.heaves_at(gain)) return self.bears(player);
    if (tick != fight_form_alien_lure.heaves_at(gain)) return;
    self.sun.heave(aimed(scene), player.dir == .left);
    player.alien.lure.skins = 0;
    scene.sounds.insert(.swing);
}

// it rides on his hand
fn bears(self: *Lure, player: *const Player) void {
    if (self.sun.part != .grows) return;
    const frame = player_form_alien.shown(player).frame();
    const own = fight_form_alien_lure.Strips.mark(frame, .sun) orelse return;
    const x: f32 = @floatFromInt(own[0]);
    const feet = fixed.to_float(player.feet_middle());
    self.sun.at = .{ feet[0] + if (player.dir == .left) -x else x, feet[1] };
    self.sun.up = -@as(f32, @floatFromInt(own[1]));
}

// where the stick says, straight on without it
fn aimed(scene: Scene) [2]f32 {
    const player = scene.player;
    const pushed = stick(scene);
    const ahead = player.dir.ahead();
    const way = if (pushed[0] == 0 and pushed[1] == 0) ahead else pushed;
    const long: f32 = @floatCast(trig.hypot(way[0], way[1]));
    const far = fight_form_alien_lure.thrown_px[player.gain];
    const off = [2]f32{
        way[0] / long * @as(f32, @floatFromInt(far[0])),
        way[1] / long * @as(f32, @floatFromInt(far[1])),
    };
    return Lamps.free_before(scene, fixed.from_floats(off));
}

// the great lamp on the land, whatever he does by now
fn lies_out(self: *Lure, scene: Scene) void {
    const sun = &self.sun;
    const ground = fixed.from_floats(sun.at);
    switch (sun.step()) {
        .none => {},
        .lands => {
            self.waves.run(sun.at, .{
                .from = 10,
                .to = 40,
                .high = @floatFromInt(@as(u8, 3) + sun.level),
                .ticks = 28,
            });
            self.pictures.show(.{
                .move = .mark26,
                .level = sun.level,
                .at = sun.at,
                .lies = true,
            });
            scene.juice.shake = @max(scene.juice.shake, 6);
            scene.play_at(.thud, ground[0]);
        },
        .tugs => self.waves.run(sun.at, .{ .from = 34, .to = 9, .high = 2, .ticks = 14 }),
        .calls => {
            const more = harm.great_more * @as(u16, sun.skins -| 1);
            const bites = harm.great[sun.level - 1] + more;
            self.beast.rise(.great, sun.level, sun.at, !sun.flip, bites);
        },
    }
}

// he looks after the lamp he leads
fn faces(self: *const Lure, player: *Player) void {
    const lamp = &self.lamps.all[self.lamps.sent];
    const feet = fixed.to_float(player.feet_middle());
    const off = [2]f32{ lamp.at[0] - feet[0], lamp.at[1] - feet[1] };
    player.alien.lure.near = trig.hypot(off[0], off[1]) < near_px;
    const across = @abs(off[0]);
    const down = @abs(off[1]);
    const looks_aside = player.dir == .left or player.dir == .right;
    // he does not waver between two sides
    const turns_down = down > across * if (looks_aside) @as(f32, 1.5) else 0.67;
    const least = 6;
    if (@max(across, down) < least) return;
    const upright: @TypeOf(player.dir) = if (off[1] > 0) .down else .up;
    const aside: @TypeOf(player.dir) = if (off[0] > 0) .right else .left;
    player.dir = if (turns_down) upright else aside;
}

fn flares(self: *Lure, scene: Scene) void {
    const gain = scene.player.gain;
    const lamp = &self.lamps.all[self.lamps.sent];
    if (!lamp.lures()) return;
    self.pictures.show(.{ .move = .flare, .level = gain + 1, .at = lamp.at });
    const at = fixed.from_floats(lamp.at);
    const radius = fixed.from_px(.{ flare_px[gain], 0 })[0];
    const lit = fight_hit.burst_at(scene, at, radius, harm.flare[gain], 2, .thud);
    for (0..scene.mobs.n) |i| if (lit.isSet(i)) {
        _ = burn.kindle(scene, i, 1);
    };
    scene.juice.shake = @max(scene.juice.shake, 5);
}

fn goes_through(self: *Lure, context: Context, j: usize) void {
    const scene = context.scene;
    const lamp = &self.lamps.all[j];
    const box = lamp.box();
    fight_hit.hit_objects(scene, box, .flown);
    var met: Mobs.Set = .empty;
    for (lamp.rests[0..entity_mob.max], 0..) |left, i| if (left > 0) met.set(i);
    var each = scene.mobs.meet(box, .body, &met);
    while (each.next()) |i| {
        const torn = self.lamps.is_torn(i);
        self.lamps.struck(j, i);
        const middle = fixed.to_float(scene.mobs.middle(i));
        self.tears(scene, j, .{ middle[0], fixed.float_of(scene.mobs.foot_y(i)) }, middle[1], torn);
        self.strikes(scene, j, i);
    }
    const dummy = Dummy.body(game_overworld.built.dummy);
    if (lamp.rests[entity_mob.max] > 0 or !fixed.overlaps(box, dummy)) return;
    const torn = self.lamps.is_torn(entity_mob.max);
    self.lamps.struck(j, entity_mob.max);
    const middle = fixed.to_float(fixed.middle(dummy));
    const foot = fixed.float_of(Dummy.ground(game_overworld.built.dummy));
    self.tears(scene, j, .{ middle[0], foot }, middle[1], torn);
    const side: i8 = if (lamp.heading()[0] < 0) -1 else 1;
    fight_hit.hit_dummy(scene, side, harm_of(lamp, scene.player.gain), .flown);
}

fn harm_of(lamp: *const Lamps.Lamp, gain: usize) u16 {
    return if (lamp.state == .led) harm.led else harm.eye[gain];
}

fn strikes(self: *Lure, scene: Scene, j: usize, i: usize) void {
    const lamp = &self.lamps.all[j];
    const heading = lamp.heading();
    const long: f32 = @floatCast(@max(0.1, trig.hypot(heading[0], heading[1])));
    // it is pushed the way the light goes, wherever that struck it
    const behind = scene.mobs.middle(i) - fixed.from_floats(.{
        heading[0] / long * 16,
        heading[1] / long * 16,
    });
    const damage = harm_of(lamp, scene.player.gain);
    if (!fight_hit.hit_mob(scene, i, .flown, damage, 1, behind, .thud)) return;
    _ = burn.kindle(scene, i, 1);
    const reels = lamp.state != .led and foe.light(scene.mobs, i) and scene.mobs.alive(i);
    if (reels) self.lifts.up(i, @truncate(scene.tick), 4, 14);
}

// a great eye is torn open across him; who bleeds light already is only slit
fn tears(self: *Lure, scene: Scene, j: usize, foot: [2]f32, middle: f32, torn: bool) void {
    const lamp = &self.lamps.all[j];
    const level = scene.player.gain + 1;
    const way = lamp.heading();
    const long: f32 = @floatCast(@max(0.1, trig.hypot(way[0], way[1])));
    const small = torn or lamp.state == .led;
    self.pictures.show(.{
        .move = torn_open(way, small, self.lamps.are_many()),
        .level = level,
        .at = foot,
        .up = foot[1] - middle,
        .flip = way[0] < 0,
    });
    const turn = [2]f32{ way[0] / long, way[1] / long };
    self.shards.fly(scene.parts, level, foot, foot[1] - middle, turn, if (small) 2 else 4);
    if (small) return;
    self.pictures.show(.{ .move = .mark12, .level = level, .at = foot, .lies = true });
    scene.juice.shake = @max(scene.juice.shake, 3);
}

/// the picture of a hit for the way it came
fn torn_open(way: [2]f32, small: bool, slim: bool) Fx.Move {
    const across = @abs(way[0]);
    const steep = trig.atan2(way[1], across) / (std.math.pi / 180.0);
    if (!small and @abs(steep) > 58) return if (way[1] < 0) .hitup else .hitdown;
    const at: usize = @intFromFloat(std.math.clamp(@round(steep / 16) + 2, 0, 4));
    const hits = [_]Fx.Move{ .hit0, .hit1, .hit2, .hit3, .hit4 };
    const slims = [_]Fx.Move{ .slim0, .slim1, .slim2, .slim3, .slim4 };
    const torn = [_]Fx.Move{ .tear0, .tear1, .tear2, .tear3, .tear4 };
    if (small) return torn[at];
    return if (slim) slims[at] else hits[at];
}

// who sees a lamp in the land turns from him and walks to it
fn draws(self: *Lure, scene: Scene) void {
    const reach = draws_from[scene.player.gain];
    const great = self.great_light();
    for (&self.blinds.left) |*left| left.* = 0;
    for (0..scene.mobs.n) |i| {
        const feet = fixed.to_float(scene.mobs.feet(i));
        if (great) |own| {
            const px = trig.hypot(own.at[0] - feet[0], own.at[1] - feet[1]);
            if (px < Sun.draws_from[own.level - 1]) {
                self.draw(scene, i, fixed.from_floats(own.at));
                continue;
            }
        }
        var least: f64 = reach;
        var nearest: ?*const Lamps.Lamp = null;
        for (&self.lamps.all) |*lamp| if (lamp.lures()) {
            const px = trig.hypot(lamp.at[0] - feet[0], lamp.at[1] - feet[1]);
            if (px >= least) continue;
            least = px;
            nearest = lamp;
        };
        const lamp = nearest orelse continue;
        const turn = (scene.tick + 7 * @as(u32, @intCast(i))) / gropes_every;
        const way = Mobs.way_of(Rng.hash(turn, @intCast(i)));
        const beside = fixed.scale(way, gropes_px * fixed.one);
        self.draw(scene, i, fixed.from_floats(lamp.at) + beside);
    }
}

// the great lamp on the land, till the jaws that come for it are shut: nobody looks up before
fn great_light(self: *const Lure) ?struct { at: [2]f32, level: u2 } {
    if (self.sun.lures()) return .{ .at = self.sun.at, .level = self.sun.level };
    const beast = &self.beast;
    const comes = beast.live and beast.kind == .great and beast.part == .rises;
    return if (comes) .{ .at = beast.at, .level = beast.level } else null;
}

// its light is seen farther than he is: who never saw him is woken, who would give up on so long
// a way is led a part of it at a time
fn draw(self: *Lure, scene: Scene, i: usize, to: @Vector(2, i32)) void {
    const mobs = scene.mobs;
    const from = mobs.middle(i);
    const longest = @divTrunc(mobs.row(i).senses.give_up * 9, 10);
    const near = fixed.within(from, to, longest);
    const goal = if (near) to else from + fixed.scale(fixed.unit(to - from), longest);
    self.blinds.left[i] = 2;
    self.blinds.goal[i] = goal;
    // who follows a dog goes where that one goes
    if (mobs.state[i] == .patrol and mobs.herd.leader(mobs, i) == null) _ = mobs.spots(i, goal);
}

test "lure: the picture of a hit lies along the way the lamp came" {
    const t = std.testing;
    try t.expectEqual(.hit2, torn_open(.{ 4, 0 }, false, false));
    try t.expectEqual(.hit2, torn_open(.{ -4, 0 }, false, false));
    try t.expectEqual(.hit4, torn_open(.{ 4, 3 }, false, false));
    try t.expectEqual(.hitup, torn_open(.{ 0.2, -4 }, false, true));
    try t.expectEqual(.tear2, torn_open(.{ -4, 0.2 }, true, false));
    try t.expectEqual(.slim0, torn_open(.{ 4, -3 }, false, true));
}

test {
    _ = Lamps;
    _ = Shards;
    _ = Beast;
    _ = Waves;
    _ = Gloom;
    _ = Sun;
    _ = @import("test_lure.zig");
}
