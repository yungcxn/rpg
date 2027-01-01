//! Red Arms in the run: the fire on whom he strikes, the one he throws, the ring, the burst

const RedArms = @This();

// they were in his hands since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
fires: Fires = .{},
flights: [most_flights]Flight = @splat(.{}),
next_flight: u8 = 0,
/// the fire he holds over his head
fed: Fed = .{},
wave: ?Wave = null,
posts: Posts = .{},
/// his arms and legs as they are drawn, whom an arm goes for
rig: AlienRig = .{},
aims: Aims = .{},
pipes: Pipes = .{},

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const fresh = @import("fresh.zig");
const Beat = @import("Beat.zig");
const Blow = @import("Blow.zig");
const Bite = @import("Bite.zig");
const Context = @import("Context.zig");
const Knocks = @import("Knocks.zig");
const Player = @import("../../Player.zig");
const Scene = @import("../Scene.zig");
const Fires = @import("RedArms/Fires.zig");
const Posts = @import("RedArms/Posts.zig");
const Aims = @import("RedArms/Aims.zig");
const Pipes = @import("RedArms/Pipes.zig");
const AlienRig = @import("../../art/form/alien/Rig.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Dummy = @import("../../entity/Dummy.zig");
const combat = @import("../../fight/combat.zig");
const alien_arms = @import("../../fight/form/alien/arms.zig");
const class = @import("../../fight/class.zig");
const alien_pack = @import("../../art/form/alien/pack.zig");
const fight_hit = @import("../fight/hit.zig");
const burn = @import("../fight/burn.zig");
const world_grid = @import("../../world/grid.zig");
const game_overworld = @import("../../overworld.zig");

const most_flights = 3;

/// the fire thrown: px on the ground, px over it, a tick
pub const Flight = struct {
    live: bool = false,
    at: [2]f32 = .{ 0, 0 },
    up: f32 = 0,
    /// one long
    way: [2]f32 = .{ 0, 0 },
    speed: f32 = leaves_speed,
    climbs: f32 = 0,
    size: u2 = 1,
    /// times it still bursts, whom it struck by now
    skips: u8 = 0,
    seen: Mobs.Set = .empty,
    age: u16 = 0,

    const leaves_ahead = 26;
    const leaves_up = 19;
    const leaves_speed = 2.3;
    const climb = 0.6;
    const falls = 0.085;
    /// off the back of the one it struck it hops on, slower
    const hop_speed = 1.35;
    const hop_up = 14;
    const hop_climb = 1.0;
};

/// what he fed it: px it is high, the stacks in it, who gave theirs
const Fed = struct {
    height: f32 = 0,
    stacks: u8 = 0,
    foes: Mobs.Set = .empty,
    lit: bool = false,

    const lowest = 6;
    pub const highest = [alien_pack.levels]f32{ 26, 20, 17 };
    /// a foe's fire is called every so many ticks, it runs this long
    const calls_every = 22;
    const runs_for = 18;
};

/// the burst on its way out, px it got to; `round`: a second one beyond the first
pub const Wave = struct {
    at: @Vector(2, i32),
    age: u16 = 0,
    far: f32,
    gain: u2,
    stacks: u8,
    homes: Mobs.Set,
    seen: Mobs.Set = .empty,
    dummy: bool = false,

    const speed = 3.0;
    const second_from = 26;
    const second_px = 44;
    const homes_from = 16;
    const lasts = 60;

    fn got_to(self: *const Wave) f32 {
        const age: f32 = @floatFromInt(self.age);
        const first = @min(age * speed, self.far);
        if (self.gain != 1 or self.age < second_from) return first;
        return self.far + @min((age - second_from) * speed, second_px);
    }
};

pub fn reset(self: *RedArms, context: Context) void {
    if (self.awake) fresh.put(self);
    if (context.held == .redarms) context.scene.player.alien.coal = .{};
}

/// what a blow of his reaches, on its own ticks
pub fn blade(_: *RedArms, context: Context, box: ?[4]i32) ?[4]i32 {
    const player = context.scene.player;
    if (context.held != .redarms or player.mode != .attack) return box;
    const blow = alien_arms.blow_at(player.move, player.mode_ticks, player.gain) orelse return null;
    return alien_arms.box_of(blow, fixed.px(player.feet_middle()), player.dir);
}

pub fn bite(
    self: *const RedArms,
    context: Context,
    base: u16,
    _: ?usize,
    _: @Vector(2, i32),
) Bite {
    return .{ .damage = base, .sound = self.pipes.hit_id(context.scene) };
}

/// a light met somebody: heard once, however many
pub fn landed(self: *RedArms, context: Context, _: [4]i32) void {
    self.pipes.lands(context.scene);
}

pub fn cut(self: *RedArms, context: Context, blow: Blow) void {
    if (!blow.went_in) return;
    const scene = context.scene;
    self.fires.splash(scene, blow.mob, blow.from, scene.player.alien.coal.size > 1);
    _ = burn.kindle(scene, blow.mob, if (scene.player.move == alien_arms.twin) 2 else 1);
}

pub fn step(self: *RedArms, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .alien and context.held == .redarms;
    if (!self.awake and !his) return;
    self.awake = true;
    self.fires.step();
    const news = self.beat.step(player, his);
    if (news.ended) |ended| if (ended == alien_arms.feeds and !bursts_now(player)) {
        self.fed = .{};
    };
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(context, span.move, @intCast(tick));
    };
    self.posts.step(context, &self.fires, &self.rig, his);
    if (his) self.pipes.step(scene, self.fed.lit);
    if (his) Pipes.holds(scene);
    for (&self.flights) |*flight| if (flight.live) self.flies(scene, flight);
    self.spreads(context);
    if (his) {
        self.aims.move(scene, &self.rig, &self.posts);
    } else if (self.rig.known()) self.rig.forget();
}

fn bursts_now(player: *const Player) bool {
    return player.mode == .attack and player.move == alien_arms.bursts;
}

fn acts(self: *RedArms, context: Context, move: combat.Move, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    switch (alien_arms.act_of(move) orelse return) {
        .first, .second, .twin => {
            if (tick == 0) self.aims.pick(scene);
            if (tick == 0) Pipes.lashes(scene, player.alien.coal.size);
            if (tick == alien_arms.hands_at(move)) Pipes.say(scene, .hand);
        },
        .throws => {
            if (tick == 0) Pipes.say(scene, .wind);
            if (tick == alien_arms.throws_at(gain)) self.throws(scene);
        },
        .ring => {
            if (tick == 0) Pipes.say(scene, .plant);
            self.posts.stands(scene, &self.rig, &self.pipes, tick);
        },
        .feeds => self.calls(scene, tick),
        .bursts => if (tick == player.spec().windup) self.bursts(scene),
        .ring_ends => if (tick == 0) Pipes.say(scene, .up),
    }
}

fn throws(self: *RedArms, scene: Scene) void {
    const player = scene.player;
    const way: [2]f32 = @as(@Vector(2, f32), @floatFromInt(player.dir.way()));
    const feet = fixed.to_float(player.feet_middle());
    self.flights[self.next_flight] = .{
        .live = true,
        .at = .{ feet[0] + way[0] * Flight.leaves_ahead, feet[1] + way[1] * Flight.leaves_ahead },
        .up = Flight.leaves_up,
        .way = way,
        .climbs = Flight.climb,
        .size = player.alien.coal.size,
        .skips = player.gain + 1,
    };
    self.next_flight = (self.next_flight + 1) % most_flights;
}

fn flies(self: *RedArms, scene: Scene, flight: *Flight) void {
    flight.age += 1;
    flight.at[0] += flight.way[0] * flight.speed;
    flight.at[1] += flight.way[1] * flight.speed;
    flight.up += flight.climbs;
    flight.climbs -= Flight.falls;
    Pipes.flies(scene, flight.at);
    const at = fixed.from_floats(flight.at);
    if (flight.age % 3 == 0) scene.parts.burst(.ember, at, flight.up, 1, 0.3, 0.3);
    const spot = fixed.px(at);
    const core: [4]i32 = .{ spot[0] - 5, spot[1] - 6, 10, 10 };
    var met = scene.mobs.meet(core, .body, &flight.seen);
    const struck = met.next();
    const at_dummy = fixed.overlaps(core, Dummy.body(game_overworld.built.dummy));
    const wall = world_grid.Tiles.first_solid_in(scene.solid, core) != null;
    if (struck == null and !at_dummy and !wall and flight.up > 2) return;
    if (struck) |i| flight.seen.set(i);
    const from = if (struck) |i| fixed.to_float(scene.mobs.middle(i)) else flight.at;
    self.blasts(scene, flight, .{ from[0], flight.at[1] }, struck);
    flight.skips -= 1;
    if (flight.skips == 0 or wall or at_dummy) {
        flight.live = false;
        return;
    }
    flight.speed = Flight.hop_speed;
    flight.up = Flight.hop_up;
    flight.climbs = Flight.hop_climb;
}

fn blasts(self: *RedArms, scene: Scene, flight: *Flight, spot: [2]f32, struck: ?usize) void {
    const at = fixed.from_floats(spot);
    const spec = class.spec_at(.redarms, .heavy, scene.player.gain);
    const bursts_before = scene.player.gain + 1 - @as(u8, flight.skips);
    const stacks: u3 = @intCast(@max(1, @as(u8, flight.size) -| bursts_before));
    self.fires.show(.{
        .strip = switch (flight.size) {
            0, 1 => .blast1,
            2 => .blast2,
            3 => .blast3,
        },
        .at = .{ spot[0], spot[1] + 1 },
    });
    self.fires.scorch(flight.at, switch (flight.size) {
        0, 1 => .small,
        2 => .middling,
        3 => .big,
    });
    const radius = fixed.from_px(.{ 13 + 3 * @as(i32, flight.size), 0 })[0];
    const more = 4 * @as(u16, flight.size - 1);
    const poise = spec.poise + flight.size;
    var lit = fight_hit.burst_at(scene, at, radius, spec.damage + more, poise, null);
    if (struck) |i| if (!lit.isSet(i) and scene.mobs.alive(i)) lit.set(i);
    for (0..scene.mobs.n) |i| if (lit.isSet(i)) {
        _ = burn.kindle(scene, i, stacks);
    };
    scene.parts.burst(.flame, at, 4, 5 * @as(usize, flight.size), 1.4, 1.6);
    scene.parts.burst(.ember, at, 4, 4 * @as(usize, flight.size), 1.2, 1.4);
    if (bursts_before == 0) {
        Pipes.say_from(scene, .land_great, spot);
    } else Pipes.say_from(scene, .skip, spot);
    scene.juice.shake = @max(scene.juice.shake, 3 + 2 * @as(u8, flight.size));
}

// heavy held: every so often the nearest that burns gives its fire, it runs to him over the grass
fn calls(self: *RedArms, scene: Scene, tick: u32) void {
    const player = scene.player;
    const gain = player.gain;
    if (tick == 0) self.fed = .{ .lit = true, .height = Fed.lowest };
    const own: f32 = @floatFromInt(@as(u8, player.alien.coal.size) * 2);
    const wants = Fed.lowest + own + @as(f32, @floatFromInt(self.fed.stacks)) * 2.5;
    self.fed.height += (@min(wants, Fed.highest[gain]) - self.fed.height) * 0.1;
    if (tick % Fed.calls_every != Fed.calls_every - 1) return;
    const feet = player.feet_middle();
    const far = fixed.from_px(.{ alien_arms.calls_from[alien_arms.stage_of(tick) - 1], 0 })[0];
    var best: ?usize = null;
    var least: i32 = far;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.statuses.stacks(.mob(i), .burn) == 0) continue;
        const off = fixed.len(scene.mobs.middle(i) - feet);
        if (off >= least) continue;
        least = off;
        best = i;
    }
    const i = best orelse return;
    const stacks: u8 = scene.statuses.stacks(.mob(i), .burn);
    scene.statuses.drop(.mob(i), .burn);
    self.fed.foes.set(i);
    self.fed.stacks +|= stacks;
    const middle = fixed.to_float(scene.mobs.middle(i));
    const foot = fixed.float_of(scene.mobs.foot_y(i));
    self.runs(.{ middle[0], foot }, fixed.to_float(feet), 7 + 2 * @as(f32, @floatFromInt(stacks)));
    self.pipes.called(scene, middle, Fed.runs_for);
}

const run_flames = 9;

// tongues chase each other over the ground from one place to another
fn runs(self: *RedArms, from: [2]f32, to: [2]f32, tall: f32) void {
    for (0..run_flames) |n| {
        const share = @as(f32, @floatFromInt(n + 1)) / run_flames;
        const bent = share * (0.4 + 0.6 * share);
        const swerve = 2 * @as(f32, @floatCast(trig.sin(@as(f64, @floatFromInt(n)) * 1.3)));
        const at = [2]f32{
            std.math.lerp(from[0], to[0], bent),
            std.math.lerp(from[1], to[1], bent) + swerve,
        };
        const after: i16 = @intCast(n * Fed.runs_for / run_flames);
        self.fires.light(.{ .at = at, .tall = tall, .life = 22 }, after);
        if (n % 3 == 1) self.fires.scorch(at, .small);
    }
}

fn bursts(self: *RedArms, scene: Scene) void {
    const player = scene.player;
    const gain = player.gain;
    const feet = fixed.to_float(player.feet_middle());
    const foes: u8 = @intCast(self.fed.foes.count());
    const big = foes + player.alien.coal.size;
    const far: f32 = @floatFromInt(31 + 4 * @as(i32, gain) + 2 * @as(i32, big));
    self.wave = .{
        .at = player.feet_middle(),
        .far = far,
        .gain = gain,
        .stacks = self.fed.stacks + player.alien.coal.size - 1,
        .homes = if (gain == 2) self.fed.foes else .empty,
    };
    const count: usize = 12 + 3 * @as(usize, gain);
    const tall = 9 + @as(f32, @floatFromInt(big)) + @as(f32, @floatFromInt(gain));
    const rounds: usize = if (gain == 1) 2 else 1;
    for (0..rounds) |round| for (0..count) |n| {
        const half: f32 = if (round == 1) 0.5 else 0;
        const turn = (@as(f32, @floatFromInt(n)) + half) / @as(f32, @floatFromInt(count));
        const angle = turn * 2 * std.math.pi + scene.parts.range(-0.14, 0.14);
        const way = [2]f32{ @floatCast(trig.cos(angle)), @floatCast(trig.sin(angle)) };
        const most: f32 = if (round == 1) 1.4 else scene.parts.range(0.6, 1.15);
        const speed = far / 20 * most;
        self.fires.light(.{
            .at = .{ feet[0] + way[0] * 16, feet[1] + 1 + way[1] * 9 },
            .way = .{ way[0] * speed, way[1] * speed * 0.42 },
            .tall = tall * (0.5 + 0.5 * most),
            .life = 40,
        }, if (round == 1) Wave.second_from else 4);
        if (n % 2 == 0 and round == 0) {
            const out = far * 0.7 * most;
            const at = [2]f32{ feet[0] + way[0] * out, feet[1] + way[1] * out * 0.42 };
            self.fires.scorch(at, .middling);
        }
    };
    self.fed = .{};
    scene.parts.burst(.ember, player.feet_middle(), 20, 16, 1.8, 1.8);
    Pipes.say(scene, .burst_great);
    scene.juice.shake = @max(scene.juice.shake, 8 + 2 * @as(u8, @min(big, 4)));
}

fn spreads(self: *RedArms, context: Context) void {
    const wave = if (self.wave) |*live| live else return;
    const scene = context.scene;
    wave.age += 1;
    const spec = class.spec_at(.redarms, alien_arms.bursts, wave.gain);
    const damage = spec.damage + 3 * @as(u16, @min(wave.stacks, most_counted));
    const far = wave.got_to();
    const centre = fixed.to_float(wave.at);
    if (wave.age == Wave.homes_from) for (0..scene.mobs.n) |i| {
        if (!wave.homes.isSet(i) or !scene.mobs.alive(i)) continue;
        const foot = fixed.float_of(scene.mobs.foot_y(i));
        self.runs(centre, .{ fixed.to_float(scene.mobs.middle(i))[0], foot }, 14);
    };
    const burnt: Burnt = .{ .from = wave.at, .far = far };
    fight_hit.hit_objects_where(scene, .big, burnt, Burnt.meets);
    const home_at = Wave.homes_from + Fed.runs_for;
    const homes = wave.homes.count() > 0;
    if (homes and wave.age == Wave.homes_from) Pipes.say(scene, .home);
    const homed = wave.age >= home_at;
    const again: u16 = if (wave.gain == 1) Wave.second_from else home_at;
    if ((wave.gain == 1 or homes) and wave.age == again) Pipes.say(scene, .second);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or wave.seen.isSet(i)) continue;
        const own = wave.homes.isSet(i);
        const near = reached(scene.mobs.middle(i) - wave.at, far);
        if (if (own) !homed else !near) continue;
        wave.seen.set(i);
        const went_in = fight_hit.hit_mob(
            scene,
            i,
            .big,
            damage,
            spec.poise,
            wave.at,
            null,
        );
        self.fires.splash(scene, i, wave.at, true);
        if (!went_in) continue;
        _ = burn.kindle(scene, i, 3);
        const way = fixed.unit_or(scene.mobs.middle(i) - wave.at, .{ fixed.one, 0 });
        context.knocks.hurl(scene, i, way, fixed.sub(3), Knocks.slam_harm(damage));
    }
    const dummy = Dummy.feet(game_overworld.built.dummy);
    if (!wave.dummy and reached(dummy - wave.at, far)) {
        wave.dummy = true;
        fight_hit.hit_dummy(scene, if (dummy[0] > wave.at[0]) 1 else -1, damage, .heavy);
    }
    if (wave.age >= Wave.lasts) self.wave = null;
}
/// more fires than so many make it no stronger
const most_counted = 9;

const Burnt = struct {
    from: @Vector(2, i32),
    far: f32,

    fn meets(self: Burnt, ground: [2]f32) bool {
        return reached(fixed.from_floats(ground) - self.from, self.far);
    }
};

fn reached(off: @Vector(2, i32), far: f32) bool {
    const way = fixed.to_float(off);
    const deep = 2 * way[1];
    return way[0] * way[0] + deep * deep <= far * far;
}

test {
    _ = @import("test_red_arms.zig");
    _ = @import("test_red_arms_heard.zig");
}
