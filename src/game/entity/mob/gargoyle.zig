//! the gargoyle's rules: stone only in a statue, flesh outside; three empty ones broken undo him

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const world_grid = @import("../../world/grid.zig");
const Mobs = @import("../Mobs.zig");
const act = @import("act.zig");
const cue = @import("cue.zig");
const mob_kind = @import("kind.zig");
const entity_mob = @import("../mob.zig");

pub const row = mob_kind.kind_row(.{
    .heft = .big,
    .shies_light = false,
    .sound_falls_off = true,
    .bleeds = .blood,
    .wreck_sound = .scrap,
    .hp = 110,
    .poise = 6,
    .senses = .{ .spot = fixed.sub(128), .give_up = fixed.sub(200) },
    .size = 32,
    .body = .{ 4, 2, 24, 28 },
    .base = .{ 6, 22, 20, 8 },
    .feet_dy = 13,
    .steep = 2,
    .attacks = &rakes,
    .death = 100,
    .run = fixed.sub(0.9),
    .own = true,
});

/// three bodies, the older the more of him is splinters and glass
pub const levels = 3;

// a level's rake: a level more is told shorter and harder
const rakes = blk: {
    var out: [levels]mob_kind.Attack = undefined;
    for (&out, 0..) |*attack, more| {
        const windup = 26 - 2 * more;
        attack.* = .{
            // he raises his claw as near for each: which one comes is his level's (acted)
            .reach = fixed.sub(42 + @as(comptime_float, more) / 8.0),
            .windup = windup,
            .lock = windup - 7,
            .active = 6,
            .recover = 34,
            .speed = fixed.sub(2.4),
            .harm = 18 + 2 * more,
            .claw = fixed.sub(20),
        };
    }
    break :blk out;
};

/// what his row's phase says: he goes after you, sits in a statue, trembles in it, slips out of its
/// front, runs to the next, climbs in; undone he sits down to be stone and it does not hold
pub const Phase = enum(u8) { stalks, stone, wakes, slips, homes, enters, fails };

pub const wakes_ticks = 22;
pub const slips_ticks = 8;
pub const enters_ticks = 7;
pub const fails_ticks = 75;
/// the longest he looks for the way home
const homes_ticks = 240;
/// the longest he waits in a move of his own
pub const longest = homes_ticks;
/// so often he rakes before he goes home
const rakes_out = 2;
/// he sits so long with somebody before him, a hash of the tick adds up to as many
const bides_ticks = 40;
const homes_run = fixed.sub(1.7);
const at_front = fixed.sub(2);
/// px in front of a statue he stands before he is in it and once he is out
const front_px = 20;

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @fromBackingInt(mobs.own.of(i).phase);
}

pub fn level_of(mobs: *const Mobs, i: usize) u8 {
    return @max(1, mobs.own.of(i).level);
}

/// any number says which of the three stands there
pub fn comes_as(mobs: *Mobs, i: usize, roll: u32) void {
    mobs.own.at(i).level = @intCast(1 + roll % levels);
}

/// the statue he sits in, comes out of or goes to
pub fn statue_of(mobs: *const Mobs, i: usize) usize {
    return @intCast(mobs.own.of(i).count);
}

pub fn in_stone(mobs: *const Mobs, i: usize) bool {
    if (mobs.state[i] != .own) return false;
    return switch (phase_of(mobs, i)) {
        .stone, .wakes => true,
        .stalks, .slips, .homes, .enters, .fails => false,
    };
}

/// chalk: no blow goes in, whatever is left of him
pub fn covered(mobs: *Mobs, i: usize) bool {
    return in_stone(mobs, i);
}

/// he sits in statue `which` with its feet at `at`, looking `way`
pub fn sits(mobs: *Mobs, i: usize, which: usize, at: @Vector(2, i32), way: @Vector(2, i32)) void {
    const own = mobs.own.at(i);
    own.count = @intCast(which);
    own.place = at;
    mobs.face[i] = fixed.unit(way);
    seat(mobs, i, at);
    settles(mobs, i);
}

fn settles(mobs: *Mobs, i: usize) void {
    go(mobs, i, .stone, 1);
    mobs.own.at(i).clock = bides_ticks;
}

fn seat(mobs: *Mobs, i: usize, at: @Vector(2, i32)) void {
    mobs.pos[i] += at - mobs.feet(i);
}

/// somebody stands before him: sooner or later he has enough of it
pub fn bides(mobs: *Mobs, i: usize, roll: u32) void {
    const own = mobs.own.at(i);
    if (phase_of(mobs, i) != .stone) return;
    own.clock -|= @intCast(1 + roll % 2);
    if (own.clock == 0) wakes(mobs, i);
}

/// struck in his stone, or one of the others is broken: he comes
pub fn wakes(mobs: *Mobs, i: usize) void {
    if (mobs.state[i] == .own and phase_of(mobs, i) == .stone) go(mobs, i, .wakes, wakes_ticks);
}

/// off to statue `which`, its feet at `at`, looking `way`
pub fn homes(mobs: *Mobs, i: usize, which: usize, at: @Vector(2, i32), way: @Vector(2, i32)) void {
    const own = mobs.own.at(i);
    own.count = @intCast(which);
    own.place = at;
    mobs.aim[i] = fixed.unit(way);
    go(mobs, i, .homes, homes_ticks);
}

/// what he goes to is gone, or no statue is his any more
pub fn turns_back(mobs: *Mobs, i: usize) void {
    if (phase_of(mobs, i) == .enters) seat(mobs, i, front(mobs, i));
    after_you(mobs, i);
}

/// he has raked enough, or has lost you: he wants a statue about him
pub fn wants_home(mobs: *const Mobs, i: usize) bool {
    const state = mobs.state[i];
    return state == .patrol or state == .chase and mobs.own.of(i).clock == 0;
}

/// undone he still tries: it climbs him and falls off
pub fn fails(mobs: *Mobs, i: usize) void {
    // how it climbs him is drawn from the side alone
    mobs.face[i] = .{ if (mobs.face[i][0] < 0) -fixed.one else fixed.one, 0 };
    go(mobs, i, .fails, fails_ticks);
}

fn go(mobs: *Mobs, i: usize, phase: Phase, ticks: u16) void {
    mobs.own.at(i).phase = @backingInt(phase);
    mobs.state[i] = .own;
    mobs.timer[i] = ticks;
}

fn after_you(mobs: *Mobs, i: usize) void {
    const own = mobs.own.at(i);
    own.phase = @backingInt(Phase.stalks);
    own.clock = rakes_out;
    mobs.state[i] = .chase;
    mobs.timer[i] = 0;
    mobs.aim[i] = .{ 0, 0 };
}

/// the spot of ground before his statue, `aim` the way it looks as he goes in and out
fn front(mobs: *const Mobs, i: usize) @Vector(2, i32) {
    return front_of(mobs.own.of(i).place, mobs.aim[i]);
}

/// the spot of ground before a statue with its feet at `at`, looking `way`
pub fn front_of(at: @Vector(2, i32), way: @Vector(2, i32)) @Vector(2, i32) {
    return at + fixed.scale(way, front_px * fixed.one);
}

/// after his turn: which rake is his, how many are left; what tears him out of a move ends it
pub fn acted(mobs: *Mobs, i: usize, event: ?entity_mob.Event) void {
    if (!mobs.alive(i)) return;
    const own = mobs.own.at(i);
    if (mobs.state[i] != .own) own.phase = @backingInt(Phase.stalks);
    if (event == .lunge) own.clock -|= 1;
    if (event != .windup) return;
    mobs.pick[i] = level_of(mobs, i) - 1;
    mobs.timer[i] = mobs.strike(i).windup;
}

/// his own state's tick; .fetch: he bursts out, .slam: it closes over him
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const own = mobs.own.at(i);
    const over = mobs.timer[i] == 0;
    switch (phase_of(mobs, i)) {
        .stalks => after_you(mobs, i),
        // nothing moves him in there
        .stone => {
            mobs.timer[i] = 1;
            seat(mobs, i, own.place);
        },
        .wakes => {
            seat(mobs, i, own.place);
            if (!over) return null;
            mobs.aim[i] = mobs.face[i];
            go(mobs, i, .slips, slips_ticks);
            return .fetch;
        },
        .slips => {
            slide(mobs, i, own.place, front(mobs, i), slips_ticks);
            if (over) after_you(mobs, i);
        },
        .homes => {
            const to = front(mobs, i) - mobs.feet(i);
            if (over) return after(mobs, i);
            if (fixed.within(to, .{ 0, 0 }, at_front)) {
                go(mobs, i, .enters, enters_ticks);
                return null;
            }
            const next = past(mobs, i) - mobs.feet(i);
            mobs.face[i] = fixed.unit(next);
            const pace = @min(homes_run, fixed.len(next));
            mobs.go_round(i, fixed.scale(mobs.face[i], pace), next, turn.solid);
        },
        .enters => {
            mobs.face[i] = -mobs.aim[i];
            slide(mobs, i, front(mobs, i), own.place, enters_ticks);
            if (!over) return null;
            mobs.face[i] = mobs.aim[i];
            settles(mobs, i);
            return .slam;
        },
        .fails => if (over) after_you(mobs, i),
    }
    return null;
}

// px to the side of a statue he is clear of it, and on his way past it
const clear_px = 20;
const past_px = 24;

// where he runs next: from behind it past its nearer side, then round to its front
fn past(mobs: *const Mobs, i: usize) @Vector(2, i32) {
    const way = mobs.aim[i];
    const across = @Vector(2, i32){ -way[1], way[0] };
    const place = mobs.own.of(i).place;
    const off = mobs.feet(i) - place;
    const ahead = @divTrunc(fixed.dot(off, way), fixed.one);
    const aside = @divTrunc(fixed.dot(off, across), fixed.one);
    if (ahead >= (front_px - 4) * fixed.one) return front(mobs, i);
    const side: i32 = if (aside < 0) -1 else 1;
    const beside = place + fixed.scale(across, side * past_px * fixed.one);
    const is_clear = @abs(aside) >= clear_px * fixed.one;
    const along = if (is_clear) front_px * fixed.one else @max(ahead, -past_px * fixed.one);
    return beside + fixed.scale(way, @intCast(along));
}

fn after(mobs: *Mobs, i: usize) ?entity_mob.Event {
    after_you(mobs, i);
    return null;
}

// a tick of the few from `from` to `to`, through the statue's own tile
fn slide(mobs: *Mobs, i: usize, from: @Vector(2, i32), to: @Vector(2, i32), ticks: i32) void {
    const left: @Vector(2, i32) = @splat(mobs.timer[i]);
    seat(mobs, i, to + @divTrunc((from - to) * left, @as(@Vector(2, i32), @splat(ticks))));
    mobs.walked[i] = true;
}

pub const sound = cue.voiced;

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;
const t = std.testing;
const down = @Vector(2, i32){ 0, fixed.one };

fn seated() Mobs {
    var mobs = Mobs.init(&.{home}, &.{.gargoyle});
    comes_as(&mobs, 0, 1);
    sits(&mobs, 0, 3, fixed.from_px(.{ 648, 510 }), down);
    return mobs;
}

fn turn_of(mobs: *Mobs, off: [2]i32) ?entity_mob.Event {
    const at = mobs.feet(0) + fixed.from_px(off);
    return mobs.update(0, at, 0, &open_ground, &open_ground);
}

test "in a statue no blow goes in and nothing moves him; he slips out of its front" {
    var mobs = seated();
    const place = mobs.feet(0);
    for (0..300) |_| _ = turn_of(&mobs, .{ 30, 0 });
    try t.expect(in_stone(&mobs, 0) and mobs.row(0).hp == mobs.hp[0]);
    try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, place, 90, 9));
    mobs.pos[0] += fixed.from_px(.{ 9, 0 });
    _ = turn_of(&mobs, .{ 30, 0 });
    try t.expectEqual(place, mobs.feet(0));
    wakes(&mobs, 0);
    var ticks: usize = 1;
    while (turn_of(&mobs, .{ 30, 0 }) != .fetch) ticks += 1;
    try t.expectEqual(wakes_ticks, ticks);
    for (0..slips_ticks) |_| _ = turn_of(&mobs, .{ 60, 0 });
    try t.expectEqual(front_of(place, down), mobs.feet(0));
    try t.expect(mobs.state[0] == .chase and !in_stone(&mobs, 0));
}

test "outside he is flesh to the sliver; after his rakes he runs home and is stone again" {
    var mobs = seated();
    const place = mobs.feet(0);
    wakes(&mobs, 0);
    for (0..wakes_ticks + slips_ticks) |_| _ = turn_of(&mobs, .{ 60, 0 });
    try t.expectEqual(entity_mob.Hit.chip, mobs.hit(0, place, 200, 1));
    try t.expectEqual(1, mobs.hp[0]);
    var raked: usize = 0;
    for (0..600) |_| {
        if (wants_home(&mobs, 0)) break;
        raked += @intFromBool(turn_of(&mobs, .{ 20, 0 }) == .lunge);
    } else return error.NeverTired;
    try t.expectEqual(rakes_out, raked);
    homes(&mobs, 0, 3, place, down);
    for (0..homes_ticks + enters_ticks) |_| {
        if (turn_of(&mobs, .{ 60, 0 }) == .slam) break;
    } else return error.NeverHome;
    try t.expect(in_stone(&mobs, 0));
    try t.expectEqual(place, mobs.feet(0));
}

test "undone the stone does not hold: he sits there open, any blow ends him" {
    var mobs = seated();
    mobs.shield[0].heat();
    fails(&mobs, 0);
    for (0..fails_ticks - 1) |_| _ = turn_of(&mobs, .{ 60, 0 });
    var struck_down = mobs;
    try t.expectEqual(entity_mob.Hit.down, struck_down.hit(0, mobs.feet(0), 1, 0));
    _ = turn_of(&mobs, .{ 60, 0 });
    try t.expect(mobs.state[0] == .chase);
}
