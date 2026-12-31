//! the zombie's crows: each on its own way round him, a free one dives at who comes for him

// as picked: agent/workfiles/art/zombie/crowring.py; a frame is two ticks
birds: [crow_ways.most_birds]Bird = @splat(.{}),
fallen: [fallen_most]Fallen = @splat(.{}),
next_fallen: u8 = 0,
/// the ground they fly round, a little behind him
at: [2]f32 = .{ 0, 0 },
level: u2 = 1,
/// 1: up and away, nobody sees them; 0: about him
gone: f32 = 1,
clock: u32 = 0,
/// pieces torn off so far: which one is next
taken: u8 = 0,
/// frames since the last dive began
since_dive: u16 = std.math.maxInt(u16),
/// frames till wings are heard again
wings_in: u8 = 0,

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const Scene = @import("../../Scene.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const fight_hit = @import("../../fight/hit.zig");
const fresh = @import("../../weapon/fresh.zig");
const crow_ways = @import("../../../art/form/zombie/crow_ways.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const Rng = @import("engine:Rng.zig");
const own_sounds = @import("own_sounds.zig");
const fight_form_zombie = @import("../../../fight/form/zombie.zig");

const Crows = @This();
const numbers = fight_form_zombie.crows;
const fallen_most = 5;

pub const View = enum { side, away, come };
/// the pictures of a view, in their order
pub const Pose = enum(u8) { up, mid, down, low, land, bow, stoop };
const State = enum { rounds, looks_down, stoops, pecks, home };

// a round of the wings, and how much higher it is on each beat
const beats = [_]Pose{ .up, .up, .mid, .down, .low, .down, .mid };
const bob = [_]f32{ 0, 1, 0, -1, -2, -1, 0 };
const beat_a_frame = 0.62;
// frames from one beat that is heard to the next: now and then, whichever bird it is
const wings_rest = 45;
const wings_wander = 90;

pub const Bird = struct {
    state: State = .rounds,
    /// frames in it, and how many it takes
    k: u16 = 0,
    n: u16 = 0,
    /// the clock it is back on its way at
    meets: u32 = 0,
    foe: u8 = 0,
    /// px in the world and off its ground: now, a frame ago, where its move began
    pos: [3]f32 = .{ 0, 0, 0 },
    was: [3]f32 = .{ 0, 0, 0 },
    from: [3]f32 = .{ 0, 0, 0 },
    /// of a round of the wings
    beat: f32 = 0,
    view: View = .side,
    pose: Pose = .mid,
    left: bool = false,
    load: ?u2 = null,
    kept: u16 = 0,
    /// the way of its dive, newest first
    trail: [trail_most][3]f32 = @splat(.{ 0, 0, 0 }),
    trail_n: u8 = 0,

    pub const trail_most = 5;

    fn goes(self: *Bird, state: State) void {
        self.state = state;
        self.k = 0;
        self.from = self.pos;
    }

    fn beats_on(self: *Bird, by: f32) void {
        self.beat += by;
        if (self.beat >= beats.len) self.beat -= beats.len;
    }

    // the way it went this frame says which side of it is seen
    fn looks(self: *Bird, to: [3]f32) void {
        const dx = to[0] - self.pos[0];
        const dy = to[1] - self.pos[1];
        const across = @abs(dx) > 0.6 * @abs(dy);
        const goes_off: View = if (dy < 0) .away else .come;
        self.view = if (across) .side else goes_off;
        if (@abs(dx) > 0.2) self.left = dx < 0;
    }

    /// where it is drawn at `half` of a frame
    pub fn drawn(self: *const Bird, half: bool) [3]f32 {
        if (!half) return self.pos;
        const middle = (vec(self.was) + vec(self.pos)) * splat(0.5);
        return middle;
    }

    /// px it rides higher on this beat
    pub fn rides(self: *const Bird) f32 {
        return switch (self.state) {
            .rounds, .home => bob[beat_of(self.beat)],
            .looks_down, .stoops, .pecks => 0,
        };
    }
};

/// what a crow let go
pub const Fallen = struct {
    what: u2 = 0,
    at: [3]f32 = .{ 0, 0, 0 },
    speed: f32 = 0,
    /// frames it lies, `lies` of them at most
    lain: u8 = lies,

    pub const lies = 22;
};

fn vec(at: [3]f32) @Vector(3, f32) {
    return at;
}

fn splat(share: f32) @Vector(3, f32) {
    return @splat(share);
}

fn beat_of(beat: f32) usize {
    return @intFromFloat(beat);
}

pub fn reset(self: *Crows) void {
    fresh.put(self);
}

/// none is to be seen and nothing of theirs lies about
pub fn asleep(self: *const Crows) bool {
    if (self.gone < 1) return false;
    for (&self.fallen) |*piece| if (piece.lain < Fallen.lies) return false;
    return true;
}

pub fn count(self: *const Crows) usize {
    return crow_ways.birds[self.level - 1];
}

/// after the player's update, every tick
pub fn step(self: *Crows, scene: Scene) void {
    const player = scene.player;
    const his = player.form == .zombie and player.mode != .morph;
    if (!his and self.asleep()) return;
    if (scene.tick % crow_ways.frame_ticks != 0) return;
    const comes = 1.0 / 45.0;
    const feet = fixed.to_float(player.feet_middle());
    if (his) {
        const level = player_form_zombie.body_level(player);
        if (self.gone == 1 or level != self.level) {
            for (&self.birds) |*bird| fresh.put(bird);
            self.level = level;
            self.at = feet;
        }
    }
    self.gone = std.math.clamp(self.gone + @as(f32, if (his) -comes else comes), 0, 1);
    self.clock +%= 1;
    self.since_dive +|= 1;
    self.wings_in -|= 1;
    self.follow(feet);
    if (his and self.gone == 0) self.pick(scene, feet);
    for (self.birds[0..self.count()], 0..) |*bird, nth| {
        bird.was = bird.pos;
        self.fly(scene, bird, nth, feet);
        // the first frame of them all: from nowhere to its place in no time
        if (self.gone == 1 - comes) bird.was = bird.pos;
    }
    self.fall(scene);
}

// they keep up with him late, never more than a few px
fn follow(self: *Crows, feet: [2]f32) void {
    const slack = 5;
    for (&self.at, feet) |*at, him| {
        at.* += (him - at.*) * 0.16;
        at.* = std.math.clamp(at.*, him - slack, him + slack);
    }
}

// its place on its way, further out and up while they come or leave
fn place(self: *const Crows, nth: usize, clock: u32) crow_ways.Point {
    var point = crow_ways.point(self.level, nth, clock);
    const wide = 1 + 2 * self.gone;
    point.at = .{
        self.at[0] + point.at[0] * wide,
        self.at[1] + point.at[1] * wide,
        point.at[2] + 110 * self.gone,
    };
    return point;
}

fn busy(bird: *const Bird) bool {
    return switch (bird.state) {
        .looks_down, .stoops, .pecks => true,
        .rounds, .home => false,
    };
}

// one with an empty beak on the foe's side of him, for a foe that comes and that no crow is at;
// at the last level a second one goes with the first, at another foe
fn pick(self: *Crows, scene: Scene, feet: [2]f32) void {
    const crows = self.birds[0..self.count()];
    var out: usize = 0;
    for (crows) |*bird| out += @intFromBool(busy(bird));
    const paired = self.level == crow_ways.levels and out == 1 and
        self.since_dive > 5 and self.since_dive < 22;
    const rested = out == 0 and self.since_dive >= numbers.rests[self.level - 1];
    if (!paired and !rested) return;

    var best: ?struct { bird: *Bird, foe: u8, cost: f32 } = null;
    for (0..scene.mobs.n) |i| {
        if (!comes_for_him(scene.mobs, i)) continue;
        const at = fixed.to_float(scene.mobs.feet(i));
        const away = distance(at, feet);
        if (away < numbers.near + 4 or away > numbers.far) continue;
        for (crows) |*bird| {
            if (busy(bird) and bird.foe == i) break;
        } else for (crows) |*bird| {
            if (bird.state != .rounds or bird.load != null) continue;
            if (!same_side(feet, .{ bird.pos[0], bird.pos[1] }, at)) continue;
            const cost = length(.{ bird.pos[0] - at[0], bird.pos[1] - at[1] });
            const reach = 138;
            if (cost > reach or (best != null and best.?.cost <= cost)) continue;
            best = .{ .bird = bird, .foe = @intCast(i), .cost = cost };
        }
    }
    const chosen = best orelse return;
    chosen.bird.foe = chosen.foe;
    chosen.bird.goes(.looks_down);
    own_sounds.crow(scene, "call", self.level, chosen.bird.pos);
    if (!paired) self.since_dive = 0;
}

// not one that has not seen him: a crow starts no fight
fn comes_for_him(mobs: *const Mobs, i: usize) bool {
    return mobs.alive(i) and !mobs.aloft(i) and !mobs.asleep(i) and mobs.state[i] != .patrol;
}

// px on the ground, a step up or down the view counts more
fn distance(a: [2]f32, b: [2]f32) f32 {
    return length(.{ a[0] - b[0], (a[1] - b[1]) * 1.4 });
}

fn length(way: [2]f32) f32 {
    return @sqrt(way[0] * way[0] + way[1] * way[1]);
}

fn unit(way: [2]f32) [2]f32 {
    const long = @max(length(way), 0.001);
    return .{ way[0] / long, way[1] / long };
}

// from the middle `him`, less than a good quarter round
fn same_side(him: [2]f32, a: [2]f32, b: [2]f32) bool {
    const to_a = unit(.{ (a[0] - him[0]) / 1.4, a[1] - him[1] });
    const to_b = unit(.{ (b[0] - him[0]) / 1.4, b[1] - him[1] });
    return to_a[0] * to_b[0] + to_a[1] * to_b[1] > -0.13;
}

fn fly(self: *Crows, scene: Scene, bird: *Bird, nth: usize, feet: [2]f32) void {
    const held = bird.pose;
    bird.k += 1;
    // the dive's streak outlives it by a frame
    if (bird.state != .stoops) {
        bird.trail_n = if (bird.k == 1) @min(bird.trail_n, Bird.trail_most - 1) else 0;
    }
    if (busy(bird) and (self.gone > 0 or lost(scene, bird, feet))) self.go_home(bird, nth);
    switch (bird.state) {
        .rounds => {
            bird.kept +|= 1;
            if (bird.load != null and bird.kept > numbers.carries) self.lets_go(bird);
            const now = self.place(nth, self.clock);
            // it glides with its wings half up
            const glides = !now.flaps and beats[beat_of(bird.beat)] == .mid;
            if (!glides) bird.beats_on(beat_a_frame);
            bird.looks(now.at);
            bird.pose = beats[beat_of(bird.beat)];
            bird.pos = now.at;
        },
        .looks_down => {
            // it stands on its wings
            const rises = 8;
            const share = @min(1, @as(f32, @floatFromInt(bird.k)) / 6);
            bird.pos = bird.from;
            bird.pos[2] += rises * ease.smoothstep(share);
            bird.view = .side;
            bird.pose = if (bird.k < 7) .land else .up;
            const foe = top_of(scene.mobs, bird);
            bird.left = foe[0] < bird.pos[0];
            if (bird.k >= 9) {
                bird.goes(.stoops);
                own_sounds.crow(scene, "stoop", self.level, bird.pos);
                const far = length(.{ foe[0] - bird.pos[0], foe[1] - bird.pos[1] });
                bird.n = @intFromFloat(std.math.clamp(@round(far / 8), 5, 12));
            }
        },
        .stoops => {
            const share = @as(f32, @floatFromInt(bird.k)) / @as(f32, @floatFromInt(bird.n));
            const to = top_of(scene.mobs, bird);
            bird.pos = between(feet, bird.from, to, 0.4 * ease.smoothstep(share) + 0.6 * share);
            bird.view = .side;
            bird.pose = .stoop;
            bird.left = to[0] < bird.from[0];
            std.mem.copyBackwards([3]f32, bird.trail[1..], bird.trail[0 .. Bird.trail_most - 1]);
            bird.trail[0] = bird.pos;
            bird.trail_n = @min(bird.trail_n + 1, Bird.trail_most);
            if (bird.k >= bird.n) {
                const from = bird.from;
                bird.goes(.pecks);
                bird.from = from;
                self.peck(scene, bird);
            }
        },
        .pecks => {
            // held up by its wings, the head goes down, once, twice, three times
            const round = 7;
            bird.pos = top_of(scene.mobs, bird);
            const bows = bird.k % round < 3;
            bird.view = .side;
            bird.pose = if (bows) .bow else .land;
            if (!bows) bird.pos[2] += 2;
            const pecks = numbers.pecks[self.level - 1];
            if (bird.k % round == 0 and bird.k / round < pecks) self.peck(scene, bird);
            if (bird.k >= round * @as(u16, pecks) - 2) {
                bird.load = @intCast(self.taken % 3);
                self.taken +%= 1;
                bird.kept = 0;
                shed(scene, bird, 3);
                own_sounds.crow(scene, "tear", self.level, bird.pos);
                self.go_home(bird, nth);
            }
        },
        .home => {
            const share = @as(f32, @floatFromInt(bird.k)) / @as(f32, @floatFromInt(bird.n));
            const to = self.place(nth, bird.meets).at;
            const s = ease.smoothstep(share);
            var next = between(feet, bird.from, to, s);
            // up first, then down to its place
            next[2] += 15 * 4 * share * (1 - share);
            bird.beats_on(0.95);
            bird.looks(next);
            bird.pose = beats[beat_of(bird.beat)];
            bird.pos = next;
            if (bird.k >= bird.n) bird.goes(.rounds);
        },
    }
    switch (bird.state) {
        .rounds, .home, .looks_down => clear_of(feet, bird),
        .stoops, .pecks => {},
    }
    const beats_down = !busy(bird) and bird.pose == .down and held != .down;
    if (beats_down and self.wings_in == 0) {
        self.wings_in = @intCast(wings_rest + Rng.hash(scene.tick, @intCast(nth)) % wings_wander);
        own_sounds.crow(scene, "wing", self.level, bird.pos);
    }
}

// it fell, or it is his now
fn lost(scene: Scene, bird: *const Bird, feet: [2]f32) bool {
    if (!scene.mobs.alive(bird.foe) or scene.mobs.aloft(bird.foe)) return true;
    return distance(fixed.to_float(scene.mobs.feet(bird.foe)), feet) < numbers.near - 7;
}

fn go_home(self: *const Crows, bird: *Bird, nth: usize) void {
    bird.goes(.home);
    const to = self.place(nth, self.clock + 30).at;
    const far = length(.{ to[0] - bird.pos[0], to[1] - bird.pos[1] });
    bird.n = @intFromFloat(std.math.clamp(@round(far / 2.8), 26, 40));
    // it flies its first frame of the way home in this one
    bird.meets = self.clock + bird.n - 1;
}

// on top of the foe, on the side it came from
fn top_of(mobs: *const Mobs, bird: *const Bird) [3]f32 {
    const feet = fixed.to_float(mobs.feet(bird.foe));
    const ground = mobs.foot_y(bird.foe);
    const half = fixed.float_of(ground - mobs.middle(bird.foe)[1]);
    const side: f32 = if (bird.from[0] < feet[0]) -1 else 1;
    const up = std.math.clamp(1.7 * half, 10, 40);
    return .{ feet[0] + side * 4, fixed.float_of(ground) + 0.8, up };
}

// round him, never across him
fn between(him: [2]f32, a: [3]f32, b: [3]f32, share: f32) [3]f32 {
    const to_a = [2]f32{ (a[0] - him[0]) / 1.4, a[1] - him[1] };
    const to_b = [2]f32{ (b[0] - him[0]) / 1.4, b[1] - him[1] };
    const from = trig.atan2(to_a[1], to_a[0]);
    const whole = trig.atan2(to_b[1], to_b[0]) - from;
    // the short way round
    const turn = whole - std.math.tau * @round(whole / std.math.tau);
    const angle = from + turn * share;
    const long = length(to_a) + (length(to_b) - length(to_a)) * share;
    return .{
        him[0] + @as(f32, @floatCast(trig.cos(angle))) * long * 1.4,
        him[1] + @as(f32, @floatCast(trig.sin(angle))) * long,
        a[2] + (b[2] - a[2]) * share,
    };
}

// no feather over him: pushed out from his middle on the view
fn clear_of(him: [2]f32, bird: *Bird) void {
    const clear = 38;
    const breast = 10;
    const dx = (bird.pos[0] - him[0]) / 1.15;
    const dy = bird.pos[1] - bird.pos[2] - (him[1] - breast);
    const far = @max(length(.{ dx, dy }), 1);
    if (far >= clear) return;
    bird.pos[0] += dx * (clear / far - 1) * 1.15;
    bird.pos[1] += dy * (clear / far - 1);
}

fn peck(self: *const Crows, scene: Scene, bird: *const Bird) void {
    own_sounds.crow(scene, "peck", self.level, bird.pos);
    const from = fixed.from_floats(.{ bird.from[0], bird.from[1] });
    fight_hit.mob_bump(scene, bird.foe, numbers.harm, from, 4);
    scene.mobs.jolted[bird.foe] = scene.tick;
}

fn shed(scene: Scene, bird: *const Bird, feathers: usize) void {
    const at = fixed.from_floats(.{ bird.pos[0], bird.pos[1] + 1 });
    scene.parts.burst(.plume, at, bird.pos[2] + 2, feathers, 0.6, 0.4);
}

fn lets_go(self: *Crows, bird: *Bird) void {
    const side: f32 = if (bird.left) -5 else 5;
    self.fallen[self.next_fallen] = .{
        .what = bird.load.?,
        .at = .{ bird.pos[0] + side, bird.pos[1], @max(1, bird.pos[2] - 2) },
        .lain = 0,
    };
    self.next_fallen = (self.next_fallen + 1) % fallen_most;
    bird.load = null;
}

fn fall(self: *Crows, scene: Scene) void {
    for (&self.fallen) |*piece| {
        if (piece.lain >= Fallen.lies) continue;
        if (piece.at[2] <= 0) {
            if (piece.lain == 0) own_sounds.crow(scene, "drop", self.level, piece.at);
            piece.lain += 1;
            continue;
        }
        piece.speed += 0.3;
        piece.at[0] += 0.3;
        piece.at[2] = @max(0, piece.at[2] - piece.speed);
    }
}

test {
    _ = @import("test_crows.zig");
}
