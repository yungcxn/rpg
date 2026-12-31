//! one more rope on the gallows: thrown, shut round a foe, hauled up with him; empty it runs home

noose: Noose = .{},
doing: Doing = .gone,
/// ticks it has done that
ticks: u16 = 0,
/// how it is thrown
cast: fight_form_zombie_gallows.Cast = fight_form_zombie_gallows.cast_of(false),
/// whom it is thrown at, then who hangs in it
mob: ?u8 = null,
/// too heavy to hang: it holds him by an arm
big: bool = false,
/// 0 shut, 1 wide
open: f64 = 1,
/// px it hangs by, px it was let out to
rests: f64 = 0,
flown: f64 = 0,
/// where its end was as it left, where it goes with nobody there
from: @Vector(3, f64) = @splat(0),
to: @Vector(3, f64) = @splat(0),
/// ticks he was off from under it
strays: u8 = 0,
/// times he was pulled as the rest went round
pulled: u8 = 0,
/// how he hangs: px off the ground, degrees he leans, px his body is behind the noose
lifted: f32 = 0,
turned: f32 = 0,
apart: [2]f32 = .{ 0, 0 },

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const foe = @import("../foe.zig");
const Scene = @import("../../Scene.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const number = @import("../../../art/base/number.zig");
const fight_form_zombie_gallows = @import("../../../fight/form/zombie/gallows.zig");
const fight_hit = @import("../../fight/hit.zig");
const Corpse = @import("Corpse.zig");
const Noose = @import("Noose.zig");

const Halter = @This();
const slant = Corpse.slant;

const Doing = enum {
    gone,
    /// it hangs open, he winds up
    ready,
    flies,
    hauls,
    hangs,
    /// empty: a moment, then up to the arm
    empties,
};
const empty_for = 12;
const goes_up_in = 24;
/// of its length, up at the arm
const rolled_up = 0.12;
const winds_short = 0.5;
/// ticks a wall may keep him from under it before he falls out
const snags_after = 8;
/// swung he goes over what stands there, his body on the ground catches up
const swung_snags_after = 60;

pub fn is_free(self: *const Halter) bool {
    return switch (self.doing) {
        .gone, .empties => true,
        .ready, .flies, .hauls, .hangs => false,
    };
}

/// who hangs there and is no big one
pub fn small(self: *const Halter) ?u8 {
    return if (self.holds_him() and !self.big) self.mob else null;
}

pub fn holds_big(self: *const Halter) bool {
    return self.holds_him() and self.big;
}

fn holds_him(self: *const Halter) bool {
    return self.noose.holds != .nobody;
}

fn begins(self: *Halter, doing: Doing) void {
    self.doing = doing;
    self.ticks = 0;
}

pub fn readies(self: *Halter, place: fight_form_zombie_gallows.Place, hook: @Vector(3, f64)) void {
    self.vanishes();
    self.rests = place.long;
    self.open = 1;
    self.noose.spot = place.spot;
    self.noose.long = place.long * winds_short;
    self.noose.hang(hook);
    self.begins(.ready);
}

/// at `mob`, or where nobody stands: `misses_at`
pub fn flies(
    self: *Halter,
    cast: fight_form_zombie_gallows.Cast,
    mobs: *const Mobs,
    mob: ?u8,
    misses_at: @Vector(3, f64),
    hook: @Vector(3, f64),
) void {
    self.cast = cast;
    self.mob = mob;
    self.to = misses_at;
    self.from = self.noose.end();
    const neck = if (mob) |i| neck_of(mobs, i) else misses_at;
    self.flown = @max(self.rests, Corpse.length_of(neck - hook) + 14);
    self.noose.long = self.flown;
    self.begins(.flies);
}

/// where a noose shuts round him
fn neck_of(mobs: *const Mobs, i: usize) @Vector(3, f64) {
    const at = ground_of(mobs, i);
    if (foe.light(mobs, i)) return .{ at[0], at[1], neck_up(mobs, i) };
    return .{ at[0], at[1] + 1, @as(f64, mobs.size_px(i)) * 0.5 };
}

fn neck_up(mobs: *const Mobs, i: usize) f64 {
    return @as(f64, mobs.size_px(i)) * 0.72;
}

/// px of the ground as it is
pub fn ground_of(mobs: *const Mobs, i: usize) [2]f64 {
    const at = fixed.to_float(mobs.feet(i));
    return .{ at[0], @as(f64, at[1]) / slant };
}

/// out of it he is free, it goes home empty
pub fn drops(self: *Halter) void {
    self.mob = null;
    self.big = false;
    self.noose.holds = .nobody;
    self.noose.aim = null;
    self.noose.kick = 0;
    self.open = 0.5;
    self.apart = .{ 0, 0 };
    self.flown = self.noose.long;
    self.begins(.empties);
}

/// at once, whoever is in it is free
pub fn vanishes(self: *Halter) void {
    self.doing = .gone;
    self.mob = null;
    self.big = false;
    self.lifted = 0;
    self.turned = 0;
    self.apart = .{ 0, 0 };
    self.noose.aim = null;
    self.noose.kick = 0;
    self.noose.holds = .nobody;
}

pub const Told = struct {
    hook: @Vector(3, f64),
    swinging: bool,
    /// hp the shutting noose takes
    harm: u16,
};

/// so many ticks into being hauled up with somebody in it
pub fn hauls_at(self: *const Halter, ticks: u16) bool {
    return self.doing == .hauls and self.ticks == ticks and self.small() != null;
}

/// what happened on this tick: it met somebody, and shut round him; empty it runs home
pub const News = struct { met: bool = false, shuts: bool = false, reels: bool = false };

pub fn step(self: *Halter, scene: Scene, told: Told) News {
    if (self.doing == .gone) return .{};
    if (self.holds_him() and !scene.mobs.alive(self.mob.?)) self.drops();
    var news = self.goes_on(scene, told);
    news.reels = switch (self.doing) {
        .empties => self.ticks == empty_for,
        .hauls => self.ticks == 1 and !self.holds_him(),
        .gone, .ready, .flies, .hangs => false,
    };
    if (self.doing == .gone) return .{};
    if (self.holds_big()) self.noose.holds = .{ .big = neck_of(scene.mobs, self.mob.?) };
    self.noose.step(.{
        .hook = told.hook,
        .frame = scene.tick / 2,
        .ends = scene.tick % 2 == 1,
        .swinging = told.swinging,
    });
    const snags: u8 = if (told.swinging) swung_snags_after else snags_after;
    if (self.small()) |i| self.carries(scene, i, snags);
    return news;
}

fn goes_on(self: *Halter, scene: Scene, told: Told) News {
    const cast = &self.cast;
    self.ticks += 1;
    const gone: f64 = @floatFromInt(self.ticks);
    switch (self.doing) {
        .gone, .ready => {},
        .flies => {
            const share = gone / @as(f64, @floatFromInt(cast.flies));
            if (self.mob) |i| if (!scene.mobs.alive(i)) {
                self.mob = null;
            };
            const goal = if (self.mob) |i| neck_of(scene.mobs, i) else self.to;
            var aim = self.from + (goal - self.from) * Corpse.all(share);
            aim[2] += cast.high * trig.sin(share * std.math.pi);
            self.noose.aim = aim;
            self.open = @min(1, 0.4 + share);
            if (self.ticks < cast.flies) return .{};
            return self.shuts_on(scene, told);
        },
        .hauls => {
            const share = gone / @as(f64, @floatFromInt(cast.takes));
            const eased = share * share * (3 - 2 * share);
            self.noose.long = number.mix(self.flown, self.rests, eased);
            if (self.ticks < cast.takes) return .{};
            if (self.holds_him()) self.begins(.hangs) else self.begins(.gone);
        },
        .hangs => {},
        .empties => {
            if (self.ticks <= empty_for) return .{};
            const share = (gone - empty_for) / goes_up_in;
            const eased = share * share * (3 - 2 * share);
            self.noose.long = number.mix(self.flown, self.rests * rolled_up, eased);
            self.open = 0.5 * @min(1, 2.2 * (1 - share));
            if (self.ticks >= empty_for + goes_up_in) self.begins(.gone);
        },
    }
    return .{};
}

fn shuts_on(self: *Halter, scene: Scene, told: Told) News {
    const end = self.noose.end();
    const lands = fixed.from_floats(.{ @floatCast(end[0]), @floatCast(end[1] * slant) });
    fight_hit.hit_objects(scene, fixed.box_about(lands, .{ 20, 16 }), .light);
    self.noose.aim = null;
    self.begins(.hauls);
    const i = self.mob orelse return .{};
    self.mob = null;
    const from = scene.player.feet_middle();
    if (!fight_hit.hit_mob(scene, i, .light, told.harm, 1, from, null)) return .{};
    const met: News = .{ .met = true };
    if (!scene.mobs.alive(i)) return met;
    const light = foe.light(scene.mobs, i);
    if (light and (foe.slips(scene.mobs, i) or !foe.takes(scene, i))) return met;
    self.mob = i;
    self.big = !light;
    self.open = 0;
    self.strays = 0;
    self.pulled = 0;
    self.lifted = 0;
    self.turned = 0;
    self.noose.kick = 1;
    self.noose.holds = if (light)
        .{ .small = neck_up(scene.mobs, i) }
    else
        .{ .big = neck_of(scene.mobs, i) };
    const shut: News = .{ .met = true, .shuts = true };
    if (light) return shut;
    // it stays where it is, on a rope a little longer than the way to it
    self.noose.long = Corpse.length_of(neck_of(scene.mobs, i) - told.hook) * 1.06;
    self.begins(.hangs);
    return shut;
}

// he goes where the noose goes
fn carries(self: *Halter, scene: Scene, i: usize, snags: u8) void {
    const mobs = scene.mobs;
    const end = self.noose.end();
    const feet = fixed.from_floats(.{ @floatCast(end[0]), @floatCast(end[1] * slant) });
    const spot = mobs.middle(i) + feet - mobs.feet(i);
    if (!foe.keeps(scene, i, spot, fixed.sub(12), &self.strays, snags)) return self.drops();
    self.lifted = @floatCast(@max(0, end[2] - neck_up(mobs, i)));
    const above = self.noose.at[Noose.links - 2];
    const leans = trig.atan2(above[0] - end[0], @max(1, above[2] - end[2]));
    self.turned = @floatCast(std.math.clamp(leans * 180.0 / std.math.pi, -80, 80));
}

/// once the mobs moved: how far he is behind the noose, no body is as quick
pub fn after_mobs(self: *Halter, scene: Scene) void {
    self.apart = .{ 0, 0 };
    const i = self.small() orelse return;
    const end = self.noose.end();
    const at = ground_of(scene.mobs, i);
    self.apart = .{ @floatCast(end[0] - at[0]), @floatCast((end[1] - at[1]) * slant) };
}

/// px a big one on it has gone past its length
pub fn over(self: *const Halter, hook: @Vector(3, f64)) f64 {
    return Corpse.length_of(self.noose.end() - hook) - self.noose.long;
}
