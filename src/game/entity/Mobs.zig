//! rogue mobs: per kind comptime rows, struct of arrays, deterministic

// the module's own words (State, Kind, Event, Hit, kinds, KindRow, max, Set) are re-exported
// here; every other part is imported where it is used

const std = @import("std");
const Mobs = @This();
const world_grid = @import("../world/grid.zig");
const Herd = @import("mob/Herd.zig");
const Blasters = @import("mob/Blasters.zig");
const Reel = @import("mob/Reel.zig");
const Shield = @import("mob/Shield.zig");
const Own = @import("mob/Own.zig");
const entity_mob_special = @import("mob/special.zig");
const entity_mob = @import("mob.zig");
const act = @import("mob/act.zig");
const mob_kind = @import("mob/kind.zig");
const Clouds = @import("../world/Clouds.zig");
const Whitened = @import("Whitened.zig");
const Rng = @import("engine:Rng.zig");
const Band = @import("engine:tile/Band.zig");
const fixed = @import("engine:fixed.zig");
const entity_mob_tripod = @import("mob/tripod.zig");
const entity_mob_vultures = @import("mob/vultures.zig");

pub const Set = std.StaticBitSet(entity_mob.max);
pub const no_bump = 255;
const under = 255;

// a misfired attack's extra stand on top of its recover
pub const stall_ticks = 24;

pub const alert_ticks = 22;
pub const stagger_ticks = 14;
const stagger_push = fixed.sub(1.8);
pub const open_ticks = 60;
const parry_push = fixed.sub(1.2);

/// the push (subpixels a tick, fading) that carries a staggered mob `distance` subpixels before
/// it stands again
pub fn push_for(distance: i32) i32 {
    return push_over(distance, stagger_ticks);
}

// the first tick's push of a push fading by `push_keep` hundredths a tick that carries
// `distance` subpixels over `ticks` ticks: the distance over the fade's sum 1 + keep + keep^2 ..
fn push_over(distance: i32, ticks: u16) i32 {
    const per_sum = push_per_fade_sum[@min(ticks, push_per_fade_sum.len - 1)];
    return @intCast((@as(i64, distance) * per_sum + (1 << (fade_sum_bits - 1))) >> fade_sum_bits);
}

const fade_sum_bits = 16;
// one over the fade's sum over 0..63 ticks in 1/65536; past that the sum stays (keep^64 ~ 0)
const push_per_fade_sum = blk: {
    const keep = @as(f64, entity_mob_special.push_keep) / 100;
    var out: [64]i64 = undefined;
    out[0] = 0;
    var sum: f64 = 0;
    var power: f64 = 1;
    for (out[1..]) |*per_sum| {
        sum += power;
        power *= keep;
        per_sum.* = @intFromFloat(@round((1 << fade_sum_bits) / sum));
    }
    break :blk out;
};
// a landed lunge bounces back at its speed over this
const bounce_divisor = 2;
const angle_steps = 628;
const angle_steps_per_radian = 100.0;

/// the way of a hashed angle, `one` long, one of `angle_steps` round the circle (wander, lock_on)
pub fn way_of(hash: u32) @Vector(2, i32) {
    return ways[hash % angle_steps];
}

const ways = blk: {
    @setEvalBranchQuota(100 * angle_steps);
    var out: [angle_steps]@Vector(2, i32) = undefined;
    for (&out, 0..) |*way, k| {
        const angle = @as(f64, @floatFromInt(k)) / angle_steps_per_radian;
        way.* = .{ fixed.sub(@cos(angle)), fixed.sub(@sin(angle)) };
    }
    break :blk out;
};
// a lock in chaff jumps to a new point round its target every `lock_jump_ticks`, up to
// `scatter` from it per step of chaff density
const lock_jump_ticks = 8;
const scatter = fixed.sub(2);

n: u8 = 0,
kind: [entity_mob.max]entity_mob.Kind = @splat(.grazer),
// positions and steps in subpixels (engine/fixed.zig); aim a way `one` long or a push a tick,
// face a way `one` long, bend the collie drive's turn a tick (mob/collie_drive.zig turn)
home: [entity_mob.max]@Vector(2, i32) = @splat(.{ 0, 0 }),
pos: [entity_mob.max]@Vector(2, i32) = @splat(.{ 0, 0 }),
state: [entity_mob.max]entity_mob.State = @splat(.patrol),
timer: [entity_mob.max]u16 = @splat(0),
hp: [entity_mob.max]u16 = @splat(mob_kind.base.hp),
poise: [entity_mob.max]u8 = @splat(mob_kind.base.poise),
poise_rest: [entity_mob.max]u8 = @splat(0),
pick: [entity_mob.max]u8 = @splat(0),
aim: [entity_mob.max]@Vector(2, i32) = @splat(.{ 0, 0 }),
face: [entity_mob.max]@Vector(2, i32) = @splat(.{ 0, fixed.one }),
bend: [entity_mob.max]@Vector(2, i32) = @splat(.{ fixed.one, 0 }),
herd: Herd = .{},
blasters: Blasters = .{},
tripods: entity_mob_tripod.Tripods = .{},
reels: [entity_mob.max]Reel = @splat(.{}),
own: Own.Table = .{},
shield: [entity_mob.max]Shield = @splat(.{}),
walked: [entity_mob.max]bool = @splat(false),
// the tick each was last struck by a blow that flew (combat.Weight.flown), 0 never: the view's
jolted: [entity_mob.max]u32 = @splat(0),
// struck by a blow that whitens: the view's
whitened: [entity_mob.max]Whitened = @splat(.{}),
bump: [entity_mob.max]u8 = @splat(no_bump),
// gripped (grab): held through its stagger, it can't tuck into a guard; a fresh stagger lets go
held: std.StaticBitSet(entity_mob.max) = .empty,
// in an arm's grip or thrown by one this tick (system/weapon/foe.zig, Tosses.zig)
in_hand: Set = .empty,
// ticks the flood has held each (system/world/tide.zig), `under` once it went down in it
flood: [entity_mob.max]u8 = @splat(0),
quiet: bool = false,
awake_band: Band = Band.everywhere,
// the target's step since last tick and where it was then (track sets them)
target_drift: @Vector(2, i32) = .{ 0, 0 },
target_was: ?@Vector(2, i32) = null,
// the clouds each body stands in and the target's (system/world/cloud.zig sets them each tick)
air: [entity_mob.max]Clouds.Air = @splat(.{}),
target_air: Clouds.Air = .{},

/// homes in whole px
pub fn init(homes: []const [2]i32, kind_list: []const entity_mob.Kind) Mobs {
    var out: Mobs = comptime .{};
    out.place(homes, kind_list);
    return out;
}

/// each at its home, in a table that holds nobody yet: filled where it is, never copied
pub fn place(self: *Mobs, homes: []const [2]i32, kind_list: []const entity_mob.Kind) void {
    std.debug.assert(self.n == 0);
    self.n = @min(homes.len, entity_mob.max);
    for (homes[0..self.n], kind_list[0..self.n], 0..) |home, kind, i| {
        self.home[i] = fixed.from_px(home);
        self.pos[i] = self.home[i];
        self.kind[i] = kind;
        self.hp[i] = mob_kind.table.get(kind).hp;
        self.poise[i] = mob_kind.table.get(kind).poise;
    }
    for (0..self.n) |i| {
        if (mob_kind.table.get(self.kind[i]).herd != .member) continue;
        var near_squared = @as(i64, Herd.join_reach) * Herd.join_reach;
        var lead: ?usize = null;
        for (0..self.n) |other| {
            const squared = fixed.squared(self.home[other] - self.home[i]);
            const leads = mob_kind.table.get(self.kind[other]).herd == .leader;
            if (!leads or squared >= near_squared or self.herd.full(other)) continue;
            near_squared = squared;
            lead = other;
        }
        if (lead) |leader| self.herd.join(i, leader);
    }
    for (0..self.n) |i| self.join_tables(i);
}

/// mob i takes its row in its kind's side tables (a blast face, a beam, its own moves); a kind
/// changed in place (ctl kind) takes it then
pub fn join_tables(self: *Mobs, i: usize) void {
    const kind = mob_kind.table.get(self.kind[i]);
    if (kind.blast != null and !self.blasters.has(i)) self.blasters.add(i);
    if (kind.beam != null and !self.tripods.has(i)) self.tripods.add(i);
    if (kind.own and !self.own.has(i)) self.own.add(i);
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
    return self.row(i).beam != null and chaff >= Clouds.chaffed_at;
}

// the point a lock follows: the target, or in chaff a point scattered round it
pub fn lock_on(
    self: *const Mobs,
    i: usize,
    target: @Vector(2, i32),
    tick: u32,
) @Vector(2, i32) {
    if (!self.chaffed(i)) return target;
    const chaff: i32 = @max(self.air[i].chaff, self.target_air.chaff);
    const way = way_of(Rng.mix(tick / lock_jump_ticks, @intCast(i)));
    return target + fixed.scale(way, chaff * scatter);
}

pub fn smelled(self: *Mobs, i: usize, target: @Vector(2, i32)) entity_mob.Event {
    const event = self.spots(i, target);
    return if (self.row(i).herd == .leader) event else .scent;
}

pub fn spots(self: *Mobs, i: usize, target: @Vector(2, i32)) entity_mob.Event {
    const mid = self.middle(i);
    self.face[i] = fixed.unit(target - mid);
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
    to: @Vector(2, i32),
) entity_mob.Event {
    if (kind.herd == .member) self.herd.set_call(i, 0);
    self.pick[i] = attack;
    self.state[i] = .windup;
    self.timer[i] = kind.attacks[attack].windup;
    if (comptime kind.rests()) self.own.at(i).rest = @max(
        self.own.of(i).rest,
        kind.attacks[attack].rest,
    );
    self.aim[i] = fixed.unit(to);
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
pub fn body_of(self: *const Mobs, i: usize) [4]i32 {
    if (self.aloft(i)) return nowhere;
    return self.box_at(i, self.row(i).body);
}

/// the base's box in whole px: the box a step slides
pub fn base_of(self: *const Mobs, i: usize) [4]i32 {
    if (self.aloft(i)) return nowhere;
    return self.box_at(i, self.row(i).base);
}

// a box no other meets: off the land
const nowhere = [4]i32{ -4096, -4096, 1, 1 };

fn box_at(self: *const Mobs, i: usize, box: [4]i32) [4]i32 {
    const at = fixed.px(self.pos[i]);
    return .{ at[0] + box[0], at[1] + box[1], box[2], box[3] };
}

/// up out of reach, its shadow alone on the ground: no blow meets it, nothing aims at it
pub fn aloft(self: *const Mobs, i: usize) bool {
    return self.kind[i] == .vultures and entity_mob_vultures.aloft(self, i);
}

pub fn strike_box(self: *const Mobs, i: usize) [4]i32 {
    return fixed.stretched(self.body_of(i), fixed.nearest_px(self.claw_of(i)));
}

/// how far its blow reaches along its aim, up and down as short as it is drawn (KindRow.steep)
pub fn claw_of(self: *const Mobs, i: usize) @Vector(2, i32) {
    const claw = self.strike(i).claw;
    const steep = self.row(i).steep;
    if (steep == 1) return fixed.scale(self.aim[i], claw);
    const reached = fixed.scale(fixed.unit(self.aim[i] * @Vector(2, i32){ 1, steep }), claw);
    const low = fixed.scale(reached, one_over_steep.get(self.kind[i]));
    return .{ reached[0], low[1] };
}

// one over each kind's steep, times `one`
const one_over_steep = blk: {
    var out: std.EnumArray(entity_mob.Kind, i32) = undefined;
    for (std.enums.values(entity_mob.Kind)) |kind| {
        out.set(kind, @divTrunc(fixed.one, mob_kind.table.get(kind).steep));
    }
    break :blk out;
};

pub fn middle(self: *const Mobs, i: usize) @Vector(2, i32) {
    return self.pos[i] + fixed.middle(self.row(i).body);
}

/// the ground under the body's middle, in subpixels
pub fn foot_y(self: *const Mobs, i: usize) i32 {
    return self.middle(i)[1] + self.row(i).feet_dy * fixed.one;
}

pub fn size_px(self: *const Mobs, i: usize) f32 {
    return @floatFromInt(self.row(i).size);
}

/// the sprite's corner in whole px, where the view draws it
pub fn drawn_at(self: *const Mobs, i: usize) @Vector(2, f32) {
    return fixed.px_float(self.pos[i]);
}

/// the body's middle in subpixels on the whole px it is drawn at: what rides on the sprite
pub fn drawn_middle(self: *const Mobs, i: usize) @Vector(2, i32) {
    return fixed.middle(self.box_at(i, self.row(i).body));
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

pub fn in_blast(self: *const Mobs, i: usize, at: @Vector(2, i32)) bool {
    const blast = self.row(i).blast orelse return false;
    const offset = at - self.middle(i);
    if (!fixed.within(offset, .{ 0, 0 }, blast.depth)) return false;
    const len = fixed.len(offset);
    if (len == 0) return true;
    const along = fixed.dot(offset, self.blasters.cone(i));
    return along >= @as(i64, half_cone_cos.get(self.kind[i])) * len;
}

// the cosine of half a blaster's cone times `one`, per kind (0 for a kind without a blast)
const half_cone_cos = blk: {
    var out: std.EnumArray(entity_mob.Kind, i32) = .initFill(0);
    for (std.enums.values(entity_mob.Kind)) |kind| if (mob_kind.table.get(kind).blast) |blast| {
        out.set(kind, fixed.sub(@cos(std.math.degreesToRadians(blast.cone / 2))));
    };
    break :blk out;
};

pub fn in_ring(self: *const Mobs, i: usize, at: @Vector(2, i32)) bool {
    const blast = self.row(i).blast orelse return false;
    return fixed.within(self.middle(i), at, blast.ring);
}

pub fn feet(self: *const Mobs, i: usize) @Vector(2, i32) {
    return self.pos[i] + fixed.middle(self.row(i).base);
}

pub fn track(self: *Mobs, target: @Vector(2, i32)) void {
    const was = self.target_was orelse target;
    self.target_drift = target - was;
    self.target_was = target;
}

pub fn sees(
    self: *const Mobs,
    i: usize,
    target: @Vector(2, i32),
    cover: *const world_grid.Tiles.Solid,
) bool {
    const beam = self.row(i).beam orelse return false;
    const feet_at = self.feet(i);
    if (!self.alive(i) or !fixed.within(feet_at, target, beam.range)) return false;
    if (!in_view(beam, feet_at, target)) return false;
    return clear(cover, feet_at, target);
}

fn clear(cover: *const world_grid.Tiles.Solid, from: @Vector(2, i32), to: @Vector(2, i32)) bool {
    return world_grid.Sight.clear(cover, fixed.px(from), fixed.px(to));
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
    target: @Vector(2, i32),
    cover: *const world_grid.Tiles.Solid,
) Lookout {
    const kind = self.row(i);
    const beam = kind.beam.?;
    const lead = self.target_drift * @as(@Vector(2, i32), @splat(beam.lead));
    const far = !fixed.within(lead, .{ 0, 0 }, beam.lead_most);
    const ahead = if (far) fixed.scale(fixed.unit(lead), beam.lead_most) else lead;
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
    target: @Vector(2, i32),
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

/// the beam's line in whole px from the feet: to where it was spent, else its length along
/// the aim cut at the first cover
pub fn beam_line(self: *const Mobs, i: usize, cover: *const world_grid.Tiles.Solid) [2][2]i32 {
    const beam = self.row(i).beam.?;
    const feet_at = self.feet(i);
    const from = fixed.px(feet_at);
    const aimed = self.tripods.of(i).beam;
    if (self.tripods.of(i).spent) return .{ from, fixed.px(aimed) };
    const reach = fixed.scale(fixed.unit(aimed - feet_at), beam.length);
    return .{ from, world_grid.Sight.last_clear(cover, from, fixed.px(feet_at + reach)) };
}

pub fn update(
    self: *Mobs,
    i: usize,
    target: @Vector(2, i32),
    tick: u32,
    solid: *const world_grid.Tiles.Solid,
    cover: *const world_grid.Tiles.Solid,
) ?entity_mob.Event {
    if (self.asleep(i)) {
        self.rest(i);
        return null;
    }
    switch (self.kind[i]) {
        inline else => |k| {
            const event = act.by_state(self, k, i, target, tick, solid, cover);
            const file = entity_mob.kind_file(k);
            if (@hasDecl(file, "acted")) file.acted(self, i, event);
            return event;
        },
    }
}

pub fn asleep(self: *const Mobs, i: usize) bool {
    const home = fixed.px(self.home_middle(i));
    const at = fixed.px(self.middle(i));
    return !self.awake_band.holds(at) and !self.awake_band.holds(home);
}

/// homes of one kind nearer than this to each other are one pack
const pack_reach = fixed.sub(120);

/// which of its pack it is, the first 0, the fallen counted too
pub fn rank(self: *const Mobs, i: usize) usize {
    var before: usize = 0;
    for (0..i) |j| before += @intFromBool(self.same_pack(i, j));
    return before;
}

/// another of its pack still lives
pub fn has_mate(self: *const Mobs, i: usize) bool {
    return for (0..self.n) |j| {
        if (j != i and self.same_pack(i, j) and self.alive(j)) break true;
    } else false;
}

/// `j` is one of the pack of mob `i`, itself too
pub fn same_pack(self: *const Mobs, i: usize, j: usize) bool {
    return self.kind[i] == self.kind[j] and
        fixed.within(self.home[i], self.home[j], pack_reach);
}

/// the middle of its sprite standing at home
pub fn home_middle(self: *const Mobs, i: usize) @Vector(2, i32) {
    const size = self.row(i).size;
    return self.home[i] + fixed.middle(.{ 0, 0, size, size });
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
    self.flood[i] = 0;
    self.shield[i] = .{};
    if (self.own.has(i)) self.own.at(i).* = .{};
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
    self.aim[i] = fixed.scale(self.aim[i], -@divTrunc(attack.speed, bounce_divisor));
}

/// held on a blade (Dreck's stuck twist, Shears' snap): a struck one stands where it is,
/// still reeling, for `ticks` more at least
pub fn pin(self: *Mobs, i: usize, ticks: u16) void {
    if (!self.reeling(i)) return;
    self.aim[i] = .{ 0, 0 };
    self.timer[i] = @max(self.timer[i], ticks);
}

/// gripped (Dreck's clinch, Shears' snap): a struck one is torn out of the guard it tucked
/// into, reels and is held `ticks` at least, blows landing on it free
pub fn grab(self: *Mobs, i: usize, from: @Vector(2, i32), ticks: u16) void {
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
pub fn stagger(self: *Mobs, i: usize, from: @Vector(2, i32)) bool {
    if (!self.alive(i) or self.aloft(i)) return false;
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
    self.aim[i] = fixed.scale(fixed.unit(mid - from), stagger_push);
    return true;
}

/// it goes where a blow, a throw or a grip takes it, not its own way: off its lawn too
pub fn reeling(self: *const Mobs, i: usize) bool {
    return self.state[i] == .stagger or self.open(i);
}

/// a blow or a grip still moves it
pub fn flung(self: *const Mobs, i: usize) bool {
    return self.reeling(i) and @reduce(.Or, self.aim[i] != @as(@Vector(2, i32), .{ 0, 0 }));
}

/// thrown along `push` (subpixels a tick, fading as a stagger push) by a move's knock
/// (system/weapon/Knocks.zig): a free one with the plain chase staggers for it, one that reels
/// keeps its state; a guard, a roll or a kind's own stance holds its ground
pub fn hurl(self: *Mobs, i: usize, push: @Vector(2, i32)) bool {
    if (!self.alive(i) or self.aloft(i)) return false;
    const kind = self.row(i);
    const own = kind.blast != null or kind.beam != null or kind.decoy != null or kind.winding;
    switch (self.state[i]) {
        .open, .flipped => {},
        .stagger, .blind => self.timer[i] = @max(self.timer[i], stagger_ticks),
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

pub fn parried(self: *Mobs, i: usize, from: @Vector(2, i32)) void {
    switch (self.kind[i]) {
        inline else => |each| {
            const file = entity_mob.kind_file(each);
            if (@hasDecl(file, "met_parry")) return file.met_parry(self, i, from);
        },
    }
    const mid = self.middle(i);
    self.state[i] = .open;
    self.drop_count(i);
    self.timer[i] = open_ticks;
    self.aim[i] = fixed.scale(fixed.unit(mid - from), parry_push);
}

/// a struck mob already moving (it reels) dragged `length` subpixels toward
/// `to` over the ticks it still moves (Fallow's hook); one standing its ground is not
pub fn pull(self: *Mobs, i: usize, to: @Vector(2, i32), length: i32) void {
    if (!self.reeling(i)) return;
    const left = self.timer[i];
    if (left == 0) return;
    const push = push_over(length, left);
    self.aim[i] = fixed.scale(fixed.unit(to - self.middle(i)), push);
}

/// the live mob nearest `from` within `reach` that `skip(context, j)` lets through; a tie
/// goes to the later one
pub fn nearest(
    self: *const Mobs,
    from: @Vector(2, i32),
    reach: i32,
    context: anytype,
    comptime skip: fn (@TypeOf(context), usize) bool,
) ?usize {
    var best: ?usize = null;
    var best_squared = @as(i64, reach) * reach;
    for (0..self.n) |j| {
        if (skip(context, j) or !self.alive(j) or self.aloft(j)) continue;
        const squared = fixed.squared(self.middle(j) - from);
        if (squared > best_squared) continue;
        best_squared = squared;
        best = j;
    }
    return best;
}

pub const Part = enum { body, base };

/// the live mobs whose `part` the box meets and `struck` does not hold yet, each joining
/// struck as it comes; checked one by one, so a blow on one counts before the next
pub fn meet(self: *const Mobs, box: [4]i32, part: Part, struck: *Set) Meet {
    return .{ .r = self, .box = box, .part = part, .struck = struck };
}

const Meet = struct {
    r: *const Mobs,
    box: [4]i32,
    part: Part,
    struck: *Set,
    i: usize = 0,

    pub fn next(self: *Meet) ?usize {
        while (self.i < self.r.n) {
            const i = self.i;
            self.i += 1;
            if (self.struck.isSet(i) or !self.r.alive(i)) continue;
            const part_box = if (self.part == .body) self.r.body_of(i) else self.r.base_of(i);
            if (!fixed.overlaps(self.box, part_box)) continue;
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
    to: @Vector(2, i32),
    step: i32,
    steps: usize,
    ticks: u8,
    solid: *const world_grid.Tiles.Solid,
) void {
    for (0..steps) |_| {
        const far = fixed.distance(to, self.middle(i));
        if (far < fixed.one / 2) return;
        self.reel(i, to, @min(far, step), ticks, solid);
    }
}

/// a hooked mob (system/weapon/Wellchain.zig) held staggered `ticks` more once the reel lets
/// go; one already reeling or blind stays so (a grazer dragged off its lawn goes blind once)
pub fn reel(
    self: *Mobs,
    i: usize,
    to: @Vector(2, i32),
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
    self.move(i, fixed.scale(fixed.unit(to - mid), length), solid);
}

/// hp a status drains (poison): no blow, no poise or stagger; true when it falls, which only one
/// whose shield is hot does
pub fn drain(self: *Mobs, i: usize, hp: u16) bool {
    if (!self.alive(i) or hp == 0) return false;
    self.hp[i] = self.shield[i].drained(self.hp[i], hp);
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
    // a collie's own way: its herd thinned
    if (self.herd.leader(self, i)) |leader| self.shield[leader].crack();
}

/// the flood takes it: beaten, nothing of it is seen again
pub fn drown(self: *Mobs, i: usize) void {
    self.fall(i);
    self.loses_body(i);
}

/// fallen already: what felled it took its body along, none lies there
pub fn loses_body(self: *Mobs, i: usize) void {
    self.timer[i] = 0;
    self.flood[i] = under;
}

pub fn drowned(self: *const Mobs, i: usize) bool {
    return self.flood[i] == under;
}

/// a blow on mob i from `from`: its hp stops at a sliver until its shield is hot (mob/Shield.zig)
pub fn hit(
    self: *Mobs,
    i: usize,
    from: @Vector(2, i32),
    damage: u16,
    poise: u8,
) entity_mob.Hit {
    if (!self.alive(i) or self.aloft(i)) return .none;
    const kind = self.row(i);
    const mid = self.middle(i);
    // a blow from the middle itself (the double clap's palms from both sides, a burn) pushes
    // nowhere
    const away = fixed.unit_or(mid - from, .{ 0, 0 });
    const behind = fixed.dot(away, self.face[i]) > 0;
    if (kind.freewheel) |freewheel| {
        const guarding = self.state[i] == .guard;
        if (guarding and entity_mob_special.side_of(away, self.face[i], freewheel.side)) {
            entity_mob_special.roll_start(self, i, freewheel, away);
            return .rolled;
        }
    }
    if (damage > 0) switch (self.kind[i]) {
        inline else => |each| {
            const file = entity_mob.kind_file(each);
            if (@hasDecl(file, "plated")) if (file.plated(self, i, behind)) {
                self.shield[i].glint();
                return .clink;
            };
            if (@hasDecl(file, "covered")) if (file.covered(self, i)) {
                self.shield[i].glint();
                return .clink;
            };
        },
    };
    if (self.state[i] == .roll) return .clink;
    const guard_holds = self.state[i] == .guard and !behind and poise < kind.guard.?.holds;
    if (guard_holds) return .clink;
    if (damage > 0 and !self.shield[i].hot()) switch (self.kind[i]) {
        inline else => |each| {
            const file = entity_mob.kind_file(each);
            if (@hasDecl(file, "turns_aside")) if (file.turns_aside(self, i, behind)) {
                self.shield[i].glint();
                return .clink;
            };
        },
    };
    self.hp[i] = self.shield[i].struck(self.hp[i], damage);
    if (self.hp[i] == 0) {
        self.fall(i);
        return .down;
    }
    if (damage > 0) switch (self.kind[i]) {
        inline else => |each| {
            const file = entity_mob.kind_file(each);
            if (@hasDecl(file, "struck")) file.struck(self, i, from);
        },
    };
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
    // no blow short of its end tears a mob out of a move of its own
    if (self.state[i] == .own) return if (broke) .broke else .chip;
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
            const turned = entity_mob_special.turnabout(self, i, turnabout, kind.blast.?, away);
            if (turned) return .turned;
        }
        if (kind.footing) |footing| {
            if (entity_mob_special.footing(self, i, footing, kind, away)) |outcome| return outcome;
        }
        if (kind.winding) if (Reel.wind(self, i, behind)) |outcome| return outcome;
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
    self.aim[i] = fixed.scale(away, stagger_push);
    self.drop_count(i);
    return if (broke) .broke else .chip;
}

/// a step slid px by px against the walls (engine/tile/grid.zig slide), its base the box
pub fn move(
    self: *Mobs,
    i: usize,
    step: @Vector(2, i32),
    solid: *const world_grid.Tiles.Solid,
) void {
    if (@reduce(.And, step == @Vector(2, i32){ 0, 0 })) return;
    const from = fixed.lockstep(self.pos[i], step);
    const slid = world_grid.Tiles.slide(solid, from, step, self.row(i).base);
    const went = slid.pos != self.pos[i];
    self.walked[i] = self.walked[i] or @reduce(.Or, went);
    self.pos[i] = slid.pos;
}

/// as `move` on the way to what is `to` off, but round what is small and holds it
pub fn go_round(
    self: *Mobs,
    i: usize,
    step: @Vector(2, i32),
    to: @Vector(2, i32),
    solid: *const world_grid.Tiles.Solid,
) void {
    const blocked = world_grid.Tiles.slide(solid, self.pos[i], step, self.row(i).base).blocked;
    const main: usize = if (@abs(step[0]) >= @abs(step[1])) 0 else 1;
    if (blocked[main]) if (self.way_round(i, step, to, main, solid)) |side| {
        var aside: [2]i32 = .{ 0, 0 };
        aside[1 - main] = side * fixed.len(step);
        return self.move(i, aside, solid);
    };
    self.move(i, step, solid);
}

// something longer than this it does not go round, px
const round_most = 28;

// the side with the shorter way past what holds it and on to what is `to` off; null: neither
fn way_round(
    self: *const Mobs,
    i: usize,
    step: @Vector(2, i32),
    to: @Vector(2, i32),
    main: usize,
    solid: *const world_grid.Tiles.Solid,
) ?i32 {
    const across = 1 - main;
    const base = self.row(i).base;
    const signs: [2]i32 = std.math.sign(step);
    const off: [2]i32 = fixed.px(to);
    var ahead: [2]i32 = .{ 0, 0 };
    ahead[main] = signs[main] * fixed.one;
    var best: ?i32 = null;
    var least: u32 = std.math.maxInt(u32);
    for ([_]i32{ -1, 1 }) |side| {
        var aside: [2]i32 = .{ 0, 0 };
        aside[across] = side * fixed.one;
        var at = self.pos[i];
        for (1..round_most + 1) |gone| {
            const slid = world_grid.Tiles.slide(solid, at, aside, base);
            if (slid.blocked[across]) break;
            at = slid.pos;
            if (world_grid.Tiles.slide(solid, at, ahead, base).blocked[main]) continue;
            const px: i32 = @intCast(gone);
            const way = @as(u32, @intCast(px)) + @abs(off[across] - side * px);
            if (way < least) {
                least = way;
                best = side;
            }
            break;
        }
    }
    return best;
}

pub const Lookout = struct {
    cover: *const world_grid.Tiles.Solid,
    beam: mob_kind.Beam,
    kick: i32,
    ear: @Vector(2, i32),
    ahead: @Vector(2, i32),
    goal: [2]i32,

    const sees_ear = 100;
    const sees_ahead = 40;
    // a score's px of distance per point
    const score_px = 4;
    pub const closing = -1_000_000;

    pub fn cell(self: *const Lookout, tile: [2]i32, steps: u8, beat: ?i32) ?i32 {
        const at = tile_mid(tile);
        const beam = self.beam;
        const distance = fixed.distance(at, self.ear);
        if (distance > beam.range or distance < self.kick or !in_view(beam, at, self.ear)) {
            return closing - @divTrunc(fixed.distance(at, self.ahead), fixed.one);
        }
        var score: i32 = 0;
        score -= @intCast(@divTrunc(@abs(distance - beam.prefer), score_px * fixed.one));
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

fn in_view(beam: mob_kind.Beam, at: @Vector(2, i32), target: @Vector(2, i32)) bool {
    const off = at - @Vector(2, i32){ 0, beam.lens } - target;
    return @reduce(.And, @abs(off) <= @abs(beam.view));
}

pub const tile_px = 16;
pub fn tile_index(tile: [2]i32) u32 {
    return @intCast(tile[1] * world_grid.w + tile[0]);
}

pub fn tile_xy(index: u32) [2]i32 {
    return .{ @intCast(index % world_grid.w), @intCast(index / world_grid.w) };
}

pub fn tile_mid(tile: [2]i32) @Vector(2, i32) {
    const corner = @as(@Vector(2, i32), tile) * @as(@Vector(2, i32), @splat(tile_px));
    return fixed.from_px(corner + @as(@Vector(2, i32), @splat(tile_px / 2)));
}

fn tile_at(pos: @Vector(2, i32)) [2]i32 {
    return @divFloor(fixed.px(pos), @as(@Vector(2, i32), @splat(tile_px)));
}

test "a mob comes round a bush to who stands behind it, from each side; a long wall holds it" {
    const t = std.testing;
    const kinds = [_]entity_mob.Kind{ .ogre, .cobra, .suit, .demon, .grazer };
    const home = [2]i32{ 640, 480 };
    const sides = [_][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 }, .{ 1, 1 }, .{ -1, 1 } };
    for (kinds) |kind| for (sides) |way| for ([_]bool{ false, true }) |long| {
        var self = Mobs.init(&.{home}, &.{kind});
        self.state[0] = .chase;
        const from = self.feet(0);
        const player = from + fixed.from_px(.{ way[0] * 60, way[1] * 60 });
        const bush = fixed.px(from + fixed.from_px(.{ way[0] * 32, way[1] * 32 }));
        const tile = [2]i32{ @divFloor(bush[0], tile_px), @divFloor(bush[1], tile_px) };
        var solid: world_grid.Tiles.Solid = .empty;
        if (long and way[1] != 0) continue;
        const half: i32 = if (long) 6 else 0;
        var down: i32 = -half;
        while (down <= half) : (down += 1) solid.set(tile_index(.{ tile[0], tile[1] + down }));
        const came = for (0..400) |tick| {
            _ = self.update(0, player, @intCast(tick), &solid, &solid);
            if (self.state[0] == .windup and !self.strike(0).thrown) break true;
        } else false;
        if (!long) try t.expect(came);
        const past = (self.feet(0)[0] - fixed.from_px(bush)[0]) * way[0] > 0;
        if (long) try t.expect(!past);
    };
}

test "every way of the table is one px long to a subpixel" {
    for (ways) |way| {
        const off = fixed.len(way) - fixed.one;
        try std.testing.expect(off >= -1 and off <= 1);
    }
}

test {
    _ = @import("mob/test_kind.zig");
    _ = @import("mob/test_special_rule.zig");
    _ = @import("mob/test_sense.zig");
    _ = @import("mob/Reel.zig");
    _ = Shield;
    _ = @import("mob/kite.zig");
    _ = @import("mob/ogre.zig");
    _ = @import("mob/cobra.zig");
    _ = @import("mob/suit.zig");
    _ = @import("mob/demon.zig");
    _ = @import("mob/berserker.zig");
    _ = @import("mob/butcher.zig");
    _ = @import("mob/sackman.zig");
    _ = @import("mob/lumberjack.zig");
    _ = @import("mob/imp.zig");
    _ = @import("mob/hellhound.zig");
    _ = @import("mob/gunslinger.zig");
    _ = @import("mob/beekeeper.zig");
    _ = @import("mob/skeleton.zig");
    _ = @import("mob/hag.zig");
    _ = @import("mob/cursed.zig");
    _ = @import("mob/mecha.zig");
    _ = @import("mob/cowboy.zig");
    _ = @import("mob/gargoyle.zig");
    _ = @import("Grove.zig");
    _ = @import("mob/test_collie.zig");
}
