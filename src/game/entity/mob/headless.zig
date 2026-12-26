//! the headless man's rules: he strikes where he last heard one, a blow at a silent spot is a crack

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
    .wreck_sound = .headless_death,
    .hp = 120,
    .poise = 6,
    .senses = .{ .spot = fixed.sub(150), .give_up = fixed.sub(190) },
    .size = 32,
    .body = .{ 6, 2, 20, 28 },
    .base = .{ 6, 22, 20, 8 },
    .feet_dy = 13,
    .steep = 2,
    .attacks = &[_]mob_kind.Attack{ chop, throw },
    .death = 90,
    .run = fixed.sub(0.8),
    .own = true,
});

pub const chop: mob_kind.Attack = .{
    .reach = fixed.sub(44),
    .windup = 34,
    .lock = 12,
    .active = 6,
    .recover = 34,
    .speed = fixed.sub(1.2),
    .harm = 28,
    .claw = fixed.sub(30),
};

/// his head, to where he hears one as it leaves his hand and on the way
pub const throw: mob_kind.Attack = .{
    .reach = fixed.sub(148),
    .from = fixed.sub(44),
    .rest = 40,
    .windup = 26,
    .lock = 26,
    .active = 6,
    .recover = 26,
    .speed = fixed.sub(0.4),
    .harm = 20,
    .parry = false,
    .thrown = true,
};

/// what his row's phase says: nothing to answer, or a noise he has not struck at yet
pub const Phase = enum(u8) { deaf, hears };

/// ticks a noise rings on: a blow that falls later than that falls on a silent spot
const rings_ticks = 12;
/// he stands and listens so long before he goes home
const listen_ticks = 200;
/// a noise he has not got to he lets go after so long, each tick held up counts for more
const after_ticks = 200;
const held_up = 10;
/// the longest he waits in a move of his own
pub const longest = after_ticks + held_up;
/// where a deaf one takes everybody to be
const nowhere = fixed.from_px(.{ 4 * entity_mob.band_padding_px, 0 });

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @fromBackingInt(mobs.own.of(i).phase);
}

/// his head is not in his hand
pub fn head_off(mobs: *const Mobs, i: usize) bool {
    return mobs.own.of(i).count > 0;
}

/// no noise since long enough
pub fn silent(mobs: *const Mobs, i: usize) bool {
    return mobs.own.of(i).clock == 0;
}

/// how far a noise carries to him: farther once he is after one
pub fn hears_within(mobs: *const Mobs, i: usize) i32 {
    return if (mobs.state[i] == .patrol) mobs.spot_reach(i) else row.senses.give_up;
}

/// a noise at `at`, or a touch: that is where he strikes next
pub fn hear(mobs: *Mobs, i: usize, at: @Vector(2, i32)) void {
    const own = mobs.own.at(i);
    own.place = at;
    own.clock = rings_ticks;
    own.phase = @backingInt(Phase.hears);
    if (mobs.state[i] != .own and mobs.state[i] != .chase) return;
    mobs.state[i] = .chase;
    mobs.timer[i] = 0;
}

/// where he takes the one he is after to be
pub fn target(mobs: *const Mobs, i: usize) @Vector(2, i32) {
    return switch (phase_of(mobs, i)) {
        .hears => mobs.own.of(i).place,
        .deaf => if (strikes(mobs.state[i])) mobs.own.of(i).place else mobs.feet(i) + nowhere,
    };
}

fn strikes(state: entity_mob.State) bool {
    return state == .windup or state == .lunge;
}

pub fn throws(mobs: *Mobs, i: usize) void {
    mobs.own.at(i).count = 1;
    mobs.own.at(i).rest = throw.rest;
}

pub fn catches(mobs: *Mobs, i: usize) void {
    mobs.own.at(i).count = 0;
}

/// a blow of his fell and met nobody: a crack where all is silent, none where one still is heard
pub fn missed(mobs: *Mobs, i: usize) bool {
    if (!silent(mobs, i)) return false;
    mobs.shield[i].crack();
    return true;
}

/// a cut tells him where it came from
pub fn struck(mobs: *Mobs, i: usize, from: @Vector(2, i32)) void {
    hear(mobs, i, from);
}

/// his own head came back at him: whatever he was after is gone from his ears
pub fn dazed(mobs: *Mobs, i: usize) void {
    mobs.own.at(i).phase = @backingInt(Phase.deaf);
    mobs.own.at(i).clock = 0;
}

/// after his turn: one noise is one blow, then he stands and listens for the next
pub fn acted(mobs: *Mobs, i: usize, event: ?entity_mob.Event) void {
    if (!mobs.alive(i)) return;
    const own = mobs.own.at(i);
    own.clock -|= 1;
    // no throw without a head
    if (head_off(mobs, i)) own.rest = @max(own.rest, throw.rest);
    if (event == .lunge) own.phase = @backingInt(Phase.deaf);
    // the axe came down on nobody: landed() comes after this and starts its recover anew
    const fell = mobs.state[i] == .recover and mobs.timer[i] == chop.recover;
    if (fell and mobs.pick[i] == 0) _ = missed(mobs, i);
    if (mobs.state[i] != .chase) return;
    // his timer runs up here, his turn took one off it: sooner full where a wall holds him up
    mobs.timer[i] += if (mobs.walked[i]) 2 else held_up;
    if (mobs.timer[i] >= after_ticks) own.phase = @backingInt(Phase.deaf);
    if (phase_of(mobs, i) == .hears) return;
    mobs.state[i] = .own;
    mobs.timer[i] = listen_ticks;
    mobs.aim[i] = .{ 0, 0 };
}

/// his own state's tick: he listens, then goes home
pub fn step(turn: act.Turn) ?entity_mob.Event {
    if (turn.mobs.timer[turn.i] > 0) return null;
    turn.mobs.state[turn.i] = .patrol;
    return null;
}

pub const sound = cue.voiced;

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;
const t = std.testing;

fn angry() Mobs {
    var mobs = Mobs.init(&.{home}, &.{.headless});
    mobs.state[0] = .chase;
    return mobs;
}

fn turn_of(mobs: *Mobs, tick: usize) ?entity_mob.Event {
    return mobs.update(0, target(mobs, 0), @intCast(tick), &open_ground, &open_ground);
}

// one noise at `off` px from his feet; the attack he answers with, null none within its time
fn answer(mobs: *Mobs, off: [2]i32) ?*const mob_kind.Attack {
    hear(mobs, 0, mobs.feet(0) + fixed.from_px(off));
    for (0..600) |tick| {
        if (turn_of(mobs, tick) == .lunge) return mobs.strike(0);
    }
    return null;
}

test "a silent one beside him is never struck at, a noise is: the axe near, the head far" {
    var mobs = angry();
    for (0..900) |tick| try t.expect(turn_of(&mobs, tick) != .windup);
    try t.expectEqual(entity_mob.State.patrol, mobs.state[0]);
    const near = answer(&mobs, .{ 30, 0 }).?;
    try t.expect(!near.thrown);
    for (0..100) |tick| _ = turn_of(&mobs, tick);
    try t.expect(answer(&mobs, .{ -110, 10 }).?.thrown);
}

test "one noise is one blow; three at silent spots and he is hot" {
    var mobs = angry();
    for (1..4) |cracks| {
        _ = answer(&mobs, .{ 30, 0 }).?;
        for (0..200) |tick| try t.expect(turn_of(&mobs, tick) != .windup);
        try t.expectEqual(cracks, mobs.shield[0].cracks);
    }
    try t.expect(mobs.shield[0].hot());
}

test "an axe that falls while one is still heard is no crack" {
    var mobs = angry();
    _ = answer(&mobs, .{ 30, 0 }).?;
    for (0..chop.active + 1) |tick| {
        hear(&mobs, 0, mobs.feet(0) + fixed.from_px(.{ 30, 0 }));
        _ = turn_of(&mobs, tick);
    }
    try t.expectEqual(0, mobs.shield[0].cracks);
}

test "without his head he walks to a far noise and chops there, never throws" {
    var mobs = angry();
    throws(&mobs, 0);
    const from = mobs.feet(0);
    try t.expect(!answer(&mobs, .{ 110, 0 }).?.thrown);
    try t.expect(mobs.feet(0)[0] - from[0] > fixed.sub(60));
    catches(&mobs, 0);
    for (0..100) |tick| _ = turn_of(&mobs, tick);
    try t.expect(answer(&mobs, .{ 110, 0 }).?.thrown);
}
