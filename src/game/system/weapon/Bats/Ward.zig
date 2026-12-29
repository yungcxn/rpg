//! Batcall's heavy: a ring of bats round him, each spent on one foe or shot; held it grows to three

bats: [most]Bat = @splat(.{}),
// the ring's turn, a sum a tick (rad), and how far let out it is: 0 held tight, 1 free
turned: [path.rings]f32 = @splat(0),
loose: f32 = 1,
// the tick it runs out, renewed by each bat born
until: u32 = 0,
level: u8 = 1,
// the heavy key charges it now; the tick it filled (its flash)
charging: bool = false,
full_at: ?u32 = null,
// bats the press under way has called so far (one that strikes meanwhile is not made good)
called: u8 = 0,
// ticks to the next dart; ticks each mob is let be after a strike
dart_wait: u8 = 0,
spared: [entity_mob.max]u8 = @splat(0),
ends: [end_most]End = @splat(.{}),
next_end: u8 = 0,

const Ward = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Bats = @import("../Bats.zig");
const Bites = @import("Bites.zig");
const Context = @import("../Context.zig");
const Knocks = @import("../Knocks.zig");
const Scene = @import("../../Scene.zig");
const Shots = @import("../../../entity/Shots.zig");
const entity_mob = @import("../../../entity/mob.zig");
const combat = @import("../../../fight/combat.zig");
const class = @import("../../../fight/class.zig");
const fight_form_vampire_bats = @import("../../../fight/form/vampire/bats.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const health = @import("../../../player/health.zig");
const swarm = @import("../../../art/form/vampire/swarm.zig");
const vampire_ink = @import("../../../art/form/vampire/ink.zig");
const trig = @import("engine:trig.zig");
const fight_hit = @import("../../fight/hit.zig");
const path = swarm.ward;

pub const most = swarm.rush.bats;
const tap_bats = path.a_ring;
// a bat of the first ring costs a mana point, one the held charge adds half (thirty at a point
// each are more than the start's whole bar)
const bat_mana = health.in_parts(1);
const more_mana = bat_mana / 2;

/// dart: out at a mob in reach; contact: at one that walked in, throwing it back; shot: into a
/// shot flying at him
pub const Strike = enum { dart, contact, shot };

pub const Bat = struct {
    phase: enum { none, ring, strike } = .none,
    kind: Strike = .dart,
    // the tick it was born, or its strike began
    since: u32 = 0,
    mob: u8 = 0,
    from: Bats.Point = .{},
    to: Bats.Point = .{},
};

/// where a bat was spent
pub const End = struct {
    live: bool = false,
    tick: u32 = 0,
    kind: Strike = .dart,
    at: Bats.Point = .{},
    seed: u8 = 0,
};
const end_most = 10;
const end_ticks = 28;

// the first bat is born this many ticks into the press, then one a tick (tapped) or so many over
// the hold
const born_from = 10;
const hold_grow_ticks = 66;
const life_ticks = 8 * 60;
const entry_ticks = path.entry * Bats.tick_frames;
const loosen = 1.0 / 16.0;

/// px round his feet a bat darts out over by its level, across the screen and up it
pub const reaches = [3][2]f32{ .{ 80, 60 }, .{ 88, 66 }, .{ 96, 72 } };
const dart_every = 20;
const spared_ticks = 26;
// px about him a mob has walked into the ring, by its level (its bats further apart)
const ring_sizes = [3]@Vector(2, i32){ .{ 48, 30 }, .{ 54, 34 }, .{ 66, 42 } };
const throw_speed = fixed.sub(2.4);
// a shot this near is met; one bat a shot
const shot_reach = fixed.sub(52);
const shot_apart = 14;

fn strike_ticks(kind: Strike) u32 {
    return switch (kind) {
        .dart => 10,
        .contact => 6,
        .shot => 4,
    };
}

pub fn live(self: *const Ward) bool {
    if (self.charging) return true;
    for (&self.bats) |*bat| if (bat.phase != .none) return true;
    for (&self.ends) |*end| if (end.live) return true;
    return false;
}

pub fn ringed(self: *const Ward) usize {
    var n: usize = 0;
    for (&self.bats) |*bat| n += @intFromBool(bat.phase == .ring);
    return n;
}

pub fn step(self: *Ward, bats: *Bats, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const heavy = context.held == .bats and player.mode == .attack;
    self.charging = heavy and player.move == .charge;
    if (!self.charging) self.full_at = null;
    const warding = heavy and player.spec().motion == .ward;
    if ((warding or self.charging) and player.mode_ticks >= born_from) self.grow(scene);
    self.whirl();
    for (&self.ends) |*end| if (end.live and scene.tick -% end.tick >= end_ticks) {
        end.live = false;
    };
    const n = self.ringed();
    if (n > 0 and !self.charging and !warding and Bites.age_of(scene.tick, self.until) != null) {
        self.empty();
        return bats.scatter(context, n, true);
    }
    for (&self.spared) |*ticks| ticks.* -|= 1;
    self.dart_wait -|= 1;
    // let go at full they all go into the rush (Rush.begin), none to a foe
    const rushing = heavy and player.move == .charged;
    if (n > 0 and !self.charging and !rushing) self.guard(scene);
    for (&self.bats, 0..) |*bat, b| {
        if (bat.phase == .strike) self.strike(bats, context, bat, b);
    }
}

/// nothing of the ward left, a spent bat's burst neither
pub fn clear(self: *Ward) void {
    self.empty();
    for (&self.ends) |*end| end.live = false;
}

/// every bat gone from the ring (into the rush, or off once it runs out)
pub fn empty(self: *Ward) void {
    for (&self.bats) |*bat| bat.phase = .none;
    self.charging = false;
    self.full_at = null;
}

// the bats the press has called so far: ten tapped, thirty by the end of the hold
fn grow(self: *Ward, scene: Scene) void {
    const player = scene.player;
    self.level = @as(u8, player.gain) + 1;
    const ticks = player.mode_ticks - born_from;
    const wanted = if (self.charging) held_bats(ticks) else @min(tap_bats, ticks + 1);
    const n = self.ringed();
    if (ticks == 0) self.called = @intCast(n);
    const charged = player.mode_ticks >= fight_form_vampire_bats.full;
    if (self.charging and n == most and charged and self.full_at == null) {
        self.full_at = scene.tick;
        scene.play_at(.vamp_ward_full, player.feet_middle()[0]);
    }
    if (self.called >= wanted or n == most) return;
    const price: u32 = if (self.called < tap_bats) bat_mana else more_mana;
    if (scene.vitals.mana < price) {
        if (ticks % dry_every == 0) player.events.no_mana = true;
        return;
    }
    scene.vitals.mana -= price;
    self.until = scene.tick +% life_ticks;
    self.called += 1;
    for (&self.bats) |*bat| if (bat.phase == .none) {
        bat.* = .{ .phase = .ring, .since = scene.tick };
        break;
    };
    // a wing beat for every third
    if (n % 3 != 0) return;
    const rise: i8 = @intCast(n * 2);
    scene.play_pitched(.vamp_ward_wing, player.feet_middle()[0], Mixer.full, rise);
}
const dry_every = 30;

fn held_bats(ticks: u32) usize {
    var n: usize = 0;
    while (n < most and ticks * most >= n * hold_grow_ticks) n += 1;
    return n;
}

/// how full the charge is, 0 to 1: the bats it holds (it stops where the mana ends) and the last
/// ones on their way in
pub fn filled(self: *const Ward, held_ticks: u32) f64 {
    const grown = vampire_ink.float(self.ringed()) / most;
    const ticks = @as(f64, @floatFromInt(held_ticks)) / fight_form_vampire_bats.full;
    return std.math.clamp(@min(grown, ticks), 0, 1);
}

// the ring turns on, wider once let out
fn whirl(self: *Ward) void {
    const want: f32 = if (self.charging) 0 else 1;
    self.loose += std.math.clamp(want - self.loose, -loosen, loosen);
    for (&self.turned, 0..) |*turned, k| {
        turned.* += @floatCast(self.ring(k).turn / Bats.tick_frames);
        if (turned.* > std.math.tau) turned.* -= std.math.tau;
        if (turned.* < -std.math.tau) turned.* += std.math.tau;
    }
}

fn size(self: *const Ward) swarm.Size {
    return .of(self.level);
}

/// ring `k` between its held and its free shape
pub fn ring(self: *const Ward, k: usize) path.Ring {
    const held = path.held_ring(k, self.size());
    const free = path.free_ring(k, self.size());
    return .{
        .rx = vampire_ink.lerp(held.rx, free.rx, self.loose),
        .ry = vampire_ink.lerp(held.ry, free.ry, self.loose),
        .up = vampire_ink.lerp(held.up, free.up, self.loose),
        .turn = vampire_ink.lerp(held.turn, free.turn, self.loose),
    };
}

/// ring bat `b`'s angle
pub fn angle(self: *const Ward, b: usize) f64 {
    const k = b / path.a_ring;
    return path.angle(b, self.turned[k]) + vampire_ink.float(k);
}

/// ring bat `b` round `feet` (px)
pub fn slot(self: *const Ward, b: usize, feet: [2]f32, tick: u32) [2]f64 {
    const clock = Bats.frames_of(tick);
    const bob = trig.sin(clock * 0.5 + vampire_ink.float(b)) * 1.4;
    const a = self.angle(b);
    return path.slot(self.ring(b / path.a_ring), feet[0], feet[1], a, bob, 1);
}

// who comes near: a mob walking in first, a shot, then a mob in reach
fn guard(self: *Ward, scene: Scene) void {
    const feet = scene.player.feet_middle();
    const mobs = scene.mobs;
    const near = fixed.box_about(feet, ring_sizes[self.level - 1]);
    var dart: ?usize = null;
    var dart_far: f32 = 1;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or self.spared[i] > 0) continue;
        if (fixed.overlaps(near, mobs.body_of(i))) {
            self.send(scene, .contact, @intCast(i), Bats.target(mobs, i, feet, 0));
            continue;
        }
        const off = fixed.to_float(mobs.middle(i) - feet);
        const far = within(off, reaches[self.level - 1]);
        if (far > dart_far) continue;
        dart = i;
        dart_far = far;
    }
    self.meet_shot(scene, feet);
    const i = dart orelse return;
    if (self.dart_wait > 0) return;
    self.dart_wait = dart_every;
    self.send(scene, .dart, @intCast(i), Bats.target(mobs, i, feet, 0));
}

// the share of the reach `off` lies at, squared
fn within(off: [2]f32, reach: [2]f32) f32 {
    const x = off[0] / reach[0];
    const y = off[1] / reach[1];
    return x * x + y * y;
}

fn meet_shot(self: *Ward, scene: Scene, feet: @Vector(2, i32)) void {
    for (0..scene.shots.n) |i| {
        if (!threatens(scene, i)) continue;
        if (!fixed.within(scene.shots.ground(i), feet, shot_reach)) continue;
        const at = shot_point(scene.shots, i);
        if (self.met(at)) continue;
        self.send(scene, .shot, 0, at);
    }
}

fn threatens(scene: Scene, i: usize) bool {
    return scene.shots.side[i] == .mob and !scene.shots.lodged(i);
}

fn shot_point(shots: *const Shots, i: usize) Bats.Point {
    const ground = fixed.to_float(shots.ground(i));
    return .{
        .x = ground[0],
        .ground = ground[1],
        .up = ground[1] - fixed.float_of(shots.pos[i][1]),
    };
}

// a bat already flies at the shot there
fn met(self: *const Ward, at: Bats.Point) bool {
    for (&self.bats) |*bat| {
        if (bat.phase != .strike or bat.kind != .shot) continue;
        if (@abs(bat.to.x - at.x) + @abs(bat.to.ground - at.ground) < shot_apart) return true;
    }
    return false;
}

// the ring bat nearest `to` leaves for it
fn send(self: *Ward, scene: Scene, kind: Strike, mob: u8, to: Bats.Point) void {
    const feet = fixed.to_float(scene.player.feet_middle());
    const goal = to.shown();
    var best: ?usize = null;
    var best_far: f64 = std.math.floatMax(f64);
    for (&self.bats, 0..) |*bat, b| {
        if (bat.phase != .ring or scene.tick -% bat.since < entry_ticks) continue;
        const at = self.slot(b, feet, scene.tick);
        const far = trig.hypot(at[0] - goal[0], at[1] - goal[1]);
        if (far >= best_far) continue;
        best = b;
        best_far = far;
    }
    const b = best orelse return;
    const at = self.slot(b, feet, scene.tick);
    const x: f32 = @floatCast(at[0]);
    const up: f32 = @floatCast(feet[1] - at[1]);
    self.bats[b] = .{
        .phase = .strike,
        .kind = kind,
        .since = scene.tick,
        .mob = mob,
        .from = .{ .x = x, .ground = feet[1], .up = up },
        .to = to,
    };
    if (kind != .shot) self.spared[mob] = spared_ticks;
    scene.play_at(.vamp_ward_dart, fixed.from_float(x));
}

/// where a striking bat is at `tick`: faster and faster, on a low arch
pub fn striking(bat: *const Bat, tick: u32) Bats.Point {
    const share = Bats.frames_of(tick -% bat.since) / Bats.frames_of(strike_ticks(bat.kind));
    return bat.from.toward(bat.to, vampire_ink.ease_in(share), 6);
}

fn strike(self: *Ward, bats: *Bats, context: Context, bat: *Bat, b: usize) void {
    const scene = context.scene;
    const mobs = scene.mobs;
    const from = scene.player.feet_middle();
    const hunts = bat.kind != .shot and mobs.alive(bat.mob);
    if (hunts) bat.to = Bats.target(mobs, bat.mob, from, 0);
    const shot = if (bat.kind == .shot) nearest_shot(scene, bat.to) else null;
    if (shot) |i| bat.to = shot_point(scene.shots, i);
    if (scene.tick -% bat.since < strike_ticks(bat.kind)) return;

    bat.phase = .none;
    self.ends[self.next_end] = .{
        .live = true,
        .tick = scene.tick,
        .kind = bat.kind,
        .at = bat.to,
        .seed = @intCast(b),
    };
    self.next_end = (self.next_end + 1) % end_most;
    if (shot) |i| {
        scene.shots.kill(i);
        scene.play_at(.vamp_ward_catch, fixed.from_float(bat.to.x));
    }
    if (!hunts) return;
    const spec = class.spec(.bats, .heavy);
    const whole = combat.leveled(spec.damage, @intCast(self.level - 1));
    const damage = whole / fight_form_vampire_bats.ward_share;
    const i = bat.mob;
    fight_hit.hit_objects(scene, scene.mobs.body_of(i), .flown);
    const wounds = Bites.wounds(scene, i);
    const bit = bats.bites.land(scene, i, bat.to, from, .{
        .damage = damage,
        .poise = spec.poise,
        .seed = b * 7 + 2,
    });
    if (!bit) return;
    if (wounds > 0) bats.bites.drink(scene, i, bat.to, 1, 1, 0);
    if (bat.kind != .contact) return;
    const way = fixed.unit(mobs.middle(i) - from);
    context.knocks.hurl(scene, i, way, throw_speed, Knocks.slam_harm(damage));
    scene.play_at(.vamp_ward_fling, mobs.middle(i)[0]);
}

fn nearest_shot(scene: Scene, at: Bats.Point) ?usize {
    var best: ?usize = null;
    var best_far: f32 = 2 * shot_apart;
    for (0..scene.shots.n) |i| {
        if (!threatens(scene, i)) continue;
        const point = shot_point(scene.shots, i);
        const far = @abs(point.x - at.x) + @abs(point.ground - at.ground);
        if (far >= best_far) continue;
        best = i;
        best_far = far;
    }
    return best;
}
