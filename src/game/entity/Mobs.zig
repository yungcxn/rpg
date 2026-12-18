//! rogue mobs: per kind comptime rows, struct of arrays, deterministic

// the module's own words (State, Kind, Event, Hit, kinds, KindRow, max, Set) are re-exported
// here; every other part is imported where it is used

const std = @import("std");
const Mobs = @This();
const world_grid = @import("../world/grid.zig");
const MobHerd = @import("mob/Herd.zig");
const MobBlasters = @import("mob/Blasters.zig");
const MobReel = @import("mob/Reel.zig");
const MobFatigue = @import("mob/Fatigue.zig");
const mob_special = @import("mob/special.zig");
const mob = @import("mob.zig");
const mob_act = @import("mob/act.zig");
const mob_kind = @import("mob/kind.zig");
const WorldClouds = @import("../world/Clouds.zig");
const EngineRng = @import("engine:Rng.zig");
const EngineTileBand = @import("engine:tile/Band.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const engine_fixed = @import("engine:fixed.zig");
const mob_tripod = @import("mob/tripod.zig");

pub const Set = std.StaticBitSet(mob.max);
pub const no_bump = 255;

// a misfired attack's extra stand on top of its recover
pub const stall_ticks = 24;

pub const alert_ticks = 22;
pub const stagger_ticks = 14;
const stagger_push = engine_fixed.sub(1.8);
pub const open_ticks = 60;
const parry_push = engine_fixed.sub(1.2);
const push_fade = @as(f32, mob_special.push_keep) / 100;

/// the push (px a tick, fading) that carries a staggered mob `px` before it stands again
pub fn push_for(px: f32) f32 {
    return px * (1 - push_fade) / comptime (1 - std.math.pow(f32, push_fade, stagger_ticks));
}
// a landed lunge bounces back at its speed over this
const bounce_divisor = 2;
const angle_steps = 628;
const angle_steps_per_radian = 100.0;

/// the way of a hashed angle, `one` long, one of `angle_steps` round the circle (wander, lock_on)
pub fn way_of(hash: u32) engine_fixed.Vec {
    return ways[hash % angle_steps];
}

const ways = blk: {
    @setEvalBranchQuota(100 * angle_steps);
    var out: [angle_steps]engine_fixed.Vec = undefined;
    for (&out, 0..) |*way, k| {
        const angle = @as(f64, @floatFromInt(k)) / angle_steps_per_radian;
        way.* = .{ engine_fixed.sub(@cos(angle)), engine_fixed.sub(@sin(angle)) };
    }
    break :blk out;
};
// a lock in chaff jumps to a new point round its target every `lock_jump_ticks`, up to
// `scatter` from it per step of chaff density
const lock_jump_ticks = 8;
const scatter = engine_fixed.sub(2);

n: u8 = 0,
kind: [mob.max]mob.Kind = @splat(.grazer),
// positions and steps in subpixels (engine/fixed.zig); aim a way `one` long or a push a tick,
// face a way `one` long, bend the collie drive's turn a tick (mob/collie_drive.zig turn)
home: [mob.max]engine_fixed.Vec = @splat(.{ 0, 0 }),
// FIXME perf: decision (the user 2026-12-18, "the whole game on full pixels, float coords removed,
//   best for non clipping physics"): sim positions and velocities as i32 fixed point, 8 fraction
//   bits (1/256 art px, snes style subpixels; range +-8.3M px), here and in Player, Shots, Carry,
//   pickups and every stored position; collision moves per axis in whole px steps (a fast mover
//   steps px by px, engine Bresenham, testing the solid grid at each, so nothing tunnels), the
//   remainder kept as subpixels; boxes and tiles in whole px; distances in integer squares; angles
//   as u16 turns with a sine table (engine/particle.zig has one); no float in any stored state; the
//   draw takes pos >> 8 (whole art px)
//   fix: its own job after the art resolution render (FIXME at shader/layout.zig Sprite), one
//   entity group at a time with goldens re-blessed per step and the lean models (proofs/) moved to
//   the same integers; dump layout stamps change
//   gain: no float drift or tunneling, integer math in every hot loop; render snap already comes
//   from the art resolution step, so this step is for physics and determinism, not the gpu
pos: [mob.max]engine_fixed.Vec = @splat(.{ 0, 0 }),
state: [mob.max]mob.State = @splat(.patrol),
timer: [mob.max]u16 = @splat(0),
hp: [mob.max]u16 = @splat(mob_kind.base.hp),
poise: [mob.max]u8 = @splat(mob_kind.base.poise),
poise_rest: [mob.max]u8 = @splat(0),
pick: [mob.max]u8 = @splat(0),
aim: [mob.max]engine_fixed.Vec = @splat(.{ 0, 0 }),
face: [mob.max]engine_fixed.Vec = @splat(.{ 0, engine_fixed.one }),
bend: [mob.max]engine_fixed.Vec = @splat(.{ engine_fixed.one, 0 }),
herd: MobHerd = .{},
blasters: MobBlasters = .{},
tripods: mob_tripod.Tripods = .{},
reels: [mob.max]MobReel = @splat(.{}),
fatigue: [mob.max]MobFatigue = @splat(.{}),
walked: [mob.max]bool = @splat(false),
bump: [mob.max]u8 = @splat(no_bump),
// gripped (grab): held through its stagger, it can't tuck into a guard; a fresh stagger lets go
held: std.StaticBitSet(mob.max) = .empty,
quiet: bool = false,
awake_band: EngineTileBand = EngineTileBand.everywhere,
// the target's step since last tick and where it was then (track sets them)
target_drift: engine_fixed.Vec = .{ 0, 0 },
target_was: ?engine_fixed.Vec = null,
// the clouds each body stands in and the target's (system/world/cloud.zig sets them each tick)
air: [mob.max]WorldClouds.Air = @splat(.{}),
target_air: WorldClouds.Air = .{},

/// homes in whole px
pub fn init(homes: []const [2]i32, kind_list: []const mob.Kind) Mobs {
    var out: Mobs = .{ .n = @min(homes.len, mob.max) };
    for (homes[0..out.n], kind_list[0..out.n], 0..) |home, kind, i| {
        out.home[i] = engine_fixed.from_px(home);
        out.pos[i] = out.home[i];
        out.kind[i] = kind;
        out.hp[i] = mob_kind.table.get(kind).hp;
        out.poise[i] = mob_kind.table.get(kind).poise;
    }
    for (0..out.n) |i| {
        if (mob_kind.table.get(out.kind[i]).herd != .member) continue;
        var near_squared = @as(i64, MobHerd.join_reach) * MobHerd.join_reach;
        var lead: ?usize = null;
        for (0..out.n) |other| {
            const squared = engine_fixed.squared(out.home[other] - out.home[i]);
            const leads = mob_kind.table.get(out.kind[other]).herd == .leader;
            if (!leads or squared >= near_squared) continue;
            near_squared = squared;
            lead = other;
        }
        if (lead) |leader| out.herd.join(i, leader);
    }
    for (0..out.n) |i| out.join_tables(i);
    return out;
}

/// mob i takes its row in its kind's side tables (a blast face, a beam); a kind changed
/// in place (ctl kind) takes it then
pub fn join_tables(self: *Mobs, i: usize) void {
    const kind = mob_kind.table.get(self.kind[i]);
    if (kind.blast != null and !self.blasters.has(i)) self.blasters.add(i);
    if (kind.beam != null and !self.tripods.has(i)) self.tripods.add(i);
}

// how near the target must come to be seen: half as near when smoke hangs round either
pub fn spot_reach(self: *const Mobs, i: usize) i32 {
    const spot = self.row(i).senses.spot;
    return if (self.air[i].smoked or self.target_air.smoked) @divTrunc(spot, 2) else spot;
}

// a nose downwind of the target smells where it is
pub fn tracked(self: *const Mobs, i: usize) bool {
    return self.row(i).senses.nose and self.air[i].tracked;
}

pub fn chaffed(self: *const Mobs, i: usize) bool {
    const chaff = @max(self.air[i].chaff, self.target_air.chaff);
    return self.row(i).beam != null and chaff >= WorldClouds.chaffed_at;
}

// the point a lock follows: the target, or in chaff a point scattered round it
pub fn lock_on(
    self: *const Mobs,
    i: usize,
    target: engine_fixed.Vec,
    tick: u32,
) engine_fixed.Vec {
    if (!self.chaffed(i)) return target;
    const chaff: i32 = @max(self.air[i].chaff, self.target_air.chaff);
    const way = way_of(EngineRng.mix(tick / lock_jump_ticks, @intCast(i)));
    return target + engine_fixed.scale(way, chaff * scatter);
}

pub fn smelled(self: *Mobs, i: usize, target: engine_fixed.Vec) mob.Event {
    const event = self.spots(i, target);
    return if (self.row(i).herd == .leader) event else .scent;
}

pub fn spots(self: *Mobs, i: usize, target: engine_fixed.Vec) mob.Event {
    const mid = self.middle(i);
    self.face[i] = engine_fixed.unit(target - mid);
    if (self.row(i).herd == .leader and self.herd.whistle(self, i, target)) return .alert;
    self.state[i] = .alert;
    self.timer[i] = alert_ticks;
    return .alert;
}

pub fn wind_up(
    self: *Mobs,
    comptime kind: mob_kind.KindRow,
    i: usize,
    attack: u8,
    to: engine_fixed.Vec,
) mob.Event {
    if (kind.herd == .member) self.herd.set_call(i, 0);
    self.pick[i] = attack;
    self.state[i] = .windup;
    self.timer[i] = kind.attacks[attack].windup;
    self.aim[i] = engine_fixed.unit(to);
    self.face[i] = self.aim[i];
    return .windup;
}

pub fn row(self: *const Mobs, i: usize) *const mob_kind.KindRow {
    return mob_kind.table.getPtrConst(self.kind[i]);
}

pub fn strike(self: *const Mobs, i: usize) *const mob_kind.Attack {
    return self.row(i).attack(self.pick[i]);
}

/// the body's box in whole px, from the px the position lies in
pub fn body_of(self: *const Mobs, i: usize) [4]f32 {
    return self.box_at(i, self.row(i).body);
}

/// the base's box in whole px: the box a step slides
pub fn base_of(self: *const Mobs, i: usize) [4]f32 {
    return self.box_at(i, self.row(i).base);
}

fn box_at(self: *const Mobs, i: usize, box: [4]i32) [4]f32 {
    const at = engine_fixed.px(self.pos[i]);
    const placed: @Vector(4, i32) = .{ at[0] + box[0], at[1] + box[1], box[2], box[3] };
    const out: @Vector(4, f32) = @floatFromInt(placed);
    return out;
}

pub fn strike_box(self: *const Mobs, i: usize) [4]f32 {
    const body = self.body_of(i);
    const claw = engine_fixed.to_float(engine_fixed.scale(self.aim[i], self.strike(i).claw));
    const x = body[0] + @min(0, claw[0]);
    const y = body[1] + @min(0, claw[1]);
    return .{ x, y, body[2] + @abs(claw[0]), body[3] + @abs(claw[1]) };
}

pub fn middle(self: *const Mobs, i: usize) engine_fixed.Vec {
    return self.pos[i] + box_middle(self.row(i).body);
}

// shortcut: the fight and the view read px floats until fp-fight; then middle alone
pub fn middle_px(self: *const Mobs, i: usize) @Vector(2, f32) {
    return engine_fixed.to_float(self.middle(i));
}

/// a box's middle from its sprite's corner, in subpixels
fn box_middle(box: [4]i32) engine_fixed.Vec {
    const corner = engine_fixed.from_px(.{ box[0], box[1] });
    return corner + engine_fixed.from_px(.{ box[2], box[3] }) / @as(engine_fixed.Vec, @splat(2));
}

pub fn foot_y(self: *const Mobs, i: usize) f32 {
    return self.middle_px(i)[1] + self.row(i).feet_dy;
}

pub fn size_px(self: *const Mobs, i: usize) f32 {
    return @floatFromInt(self.row(i).size);
}

/// the sprite's corner in whole px, where the view draws it
pub fn drawn_at(self: *const Mobs, i: usize) @Vector(2, f32) {
    return @floatFromInt(engine_fixed.px(self.pos[i]));
}

pub fn alive(self: *const Mobs, i: usize) bool {
    return self.state[i] != .down;
}

pub fn lunging(self: *const Mobs, i: usize) bool {
    return self.state[i] == .lunge or self.state[i] == .again;
}

/// a staggered mob stays staggered at least `ticks` ticks after this one (struck before the
/// mobs step: this tick's step counts one off)
pub fn keep_down(self: *Mobs, i: usize, ticks: u16) void {
    if (self.state[i] == .stagger) self.timer[i] = @max(self.timer[i], ticks + 1);
}

pub fn open(self: *const Mobs, i: usize) bool {
    return switch (self.state[i]) {
        .open, .flipped, .blind => true,
        else => false,
    };
}

pub fn in_blast(self: *const Mobs, i: usize, at: engine_fixed.Vec) bool {
    const blast = self.row(i).blast orelse return false;
    const offset = at - self.middle(i);
    if (!engine_fixed.within(offset, .{ 0, 0 }, blast.depth)) return false;
    const len = engine_fixed.len(offset);
    if (len == 0) return true;
    const along: f32 = @floatFromInt(engine_fixed.dot(offset, self.blasters.cone(i)));
    const cos_half = @cos(std.math.degreesToRadians(blast.cone / 2));
    return along >= cos_half * @as(f32, @floatFromInt(len)) * engine_fixed.one;
}

pub fn in_ring(self: *const Mobs, i: usize, at: engine_fixed.Vec) bool {
    const blast = self.row(i).blast orelse return false;
    return engine_fixed.within(self.middle(i), at, blast.ring);
}

pub fn feet(self: *const Mobs, i: usize) engine_fixed.Vec {
    return self.pos[i] + box_middle(self.row(i).base);
}

// shortcut: the fight and the view read px floats until fp-fight; then feet alone
pub fn feet_px(self: *const Mobs, i: usize) @Vector(2, f32) {
    return engine_fixed.to_float(self.feet(i));
}

pub fn track(self: *Mobs, target: engine_fixed.Vec) void {
    const was = self.target_was orelse target;
    self.target_drift = target - was;
    self.target_was = target;
}

pub fn sees(
    self: *const Mobs,
    i: usize,
    target: engine_fixed.Vec,
    cover: *const world_grid.Tiles.Solid,
) bool {
    const beam = self.row(i).beam orelse return false;
    const feet_at = self.feet(i);
    if (!self.alive(i) or !engine_fixed.within(feet_at, target, beam.range)) return false;
    if (!in_view(beam, feet_at, target)) return false;
    return clear(cover, feet_at, target);
}

// shortcut: the sight casts take px floats until fp-sweep moves engine/tile/sight.zig to px
fn clear(cover: *const world_grid.Tiles.Solid, from: engine_fixed.Vec, to: engine_fixed.Vec) bool {
    return world_grid.Sight.clear(cover, engine_fixed.to_float(from), engine_fixed.to_float(to));
}

pub fn beam_held(self: *const Mobs, i: usize) bool {
    for (0..self.n) |j| {
        if (j == i or self.row(j).beam == null) continue;
        const counting = self.state[j] == .count and self.tripods.of(j).count > 0;
        if (self.state[j] == .burst or counting) return true;
    }
    return false;
}

pub fn lookout(
    self: *const Mobs,
    i: usize,
    target: engine_fixed.Vec,
    cover: *const world_grid.Tiles.Solid,
) Lookout {
    const kind = self.row(i);
    const beam = kind.beam.?;
    const lead = self.target_drift * @as(engine_fixed.Vec, @splat(beam.lead));
    const far = !engine_fixed.within(lead, .{ 0, 0 }, beam.lead_most);
    const ahead = if (far) engine_fixed.scale(engine_fixed.unit(lead), beam.lead_most) else lead;
    return .{
        .cover = cover,
        .beam = beam,
        .kick = kind.attacks[0].reach,
        .ear = target,
        .ahead = target + ahead,
        .goal = tile_xy(self.tripods.of(i).goal),
    };
}

pub fn plan(
    self: *const Mobs,
    i: usize,
    target: engine_fixed.Vec,
    walk: *const world_grid.Tiles.Solid,
    cover: *const world_grid.Tiles.Solid,
    out: ?*world_grid.Sight.Scores,
) world_grid.Sight.Pick {
    return world_grid.Sight.seek(
        walk,
        tile_at(self.feet(i)),
        self.lookout(i, target, cover),
        out,
    ).?;
}

// shortcut: px floats (the beam's draw and hits) until fp-fight
pub fn beam_line(
    self: *const Mobs,
    i: usize,
    cover: *const world_grid.Tiles.Solid,
) [2]@Vector(2, f32) {
    const beam = self.row(i).beam.?;
    const feet_fixed = self.feet(i);
    const feet_at = engine_fixed.to_float(feet_fixed);
    const aimed = self.tripods.of(i).beam;
    if (self.tripods.of(i).spent) return .{ feet_at, engine_fixed.to_float(aimed) };
    const reach = engine_fixed.scale(engine_fixed.unit(aimed - feet_fixed), beam.length);
    const far = engine_fixed.to_float(feet_fixed + reach);
    const clear_part = world_grid.Sight.cast(cover, feet_at, far) orelse 1;
    return .{ feet_at, .{
        feet_at[0] + (far[0] - feet_at[0]) * clear_part,
        feet_at[1] + (far[1] - feet_at[1]) * clear_part,
    } };
}

pub fn update(
    self: *Mobs,
    i: usize,
    target: engine_fixed.Vec,
    tick: u32,
    solid: *const world_grid.Tiles.Solid,
    cover: *const world_grid.Tiles.Solid,
) ?mob.Event {
    if (self.asleep(i)) {
        self.rest(i);
        return null;
    }
    switch (self.kind[i]) {
        inline else => |k| return mob_act.act(
            self,
            mob_kind.table.get(k),
            i,
            target,
            tick,
            solid,
            cover,
        ),
    }
}

pub fn asleep(self: *const Mobs, i: usize) bool {
    const home = engine_fixed.to_float(self.home_middle(i));
    return !self.awake_band.holds(self.middle_px(i)) and !self.awake_band.holds(home);
}

/// the middle of its sprite standing at home
pub fn home_middle(self: *const Mobs, i: usize) engine_fixed.Vec {
    const size = self.row(i).size;
    return self.home[i] + box_middle(.{ 0, 0, size, size });
}

pub fn rest(self: *Mobs, i: usize) void {
    const kind = self.row(i);
    self.pos[i] = self.home[i];
    self.state[i] = .patrol;
    self.hp[i] = kind.hp;
    self.poise[i] = kind.poise;
    self.poise_rest[i] = 0;
    self.walked[i] = false;
    self.bump[i] = no_bump;
    self.fatigue[i] = .{};
    if (kind.herd == .member) self.herd.reset(i);
    if (kind.footing != null) {
        self.tripods.at(i).legs = 0;
        self.tripods.at(i).leg_clock = 0;
    }
    self.drop_count(i);
}

pub fn drop_count(self: *Mobs, i: usize) void {
    if (!self.tripods.has(i)) return;
    self.tripods.at(i).count = 0;
    self.tripods.at(i).lost = 0;
}

pub fn landed(self: *Mobs, i: usize) void {
    const attack = self.strike(i);
    if (self.state[i] == .lunge and attack.gap > 0) {
        self.state[i] = .gap;
        self.timer[i] = attack.gap;
        return;
    }
    self.state[i] = .recover;
    self.timer[i] = attack.recover;
    self.aim[i] = engine_fixed.scale(self.aim[i], -@divTrunc(attack.speed, bounce_divisor));
}

/// held on a blade (Dreck's stuck twist, Shears' snap): a struck one stands where it is,
/// still reeling, for `ticks` more at least
pub fn pin(self: *Mobs, i: usize, ticks: u16) void {
    switch (self.state[i]) {
        .stagger, .open, .flipped => {},
        else => return,
    }
    self.aim[i] = .{ 0, 0 };
    self.timer[i] = @max(self.timer[i], ticks);
}

/// gripped (Dreck's clinch, Shears' snap): a struck one is torn out of the guard it tucked
/// into, reels and is held `ticks` at least, blows landing on it free
pub fn grab(self: *Mobs, i: usize, from: engine_fixed.Vec, ticks: u16) void {
    if (self.state[i] == .guard) self.state[i] = .recover;
    _ = self.stagger(i, from);
    self.pin(i, ticks);
    if (self.state[i] == .stagger) self.held.set(i);
}

/// its attack jams as it starts (Dreck's gunk): no blow, it stands through a long recover
pub fn stall(self: *Mobs, i: usize) void {
    self.state[i] = .recover;
    self.timer[i] = self.strike(i).recover + stall_ticks;
    self.aim[i] = .{ 0, 0 };
}

// knocked off balance away from `from` (Ring True's clang): only a kind with the plain
// chase and lunge, only out of a free or attacking stance; it chases again after
pub fn stagger(self: *Mobs, i: usize, from: engine_fixed.Vec) bool {
    if (!self.alive(i)) return false;
    const kind = self.row(i);
    const own = kind.blast != null or kind.beam != null or kind.decoy != null or kind.winding;
    if (own) return false;
    switch (self.state[i]) {
        .patrol, .alert, .chase, .windup, .lunge, .recover => {},
        else => return false,
    }
    const mid = self.middle(i);
    self.state[i] = .stagger;
    self.held.unset(i);
    self.drop_count(i);
    self.timer[i] = stagger_ticks;
    self.aim[i] = engine_fixed.scale(engine_fixed.unit(mid - from), stagger_push);
    return true;
}
/// thrown along `push` (subpixels a tick, fading as a stagger push) by a move's knock
/// (system/weapon/Knocks.zig): a free one with the plain chase staggers for it, a staggered,
/// opened or flipped one keeps its state; a guard, a roll or a kind's own stance holds its ground
pub fn hurl(self: *Mobs, i: usize, push: engine_fixed.Vec) bool {
    if (!self.alive(i)) return false;
    const kind = self.row(i);
    const own = kind.blast != null or kind.beam != null or kind.decoy != null or kind.winding;
    switch (self.state[i]) {
        .open, .flipped => {},
        .stagger => self.timer[i] = @max(self.timer[i], stagger_ticks),
        .patrol, .alert, .chase, .windup, .lunge, .recover => {
            if (own) return false;
            self.state[i] = .stagger;
            self.held.unset(i);
            self.drop_count(i);
            self.timer[i] = stagger_ticks;
        },
        else => return false,
    }
    self.aim[i] = push;
    return true;
}

pub fn parried(self: *Mobs, i: usize, from: engine_fixed.Vec) void {
    const mid = self.middle(i);
    self.state[i] = .open;
    self.drop_count(i);
    self.timer[i] = open_ticks;
    self.aim[i] = engine_fixed.scale(engine_fixed.unit(mid - from), parry_push);
}

pub fn hit(self: *Mobs, i: usize, from: engine_fixed.Vec, damage: u16, poise: u8) mob.Hit {
    return self.hit_by(i, from, damage, poise, .none);
}

/// a struck mob already moving (staggered, opened, flipped) dragged `length` subpixels toward
/// `to` over the ticks it still moves (Fallow's hook); one standing its ground is not
pub fn pull(self: *Mobs, i: usize, to: engine_fixed.Vec, length: i32) void {
    switch (self.state[i]) {
        .stagger, .open, .flipped => {},
        else => return,
    }
    const left: f32 = @floatFromInt(self.timer[i]);
    if (left == 0) return;
    const carried = (1 - std.math.pow(f32, push_fade, left)) / (1 - push_fade);
    const push: i32 = @intFromFloat(@round(@as(f32, @floatFromInt(length)) / carried));
    self.aim[i] = engine_fixed.scale(engine_fixed.unit(to - self.middle(i)), push);
}

/// the live mob nearest `from` within `reach` that `skip(context, j)` lets through; a tie
/// goes to the later one
pub fn nearest(
    self: *const Mobs,
    from: engine_fixed.Vec,
    reach: i32,
    context: anytype,
    comptime skip: fn (@TypeOf(context), usize) bool,
) ?usize {
    var best: ?usize = null;
    var best_squared = @as(i64, reach) * reach;
    for (0..self.n) |j| {
        if (skip(context, j) or !self.alive(j)) continue;
        const squared = engine_fixed.squared(self.middle(j) - from);
        if (squared > best_squared) continue;
        best_squared = squared;
        best = j;
    }
    return best;
}

pub const Part = enum { body, base };

/// the live mobs whose `part` the box meets and `struck` does not hold yet, each joining
/// struck as it comes; checked one by one, so a blow on one counts before the next
pub fn meet(self: *const Mobs, box: [4]f32, part: Part, struck: *Set) Meet {
    return .{ .r = self, .box = box, .part = part, .struck = struck };
}

const Meet = struct {
    r: *const Mobs,
    box: [4]f32,
    part: Part,
    struck: *Set,
    i: usize = 0,

    pub fn next(self: *Meet) ?usize {
        while (self.i < self.r.n) {
            const i = self.i;
            self.i += 1;
            if (self.struck.isSet(i) or !self.r.alive(i)) continue;
            const part_box = if (self.part == .body) self.r.body_of(i) else self.r.base_of(i);
            if (!engine_vecmath.overlaps(self.box, part_box)) continue;
            self.struck.set(i);
            return i;
        }
        return null;
    }
};

/// reeled toward `to` in steps of at most `step`, up to `steps` of them, until it is there
pub fn reel_to(
    self: *Mobs,
    i: usize,
    to: engine_fixed.Vec,
    step: i32,
    steps: usize,
    ticks: u8,
    solid: *const world_grid.Tiles.Solid,
) void {
    for (0..steps) |_| {
        const far = engine_fixed.distance(to, self.middle(i));
        if (far < engine_fixed.one / 2) return;
        self.reel(i, to, @min(far, step), ticks, solid);
    }
}

/// a hooked mob (system/weapon/Wellchain.zig) held staggered `ticks` more once the reel lets
/// go; one already reeling or blind stays so (a grazer dragged off its lawn goes blind once)
pub fn reel(
    self: *Mobs,
    i: usize,
    to: engine_fixed.Vec,
    length: i32,
    ticks: u8,
    solid: *const world_grid.Tiles.Solid,
) void {
    switch (self.state[i]) {
        .stagger, .open, .flipped, .blind => {},
        else => self.state[i] = .stagger,
    }
    self.timer[i] = @max(self.timer[i], ticks);
    self.aim[i] = .{ 0, 0 };
    const mid = self.middle(i);
    self.move(i, engine_fixed.scale(engine_fixed.unit(to - mid), length), solid);
}

/// hp a status drains (poison): no blow, no poise or stagger; true when it falls
pub fn drain(self: *Mobs, i: usize, hp: u16) bool {
    if (!self.alive(i) or hp == 0) return false;
    self.hp[i] -|= hp;
    if (self.hp[i] > 0) return false;
    self.fall(i);
    return true;
}

pub fn fall(self: *Mobs, i: usize) void {
    const kind = self.row(i);
    self.state[i] = .down;
    self.drop_count(i);
    if (kind.death > 0) self.timer[i] = kind.death;
    if (kind.herd == .leader) self.herd.scatter_from(self, i);
}

pub fn hit_by(
    self: *Mobs,
    i: usize,
    from: engine_fixed.Vec,
    damage: u16,
    poise: u8,
    blow: MobFatigue.Blow,
) mob.Hit {
    if (!self.alive(i)) return .none;
    const kind = self.row(i);
    const mid = self.middle(i);
    // a blow from the middle itself (the double clap's palms from both sides, a burn) pushes
    // nowhere
    const away = engine_fixed.unit_or(mid - from, .{ 0, 0 });
    const behind = engine_fixed.dot(away, self.face[i]) > 0;
    if (kind.freewheel) |freewheel| {
        const guarding = self.state[i] == .guard;
        if (guarding and mob_special.side_of(away, self.face[i], freewheel.side)) {
            mob_special.roll_start(self, i, freewheel, away);
            return .rolled;
        }
    }
    if (self.state[i] == .roll) return .clink;
    const guard_holds = self.state[i] == .guard and !behind and poise < kind.guard.?.holds;
    if (guard_holds) return .clink;
    self.hp[i] -|= self.fatigue[i].land(MobFatigue.face_of(away, self.face[i]), blow, damage);
    if (self.hp[i] == 0) {
        self.fall(i);
        return .down;
    }
    if (self.herd.leader(self, i)) |leader| if (self.state[leader] == .patrol) {
        _ = self.spots(leader, from);
    };
    const soft = switch (self.state[i]) {
        .vent => if (kind.blast) |blast| blast.soft else 1,
        .cool => if (kind.beam) |beam| beam.soft else 1,
        .file => if (kind.decoy) |decoy| decoy.weak else 1,
        else => 1,
    };
    const taken = (if (behind) poise *| kind.back else poise) *| soft;
    const chipped = self.poise[i] < kind.poise;
    self.poise[i] -|= taken;
    const broke = self.poise[i] == 0;
    const was_open = self.open(i);
    if (broke) {
        self.poise[i] = kind.poise;
        self.poise_rest[i] = 0;
    } else if (taken > 0) self.poise_rest[i] = kind.rest;
    if (!broke and !was_open) {
        const tucks = switch (self.state[i]) {
            .patrol, .alert, .chase, .recover => true,
            .stagger => !self.held.isSet(i),
            else => false,
        };
        if (kind.guard) |guard| if (chipped and taken > 0 and tucks) {
            self.state[i] = .guard;
            self.timer[i] = guard.ticks;
            self.aim[i] = .{ 0, 0 };
            self.face[i] = .{ -away[0], -away[1] };
            return .chip;
        };
        if (kind.turnabout) |turnabout| {
            if (mob_special.turnabout(self, i, turnabout, kind.blast.?, away)) return .turned;
        }
        if (kind.footing) |footing| {
            if (mob_special.footing(self, i, footing, kind, away)) |outcome| return outcome;
        }
        if (kind.winding) if (MobReel.wind(self, i, behind)) |outcome| return outcome;
        if (self.state[i] == .patrol or self.state[i] == .fold) self.state[i] = .chase;
        return .chip;
    }
    const opens = broke and !was_open;
    const flips = opens and kind.flip > 0;
    self.state[i], self.timer[i] = reaction: {
        if (flips) break :reaction .{ .flipped, kind.flip };
        if (opens) break :reaction .{ .open, open_ticks };
        break :reaction .{ .stagger, stagger_ticks };
    };
    self.aim[i] = engine_fixed.scale(away, stagger_push);
    self.drop_count(i);
    return if (broke) .broke else .chip;
}

/// a step slid px by px against the walls (engine/tile/grid.zig slide), its base the box
pub fn move(
    self: *Mobs,
    i: usize,
    step: engine_fixed.Vec,
    solid: *const world_grid.Tiles.Solid,
) void {
    if (@reduce(.And, step == engine_fixed.Vec{ 0, 0 })) return;
    const slid = world_grid.Tiles.slide(solid, self.pos[i], step, self.row(i).base);
    const went = slid.pos != self.pos[i];
    self.walked[i] = self.walked[i] or @reduce(.Or, went);
    self.pos[i] = slid.pos;
}

pub const Lookout = struct {
    cover: *const world_grid.Tiles.Solid,
    beam: mob_kind.Beam,
    kick: i32,
    ear: engine_fixed.Vec,
    ahead: engine_fixed.Vec,
    goal: [2]i32,

    const sees_ear = 100;
    const sees_ahead = 40;
    // a score's px of distance per point
    const score_px = 4;
    pub const closing = -1_000_000;

    pub fn cell(self: *const Lookout, tile: [2]i32, steps: u8, beat: ?i32) ?i32 {
        const at = tile_mid(tile);
        const beam = self.beam;
        const distance = engine_fixed.distance(at, self.ear);
        if (distance > beam.range or distance < self.kick or !in_view(beam, at, self.ear)) {
            return closing - @divTrunc(engine_fixed.distance(at, self.ahead), engine_fixed.one);
        }
        var score: i32 = 0;
        score -= @intCast(@divTrunc(@abs(distance - beam.prefer), score_px * engine_fixed.one));
        if (distance < beam.near) score -= 60;
        score -= 6 * @as(i32, steps);
        if (std.meta.eql(tile, self.goal)) score += 10;
        // the sight casts are the cost: skipped when even a clear view cannot top the best
        if (beat) |best| if (score + sees_ear <= best) return score;
        if (clear(self.cover, at, self.ear)) {
            score += sees_ear;
        } else if (clear(self.cover, at, self.ahead)) score += sees_ahead;
        return score;
    }
};

fn in_view(beam: mob_kind.Beam, at: engine_fixed.Vec, target: engine_fixed.Vec) bool {
    const off = at - engine_fixed.Vec{ 0, beam.lens } - target;
    return @reduce(.And, @abs(off) <= @abs(beam.view));
}

pub const tile_px = 16;
pub fn tile_index(tile: [2]i32) u16 {
    return @intCast(tile[1] * world_grid.w + tile[0]);
}

pub fn tile_xy(index: u16) [2]i32 {
    return .{ index % world_grid.w, index / world_grid.w };
}

pub fn tile_mid(tile: [2]i32) engine_fixed.Vec {
    const corner = @as(engine_fixed.Vec, tile) * @as(engine_fixed.Vec, @splat(tile_px));
    return engine_fixed.from_px(corner + @as(engine_fixed.Vec, @splat(tile_px / 2)));
}

fn tile_at(pos: engine_fixed.Vec) [2]i32 {
    return @divFloor(engine_fixed.px(pos), @as(engine_fixed.Vec, @splat(tile_px)));
}

test "every way of the table is one px long to a subpixel" {
    for (ways) |way| {
        const off = engine_fixed.len(way) - engine_fixed.one;
        try std.testing.expect(off >= -1 and off <= 1);
    }
}

test {
    _ = @import("mob/test_kind.zig");
    _ = @import("mob/test_special_rule.zig");
    _ = @import("mob/test_sense.zig");
    _ = @import("mob/Reel.zig");
    _ = MobFatigue;
    _ = @import("mob/test_collie.zig");
}
