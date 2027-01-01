//! The Load in the run: what lies on the shovel, what of it flies and whom it meets, the hill

const Shovel = @This();

// it was in his hands since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
load: Load = .{},
/// the one that stands, and the one before it on its way back into the ground
hills: [2]Hill = @splat(.{}),
next_hill: u1 = 0,
/// who this blow, round or burst has met
met: Mobs.Set = .empty,
met_dummy: bool = false,
/// rounds it has gone round him
rounds: u8 = 0,
cuts: [cuts_most]Cut = @splat(.{}),
next_cut: u8 = 0,
spouts: [spouts_most]Spout = @splat(.{}),
next_spout: u8 = 0,
lifts: Lifts = .{},
din: ShovelDin = .{},

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const quick = @import("engine:quick.zig");
const form_pack = @import("form_pack");
const foe = @import("foe.zig");
const fresh = @import("fresh.zig");
const Beat = @import("Beat.zig");
const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");
const Knocks = @import("Knocks.zig");
const Lifts = @import("Lifts.zig");
const ShovelDin = @import("Shovel/Din.zig");
pub const Load = @import("Shovel/Load.zig");
pub const Hill = @import("Shovel/Hill.zig");
const Player = @import("../../Player.zig");
const Scene = @import("../Scene.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Mound = @import("../../entity/Mound.zig");
const Dummy = @import("../../entity/Dummy.zig");
const combat = @import("../../fight/combat.zig");
const driven = @import("../../fight/form/zombie/driven.zig");
const fight_form_zombie_shovel = @import("../../fight/form/zombie/shovel.zig");
const zombie_spade_places = @import("../../art/form/zombie/spade_places.zig");
const player_form_zombie_shovel = @import("../../player/form/zombie/shovel.zig");
const zombie_pack = @import("../../art/form/zombie/pack.zig");
const fight_hit = @import("../fight/hit.zig");
const world_grid = @import("../../world/grid.zig");
const world_ground = @import("../../world/ground.zig");
const game_overworld = @import("../../overworld.zig");

const Fx = Load.Fx;
const heap_most = fight_form_zombie_shovel.heap_most;
pub const cuts_most = 6;
pub const spouts_most = 8;

/// where the blade cut the turf
pub const Cut = struct {
    level: u2 = 1,
    facing: form_pack.Facing = .right,
    flip: bool = false,
    at: [2]i16 = .{ 0, 0 },
    age: u16 = gone,

    const gone = std.math.maxInt(u16);

    /// null: it is healed
    pub fn at_frame(self: *const Cut) ?*const zombie_pack.Tables.Frame {
        if (self.age >= Fx.ticks(.gash, self.level, self.facing)) return null;
        const strip = Fx.strip(.gash, self.level, self.facing);
        const at = zombie_pack.Tables.frame_at(strip, self.age);
        return &zombie_pack.Tables.frames[strip.first + at];
    }
};

/// the ground goes up where the blade comes out of it
const Spout = struct {
    move: Fx.Move = .spout1,
    level: u2 = 1,
    at: [2]i16 = .{ 0, 0 },
    age: u16 = gone,

    const gone = std.math.maxInt(u16);

    pub fn at_frame(self: *const Spout) ?*const zombie_pack.Tables.Frame {
        if (self.age >= Fx.ticks(self.move, self.level, .right)) return null;
        const strip = Fx.strip(self.move, self.level, .right);
        const at = zombie_pack.Tables.frame_at(strip, self.age);
        return &zombie_pack.Tables.frames[strip.first + at];
    }
};

pub fn reset(self: *Shovel, context: Context) void {
    if (self.awake) fresh.put(self);
    context.scene.player.zombie.heap = 0;
    context.scene.shots.mound = null;
}

/// the blade itself, on its own ticks
pub fn blade(_: *Shovel, context: Context, box: ?[4]i32) ?[4]i32 {
    const player = context.scene.player;
    if (context.held != .shovel or player.mode != .attack) return box;
    if (!fight_form_zombie_shovel.strikes(player.move, player.mode_ticks)) return null;
    const far = fight_form_zombie_shovel.reach(gain_of(player));
    return driven.box_of(fixed.px(player.feet_middle()), player.dir, far);
}

/// a scoop strikes with what lies on it
pub fn bite(self: *const Shovel, context: Context, base: u16, _: ?usize, _: @Vector(2, i32)) Bite {
    const player = context.scene.player;
    if (!is_scoop(player)) return .{ .damage = base, .quiet = true };
    const damage = fight_form_zombie_shovel.scoop_damage(gain_of(player), player.zombie.heap);
    return .{ .damage = damage, .sound = self.din.hit_id(context.scene) };
}

/// over what each foe put for the same sound
pub fn landed(self: *Shovel, context: Context, _: [4]i32) void {
    self.din.met(context.scene);
}

fn is_scoop(player: *const Player) bool {
    return player.move == .light1;
}

pub fn cut(self: *Shovel, context: Context, blow: Blow) void {
    const scene = context.scene;
    if (blow.went_in) self.din.cuts(scene);
    if (!blow.went_in or !scene.mobs.alive(blow.mob)) return;
    const heap = scene.player.zombie.heap;
    if (!is_scoop(scene.player) or !foe.light(scene.mobs, blow.mob)) return;
    self.lifts.up(blow.mob, @truncate(scene.tick), 5 + 4 * @as(f32, @floatFromInt(heap)), 26);
}

pub fn step(self: *Shovel, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .zombie and context.held == .shovel;
    if (!self.awake and !his) return;
    self.awake = true;
    for (&self.cuts) |*one| one.age +|= 1;
    for (&self.spouts) |*one| one.age +|= 1;
    self.load.step(scene);
    for (&self.hills) |*hill| hill.step();
    const standing = for (&self.hills) |*hill| {
        if (hill.mound() != null) break hill;
    } else null;
    scene.shots.mound = if (standing) |hill| hill.mound() else null;
    if (standing) |hill| if (scene.shots.met_mound) ShovelDin.blocks(scene, hill);
    scene.shots.met_mound = false;
    for (&self.hills) |*hill| if (hill.live()) self.hill_acts(context, hill);
    if (his) breathes(scene);
    const news = self.beat.step(player, his);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(context, span.move, @intCast(tick));
        ShovelDin.moves(scene, span.move, @intCast(tick));
    };
}

// the shovel's level less one: a player's own gain is that of his last blow, with any weapon
fn gain_of(player: *const Player) u2 {
    return player_form_zombie_shovel.level_of(player) - 1;
}

fn splat(value: i32) @Vector(2, i32) {
    return @splat(value);
}

fn acts(self: *Shovel, context: Context, move: combat.Move, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    if (tick == 0) {
        self.met = .empty;
        self.met_dummy = false;
    }
    switch (fight_form_zombie_shovel.act_of(move) orelse return) {
        .scoops => {
            if (tick == fight_form_zombie_shovel.digs_at) self.digs(scene);
            if (tick == fight_form_zombie_shovel.lifts_at) self.comes_out(scene);
        },
        .hails => self.hails(scene, tick),
        .stops => {},
        .flings => if (tick == fight_form_zombie_shovel.flings_at) self.flings(scene),
        .whirls => self.whirls(context, tick),
        .drives => {
            if (tick == 0) self.lets_fall(scene);
            if (tick == fight_form_zombie_shovel.drives_at) {
                player.zombie.heap = 0;
                thuds(scene, 5);
            }
        },
    }
}

// the blade goes in, and what the ground gives lies on it as it comes up
fn digs(self: *Shovel, scene: Scene) void {
    const player = scene.player;
    const at = point_of(player);
    const ground = fixed.px(at);
    player.zombie.heap = @min(heap_most, player.zombie.heap +| 1);
    player.zombie.heap_bare = is_bare(ground);
    thuds(scene, 1 + @as(u8, player.zombie.heap));
    // wood does not tear, water closes
    if (surface_at(ground) == .wood or scene.wetness.is_water(ground)) return;
    self.cuts[self.next_cut] = .{
        .level = player_form_zombie_shovel.level_of(player),
        .facing = switch (player.dir) {
            .right, .left => .right,
            .down => .down,
            .up => .up,
        },
        .flip = player.dir == .left,
        .at = .{ @intCast(ground[0]), @intCast(ground[1]) },
        .age = 0,
    };
    self.next_cut = (self.next_cut + 1) % cuts_most;
}

fn surface_at(ground: @Vector(2, i32)) world_ground.Surface {
    return game_overworld.grids.surface[game_overworld.tile_index(ground)];
}

fn is_bare(ground: @Vector(2, i32)) bool {
    return surface_at(ground) != .grass;
}

fn comes_out(self: *Shovel, scene: Scene) void {
    const player = scene.player;
    const spouts = [heap_most]Fx.Move{ .spout1, .spout2, .spout3 };
    const at = point_of(player);
    self.spouts_up(player, spouts[@max(1, player.zombie.heap) - 1], at);
    scene.parts.burst(.clod, at, 4, 3 + 2 * @as(usize, player.zombie.heap), 1.1, 1);
}

fn spouts_up(self: *Shovel, player: *const Player, move: Fx.Move, at: @Vector(2, i32)) void {
    const ground = fixed.px(at);
    self.spouts[self.next_spout] = .{
        .move = move,
        .level = player_form_zombie_shovel.level_of(player),
        .at = .{ @intCast(ground[0]), @intCast(ground[1]) },
        .age = 0,
    };
    self.next_spout = (self.next_spout + 1) % spouts_most;
}

/// the ground under the blade's point
fn point_of(player: *const Player) @Vector(2, i32) {
    const held = player_form_zombie_shovel.held(player);
    const place = held.blade();
    const point = zombie_spade_places.of_tenths(place.point);
    const high = @as(f32, @floatFromInt(place.high)) / 10;
    const side: f32 = if (held.flip) -1 else 1;
    const off: [2]f32 = .{ side * @as(f32, @floatCast(point[0])), @floatCast(point[1]) };
    return player.feet_middle() + fixed.from_floats(.{ off[0], off[1] + high });
}

const Throw = struct {
    count: usize,
    /// degrees from the way he looks, and from the first to the last
    at: f32 = 0,
    spread: f32,
    /// px a tick ahead, and up
    speed: f32,
    up: f32,
    order: usize = 0,
};

// so many things of the load off the blade
fn tosses(self: *Shovel, scene: Scene, throw: Throw) void {
    const player = scene.player;
    const level = player_form_zombie_shovel.level_of(player);
    const heap: u2 = @max(1, player.zombie.heap);
    const held = player_form_zombie_shovel.held(player);
    const place = held.blade();
    const middle = (zombie_spade_places.of_tenths(
        place.socket,
    )[0] + zombie_spade_places.of_tenths(place.point)[0]) / 2;
    const side: f32 = if (held.flip) -1 else 1;
    const feet = fixed.to_float(player.feet_middle());
    const way: [2]f32 = @as(@Vector(2, f32), @floatFromInt(player.dir.way()));
    const ahead: f32 = if (way[1] != 0) 14 * way[1] else 0;
    for (0..throw.count) |nth| {
        const kind = Load.what(heap, level, nth + throw.order);
        const share = if (throw.count > 1)
            float(nth) / float(throw.count - 1) - 0.5
        else
            0;
        const angle = (throw.at + share * throw.spread) * std.math.pi / 180;
        const shaken = 1 + 0.25 * Load.shaken(scene.tick, nth, 3);
        const heavy: f32 = if (kind == .skull) 1.15 else 1;
        const speed = throw.speed * shaken * heavy;
        const along = quick.cos(angle) * speed;
        const across = quick.sin(angle) * speed;
        // what is as far down the ground looks nearer
        const short = 0.62;
        self.load.add(.{
            .kind = kind,
            .level = level,
            .bare = player.zombie.heap_bare,
            .at = .{
                feet[0] + side * @as(f32, @floatCast(middle)),
                feet[1] + 1 + ahead,
                8 + 2 * float(nth % 3),
            },
            .way = .{
                way[0] * along - way[1] * across,
                (way[1] * along + way[0] * across) * short,
                throw.up * (0.9 + 0.3 * Load.shaken(scene.tick, nth, 5)),
            },
            .weighs = 0.075,
            .harm = Load.harm_of(kind),
        });
    }
}

fn float(value: usize) f32 {
    return @floatFromInt(value);
}

// light held: a shovelful a round, over and over
fn hails(self: *Shovel, scene: Scene, tick: u32) void {
    const round = fight_form_zombie_shovel.ticks_of(.hail);
    const at = tick % round;
    if (at == fight_form_zombie_shovel.hail_digs_at) {
        const nth = tick / round;
        if (nth % 2 == 1 or scene.player.zombie.heap == 0) {
            scene.player.zombie.heap = @min(heap_most, scene.player.zombie.heap +| 1);
        }
        scene.player.zombie.heap_bare = is_bare(fixed.px(point_of(scene.player)));
        scene.parts.burst(.clod, point_of(scene.player), 1, 3, 0.9, 0.8);
    }
    if (at != fight_form_zombie_shovel.tosses_at) return;
    const gain = gain_of(scene.player);
    const nth = tick / round;
    self.load.begins(1);
    self.tosses(scene, .{
        .count = 2 + @as(usize, gain),
        .at = ([_]f32{ -8, 9, 0 })[nth % 3],
        .spread = 22 + 6 * float(gain),
        .speed = 1.75 + 0.15 * float(gain),
        .up = 0.95,
        .order = nth % 4 * 2 + 1,
    });
    self.spouts_up(scene.player, .spout1, point_of(scene.player));
}

// all of it in a fan, then the blade is empty
fn flings(self: *Shovel, scene: Scene) void {
    const player = scene.player;
    const gain = float(gain_of(player));
    const heap = @as(usize, @max(1, player.zombie.heap));
    self.load.begins(heap_most);
    self.tosses(scene, .{
        .count = 4 + 2 * heap + gain_of(player),
        .spread = 82 + 8 * gain,
        .speed = 2.4 + 0.2 * float(heap),
        .up = 0.75,
    });
    self.tosses(scene, .{
        .count = heap + 1 + gain_of(player),
        .spread = 60 + 10 * gain,
        .speed = 1.7,
        .up = 1.15,
        .order = 3,
    });
    player.zombie.heap = 0;
    thuds(scene, 3 + @as(u8, @intCast(heap)));
}

/// px from him what goes round him is
fn ring_of(gain: u2) f32 {
    return 34 + 3 * float(gain);
}

/// a thing of what goes round him, px off his feet and off the ground
pub const Carried = struct { kind: Fx.Move, at: [2]f32, up: f32, quarter: u8 };

/// how much goes round him on that tick of the whirl
pub fn carried_count(ticks: u32, gain: u2) usize {
    const gone = @min(fight_form_zombie_shovel.gone_round(ticks), ring_full(gain));
    return @intCast(gone * (5 + @as(u32, gain)) / fight_form_zombie_shovel.places);
}
fn ring_full(gain: u2) u32 {
    return fight_form_zombie_shovel.places * (@as(u32, fight_form_zombie_shovel.stages[gain]) + 1);
}
pub const carried_most = 28;

pub fn carried(player: *const Player, nth: usize, tick: u32) Carried {
    const gain = gain_of(player);
    const heap: u2 = @intCast(
        @min(heap_most, 1 + fight_form_zombie_shovel.rounds(player.mode_ticks)),
    );
    const place = fight_form_zombie_shovel.place(player.dir, player.mode_ticks);
    const n = float(nth);
    const angle = 10 * float(place) * std.math.pi / 180 + 0.34 + n * 0.37;
    const far = ring_of(gain) + 3 * quick.sin(n * 2.1) + 2 * float(nth / 9);
    return .{
        .kind = Load.what(heap, gain + 1, nth % 7 + @intFromBool(nth % 5 == 0)),
        .at = .{ quick.cos(angle) * far, 1 + quick.sin(angle) * far * 0.55 },
        .up = 7 + 3 * quick.sin(n * 1.7 + @as(f32, @floatFromInt(tick % 4096)) * 0.1),
        .quarter = @intCast((tick / 6 + nth) % 4),
    };
}

// round he goes: whom the blade passes is struck once a round, the more the more goes round
fn whirls(self: *Shovel, context: Context, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = gain_of(player);
    const round = fight_form_zombie_shovel.rounds(tick);
    // the ground has to have the last one back before the next
    if (tick == 0) for (&self.hills) |*hill| {
        if (hill.sinks()) ShovelDin.sinks(scene, hill);
    };
    if (tick == 0 or round != self.rounds) {
        self.rounds = @intCast(@min(round, std.math.maxInt(u8)));
        self.met = .empty;
        self.met_dummy = false;
        if (tick > 0 and round <= fight_form_zombie_shovel.stages[gain]) {
            scene.juice.shake = @max(scene.juice.shake, 2);
        }
    }
    if (tick < fight_form_zombie_shovel.winds) return;
    player.zombie.heap = @intCast(@min(heap_most, 1 + round));
    const at = point_of(player);
    player.zombie.heap_bare = is_bare(fixed.px(player.feet_middle()));
    if (tick % 6 == 0) scene.parts.burst(.clod, at, 2, 2, 1, 0.8);
    const place = fight_form_zombie_shovel.place(player.dir, tick);
    const angle = 10 * float(place) * std.math.pi / 180;
    const damage = fight_form_zombie_shovel.whirl_damage(gain, self.rounds);
    self.sweeps(context, .{ quick.cos(angle), quick.sin(angle) }, damage);
}

fn sweeps(self: *Shovel, context: Context, way: [2]f32, damage: u16) void {
    const scene = context.scene;
    const mobs = scene.mobs;
    const from = scene.player.feet_middle();
    const far = ring_of(gain_of(scene.player)) + 8;
    if (!self.met_dummy) {
        const dummy = fixed.middle(Dummy.body(game_overworld.built.dummy));
        if (is_swept(dummy - from, way, far)) {
            self.met_dummy = true;
            fight_hit.hit_dummy(scene, if (dummy[0] < from[0]) -1 else 1, damage, .light);
        }
    }
    const round: Swept = .{ .from = from, .way = way, .far = far };
    fight_hit.hit_objects_where(scene, .light, round, Swept.meets);
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.aloft(i) or self.met.isSet(i)) continue;
        const off = mobs.feet(i) - from;
        if (!is_swept(off, way, far + @as(f32, @floatFromInt(mobs.row(i).base[2])) / 2)) continue;
        self.met.set(i);
        if (!fight_hit.hit_mob(scene, i, .light, damage, 1, from, null)) continue;
        self.din.sweeps(scene);
        if (!mobs.alive(i) or !foe.light(mobs, i)) continue;
        const out = fixed.unit_or(off, .{ fixed.one, 0 });
        context.knocks.hurl(scene, i, out, fixed.sub(1.6), Knocks.slam_harm(damage));
        self.lifts.up(i, @truncate(scene.tick), 8, 24);
    }
}

const Swept = struct {
    from: @Vector(2, i32),
    way: [2]f32,
    far: f32,

    fn meets(self: Swept, ground: [2]f32) bool {
        return is_swept(fixed.from_floats(ground) - self.from, self.way, self.far);
    }
};

// within `far` px of him, about where the blade points: it goes three places a frame
fn is_swept(off: @Vector(2, i32), way: [2]f32, far: f32) bool {
    const seen = fixed.to_float(off);
    // the ground is seen from above at a slant
    const x = seen[0];
    const y = seen[1] / 0.55;
    const long = @sqrt(x * x + y * y);
    if (long > far) return false;
    const wide = 0.9;
    return long < 10 or x * way[0] + y * way[1] > wide * long;
}

// let go: what went round him flies up over him and into the ground ahead
fn lets_fall(self: *Shovel, scene: Scene) void {
    const player = scene.player;
    const gain = gain_of(player);
    const ticks = player.niche.held_ticks;
    const stage = @max(1, fight_form_zombie_shovel.stage_of(ticks, gain));
    const to = spot_for(scene) orelse {
        self.load.begins(1);
        return;
    };
    self.hills[self.next_hill] = .{
        .at = .{ @intCast(fixed.px(to)[0]), @intCast(fixed.px(to)[1]) },
        .level = gain + 1,
        .stage = stage,
        .age = 0,
    };
    self.next_hill +%= 1;
    const count = @max(6, carried_count(ticks, gain));
    const goal = fixed.to_float(to);
    const feet = fixed.to_float(player.feet_middle());
    const place = fight_form_zombie_shovel.behind(player.dir);
    self.load.begins(1);
    for (0..@min(count, carried_most)) |nth| {
        const n = float(nth);
        const angle = 10 * float(place) * std.math.pi / 180 + 0.34 + n * 0.37;
        const far = ring_of(gain);
        const start = [3]f32{
            feet[0] + quick.cos(angle) * far,
            feet[1] + quick.sin(angle) * far * 0.5,
            8,
        };
        // they come down one after the other
        const flight = 22 + 20 * n / float(count);
        const weighs = 0.16;
        const aside = [2]f32{
            4 * Load.shaken(scene.tick, nth, 7),
            3 * Load.shaken(scene.tick, nth, 8),
        };
        const kind = Load.what(heap_most, gain + 1, nth);
        self.load.add(.{
            .kind = kind,
            .level = gain + 1,
            .bare = player.zombie.heap_bare,
            .at = start,
            .way = .{
                (goal[0] + aside[0] - start[0]) / flight,
                (goal[1] + aside[1] - start[1]) / flight,
                (weighs * flight * flight / 2 - start[2]) / flight,
            },
            .weighs = weighs,
            .sinks = true,
        });
    }
}

// as far ahead of him as it may be, nearer where a wall, water or planks are; null: no room at all
fn spot_for(scene: Scene) ?@Vector(2, i32) {
    const player = scene.player;
    const gain = gain_of(player);
    const feet = player.feet_middle();
    const way = player.dir.way();
    const seen: i32 = if (way[1] != 0) 34 + 3 * @as(
        i32,
        gain,
    ) else fight_form_zombie_shovel.hill.ahead(gain);
    const nearest = 24;
    var far = seen;
    while (far >= nearest) : (far -= 5) {
        const at = feet + way * splat(far * fixed.one);
        const wide = fight_form_zombie_shovel.hill.wide[gain] * 2 - 12;
        const foot = fixed.box_about(at, .{ wide, @divTrunc(wide * 3, 5) });
        if (world_grid.Tiles.first_solid_in(scene.solid, foot) != null) continue;
        if (scene.wetness.is_water(fixed.px(at)) or surface_at(fixed.px(at)) == .wood) continue;
        return at;
    }
    return null;
}

// what the hill does by itself
fn hill_acts(self: *Shovel, context: Context, hill: *Hill) void {
    const scene = context.scene;
    const at = hill.middle();
    const gain = hill.level - 1;
    if (hill.age > Hill.heaves_at and hill.age < Hill.bursts_at) {
        if (hill.age % 8 == 0) scene.parts.burst(.clod, at, 5, 3, 0.8, 0.9);
        scene.juice.shake = @max(scene.juice.shake, 1);
    }
    if (hill.age == Hill.bursts_at) self.bursts_out(scene, hill);
    ShovelDin.hill(scene, hill);
    const own = fight_form_zombie_shovel.hill;
    if (hill.age == Hill.throws_at) {
        self.met = .empty;
        const damage = fight_form_zombie_shovel.hill_damage(gain, hill.stage);
        self.throws(context, at, own.wide[gain] + own.throws, damage, 2.7 + 0.35 * float(gain));
    }
    if (hill.level == 2 and hill.age == Hill.boards_at) hill.shivers = 18;
    if (hill.level == 2 and hill.age == Hill.boards_land) {
        self.met = .empty;
        const damage = fight_form_zombie_shovel.boards_damage;
        self.throws(context, at, own.wide[gain] + own.boards_throw, damage, 2.7);
        scene.parts.ring(.dust, at, 1, 16, 0, 14, 1.2, 0.7, .ground);
        scene.juice.shake = @max(scene.juice.shake, 6);
    }
    if (hill.level == 3 and hill.age == Hill.skulls_at) hill.shivers = 24;
    if (hill.level == 3 and hill.age == Hill.skulls_out_at) self.skulls_out(scene, at);
    if (hill.mound()) |mound| keeps_out(scene, mound);
    // it never lies quite still: earth runs down it
    if (hill.age % 26 == 8) {
        const aside = Load.shaken(scene.tick, 0, 11) * @as(f32, @floatFromInt(own.wide[gain]));
        const spot = at + fixed.from_floats(
            .{ aside * 0.6, @as(f32, @floatFromInt(own.wide[gain])) * 0.45 },
        );
        if (hill.mound() != null) scene.parts.burst(.clod, spot, 7, 1, 0.3, 0.1);
    }
}

fn bursts_out(self: *Shovel, scene: Scene, hill: *const Hill) void {
    const gain = hill.level - 1;
    const own = fight_form_zombie_shovel.hill;
    const at = fixed.to_float(hill.middle());
    const high: f32 = @floatFromInt(own.high[gain]);
    scene.juice.shake = @max(scene.juice.shake, 8 + 2 * @as(u8, gain));
    scene.parts.burst(.clod, hill.middle(), high * 0.6, 14 + 6 * @as(usize, gain), 1.5, 1.6);
    scene.parts.burst(.dust, hill.middle(), 3, 12 + 4 * @as(usize, gain), 1.4, 0.4);
    self.load.begins(1);
    const bare = is_bare(.{ hill.at[0], hill.at[1] });
    const sods = 7 + 2 * @as(usize, gain);
    const kinds = [_]Fx.Move{ .sod0, .sod1, .clod2, .sod2 };
    for (0..sods) |nth| {
        const angle = float(
            nth,
        ) / float(sods) * std.math.tau + 0.3 * Load.shaken(scene.tick, nth, 13);
        const speed = 0.95 + 0.3 * Load.shaken(scene.tick, nth, 14) + 0.1 * float(gain);
        self.load.add(.{
            .kind = kinds[nth % kinds.len],
            .level = hill.level,
            .bare = bare,
            .at = .{ at[0] + quick.cos(angle) * 8, at[1] + quick.sin(angle) * 5, high * 0.8 },
            .way = .{
                quick.cos(angle) * speed,
                quick.sin(angle) * speed * 0.5,
                1.5 + 0.4 * Load.shaken(scene.tick, nth, 15) + 0.15 * float(gain),
            },
            .weighs = 0.085,
        });
    }
    const bones = 3 + @as(usize, gain);
    const hard = [_]Fx.Move{ .bone, .rib, .skull, .shin, .board };
    for (0..bones) |nth| {
        const angle = float(nth) / float(bones) * std.math.tau + 1;
        const kind = hard[if (gain > 1) nth else nth % 4];
        self.load.add(.{
            .kind = kind,
            .level = hill.level,
            .at = .{ at[0], at[1] + quick.sin(angle) * 4, high },
            .way = .{ quick.cos(angle) * 0.95, quick.sin(angle) * 0.5, 2 },
            .weighs = 0.085,
        });
    }
}

// away from its middle to every side, a big one a step
fn throws(
    self: *Shovel,
    context: Context,
    at: @Vector(2, i32),
    reach: i32,
    damage: u16,
    speed: f32,
) void {
    const scene = context.scene;
    const mobs = scene.mobs;
    fight_hit.hit_objects_near(scene, at, reach * fixed.one, .heavy);
    const dummy = Dummy.body(game_overworld.built.dummy);
    if (fixed.within(slant(fixed.middle(dummy) - at), .{ 0, 0 }, reach * fixed.one)) {
        fight_hit.hit_dummy(scene, if (fixed.middle(dummy)[0] < at[0]) -1 else 1, damage, .heavy);
    }
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.aloft(i)) continue;
        const off = mobs.feet(i) - at;
        const wide = @divTrunc(mobs.row(i).base[2], 2);
        if (!fixed.within(slant(off), .{ 0, 0 }, (reach + wide) * fixed.one)) continue;
        self.met.set(i);
        if (!fight_hit.hit_mob(scene, i, .heavy, damage, 4, at, null)) continue;
        if (!mobs.alive(i)) continue;
        const out = fixed.unit_or(off, .{ fixed.one, 0 });
        context.knocks.hurl(scene, i, out, fixed.from_float(speed), Knocks.slam_harm(damage));
        if (foe.light(mobs, i)) self.lifts.up(i, @truncate(scene.tick), 16, 30);
    }
}

// the ground is seen from above at a slant
fn slant(off: @Vector(2, i32)) @Vector(2, i32) {
    return .{ off[0], @divTrunc(off[1] * 5, 3) };
}

fn skulls_out(self: *Shovel, scene: Scene, middle: @Vector(2, i32)) void {
    const at = fixed.to_float(middle);
    const wide: f32 = @floatFromInt(fight_form_zombie_shovel.hill.wide[2]);
    const skulls = [_]Fx.Move{ .skulls1, .skulls2, .skulls3 };
    const count = 9;
    self.load.begins(2);
    for (0..count) |nth| {
        const angle = (float(nth) + 0.3 * Load.shaken(scene.tick, nth, 17)) / count * std.math.tau;
        const speed = 1.7 + 0.25 * Load.shaken(scene.tick, nth, 18);
        self.load.add(.{
            .kind = skulls[nth % skulls.len],
            .level = 3,
            .at = .{
                at[0] + quick.cos(angle) * wide * 0.8,
                at[1] + quick.sin(angle) * wide * 0.48,
                8 + 4 * Load.shaken(scene.tick, nth, 19),
            },
            .way = .{ quick.cos(angle) * speed, quick.sin(angle) * speed * 0.6, 1 },
            .weighs = 0.075,
            .harm = fight_form_zombie_shovel.skull_damage,
        });
    }
    scene.parts.burst(.clod, middle, 18, 20, 1.4, 1.2);
    scene.juice.shake = @max(scene.juice.shake, 6);
}

// neither they nor he get nearer than its foot
fn keeps_out(scene: Scene, mound: Mound) void {
    const mobs = scene.mobs;
    const pace = fixed.sub(3);
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.aloft(i)) continue;
        const at = mobs.feet(i);
        const wide = @divTrunc(mobs.row(i).base[2], 2);
        // who stands before it is seen before it
        const out = mound.way_out(at, wide, if (at[1] > mound.at[1]) 8 else 2) orelse continue;
        mobs.move(i, fixed.toward(at, out, pace) - at, scene.solid);
    }
    const player = scene.player;
    const at = player.feet_middle();
    const out = mound.way_out(at, 6, if (at[1] > mound.at[1]) 6 else 1) orelse return;
    // he falls against it, not over it
    if (player.mode == .roll) player.zombie.stopped = player.form == .zombie;
    player.move_by(fixed.toward(at, out, pace) - at, scene.solid);
}

fn thuds(scene: Scene, shake: u8) void {
    const at = point_of(scene.player);
    scene.parts.burst(.dust, at, 1, 4 + 2 * @as(usize, shake), 0.9, 0.4);
    scene.juice.shake = @max(scene.juice.shake, shake);
}

// crumbs off what lies on it, off the last one's blade always
fn breathes(scene: Scene) void {
    const player = scene.player;
    const every = 26;
    if (scene.tick % every != 0 or player.zombie.borne) return;
    if (player.zombie.heap == 0 and gain_of(player) < 2) return;
    const place = player_form_zombie_shovel.held(player).blade();
    const high = @as(f32, @floatFromInt(place.high)) / 10;
    scene.parts.emit(.clod, point_of(player), high, .{ 0, 0, 0 });
}

test {
    _ = Load;
    _ = Hill;
    _ = @import("test_shovel.zig");
    _ = @import("test_shovel_heard.zig");
}
