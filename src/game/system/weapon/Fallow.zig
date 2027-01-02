//! Fallow in play: what it rakes in and who treads on it, the row that stands and falls, poison

// kb/design/weapons.txt Fallow

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const tile_index = @import("../../overworld.zig").tile_index;
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Scene = @import("../Scene.zig");
const Mobs = @import("../../entity/Mobs.zig");
const entity_mob = @import("../../entity/mob.zig");
const Status = @import("../../entity/Status.zig");
const combat = @import("../../fight/combat.zig");
const fight_hit = @import("../fight/hit.zig");
const fight_weapon_fallow = @import("../../fight/weapon/fallow.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const fallowscythe = @import("../../art/weapon/fallowscythe.zig");
const fallow_beats = @import("../../art/weapon/fallow/beats.zig");
const wield = @import("../../player/wield.zig");
const system_fx_particle = @import("../fx/particle.zig");
const fallow_din = @import("Fallow/din.zig");
const Beat = @import("Beat.zig");
const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");
const foe = @import("foe.zig");
const fresh = @import("fresh.zig");

const Fallow = @This();

pub const film_ticks = 2;
const depth = fallowscythe.depth;

/// a cut stalk across the way, or at level 3 a teasel: px on the world, its middle
pub const Lying = struct {
    at: [2]f32 = .{ 0, 0 },
    /// which of its looks; it is gone in that order as the swath fades
    look: u8 = 0,
    level: u2 = 0,
    /// he looked up or down: it lies along the picture
    turned: bool = false,
    born: u32 = 0,
    until: u32 = 0,
    /// trodden on then: broken, at level 3 its head is taken along
    trodden: ?u32 = null,
    /// its head bursts then
    bursts: ?u32 = null,
};

/// a stalk of the heavy, standing till it falls
pub const Stalk = struct {
    at: [2]f32 = .{ 0, 0 },
    /// degrees on the ground it leans as it comes up, and falls
    way: f32 = 0,
    falls: f32 = 0,
    high: f32 = 0,
    roll: f32 = 0,
    level: u2 = 0,
    nth: u8 = 0,
    /// of the spin's round: at level 1 whole ears
    round: bool = false,
    born: u32 = 0,
    /// the clock as it starts to go over
    over: u32 = 0,
    until: u32 = 0,
};

/// a stretch of the blow's smear, as the blade went in a film frame
pub const Stretch = struct {
    at: [2]f32 = .{ 0, 0 },
    /// degrees on the ground
    from: f32 = 0,
    to: f32 = 0,
    far: f32 = 0,
    up: f32 = 0,
    level: u2 = 0,
    seed: u8 = 0,
    born: u32 = 0,
    /// film frames it lasts
    frames: u8 = 0,
};

/// a head that burst, px on the world
pub const Pop = struct { at: [2]f32 = .{ 0, 0 }, born: u32 = 0, until: u32 = 0 };

/// ground that died
pub const Patch = struct {
    at: [2]f32 = .{ 0, 0 },
    round: f32 = 0,
    born: u32 = 0,
    until: u32 = 0,
};

/// heads that cling to a foe, and when the next of them bursts
const Clings = struct {
    n: u8 = 0,
    until: u32 = 0,
    bursts: ?u32 = null,
    /// where it shed last
    shed: [2]f32 = .{ 0, 0 },
};

// the fall at level 3 runs on over the grass
const Front = struct {
    at: [2]f32,
    way: [2]f32,
    degrees: f32,
    gone: u8 = 0,
    next: u32,
    struck: Mobs.Set = .empty,
};

// a row, a round comes down then, on whoever stands in it; as it was let fall, whatever he holds
// and wherever he looks by then
const Comes = struct { at: u32, middle: [2]f32, round: bool, level: u2, dir: SheetStrip.Dir };

const lying_most = 64;
pub const standing_most = 64;
const smear_most = 24;
const pops_most = 12;
const dead_most = 24;

/// ticks since the game began; what lives longer says till when
clock: u32 = 1,
beat: Beat = .{},
lying: [lying_most]Lying = @splat(.{}),
standing: [standing_most]Stalk = @splat(.{}),
smear: [smear_most]Stretch = @splat(.{}),
pops: [pops_most]Pop = @splat(.{}),
dead: [dead_most]Patch = @splat(.{}),
clings: [entity_mob.max]Clings = @splat(.{}),
/// the tick a foe may pay for a stalk again
pays: [entity_mob.max]u32 = @splat(0),
// the next slot of each: the oldest gives way
next: struct { lying: u8 = 0, standing: u8 = 0, smear: u8 = 0, pop: u8 = 0, dead: u8 = 0 } = .{},
comes: ?Comes = null,
front: ?Front = null,
// the tick of his blow the stroke began on that was last let strike, and where the blade was
stroke: ?u32 = null,
softly: bool = false,
last_degrees: f64 = 0,
last_up: f64 = 0,
raked: u8 = 0,
// where he stood as the rake was set, px to the foe the teasels are laid up to
set: [2]f32 = .{ 0, 0 },
near: f32 = 0,
nth: u8 = 0,
// of the heavy held: 0 to 3
stage: u8 = 0,
// the clock a foe may be heard on the strips again
quiet: u32 = 0,
// the clock what lies may be heard to get up again
rose: u32 = 0,

// ticks a swath lies, and a foe is free of it after it paid
const lies = 340;
const pays_every = 18;
// it must lie before it can be trodden on
const settles = 12;
// ticks between two treads that are heard, however many follow him
const tread_gap = 4;
const rises_gap = 20;
const teasels_apart = 6;
// px ahead of where he stood the strip ends: he goes back farther
const strip_ends = -8;
// ticks it lies on broken, by level: a teasel without its head is soon gone
const trodden_lies = [3]u32{ lies, lies, 28 };
pub const most_heads = 5;
// ticks between two heads that burst, those a foe carries them at most
const burst_gap = 6;
const carried_ticks = 480;
const head_harm = 4;
// the row: ticks it goes over, px a tick the fall runs, harm where it comes down
pub const falls_ticks = 10;
const fall_speed = 4.5;
const row_harm = 15;
const round_harm = 20;
const front_harm = 10;
const front_steps = 6;
const front_px = 8;
const front_gap = 4;
// ticks what nobody lets fall stands, and what fell lies
const stands = 70;
const fallen_lies = 96;
pub const fades = 40;

/// what the running stroke meets; each anew
pub fn blade(self: *Fallow, context: Context, box: ?[4]i32) ?[4]i32 {
    if (context.held != .fallow) return box;
    const player = context.scene.player;
    const now = wield.scythed(player) orelse return box;
    if (player.move == .riposte) return box;
    if (!now.beat.out) {
        self.stroke = null;
        return null;
    }
    const began = player.mode_ticks - now.gone;
    if (self.stroke != began and now.beat.anew) {
        context.scene.swing.mobs = .empty;
        context.scene.swing.landed = false;
    }
    self.stroke = began;
    return box;
}

/// the long reap of the three is the heavy one
pub fn bite(_: *const Fallow, context: Context, base: u16, _: ?usize, _: @Vector(2, i32)) Bite {
    const now = wield.scythed(context.scene.player) orelse return .{ .damage = base };
    const long = now.beat.deed == .stands_beyond;
    return .{ .damage = if (long) base * 3 / 2 else base };
}

/// a cut landed on mob i: its poison spurts out, the killing cut's too, and a poison stack up to
/// the level (one more on a weak mob, none on an immune one); the hook takes a small one along
pub fn cut(self: *Fallow, context: Context, blow: Blow) void {
    if (!blow.went_in) return;
    const scene = context.scene;
    const i = blow.mob;
    const player = scene.player;
    if (wield.scythed(player)) |now| if (now.beat.deed == .stands_near or
        now.beat.deed == .stands_far)
    {
        self.softly = true;
    };
    poisons(scene, i, blow.from);
    if (!scene.mobs.alive(i)) self.pays[i] = 0;
    if (!scene.mobs.alive(i) or player.move != .light3) return;
    if (foe.light(scene.mobs, i)) {
        scene.mobs.pull(i, player.feet_middle(), hauls(scene, i));
        fallow_din.hauled(scene, place_of(scene, i));
    }
    self.bursts(scene);
}

// what the hook takes a foe along: as far as he goes back, and up to his boots
fn hauls(scene: Scene, i: usize) i32 {
    const apart = fixed.distance(scene.mobs.middle(i), scene.player.feet_middle());
    return std.math.clamp(apart - fixed.from_float(hook_near), 0, fixed.from_float(hook_most));
}

fn place_of(scene: Scene, i: usize) [2]f32 {
    return fixed.px_float(scene.mobs.feet(i));
}
const short_stop = 3;
const hook_near = 20;
const hook_most = 36;

fn poisons(scene: Scene, i: usize, from: @Vector(2, i32)) void {
    const gain = scene.skilltree.blade_gain(.fallow);
    const most = Status.max_of(scene.mobs.kind[i], .poison, 1 + @as(u3, gain));
    if (most == 0) return;
    system_fx_particle.poison_spurts(scene.parts, scene.mobs, i, from, gain);
    if (!scene.mobs.alive(i)) return fallow_din.bursts(scene, place_of(scene, i));
    if (scene.statuses.inflict(i, .poison, most, 1)) {
        scene.play_at(.poison_hiss, scene.mobs.middle(i)[0]);
    }
}

pub fn step(self: *Fallow, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    self.clock += 1;
    const news = self.beat.step(scene.player, context.held == .fallow);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.follows(scene, span.move, @intCast(tick));
    };
    if (news.ended) |move| {
        const held = move == .arm_light1 or move == .arm_light2;
        const on = scene.player.mode == .attack and combat.is_light(scene.player.move);
        if (held and !on) self.bursts(scene);
    }
    if (self.comes) |comes| if (self.clock >= comes.at) {
        self.comes = null;
        self.comes_down(scene, comes);
    };
    if (self.softly) {
        // of the heavy's three reaps the long one alone has its weight
        scene.juice.impact = 0;
        scene.juice.hit_stop = @min(scene.juice.hit_stop, short_stop);
        self.softly = false;
    }
    self.runs_on(scene);
    self.sinks(scene);
    self.trodden_on(scene);
    self.goes_down(scene);
    self.heads_go(scene);
}

// one tick of his blow
fn follows(self: *Fallow, scene: Scene, move: combat.Move, tick: u32) void {
    const player = scene.player;
    const gain = player.gain;
    if (move == .charge) return self.winds(scene, tick);
    const film = fight_weapon_fallow.drawn(move, gain) orelse return;
    fallow_din.says(scene, move, film, tick);
    const now = film.at(tick, gain, player.dir);
    const beat = now.beat;
    if (now.gone == 0) {
        self.begins(scene, beat);
        self.last_degrees = now.from.degrees;
        self.last_up = now.from.up orelse 0;
    }
    if (!beat.out or tick % film_ticks != 0) return;
    const degrees = now.from.degrees + (now.to.degrees - now.from.degrees) * now.share;
    const far = now.from.far + (now.to.far - now.from.far) * now.share;
    const low = now.from.up orelse 0;
    const up = low + ((now.to.up orelse 0) - low) * now.share;
    self.smears(scene, beat, degrees, far, up);
    sheds(scene, degrees, far, up, now.from.way);
    switch (beat.deed) {
        .rakes, .hooks => self.lays(scene, beat, degrees, far, now.gone),
        .stands_near => self.plants(scene, degrees, far, .{ -6, 78 }, 0),
        .stands_far => self.plants(scene, degrees, far, .{ -78, 6 }, 0),
        .stands_beyond => self.plants(scene, degrees, far, .{ -50, 50 }, 9),
        .none, .fells, .rounds, .fells_round => {},
    }
    self.last_degrees = degrees;
    self.last_up = up;
}

// turning away under it, a stage lower each time
fn winds(self: *Fallow, scene: Scene, tick: u32) void {
    if (tick == 0) self.stage = 0;
    if (tick != scene.player.mode_ticks) return;
    const now = wield.scythed(scene.player) orelse return;
    if (now.gone != 0) return;
    fallow_din.winds(scene, self.stage);
    self.stage += 1;
}

fn begins(self: *Fallow, scene: Scene, beat: *const fallow_beats.Beat) void {
    const feet = fixed.px_float(scene.player.feet_middle());
    switch (beat.deed) {
        .rakes, .hooks => {
            self.raked = 0;
            self.set = feet;
            self.near = nearest(scene);
        },
        .fells => self.fells(scene, feet),
        .rounds => self.rounds(scene, feet),
        .fells_round => self.fells_round(scene, feet),
        .none, .stands_near, .stands_far, .stands_beyond => {},
    }
}

fn hypot(x: f32, y: f32) f32 {
    return @floatCast(trig.hypot(x, y));
}

fn degrees_of(way: [2]f32) f32 {
    return @floatCast(std.math.radiansToDegrees(trig.atan2(way[1], way[0])));
}

fn ahead(dir: SheetStrip.Dir) [2]f32 {
    return switch (dir) {
        .right => .{ 1, 0 },
        .left => .{ -1, 0 },
        .down => .{ 0, 1 },
        .up => .{ 0, -1 },
    };
}

// px from his ground point to the one at screen degrees round him; he looks left: turned over
fn off(dir: SheetStrip.Dir, degrees: f64, far: f64) [2]f32 {
    const angle = std.math.degreesToRadians(degrees);
    const side: f64 = if (dir == .left) -1 else 1;
    return .{
        @floatCast(trig.cos(angle) * far * side), @floatCast(trig.sin(angle) * far * depth),
    };
}

// his own degrees of screen ones: 0 the way he looks
fn his(dir: SheetStrip.Dir, degrees: f64) f64 {
    return switch (dir) {
        .right, .left => degrees,
        .down => degrees - 90,
        .up => degrees + 90,
    };
}

fn smears(
    self: *Fallow,
    scene: Scene,
    beat: *const fallow_beats.Beat,
    degrees: f64,
    far: f64,
    up: f64,
) void {
    const player = scene.player;
    const spins = beat.arc == .spin;
    const rakes = beat.deed == .rakes or beat.deed == .hooks;
    // nothing of it is drawn behind his back but in the spin
    const bound: f64, const frames: u8 = switch (beat.deed) {
        .rakes, .hooks => .{ 64, 4 },
        .none, .rounds => .{ if (spins) 1000 else 84, if (spins) 3 else 5 },
        .stands_near, .stands_far, .stands_beyond, .fells, .fells_round => .{
            84, 5 + @as(u8, @intFromBool(player.gain > 0)),
        },
    };
    const from = std.math.clamp(his(player.dir, self.last_degrees), -bound, bound);
    const to = std.math.clamp(his(player.dir, degrees), -bound, bound);
    if (@abs(to - from) < 1) return;
    const feet = fixed.px_float(player.feet_middle());
    const turn = degrees - his(player.dir, degrees);
    const high: f64 = if (player.dir == .up and !rakes and !spins) 7 else 0;
    const over = if (rakes or spins) 0 else fallowscythe.long[player.gain] * 0.35;
    self.smear[self.next.smear] = .{
        .at = feet,
        .from = @floatCast(from + turn),
        .to = @floatCast(to + turn),
        .far = @floatCast(far + 3 + over),
        .up = @floatCast(high + if (rakes or spins) 0 else (self.last_up + up) / 2),
        .level = player.gain,
        .seed = @truncate(self.clock / 64),
        .born = self.clock,
        .frames = frames,
    };
    self.next.smear = (self.next.smear + 1) % smear_most;
}

// what flies off the cut: straw, wet leaves, black husks
fn sheds(scene: Scene, degrees: f64, far: f64, up: f64, way: f64) void {
    const player = scene.player;
    const feet = fixed.px_float(player.feet_middle());
    const at = off(player.dir, degrees, far + 8);
    const side: f64 = if (player.dir == .left) -1 else 1;
    const along = std.math.degreesToRadians(degrees + 90 * way);
    const flies: f32 = @floatCast(trig.atan2(trig.sin(along), trig.cos(along) * side));
    const over: f32 = @floatCast(up * 0.6);
    const from = fixed.from_floats(.{ feet[0] + at[0], feet[1] + at[1] - over });
    const level = player.gain;
    scene.parts.spray(chaff_of[level], from, 4, 1 + @as(usize, level), flies, 0.8, 1.2, 1.2);
}
const chaff_of = [3]particle_kind.Id{ .straw, .leaf_lime, .leaf };

// px ahead of him the nearest foe's near side is
fn nearest(scene: Scene) f32 {
    const player = scene.player;
    const feet = fixed.px_float(player.feet_middle());
    const way = ahead(player.dir);
    const most: f32 = @floatCast(fallow_beats.set_far[player.gain]);
    var near = most;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        const to = fixed.px_float(scene.mobs.feet(i));
        const d = [2]f32{ to[0] - feet[0], to[1] - feet[1] };
        const along = d[0] * way[0] + d[1] * way[1];
        const aside = @abs(d[0] * way[1]) + @abs(d[1] * way[0]);
        if (along > 6 and aside < 15) near = @min(near, along - 5);
    }
    return near;
}

// stalk after stalk is raked in and left: along the blade's way, at level 3 few teasels in a strip
fn lays(
    self: *Fallow,
    scene: Scene,
    beat: *const fallow_beats.Beat,
    degrees: f64,
    far: f64,
    gone: u32,
) void {
    const player = scene.player;
    const feet = fixed.px_float(player.feet_middle());
    const way = ahead(player.dir);
    const along_view = way[1] != 0;
    const done = gone + film_ticks >= beat.ticks;
    if (player.gain == 2) {
        if (beat.deed == .hooks) return;
        const count = 6;
        const gone_back = (feet[0] - self.set[0]) * way[0] + (feet[1] - self.set[1]) * way[1];
        const blade_at = gone_back + @as(f32, @floatCast(far)) + 5;
        while (self.raked < count) : (self.raked += 1) {
            const share = @as(f32, @floatFromInt(self.raked)) / (count - 1);
            const spot = self.near + (strip_ends - self.near) * share;
            if (!done and blade_at > spot + 6) break;
            const across = @as(f32, @floatFromInt(@as(i32, self.raked % 3 * 7 % 3))) - 1;
            self.lie(scene, if (along_view)
                .{ self.set[0] + across, self.set[1] + way[1] * spot * 0.8 }
            else
                .{ self.set[0] + way[0] * spot, self.set[1] + 3 + across });
        }
        return;
    }
    const apart = ([2]f64{ 4.8, 4.4 })[player.gain];
    const was = off(player.dir, self.last_degrees, far + 5);
    const is = off(player.dir, degrees, far + 5);
    const flat: f32 = if (along_view) 1 else 0.45;
    const way_px = hypot(is[0] - was[0], (is[1] - was[1]) * flat);
    const count: usize = @intFromFloat(@min(6, @round(way_px / apart)));
    for (0..count) |i| {
        const share = (@as(f32, @floatFromInt(i)) + 0.5) / @as(f32, @floatFromInt(count));
        const jolt = @as(f32, @floatFromInt(@as(i32, self.raked % 5 * 7 % 5))) - 2;
        const down = was[1] + (is[1] - was[1]) * share;
        self.lie(scene, .{
            feet[0] + was[0] + (is[0] - was[0]) * share,
            feet[1] + down * flat + jolt * @as(f32, if (along_view) 0.4 else 1.3) +
                @as(f32, if (along_view) 0 else 3),
        });
        self.raked +%= 1;
    }
}

fn lie(self: *Fallow, scene: Scene, at: [2]f32) void {
    const player = scene.player;
    if (on_solid(scene, at)) return;
    if (player.gain == 2) for (&self.lying) |*one| {
        // a teasel apart from the next: the strip stays thin however often he rakes it
        if (one.until <= self.clock or one.trodden != null) continue;
        if (@abs(one.at[0] - at[0]) < teasels_apart and @abs(one.at[1] - at[1]) < 6) return;
    };
    if (player.gain == 2) self.keeps_short();
    self.lying[self.next.lying] = .{
        .at = at,
        .look = @intFromFloat(scene.parts.range(0, 23.9)),
        .level = player.gain,
        .turned = player.dir == .up or player.dir == .down,
        .born = self.clock,
        .until = self.clock + lies,
    };
    self.next.lying = (self.next.lying + 1) % lying_most;
}

// the strip is two blows long: what lay there first wilts
fn keeps_short(self: *Fallow) void {
    var n: usize = 0;
    var first: ?*Lying = null;
    for (&self.lying) |*one| {
        if (one.until <= self.clock or one.trodden != null or one.bursts != null) continue;
        n += 1;
        if (first == null or one.born < first.?.born) first = one;
    }
    if (n < strip_most) return;
    first.?.until = self.clock;
}
const strip_most = 11;

// the blade lets stalks stand on the side of him that is its own
fn plants(self: *Fallow, scene: Scene, degrees: f64, far: f64, kept: [2]f64, past: f64) void {
    const player = scene.player;
    const dir = player.dir;
    const from = std.math.clamp(his(dir, self.last_degrees), kept[0], kept[1]);
    const to = std.math.clamp(his(dir, degrees), kept[0], kept[1]);
    self.takes_up(scene, far);
    if (@abs(to - from) <= 2) return;
    const turn = degrees - his(dir, degrees);
    const level = player.gain;
    const feet = fixed.px_float(player.feet_middle());
    const down: f64 = if (dir == .down and past == 0) 11 else 0;
    for ([2]f64{ 4, 13 }, 0..) |ring, nth| {
        const out = far + past + down + ring;
        const long = @abs(to - from) * std.math.pi / 180.0 * out;
        const apart = ([3]f64{ 9, 11, 14 })[level];
        const count: usize = @intFromFloat(long / apart + scene.parts.range(0, 1));
        for (0..count) |i| {
            const share = (@as(f64, @floatFromInt(i)) + scene.parts.range(0.2, 0.8)) /
                @as(f64, @floatFromInt(count));
            const at = from + (to - from) * share + turn;
            const place = off(dir, at, out + scene.parts.range(-2, 2));
            const before = place[1] >= 3;
            const short: f32 = if (before) ([3]f32{ 0.6, 0.5, 0.42 })[level] else 1;
            self.stand(scene, .{ feet[0] + place[0], feet[1] + place[1] }, .{
                .way = leans(dir, at, to > from),
                .high = short - 0.1 * @as(f32, @floatFromInt(nth)),
            });
        }
    }
}

// the way a stalk leans the blade went by, on the screen
fn leans(dir: SheetStrip.Dir, degrees: f64, grows: bool) f32 {
    const way = degrees + @as(f64, if (grows) 90 else -90);
    return @floatCast(if (dir == .left) 180 - way else way);
}

// nothing grows out of a wall, a rock, a trunk
fn on_solid(scene: Scene, at: [2]f32) bool {
    return scene.solid.isSet(tile_index(.{ @intFromFloat(at[0]), @intFromFloat(at[1]) }));
}

const Grown = struct { way: f32, high: f32, round: bool = false };
const highest = [3]f32{ 14, 18, 23 };
const lowest = [3]f32{ 0.82, 0.7, 0.66 };

fn stand(self: *Fallow, scene: Scene, at: [2]f32, grown: Grown) void {
    const level = scene.player.gain;
    // a foe is seen in the row, nothing grows over it, at level 3 no dark wood right behind it
    const clear: struct { aside: f32, over: f32 } = if (level < 2)
        .{ .aside = 9, .over = -4 }
    else
        .{ .aside = 11, .over = -13 };
    if (on_solid(scene, at)) return;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        const feet = fixed.px_float(scene.mobs.feet(i));
        const down = at[1] - feet[1];
        if (@abs(at[0] - feet[0]) < clear.aside and down > clear.over and down < 12) return;
    }
    // no two in one: each head of the row is told from the next
    for (&self.standing) |*one| {
        if (!self.upright(one) or level < 2 or grown.round) continue;
        if (@abs(one.at[0] - at[0]) < 6 and @abs(one.at[1] - at[1]) < 4) return;
    }
    self.standing[self.next.standing] = .{
        .at = at,
        .way = grown.way,
        .falls = grown.way,
        .high = highest[level] * grown.high * scene.parts.range(lowest[level], 1.14),
        .roll = scene.parts.range(0, 1),
        .level = level,
        .nth = self.nth,
        .round = grown.round,
        .born = self.clock,
        .over = self.clock + stands,
        .until = self.clock + stands + falls_ticks + fades,
    };
    self.nth +%= 1;
    self.next.standing = (self.next.standing + 1) % standing_most;
}

// the light's stalks that lie in the blade's way stand up again with the rest, of the straw and
// the hemlock every sixth
fn takes_up(self: *Fallow, scene: Scene, far: f64) void {
    const feet = fixed.px_float(scene.player.feet_middle());
    const reach: f32 = @floatCast(far + fallowscythe.long[scene.player.gain]);
    var any = false;
    for (&self.lying, 0..) |*one, i| {
        if (one.until <= self.clock or one.trodden != null or one.bursts != null) continue;
        const d = [2]f32{ one.at[0] - feet[0], (one.at[1] - feet[1]) / depth };
        const apart = hypot(d[0], d[1]);
        if (apart > reach or apart < 14) continue;
        one.until = self.clock;
        if (one.level != 2 and i % 6 != 0) continue;
        self.stand(scene, one.at, .{
            .way = if (d[0] > 0) 90 else -90,
            .high = if (d[1] < 3) 1 else 0.5,
        });
        any = true;
    }
    if (!any or self.clock < self.rose) return;
    fallow_din.rises(scene);
    self.rose = self.clock + rises_gap;
}

// all that stands goes over ahead of him, the near ones first; looked at from above or below it
// falls from the middle out, fanned
fn fells(self: *Fallow, scene: Scene, feet: [2]f32) void {
    const way = ahead(scene.player.dir);
    const degrees: f32 = switch (scene.player.dir) {
        .right => 0,
        .left => 180,
        .down => 90,
        .up => -90,
    };
    var low: f32 = std.math.inf(f32);
    for (&self.standing) |*one| if (self.upright(one)) {
        low = @min(low, one.at[0] * way[0]);
    };
    for (&self.standing) |*one| if (self.upright(one)) {
        const aside = one.at[0] - feet[0];
        const late = if (way[1] == 0)
            (one.at[0] * way[0] - low) / fall_speed
        else
            @abs(aside) * 2 / 7 + @abs(one.at[1] - feet[1]) / 7;
        const fan = if (way[1] == 0) 0 else -way[1] * std.math.clamp(aside * 1.7, -52, 52);
        self.goes_over(one, late, degrees + fan + scene.parts.range(-9, 9));
    };
    self.comes = .{
        .at = self.clock + falls_ticks,
        .middle = feet,
        .round = false,
        .level = scene.player.gain,
        .dir = scene.player.dir,
    };
}

fn upright(self: *const Fallow, one: *const Stalk) bool {
    return one.until > self.clock and one.over > self.clock;
}

fn goes_over(self: *Fallow, one: *Stalk, late: f32, degrees: f32) void {
    one.over = self.clock + @as(u32, @intFromFloat(@max(0, late)));
    one.falls = degrees;
    one.until = one.over + falls_ticks + fallen_lies;
}

// the spin's last turn: a round of stalks about him, he is its middle
fn rounds(self: *Fallow, scene: Scene, feet: [2]f32) void {
    const level = scene.player.gain;
    const ring = rings[level];
    for (0..ring.count) |i| {
        const share = (@as(f32, @floatFromInt(i)) + 0.5) / @as(f32, @floatFromInt(ring.count));
        const degrees = 158 - 360 * share;
        const angle = std.math.degreesToRadians(degrees);
        const u: f32 = @floatCast(trig.cos(angle));
        const v: f32 = @floatCast(trig.sin(angle));
        const at = [2]f32{
            feet[0] + u * ring.far + scene.parts.range(-2, 2),
            feet[1] + 1 + v * ring.far * 0.6 + scene.parts.range(-1, 1),
        };
        const before = at[1] >= feet[1] + 6;
        self.stand(scene, at, .{
            .way = degrees - 90,
            .high = if (before) ([3]f32{ 1, 0.85, 0.68 })[level] else 1,
            .round = true,
        });
    }
}
pub const rings = [3]struct { far: f32, count: u8 }{
    .{ .far = 34, .count = 14 }, .{ .far = 39, .count = 17 }, .{ .far = 43, .count = 17 },
};

fn fells_round(self: *Fallow, scene: Scene, feet: [2]f32) void {
    for (&self.standing) |*one| if (self.upright(one)) {
        const out = [2]f32{ one.at[0] - feet[0], (one.at[1] - feet[1]) / depth };
        const degrees = degrees_of(out);
        self.goes_over(one, one.roll * 4, degrees);
    };
    self.comes = .{
        .at = self.clock + falls_ticks,
        .middle = feet,
        .round = true,
        .level = scene.player.gain,
        .dir = scene.player.dir,
    };
}

// it comes down on who stands in it
fn comes_down(self: *Fallow, scene: Scene, comes: Comes) void {
    const level = comes.level;
    scene.juice.shake = @max(scene.juice.shake, 3 + @as(u8, level));
    const from = fixed.from_floats(comes.middle);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        const feet = fixed.px_float(scene.mobs.feet(i));
        if (!self.under(comes, feet, level)) continue;
        const harm: u16 = if (comes.round) round_harm else row_harm;
        self.strikes(scene, i, harm, from);
    }
    self.breaks(scene, comes, level);
    for (&self.standing, 0..) |*one, i| {
        if (one.until <= self.clock) continue;
        const at = fixed.from_floats(one.at);
        if (scene.wetness.is_water(fixed.px(at))) {
            // it goes under
            one.until = @min(one.until, @max(one.over, self.clock) + sinks_ticks);
            if (i % 2 == 0) scene.parts.burst(.drop, at, 3, 3, 0.9, 1.6);
        }
        if (i % 3 != 0) continue;
        scene.parts.burst(chaff_of[level], at, 4, 1 + @as(usize, level), 0.8, 0.9);
        if (level > 0 and i % 6 == 0) scene.parts.burst(.poison_spurt, at, 3, 1, 0.8, 1.6);
        if (level < 2 or i % 6 != 0) continue;
        self.dies(scene, one.at, scene.parts.range(9, 13), fallen_lies + 50);
    }
    if (level < 2 or comes.round) return;
    const way = ahead(comes.dir);
    self.front = .{
        .at = .{ comes.middle[0] + way[0] * front_from, comes.middle[1] + way[1] * front_from },
        .way = way,
        .degrees = degrees_of(way),
        .next = self.clock,
    };
}
const front_from = 50;
// ticks a stalk that fell on water is seen
const sinks_ticks = falls_ticks + 14;

// pots, crates and the dummy under it
fn breaks(self: *const Fallow, scene: Scene, comes: Comes, level: u2) void {
    if (comes.round) {
        const reach: i32 = @intFromFloat(rings[level].far + highest[level]);
        const from = fixed.from_floats(comes.middle);
        return fight_hit.hit_objects_near(scene, from, reach * fixed.one, .flown);
    }
    for (&self.standing, 0..) |*one, i| {
        if (one.until <= self.clock or one.over > self.clock or i % 4 != 0) continue;
        const at = fixed.from_floats(one.at);
        fight_hit.hit_objects_near(scene, at, 16 * fixed.one, .flown);
    }
}

// whether a fallen stalk lies on the foe; the round reaches as far as its stalks fall
fn under(self: *const Fallow, comes: Comes, feet: [2]f32, level: u2) bool {
    if (comes.round) {
        const away = hypot(
            feet[0] - comes.middle[0],
            (feet[1] - comes.middle[1]) / depth,
        );
        const rim = rings[level].far;
        return away > rim - 22 and away < rim + highest[level] + 8;
    }
    for (&self.standing) |*one| {
        if (one.until <= self.clock or one.over > self.clock) continue;
        const d = [2]f32{ feet[0] - one.at[0], feet[1] - one.at[1] };
        if (@abs(d[0]) < 18 and @abs(d[1]) < 14) return true;
    }
    return false;
}

fn strikes(self: *Fallow, scene: Scene, i: usize, harm: u16, from: @Vector(2, i32)) void {
    const leveled = combat.leveled(harm, scene.skilltree.blade_gain(.fallow));
    if (!fight_hit.hit_mob(scene, i, .flown, leveled, 3, from, fallow_din.struck(scene))) return;
    poisons(scene, i, from);
    if (!scene.mobs.alive(i)) self.pays[i] = 0;
}

// a row nobody let fall goes over by itself: heard once
fn sinks(self: *Fallow, scene: Scene) void {
    for (&self.standing) |*one| {
        if (one.over != self.clock or one.until != one.over + falls_ticks + fades) continue;
        return fallow_din.sinks(scene, one.at, one.level);
    }
}

// level 3: the fall does not stop at the row, teasels shoot up before it and go down with it
fn runs_on(self: *Fallow, scene: Scene) void {
    const front = if (self.front) |*it| it else return;
    if (self.clock < front.next) return;
    // it ends where nothing grows
    if (front.gone >= front_steps or on_solid(scene, front.at)) {
        self.front = null;
        return;
    }
    front.gone += 1;
    front.next = self.clock + front_gap;
    for (&front.at, front.way) |*at, way| at.* += way * front_px;
    self.dies(scene, front.at, 9, fallen_lies + 40);
    for ([2]f32{ -6, 6 }) |aside| {
        const at = [2]f32{
            front.at[0] + front.way[1] * aside, front.at[1] + front.way[0] * aside * 0.8,
        };
        const slot = self.next.standing;
        self.stand(scene, at, .{ .way = front.degrees, .high = 0.7 });
        if (self.next.standing == slot) continue;
        self.goes_over(&self.standing[slot], 4, front.degrees + scene.parts.range(-9, 9));
    }
    const from = fixed.from_floats(.{
        front.at[0] - front.way[0] * 20, front.at[1] - front.way[1] * 20,
    });
    if (front.gone == 1) fallow_din.runs(scene, front.at);
    fight_hit.hit_objects_near(scene, fixed.from_floats(front.at), 12 * fixed.one, .flown);
    for (0..scene.mobs.n) |i| {
        if (front.struck.isSet(i) or !scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        const feet = fixed.px_float(scene.mobs.feet(i));
        if (@abs(feet[0] - front.at[0]) > 12 or @abs(feet[1] - front.at[1]) > 14) continue;
        front.struck.set(i);
        self.strikes(scene, i, front_harm, from);
    }
}

// who comes after him treads on what lies there, and pays
fn trodden_on(self: *Fallow, scene: Scene) void {
    for (&self.lying) |*one| {
        if (one.until <= self.clock or one.trodden != null or one.bursts != null) continue;
        if (self.clock < one.born + settles) continue;
        for (0..scene.mobs.n) |i| {
            if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
            const feet = fixed.px_float(scene.mobs.feet(i));
            const deep: f32 = if (one.turned or one.level == 2) 12 else 8;
            const wide: f32 = if (one.turned) 9 else 5;
            if (@abs(feet[0] - one.at[0]) >= wide or @abs(feet[1] - one.at[1]) >= deep) continue;
            const clings = &self.clings[i];
            if (one.level == 2) {
                // it carries all it can: the rest stays for the next
                if (clings.n >= most_heads or clings.bursts != null) continue;
                clings.n += 1;
                clings.until = self.clock + carried_ticks;
            }
            one.trodden = self.clock;
            one.until = @min(one.until, self.clock + trodden_lies[one.level]);
            if (self.clock < self.pays[i]) break;
            self.pays[i] = self.clock + pays_every;
            poisons(scene, i, fixed.from_floats(one.at));
            if (self.clock >= self.quiet) {
                fallow_din.treads(scene, feet, one.level, clings.n);
                self.quiet = self.clock + tread_gap;
            }
            if (one.level == 2) self.dies(scene, feet, 8, 110);
            break;
        }
    }
}

/// the heads on every foe burst one after the other, then those still lying
fn bursts(self: *Fallow, scene: Scene) void {
    for (&self.clings) |*clings| {
        if (clings.n > 0 and clings.bursts == null) clings.bursts = self.clock + burst_gap;
    }
    const feet = fixed.px_float(scene.player.feet_middle());
    for (&self.lying) |*one| {
        if (one.level != 2 or one.until <= self.clock) continue;
        if (one.trodden != null or one.bursts != null) continue;
        const away = hypot(one.at[0] - feet[0], one.at[1] - feet[1]);
        one.bursts = self.clock + 24 + @as(u32, @intFromFloat(@min(200, away / 2)));
        one.until = @max(one.until, one.bursts.? + 20);
    }
}

// each step they shed, the grass under it dies
fn drips(self: *Fallow, scene: Scene, clings: *Clings, i: usize) void {
    const feet = place_of(scene, i);
    const gone = hypot(feet[0] - clings.shed[0], feet[1] - clings.shed[1]);
    if (gone < shed_px or scene.mobs.aloft(i)) return;
    clings.shed = feet;
    self.dies(scene, feet, 7, 110);
    const at = head_at(scene.mobs, i, one_of(clings.n, self.clock));
    scene.parts.burst(.poison_spurt, fixed.from_floats(at), 1, 1, 0.5, 1);
    if (self.clock < self.quiet) return;
    fallow_din.sheds(scene, feet);
    self.quiet = self.clock + shed_gap;
}
const shed_px = 9;

// another of `n` each time, without a divide
fn one_of(n: u8, seed: u32) usize {
    return ((seed *% 37) & 0xff) * n >> 8;
}
const shed_gap = 30;

// the poison it walked into has it down
fn goes_down(self: *Fallow, scene: Scene) void {
    for (self.pays[0..scene.mobs.n], 0..) |*pays, i| {
        if (pays.* == 0 or scene.mobs.alive(i)) continue;
        if (self.clock < pays.* + pays_after) fallow_din.pays(scene, place_of(scene, i));
        pays.* = 0;
    }
}
// ticks after its last stalk a foe's fall is still the strips'
const pays_after = 90;

fn heads_go(self: *Fallow, scene: Scene) void {
    // many foes' heads go as one
    var heard = false;
    for (&self.clings, 0..) |*clings, i| {
        if (clings.n == 0) continue;
        if (i >= scene.mobs.n or self.clock > clings.until) {
            clings.* = .{};
            continue;
        }
        if (!scene.mobs.alive(i)) clings.bursts = clings.bursts orelse self.clock;
        self.drips(scene, clings, i);
        const at_tick = clings.bursts orelse continue;
        if (self.clock < at_tick) continue;
        const at = head_at(scene.mobs, i, clings.n - 1);
        self.pop(at);
        if (!heard) fallow_din.pops(scene, at, clings.n);
        heard = true;
        clings.n -= 1;
        clings.bursts = if (clings.n > 0) self.clock + burst_gap else null;
        if (!scene.mobs.alive(i)) continue;
        const from = fixed.from_floats(at);
        // a shell the poison can not enter takes no harm of it
        if (Status.max_of(scene.mobs.kind[i], .poison, 3) == 0) continue;
        _ = fight_hit.hit_mob(scene, i, .graze, head_harm, 0, from, null);
        system_fx_particle.poison_spurts(scene.parts, scene.mobs, i, from, 0);
    }
    for (&self.lying, 0..) |*one, i| if (one.bursts == self.clock and one.until > self.clock) {
        one.until = self.clock + 16;
        one.trodden = self.clock;
        self.pop(.{ one.at[0] + 7, one.at[1] + 2 });
        self.dies(scene, one.at, 7, 68);
        scene.parts.burst(.poison_spurt, fixed.from_floats(one.at), 2, 2, 0.9, 1.8);
        if (!heard) fallow_din.lies_bursts(scene, one.at, i);
        heard = true;
    };
}

/// where head `nth` sits on foe i: on its outline, before it, px on the world
pub fn head_at(mobs: *const Mobs, i: usize, nth: usize) [2]f32 {
    const middle = fixed.px_float(mobs.middle(i));
    const body = fixed.px_float(.{ mobs.row(i).body[2], mobs.row(i).body[3] });
    const places = [most_heads][2]f32{
        .{ -0.45, 0.3 }, .{ 0.42, 0.15 }, .{ -0.1, 0.42 }, .{ 0.3, -0.35 }, .{ -0.4, -0.2 },
    };
    return .{ middle[0] + places[nth][0] * body[0], middle[1] + places[nth][1] * body[1] };
}

fn pop(self: *Fallow, at: [2]f32) void {
    self.pops[self.next.pop] = .{ .at = at, .born = self.clock, .until = self.clock + pop_ticks };
    self.next.pop = (self.next.pop + 1) % pops_most;
}
pub const pop_ticks = 12;

fn dies(self: *Fallow, scene: Scene, at: [2]f32, round: f32, ticks: u32) void {
    if (on_solid(scene, at) or scene.wetness.is_water(fixed.px(fixed.from_floats(at)))) return;
    self.dead[self.next.dead] = .{
        .at = .{ @round(at[0]), @round(at[1]) },
        .round = round,
        .born = self.clock,
        .until = self.clock + ticks,
    };
    self.next.dead = (self.next.dead + 1) % dead_most;
}

pub fn reset(self: *Fallow, _: Context) void {
    fresh.put_but(self, &.{ "lying", "standing", "pops", "dead" });
    for (&self.lying) |*one| one.until = 0;
    for (&self.standing) |*one| one.until = 0;
    for (&self.pops) |*one| one.until = 0;
    for (&self.dead) |*one| one.until = 0;
}
