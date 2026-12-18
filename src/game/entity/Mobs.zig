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
const mob_tripod = @import("mob/tripod.zig");

pub const Set = std.StaticBitSet(mob.max);
pub const no_bump = 255;

// a misfired attack's extra stand on top of its recover
pub const stall_ticks = 24;

pub const alert_ticks = 22;
pub const stagger_ticks = 14;
const stagger_push = 1.8;
pub const open_ticks = 60;
const parry_push = 1.2;

/// the push (px a tick, fading) that carries a staggered mob `px` before it stands again
pub fn push_for(px: f32) f32 {
    return px * (1 - mob_special.push_fade) / comptime (1 - std.math.pow(
        f32,
        mob_special.push_fade,
        stagger_ticks,
    ));
}
const bounce = 0.5;
pub const angle_steps = 628;
pub const angle_steps_per_radian = 100.0;
// a lock in chaff jumps to a new point round its target every `lock_jump_ticks`, up to
// `scatter_px` from it per step of chaff density
const lock_jump_ticks = 8;
const scatter_px = 2.0;

n: u8 = 0,
kind: [mob.max]mob.Kind = @splat(.grazer),
home: [mob.max]@Vector(2, f32) = @splat(.{ 0, 0 }),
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
pos: [mob.max]@Vector(2, f32) = @splat(.{ 0, 0 }),
state: [mob.max]mob.State = @splat(.patrol),
timer: [mob.max]u16 = @splat(0),
hp: [mob.max]u16 = @splat(mob_kind.base.hp),
poise: [mob.max]u8 = @splat(mob_kind.base.poise),
poise_rest: [mob.max]u8 = @splat(0),
pick: [mob.max]u8 = @splat(0),
aim: [mob.max]@Vector(2, f32) = @splat(.{ 0, 0 }),
face: [mob.max]@Vector(2, f32) = @splat(.{ 0, 1 }),
bend: [mob.max]f32 = @splat(0),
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
target_drift: @Vector(2, f32) = .{ 0, 0 },
target_was: ?@Vector(2, f32) = null,
// the clouds each body stands in and the target's (system/world/cloud.zig sets them each tick)
air: [mob.max]WorldClouds.Air = @splat(.{}),
target_air: WorldClouds.Air = .{},

pub fn init(homes: []const [2]f32, kind_list: []const mob.Kind) Mobs {
    var out: Mobs = .{ .n = @min(homes.len, mob.max) };
    for (homes[0..out.n], kind_list[0..out.n], 0..) |home, kind, i| {
        out.home[i] = home;
        out.pos[i] = home;
        out.kind[i] = kind;
        out.hp[i] = mob_kind.table.get(kind).hp;
        out.poise[i] = mob_kind.table.get(kind).poise;
    }
    for (0..out.n) |i| {
        if (mob_kind.table.get(out.kind[i]).herd != .member) continue;
        var near: f32 = MobHerd.join_px;
        var lead: ?usize = null;
        for (0..out.n) |other| {
            const distance = engine_vecmath.distance(out.home[other], out.home[i]);
            const leads = mob_kind.table.get(out.kind[other]).herd == .leader;
            if (!leads or distance >= near) continue;
            near = distance;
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
pub fn spot_px(self: *const Mobs, i: usize) f32 {
    const spot = self.row(i).senses.spot;
    return if (self.air[i].smoked or self.target_air.smoked) spot / 2 else spot;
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
pub fn lock_on(self: *const Mobs, i: usize, target: @Vector(2, f32), tick: u32) @Vector(2, f32) {
    if (!self.chaffed(i)) return target;
    const chaff: f32 = @floatFromInt(@max(self.air[i].chaff, self.target_air.chaff));
    const hash = EngineRng.mix(tick / lock_jump_ticks, @intCast(i));
    const angle = @as(f32, @floatFromInt(hash % angle_steps)) / angle_steps_per_radian;
    const reach = chaff * scatter_px;
    return .{ target[0] + @cos(angle) * reach, target[1] + @sin(angle) * reach };
}

pub fn smelled(self: *Mobs, i: usize, target: @Vector(2, f32)) mob.Event {
    const event = self.spots(i, target);
    return if (self.row(i).herd == .leader) event else .scent;
}

pub fn spots(self: *Mobs, i: usize, target: @Vector(2, f32)) mob.Event {
    const mid = self.middle(i);
    self.face[i] = engine_vecmath.unit(target - mid);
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
    to: @Vector(2, f32),
) mob.Event {
    if (kind.herd == .member) self.herd.set_call(i, 0);
    self.pick[i] = attack;
    self.state[i] = .windup;
    self.timer[i] = kind.attacks[attack].windup;
    self.aim[i] = engine_vecmath.unit(to);
    self.face[i] = self.aim[i];
    return .windup;
}

pub fn row(self: *const Mobs, i: usize) *const mob_kind.KindRow {
    return mob_kind.table.getPtrConst(self.kind[i]);
}

pub fn strike(self: *const Mobs, i: usize) *const mob_kind.Attack {
    return self.row(i).attack(self.pick[i]);
}

pub fn body_of(self: *const Mobs, i: usize) [4]f32 {
    const pos = self.pos[i];
    const box = self.row(i).body;
    return .{ pos[0] + box[0], pos[1] + box[1], box[2], box[3] };
}

pub fn base_of(self: *const Mobs, i: usize) [4]f32 {
    const pos = self.pos[i];
    const box = self.row(i).base;
    return .{ pos[0] + box[0], pos[1] + box[1], box[2], box[3] };
}

pub fn strike_box(self: *const Mobs, i: usize) [4]f32 {
    const body = self.body_of(i);
    const claw = engine_vecmath.scale(self.aim[i], self.strike(i).claw);
    const x = body[0] + @min(0, claw[0]);
    const y = body[1] + @min(0, claw[1]);
    return .{ x, y, body[2] + @abs(claw[0]), body[3] + @abs(claw[1]) };
}

pub fn middle(self: *const Mobs, i: usize) @Vector(2, f32) {
    const body = self.body_of(i);
    return .{ body[0] + body[2] / 2, body[1] + body[3] / 2 };
}

pub fn foot_y(self: *const Mobs, i: usize) f32 {
    return self.middle(i)[1] + self.row(i).feet_dy;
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

pub fn in_blast(self: *const Mobs, i: usize, at: @Vector(2, f32)) bool {
    const blast = self.row(i).blast orelse return false;
    const mid = self.middle(i);
    const offset = at - mid;
    const len = engine_vecmath.len(offset);
    if (len > blast.depth) return false;
    if (len < engine_vecmath.min_len) return true;
    const along = @reduce(.Add, offset * self.blasters.cone(i)) / len;
    return along >= @cos(std.math.degreesToRadians(blast.cone / 2));
}

pub fn in_ring(self: *const Mobs, i: usize, at: @Vector(2, f32)) bool {
    const blast = self.row(i).blast orelse return false;
    return engine_vecmath.distance(self.middle(i), at) <= blast.ring;
}

pub fn feet(self: *const Mobs, i: usize) @Vector(2, f32) {
    const base = self.base_of(i);
    return .{ base[0] + base[2] / 2, base[1] + base[3] / 2 };
}

pub fn track(self: *Mobs, target: @Vector(2, f32)) void {
    const was = self.target_was orelse target;
    self.target_drift = target - was;
    self.target_was = target;
}

pub fn sees(
    self: *const Mobs,
    i: usize,
    target: @Vector(2, f32),
    cover: *const world_grid.Tiles.Solid,
) bool {
    const beam = self.row(i).beam orelse return false;
    const feet_at = self.feet(i);
    if (!self.alive(i) or engine_vecmath.distance(feet_at, target) > beam.range) return false;
    if (!in_view(beam, feet_at, target)) return false;
    return world_grid.Sight.clear(cover, feet_at, target);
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
    target: @Vector(2, f32),
    cover: *const world_grid.Tiles.Solid,
) Lookout {
    const kind = self.row(i);
    const beam = kind.beam.?;
    const lead = engine_vecmath.scale(self.target_drift, beam.lead);
    const len = engine_vecmath.len(lead);
    const ahead = if (len > beam.lead_most)
        engine_vecmath.scale(lead, beam.lead_most / len)
    else
        lead;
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
    target: @Vector(2, f32),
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

pub fn beam_line(
    self: *const Mobs,
    i: usize,
    cover: *const world_grid.Tiles.Solid,
) [2]@Vector(2, f32) {
    const beam = self.row(i).beam.?;
    const feet_at = self.feet(i);
    if (self.tripods.of(i).spent) return .{ feet_at, self.tripods.of(i).beam };
    const dir = engine_vecmath.unit(self.tripods.of(i).beam - feet_at);
    const far = @Vector(2, f32){
        feet_at[0] + dir[0] * beam.length,
        feet_at[1] + dir[1] * beam.length,
    };
    // FIXME perf: beam_line's ray cast (Sight.cast, 260 instructions plus a ~20 tile walk with an
    //   fdiv a step) runs 3-5 times a tick plus frame on unchanged state: mob_turn.zig twice a
    //   tick, view/mob/tripod.zig beam_sprites every frame (twice in burst), lights twice
    //   fix: compute the end once a tick in mob_turn and store it with the tripod (+8 B dump); the
    //   view reads it
    //   gain: ~0.1-0.2 us a frame per beaming tripod
    const clear_part = world_grid.Sight.cast(cover, feet_at, far) orelse 1;
    return .{ feet_at, .{
        feet_at[0] + (far[0] - feet_at[0]) * clear_part,
        feet_at[1] + (far[1] - feet_at[1]) * clear_part,
    } };
}

pub fn update(
    self: *Mobs,
    i: usize,
    target: @Vector(2, f32),
    tick: u32,
    solid: *const world_grid.Tiles.Solid,
    cover: *const world_grid.Tiles.Solid,
) ?mob.Event {
    // FIXME perf: mob_turn already tested asleep; update is not inlined in release (18 KB), so
    //   middle() and the 2 band holds run twice per awake mob a tick
    //   fix: delete this check (the only other caller is the view/mob.zig test, where the band
    //   covers everything)
    //   gain: ~5-10 ns per awake mob a tick; a deletion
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
    const half = self.row(i).size / 2;
    const home = @Vector(2, f32){ self.home[i][0] + half, self.home[i][1] + half };
    return !self.awake_band.holds(self.middle(i)) and !self.awake_band.holds(home);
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
    self.aim[i] = engine_vecmath.scale(self.aim[i], -attack.speed * bounce);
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
pub fn grab(self: *Mobs, i: usize, from: @Vector(2, f32), ticks: u16) void {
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
pub fn stagger(self: *Mobs, i: usize, from: @Vector(2, f32)) bool {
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
    self.aim[i] = engine_vecmath.scale(engine_vecmath.unit(mid - from), stagger_push);
    return true;
}
/// thrown along `push` (px a tick, fading as a stagger push) by a move's knock
/// (system/weapon/Knocks.zig): a free one with the plain chase staggers for it, a staggered,
/// opened or flipped one keeps its state; a guard, a roll or a kind's own stance holds its ground
pub fn hurl(self: *Mobs, i: usize, push: @Vector(2, f32)) bool {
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

pub fn parried(self: *Mobs, i: usize, from: @Vector(2, f32)) void {
    const mid = self.middle(i);
    self.state[i] = .open;
    self.drop_count(i);
    self.timer[i] = open_ticks;
    self.aim[i] = engine_vecmath.scale(engine_vecmath.unit(mid - from), parry_push);
}

pub fn hit(self: *Mobs, i: usize, from: @Vector(2, f32), damage: u16, poise: u8) mob.Hit {
    return self.hit_by(i, from, damage, poise, .none);
}

/// a struck mob already moving (staggered, opened, flipped) dragged `px` toward `to`
/// over the ticks it still moves (Fallow's hook); one standing its ground is not
pub fn pull(self: *Mobs, i: usize, to: @Vector(2, f32), px: f32) void {
    switch (self.state[i]) {
        .stagger, .open, .flipped => {},
        else => return,
    }
    const left: f32 = @floatFromInt(self.timer[i]);
    if (left == 0) return;
    const carried = (1 - std.math.pow(
        f32,
        mob_special.push_fade,
        left,
    )) / (1 - mob_special.push_fade);
    const mid = self.middle(i);
    self.aim[i] = engine_vecmath.scale(engine_vecmath.unit(to - mid), px / carried);
}

/// the live mob nearest `from` within `reach` px that `skip(context, j)` lets through; a tie
/// goes to the later one
pub fn nearest(
    self: *const Mobs,
    from: @Vector(2, f32),
    reach: f32,
    context: anytype,
    comptime skip: fn (@TypeOf(context), usize) bool,
) ?usize {
    var best: ?usize = null;
    var best_distance = reach;
    for (0..self.n) |j| {
        if (skip(context, j) or !self.alive(j)) continue;
        const mid = self.middle(j);
        // FIXME perf: std.math.hypot on f32 runs in f64 with inf and nan checks (hypot.zig: f64 fma
        //   and sqrt) where engine_vecmath.len and distance exist (one implementation per concern);
        //   here a nearest search needs no root at all; other sites: Glove.zig nearest (per mob
        //   before the in_ring test, per frame from view/fight/glove.zig while held), Thunder.zig
        //   in_cone, Glowy.zig (homing, swing, press), Player.zig last_px (every tick, read only by
        //   begin()), fx/particle.zig line, view/fight/zap.zig, Status/Poison.zig,
        //   view/form/vampire.zig, engine/particle.zig
        //   fix: compares on squared distances (Glove: in_ring first), vecmath.len elsewhere;
        //   Player keeps `went` and takes its length in begin()
        //   gain: 23 -> 4.8 ns a 16 mob scan (probe/micro-fight/weapon/bench.zig); per frame while
        //   the glove is out; goldens may move an ulp where a direction is normalized: check
        const distance = std.math.hypot(mid[0] - from[0], mid[1] - from[1]);
        if (distance > best_distance) continue;
        best_distance = distance;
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

/// reeled toward `to` in steps of at most `step` px (under half a tile, so no wall is
/// passed through), up to `steps` of them, until it is there
pub fn reel_to(
    self: *Mobs,
    i: usize,
    to: @Vector(2, f32),
    step: f32,
    steps: usize,
    ticks: u8,
    solid: *const world_grid.Tiles.Solid,
) void {
    for (0..steps) |_| {
        const far = engine_vecmath.distance(to, self.middle(i));
        if (far < 0.5) return;
        self.reel(i, to, @min(far, step), ticks, solid);
    }
}

/// a hooked mob (system/weapon/Wellchain.zig) held staggered `ticks` more once the reel lets
/// go; one already reeling or blind stays so (a grazer dragged off its lawn goes blind once)
pub fn reel(
    self: *Mobs,
    i: usize,
    to: @Vector(2, f32),
    px: f32,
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
    self.move(i, engine_vecmath.scale(engine_vecmath.unit(to - mid), px), solid);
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
    from: @Vector(2, f32),
    damage: u16,
    poise: u8,
    blow: MobFatigue.Blow,
) mob.Hit {
    if (!self.alive(i)) return .none;
    const kind = self.row(i);
    const mid = self.middle(i);
    // a blow from the middle itself (the double clap's palms from both sides, a burn) pushes
    // nowhere
    const away = engine_vecmath.unit_or(mid - from, .{ 0, 0 });
    const behind = @reduce(.Add, away * self.face[i]) > 0;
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
    self.aim[i] = engine_vecmath.scale(away, stagger_push);
    self.drop_count(i);
    return if (broke) .broke else .chip;
}

pub fn move(
    self: *Mobs,
    i: usize,
    step: @Vector(2, f32),
    solid: *const world_grid.Tiles.Solid,
) void {
    inline for (0..2) |axis| {
        const before = self.pos[i][axis];
        self.pos[i][axis] += step[axis];
        // FIXME perf: move scans the solid grid for an axis that does not move: with step[axis] ==
        //   0 the revert is a no-op; recovering mobs call move(i, aim) every tick with aim {0, 0}
        //   after landed, stall, pin and reel: two empty scans a tick per such mob
        //   fix: `if (step[axis] == 0) continue;` first
        //   gain: ~10-20 ns per zero axis; identical
        if (world_grid.Tiles.first_solid_in(solid, self.base_of(i)) != null) {
            self.pos[i][axis] = before;
        } else if (step[axis] != 0) self.walked[i] = true;
    }
}

pub const Lookout = struct {
    cover: *const world_grid.Tiles.Solid,
    beam: mob_kind.Beam,
    kick: f32,
    ear: @Vector(2, f32),
    ahead: @Vector(2, f32),
    goal: [2]i32,

    const sees_ear = 100;
    const sees_ahead = 40;
    pub const closing = -1_000_000;

    // FIXME perf: a tripod replan (entity/mob/act.zig, every 12 ticks while chasing, several ticks
    //   in a row when stale) casts sight from ~101-115 cells: 2-4 us release, 35-48 us debug
    //   fix: pass the best score so far and skip both casts when the non cast terms cannot beat it
    //   (only when out == null; the pick stays identical); take Lookout by *const
    //   gain: debug worst frames (probe: casts 101 -> 1 on open ground, debug seek 48 -> 27 us)
    pub fn cell(self: Lookout, tile: [2]i32, steps: u8) ?i32 {
        const at = tile_mid(tile);
        const beam = self.beam;
        const distance = engine_vecmath.distance(at, self.ear);
        if (distance > beam.range or distance < self.kick or !in_view(beam, at, self.ear)) {
            return closing - @as(i32, @intFromFloat(engine_vecmath.distance(at, self.ahead)));
        }
        var score: i32 = 0;
        if (world_grid.Sight.clear(self.cover, at, self.ear)) {
            score += sees_ear;
        } else if (world_grid.Sight.clear(self.cover, at, self.ahead)) score += sees_ahead;
        score -= @intFromFloat(@abs(distance - beam.prefer) / 4);
        if (distance < beam.near) score -= 60;
        score -= 6 * @as(i32, steps);
        if (std.meta.eql(tile, self.goal)) score += 10;
        return score;
    }
};

fn in_view(beam: mob_kind.Beam, at: @Vector(2, f32), target: @Vector(2, f32)) bool {
    const across_ok = @abs(at[0] - target[0]) <= beam.view[0];
    return across_ok and @abs(at[1] - beam.lens - target[1]) <= beam.view[1];
}

pub const tile_px = 16;
pub fn tile_index(tile: [2]i32) u16 {
    return @intCast(tile[1] * world_grid.w + tile[0]);
}

pub fn tile_xy(index: u16) [2]i32 {
    return .{ index % world_grid.w, index / world_grid.w };
}

pub fn tile_mid(tile: [2]i32) @Vector(2, f32) {
    const half = tile_px / 2;
    return .{ @floatFromInt(tile[0] * tile_px + half), @floatFromInt(tile[1] * tile_px + half) };
}

fn tile_at(pos: @Vector(2, f32)) [2]i32 {
    return .{ @intFromFloat(@floor(pos[0] / tile_px)), @intFromFloat(@floor(pos[1] / tile_px)) };
}

test {
    _ = @import("mob/test_kind.zig");
    _ = @import("mob/test_special_rule.zig");
    _ = @import("mob/test_sense.zig");
    _ = @import("mob/Reel.zig");
    _ = MobFatigue;
    _ = @import("mob/test_collie.zig");
}
