//! what comes up under the light: whom it has in its mouth, the bite, whom it gives back

const Beast = @This();

live: bool = false,
kind: Kind = .bite,
part: Part = .rises,
level: u2 = 1,
/// the middle of its hole, px
at: [2]f32 = .{ 0, 0 },
flip: bool = false,
/// ticks into that part of it
ticks: u16 = 0,
/// how hard it bites
harm: u16 = 0,
/// the small ones it has, one a mark; the big one hangs in its teeth
has: [most]?u8 = @splat(null),
big: ?u8 = null,
/// the small ones are in it: nobody sees them
inside: bool = false,
/// how far each was from its mark as it was caught, px, and when
off: [most + 1][2]f32 = @splat(.{ 0, 0 }),
caught: [most + 1]u16 = @splat(0),
scars: [most_scars]Scar = @splat(.{}),
next_scar: u8 = 0,

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const foe = @import("../foe.zig");
const Tosses = @import("../Tosses.zig");
const Scene = @import("../../Scene.zig");
const Dummy = @import("../../../entity/Dummy.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const fight_form_alien_lure = @import("../../../fight/form/alien/lure.zig");
const fight_hit = @import("../../fight/hit.zig");
const game_overworld = @import("../../../overworld.zig");

pub const Fx = fight_form_alien_lure.Beasts;
const Tables = alien_pack.Tables;
const most = 3;
const most_scars = 3;

/// one came, or many; the greatest comes for the great lamp alone
pub const Kind = enum { bite, feast, great };
pub const Part = enum { rises, holds, lets, gulps };

/// the torn ground it leaves
pub const Scar = struct {
    move: ?Fx.Move = null,
    level: u2 = 1,
    at: [2]f32 = .{ 0, 0 },
    flip: bool = false,
    age: u16 = 0,

    pub fn frame(scar: *const Scar) ?*const Tables.Frame {
        const move = scar.move orelse return null;
        if (scar.age >= Fx.ticks(move, scar.level, .right)) return null;
        const strip = Fx.strip(move, scar.level, .right);
        return &Tables.frames[strip.first + Tables.frame_at(strip, scar.age)];
    }
};

/// px round its middle it takes who stands there: across, up and down the field
const wide = std.enums.EnumArray(Kind, [alien_pack.levels]f32).init(.{
    .bite = .{ 16, 25, 32 },
    .feast = .{ 18, 29, 36 },
    .great = .{ 24, 35, 45 },
});
const more_wide = 10;
/// ticks it is still under the turf; who comes meanwhile is caught too
const under_for = 16;
/// ticks a caught one is drawn to its place
const drawn_for = 12;
const drawn_step = fixed.sub(2.4);
/// ticks into the swallowing the first lamp is given back, the next ones after it
pub const gives_back = 36;
pub const gives_every = 3;
/// ticks a big one hangs in its teeth
const holds_for = [2]u16{ 32, 20 };
const shut_again = 0.5;

pub fn half(kind: Kind, level: u2) f32 {
    return wide.get(kind)[level - 1];
}

/// `skins` how much light he gave for it, the bite needs none
pub fn rise(self: *Beast, kind: Kind, level: u2, at: [2]f32, flip: bool, harm: u16) void {
    const scars = self.scars;
    const next = self.next_scar;
    self.* = .{
        .live = true,
        .kind = kind,
        .level = level,
        .at = at,
        .flip = flip,
        .harm = harm,
        .scars = scars,
        .next_scar = next,
    };
}

/// how many stand where it would come up
pub fn near(scene: Scene, level: u2, at: [2]f32) struct { small: usize, big: usize } {
    var small: usize = 0;
    var big: usize = 0;
    for (0..scene.mobs.n) |i| {
        if (!stands_in(scene, i, at, half(.feast, level))) continue;
        if (foe.light(scene.mobs, i)) small += 1 else big += 1;
    }
    return .{ .small = small, .big = big };
}

fn stands_in(scene: Scene, i: usize, at: [2]f32, across: f32) bool {
    if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) return false;
    return covers(at, across, fixed.to_float(scene.mobs.feet(i)));
}

fn covers(at: [2]f32, across: f32, ground: [2]f32) bool {
    const deep = @max(16, across * 0.5);
    return @abs(ground[0] - at[0]) < across + more_wide and @abs(ground[1] - at[1]) < deep;
}

/// the jaws close over `ground`, px
pub fn reaches(self: *const Beast, ground: [2]f32) bool {
    return covers(self.at, half(self.kind, self.level), ground);
}

fn move_of(self: *const Beast) Fx.Move {
    return switch (self.part) {
        .rises => switch (self.kind) {
            .bite => .bite,
            .feast => .feast,
            .great => .great,
        },
        .holds => if (self.kind == .great) .great_hold else .hold,
        // the first level has no pose of its own for it
        .lets => .hold_end,
        .gulps => switch (self.kind) {
            .bite => .bite_gulp,
            .feast => .feast_gulp,
            .great => .great_gulp,
        },
    };
}

fn whole(self: *const Beast) u16 {
    return switch (self.part) {
        .holds => holds_for[@intFromBool(self.kind == .great)],
        .rises, .lets, .gulps => Fx.ticks(self.move_of(), self.level, .right),
    };
}

pub fn frame(self: *const Beast) ?*const Tables.Frame {
    if (!self.live) return null;
    const own = Fx.strip(self.move_of(), self.level, .right);
    if (own.count == 0) return null;
    const round = Fx.ticks(self.move_of(), self.level, .right);
    var tick = self.ticks;
    // held longer than its strip it goes round
    while (tick >= round) tick -= round;
    return &Tables.frames[own.first + Tables.frame_at(own, tick)];
}

/// px the lamps are over its hole as they ride up into its mouth, null: they do not
pub fn bait(self: *const Beast) ?f32 {
    if (self.part != .rises or self.ticks < under_for) return null;
    const own = Fx.mark(self.frame() orelse return null, .bait) orelse return null;
    return -@as(f32, @floatFromInt(own[1]));
}

/// foe `i` is in it
pub fn swallowed(self: *const Beast, i: usize) bool {
    const place = self.place_of(i) orelse return false;
    return self.live and self.inside and place != big_place;
}

const big_place = most;

fn place_of(self: *const Beast, i: usize) ?usize {
    for (self.has, 0..) |own, place| if (own == @as(u8, @intCast(i))) return place;
    return if (self.big == @as(u8, @intCast(i))) big_place else null;
}

fn mark_of(self: *const Beast, place: usize) ?[2]f32 {
    const marks = [most + 1]Fx.Mark{ .foe1, .foe2, .foe3, .big };
    const own = Fx.mark(self.frame() orelse return null, marks[place]) orelse return null;
    const x: f32 = @floatFromInt(own[0]);
    return .{ if (self.flip) -x else x, @floatFromInt(own[1]) };
}

/// px foe `i` is over the land in its mouth
pub fn height(self: *const Beast, i: usize) f32 {
    if (!self.live) return 0;
    const place = self.place_of(i) orelse return 0;
    const mark = self.mark_of(place) orelse return 0;
    return @max(0, -mark[1]);
}

pub const News = enum { none, breaks, shuts, sinks };

/// a tick of it; what it does with the turf and the lamps its owner shows
pub fn step(self: *Beast, scene: Scene, tosses: *Tosses) News {
    for (&self.scars) |*scar| scar.age +|= 1;
    if (!self.live) return .none;
    if (self.part == .rises and self.ticks <= under_for) self.catches(scene);
    if (self.part == .gulps and self.ticks == 0) self.closes(scene, tosses);
    if (self.part == .holds and self.ticks == 0) self.shuts(scene, tosses);
    self.carries(scene);
    const news: News = switch (self.part) {
        .rises => if (self.ticks == under_for) .breaks else .none,
        .holds => if (self.ticks == 0) .shuts else .none,
        .lets => .none,
        .gulps => switch (self.ticks) {
            0 => .shuts,
            sinks_at => .sinks,
            else => .none,
        },
    };
    self.ticks += 1;
    if (self.ticks < self.whole()) return news;
    self.goes_on(scene, tosses);
    return news;
}
const sinks_at = 34;

fn goes_on(self: *Beast, scene: Scene, tosses: *Tosses) void {
    self.ticks = 0;
    self.part = switch (self.part) {
        .rises => if (self.big != null) .holds else .gulps,
        .holds => if (self.level > 1 and self.kind != .great) .lets else .gulps,
        .lets => .gulps,
        .gulps => return self.goes_down(scene, tosses),
    };
}

fn catches(self: *Beast, scene: Scene) void {
    const across = half(self.kind, self.level);
    const room: usize = if (self.kind != .great and self.level == 1) 1 else most;
    for (0..scene.mobs.n) |i| {
        if (self.place_of(i) != null or !stands_in(scene, i, self.at, across)) continue;
        const light = foe.light(scene.mobs, i);
        const place = if (!light) big_place else for (self.has[0..room], 0..) |own, place| {
            if (own == null) break place;
        } else continue;
        // it has no teeth for a second big one, a bite none for the first
        if (!light and (self.big != null or self.kind == .bite)) continue;
        if (!foe.takes(scene, i)) continue;
        const mark = self.mark_of(place) orelse continue;
        const feet = fixed.to_float(scene.mobs.feet(i));
        self.off[place] = .{ feet[0] - self.at[0] - mark[0], feet[1] - self.at[1] };
        self.caught[place] = self.ticks;
        if (light) self.has[place] = @intCast(i) else self.big = @intCast(i);
    }
}

// each to its mark in the mouth, those inside under the land
fn carries(self: *const Beast, scene: Scene) void {
    for (0..most + 1) |place| {
        const i = (if (place == big_place) self.big else self.has[place]) orelse continue;
        if (!scene.mobs.alive(i)) continue;
        const mark = self.mark_of(place) orelse [2]f32{ 0, 0 };
        const since: f32 = @floatFromInt(self.ticks -| self.caught[place]);
        const left = if (self.part == .rises) @max(0, 1 - since / drawn_for) else 0;
        const to = fixed.from_floats(.{
            self.at[0] + mark[0] + self.off[place][0] * left,
            self.at[1] + self.off[place][1] * left,
        });
        const over = scene.mobs.middle(i) - scene.mobs.feet(i);
        foe.hold(scene, i, to + over, drawn_step);
    }
}

// the jaws close on all it has; who only stood beside is thrown off
fn shuts(self: *Beast, scene: Scene, tosses: *Tosses) void {
    const from = fixed.from_floats(self.at);
    var n: u16 = 0;
    for (self.has) |own| n += @intFromBool(own != null);
    const harm = self.harm + fight_form_alien_lure.harm.bite_more * (n -| 1);
    for (self.has) |own| if (own) |i| {
        _ = fight_hit.hit_mob(scene, i, .heavy, harm, 4, from, .thud);
    };
    if (self.big) |i| _ = fight_hit.hit_mob(scene, i, .heavy, harm, 4, from, .thud);
    const across = half(self.kind, self.level);
    for (0..scene.mobs.n) |i| {
        if (self.place_of(i) != null or !stands_in(scene, i, self.at, across)) continue;
        if (!fight_hit.hit_mob(scene, i, .heavy, harm / 2, 2, from, .thud)) continue;
        self.throws(scene, tosses, i, 26, 9);
    }
    const off = fixed.px(Dummy.feet(game_overworld.built.dummy) - from);
    const reach: i32 = @intFromFloat(across);
    if (@abs(off[0]) <= reach + 4 and @abs(off[1]) <= 14) {
        fight_hit.hit_dummy(scene, if (off[0] < 0) -1 else 1, harm, .heavy);
    }
    scene.juice.shake = @max(scene.juice.shake, @as(u8, if (self.kind == .great) 12 else 8));
    self.inside = true;
}

// after the shaking it bites once more, spits the big one out, swallows the rest
fn closes(self: *Beast, scene: Scene, tosses: *Tosses) void {
    const big = self.big orelse return self.shuts(scene, tosses);
    const again: u16 = @intFromFloat(@as(f32, @floatFromInt(self.harm)) * shut_again);
    const from = fixed.from_floats(self.at);
    _ = fight_hit.hit_mob(scene, big, .heavy, again, 4, from, .thud);
    self.big = null;
    self.throws(scene, tosses, big, 18, 8);
}

fn throws(
    self: *const Beast,
    scene: Scene,
    tosses: *Tosses,
    i: usize,
    px: f32,
    up: f32,
) void {
    if (!scene.mobs.alive(i)) return;
    const away = scene.mobs.feet(i) - fixed.from_floats(self.at);
    const him = fixed.from_floats(self.at) - scene.player.feet_middle();
    // right in the middle of it: on, away from him
    const middle = fixed.within(away, .{ 0, 0 }, 4 * fixed.one);
    tosses.tosses_up(scene, @intCast(i), .{
        .way = fixed.unit_or(if (middle) him else away, .{ fixed.one, 0 }),
        .px = px,
        .up = up,
        .ticks = 20,
        .lies = 10,
        .turns = null,
    });
}

// the grass closes torn over it: who lives comes up out of the hole again
fn goes_down(self: *Beast, scene: Scene, tosses: *Tosses) void {
    for (self.has) |own| if (own) |i| self.throws(scene, tosses, i, 24, 14);
    self.scars[self.next_scar] = .{
        .move = switch (self.kind) {
            .bite => .scar,
            .feast => .feast_scar,
            .great => .great_scar,
        },
        .level = self.level,
        .at = self.at,
        .flip = self.flip,
    };
    self.next_scar = (self.next_scar + 1) % most_scars;
    self.live = false;
}
