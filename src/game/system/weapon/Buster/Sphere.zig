//! the buster's heavy: a sphere hung before him, its rings, its way, its hammers and its burst

const Sphere = @This();

phase: Phase = .none,
// ticks in the phase
age: u16 = 0,
// ticks since it was born, and since the last ring went on
clock: u16 = 0,
since_ring: u16 = 0,
/// the weapon's level then, the rings on it
level: u2 = 1,
rings: u2 = 0,
/// left to itself: no great blow sent it
crept: bool = false,
dir: SheetStrip.Dir = .right,
/// its ground px, where it hung, the px it has gone since, the ticks it has flown
at: [2]f32 = .{ 0, 0 },
hung: [2]f32 = .{ 0, 0 },
// px it hung ahead of his feet
out: f32 = 0,
way: f32 = 0,
aloft: u16 = 0,
on: ?point.Target = null,
/// the foe it met is a big one: felled between two rings it leaves them their pace
big: bool = false,
struck: Shots.Struck = .empty,
/// a small foe it went through on its way
passed: bool = false,
/// rings slammed shut in the foe
slammed: u2 = 0,
/// ticks it has climbed to where the hook finds it
climbed: u8 = 0,
/// for the view: where it met its foe, and of each ring slammed the clock and the place then
met: [2]f32 = .{ 0, 0 },
slams: [most_rings]Slam = @splat(.{}),
/// ticks a big foe is still driven back, a px each
driven: u8 = 0,
// a small one flies off its last push: it may ram the next
pushed: bool = false,

const std = @import("std");
const ease = @import("engine:ease.zig");
const fixed = @import("engine:fixed.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Shots = @import("../../../entity/Shots.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Player = @import("../../../Player.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const Buster = @import("../Buster.zig");
const fight_form_cyborg_buster = @import("../../../fight/form/cyborg/buster.zig");
const point = @import("../point.zig");
const foe = @import("../foe.zig");
const flown = @import("flown.zig");
const turbine = @import("turbine.zig");
const fight_hit = @import("../../fight/hit.zig");

/// held: the great fist is in it; sticks: in the foe, its rings slam; pops: a bare one is gone;
/// spent: a bare one at a wall or its way's end
pub const Phase = enum { none, hangs, held, flies, creeps, sticks, bursts, pops, spent };

const most_rings = 3;
const Slam = struct { clock: u16 = 0, at: [2]f32 = .{ 0, 0 } };
const front = 8;
const half = 9;
/// px ahead of his feet it hangs
const ahead: std.EnumArray(SheetStrip.Dir, f32) = .init(.{
    .right = 18,
    .left = 18,
    .down = 16,
    .up = 14,
});

// the hook comes out of the ground: once two rings are on it climbs while the last jaw closes, and
// is up as the blow lands
const climb_waits = 4;
const climb_ticks = 32;
const climb_px = 6;

const touch_harm = 6;
const touch_px = 4;
const hammer_harm = 10;
/// px a hammer drives a small foe, by the rings on the sphere
const hammer_px = [most_rings]i32{ 7, 11, 5 };
/// px a big one goes back at the touch, at each hammer, at the burst
const big_touch = 2;
const big_step = 6;
const big_burst = 7;
/// what a small one it goes through takes, thrown back over it
const pass_harm = 8;
const pass_throw: Buster.Throw = .{ .px = -9, .up = 7, .ticks = 24 };

/// the burst by its rings: on the foe it is in, on who stands beside, how far its blades fly
const Burst = struct { harm: u16, poise: u8, throw: Buster.Throw, cut: u16, aside: f32, far: f32 };
const burst_rows = [most_rings]Burst{
    .{
        .harm = 14,
        .poise = 4,
        .throw = .{ .px = 2, .up = 16, .ticks = 36 },
        .cut = 8,
        .aside = 10,
        .far = 38,
    },
    .{
        .harm = 18,
        .poise = 6,
        .throw = .{ .px = -5, .up = 29, .ticks = 48 },
        .cut = 12,
        .aside = 15,
        .far = 42,
    },
    .{
        .harm = 26,
        .poise = 10,
        .throw = .{ .px = -6, .up = 31, .ticks = 50 },
        .cut = 16,
        .aside = 8,
        .far = 50,
    },
};
const aside_up = 14;
const aside_ticks = 34;
/// ticks the blades take to their farthest
const blade_ticks = 8;
/// it can not hold: ticks before the burst it is seen and heard to rise
const swells = 8;
/// ticks a burst and a bare one's end are seen
const burst_seen = 80;
const pop_seen = 24;

/// ticks from the touch to ring k's slam: in a small foe the last ones come quicker, a big one
/// takes its step between two; one left to itself finds its own pace
fn slam_at(self: *const Sphere, k: u2) u16 {
    const nth: u16 = k;
    if (self.crept) return 10 + 12 * nth;
    if (self.big) return 10 + 16 * nth;
    if (self.rings == most_rings) return ([_]u16{ 10, 22, 32 })[k];
    return 12 + 12 * nth;
}

/// ticks from the touch to the next slam, past the last ring to the burst
pub fn next_at(self: *const Sphere) u16 {
    return if (self.slammed < self.rings) self.slam_at(self.slammed) else self.burst_at();
}

pub fn burst_at(self: *const Sphere) u16 {
    const pause: u16 = if (self.crept) 12 else 20;
    return self.slam_at(self.rings - 1) + pause;
}

/// it hangs before him, `level` rings to come at most
pub fn hangs(self: *Sphere, context: Context, level: u2) void {
    const player = context.scene.player;
    const from: [2]f32 = fixed.px_float(player.feet_middle());
    const out = point.free_way(context.scene, from, player.dir, ahead.get(player.dir));
    const at = before(player, out);
    self.* = .{
        .phase = .hangs,
        .level = level,
        .dir = player.dir,
        .at = at,
        .hung = at,
        .out = out,
    };
    self.says(context.scene, "whirl", 0);
}

fn before(player: *const Player, px: f32) [2]f32 {
    var at: [2]f32 = fixed.px_float(player.feet_middle());
    point.go(&at, player.dir, px);
    return at;
}

/// left to itself and still where he would hang the next one
pub fn in_the_way(self: *const Sphere, player: *const Player) bool {
    const missed = switch (self.phase) {
        // hurt out of the beat a moment ago
        .hangs => player.mode != .attack,
        .creeps, .sticks => self.crept,
        .none, .held, .flies, .bursts, .pops, .spent => false,
    };
    if (!missed) return false;
    const at = before(player, ahead.get(player.dir));
    const off = [2]f32{ self.at[0] - at[0], self.at[1] - at[1] };
    return off[0] * off[0] + off[1] * off[1] < clear_px * clear_px;
}
const clear_px = 16;

pub fn ring_on(self: *Sphere) void {
    self.rings += 1;
    self.since_ring = 0;
}

fn enter(self: *Sphere, phase: Phase) void {
    self.phase = phase;
    self.age = 0;
}

/// the great fist is in it
pub fn takes_blow(self: *Sphere, scene: Scene) void {
    self.enter(.held);
    self.says(scene, "blow_great", 0);
}

/// a word by his level while it hangs or is bare, by the rings it left him with
pub fn says(self: *const Sphere, scene: Scene, comptime word: []const u8, nth: usize) void {
    turbine.say(scene, word, self.at, self.strength(), nth);
}

fn strength(self: *const Sphere) usize {
    return (if (self.phase == .hangs or self.rings == 0) self.level else self.rings) - 1;
}

/// on its way; left to itself it winds up from low and faint as it gains speed
pub fn hums(self: *const Sphere, scene: Scene) void {
    const speed = switch (self.phase) {
        .flies => 1,
        .creeps => (flown.creep(self.aloft + 1) - flown.creep(self.aloft)) / flown.struck_speed,
        .none, .hangs, .held, .sticks, .bursts, .pops, .spent => return,
    };
    const share = creep_share + (1 - creep_share) * speed;
    const pitch: i8 = @intFromFloat(creep_pitch * (1 - speed));
    turbine.hums(scene, .sphere, .cyborg_buster_shot_heavy_hold, self.at, share, pitch);
}
const creep_share = 0.4;
const creep_pitch: f32 = Mixer.pitch_of(-8);

/// after the mobs moved: the small foe it pushed ran into the next one
pub fn rams(self: *Sphere, context: Context) void {
    if (!self.pushed) return;
    const target = self.on orelse return;
    if (target == .mob and context.knocks.flying.isSet(target.mob)) return;
    self.pushed = false;
    if (context.scene.sounds.contains(.mob_clash)) self.says(context.scene, "ram", 0);
}

/// left with the rings it has
pub fn leaves(self: *Sphere, buster: *Buster, context: Context) void {
    self.crept = true;
    self.enter(.creeps);
    self.meets(buster, context, self.out);
}

pub fn step(self: *Sphere, buster: *Buster, context: Context) void {
    if (self.phase == .none) return;
    self.age += 1;
    self.clock +|= 1;
    self.since_ring +|= 1;
    switch (self.phase) {
        .none => {},
        .hangs => self.climbs(),
        .held => if (self.age >= fight_form_cyborg_buster.Beat.stays) {
            self.enter(.flies);
            self.meets(buster, context, self.out);
            // straight into a foe before him: that blow alone is heard
            if (self.phase == .flies) self.says(context.scene, "shot_heavy", 0);
        },
        .flies, .creeps => self.goes(buster, context),
        .sticks => self.sticks(buster, context),
        .bursts => {
            self.shoves(context);
            self.cuts(buster, context);
            if (self.age >= burst_seen) self.phase = .none;
        },
        .pops, .spent => if (self.age >= pop_seen) {
            self.phase = .none;
        },
    }
}

fn climbs(self: *Sphere) void {
    const last_but_one = self.rings == most_rings - 1;
    if (self.level < most_rings or !(last_but_one or self.rings == most_rings)) return;
    if (last_but_one and self.since_ring <= climb_waits) return;
    self.climbed = @min(self.climbed + 1, climb_ticks);
}

/// px it hangs higher than it was set
pub fn raised(self: *const Sphere) f64 {
    const u: f32 = @floatFromInt(self.climbed);
    return climb_px * ease.smoothstep(u / climb_ticks);
}

fn goes(self: *Sphere, buster: *Buster, context: Context) void {
    self.aloft += 1;
    self.climbed -|= if (self.phase == .flies) 2 else 1;
    const wanted = if (self.phase == .flies)
        flown.struck_speed
    else
        flown.creep(self.aloft) - flown.creep(self.aloft - 1);
    const far = point.free_way(context.scene, self.at, self.dir, wanted);
    self.way += far;
    point.go(&self.at, self.dir, far);
    self.meets(buster, context, far);
    if (self.phase != .flies and self.phase != .creeps) return;
    const walled = far < wanted;
    if (self.way < flown.sphere_range and !walled) return;
    if (self.rings == 0)
        self.says(context.scene, "moon", 0)
    else if (walled) self.says(context.scene, "hit_heavy", 0);
    // its rings slam shut on it where it stops, whoever is beside is cut
    self.met = self.at;
    self.enter(if (self.rings > 0) .sticks else .spent);
}

fn meets(self: *Sphere, buster: *Buster, context: Context, behind: f32) void {
    const scene = context.scene;
    const box = flown.lane(self.at, self.dir, behind, front, half);
    fight_hit.hit_objects(scene, box, .flown);
    const target = point.nearest(scene, box, self.dir, self.struck) orelse return;
    self.struck.set(point.bit(target));
    const from = fixed.from_floats(point.back_of(self.at, self.dir));
    const whole = self.rings == most_rings and !self.crept and !self.passed;
    if (whole and !point.stops(scene, target) and self.another(context)) {
        self.passed = true;
        self.says(scene, "pass", 0);
        point.strike(context, target, .{
            .harm = pass_harm,
            .poise = 2,
            .weight = .flown,
            .from = from,
        });
        return buster.throws(context, target, self.dir.way(), pass_throw, pass_harm / 2);
    }
    self.on = target;
    self.big = target == .mob and !foe.light(scene.mobs, target.mob);
    self.slammed = 0;
    self.met = self.at;
    self.enter(if (self.rings > 0) .sticks else .pops);
    if (self.rings > 0) self.says(scene, "hit_heavy", 0) else self.says(scene, "hit1", 0);
    self.nails(context, target);
    point.strike(context, target, .{
        .harm = touch_harm,
        .poise = 2,
        .weight = .flown,
        .from = from,
    });
    if (self.big) {
        self.driven = big_touch;
    } else self.drives(context, target, touch_px);
    self.follows(context);
}

fn another(self: *const Sphere, context: Context) bool {
    const whole = flown.sphere_range - self.way + front;
    const left = point.free_way(context.scene, self.at, self.dir, whole);
    const box = flown.lane(self.at, self.dir, 0, left, half);
    return point.nearest(context.scene, box, self.dir, self.struck) != null;
}

// a small one can not come to itself between two hammers
fn nails(self: *const Sphere, context: Context, target: point.Target) void {
    if (self.rings == 0 or !point.stands(context.scene, target)) return;
    if (point.stops(context.scene, target)) return;
    const mobs = context.scene.mobs;
    mobs.grab(target.mob, context.scene.player.feet_middle(), nail_ticks);
}
const nail_ticks = 22;

fn drives(self: *Sphere, context: Context, target: point.Target, px: i32) void {
    const scene = context.scene;
    const i = switch (target) {
        .dummy => return,
        .mob => |i| i,
        .object => unreachable,
    };
    if (!scene.mobs.alive(i)) return;
    const way = self.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
    context.knocks.hurl(scene, i, way, Mobs.push_for(fixed.sub(1) * px), ram_harm);
    self.pushed = true;
}

// most big kinds hold their ground against a push: they go back a step on their own feet
fn shoves(self: *Sphere, context: Context) void {
    if (self.driven == 0) return;
    self.driven -= 1;
    const target = self.on orelse return;
    if (!self.big or !point.stands(context.scene, target)) return;
    const step_px = self.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
    context.scene.mobs.move(target.mob, step_px, context.scene.solid);
}

/// a foe driven into the next one
const ram_harm = 4;

// it stays at the front of the foe it is in, a little deeper by each hammer
fn follows(self: *Sphere, context: Context) void {
    const target = self.on orelse return;
    // torn off, felled or fallen: the sphere stays where it was and its rings slam on nothing
    if (!point.stays(context.scene, target, self.at, sticks_px)) {
        self.on = null;
        return;
    }
    var at: [2]f32 = fixed.px_float(point.ground(context.scene, target));
    const deep: f32 = 1.6 * @as(f32, @floatFromInt(self.slammed));
    point.go(&at, self.dir, deep - half_a_foe);
    self.at = at;
}
const half_a_foe = 13;
/// px from the sphere to the feet of the foe it is in; more in a tick is no step of its own
const sticks_px = 40;

fn sticks(self: *Sphere, buster: *Buster, context: Context) void {
    self.shoves(context);
    self.follows(context);
    if (self.slammed < self.rings and self.age == self.slam_at(self.slammed)) {
        self.slams[self.slammed] = .{ .clock = self.clock, .at = self.at };
        self.slammed += 1;
        self.says(context.scene, "hammer", self.slammed - 1);
        buster.ring_slams(context, self);
        const target = self.on orelse return;
        if (!point.stands(context.scene, target)) return;
        self.nails(context, target);
        point.strike(context, target, .{
            .harm = hammer_harm,
            .poise = 2,
            .weight = .flown,
            .from = fixed.from_floats(point.back_of(self.at, self.dir)),
        });
        if (self.big) {
            self.driven = big_step;
        } else self.drives(context, target, hammer_px[self.rings - 1]);
        return;
    }
    const burst = self.burst_at();
    if (self.age + swells == burst) self.says(context.scene, "swell", 0);
    if (self.age < burst) return;
    self.enter(.bursts);
    self.pushed = false;
    if (self.rings == self.level)
        self.says(context.scene, "burst_great", 0)
    else
        self.says(context.scene, "burst", 0);
    self.struck = .empty;
    const row = burst_rows[self.rings - 1];
    if (self.on) |target| {
        self.struck.set(point.bit(target));
        if (point.stands(context.scene, target)) {
            point.strike(context, target, .{
                .harm = row.harm,
                .poise = row.poise,
                .weight = .flown,
                .from = fixed.from_floats(point.back_of(self.at, self.dir)),
            });
            if (self.big) {
                self.driven = big_burst;
            } else buster.throws(context, target, self.dir.way(), row.throw, row.harm / 2);
        }
    }
    self.cuts(buster, context);
}

/// how far the burst's blades have come, px
pub fn blades(self: *const Sphere) f32 {
    const far = burst_rows[self.rings - 1].far;
    const share = @as(f32, @floatFromInt(self.age + 2)) / blade_ticks;
    return far * @min(1, share);
}

// who stands beside, as its blades come to them
fn cuts(self: *Sphere, buster: *Buster, context: Context) void {
    if (self.age > blade_ticks) return;
    const scene = context.scene;
    const row = burst_rows[self.rings - 1];
    const far = self.blades();
    fight_hit.hit_objects_near(scene, fixed.from_floats(self.at), fixed.from_float(far), .flown);
    for (0..scene.mobs.n + 1) |i| {
        const target: point.Target = if (i == scene.mobs.n) .dummy else .{ .mob = @intCast(i) };
        if (self.struck.isSet(point.bit(target)) or !point.stands(scene, target)) continue;
        const feet = fixed.px_float(point.ground(scene, target));
        const off = [2]f32{ feet[0] - self.at[0], (feet[1] - self.at[1]) * flat };
        const away = @sqrt(off[0] * off[0] + off[1] * off[1]);
        // its body's near edge
        if (away - 9 > far) continue;
        // the first it reaches is heard, not each of a crowd
        if (self.struck.count() == @intFromBool(self.on != null)) if (self.rings == most_rings)
            self.says(scene, "bolts", 0)
        else
            self.says(scene, "cut", 0);
        self.struck.set(point.bit(target));
        point.strike(context, target, .{
            .harm = row.cut,
            .poise = 2,
            .weight = .flown,
            .from = fixed.from_floats(self.at),
        });
        const way: @Vector(2, i32) = if (@abs(off[0]) >= @abs(off[1]))
            .{ if (off[0] < 0) -1 else 1, 0 }
        else
            .{ 0, if (off[1] < 0) -1 else 1 };
        const up: f32 = if (self.rings == 1) 0 else aside_up;
        const throw: Buster.Throw = .{ .px = row.aside, .up = up, .ticks = aside_ticks };
        buster.throws(context, target, way, throw, row.cut / 2);
    }
}
// the ground is seen from above at a slant: a px down the screen is further than one across
const flat = 1.3;
