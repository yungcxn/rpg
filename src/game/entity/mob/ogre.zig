//! the ogre's rules: his club breaks the ground, struck on one spot it gives way and he sinks in

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const world_grid = @import("../../world/grid.zig");
const Mobs = @import("../Mobs.zig");
const Shield = @import("Shield.zig");
const act = @import("act.zig");
const cue = @import("cue.zig");
const mob_kind = @import("kind.zig");
const entity_mob = @import("../mob.zig");

pub const row = mob_kind.kind_row(.{
    .heft = .big,
    .shies_light = false,
    .sound_falls_off = true,
    .bleeds = .blood,
    .wreck_sound = .slam,
    .hp = 120,
    .poise = 6,
    .senses = .{ .spot = fixed.sub(128), .give_up = fixed.sub(180) },
    .size = 32,
    .body = .{ 6, 4, 20, 26 },
    .base = .{ 6, 22, 20, 8 },
    .feet_dy = 13,
    .steep = 3,
    .attacks = &[_]mob_kind.Attack{ smash, toss },
    .death = 34,
    .run = fixed.sub(0.6),
    .own = true,
});

const smash: mob_kind.Attack = .{
    .reach = fixed.sub(41),
    .windup = 36,
    .lock = 16,
    .active = 6,
    .recover = 44,
    .speed = fixed.sub(0.8),
    .harm = 30,
    .claw = fixed.sub(38),
    .parry = false,
};

/// from afar the stump off his back flies to where the player stands, then he comes on foot
pub const toss: mob_kind.Attack = .{
    .reach = fixed.sub(120),
    .from = fixed.sub(64),
    .rest = 240,
    .windup = 34,
    .lock = 10,
    .active = 4,
    .recover = 30,
    .speed = fixed.sub(0.2),
    .harm = 20,
    .parry = false,
    .thrown = true,
};

/// ticks a foot of his takes
pub const step_ticks = 14;

/// what his row's phase says: he strikes, he walks onto the ground he broke, it holds him, he is
/// out again and it gives no more
pub const Phase = enum(u8) { strikes, goes, sunk, freed };

// a blow this near the last one's place falls on the same ground
pub const same_ground = fixed.sub(14);
/// the looks of the broken ground: the row's count stops there
const breaks_most = Shield.hot_at + 1;
const go_speed = fixed.sub(0.65);
const go_ticks = 90;
const over_it = fixed.sub(4);
pub const sunk_ticks = 240;
/// he goes down over the first of them
pub const sinking_ticks = 10;
/// the longest he waits in a move of his own
pub const longest = sunk_ticks;

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @fromBackingInt(mobs.own.of(i).phase);
}

pub fn sunk(mobs: *const Mobs, i: usize) bool {
    return mobs.state[i] == .own and phase_of(mobs, i) == .sunk;
}

/// after his turn: a club come down breaks the ground there; once the third blow on one spot has
/// his shield hot he walks onto it
pub fn acted(mobs: *Mobs, i: usize, event: ?entity_mob.Event) void {
    if (event == .lunge and !mobs.strike(i).thrown) return strike_ground(mobs, i);
    if (mobs.state[i] != .chase or phase_of(mobs, i) != .goes) return;
    mobs.state[i] = .own;
    mobs.timer[i] = go_ticks;
}

fn strike_ground(mobs: *Mobs, i: usize) void {
    if (phase_of(mobs, i) != .strikes) return;
    const own = mobs.own.at(i);
    const at = mobs.feet(i) + mobs.claw_of(i);
    if (own.count == 0 or !fixed.within(at, own.place, same_ground)) {
        own.place = at;
        own.count = 1;
        return;
    }
    own.count = @min(own.count + 1, breaks_most);
    mobs.shield[i].crack();
    if (mobs.shield[i].hot()) own.phase = @backingInt(Phase.goes);
}

/// his own state's tick: onto the broken ground, then stuck in it to the belt
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const done = mobs.timer[i] == 0;
    switch (phase_of(mobs, i)) {
        .goes => {
            const way = mobs.own.of(i).place - mobs.feet(i);
            if (fixed.within(way, .{ 0, 0 }, over_it)) {
                mobs.own.at(i).phase = @backingInt(Phase.sunk);
                mobs.timer[i] = sunk_ticks;
            } else if (done) {
                free(mobs, i);
            } else {
                mobs.face[i] = fixed.unit(way);
                mobs.move(i, fixed.scale(mobs.face[i], go_speed), turn.solid);
            }
        },
        .sunk => if (done) free(mobs, i),
        .strikes, .freed => mobs.state[i] = .chase,
    }
    return null;
}

fn free(mobs: *Mobs, i: usize) void {
    mobs.own.at(i).* = .{ .phase = @backingInt(Phase.freed) };
    mobs.state[i] = .chase;
}

/// the club and his fall into the ground; the rest of him waits for its sounds (mobs-sounds)
pub fn sound(mobs: *const Mobs, i: usize, event: ?entity_mob.Event, _: u32) ?cue.Heard {
    const falls_in = sunk(mobs, i) and mobs.timer[i] == sunk_ticks;
    const club = event == .lunge and !mobs.strike(i).thrown;
    return if (club or falls_in) .{ .sound = .slam } else null;
}

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;

// his turns against a player whose feet stay at `at`, until `until` says so
fn fight(
    mobs: *Mobs,
    at: @Vector(2, i32),
    comptime until: fn (*const Mobs) bool,
) !void {
    for (0..2000) |tick| {
        _ = mobs.update(0, at, @intCast(tick), &open_ground, &open_ground);
        if (until(mobs)) return;
    }
    return error.NeverCame;
}

fn recovers(mobs: *const Mobs) bool {
    return mobs.state[0] == .recover;
}

fn recovered(mobs: *const Mobs) bool {
    return mobs.state[0] == .chase or mobs.state[0] == .own;
}

fn stuck(mobs: *const Mobs) bool {
    return sunk(mobs, 0);
}

fn out_again(mobs: *const Mobs) bool {
    return phase_of(mobs, 0) == .freed and mobs.state[0] == .chase;
}

fn at_side(mobs: *Mobs, spot: @Vector(2, i32), side: [2]i32) void {
    mobs.pos[0] = spot + fixed.from_px(side) - (mobs.feet(0) - mobs.pos[0]);
    mobs.state[0] = .chase;
    mobs.own.at(0).rest = toss.rest;
}

test "from afar he throws once, comes on foot while that rests, near he never throws" {
    const t = std.testing;
    var mobs = Mobs.init(&.{home}, &.{.ogre});
    const far = mobs.feet(0) + fixed.from_px(.{ 100, 0 });
    mobs.state[0] = .chase;
    try fight(&mobs, far, recovers);
    try t.expect(mobs.strike(0).thrown);
    try t.expectEqual(0, mobs.own.of(0).count);
    try fight(&mobs, far, recovered);
    try fight(&mobs, far, recovers);
    try t.expect(!mobs.strike(0).thrown);
    try t.expectEqual(1, mobs.own.of(0).count);
    mobs = Mobs.init(&.{home}, &.{.ogre});
    mobs.state[0] = .chase;
    try fight(&mobs, mobs.feet(0) + fixed.from_px(.{ 56, 0 }), recovers);
    try t.expect(!mobs.strike(0).thrown);
}

test "four blows on one spot, a side each, crack him hot; he walks onto it, sinks, climbs out" {
    const t = std.testing;
    var mobs = Mobs.init(&.{home}, &.{.ogre});
    const spot = mobs.feet(0);
    for ([_][2]i32{ .{ 70, 0 }, .{ 0, -40 }, .{ -70, 8 }, .{ 0, 40 } }, 0..) |side, cracks| {
        at_side(&mobs, spot, side);
        try fight(&mobs, spot, recovers);
        try t.expectEqual(cracks, mobs.shield[0].cracks);
        try t.expectEqual(cracks + 1, @as(usize, @intCast(mobs.own.of(0).count)));
        try t.expect(fixed.within(mobs.own.of(0).place, spot, same_ground / 2));
        try fight(&mobs, spot, recovered);
    }
    try fight(&mobs, spot, stuck);
    try t.expect(fixed.within(mobs.feet(0), mobs.own.of(0).place, over_it));
    const held_at = mobs.pos[0];
    for (0..sunk_ticks - 1) |tick| {
        _ = mobs.update(0, spot, @intCast(tick), &open_ground, &open_ground);
        try t.expect(stuck(&mobs) and @reduce(.And, held_at == mobs.pos[0]));
    }
    try fight(&mobs, spot, out_again);
    try fight(&mobs, spot, recovers);
    try t.expectEqual(0, mobs.own.of(0).count);
}

test "a blow elsewhere moves the broken ground and cracks nothing, his cracks stay" {
    const t = std.testing;
    var mobs = Mobs.init(&.{home}, &.{.ogre});
    var spot = mobs.feet(0);
    for ([_]usize{ 0, 1, 1, 2 }, 0..) |cracks, blow| {
        if (blow == 2) spot += fixed.from_px(.{ 0, 60 });
        at_side(&mobs, spot, .{ 60, 0 });
        try fight(&mobs, spot, recovers);
        try t.expectEqual(cracks, mobs.shield[0].cracks);
        try t.expectEqual(@as(i8, @intCast(1 + blow % 2)), mobs.own.of(0).count);
    }
}

test "stuck in the ground a blow of no harm leaves him there, any other ends him" {
    const t = std.testing;
    var mobs = Mobs.init(&.{home}, &.{.ogre});
    mobs.shield[0].heat();
    mobs.own.at(0).phase = @backingInt(Phase.sunk);
    mobs.state[0] = .own;
    mobs.timer[0] = sunk_ticks;
    _ = mobs.hit(0, mobs.feet(0), 0, row.poise);
    try t.expect(stuck(&mobs));
    try t.expectEqual(entity_mob.Hit.down, mobs.hit(0, mobs.feet(0), 1, 0));
}

test "a wall before the broken ground: he gives up on it and fights on" {
    const t = std.testing;
    var mobs = Mobs.init(&.{home}, &.{.ogre});
    const walled: world_grid.Tiles.Solid = .full;
    mobs.shield[0].heat();
    mobs.own.at(0).* = .{
        .phase = @backingInt(Phase.goes),
        .place = mobs.feet(0) + fixed.from_px(.{ 38, 0 }),
    };
    mobs.state[0] = .own;
    mobs.timer[0] = go_ticks;
    for (0..go_ticks) |tick| {
        _ = mobs.update(0, mobs.feet(0), @intCast(tick), &walled, &walled);
    }
    try t.expect(out_again(&mobs));
}
