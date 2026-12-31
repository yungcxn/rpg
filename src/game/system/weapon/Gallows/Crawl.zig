//! the dead one lets itself down and runs out on its hands, leaps on them, is pulled home with them

doing: Doing = .rests,
/// ticks it has done that
ticks: u16 = 0,
/// whom this run is for, which of them it is at
foes: [most]u8 = @splat(0),
count: u2 = 0,
nth: u2 = 0,
/// whom it has: in its hands, in its hair, in its rope
arms: ?u8 = null,
locks: [most]Lock = @splat(.{}),
tied: ?u8 = null,
/// where its neck is taken now, where that was as this began
neck: @Vector(3, f64) = @splat(0),
from: @Vector(3, f64) = @splat(0),
hands: [2]?@Vector(3, f64) = .{ null, null },
/// its fingers are out as it leaps
rakes: bool = false,
claws: [claws_most]Claw = @splat(.{}),
/// of its rope: what is out, and lies in the grass
reel: f64 = 1,
paid: f64 = 0,
was_reel: f64 = 1,
wild: f64 = 0,
/// 0 its head hangs, 1 it goes ahead of its trunk
leads: f64 = 0,
/// let down it lies as it fell, from its first run on it is where its neck is
pinned: bool = false,
/// it has whom this run could get: now it is pulled
has_run: bool = false,
/// px it has crawled, how often it has set a hand down
walked: f64 = 0,
reached: u16 = 0,
pulls: u2 = 1,
/// where those it drags were off its neck as it began, px
off: [2 * most][2]f64 = @splat(.{ 0, 0 }),
strays: [2 * most]u8 = @splat(0),
sods: Sods = .{},

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const foe = @import("../foe.zig");
const Context = @import("../Context.zig");
const Knocks = @import("../Knocks.zig");
const Scene = @import("../../Scene.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const number = @import("../../../art/base/number.zig");
const hanged = @import("../../../art/form/zombie/hanged.zig");
const combat = @import("../../../fight/combat.zig");
const fight_form_zombie_gallows = @import("../../../fight/form/zombie/gallows.zig");
const fight_hit = @import("../../fight/hit.zig");
const Corpse = @import("Corpse.zig");
const Prints = @import("Prints.zig");
const Halter = @import("Halter.zig");
const GallowsDin = @import("Din.zig");
pub const Sods = @import("Sods.zig");

// the rule: scuttle, leap, let of agent/workfiles/art/zombie/gallowshungry.py, onto and butt of
// gallowsmix.py, loose, out, drag_home and home_ of game/hanged.py
const Crawl = @This();
const slant = Corpse.slant;
pub const most = 2;
pub const claws_most = 6;

pub const Doing = enum {
    /// it hangs under the beam
    rests,
    falls,
    /// on its hands, or on whom it has: it waits
    waits,
    crawls,
    leaps,
    butts,
    grows_hair,
    dragged,
    /// its head once more, then it is done with them
    finishes,
    goes_home,
};

const Lock = struct {
    mob: ?u8 = null,
    /// how far the hair has grown to him
    grown: f64 = 0,
};

/// where its fingers were, px as seen
const Claw = struct { at: [2]f64 = .{ 0, 0 }, live: bool = false };

/// whom a run is for, the nearest first
pub const Prey = struct { foes: [most]u8 = @splat(0), count: u2 = 0 };

pub const Told = struct {
    corpse: *Corpse,
    prints: *Prints,
    din: *GallowsDin,
    hook: @Vector(3, f64),
    /// his feet, the way he looks
    him: [2]f64,
    way: [2]f64,
    /// 1 or -1: on which side of a foe it sits
    side: f64,
    level: u2,
    run: u2,

    fn gain(self: *const Told) usize {
        return self.level - 1;
    }
};

const falls_for = 16;
const runs_out_in = 12;
/// of its rope it lets itself down by
const down_by = [_]f64{ 2.5, 2.5, 2.1 };
/// px of the ground it leaps from
const near = 20;
const crawls_most = 64;
/// with nobody there it goes so far out
const empty_reach = 92;
/// px a tick, px from one hand to the next
const speeds = [_]f64{ 2, 2.2, 2.8 };
const strides = [_]f64{ 11, 11, 8 };
const crawls_up = [_]f64{ 6.5, 6.5, 5 };
const leap_ticks = 8;
const next_leap_ticks = 12;
const butt_ticks = 10;
const butt_lands = 4;
const hair_ticks = 14;
const grows = 0.1;
const home_ticks = 18;
/// px of the ground before him he pulls them to
const home_px = 36;

pub fn is_out(self: *const Crawl) bool {
    return self.doing != .rests;
}

/// it lies out there and may start, or has whom it can hold
pub fn waits(self: *const Crawl) bool {
    return self.doing == .waits;
}

fn begins(self: *Crawl, doing: Doing) void {
    self.doing = doing;
    self.ticks = 0;
    self.from = self.neck;
    self.was_reel = self.reel;
}

/// at once under the beam; the grass it tore closes by itself
pub fn hangs_again(self: *Crawl) void {
    self.doing = .rests;
    self.count = 0;
    self.nth = 0;
    self.lets_go();
    self.rakes = false;
    self.pinned = false;
    self.has_run = false;
    self.reel = 1;
    self.paid = 0;
    self.wild = 0;
    self.leads = 0;
}

/// the post tips, the rope runs out
pub fn lets_down(self: *Crawl, corpse: *const Corpse) void {
    self.hangs_again();
    self.reel = corpse.reel;
    self.neck = corpse.neck();
    self.begins(.falls);
}

pub fn runs_at(self: *Crawl, corpse: *const Corpse, after: Prey) void {
    self.count = after.count;
    self.foes = after.foes;
    self.nth = 0;
    self.pinned = true;
    self.has_run = true;
    self.walked = 0;
    self.reached = 0;
    self.neck = corpse.neck();
    self.hands = .{ null, null };
    self.begins(.crawls);
}

pub fn is_pulled(self: *Crawl, scene: Scene, pulls: u2) void {
    self.pulls = pulls;
    self.has_run = false;
    self.neck[2] = @max(4, self.neck[2]);
    self.leads = 0;
    for (self.held(), &self.off, &self.strays) |mob, *off, *strays| {
        strays.* = 0;
        const i = mob orelse continue;
        const at = Halter.ground_of(scene.mobs, i);
        off.* = .{ at[0] - self.neck[0], (at[1] - self.neck[1]) * slant };
    }
    self.begins(.dragged);
}

/// back under the beam, whatever it is at
pub fn goes_home(self: *Crawl, corpse: *const Corpse) void {
    if (self.doing == .rests or self.doing == .goes_home) return;
    self.lets_go();
    self.neck = corpse.neck();
    self.rakes = false;
    self.wild = 0;
    self.leads = 0;
    self.begins(.goes_home);
}

fn lets_go(self: *Crawl) void {
    self.arms = null;
    self.locks = @splat(.{});
    self.tied = null;
    self.hands = .{ null, null };
}

/// all it has: in its hands, its hair, its rope
pub fn held(self: *const Crawl) [2 * most]?u8 {
    return .{ self.arms, self.locks[0].mob, self.locks[1].mob, self.tied };
}

pub fn has(self: *const Crawl, i: usize) bool {
    for (self.held()) |mob| if (mob == @as(u8, @intCast(i))) return true;
    return false;
}

pub fn step(self: *Crawl, context: Context, told: *const Told) void {
    self.sods.step();
    self.follows_claws(told.corpse);
    if (self.doing == .rests) return;
    self.lets_dead_go(context.scene);
    self.ticks += 1;
    switch (self.doing) {
        .rests => return,
        .falls => self.falls(context, told),
        .waits => {},
        .crawls => self.crawls(context, told),
        .leaps => self.leaps(context, told),
        .butts, .finishes => self.butts(context, told),
        .grows_hair => self.grows_hair(context, told),
        .dragged => self.is_dragged(context, told),
        .goes_home => self.comes_home(context.scene, told),
    }
    if (self.doing != .dragged) for (self.held()) |mob| {
        const i = mob orelse continue;
        foe.hold(context.scene, i, context.scene.mobs.middle(i), 0);
    };
    if (self.doing != .rests) self.tells(context, told);
}

fn lets_dead_go(self: *Crawl, scene: Scene) void {
    const mobs = scene.mobs;
    if (self.arms) |i| if (!mobs.alive(i)) {
        self.arms = null;
    };
    for (&self.locks) |*lock| if (lock.mob) |i| if (!mobs.alive(i)) {
        lock.* = .{};
    };
    if (self.tied) |i| if (!mobs.alive(i)) {
        self.tied = null;
    };
}

fn says(self: *const Crawl, context: Context, told: *const Told, what: GallowsDin.Out) void {
    const at = [2]f32{ @floatCast(self.neck[0]), @floatCast(self.neck[1] * slant) };
    told.din.runs(context.scene, what, at);
}

// what of it the dead one's own body goes by
fn tells(self: *const Crawl, context: Context, told: *const Told) void {
    const corpse = told.corpse;
    const mobs = context.scene.mobs;
    corpse.reel = self.reel;
    corpse.wild = self.wild;
    corpse.pin = if (self.pinned or self.doing == .goes_home) self.neck else null;
    corpse.hands = self.hands;
    const grabs = if (self.doing == .leaps) self.foes[self.nth] else self.arms orelse return;
    if (!mobs.alive(grabs)) return;
    const at = Halter.ground_of(mobs, grabs);
    const high = chest_of(mobs, grabs);
    const hold: @Vector(3, f64) = .{ at[0] - 3 * told.side, at[1] + 2, high + 2 };
    corpse.hands = .{ hold, hold };
}

fn chest_of(mobs: *const Mobs, i: usize) f64 {
    return @as(f64, mobs.size_px(i)) * 0.45;
}

// as much rope as it takes from the hook to its neck
fn pays(self: *Crawl, told: *const Told, slack: f64) void {
    const rope = hanged.ropes[told.gain()];
    const far = Corpse.length_of(self.neck - told.hook);
    self.reel = @max(0.3, far / rope * slack);
}

// it lies in the grass, it does not grow and shrink with every step
fn keeps_out(self: *Crawl) void {
    self.paid = @max(self.reel, self.paid);
    self.reel = self.paid;
}

fn falls(self: *Crawl, context: Context, told: *const Told) void {
    const corpse = told.corpse;
    if (self.ticks <= runs_out_in) {
        self.wild = 1;
        const share = @as(f64, @floatFromInt(self.ticks)) / runs_out_in;
        self.reel = number.mix(self.was_reel, down_by[told.gain()], share);
        if (self.ticks % 2 == 1) corpse.push(.{ 0.45 * told.way[0], 0.45 * told.way[1], 0 });
        return;
    }
    self.paid = self.reel;
    if (self.ticks < falls_for) return;
    self.wild = 0;
    const scene = context.scene;
    scene.parts.burst(.dust, seen(corpse.middle()), 1, 5, 1, 0.3);
    self.neck = corpse.neck();
    self.says(context, told, .falls);
    self.begins(.waits);
}

/// subpixels as the view has it
pub fn seen(at: @Vector(3, f64)) @Vector(2, i32) {
    return fixed.from_floats(.{ @floatCast(at[0]), @floatCast(at[1] * slant) });
}

// one hand is set, the body dragged after, the legs only trail
fn crawls(self: *Crawl, context: Context, told: *const Told) void {
    const scene = context.scene;
    const own = told.gain();
    const prey = self.prey_of(scene);
    const goal = if (prey) |i| goal: {
        const at = Halter.ground_of(scene.mobs, i);
        break :goal [2]f64{ at[0], at[1] + 1 };
    } else [2]f64{
        told.him[0] + told.way[0] * empty_reach,
        told.him[1] + told.way[1] * empty_reach,
    };
    const off = [2]f64{ goal[0] - self.neck[0], goal[1] - self.neck[1] };
    const far = trig.hypot(off[0], off[1]);
    if (far <= near or self.ticks > crawls_most) {
        self.hands = .{ null, null };
        const reaches = far <= 2 * near;
        if (prey != null and reaches) return self.leaps_off(context, told);
        self.count = 0;
        return self.begins(.waits);
    }
    const way = [2]f64{ off[0] / far, off[1] / far };
    const stride = strides[own];
    const into = self.walked / stride;
    const push = trig.sin((into - @floor(into)) * std.math.pi);
    const goes = @min(far, speeds[own] * (0.35 + 1.3 * push * push));
    self.neck[0] += way[0] * goes;
    self.neck[1] += way[1] * goes;
    self.neck[2] += (crawls_up[own] + 1.6 * push - self.neck[2]) * 0.29;
    self.walked += goes;
    self.sets_hand(context, told, way, stride);
    fight_hit.hit_objects(scene, fixed.box_about(seen(self.neck), .{ 18, 12 }), .light);
    self.leads = @min(1, self.leads + 0.17);
    const hip = &told.corpse.at[told.corpse.parts().of(.hip)];
    hip[2] = @max(hip[2], 3.2);
    self.pays(told, 1.12);
    self.keeps_out();
}

// the one it is after, or the next one alive
fn prey_of(self: *Crawl, scene: Scene) ?u8 {
    while (self.nth < self.count) : (self.nth += 1) {
        const i = self.foes[self.nth];
        if (scene.mobs.alive(i)) return i;
    }
    return null;
}

fn sets_hand(self: *Crawl, context: Context, told: *const Told, way: [2]f64, stride: f64) void {
    const nth: u16 = @intFromFloat(self.walked / stride);
    const first = self.hands[0] == null;
    if (!first and nth == self.reached) return;
    self.reached = nth;
    self.says(context, told, .sets_hand);
    const hand: usize = if (nth % 2 == 1) 0 else 1;
    const aside: f64 = if (hand == 0) -3.4 else 3.4;
    const at: @Vector(3, f64) = .{
        self.neck[0] + way[0] * stride - way[1] * aside,
        self.neck[1] + way[1] * stride + way[0] * aside,
        0.6,
    };
    self.hands[hand] = at;
    if (first) {
        self.hands[1 - hand] = at;
    } else context.scene.parts.burst(.clod, seen(self.neck), 1, 2, 0.8, 0.8);
    const leaves_nails = switch (told.level) {
        0, 1 => true,
        2 => nth % 2 == 0,
        3 => nth % 3 == 0,
    };
    if (leaves_nails) {
        told.prints.nails(told.level, .{ at[0], at[1] * slant }, way);
    }
}

// where its neck is as it sits on him
fn on(context: Context, told: *const Told, i: usize) @Vector(3, f64) {
    const mobs = context.scene.mobs;
    const at = Halter.ground_of(mobs, i);
    const back: f64 = if (told.level < 3) 5 else 2;
    const over: f64 = if (told.level < 3) 7 else 4;
    return .{ at[0] - back * told.side, at[1] + 2.5, chest_of(mobs, i) * 1.4 + over };
}

fn leaps_off(self: *Crawl, context: Context, told: *const Told) void {
    self.says(context, told, .leaps);
    self.begins(.leaps);
}

// the last bit, hands first
fn leaps(self: *Crawl, context: Context, told: *const Told) void {
    const scene = context.scene;
    const i = self.foes[self.nth];
    if (!scene.mobs.alive(i)) return self.goes_on(context, told);
    self.rakes = true;
    self.leads = 0;
    const long: u16 = if (self.nth == 0) leap_ticks else next_leap_ticks;
    const high: f64 = if (self.nth == 0) 9 else 14;
    const share = @as(f64, @floatFromInt(self.ticks)) / @as(f64, @floatFromInt(long));
    const eased = share * share * share;
    self.neck = self.from + (on(context, told, i) - self.from) * Corpse.all(eased);
    self.neck[2] += high * trig.sin(eased * std.math.pi);
    self.pays(told, 1.06);
    self.keeps_out();
    if (self.ticks < long) return;
    self.rakes = false;
    const harm = fight_form_zombie_gallows.lands_harm[told.gain()];
    if (strikes(context, i, harm, .light)) self.says(context, told, .seizes);
    if (!scene.mobs.alive(i) or !foe.takes(scene, i)) return self.goes_on(context, told);
    self.arms = i;
    self.begins(.butts);
}

fn strikes(context: Context, i: u8, harm: u16, weight: combat.Weight) bool {
    const scene = context.scene;
    const from = scene.player.feet_middle();
    fight_hit.hit_objects(scene, fixed.box_about(scene.mobs.feet(i), .{ 22, 16 }), weight);
    if (!fight_hit.hit_mob(scene, i, weight, harm, 3, from, null)) return false;
    const up = scene.mobs.size_px(i) * 0.5;
    scene.parts.burst(.spark, scene.mobs.feet(i), up, 5, 1.4, 1);
    scene.juice.shake = @max(scene.juice.shake, 2);
    return true;
}

// its head goes down and into him
fn butts(self: *Crawl, context: Context, told: *const Told) void {
    const back = 6;
    const gone: f64 = @floatFromInt(self.ticks);
    const side = told.side;
    if (self.ticks <= butt_lands) {
        const share = gone / butt_lands;
        self.neck = self.from + @Vector(3, f64){ 2.5 * side * share, 0, -4 * share };
    } else {
        const share = trig.sin((gone - butt_lands) / back * std.math.pi);
        self.neck = self.from + @Vector(3, f64){ -4 * side * share, 0, 3 * share };
    }
    const last = self.doing == .finishes;
    if (self.ticks == butt_lands) if (self.arms) |i| {
        const harm = fight_form_zombie_gallows.butt_harm[told.gain()];
        if (strikes(context, i, harm, .light)) self.says(context, told, .butts);
    };
    if (self.ticks < butt_ticks) return;
    self.neck = self.from;
    if (last) self.is_done(context, told) else self.goes_on(context, told);
}

// one more it can hold: the second one's hair takes him, the last one's rope goes round the first
fn goes_on(self: *Crawl, context: Context, told: *const Told) void {
    self.rakes = false;
    self.hands = .{ null, null };
    const scene = context.scene;
    self.nth += 1;
    const next = self.prey_of(scene) orelse return self.begins(.waits);
    if (told.level < 3) {
        self.locks[0] = .{ .mob = next };
        self.nth = self.count;
        return self.begins(.grows_hair);
    }
    self.tied = self.arms;
    self.arms = null;
    self.leaps_off(context, told);
}

fn grows_hair(self: *Crawl, context: Context, told: *const Told) void {
    for (&self.locks) |*lock| if (lock.mob != null) {
        lock.grown = @min(1, lock.grown + grows);
    };
    if (self.ticks < hair_ticks) return;
    for (self.locks) |lock| if (lock.mob) |i| {
        const harm = fight_form_zombie_gallows.lands_harm[told.gain()];
        if (strikes(context, i, harm, .light)) self.says(context, told, .seizes);
    };
    self.begins(.waits);
}

// hand over hand home with all it holds
fn is_dragged(self: *Crawl, context: Context, told: *const Told) void {
    const scene = context.scene;
    const pulls: f64 = @floatFromInt(self.pulls);
    const pull: f64 = @floatFromInt(fight_form_zombie_gallows.pull_ticks);
    const gone: f64 = @floatFromInt(self.ticks);
    const nth = @min(pulls - 1, @floor((gone - 1) / pull));
    const into = (gone - nth * pull) / pull;
    if (gone - nth * pull == GallowsDin.pulls_at) told.din.pulls(scene, @intFromFloat(nth));
    // he leans in for a third of it, then comes the pull
    const eased = ease_out(@max(0, into * 9 - 3) / 6);
    const share = (nth + eased) / pulls;
    const soft = share * share * (3 - 2 * share);
    const sideways = told.way[0] != 0;
    const to = [2]f64{
        told.him[0] + home_px * told.way[0],
        told.him[1] + 2 + home_px * told.way[1],
    };
    const up = number.mix(self.from[2], 9, @min(1, nth + into * 9 / 4));
    self.neck = .{
        number.mix(self.from[0], to[0], if (sideways) share else soft),
        number.mix(self.from[1], to[1], if (sideways) soft else share),
        up - 3 * trig.sin(eased * std.math.pi),
    };
    if (self.arms) |i| if (!foe.light(scene.mobs, i)) self.tugs(context, told, i, share);
    self.pays(told, 1.02);
    if (nth == 0) self.reel = number.mix(self.was_reel, self.reel, @min(1, into * 3));
    self.paid = 0;
    self.takes_along(context, told, share);
    if (self.ticks % fight_form_zombie_gallows.pull_ticks == 0) {
        scene.juice.shake = @max(scene.juice.shake, 2);
    }
    if (gone < pulls * pull) return;
    if (self.pulls > 1 and self.arms != null) return self.begins(.finishes);
    self.is_done(context, told);
}

fn ease_out(share: f64) f64 {
    const rest = 1 - @min(1, share);
    return 1 - rest * rest * rest;
}

/// px of the ground a big one comes at most, a pull
const tug_px = 9;

// too heavy to be dragged home: it comes a little with every pull, it stays on him
fn tugs(self: *Crawl, context: Context, told: *const Told, i: usize, share: f64) void {
    const goes = tug_px * @as(f64, @floatFromInt(self.pulls)) * share;
    const at = self.off[0];
    const sits = [2]f64{ self.from[0] - told.him[0], self.from[1] - told.him[1] };
    const far = @max(1, trig.hypot(sits[0], sits[1]));
    self.neck[0] = self.from[0] - sits[0] / far * goes;
    self.neck[1] = self.from[1] - sits[1] / far * goes;
    self.neck[2] = self.from[2];
    const mobs = context.scene.mobs;
    const is = Halter.ground_of(mobs, i);
    const step_most = 1.5;
    const wants = [2]f64{
        std.math.clamp(self.neck[0] + at[0] - is[0], -step_most, step_most),
        std.math.clamp((self.neck[1] - is[1]) * slant + at[1], -step_most, step_most),
    };
    const goes_by = fixed.from_floats(.{ @floatCast(wants[0]), @floatCast(wants[1]) });
    mobs.move(i, goes_by, context.scene.solid);
}

// they slide after it, closer together the nearer they are to him
fn takes_along(self: *Crawl, context: Context, told: *const Told, share: f64) void {
    const scene = context.scene;
    const mobs = scene.mobs;
    const closer = 1 - share * 0.55;
    for (self.held(), &self.off, &self.strays, 0..) |mob, off, *strays, nth| {
        const i = mob orelse continue;
        if (!foe.light(mobs, i)) {
            foe.hold(scene, i, mobs.middle(i), 0);
            continue;
        }
        const at = fixed.to_float(mobs.feet(i));
        const goal = [2]f64{
            self.neck[0] + (@abs(off[0]) * closer + 7) * told.side,
            self.neck[1] * slant + off[1] * closer,
        };
        const step_by = [2]f32{
            @floatCast((goal[0] - at[0]) * 0.45),
            @floatCast((goal[1] - at[1]) * 0.3),
        };
        const spot = mobs.middle(i) + fixed.from_floats(step_by);
        if (!foe.keeps(scene, i, spot, fixed.sub(8), strays, foe.strays_most)) {
            self.loses(nth);
            continue;
        }
        if (self.ticks % 2 != 0) continue;
        const goes = [2]f32{ at[0] + 2 * step_by[0], at[1] + 2 * step_by[1] };
        const least = 0.4;
        const moves = @abs(step_by[0]) + @abs(step_by[1]) > least;
        if (moves and !scene.wetness.is_water(fixed.px(mobs.feet(i)))) self.sods.tears(at, goes);
        if (moves and self.ticks % 8 == 0) scene.parts.burst(.clod, mobs.feet(i), 1, 3, 1, 1);
    }
}

fn loses(self: *Crawl, nth: usize) void {
    switch (nth) {
        0 => self.arms = null,
        1, 2 => self.locks[nth - 1] = .{},
        3 => self.tied = null,
        else => unreachable,
    }
}

// there it is done with them
fn is_done(self: *Crawl, context: Context, told: *const Told) void {
    const scene = context.scene;
    const mobs = scene.mobs;
    const had = self.held();
    self.lets_go();
    self.begins(.waits);
    const harm = fight_form_zombie_gallows.home_damage(told.gain(), told.run);
    var met = false;
    for (had) |mob| {
        const i = mob orelse continue;
        met = strikes(context, i, harm, .heavy) or met;
        scene.juice.shake = @max(scene.juice.shake, 4);
        if (!mobs.alive(i)) continue;
        const out: @Vector(2, i32) = .{ if (told.side > 0) fixed.one else -fixed.one, 0 };
        context.knocks.hurl(scene, i, out, fixed.sub(1.4), Knocks.slam_harm(harm));
    }
    if (met) self.says(context, told, .is_done);
}

// the rope takes it home, it swings out by itself
fn comes_home(self: *Crawl, scene: Scene, told: *const Told) void {
    const share = @as(f64, @floatFromInt(self.ticks)) / home_ticks;
    const eased = share * share * (3 - 2 * share);
    const under = told.hook - @Vector(3, f64){ 0, 0, hanged.ropes[told.gain()] };
    self.neck = self.from + (under - self.from) * Corpse.all(eased);
    self.neck[2] += 3 * trig.sin(eased * std.math.pi);
    self.pays(told, 1 + 0.06 * (1 - eased));
    if (self.ticks < home_ticks) return;
    self.reel = 1;
    self.paid = 0;
    self.pinned = false;
    told.corpse.pin = null;
    self.doing = .rests;
    GallowsDin.is_home(scene);
}

// its fingers' way through the air, a frame of two ticks each
fn follows_claws(self: *Crawl, corpse: *const Corpse) void {
    if (corpse.ticks % 2 != 0) return;
    std.mem.copyForwards(Claw, self.claws[0 .. claws_most - 1], self.claws[1..]);
    const left = corpse.limb(.hand_l);
    const right = corpse.limb(.hand_r);
    const middle = (left + right) * Corpse.all(0.5);
    self.claws[claws_most - 1] = .{
        .at = .{ middle[0], middle[1] * slant - middle[2] },
        .live = self.rakes,
    };
}
