//! the cyborg's staff in the run: the leaps, the slam that pays for them, the burning leaves

// a move of this arm was made since the last reset: only then anything here can be live
awake: bool = false,
// presses that wait for their leap, the leaps in the staff, the most his level holds
asked: u8 = 0,
sum: u8 = 0,
most: u8 = 3,
// between two feet of the staff: a leap not yet in it
flies: bool = false,
// px ahead of where the move began and over the ground: he, where the flight or slam began
now: [2]f32 = .{ 0, 0 },
from: [2]f32 = .{ 0, 0 },
// px ahead: the staff's foot, the front of what he can not pass
foot: f32 = 0,
front: f32 = open,
// ticks the leaves of the staff burn on
fire: u16 = 0,
// the tick the fire left the staff
flared: ?u32 = null,
// from the foe the third level's fire struck to the next, px
bolt: ?[2][2]f32 = null,
caught: Caught = .{},
// the last slam, it outlives its move
slam: Slam = .{},
// the last hits, a new one takes the oldest's place
marks: [marks_most]Mark = @splat(.{}),
next_mark: u8 = 0,
// where the staff's foot broke the ground last
planted: ?Mark = null,
// the move's tick acted on last: a hit stop holds his tick, not the systems'
seen: ?Seen = null,
struck: Shots.Struck = .empty,

const Staff = @This();

const std = @import("std");
const trig = @import("engine:trig.zig");
const fixed = @import("engine:fixed.zig");
const recipe = @import("recipe");
const combat = @import("../../fight/combat.zig");
const Player = @import("../../Player.zig");
const Shots = @import("../../entity/Shots.zig");
const Dummy = @import("../../entity/Dummy.zig");
const Mobs = @import("../../entity/Mobs.zig");
const game_overworld = @import("../../overworld.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const world_grid = @import("../../world/grid.zig");
const fight_form_cyborg_staff = @import("../../fight/form/cyborg/staff.zig");
const fight_hit = @import("../fight/hit.zig");
const foe = @import("foe.zig");
const Caught = @import("Staff/Caught.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const Beat = fight_form_cyborg_staff.Beat;
const Spring = fight_form_cyborg_staff.Spring;

const open: f32 = 1000;
/// where the slam strikes before him, the first leaf past it, a leaf from the next
pub const mark_ahead = 26;
pub const leaf_first = 9;
pub const leaf_apart = [3]f32{ 11, 15, 11 };
const slam_ticks = 110;
// ticks a leaf stands up after the one before
const leaf_ticks = 4;
const burn_ticks = 60;
pub const mark_ticks = 30;
const marks_most = 8;
/// a leap from foot to foot, the first foot before him, the slam's way
const leap_px = 54;
const first_px = 30;
const slam_px = 28;
/// how far the burning stab reaches by level, and the third's bolt on from the foe it struck
const fire_reach = [3]i32{ 58, 76, 58 };
const bolt_reach = 90;
const bolt_leap = 80;
/// what a shot of the wheel does to whom it meets, by level: knocked down, thrown back, flung
const thrown_damage = [3]u16{ 0, 14, 10 };
/// over this nothing reaches him
const safe_lift = 10;
const leans_back = -128.0;
const leans_over = -52.0;
const upright = -100.0;
const grip = 20.0;

const Seen = struct { move: combat.Move, ticks: u32 };

pub const Slam = struct {
    live: bool = false,
    pays: bool = true,
    tick: u32 = 0,
    at: @Vector(2, i32) = .{ 0, 0 },
    dir: SheetStrip.Dir = .right,
    count: u8 = 0,
    level: u2 = 0,
};
pub const Mark = struct {
    live: bool = false,
    tick: u32 = 0,
    x: f32 = 0,
    y: f32 = 0,
    level: u2 = 0,
};

// each leap a note higher: at the plant, bent, and as its leaf stands up
const steps_up = struct {
    const plant = [5]recipe.Id{
        .cyborg_staff_plant1, .cyborg_staff_plant2, .cyborg_staff_plant3,
        .cyborg_staff_plant4, .cyborg_staff_plant5,
    };
    const leaf = [5]recipe.Id{
        .cyborg_staff_leaf1, .cyborg_staff_leaf2, .cyborg_staff_leaf3,
        .cyborg_staff_leaf4, .cyborg_staff_leaf5,
    };
    const bend = [5]recipe.Id{
        .cyborg_staff_bend1, .cyborg_staff_bend2, .cyborg_staff_bend3,
        .cyborg_staff_bend4, .cyborg_staff_bend5,
    };
};
const slams_down = [3]recipe.Id{ .cyborg_staff_slam1, .cyborg_staff_slam2, .cyborg_staff_slam3 };
const fires_again = [3]recipe.Id{
    .cyborg_staff_again1, .cyborg_staff_again2, .cyborg_staff_again3,
};

/// a respawn or a change back: nothing of a move left over
pub fn reset(self: *Staff, _: Context) void {
    if (!self.awake) return;
    self.awake = false;
    self.asked = 0;
    self.sum = 0;
    self.flies = false;
    self.now = .{ 0, 0 };
    self.from = .{ 0, 0 };
    self.foot = 0;
    self.front = open;
    self.fire = 0;
    self.flared = null;
    self.bolt = null;
    self.planted = null;
    self.seen = null;
    self.slam.live = false;
    for (&self.marks) |*one| one.live = false;
    for (&self.caught.shots) |*shot| shot.phase = .none;
}

/// heavy once more while he leaps: one leap more, up to his level's most
pub fn press(self: *Staff, context: Context, pressed: Player.Pressed) bool {
    if (context.scene.player.move != .heavy or pressed.press != .heavy) return false;
    const holds = @max(1, self.sum) + self.asked + @intFromBool(self.flies);
    if (holds < self.most and pressed.tick < Beat.strike + 4) self.asked += 1;
    return pressed.tick < Beat.strike + 4;
}

pub fn step(self: *Staff, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const fights = context.held == .staff and player.mode == .attack;
    if (!self.awake and !fights) return;
    self.awake = true;
    self.fire -|= 1;
    self.leaves(context);
    self.thrown(context);
    if (!fights) {
        self.seen = null;
        return;
    }
    const ticks = player.mode_ticks;
    if (self.seen) |last| if (last.move == player.move and last.ticks == ticks) return;
    const move = player.move;
    if (stab_of(move)) |which| {
        self.stab(context, ticks, which);
    } else if (move == .light4) {
        self.turning(context, ticks);
    } else if (move == .heavy) {
        self.leaping(context, ticks);
    } else if (move == fight_form_cyborg_staff.bends) {
        self.bending(scene, ticks);
    } else if (move == fight_form_cyborg_staff.springs) {
        self.springing(context, ticks);
    }
    self.seen = .{ .move = player.move, .ticks = player.mode_ticks };
    const lifted = player.arms.lift >= safe_lift * fixed.one;
    if (lifted) player.arms.guard.answer = .catches;
}

fn begin(self: *Staff, scene: Scene) void {
    self.asked = 0;
    self.flies = false;
    self.sum = 0;
    self.most = fight_form_cyborg_staff.leaps_most[scene.player.gain];
    self.now = .{ 0, 0 };
    self.from = .{ 0, 0 };
    self.look_ahead(scene);
    self.foot = @min(first_px, self.front - 6);
    self.struck = .empty;
}

fn leaping(self: *Staff, context: Context, at: u32) void {
    const scene = context.scene;
    const player = scene.player;
    var ticks = at;
    if (ticks == 0) self.begin(scene);
    const walled = self.front < open;
    if (ticks == Beat.flight and (walled or self.asked == 0)) ticks = Beat.rise;
    const late = ticks > Beat.rise and ticks < Beat.fall - 4 and self.asked > 0 and !walled;
    if (late) ticks = Beat.flight;
    if (at >= Beat.plant and ticks == Beat.flight) {
        self.asked -= 1;
        self.flies = true;
        self.from = self.now;
        self.look_ahead(scene);
        self.foot = @min(self.foot + leap_px, self.front - 6);
    } else if (at == Beat.rise) ticks = Beat.plant;
    if (ticks == Beat.rise) {
        self.from = self.now;
        self.rake(context);
    }
    if (ticks == Beat.plant) self.plant(context);
    player.mode_ticks = ticks;
    self.go(scene, self.place(ticks));
    if (ticks == Beat.strike + 28) scene.sounds.insert(.cyborg_staff_land);
    if (ticks == Beat.strike) self.land(context, !walled or self.asked == 0);
    // before a wall every press is a leap and a drop of its own
    if (ticks == Beat.strike + 4 and walled and self.asked > 0) {
        self.asked -= 1;
        self.from = self.now;
        player.mode_ticks = Beat.flight + 1;
    }
}

/// where the heavy's tick has him: px ahead of its start, px over the ground
fn place(self: *const Staff, ticks: u32) [2]f32 {
    const start: [2]f32 = .{ self.foot - 11, 5 };
    if (ticks < Beat.plant) return flown(.{ 0, 0 }, start, part(ticks, 0, Beat.plant), 1);
    if (ticks < Beat.flight) return self.on_pole(part(ticks, Beat.plant, Beat.flight));
    if (ticks < Beat.rise) {
        return flown(self.from, start, part(ticks, Beat.flight, Beat.rise), 7);
    }
    return self.slams(ticks);
}

fn slams(self: *const Staff, ticks: u32) [2]f32 {
    const far = @min(slam_px, self.front - 20 - self.from[0]);
    const top: f32 = @min(32, 12 + 6 * @as(f32, @floatFromInt(self.sum)) + self.from[1]);
    if (ticks < Beat.fall) {
        const u = part(ticks, Beat.rise, Beat.fall);
        const eased = 1 - (1 - u) * (1 - u) * (1 - u);
        return .{ self.from[0] + far * 0.7 * u, self.from[1] + (top - self.from[1]) * eased };
    }
    const u = @min(1, part(ticks, Beat.fall, Beat.strike));
    return .{ self.from[0] + far * (0.7 + 0.3 * u), top * (1 - u) };
}

fn part(ticks: u32, from: u32, to: u32) f32 {
    return @as(f32, @floatFromInt(ticks - from)) / @as(f32, @floatFromInt(to - from));
}

fn flown(a: [2]f32, b: [2]f32, u: f32, bow: f32) [2]f32 {
    return .{ a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u + 4 * bow * u * (1 - u) };
}

/// thrown up at first, slow over its top; before a wall he stays upright on it
fn on_pole(self: *const Staff, u: f32) [2]f32 {
    const end: f64 = if (self.front < open) upright else leans_over;
    const deg = leans_back + (end - leans_back) * (0.55 * u + 0.45 * u * (2 - u));
    const turn = deg * std.math.rad_per_deg;
    const ahead: f32 = @floatCast(trig.cos(turn) * grip);
    const up: f32 = @floatCast(-trig.sin(turn) * grip);
    const hand = 1 - 5 * u;
    return .{ self.foot + ahead + hand, up - 11 + 5 * u };
}

// moved to `to` along his facing, walls stop him: he comes down where he can stand
fn go(self: *Staff, scene: Scene, to: [2]f32) void {
    const player = scene.player;
    const way = to[0] - self.now[0];
    const units: i32 = @intFromFloat(@round(way * fixed.one));
    player.move_by(player.dir.way() * @as(@Vector(2, i32), @splat(units)), scene.solid);
    player.arms.lift = @intFromFloat(@round(@max(0, to[1]) * fixed.one));
    self.now = to;
}

/// the next body he can not leap over, or a wall
fn look_ahead(self: *Staff, scene: Scene) void {
    self.front = open;
    const mobs = scene.mobs;
    const sight = leap_px + slam_px;
    const lane = ahead_of(scene.player, 4, sight, 7);
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or foe.light(mobs, i)) continue;
        const body = mobs.body_of(i);
        if (!fixed.overlaps(lane, body)) continue;
        self.front = @min(self.front, self.now[0] + @max(6, near_side(scene.player, body)));
    }
    var far: i32 = 8;
    while (far < sight) : (far += 4) {
        const at = ahead_of(scene.player, far, far + 2, 3);
        if (world_grid.Tiles.first_solid_in(scene.solid, at) == null) continue;
        self.front = @min(self.front, self.now[0] + @as(f32, @floatFromInt(far)));
        return;
    }
}

fn near_side(player: *const Player, body: [4]i32) f32 {
    const feet = fixed.to_float(player.feet_middle());
    const box: [4]f32 = .{
        @floatFromInt(body[0]), @floatFromInt(body[1]),
        @floatFromInt(body[2]), @floatFromInt(body[3]),
    };
    return switch (player.dir) {
        .right => box[0] - feet[0],
        .left => feet[0] - box[0] - box[2],
        .down => box[1] - feet[1],
        .up => feet[1] - box[1] - box[3],
    };
}

/// whole px: from `from` to `to` before his feet, `side` to each side, as high as a body
pub fn ahead_of(player: *const Player, from: i32, to: i32, side: i32) [4]i32 {
    return ahead_at(player.feet_middle(), player.dir, from, to, side);
}

fn ahead_at(at: @Vector(2, i32), dir: SheetStrip.Dir, from: i32, to: i32, side: i32) [4]i32 {
    const x = @divFloor(at[0], fixed.one);
    const y = @divFloor(at[1], fixed.one);
    const long = to - from;
    return switch (dir) {
        .right => .{ x + from, y - side - 4, long, 2 * side + 4 },
        .left => .{ x - to, y - side - 4, long, 2 * side + 4 },
        .down => .{ x - side, y + from, 2 * side, long },
        .up => .{ x - side, y - to, 2 * side, long },
    };
}

fn plant(self: *Staff, context: Context) void {
    self.sum += 1;
    self.flies = false;
    context.scene.sounds.insert(steps_up.plant[self.sum - 1]);
    context.scene.sounds.insert(.cyborg_staff_lock);
    context.scene.sounds.insert(.cyborg_staff_soil);
    self.fire = 0;
    self.struck = .empty;
    const scene = context.scene;
    const near: i32 = @intFromFloat(self.foot - self.now[0]);
    const feet = fixed.to_float(scene.player.feet_middle());
    const way = fixed.to_float(fixed.from_px(scene.player.dir.way()));
    self.planted = .{
        .live = true,
        .tick = scene.tick,
        .x = feet[0] + way[0] * @as(f32, @floatFromInt(near)),
        .y = feet[1] + way[1] * @as(f32, @floatFromInt(near)),
        .level = scene.player.gain,
    };
    self.strike(&self.struck, context, ahead_of(scene.player, near - 6, near + 8, 8), 3, 1, .none);
}

// his foot as he leaves the pole, at the third level the staff turned round him
fn rake(self: *Staff, context: Context) void {
    if (self.sum > 1 and context.scene.player.gain < 2) return;
    self.struck = .empty;
    self.strike(&self.struck, context, ahead_of(context.scene.player, -12, 14, 9), 3, 1, .none);
}

fn land(self: *Staff, context: Context, pays: bool) void {
    const player = context.scene.player;
    self.slam = .{
        .live = true,
        .pays = pays,
        .tick = context.scene.tick,
        .at = player.feet_middle(),
        .dir = player.dir,
        .count = self.sum,
        .level = player.gain,
    };
    self.struck = .empty;
    // a drop on a big foe's front comes harder each time
    const harm = player.spec().damage + if (self.front < open) 2 * @as(u16, self.sum - 1) else 0;
    self.strike(&self.struck, context, ahead_of(player, 8, mark_ahead + 8, 9), harm, 4, .none);
    context.scene.juice.hit_stop = @max(context.scene.juice.hit_stop, 2);
    context.scene.sounds.insert(slams_down[player.gain]);
    if (!pays) return;
    self.fire = burn_ticks + 24;
    self.sum = 0;
}

// a leaf of light for every leap, one behind the other: who it stands up under is thrown
fn leaves(self: *Staff, context: Context) void {
    if (!self.slam.live) return;
    const age = context.scene.tick - self.slam.tick;
    if (age >= slam_ticks) self.slam.live = false;
    if (!self.slam.pays or age < 2 or (age - 2) % leaf_ticks != 0) return;
    const k = (age - 2) / leaf_ticks;
    if (k >= self.slam.count) return;
    const apart: i32 = @intFromFloat(leaf_apart[self.slam.level]);
    const on = mark_ahead + leaf_first + apart * @as(i32, @intCast(k));
    context.scene.sounds.insert(steps_up.leaf[k]);
    // its own: a stab made while the leaves rise still meets each body once
    var met: Shots.Struck = .empty;
    const box = ahead_at(self.slam.at, self.slam.dir, on - 8, on + 8, 9);
    self.strike(&met, context, box, 4 + 2 * @as(u16, @intCast(k)), 2, .hurls);
}

fn bending(self: *Staff, scene: Scene, ticks: u32) void {
    if (ticks == 0) {
        self.fire = 0;
        self.look_ahead(scene);
    }
    const held = @max(ticks, scene.player.niche.held_ticks) * self.most;
    const bent = switch (scene.player.gain) {
        inline 0...2 => |gain| held / fight_form_cyborg_staff.bend_full[gain],
        3 => unreachable,
    };
    const before = if (ticks == 0) 0 else self.sum;
    self.sum = @intCast(@max(1, @min(self.most, bent)));
    if (self.sum > before) scene.sounds.insert(steps_up.bend[self.sum - 1]);
    self.go(scene, .{ self.now[0], 2 });
}

fn springing(self: *Staff, context: Context, ticks: u32) void {
    const scene = context.scene;
    if (ticks == 0) {
        self.from = self.now;
        scene.sounds.insert(.cyborg_staff_spring);
    }
    const later = Beat.strike - Spring.strike;
    if (ticks < Spring.rise) {
        const far: f32 = @min(40, self.front - 24 - self.from[0]);
        const to: [2]f32 = .{ self.from[0] + far, 24 };
        self.go(scene, flown(self.from, to, part(ticks, 0, Spring.rise), 1));
        return;
    }
    if (ticks == Spring.rise) self.from = self.now;
    self.go(scene, self.slams(ticks + later));
    if (ticks == Spring.strike + 28) scene.sounds.insert(.cyborg_staff_land);
    if (ticks == Spring.strike) self.land(context, true);
}

/// how far before him each light reaches, by level
pub const reach = [3][3]i32{ .{ 36, 31, 38 }, .{ 36, 31, 72 }, .{ 36, 31, 72 } };

/// which of the three stabs a move is, from 0; null: another move
pub fn stab_of(move: combat.Move) ?usize {
    for ([_]combat.Move{ .light1, .light2, .light3 }, 0..) |own, which| {
        if (move == own) return which;
    }
    return null;
}

fn stab(self: *Staff, context: Context, ticks: u32, which: usize) void {
    const player = context.scene.player;
    const spec = player.spec();
    const far = reach[player.gain][which];
    if (ticks == 0) self.struck = .empty;
    if (spec.out(ticks)) {
        const box = ahead_of(player, 4, far, 6);
        self.strike(&self.struck, context, box, spec.damage, spec.poise, .none);
    }
    if (which == 2 and player.gain > 0) {
        if (ticks == spec.windup) context.scene.sounds.insert(.cyborg_staff_out);
        if (ticks == spec.windup + 22) context.scene.sounds.insert(.cyborg_staff_home);
    }
    if (ticks != spec.windup + fight_form_cyborg_staff.again or self.fire == 0) return;
    if (player.move != .light1) return;
    // the fire leaves the staff: the same press hits once more, by level further on
    self.fire = 0;
    self.flared = context.scene.tick;
    context.scene.sounds.insert(fires_again[player.gain]);
    self.struck = .empty;
    self.bolt = null;
    const on = fire_reach[player.gain];
    const harm = spec.damage + 2;
    self.strike(&self.struck, context, ahead_of(player, 4, on, 7), harm, 2, .none);
    if (player.gain == 2) self.leap_on(context, harm);
}

// the bolt goes on to the nearest foe beside the one the fire struck; none there: straight on
fn leap_on(self: *Staff, context: Context, harm: u16) void {
    const mobs = context.scene.mobs;
    const player = context.scene.player;
    const from = nearest(mobs, player.feet_middle(), bolt_reach, self.struck, true);
    const first = if (from) |i| mobs.middle(i) else null;
    const to = if (first) |at| nearest(mobs, at, bolt_leap, self.struck, false) else null;
    const next = to orelse {
        const past = ahead_of(player, fire_reach[2], bolt_reach, 7);
        return self.strike(&self.struck, context, past, harm, 2, .none);
    };
    self.bolt = .{ fixed.to_float(first.?), fixed.to_float(mobs.middle(next)) };
    self.strike(&self.struck, context, mobs.body_of(next), harm, 2, .none);
}

// the nearest living foe to `at` within `most` px that is struck, or is not
fn nearest(
    mobs: *const Mobs,
    at: @Vector(2, i32),
    most: i32,
    struck: Shots.Struck,
    is: bool,
) ?usize {
    var near: i32 = most * fixed.one;
    var out: ?usize = null;
    for (0..mobs.n) |i| {
        if (struck.isSet(i) != is or (!is and !mobs.alive(i))) continue;
        const far = fixed.distance(mobs.middle(i), at);
        if (far > near) continue;
        near = far;
        out = i;
    }
    return out;
}

fn turning(self: *Staff, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const spec = player.spec();
    const turns = fight_form_cyborg_staff.wheel_turns[player.gain];
    if (player.arms.guard.taken() != null) {
        scene.sounds.insert(.cyborg_staff_catch);
        if (player.gain > 0) self.fire = burn_ticks;
        self.caught.take(scene);
    }
    if (ticks < turns) {
        // a leaf comes round twice a turn, each body is met once a turn; no shot passes it
        if (ticks % 24 == 0) self.struck = .empty;
        const slow = ([3]f32{ 0.13, 0.17, 0.2 })[player.gain];
        const pace: i32 = @intFromFloat(slow * fixed.one);
        player.move_by(player.dir.way() * @as(@Vector(2, i32), @splat(pace)), scene.solid);
        const box = ahead_of(player, 0, 34, 10);
        self.strike(&self.struck, context, box, 4 + @as(u16, player.gain), 1, .none);
        player.arms.guard.answer = .catches;
        player.arms.guard.front = true;
        player.arms.guard.shots_only = true;
        return;
    }
    if (ticks == turns) {
        self.struck = .empty;
        self.caught.let_go(scene);
    }
    const far: i32 = if (player.gain == 2) 98 else 42;
    if (!spec.out(ticks)) return;
    self.strike(&self.struck, context, ahead_of(player, 4, far, 8), spec.damage, 3, .hurls);
}

// what flies off the wheel: thrown back it ends in the first it meets, flung on it goes through
fn thrown(self: *Staff, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const turns = player.mode == .attack and player.move == .light4 and
        player.mode_ticks <= fight_form_cyborg_staff.wheel_turns[player.gain];
    self.caught.step(scene, turns);
    for (&self.caught.shots) |*shot| {
        if (shot.phase != .flies) continue;
        const before = shot.struck.count();
        const box = shot.box();
        self.strike(&shot.struck, context, box, thrown_damage[shot.level], 2, .none);
        const met = shot.struck.count() > before;
        const walled = world_grid.Tiles.first_solid_in(scene.solid, box) != null;
        if (walled) self.mark(scene, shot.at, shot.level);
        if (walled or (met and shot.level == 1)) shot.phase = .none;
    }
}

fn mark(self: *Staff, scene: Scene, at: [2]f32, level: u2) void {
    self.marks[self.next_mark] = .{
        .live = true,
        .tick = scene.tick,
        .x = at[0],
        .y = at[1],
        .level = level,
    };
    self.next_mark = (self.next_mark + 1) % marks_most;
}

const After = enum { none, hurls };

fn strike(
    self: *Staff,
    struck: *Shots.Struck,
    context: Context,
    box: [4]i32,
    harm: u16,
    poise: u8,
    after: After,
) void {
    const scene = context.scene;
    const from = scene.player.feet_middle();
    const on_dummy = fixed.overlaps(box, Dummy.body(game_overworld.built.dummy));
    if (on_dummy and !struck.isSet(Shots.dummy_bit)) {
        struck.set(Shots.dummy_bit);
        const middle = Dummy.feet(game_overworld.built.dummy)[0];
        const side: i8 = if (middle < from[0]) -1 else 1;
        fight_hit.hit_dummy(scene, side, harm, combat.weight(scene.player.move));
    }
    for (0..scene.mobs.n) |i| {
        if (struck.isSet(i) or !scene.mobs.alive(i)) continue;
        if (!fixed.overlaps(box, scene.mobs.body_of(i))) continue;
        struck.set(i);
        const at = fixed.to_float(scene.mobs.middle(i));
        const went_in = fight_hit.hit_mob(scene, i, .light, harm, poise, from, .clank_heavy);
        if (!went_in) continue;
        self.mark(scene, at, scene.player.gain);
        if (after != .hurls or !scene.mobs.alive(i) or !foe.light(scene.mobs, i)) continue;
        const way = scene.player.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
        context.knocks.hurl(scene, i, way, fixed.sub(3), 2);
    }
}

test {
    _ = @import("test_staff.zig");
}
