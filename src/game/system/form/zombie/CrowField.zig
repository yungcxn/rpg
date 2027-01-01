//! the crows before the butcher: who lives is driven off by them all, the dead man walks in

// as picked: agent/workfiles/art/zombie/morph_gate.py alive_; a frame is two ticks
phase: Phase = .sits,
/// ticks in it
age: u16 = 0,
clock: u32 = 0,
/// ticks until the old one asks again who comes
hushed: u16 = 0,
/// the side of it he is on
south: bool = true,
/// nobody is held up in it
is_open: bool = false,
/// where he was as they went for him, subpixels, and the px they drive him
taken: @Vector(2, i32) = .{ 0, 0 },
driven: f32 = 0,
birds: [birds_most]Bird = at_home,

const CrowField = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const Rng = @import("engine:Rng.zig");
const arm_sound = @import("../../weapon/arm_sound.zig");
const shambles = @import("../../../overworld/things/shambles.zig");
const Scene = @import("../../Scene.zig");
const form_gate = @import("../gate.zig");

pub const Phase = enum {
    /// nobody is near
    sits,
    /// somebody is: every head turns
    looks,
    /// one black wall that comes at who lives
    drives,
    settles,
    /// they make room, one rides with him
    parts,
};

/// in the order of their pictures
pub const Pose = enum(u8) { sit, look, bow, fluff, up, mid, down, low, land };

const box = shambles.way.box;
/// px: wall and trees stand on this row
pub const foot: [2]i32 = .{ shambles.way.middle[0], box[1] + box[3] - 3 };
pub const frame_ticks = 2;

// px off its foot: the field's two edges, and how far it goes to each side
const south_edge = 27;
const north_edge = -10;
const wide = 62;
// px from an edge: they look at him, they go for him, he has left it
const looks_px = 23;
const goes_px = 11;
const gone_px = 50;
// farther off nothing of it is seen or heard
const asleep_px = 420;

// frames
const strike_frames = 7;
const drive_frames = 30;
const turns_at = 16;
const settle_frames = 30;
const stand_frames = 10;
const part_frames = 8;
/// px they drive a man at least, and how far from the edge he ends
const drives_px = 28;
const ends_px = 22;

// frames after they let go or close up that the first, the most, the last are down
const lands_at = [_]u16{ 18, 21, 24 };
// frames it has sat on his shoulder as it speaks to him
const speaks_at = 8;
// he who walks to and fro before them is asked once
const asks_again_ticks = 360;
const wander_most = 5;
const take_salt = 0x0C80;

// px off its foot, y down, and off the ground: the last four sit in the dead trees
const homes = [_][3]f32{
    .{ -46, 10, 0 }, .{ -37, 21, 0 },   .{ -31, 6, 0 },    .{ -24, 16, 0 },  .{ -16, 8, 0 },
    .{ -9, 18, 0 },  .{ -3, 7, 0 },     .{ 4, 16, 0 },     .{ 10, 6, 0 },    .{ 16, 19, 0 },
    .{ 23, 10, 0 },  .{ 30, 21, 0 },    .{ 36, 8, 0 },     .{ 44, 17, 0 },   .{ -20, 25, 0 },
    .{ 20, 27, 0 },  .{ 0, 26, 0 },     .{ -42, -2, 0 },   .{ 41, -3, 0 },   .{ 12, -3, 0 },
    .{ -12, -2, 0 }, .{ -55, 2.6, 30 }, .{ -45, 2.6, 27 }, .{ 47, 3.6, 28 }, .{ 57, 3.6, 31 },
};
pub const birds_most = homes.len;
const on_ground = birds_most - 4;
/// the one that rides with him
pub const rider = 4;
// px beside him, and up: his shoulder
const shoulder = [2]f32{ 11, 15 };

const at_home = blk: {
    var birds: [birds_most]Bird = undefined;
    for (&birds, 0..) |*bird, nth| bird.* = .born(nth);
    break :blk birds;
};

pub const Bird = struct {
    act: Act = .sits,
    /// px in the world, y down the ground, and off it: now, a frame ago, where its flight began
    pos: [3]f32,
    was: [3]f32,
    from: [3]f32,
    left: bool,
    /// frames in its flight, below 0 it waits, and how many it takes, px it rises on the way
    k: i16 = 0,
    n: i16 = 1,
    arc: f32 = 0,
    /// px it sinks as it lands
    dip: f32 = 0,
    /// px it has gone aside from its place
    aside: f32 = 0,

    pub const Act = enum { sits, rides, flies_home, flies_to_him, flies_at_him, harries };

    fn born(nth: usize) Bird {
        const home = homes[nth];
        const at = [3]f32{ home[0] + foot[0], home[1] + foot[1], home[2] };
        return .{ .pos = at, .was = at, .from = at, .left = nth % 2 == 0 };
    }

    fn flies(self: *Bird, act: Act, frames: usize, arc: f32, waits: usize) void {
        self.act = act;
        self.from = self.pos;
        self.k = -@as(i16, @intCast(waits));
        self.n = @intCast(frames);
        self.arc = arc;
    }

    /// where it is drawn at `half` of a frame
    pub fn drawn(self: *const Bird, half: bool) [3]f32 {
        if (!half) return self.pos;
        return (vec(self.was) + vec(self.pos)) * @as(@Vector(3, f32), @splat(0.5));
    }

    /// it has gone to his shoulder
    fn is_his(self: *const Bird) bool {
        return self.act == .rides or self.act == .flies_to_him;
    }

    pub fn is_up(self: *const Bird) bool {
        return switch (self.act) {
            .sits, .rides => false,
            .flies_home, .flies_to_him, .flies_at_him => self.k > 0,
            .harries => true,
        };
    }
};

fn vec(at: [3]f32) @Vector(3, f32) {
    return at;
}

/// he, as the crows have him before them
const Him = struct {
    /// px off its foot
    at: [2]f32,
    /// px from the field's edge, below 0 he is in it
    gap: f32,
    south: bool,
    is_dead: bool,
    is_free: bool,
    /// one may sit on him
    is_calm: bool,

    fn of(scene: Scene) Him {
        const player = scene.player;
        const at = fixed.to_float(player.feet_middle());
        const off = [2]f32{ at[0] - foot[0], at[1] - foot[1] };
        const middle = box[1] + box[3] / 2 - foot[1];
        const south = off[1] > middle;
        const ahead = if (south) off[1] - south_edge else north_edge - off[1];
        const held = scene.grip.* != null or player.grip != null;
        return .{
            .at = off,
            .gap = @max(ahead, @abs(off[0]) - wide),
            .south = south,
            .is_dead = player.form == .zombie and player.mode != .morph,
            .is_free = !held and player.mode != .morph,
            .is_calm = switch (player.mode) {
                .idle, .walk, .run, .swap => player.grip == null,
                .roll, .attack, .morph => false,
            },
        };
    }
};

/// shut, every bird in its place
pub fn reset(self: *CrowField, scene: Scene) void {
    self.phase = .sits;
    self.age = 0;
    self.is_open = false;
    for (&self.birds, 0..) |*bird, nth| bird.* = .born(nth);
    shambles.way.close(scene.solid, true);
}

/// after the player and the mobs, every tick
pub fn step(self: *CrowField, scene: Scene) void {
    self.hushed -|= 1;
    const him: Him = .of(scene);
    if (@max(@abs(him.at[0]), @abs(him.at[1])) > asleep_px) {
        if (self.phase == .drives) let_go(scene, self.south);
        if (self.phase != .sits) self.reset(scene);
        return;
    }
    if (self.next(him)) |phase| self.enter(scene, phase, him);
    if (self.phase == .drives) self.drive(scene);
    if (self.clock % frame_ticks == 0) self.frame(scene, him);
    self.bar(scene);
    self.clock +%= 1;
    self.age +|= 1;
}

// null: it goes on as it is
fn next(self: *const CrowField, him: Him) ?Phase {
    const frames = self.age / frame_ticks;
    const strikes = !him.is_dead and him.is_free and him.gap <= goes_px;
    return switch (self.phase) {
        .sits => if (him.gap <= looks_px) .looks else null,
        .looks => {
            if (strikes) return .drives;
            if (him.gap > looks_px) return .sits;
            const stood = him.gap <= goes_px and frames >= stand_frames;
            return if (him.is_dead and stood) .parts else null;
        },
        .drives => if (frames >= strike_frames + drive_frames) .settles else null,
        .settles => if (frames >= settle_frames) .sits else null,
        .parts => {
            if (strikes) return .drives;
            return if (him.gap > gone_px or !him.is_dead) .settles else null;
        },
    };
}

fn enter(self: *CrowField, scene: Scene, phase: Phase, him: Him) void {
    const was = self.phase;
    self.phase = phase;
    self.age = 0;
    switch (phase) {
        .sits => if (was == .settles) {
            if (him.is_dead) says(scene, "shut") else says(scene, "calm");
        },
        .looks => {
            if (self.hushed == 0) says(scene, "looks");
            self.hushed = asks_again_ticks;
        },
        .drives => {
            self.rise(scene, him);
            self.hushed = asks_again_ticks;
            says(scene, "rises_great");
        },
        .settles => {
            if (was == .drives) {
                let_go(scene, self.south);
                says(scene, "lets");
            }
            if (self.birds[rider].is_his()) says(scene, "leaves");
            for (&self.birds, 0..) |*bird, nth| {
                if (bird.act == .sits and bird.aside == 0) continue;
                bird.aside = 0;
                bird.flies(.flies_home, 18 + nth % 6, 10, nth % 5);
            }
        },
        .parts => {
            says(scene, "aside");
            for (self.birds[0..on_ground], homes[0..on_ground], 0..) |*bird, home, nth| {
                const in_his_way = 15;
                if (@abs(home[0]) >= in_his_way or bird.aside != 0) continue;
                goes_aside(bird, if (home[0] >= 0) 11 else -11, nth * 5 % 14);
            }
        },
    }
}

// where the field is, by its label in recipe/form/zombie/crow_field.zig
fn says(scene: Scene, comptime label: []const u8) void {
    says_from(scene, label, .{ foot[0], foot[1] });
}

fn says_from(scene: Scene, comptime label: []const u8, at: [2]f32) void {
    const take = Rng.hash(scene.tick, take_salt) & 1;
    const sound = arm_sound.id("crow_field_" ++ label, 0, take);
    arm_sound.heard(scene, sound, at, scene.wander(wander_most));
}

fn goes_aside(bird: *Bird, px: f32, waits: usize) void {
    bird.aside += px;
    bird.flies(.flies_home, 9, 5, waits);
}

// the nearest are the first at him
fn rise(self: *CrowField, scene: Scene, him: Him) void {
    const player = scene.player;
    self.south = him.south;
    self.taken = player.pos;
    self.driven = @max(drives_px, ends_px - him.gap);
    player.set_mode(.idle);
    player.knock = .{ 0, 0 };
    player.ledge_hop = null;
    player.dir = if (him.south) .up else .down;
    scene.juice.shake = @max(scene.juice.shake, 1);

    for (&self.birds, 0..) |*bird, nth| {
        var nearer: usize = 0;
        const far = away(bird, him);
        for (&self.birds, 0..) |*other, its| {
            const its_far = away(other, him);
            nearer += @intFromBool(its_far < far or (its_far == far and its < nth));
        }
        bird.flies(.flies_at_him, strike_frames, 5, nearer / 3);
    }
}

fn away(bird: *const Bird, him: Him) f32 {
    const dx = bird.pos[0] - foot[0] - him.at[0];
    const dy = bird.pos[1] - foot[1] - him.at[1];
    return dx * dx + dy * dy;
}

// he is theirs until they have him out of it
fn drive(self: *const CrowField, scene: Scene) void {
    const player = scene.player;
    const since = @as(f32, @floatFromInt(self.age)) - strike_frames * frame_ticks;
    const share = std.math.clamp((since + 1) * (1.0 / @as(f32, drive_frames * frame_ticks)), 0, 1);
    const sways: f32 = if (since < 0) 0 else @floatCast(2 * trig.sin(since * 0.5));
    const down = self.driven * share;
    const off = fixed.from_floats(.{ sways, if (self.south) down else -down });
    player.move_to(self.taken + off, scene.solid);
    if (since >= turns_at * frame_ticks) player.dir = if (self.south) .down else .up;
    player.grip = .{ .flash = false, .kept = true };
}

fn let_go(scene: Scene, south: bool) void {
    const held = scene.player.grip orelse return;
    if (!held.kept) return;
    scene.player.grip = null;
    scene.player.dir = if (south) .down else .up;
}

fn frame(self: *CrowField, scene: Scene, him: Him) void {
    const frames = self.age / frame_ticks;
    switch (self.phase) {
        .drives => if (frames >= strike_frames) {
            if (frames == strike_frames) says(scene, "wall");
            if (frames == strike_frames + turns_at) says(scene, "turned");
            const at = scene.player.feet_middle();
            if (frames % 3 == 0) scene.parts.burst(.plume, at, 12, 2, 1.1, 0.8);
            if (frames % 8 == 2) scene.juice.shake = @max(scene.juice.shake, 2);
        },
        .looks, .parts => if (him.is_dead) self.make_room(scene, him, frames),
        .settles => {
            if (frames == lands_at[0]) says(scene, "lands1");
            if (frames == lands_at[1] or frames == lands_at[2]) says(scene, "lands2");
        },
        .sits => {},
    }
    for (&self.birds, 0..) |*bird, nth| self.fly(scene, bird, nth, him);
}

// nobody is trodden on; one comes along as long as he goes quietly
fn make_room(self: *CrowField, scene: Scene, him: Him, frames: usize) void {
    for (self.birds[0..on_ground]) |*bird| {
        if (bird.act != .sits) continue;
        const dx = bird.pos[0] - foot[0] - him.at[0];
        const dy = bird.pos[1] - foot[1] - him.at[1];
        if (@abs(dx) >= 12 or @abs(dy) >= 9) continue;
        goes_aside(bird, if (dx >= 0) 15 else -15, 0);
        says_from(scene, "hop", .{ bird.pos[0], bird.pos[1] });
    }
    const one = &self.birds[rider];
    if (self.phase != .parts) return;
    const rides = one.is_his();
    if (rides and !him.is_calm) {
        says(scene, "leaves");
        return one.flies(.flies_home, 20, 10, 0);
    }
    if (one.act == .rides) {
        one.k +|= 1;
        if (one.k == one.n + speaks_at) says(scene, "near");
    }
    const may = one.act == .sits and him.is_calm and him.gap <= 0;
    if (rides or !may or frames < part_frames) return;
    one.flies(.flies_to_him, 16, 10, 0);
    says(scene, "up");
}

const Seat = struct { [3]f32, bool };

// where it wants to be, and whether it looks left there
fn seat(self: *const CrowField, bird: *const Bird, nth: usize, him: Him) Seat {
    const x = him.at[0] + foot[0];
    const y = him.at[1] + foot[1];
    switch (bird.act) {
        .sits, .flies_home => {
            const home = homes[nth];
            const at = [3]f32{ home[0] + foot[0] + bird.aside, home[1] + foot[1], home[2] };
            return .{ at, nth % 2 == 0 };
        },
        .rides, .flies_to_him => return .{ .{ x + shoulder[0], y + 0.6, shoulder[1] }, true },
        .flies_at_him, .harries => {
            const i: f32 = @floatFromInt(nth);
            const now: f32 = @floatFromInt(self.clock / frame_ticks % 0x1000);
            const dice = Rng.hash(@intCast(nth), 77);
            const across = part(dice) * 52 - 26 + 5 * wave(now * 0.5 + i);
            const before = part(dice >> 10) * 12 + 5;
            const tenths: f32 = @floatFromInt(nth * 21 % 300);
            const up = 6 + tenths * 0.1 + 3 * wave(now * 0.7 + i * 2);
            const at = [3]f32{ x + across, if (self.south) y - before else y + before, up };
            return .{ at, wave(now * 0.5 + i) <= 0 };
        },
    }
}

fn part(dice: u32) f32 {
    return @as(f32, @floatFromInt(dice & 1023)) * (1.0 / 1023.0);
}

fn wave(turn: f32) f32 {
    return @floatCast(trig.sin(turn));
}

fn fly(self: *const CrowField, scene: Scene, bird: *Bird, nth: usize, him: Him) void {
    bird.was = bird.pos;
    bird.dip *= 0.6;
    const to, const left = self.seat(bird, nth, him);
    const lands: Bird.Act = switch (bird.act) {
        .sits, .rides, .harries => {
            bird.pos = to;
            bird.left = left;
            return;
        },
        .flies_home => .sits,
        .flies_to_him => .rides,
        .flies_at_him => .harries,
    };
    bird.k += 1;
    if (bird.k <= 0) return;
    if (bird.k == 1 and lands != .harries) {
        const at = fixed.from_floats(.{ bird.pos[0], bird.pos[1] + 1 });
        scene.parts.burst(.plume, at, bird.pos[2] + 5, 1, 0.5, 0.4);
    }
    if (bird.k >= bird.n) {
        bird.act = lands;
        bird.pos = to;
        bird.left = left;
        if (lands != .harries) bird.dip = 2.2;
        if (lands == .rides) says(scene, "rides");
        return;
    }
    const share = @as(f32, @floatFromInt(bird.k)) / @as(f32, @floatFromInt(bird.n));
    const went = ease.smoothstep(share);
    const across = bird.pos[0];
    for (&bird.pos, bird.from, to) |*at, a, b| at.* = ease.lerp(a, b, went);
    bird.pos[2] += bird.arc * 4 * share * (1 - share);
    if (@abs(bird.pos[0] - across) > 0.3) bird.left = bird.pos[0] < across;
}

// open once they have made room; it shuts on nobody
fn bar(self: *CrowField, scene: Scene) void {
    const inside = form_gate.gap_to(box, scene.player.feet()) < 0;
    const lets = self.phase == .parts and self.age >= part_frames * frame_ticks;
    const stays = self.is_open and form_gate.crowded(scene, box);
    self.is_open = lets or inside or stays;
    shambles.way.close(scene.solid, !self.is_open);
}

pub const Shown = struct { pose: Pose, up: f32 };

const wings = [_]Pose{ .up, .mid, .down, .low, .down, .mid };
const bob = [_]f32{ 0, -1, 1, 2, 2, 1 };

/// as it is drawn: its picture, and px higher than it is; `him_x`: px in the world
pub fn shown(self: *const CrowField, nth: usize, him_x: f32) Shown {
    const bird = &self.birds[nth];
    const now = self.clock / frame_ticks + nth * 37;
    const beat = (now / 2 + nth) % wings.len;
    const flaps: Shown = .{ .pose = wings[beat], .up = bob[beat] };
    const sinks = -@round(bird.dip);
    return switch (bird.act) {
        .harries => flaps,
        .flies_home, .flies_to_him, .flies_at_him => {
            if (bird.k <= 0) return .{ .pose = .bow, .up = 0 };
            const opens = bird.k < 4 or bird.n - bird.k < 5;
            return if (bird.act != .flies_at_him and opens) .{ .pose = .land, .up = 0 } else flaps;
        },
        .sits => {
            if (self.phase == .looks) {
                const behind = (him_x < bird.pos[0]) == !bird.left;
                return .{ .pose = if (behind) .look else .sit, .up = sinks };
            }
            return idles(now + nth * 23, sinks);
        },
        .rides => idles(now + nth * 23, sinks),
    };
}

// it looks about, pecks, shakes its feathers, hops
fn idles(now: usize, sinks: f32) Shown {
    const round = now % 96;
    const pose: Pose = switch (round) {
        31...45, 61...65 => .look,
        71...74, 79...82 => .bow,
        89...93 => .fluff,
        else => .sit,
    };
    const hops: f32 = switch (round) {
        20, 21 => 2,
        19, 22 => 1,
        else => 0,
    };
    return .{ .pose = pose, .up = hops + sinks };
}

test {
    _ = @import("test_crow_field.zig");
}
