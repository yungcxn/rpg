//! the dead men of the flag: they climb out of the turf, fight what the skull bit, and go to rags

men: [most]Crewman = @splat(.{}),
called: u8 = 0,
level: u2 = 0,
// the flag was held for them: they stay longer, a man alone cuts twice
held: bool = false,
// ticks until the last of them is gone, counted from the first man's feet
life: u16 = 0,
// his own blow has named them another foe once
renamed: bool = false,
prey: ?u8 = null,
// blows of the others the axe waits for, and whether it is on its way down
reels: u8 = 0,

const Crew = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const world_grid = @import("../../../world/grid.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Crewman = @import("../../../entity/Crewman.zig");
const entity_mob = @import("../../../entity/mob.zig");
const fight_hit = @import("../../fight/hit.zig");
const Scene = @import("../../Scene.zig");
const foe = @import("../foe.zig");
const FlagDin = @import("Din.zig");
const FelledMan = @import("../../../art/form/pirate/FelledMan.zig");

const most = Crewman.most;

/// px before his feet along his look and across it where each climbs out
const spots = [most][2]i32{ .{ 46, 15 }, .{ 62, -20 }, .{ 70, 23 } };
const nearer = 16;
const apart_ticks = 12;
pub const climb_ticks = 24;
pub const sink_ticks = [2]u16{ 20, 28 };
pub const rags_ticks = 20;
pub const scatter_ticks = 2 * FelledMan.life;
const tapped_life = 104;
const held_life = [most]u16{ 132, 196, 214 };
const leaves_apart = 16;
const more_life = 68;
const seeks_px = 112;
// ticks after a blow he only keeps his place: the foe gets its turn
const gathers = 36;
/// where they keep round him while there is nobody to fight
const guard_spots = [most][2]i32{ .{ 29, 7 }, .{ -26, 9 }, .{ 14, 18 } };
const feet_box = [4]i32{ -4, -3, 8, 4 };
const harm = std.EnumArray(Crewman.Kind, [3]u16).init(.{
    .sabre = .{ 8, 9, 10 },
    .pike = .{ 9, 10, 12 },
    .axe = .{ 24, 26, 30 },
});
const poise = std.EnumArray(Crewman.Kind, u8).init(.{ .sabre = 1, .pike = 1, .axe = 3 });
const reach = std.EnumArray(Crewman.Kind, i32).init(.{ .sabre = 31, .pike = 41, .axe = 36 });
const across = std.EnumArray(Crewman.Kind, i32).init(.{ .sabre = 13, .pike = 13, .axe = 21 });

/// `count` men for the foe the skull then bites, or for whoever stands near
pub fn call(self: *Crew, scene: Scene, count: u8, held: bool) void {
    const player = scene.player;
    self.called = count;
    self.level = player.gain;
    self.held = held;
    self.life = if (held) held_life[count - 1] else tapped_life;
    self.renamed = false;
    self.prey = null;
    self.reels = 0;
    for (self.men[0..count], 0..) |*man, i| {
        const at = spot(scene, i) orelse {
            man.* = .{};
            continue;
        };
        man.* = .{ .phase = .waits, .kind = @fromBackingInt(@intCast(i)), .at = at, .from = at };
        man.left = player.dir == .left;
    }
}

// not in a wall, nearer to him where a foe stands or the first place is taken; none: null
pub fn spot(scene: Scene, i: usize) ?@Vector(2, i32) {
    const player = scene.player;
    const way = player.dir.way();
    const side: @Vector(2, i32) = if (way[0] != 0) .{ 0, 1 } else .{ 1, 0 };
    for (0..4) |tries| {
        const on = spots[i][0] - nearer * @as(i32, @intCast(tries));
        const across_px: @Vector(2, i32) = @splat(spots[i][1]);
        const px = way * @as(@Vector(2, i32), @splat(on)) + side * across_px;
        const at = player.feet_middle() + fixed.from_px(px);
        if (world_grid.Tiles.first_solid_in(scene.solid, feet_at(at)) != null) continue;
        if (tries == 0 and scene.mobs.nearest(at, 14 * fixed.one, {}, none_skipped) != null)
            continue;
        return at;
    }
    return null;
}

fn none_skipped(_: void, _: usize) bool {
    return false;
}

fn feet_at(at: @Vector(2, i32)) [4]i32 {
    const px = fixed.px(at);
    return .{ px[0] + feet_box[0], px[1] + feet_box[1], feet_box[2], feet_box[3] };
}

pub fn any(self: *const Crew) bool {
    for (&self.men) |*man| if (man.phase != .none) return true;
    return false;
}

/// a new call, another weapon, his fall: they come apart where they are
pub fn dismiss(self: *Crew, scene: Scene) void {
    for (&self.men) |*man| switch (man.phase) {
        .none, .scatters => {},
        .waits => man.phase = .none,
        .climbs, .fights, .leaves => {
            man.enter(.scatters);
            FlagDin.say_from(scene, "crew_broken", self.level, 0, man.at);
        },
    };
}

/// his own blow on another foe names it: they turn to it and stay longer, once a call
pub fn name(self: *Crew, i: usize) void {
    if (!self.any() or self.prey == @as(?u8, @intCast(i))) return;
    self.prey = @intCast(i);
    if (!self.renamed) self.life += more_life;
    self.renamed = true;
    for (&self.men) |*man| if (man.stands() and man.deed.ticks() == 0) man.begin(.upright);
}

/// `comes`: the skull is done, who waits may climb out
pub fn step(self: *Crew, scene: Scene, comes: bool) void {
    if (!self.any()) return;
    self.life -|= @intFromBool(self.men[0].phase != .waits and self.men[0].phase != .climbs);
    self.look_for(scene);
    for (0..most) |k| if (comes or self.men[k].phase != .waits) self.turn(scene, k);
}

// the one bit or named, it down: the nearest to him
fn look_for(self: *Crew, scene: Scene) void {
    if (self.prey) |i| if (scene.mobs.alive(i)) return;
    const from = scene.player.feet_middle();
    const next = scene.mobs.nearest(from, seeks_px * fixed.one, {}, none_skipped);
    self.prey = if (next) |i| @intCast(i) else null;
}

fn turn(self: *Crew, scene: Scene, k: usize) void {
    const man = &self.men[k];
    const age = man.age;
    man.age += 1;
    switch (man.phase) {
        .none => {},
        .waits => if (age >= apart_ticks * k) {
            man.enter(.climbs);
            switch (man.kind) {
                .sabre => FlagDin.say_from(scene, "rise_sabre", self.level, k, man.at),
                .pike => FlagDin.say_from(scene, "rise_pike", self.level, k, man.at),
                .axe => FlagDin.say_from(scene, "rise_axe", self.level, k, man.at),
            }
        },
        .climbs => if (age >= climb_ticks) man.enter(.fights),
        .fights => {
            const leaves = self.life <= self.leaving(k);
            if (leaves and man.deed.ticks() == 0) {
                man.enter(.leaves);
                return FlagDin.say_from(scene, "go_fade", self.level, k, man.at);
            }
            self.fight(scene, k);
        },
        .leaves => {
            const sinks = sink_ticks[@intFromBool(self.held)];
            if (age == sinks) FlagDin.say_from(scene, "go_rags", self.level, k, man.at);
            if (age >= sinks + rags_ticks) man.phase = .none;
        },
        .scatters => if (age >= scatter_ticks) {
            man.phase = .none;
        },
    }
}

// what is left of the call's life as man k begins to go: the last called goes last
fn leaving(self: *const Crew, k: usize) u16 {
    const later: u16 = @intCast(self.called - 1 - @min(k, self.called - 1));
    return sink_ticks[@intFromBool(self.held)] + rags_ticks + leaves_apart * later;
}

fn fight(self: *Crew, scene: Scene, k: usize) void {
    const man = &self.men[k];
    man.rested +|= 1;
    if (man.deed.ticks() > 0) return self.act(scene, k);
    if (in_way(scene, man)) return self.give_way(scene, k);
    const i = self.prey orelse return self.keep_guard(scene, k);
    const late = self.life <= self.leaving(k) + leaves_apart;
    man.faces(scene.mobs.feet(i));
    const deed: ?Crewman.Deed = if (late) null else switch (man.kind) {
        .sabre => self.sabre(scene, man, i),
        .pike => pike(scene, man, i),
        .axe => self.axe(scene, man, i),
    };
    if (deed) |next| return man.begin(next);
    self.go(scene, k, self.place(scene, man, i), i);
}

// the deed under way: the ground it covers, its blow, what follows it
fn act(self: *Crew, scene: Scene, k: usize) void {
    const man = &self.men[k];
    const age = man.deed_age;
    man.deed_age += 1;
    self.swings(scene, man, age);
    const i = self.prey orelse {
        if (man.deed_age >= man.deed.ticks()) man.begin(.stand);
        return;
    };
    const lands = man.deed.lands();
    if (lands) |at| {
        if (age < at) self.close(scene, man, i, at - age);
        if (age == at) self.land(scene, man, i);
    } else if (man.deed == .back) self.shift(scene, man, .{ -man.ahead() * fixed.one, 0 });
    if (man.deed_age < man.deed.ticks()) return;
    const again = man.deed == .cut and self.held and self.alone() and
        scene.mobs.alive(i) and foe.light(scene.mobs, i);
    if (lands != null) man.rested = -gathers;
    // out of his jump he goes straight into the opening
    if (man.deed == .back) man.rested = 24;
    man.begin(if (again) .low else .stand);
}

// what is heard of a deed before it lands: a blade through the air, the axe on its way down
fn swings(self: *const Crew, scene: Scene, man: *const Crewman, age: u16) void {
    const lands = man.deed.lands() orelse {
        if (man.deed != .feint or age != 9) return;
        return FlagDin.say_from(scene, "crew_feint", self.level, 0, man.at);
    };
    if (man.kind == .sabre and age + 5 == lands) {
        FlagDin.say_from(scene, "crew_feint", self.level, 0, man.at);
    }
    if (man.deed != .chop or age + 6 != lands) return;
    const big = if (self.prey) |i| !foe.light(scene.mobs, i) else false;
    if (big) {
        FlagDin.say_from(scene, "axe_big", self.level, 0, man.at);
    } else FlagDin.say_from(scene, "axe_small", self.level, 0, man.at);
}

fn alone(self: *const Crew) bool {
    var n: usize = 0;
    for (&self.men) |*man| n += @intFromBool(man.stands());
    return n == 1;
}

// on to where his weapon meets it, there on the tick it lands
fn close(self: *const Crew, scene: Scene, man: *Crewman, i: usize, left: u16) void {
    const at = scene.mobs.feet(i);
    const near: i32 = switch (man.kind) {
        .sabre => 25,
        .pike => 34,
        .axe => 21,
    };
    const beside: i32 = if (man.at[1] > at[1]) 6 else -6;
    const row = if (man.kind == .axe) 14 else beside;
    const goal = at + fixed.from_px(.{ -man.ahead() * near, row });
    var way = goal - man.at;
    // never drawn back by its own blow
    if (way[0] * man.ahead() < 0) way[0] = 0;
    const share: f32 = 1 / @as(f32, @floatFromInt(left));
    const pace = fixed.from_floats(fixed.to_float(way) * @as(@Vector(2, f32), @splat(share)));
    self.shift(scene, man, pace);
}

fn land(self: *Crew, scene: Scene, man: *Crewman, i: usize) void {
    const mobs = scene.mobs;
    const to = fixed.px(mobs.feet(i) - man.at);
    const on = to[0] * man.ahead();
    const far = reach.get(man.kind) + @divTrunc(mobs.body_of(i)[2], 4);
    if (!mobs.alive(i) or on < -2 or on > far or @abs(to[1]) > across.get(man.kind)) return;
    const hurts = harm.get(man.kind)[self.level];
    fight_hit.hit_objects(scene, mobs.body_of(i), .flown);
    _ = fight_hit.hit_mob(scene, i, .flown, hurts, poise.get(man.kind), man.at, null);
    switch (man.kind) {
        .sabre => FlagDin.say_from(scene, "crew_cut", self.level, self.reels, man.at),
        .pike => FlagDin.say_from(scene, "crew_pike", self.level, self.reels, man.at),
        // his was heard coming down
        .axe => {},
    }
    self.reels = if (man.kind == .axe) 0 else self.reels +| 1;
}

const helpless = std.EnumSet(entity_mob.State).init(.{
    .recover = true,
    .stagger = true,
    .open = true,
    .flipped = true,
    .blind = true,
});

/// a foe that can not answer: reeling, laid open, over its own blow
fn is_open(mobs: *const Mobs, i: usize) bool {
    return helpless.contains(mobs.state[i]);
}

fn looks_at(mobs: *const Mobs, i: usize, at: @Vector(2, i32)) bool {
    const way = mobs.aim[i][0];
    return way == 0 or (way < 0) == (at[0] < mobs.feet(i)[0]);
}

fn near_enough(mobs: *const Mobs, man: *const Crewman, i: usize, px: i32) bool {
    const to = fixed.px(mobs.feet(i) - man.at);
    return @abs(to[0]) <= px and @abs(to[1]) <= 24;
}

// before it, just out of reach: a feint, a jump back from its strike, the cut into the opening
fn sabre(self: *const Crew, scene: Scene, man: *const Crewman, i: usize) ?Crewman.Deed {
    const mobs = scene.mobs;
    if (self.axe_falls() or !near_enough(mobs, man, i, 48)) return null;
    const seen = looks_at(mobs, i, man.at);
    if (mobs.state[i] == .windup and seen and man.rested < 24) return .back;
    if (man.rested < 8) return null;
    if (is_open(mobs, i) or !seen) return .cut;
    if (!self.held or man.rested >= 60) return .cut;
    return if (man.rested == 30) .feint else null;
}

// from behind it, while it looks at another
fn pike(scene: Scene, man: *const Crewman, i: usize) ?Crewman.Deed {
    const mobs = scene.mobs;
    if (man.rested < 8 or !near_enough(mobs, man, i, 60)) return null;
    return if (is_open(mobs, i) or !looks_at(mobs, i, man.at)) .thrust else null;
}

// two blows of the others and it still reels
fn axe(self: *const Crew, scene: Scene, man: *const Crewman, i: usize) ?Crewman.Deed {
    const mobs = scene.mobs;
    const lone = self.alone() and man.rested >= 60;
    const ready = self.reels >= 2 and is_open(mobs, i);
    return if ((ready or lone) and near_enough(mobs, man, i, 40)) .chop else null;
}

fn axe_falls(self: *const Crew) bool {
    const man = &self.men[@backingInt(Crewman.Kind.axe)];
    return man.stands() and man.deed == .chop and man.deed_age < 38;
}

// where he waits for his moment, always left or right of it
fn place(self: *const Crew, scene: Scene, man: *const Crewman, i: usize) @Vector(2, i32) {
    const mobs = scene.mobs;
    const at = mobs.feet(i);
    // alone he takes the side he comes from: a tapped call is too short for the way round
    const whose = if (self.called > 1) scene.player.feet_middle() else man.at;
    const his: i32 = if (whose[0] < at[0]) -1 else 1;
    const px: [2]i32 = switch (man.kind) {
        .sabre => if (self.axe_falls())
            .{ his * 39, -24 }
        else
            .{ his * 35, if (self.called > 1) -8 else 7 },
        .pike => behind: {
            const to = man.at[0] - at[0];
            const round = (to < 0) == (his < 0) or @abs(to) < 16 * fixed.one;
            const over: i32 = if (man.at[1] < at[1]) -1 else 1;
            break :behind if (round) .{ -his * 24, over * 26 } else .{ -his * 41, -6 };
        },
        .axe => .{ his * 13, 25 },
    };
    return at + fixed.from_px(px);
}

// he comes with the flag down their lane: out of it, faces to him
fn in_way(scene: Scene, man: *const Crewman) bool {
    const player = scene.player;
    if (player.mode != .attack or player.dir.way()[0] == 0) return false;
    const to = fixed.px(man.at - player.feet_middle());
    const on = to[0] * player.dir.way()[0];
    return on > -12 and on < 74 and @abs(to[1]) < 16;
}

fn give_way(self: *Crew, scene: Scene, k: usize) void {
    const man = &self.men[k];
    const row: i32 = if (man.kind == .sabre) -22 else 26;
    const goal: @Vector(2, i32) = .{ man.at[0], scene.player.feet_middle()[1] + row * fixed.one };
    self.go(scene, k, goal, null);
    man.begin(.aside);
}

fn keep_guard(self: *Crew, scene: Scene, k: usize) void {
    const man = &self.men[k];
    const goal = scene.player.feet_middle() + fixed.from_px(guard_spots[k]);
    self.go(scene, k, goal, null);
    if (man.deed == .stand) man.left = guard_spots[k][0] < 0;
}

/// a man's pace, subpixels a tick
const fastest = std.EnumArray(Crewman.Kind, f32).init(.{ .sabre = 1.25, .pike = 1.7, .axe = 1.3 });

// a step towards `goal`, clear of him, of every foe but `prey` and of each other
fn go(self: *Crew, scene: Scene, k: usize, goal: @Vector(2, i32), prey: ?usize) void {
    const man = &self.men[k];
    const way = fixed.to_float(goal - man.at);
    const far = @sqrt(@reduce(.Add, way * way));
    const guards = man.kind == .pike and prey != null;
    if (far < 1.6) return man.begin(if (guards) .guard else .stand);
    var to = way / @as(@Vector(2, f32), @splat(far));
    to += clear_of(man.at, scene.player.feet_middle(), if (man.kind == .axe) 23 else 30);
    for (0..scene.mobs.n) |i| {
        if (prey == i or !scene.mobs.alive(i)) continue;
        const wide: f32 = if (foe.light(scene.mobs, i)) 22 else 27;
        to += clear_of(man.at, scene.mobs.feet(i), wide);
    }
    for (&self.men, 0..) |*other, j| {
        if (j != k and other.stands()) to += clear_of(man.at, other.at, 20);
    }
    const pull = @max(1, @sqrt(@reduce(.Add, to * to)));
    const pace = @min(fastest.get(man.kind), 0.25 + far * 0.15) / pull;
    const before = man.at;
    self.shift(scene, man, fixed.from_floats(to * @Vector(2, f32){ pace, pace * 0.85 }));
    const gone = man.at - before;
    const back = gone[0] * man.ahead() < 0;
    man.walked += if (back) -fixed.len(gone) else fixed.len(gone);
    man.begin(.walk);
}

fn clear_of(at: @Vector(2, i32), other: @Vector(2, i32), wide: f32) @Vector(2, f32) {
    const off = fixed.to_float(at - other) * @Vector(2, f32){ 1, 1.6 };
    const far = @max(1, @sqrt(@reduce(.Add, off * off)));
    if (far >= wide) return .{ 0, 0 };
    const push = (wide - far) / wide * 2.4 / far;
    return off * @Vector(2, f32){ push, push * 0.8 };
}

fn shift(_: *const Crew, scene: Scene, man: *Crewman, by: @Vector(2, i32)) void {
    man.at = world_grid.Tiles.slide(scene.solid, man.at, by, feet_box).pos;
}
