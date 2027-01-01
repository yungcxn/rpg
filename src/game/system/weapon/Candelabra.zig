//! Burning Down in the run: the candelabra he pushes about, whom it falls on, what burns after it

const Candelabra = @This();

// it was in his hands since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
/// it stands where he is
held: bool = false,
stand: Stand = .{},
/// the way he looked on the last tick
dir: SheetStrip.Dir = .down,
/// no flames on it: the heavy put them out
out: bool = false,
/// ticks since a blow burnt it down
rests: u16 = 0,
fires: Blazes = .{},
lumps: Lumps = .{},
/// off its trunk (level 3)
wheel: ?Hoop = null,
/// the heavy's burst: where, ticks it has, null: none
bang: ?Bang = null,
/// where its claws tore the grass
sods: Sods = .{},
dragged: f64 = 0,
/// ticks till who a lump stuck to gets the next one
waxed: [entity_mob.max]u8 = @splat(0),
/// whom this blow of it has met
met: Mobs.Set = .empty,
met_dummy: bool = false,
/// on whom it leans half way
under: ?u8 = null,
/// caught in its curtains as it came round (level 2)
hooked: [hooked_most]?Hooked = @splat(null),
tosses: Tosses = .{},
/// the wax comes back: from where
flow: ?Flow = null,
din: CandelabraDin = .{},

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const foe = @import("foe.zig");
const fresh = @import("fresh.zig");
const Beat = @import("Beat.zig");
const Context = @import("Context.zig");
const Knocks = @import("Knocks.zig");
const Tosses = @import("Tosses.zig");
pub const Stand = @import("Candelabra/Stand.zig");
pub const Blazes = @import("Candelabra/Blazes.zig");
pub const Lumps = @import("Candelabra/Lumps.zig");
pub const Hoop = @import("Candelabra/Hoop.zig");
const CandelabraDin = @import("Candelabra/Din.zig");
const Sods = @import("Gallows/Sods.zig");
const Player = @import("../../Player.zig");
const Scene = @import("../Scene.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Dummy = @import("../../entity/Dummy.zig");
const entity_mob = @import("../../entity/mob.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_zombie_candelabra = @import("../../fight/form/zombie/candelabra.zig");
const player_form_zombie_candelabra = @import("../../player/form/zombie/candelabra.zig");
const ZombieCandelabra = @import("../../player/ZombieCandelabra.zig");
const number = @import("../../art/base/number.zig");
const lampstand = @import("../../art/form/zombie/lampstand.zig");
const Tables = @import("../../art/form/zombie/pack.zig").Tables;
const fight_hit = @import("../fight/hit.zig");
const system_fx_particle = @import("../fx/particle.zig");
const game_overworld = @import("../../overworld.zig");

const own_fight = fight_form_zombie_candelabra;
const hooked_most = 4;
/// px he is torn away at most before it stands anew at his side
const jumps_px = 60;
const deg = std.math.pi / 180.0;

pub const Bang = struct {
    at: [2]f32,
    level: u2,
    ticks: u16 = 0,

    /// null: it has burnt out
    pub fn frame(self: *const Bang) ?*const Tables.Frame {
        const strip = Blazes.Fx.strip(.bang, self.level, .right);
        if (self.ticks >= Blazes.Fx.ticks(.bang, self.level, .right)) return null;
        return &Tables.frames[strip.first + Tables.frame_at(strip, self.ticks)];
    }
};

const Hooked = struct { mob: u8, far: f64, lifted: f32 = 0, strays: u8 = 0 };

pub const flows_most = 10;
/// wax that comes back over the grass: from foes, from the ground round it
pub const Flow = struct {
    from: [flows_most][2]f32 = undefined,
    mobs: [flows_most]?u8 = @splat(null),
    count: u8 = 0,
    ticks: u16 = 0,
    takes: u16 = 1,
    /// what was left of its candles as he began
    left: f64 = 1,

    /// 0 to 1: how far the `nth` is, they come one after the other
    pub fn share(self: *const Flow, nth: usize) f64 {
        const late: f64 = @floatFromInt(nth % 4 * 4);
        const long: f64 = @floatFromInt(self.takes -| 18);
        const gone = @as(f64, @floatFromInt(self.ticks)) - late;
        const all = std.math.clamp(gone / @max(1, long), 0, 1);
        return all * all * (3 - 2 * all);
    }
};

pub fn reset(self: *Candelabra, context: Context) void {
    if (!self.awake) return;
    fresh.put(&self.beat);
    fresh.put(&self.fires);
    fresh.put(&self.lumps);
    fresh.put(&self.sods);
    fresh.put(&self.tosses);
    self.put_away();
    self.awake = false;
    self.stand.clear();
    self.out = false;
    self.bang = null;
    self.waxed = @splat(0);
    self.dragged = 0;
    context.scene.player.zombie.candelabra = .{};
}

pub fn step(self: *Candelabra, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .zombie and context.held == .candelabra;
    if (!self.awake and !his) return;
    self.awake = true;
    self.fires.step(context);
    var landed: Lumps.Landed = undefined;
    self.lumps.step(scene, &landed);
    self.land(context, &landed);
    self.sods.step();
    self.come_down(context);
    for (&self.waxed) |*left| left.* -|= 1;
    if (self.bang) |*bang| bang.ticks +|= 1;
    const news = self.beat.step(player, his);
    if (!his) return self.put_away();
    if (news.runs) |span| if (own_fight.act_of(span.move) == .sweeps) {
        // before it goes by him: from this tick on his strip is the one of the other side
        const turns = span.from <= own_fight.swept_at and own_fight.swept_at < span.until;
        if (turns) self.is_swept(scene);
    };
    self.follows(context);
    if (news.ended) |move| self.ended(scene, move);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(context, span.move, @intCast(tick));
        CandelabraDin.moves(scene, span.move, @intCast(tick));
    };
    self.rolls(context);
    self.carries(scene);
    self.grows(player);
    self.breathes(scene);
    CandelabraDin.step(scene);
    self.tells(scene);
}

fn put_away(self: *Candelabra) void {
    if (!self.held) return;
    self.held = false;
    self.wheel = null;
    self.flow = null;
    self.under = null;
    self.hooked = @splat(null);
    self.stand.traces = 0;
}

/// the candelabra's level less one: a player's own gain is that of his last blow
fn gain_of(player: *const Player) u2 {
    return player_form_zombie_candelabra.level_of(player) - 1;
}

fn feet_of(player: *const Player) [2]f64 {
    const at = fixed.to_float(player.feet_middle());
    return .{ at[0], at[1] };
}

fn way_of(player: *const Player) [2]f64 {
    const way = player.dir.way();
    return .{ @floatFromInt(way[0]), @floatFromInt(way[1]) };
}

fn narrow(at: [2]f64) @Vector(2, i32) {
    return fixed.from_floats(.{ @floatCast(at[0]), @floatCast(at[1]) });
}

/// how hot it burns, by how short its candles are: 0 to 1, 0 with its flames out
pub fn heat(self: *const Candelabra) f64 {
    return if (self.out) 0 else self.stand.hot();
}

fn follows(self: *Candelabra, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const him = feet_of(player);
    const level = player_form_zombie_candelabra.level_of(player);
    const seen: Stand.Seen = .{
        .told = player_form_zombie_candelabra.told(player),
        .him = him,
        .dir = player.dir,
        .strikes = player.mode == .attack,
    };
    const off = [2]f64{ self.stand.foot[0] - him[0], self.stand.foot[1] - him[1] };
    const torn = trig.hypot(off[0], off[1]) > jumps_px;
    if (!self.held or torn or self.stand.stands.level != level) {
        self.put_away();
        self.held = true;
        self.dir = player.dir;
        self.stand.put(level, seen);
        return;
    }
    const own = &player.zombie.candelabra;
    own.since_turned +|= 1;
    if (player.dir != self.dir) {
        self.stand.turns(him, self.dir, player.dir);
        const whole = player.dir == player_form_zombie_candelabra.opposite(self.dir);
        if (whole) own.since_turned = 0;
        self.dir = player.dir;
    }
    self.stand.step(seen);
    if (scene.tick % 2 == 0) {
        const wheel = if (self.wheel) |*rolling| rolling else null;
        self.stand.traces_on(self.flies(player) and !self.out, wheel);
    }
    self.scrapes(scene);
}

// its flames draw a way behind them
fn flies(self: *const Candelabra, player: *const Player) bool {
    // toward us and away on its edge it would be a column of fire
    if (self.wheel) |*wheel| return wheel.way[0] != 0;
    if (player.mode != .attack) return false;
    const ticks = player.mode_ticks;
    return switch (own_fight.act_of(player.move) orelse return false) {
        .fells => ticks >= 20 and ticks < own_fight.falls_at + 8,
        .fells_big => ticks >= 20 and ticks < own_fight.falls_on_big_at + 8,
        .sweeps => ticks >= own_fight.sweeps_from and ticks < sweeps_until + 8,
        .tears => ticks >= own_fight.tears_from and ticks < tears_until + 8,
        .rams => ticks >= 22 and ticks < own_fight.rams_at + 4,
        .grinds, .pushes, .draws, .lights_up => false,
    };
}

// its claws tear the grass as it is pushed, one after the other
fn scrapes(self: *Candelabra, scene: Scene) void {
    const went = self.stand.went;
    self.dragged += @abs(went[0]) + 2 * @abs(went[1]);
    const every = 4;
    if (self.dragged < every) return;
    self.dragged = 0;
    const claw = lampstand.claw[self.stand.stands.level - 1];
    const side: f64 = if (scene.parts.chance(2)) claw else -claw;
    const at = [2]f64{ self.stand.foot[0] + side, self.stand.foot[1] + 1 };
    if (scene.wetness.is_water(fixed.px(narrow(at)))) return;
    self.sods.tears(
        .{ @floatCast(at[0] - went[0]), @floatCast(at[1] - went[1]) },
        .{ @floatCast(at[0]), @floatCast(at[1]) },
    );
    if (scene.parts.chance(3)) scene.parts.burst(.clod, narrow(at), 1, 1, 0.6, 0.6);
}

// px of the ground a foe is ahead of its foot, and aside of it
fn ahead_of(self: *const Candelabra, player: *const Player, at: [2]f32) [2]f64 {
    const way = way_of(player);
    const x = at[0] - self.stand.foot[0];
    const y = (at[1] - self.stand.foot[1]) * 2;
    return .{ x * way[0] + y * way[1], x * way[1] + y * way[0] };
}

const Lane = struct {
    run: *const Candelabra,
    player: *const Player,
    from: f64 = -4,
    far: f64,
    wide: f64,

    fn meets(lane: Lane, ground: [2]f32) bool {
        const off = lane.run.ahead_of(lane.player, ground);
        return off[0] > lane.from and off[0] < lane.far and @abs(off[1]) < lane.wide;
    }
};

const Struck = struct {
    harm: u16,
    weight: combat.Weight = .light,
    poise: u8 = 2,
    /// the way he is thrown, px as seen, and how hard; null: he stands there
    way: ?[2]f64 = null,
    speed: f32 = 1.4,
    lump: bool = true,
};

fn strikes(self: *Candelabra, context: Context, i: usize, how: Struck) bool {
    const scene = context.scene;
    const from = narrow(self.stand.foot);
    if (!fight_hit.hit_mob(scene, i, how.weight, how.harm, how.poise, from, null)) return false;
    if (!scene.mobs.alive(i)) return true;
    const level = self.stand.stands.level;
    if (!self.out) {
        Blazes.kindles(scene, i, level);
        if (how.lump and self.waxed[i] == 0) {
            self.waxed[i] = 120;
            const its = fixed.to_float(scene.mobs.feet(i));
            const up = scene.mobs.size_px(i);
            const at = [3]f32{ its[0], its[1], up };
            self.lumps.flings_at(scene, level, at, @intCast(i), 80 + 16 * @as(u16, level));
        }
    }
    if (!foe.light(scene.mobs, i)) return true;
    const way = how.way orelse {
        scene.mobs.pin(i, 24);
        return true;
    };
    const out = fixed.unit_or(narrow(way), .{ fixed.one, 0 });
    const speed = fixed.from_float(how.speed);
    context.knocks.hurl(scene, i, out, speed, Knocks.slam_harm(how.harm));
    return true;
}

// all who are in `lane` and were not met yet
fn strikes_in(self: *Candelabra, context: Context, lane: Lane, how: Struck) void {
    const scene = context.scene;
    fight_hit.hit_objects_where(scene, how.weight, lane, Lane.meets);
    const dummy = fixed.to_float(Dummy.feet(game_overworld.built.dummy));
    if (!self.met_dummy and lane.meets(dummy)) {
        self.met_dummy = true;
        const side: i8 = if (dummy[0] < self.stand.foot[0]) -1 else 1;
        fight_hit.hit_dummy(scene, side, how.harm, how.weight);
    }
    for (0..scene.mobs.n) |i| {
        if (self.met.isSet(i) or !scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        if (!lane.meets(fixed.to_float(scene.mobs.feet(i)))) continue;
        self.met.set(i);
        _ = self.strikes(context, i, how);
    }
}

fn starts_blow(self: *Candelabra) void {
    self.met = .empty;
    self.met_dummy = false;
}

fn shorter(self: *Candelabra, by: f64) void {
    self.stand.stands.left = own_fight.burnt(self.stand.stands.left, by);
    self.rests = 0;
}

fn acts(self: *Candelabra, context: Context, move: combat.Move, tick: u32) void {
    const scene = context.scene;
    self.rests = 0;
    if (tick == 0) self.starts_blow();
    switch (own_fight.act_of(move) orelse return) {
        .fells => {
            if (tick == 0) self.lets_go();
            if (tick == own_fight.falls_at) self.falls(context);
        },
        .fells_big => {
            if (tick == 0) self.under = self.big_ahead(scene);
            if (tick == own_fight.falls_on_big_at) self.falls_on_big(context);
        },
        .sweeps => self.sweeps(context, tick),
        .tears => self.tears(context, tick),
        .grinds => self.grinds(context, tick),
        .pushes => self.pushes(context, tick),
        .rams => {
            if (tick == 0) self.lets_go();
            if (tick == own_fight.rams_at) self.rams(context);
        },
        .draws => self.draws(scene, tick),
        .lights_up => if (tick == 0) self.lights_up(context),
    }
}

// the whole of it as it lies there now, whatever is left of the way down
fn lying(self: *const Candelabra) lampstand.Stands {
    var out = self.stand.stands;
    out.tilt = lampstand.lies[out.level - 1];
    return out;
}

fn falls(self: *Candelabra, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = gain_of(player);
    const way = way_of(player);
    const lies = self.lying();
    const turned = lies.turned();
    const top = lies.top();
    const foot = self.stand.foot;
    const down = @abs(way[1]);
    const head = [2]f64{ foot[0] + top[0], foot[1] + top[2] * 0.5 * down };
    const long = lies.left;
    const hot = self.heat();
    self.shorter(own_fight.cost);
    self.stand.flare = 1;
    const far = trig.hypot(top[0], top[2]);
    self.strikes_in(context, .{
        .run = self,
        .player = player,
        .far = far + own_fight.falls_past,
        .wide = own_fight.falls_aside,
    }, .{ .harm = own_fight.fell_damage(gain, hot), .weight = .heavy, .way = way, .speed = 1.2 });
    self.thuds(scene, head, 5 + @as(u8, gain));
    if (!self.out) {
        const apart = [_]usize{ 1, 2, 3 };
        var nth: usize = 0;
        while (nth < lampstand.spots(lies.level).len) : (nth += apart[gain]) {
            const at = lies.wick(&turned, nth);
            const deep = if (gain < 2 or down > 0) at[2] * 0.5 else 2;
            self.burns(scene, .{ foot[0] + at[0], foot[1] + deep }, 4.5, 1, 116);
        }
    }
    if (gain == 2) {
        self.wheel = .starts(head, way, 12 + 24 * long);
        CandelabraDin.rolls(scene);
        self.stand.traces = 0;
        return;
    }
    if (self.out) return;
    // what was still long flies on: a row ahead of it
    const spread = [_]f64{ -3, 3, 0 };
    for (0..@intFromFloat(@round(1 + 2 * long))) |nth| {
        const i: f64 = @floatFromInt(nth);
        const ahead = 13 + 11 * i;
        const aside: f64 = if (gain == 0) 0 else spread[nth % 3];
        const row = if (down > 0) head[1] else foot[1];
        const from = [3]f32{ @floatCast(head[0]), @floatCast(row), 7 };
        const across = 2 * aside;
        const to = [2]f32{
            @floatCast(head[0] + way[0] * ahead + down * across),
            @floatCast(from[1] + way[1] * ahead * 0.55 + @abs(way[0]) * (aside + 2)),
        };
        self.lumps.drops(lies.level, from, to, 10 + 4 * @as(u16, @intCast(nth)));
    }
}

fn burns(
    self: *Candelabra,
    scene: Scene,
    at: [2]f64,
    radius: f64,
    flames: u8,
    life: u16,
) void {
    self.fires.lights(scene, .{
        .at = at,
        .radius = radius,
        .flames = flames,
        .level = self.stand.stands.level,
        .life = life,
    });
}

fn thuds(_: *const Candelabra, scene: Scene, at: [2]f64, shake: u8) void {
    const ground = narrow(at);
    system_fx_particle.kick_up_ground(scene.parts, scene.wetness, ground, 0, std.math.pi, 7);
    scene.parts.burst(.dust, ground, 1, 7, 1.3, 0.4);
    scene.juice.shake = @max(scene.juice.shake, shake);
}

// where those that flew on came down: on a foe, else the grass burns there
fn land(self: *Candelabra, context: Context, landed: *const Lumps.Landed) void {
    const scene = context.scene;
    for (landed.all[0..landed.count]) |own| {
        const harm = own_fight.drop_harm[own.level - 1];
        const at = [2]f64{ own.at[0], own.at[1] };
        const ground = narrow(at);
        fight_hit.hit_objects(scene, fixed.box_about(ground, .{ 14, 10 }), .light);
        const met = for (0..scene.mobs.n) |i| {
            if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
            const its = fixed.to_float(scene.mobs.feet(i));
            if (@abs(its[0] - at[0]) < 10 and @abs(its[1] - at[1]) < 7) break i;
        } else {
            self.fires.lights(scene, .{
                .at = at,
                .radius = 5,
                .flames = 2,
                .level = own.level,
                .life = 110,
            });
            continue;
        };
        const from = narrow(self.stand.foot);
        if (!fight_hit.hit_mob(scene, met, .flown, harm, 1, from, null)) continue;
        CandelabraDin.drips(scene, own.at);
        Blazes.kindles(scene, met, own.level);
    }
}

// the wheel goes out as far as its chain, all it meets is struck, and once more on its way home
fn rolls(self: *Candelabra, context: Context) void {
    const scene = context.scene;
    const wheel = if (self.wheel) |*rolling| rolling else return;
    if (!wheel.step()) {
        self.thuds(scene, wheel.from, 2);
        CandelabraDin.rolled(scene);
        self.wheel = null;
        self.stand.traces = 0;
        return;
    }
    const half = own_fight.wheel_ticks / 2;
    if (wheel.ticks == half) scene.juice.shake = @max(scene.juice.shake, 3);
    if (!self.out and wheel.ticks % 4 == 1 and wheel.ticks <= half + 1) {
        self.burns(scene, .{ wheel.at[0], wheel.at[1] + 1 }, 5, 2, 124);
    }
    fight_hit.hit_objects_where(scene, .light, wheel.*, struct {
        fn meets(rolling: Hoop, ground: [2]f32) bool {
            return rolling.meets(ground);
        }
    }.meets);
    const back = wheel.comes_back();
    const met = &wheel.met[@intFromBool(back)];
    for (0..scene.mobs.n) |i| {
        if (met.isSet(i) or !scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        const its: [2]f32 = fixed.to_float(scene.mobs.feet(i));
        // whom it has just fallen on it does not meet as it leaves
        if (!back and self.met.isSet(i)) continue;
        if (!wheel.meets(its)) continue;
        met.set(i);
        const goes: f64 = if (back) -1.2 else 1.6;
        const axis: usize = if (wheel.way[0] != 0) 1 else 0;
        const beside: f64 = if (its[axis] > wheel.at[axis]) 1.1 else -1.1;
        const struck = self.strikes(context, i, .{
            .harm = own_fight.wheel_harm[gain_of(scene.player)],
            .way = .{
                wheel.way[0] * goes + @abs(wheel.way[1]) * beside,
                wheel.way[1] * goes + @abs(wheel.way[0]) * beside,
            },
            .speed = 1.8,
        });
        if (struck) self.din.hits(scene);
    }
}

// the nearest big one its way down ends on
fn big_ahead(self: *const Candelabra, scene: Scene) ?u8 {
    var best: ?u8 = null;
    var least: f64 = own_fight.big_near;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i) or foe.light(scene.mobs, i)) continue;
        const off = self.ahead_of(scene.player, fixed.to_float(scene.mobs.feet(i)));
        const half = @as(f64, @floatFromInt(scene.mobs.row(i).base[2])) / 2;
        if (off[0] < 0 or off[0] >= least or @abs(off[1]) > own_fight.falls_aside + half) continue;
        least = off[0];
        best = @intCast(i);
    }
    return best;
}

fn falls_on_big(self: *Candelabra, context: Context) void {
    const scene = context.scene;
    const gain = gain_of(scene.player);
    const hot = self.heat();
    self.shorter(own_fight.cost);
    self.stand.flare = 1;
    self.under = self.big_ahead(scene);
    scene.juice.shake = @max(scene.juice.shake, 5 + @as(u8, gain));
    const i = self.under orelse return;
    self.met.set(i);
    _ = self.strikes(context, i, .{
        .harm = own_fight.fell_damage(gain, hot),
        .weight = .heavy,
        .poise = 3,
        .lump = false,
    });
    self.sheds(scene, i, 3);
}

// lumps off its wicks onto him
fn sheds(self: *Candelabra, scene: Scene, i: u8, count: usize) void {
    if (self.out or !scene.mobs.alive(i)) return;
    const stands = &self.stand.stands;
    const turned = stands.turned();
    const wicks = lampstand.spots(stands.level).len;
    for (0..count) |nth| {
        const at = self.wick_at(stands, &turned, (nth + 1) % wicks);
        self.lumps.flings_at(scene, stands.level, at, i, 80 + 16 * @as(u16, stands.level));
    }
}

fn wick_at(
    self: *const Candelabra,
    stands: *const lampstand.Stands,
    turned: *const lampstand.Turned,
    nth: usize,
) [3]f32 {
    const at = stands.wick(turned, nth);
    return .{
        @floatCast(self.stand.foot[0] + at[0]),
        @floatCast(self.stand.foot[1]),
        @floatCast(@max(2, -at[1])),
    };
}

// his weight on its foot: it grinds down on him, wax and fire run over him
fn grinds(self: *Candelabra, context: Context, tick: u32) void {
    const scene = context.scene;
    const gain = gain_of(scene.player);
    const starts = own_fight.grinds_at;
    if (tick < starts or tick >= starts + 44) return;
    if (tick == starts) {
        self.shorter(own_fight.cost);
        if (self.under == null) self.under = self.big_ahead(scene);
    }
    const i = self.under orelse return;
    if (!scene.mobs.alive(i)) return;
    self.stand.flare = @max(self.stand.flare, 0.9);
    if (tick == starts) {
        const struck = self.strikes(context, i, .{
            .harm = own_fight.fell_damage(gain, self.heat()),
            .poise = 3,
            .lump = false,
        });
        if (struck) self.din.hits(scene);
    }
    if ((tick - starts) % 12 != 4) return;
    self.sheds(scene, i, 1);
    const harm = 2 * own_fight.stacks[gain] + 1;
    fight_hit.mob_bump(scene, i, harm, scene.player.feet_middle(), 1);
    scene.parts.burst(.ember_flake, scene.mobs.feet(i), scene.mobs.size_px(i) * 0.7, 4, 1.4, 1.2);
    scene.juice.shake = @max(scene.juice.shake, 2);
}

const sweeps_until = 48;

// px off him it reaches as it goes round
fn round_reach(player: *const Player) f64 {
    const gaps = [_]f64{ 14, 16, 15 };
    const gain = gain_of(player);
    return gaps[gain] + lampstand.claw[gain] + lampstand.high[gain] + 6;
}

const Arc = struct {
    him: [2]f64,
    /// degrees
    at: f64,
    half: f64,
    reach: f64,

    fn meets(arc: Arc, ground: [2]f32) bool {
        const x = ground[0] - arc.him[0];
        const y = (ground[1] - arc.him[1]) * 2;
        if (trig.hypot(x, y) > arc.reach) return false;
        const points = trig.atan2(y, x) / deg;
        return @abs(number.past(points - arc.at + 180, 360) - 180) < arc.half;
    }
};

// low round over the grass, he is the post it turns on
fn sweeps(self: *Candelabra, context: Context, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    if (tick < own_fight.sweeps_from or tick >= sweeps_until) return;
    if (tick == own_fight.sweeps_from) {
        self.shorter(own_fight.cost);
        self.starts_blow();
    }
    const gain = gain_of(player);
    self.stand.flare = @max(self.stand.flare, 0.5);
    const him = feet_of(player);
    const around = self.stand.stands.way;
    // from the left it goes round the other way
    const turns: f64 = if (player.dir == .left) -1 else 1;
    const arc: Arc = .{ .him = him, .at = around, .half = 15, .reach = round_reach(player) + 10 };
    if (tick % 4 == 0) {
        const lies = self.stand.stands.turned();
        const at = lies.at(.{ 0, 0, lampstand.high[gain] - 6 });
        const ground = [2]f64{ self.stand.foot[0] + at[0], self.stand.foot[1] + at[2] * 0.5 };
        const flames: u8 = if (gain > 0) 2 else 1;
        if (!self.out) self.burns(scene, ground, 4.5, flames, 124 - @as(u16, @intCast(tick)));
        scene.parts.burst(.tuft, narrow(ground), 1, 3, 1.5, 1);
    }
    const harm = own_fight.sweep_damage(gain, self.heat());
    const cosine = trig.cos(around * deg);
    const sine = trig.sin(around * deg);
    fight_hit.hit_objects_where(scene, .light, arc, Arc.meets);
    const dummy = fixed.to_float(Dummy.feet(game_overworld.built.dummy));
    if (!self.met_dummy and arc.meets(dummy)) {
        self.met_dummy = true;
        fight_hit.hit_dummy(scene, if (turns * sine > 0) -1 else 1, harm, .light);
        self.din.hits(scene);
    }
    for (0..scene.mobs.n) |i| {
        if (self.met.isSet(i) or !scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        const its = fixed.to_float(scene.mobs.feet(i));
        if (!arc.meets(its)) continue;
        self.met.set(i);
        const far = trig.hypot(its[0] - him[0], (its[1] - him[1]) * 2);
        const near = 28;
        const catches = gain == 1 and far > near and foe.light(scene.mobs, i);
        const struck = self.strikes(context, i, .{
            .harm = harm,
            .way = if (catches) null else .{
                -1.2 * sine * turns + 0.4 * cosine,
                1.2 * cosine * turns * 0.5 + 0.4 * sine,
            },
            .speed = 1.8,
        });
        if (struck) self.din.hits(scene);
        if (!struck or !scene.mobs.alive(i)) continue;
        if (!self.out) self.burns(scene, .{ its[0] + 2 * cosine, its[1] + 1 }, 5, 2, 128);
        if (catches) self.hooks(scene, @intCast(i), far);
    }
}

fn is_swept(self: *Candelabra, scene: Scene) void {
    const player = scene.player;
    const sideways = player.dir == .left or player.dir == .right;
    player.dir = player_form_zombie_candelabra.opposite(player.dir);
    self.dir = player.dir;
    self.stand.swept(sideways);
    self.thuds(scene, self.stand.head(), 3);
}

fn hooks(self: *Candelabra, scene: Scene, i: u8, far: f64) void {
    if (foe.slips(scene.mobs, i) or !foe.takes(scene, i)) return;
    for (&self.hooked) |*slot| if (slot.* == null) {
        slot.* = .{ .mob = i, .far = far };
        return;
    };
}

fn lets_go(self: *Candelabra) void {
    self.hooked = @splat(null);
}

// whom its wax caught goes round with it, then up with it
fn carries(self: *Candelabra, scene: Scene) void {
    const player = scene.player;
    const act = if (player.mode == .attack) own_fight.act_of(player.move) else null;
    const holds = act == .sweeps or act == .tears;
    if (!holds) return self.lets_go();
    const top = self.stand.stands.top();
    const him = feet_of(player);
    const rises = act == .tears and player.mode_ticks >= own_fight.tears_from;
    const way = self.stand.stands.way * deg;
    for (&self.hooked) |*slot| {
        const own = if (slot.*) |*hooked| hooked else continue;
        const i = own.mob;
        const to: [2]f64 = if (rises)
            .{ self.stand.foot[0] + top[0], self.stand.foot[1] + top[2] * 0.5 }
        else
            .{ him[0] + trig.cos(way) * own.far, him[1] + trig.sin(way) * own.far * 0.5 };
        own.lifted = if (rises) @floatCast(@max(1, -top[1] - top[2] * 0.5)) else 2;
        const goal = narrow(to) + scene.mobs.middle(i) - scene.mobs.feet(i);
        const pull = fixed.sub(9);
        if (!foe.keeps(scene, i, goal, pull, &own.strays, 12)) slot.* = null;
    }
}

const tears_until = 32;

// up with it, and every fire that lies there goes up as well
fn tears(self: *Candelabra, context: Context, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = gain_of(player);
    if (tick == 0) {
        const own = &player.zombie.candelabra;
        own.tears_big = own.lies == .ground;
    }
    if (tick == own_fight.tears_from) self.shorter(own_fight.cost);
    if (tick >= own_fight.tears_from and tick < tears_until) self.stand.flare = 1.4;
    if (tick == own_fight.goes_up_at) {
        const hot = self.heat();
        const harm = own_fight.tear_damage(gain, hot);
        for (&self.hooked) |*slot| if (slot.*) |hooked| self.met.set(hooked.mob);
        const how: Struck = .{ .harm = harm, .weight = .heavy, .poise = 4, .speed = 1.6 };
        const on_big = player.zombie.candelabra.tears_big;
        for (0..scene.mobs.n) |i| {
            if (on_big or self.met.isSet(i) or !scene.mobs.alive(i)) continue;
            const its = fixed.to_float(scene.mobs.feet(i));
            const half = @as(f32, @floatFromInt(scene.mobs.row(i).base[2])) / 2;
            if (scene.mobs.aloft(i) or !self.fires.burns_at(its, half)) continue;
            self.met.set(i);
            self.throws_up(context, @intCast(i), how);
        }
        if (!on_big) self.fires.go_up(scene);
        self.strikes_in(context, .{
            .run = self,
            .player = player,
            .from = 0,
            .far = lampstand.high[gain] + 14,
            .wide = 18,
        }, how);
        scene.juice.shake = @max(scene.juice.shake, 5 + @as(u8, gain));
        self.under = null;
    }
    if (tick == tears_until) self.throws_back(context);
    if (tick == own_fight.torn_up_at) self.thuds(scene, self.stand.foot, 2);
}

// thrown up by the fire he stood in
fn throws_up(self: *Candelabra, context: Context, i: u8, how: Struck) void {
    const scene = context.scene;
    const its = fixed.to_float(scene.mobs.feet(i));
    const side: f64 = if (its[0] > feet_of(scene.player)[0]) 1 else -1;
    if (!self.strikes(context, i, how) or !scene.mobs.alive(i)) return;
    self.tosses.fling(context, i, .{
        .way = narrow(.{ side, 0 }),
        .px = 22,
        .up = 20,
        .ticks = 28,
        .lies = 20,
    });
}

// whom it had fly over him, off the wax
fn throws_back(self: *Candelabra, context: Context) void {
    const scene = context.scene;
    const way = way_of(scene.player);
    for (&self.hooked) |*slot| {
        const own = slot.* orelse continue;
        slot.* = null;
        if (!scene.mobs.alive(own.mob)) continue;
        const harm = own_fight.tear_damage(gain_of(scene.player), self.heat());
        self.tosses.fling(context, own.mob, .{
            .way = narrow(.{ -way[0], -way[1] }),
            .px = 74,
            .from = @min(own.lifted, 40),
            .up = 8,
            .ticks = 30,
            .lies = 36,
            .harm = Knocks.slam_harm(harm),
            .turns = .quick,
            .rolls = true,
        });
    }
}

// those it threw land: that is the blow for whom it had in its wax
fn come_down(self: *Candelabra, context: Context) void {
    const scene = context.scene;
    var landed = self.tosses.step(scene).iterator(.{});
    while (landed.next()) |i| {
        const at = scene.mobs.feet(i);
        const gain = gain_of(scene.player);
        const harm = own_fight.tear_damage(gain, 0) / 2;
        _ = fight_hit.hit_mob(scene, i, .flown, harm, 2, at, null);
        CandelabraDin.drips(scene, fixed.to_float(at));
        scene.parts.burst(.dust, at, 1, 5, 1.2, 0.4);
        fight_hit.hit_objects(scene, fixed.box_about(at, .{ 20, 12 }), .light);
    }
}

// he pushes on, a row of fires runs ahead of it: one, two, three beside each other
fn pushes(self: *Candelabra, context: Context, tick: u32) void {
    if (tick < own_fight.push_first) return;
    if ((tick - own_fight.push_first) % own_fight.push_every != 0) return;
    const scene = context.scene;
    const player = scene.player;
    if (self.out) return;
    const level = self.stand.stands.level;
    const way = way_of(player);
    const him = feet_of(player);
    const foot = self.stand.foot;
    const across = way[0] != 0;
    const rows: []const f64 = switch (level) {
        0, 1 => &.{0},
        2 => &.{ -6, 6 },
        3 => &.{ -10, 0, 10 },
    };
    const claw = lampstand.claw[level - 1];
    for (rows) |aside| {
        const x = foot[0] + way[0] * (claw + 8) + way[1] * aside * 1.2;
        const y = if (across) him[1] + 2 + aside else foot[1] + way[1] * 7;
        for (0..6) |nth| {
            const i: f64 = @floatFromInt(nth);
            const down: f64 = if (across) 1 else 0.5;
            const life = 60 + 4 * @as(u16, level) + 6 * @as(u16, @intCast(nth % 3));
            self.fires.lights(scene, .{
                .at = .{
                    x + way[0] * 13 * i + scene.parts.range(-3, 3),
                    y + way[1] * 8 * i + scene.parts.range(-3.4, 3.4) * down,
                },
                .radius = scene.parts.range(3.5, 6.5),
                .flames = if (nth % 3 == 1) 2 else 1,
                .level = level,
                .life = life,
                .waits = @intCast(6 * nth),
                .runs = true,
            });
        }
    }
    self.shorter(own_fight.push_cost);
    self.stand.flare = 0.5;
    CandelabraDin.runs(scene);
}

// down on them whole, all the heat at once; what is left of it is dark
fn rams(self: *Candelabra, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = gain_of(player);
    const way = way_of(player);
    const was_lit = !self.out;
    const hot = if (was_lit) @max(0.25, self.stand.hot()) else 0;
    const high = lampstand.high[gain];
    const claw = lampstand.claw[gain];
    self.strikes_in(context, .{
        .run = self,
        .player = player,
        .far = claw + (high + 8) * 0.9945 + 8,
        .wide = 26,
    }, .{
        .harm = own_fight.ram_damage(gain, hot),
        .weight = if (hot > 0.5) .big else .heavy,
        .poise = 5,
        .way = way,
        .speed = 2.6,
        .lump = false,
    });
    const far = claw + high * 0.72;
    const him = feet_of(player);
    const at = [2]f64{
        self.stand.foot[0] + way[0] * far,
        if (way[0] != 0) him[1] else self.stand.foot[1] + way[1] * far * 0.5,
    };
    self.thuds(scene, at, @intFromFloat(5 + 4 * hot));
    if (!was_lit) return;
    const ground = [2]f32{ @floatCast(at[0]), @floatCast(at[1] + 1) };
    if (hot > 0.5) self.bang = .{ .at = ground, .level = gain + 1 };
    scene.parts.burst(.ember_flake, narrow(at), 4, 14, 2, 2);
    self.sprays(scene, at, 4 + @as(usize, gain));
    self.fires.lights(scene, .{
        .at = .{ at[0], at[1] + 2 },
        .radius = 12 + 12 * hot + 2 * @as(f64, @floatFromInt(gain + 1)),
        .flames = @intFromFloat(@round(6 + 9 * hot) + @as(f64, @floatFromInt(gain + 1))),
        .level = gain + 1,
        .life = 108,
        .big = true,
    });
    self.out = true;
    self.stand.stands.left = 0.1;
    self.rests = 0;
}

// lumps fly off all round: at who stands near, else into the grass
fn sprays(self: *Candelabra, scene: Scene, at: [2]f64, count: usize) void {
    const stands = &self.stand.stands;
    const turned = stands.turned();
    const wicks = lampstand.spots(stands.level).len;
    const life = 92 + 28 * @as(u16, stands.level);
    const way = way_of(scene.player);
    // what stands so near has a lump: a foe burns, a thing breaks
    const ring: Arc = .{ .him = at, .at = 0, .half = 181, .reach = 50 };
    fight_hit.hit_objects_where(scene, .light, ring, Arc.meets);
    var near: [8]u8 = undefined;
    var found: usize = 0;
    for (0..scene.mobs.n) |i| {
        if (found == near.len or !scene.mobs.alive(i)) continue;
        const its = fixed.to_float(scene.mobs.feet(i));
        if (!ring.meets(its)) continue;
        near[found] = @intCast(i);
        found += 1;
    }
    // round and round, every other wick: no divide while it runs
    var wick: usize = 1;
    var prey: usize = 0;
    for (0..count) |_| {
        const from = self.wick_at(stands, &turned, wick);
        wick += 2;
        if (wick >= wicks) wick -= wicks;
        if (found > 0) {
            self.lumps.flings_at(scene, stands.level, from, near[prey], life);
            prey = if (prey + 1 < found) prey + 1 else 0;
            continue;
        }
        const on = 14 * scene.parts.range(0.8, 2.4);
        const aside = 14 * scene.parts.range(-0.6, 0.7);
        const goes: @Vector(2, f32) = .{ @floatCast(way[0]), @floatCast(way[1]) };
        self.lumps.flings(stands.level, from, .{
            from[0] + goes[0] * on + goes[1] * aside,
            from[1] + goes[1] * on * 0.5 + @abs(goes[0]) * aside,
        }, life);
    }
}

// the wax comes back over the grass, up its legs; whom it comes from is drawn along
fn draws(self: *Candelabra, scene: Scene, tick: u32) void {
    if (tick == 0) self.flow = self.flows(scene);
    const flow = if (self.flow) |*own| own else return;
    flow.ticks +|= 1;
    const starts = 12;
    const gone = @as(f64, @floatFromInt(flow.ticks -| starts)) /
        @as(f64, @floatFromInt(flow.takes - starts));
    const share = @min(1, gone);
    self.stand.stands.left = number.mix(flow.left, 1, share * share * (3 - 2 * share));
    const foot = self.stand.foot;
    for (flow.mobs[0..flow.count], flow.from[0..flow.count]) |*slot, *from| {
        const i = slot.* orelse continue;
        if (!scene.mobs.alive(i)) {
            slot.* = null;
            continue;
        }
        scene.mobs.grab(i, scene.player.feet_middle(), 6);
        const its = fixed.to_float(scene.mobs.feet(i));
        from.* = .{ its[0], its[1] + 1 };
        const off = [2]f64{ foot[0] - its[0], foot[1] - its[1] };
        const long = trig.hypot(off[0], off[1]);
        if (long <= 24) continue;
        const px: f64 = if (foe.light(scene.mobs, i)) 0.4 else 0.1;
        scene.mobs.move(i, narrow(.{ off[0] / long * px, off[1] / long * px }), scene.solid);
    }
}

fn flows(self: *Candelabra, scene: Scene) Flow {
    const gain = gain_of(scene.player);
    const left = self.stand.stands.left;
    const whole: f64 = @floatFromInt(own_fight.draw_ticks[gain]);
    const least = 36;
    var out: Flow = .{ .left = left, .takes = @intFromFloat(@max(least, whole * (1 - left))) };
    for (0..scene.mobs.n) |i| {
        if (out.count >= own_fight.draws_most[gain]) break;
        if (!scene.mobs.alive(i) or foe.slips(scene.mobs, i)) continue;
        const its = fixed.to_float(scene.mobs.feet(i));
        const off = [2]f64{ its[0] - self.stand.foot[0], (its[1] - self.stand.foot[1]) * 2 };
        if (trig.hypot(off[0], off[1]) > own_fight.draws_near[gain]) continue;
        out.mobs[out.count] = @intCast(i);
        out.from[out.count] = its;
        out.count += 1;
    }
    const turned: f64 = @floatFromInt(scene.tick % 30);
    for (0..6) |nth| {
        const i: f64 = @floatFromInt(nth);
        const angle = i * 2.4 + turned;
        out.from[out.count] = .{
            @floatCast(self.stand.foot[0] + trig.cos(angle) * (30 + 6 * i)),
            @floatCast(self.stand.foot[1] + 2 + trig.sin(angle) * (11 + 2 * i)),
        };
        out.count += 1;
    }
    return out;
}

// it is lit again: those whose wax it was are thrown off
fn lights_up(self: *Candelabra, context: Context) void {
    const scene = context.scene;
    const flow = self.flow orelse return;
    self.flow = null;
    self.out = false;
    self.stand.flare = 1.4;
    const drawn = self.stand.stands.left - flow.left;
    const gain = gain_of(scene.player);
    const harm = own_fight.lit_damage(gain, drawn);
    CandelabraDin.is_lit(scene);
    const top = self.stand.stands.top();
    const up: f32 = @floatCast(-top[1]);
    scene.parts.burst(.ember_flake, narrow(self.stand.foot), up, 8, 1.4, 1.4);
    scene.juice.shake = @max(scene.juice.shake, 3);
    fight_hit.hit_objects_where(scene, .light, Arc{
        .him = self.stand.foot,
        .at = 0,
        .half = 181,
        .reach = own_fight.draws_near[gain],
    }, Arc.meets);
    for (flow.mobs[0..flow.count]) |slot| {
        const i = slot orelse continue;
        if (!scene.mobs.alive(i)) continue;
        const its = fixed.to_float(scene.mobs.feet(i));
        _ = self.strikes(context, i, .{
            .harm = harm,
            .way = .{ its[0] - self.stand.foot[0], its[1] - self.stand.foot[1] },
            .speed = 1.8,
        });
    }
}

// cut short by a dash or a blow, or over
fn ended(self: *Candelabra, scene: Scene, move: combat.Move) void {
    const player = scene.player;
    const act = own_fight.act_of(move) orelse return;
    if (act == .pushes) CandelabraDin.stops(scene);
    const next = if (player.mode == .attack) own_fight.act_of(player.move) else null;
    if (act == .draws and next != .lights_up) self.flow = null;
    const lay_on_big = act == .fells_big or act == .grinds;
    if (lay_on_big and next != .grinds and next != .tears) self.under = null;
    if (act == .fells and self.wheel != null) {
        // it is on its trunk again at once: nobody is there to hold its chain
        self.wheel = null;
        self.stand.traces = 0;
    }
}

// left alone it draws its own wax up again
fn grows(self: *Candelabra, player: *const Player) void {
    if (player.mode == .attack) return;
    self.rests +|= 1;
    if (self.rests < own_fight.grows_after) return;
    const left = &self.stand.stands.left;
    left.* = @min(1, left.* + 1.0 / @as(f64, own_fight.grows_in));
    const catches_from = 0.6;
    if (self.out and left.* > catches_from) {
        self.out = false;
        self.stand.flare = 1;
    }
}

// what it does by itself: wax drips, sparks fly off its short candles, smoke off its dead ones
fn breathes(self: *Candelabra, scene: Scene) void {
    const stands = &self.stand.stands;
    if (scene.tick % 10 != 3 or scene.player.zombie.borne) return;
    const turned = stands.turned();
    const nth: usize = @intCast(scene.tick / 10 % 40);
    const at = self.wick_at(stands, &turned, nth % lampstand.spots(stands.level).len);
    const ground = fixed.from_floats(.{ at[0], at[1] });
    if (self.out) {
        if (nth % 4 == 0) scene.parts.burst(.gloom, ground, at[2] + 2, 1, 0.3, 0.6);
        return;
    }
    if (self.stand.hot() > 0.4) scene.parts.burst(.ember_flake, ground, at[2] + 6, 1, 0.5, 0.8);
    if (nth % 5 == 0) scene.parts.burst(.honey, ground, @max(1, at[2] - 3), 1, 0.2, 0);
}

fn tells(self: *const Candelabra, scene: Scene) void {
    const player = scene.player;
    const own = &player.zombie.candelabra;
    own.whole = self.stand.stands.left >= 1;
    own.big_ahead = self.big_ahead(scene) != null;
    own.lies = lies_now(player);
}

// what the next light goes on from
fn lies_now(player: *const Player) ZombieCandelabra.Lies {
    if (player.mode != .attack) return .upright;
    const act = own_fight.act_of(player.move) orelse return .upright;
    const from = own_fight.hauls_from(act, gain_of(player)) orelse return .upright;
    const ticks = player.mode_ticks;
    if (ticks >= from + own_fight.lies_on) return .upright;
    return switch (act) {
        .fells => if (ticks >= own_fight.falls_at) .felled else .upright,
        .sweeps => if (ticks >= own_fight.swept_at) .swept else .upright,
        .fells_big => if (ticks >= own_fight.falls_on_big_at) .on_big else .upright,
        .grinds => if (ticks >= own_fight.grinds_at) .ground else .upright,
        .tears, .pushes, .rams, .draws, .lights_up => .upright,
    };
}

fn hook_of(self: *const Candelabra, i: usize) ?*const Hooked {
    for (&self.hooked) |*slot| if (slot.*) |*own| if (own.mob == i) return own;
    return null;
}

/// px mob i is off the ground: caught in its wax, or thrown by it
pub fn height(self: *const Candelabra, i: usize, tick: u32) f32 {
    if (!self.awake) return 0;
    if (self.hook_of(i)) |own| return own.lifted;
    return self.tosses.height(i, tick);
}

test {
    _ = Stand;
    _ = Blazes;
    _ = Lumps;
    _ = Hoop;
    _ = CandelabraDin;
    _ = @import("test_candelabra.zig");
    _ = @import("test_candelabra_heard.zig");
}
