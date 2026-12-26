//! the vultures' rules: they stoop at what moves, who stands still is dead to them and cracks all

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const world_grid = @import("../../world/grid.zig");
const Mobs = @import("../Mobs.zig");
const act = @import("act.zig");
const cue = @import("cue.zig");
const recipe = @import("recipe");
const mob_kind = @import("kind.zig");
const entity_mob = @import("../mob.zig");

pub const row = mob_kind.kind_row(.{
    .shies_light = false,
    .sound_falls_off = true,
    .bleeds = .blood,
    .wreck_sound = .vultures_dies,
    .hp = 60,
    .poise = 3,
    .senses = .{ .spot = fixed.sub(136), .give_up = fixed.sub(210) },
    .size = 32,
    .body = .{ 7, 6, 18, 22 },
    .base = .{ 9, 22, 14, 6 },
    .feet_dy = 11,
    .steep = 2,
    .attacks = &[_]mob_kind.Attack{ peck, stoop },
    .death = 40,
    .run = fixed.sub(0.9),
    .own = true,
});

/// on the ground, down at who lies there or stands too near
const peck: mob_kind.Attack = .{
    .reach = fixed.sub(34),
    .windup = 26,
    .lock = 16,
    .active = 6,
    .recover = 40,
    .speed = fixed.sub(1.8),
    .harm = 16,
    .claw = fixed.sub(10),
};

/// out of the sky and through where he was
pub const stoop: mob_kind.Attack = .{
    .reach = fixed.sub(124),
    .windup = 26,
    .lock = 18,
    .active = 16,
    .recover = 50,
    .speed = fixed.sub(3.4),
    .harm = 24,
    .claw = fixed.sub(4),
    .leaves = .poison,
};

const Picked = enum(u8) { peck, stoop };

/// what a bird's row's phase says: its shadow goes round, it climbs, it comes down beside a dead
/// one, it walks up to him
pub const Phase = enum(u8) { rounds, lifts, lands, walks };

/// px the shadow runs in to before the bird comes down on it
pub const tears_in = fixed.sub(44);
pub const lift_ticks = 28;
/// the first ticks of a climb a blade still reaches it, as in the last of a landing
const low_ticks = 8;
const land_ticks = 46;
/// ticks of a landing it falls, before them its shadow goes to the spot
pub const fall_ticks = 26;
const walk_ticks = 110;
/// the longest a bird waits in a move of its own
pub const longest = walk_ticks;

const glide = fixed.sub(3);
const tear = fixed.sub(5);
const climb = fixed.sub(2.4);
/// so near it stops and draws the neck back
const eats_at = fixed.sub(30);

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @fromBackingInt(mobs.own.of(i).phase);
}

/// it is in its move of `phase`
pub fn does(mobs: *const Mobs, i: usize, phase: Phase) bool {
    return mobs.state[i] == .own and phase_of(mobs, i) == phase;
}

/// it comes down, or its shadow is about to
pub fn stoops(mobs: *const Mobs, i: usize) bool {
    return mobs.pick[i] == @backingInt(Picked.stoop) and
        (mobs.state[i] == .windup or mobs.state[i] == .lunge);
}

/// it goes up again from the ground, this very tick; over one who did not stir it never came down
pub fn starts_up(mobs: *const Mobs, i: usize) bool {
    return does(mobs, i, .lifts) and mobs.timer[i] == lift_ticks;
}

/// it has come down out of its dive this very tick
pub fn just_down(mobs: *const Mobs, i: usize) bool {
    return mobs.state[i] == .recover and mobs.pick[i] == @backingInt(Picked.stoop) and
        mobs.timer[i] == stoop.recover;
}

/// the shadow alone is there
pub fn aloft(mobs: *const Mobs, i: usize) bool {
    const state = mobs.state[i];
    if (state == .patrol or state == .alert) return true;
    if (state == .windup) return stoops(mobs, i);
    return state == .own and switch (phase_of(mobs, i)) {
        .rounds => true,
        .lifts => mobs.timer[i] + low_ticks < lift_ticks,
        .lands => mobs.timer[i] > low_ticks,
        .walks => false,
    };
}

fn go(mobs: *Mobs, i: usize, phase: Phase, ticks: u16) void {
    mobs.own.at(i).phase = @backingInt(phase);
    mobs.state[i] = .own;
    mobs.timer[i] = ticks;
}

/// its shadow tears loose at what is `to` off
pub fn tears(mobs: *Mobs, i: usize, to: @Vector(2, i32)) void {
    _ = mobs.wind_up(row, i, @backingInt(Picked.stoop), to);
}

/// back among the shadows without having come down
pub fn calls_off(mobs: *Mobs, i: usize) void {
    go(mobs, i, .rounds, 0);
}

/// it pulls up over one who did not stir: a crack for each of `pack`
pub fn passes(mobs: *Mobs, i: usize) void {
    for (0..mobs.n) |j| if (mobs.same_pack(i, j) and mobs.alive(j)) mobs.shield[j].crack();
    lifts(mobs, i, mobs.aim[i]);
}

/// up and away, on along `way`
pub fn lifts(mobs: *Mobs, i: usize, way: @Vector(2, i32)) void {
    go(mobs, i, .lifts, lift_ticks);
    mobs.aim[i] = way;
}

/// down on `spot`, to eat
pub fn lands(mobs: *Mobs, i: usize, spot: @Vector(2, i32)) void {
    go(mobs, i, .lands, land_ticks);
    mobs.own.at(i).place = spot;
}

/// after its turn: no walk round home and no chase, its shadow goes round; stood up on the ground
/// it is off again, or pecks once who stands by it
pub fn acted(mobs: *Mobs, i: usize, _: ?entity_mob.Event) void {
    const state = mobs.state[i];
    if (state == .patrol or state == .alert) go(mobs, i, .rounds, 0);
    if (state == .chase) lifts(mobs, i, -mobs.face[i]);
    if (state == .windup and stoops(mobs, i)) glides(mobs, i, tear);
}

// the shadow over whatever stands there
fn glides(mobs: *Mobs, i: usize, speed: i32) void {
    const feet = mobs.feet(i);
    mobs.pos[i] += fixed.toward(feet, mobs.own.of(i).place, speed) - feet;
}

/// its own state's tick; its row's place is where its shadow goes to
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    switch (phase_of(mobs, i)) {
        .rounds => glides(mobs, i, glide),
        .lifts => {
            mobs.pos[i] += fixed.scale(mobs.aim[i], climb);
            if (mobs.timer[i] == 0) go(mobs, i, .rounds, 0);
        },
        .lands => {
            if (mobs.timer[i] > fall_ticks) glides(mobs, i, tear);
            mobs.face[i] = fixed.unit_or(turn.to, mobs.face[i]);
            if (mobs.timer[i] == 0) go(mobs, i, .walks, walk_ticks);
        },
        .walks => {
            mobs.face[i] = fixed.unit_or(turn.to, mobs.face[i]);
            if (fixed.len(turn.to * @Vector(2, i32){ 1, row.steep }) < eats_at)
                return mobs.wind_up(row, i, @backingInt(Picked.peck), turn.to);
            if (mobs.timer[i] == 0) lifts(mobs, i, -mobs.face[i]) else {
                const way = fixed.scale(fixed.unit(turn.to), row.run);
                mobs.go_round(i, way, turn.to, turn.solid);
            }
        },
    }
    return null;
}

pub const sound = cue.voiced;

/// one is cut off in the middle of a word, the last one says all of it
pub fn last_word(mobs: *const Mobs, i: usize) ?recipe.Id {
    if (!mobs.has_mate(i)) return .vultures_death;
    return if (i % 2 == 0) .vultures_dies else .vultures_dies_b;
}

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;
const t = std.testing;

fn pack() Mobs {
    var mobs = Mobs.init(
        &.{ home, .{ home[0] - 40, home[1] }, .{ home[0], home[1] + 40 } },
        &.{ .vultures, .vultures, .vultures },
    );
    for (0..mobs.n) |i| {
        acted(&mobs, i, null);
        mobs.own.at(i).place = mobs.feet(i);
    }
    return mobs;
}

fn turns(mobs: *Mobs, i: usize, at: @Vector(2, i32)) ?entity_mob.Event {
    return mobs.update(i, at, 0, &open_ground, &open_ground);
}

test "up high nothing meets it, nothing aims at it; on the ground a blow stops at the sliver" {
    var mobs = pack();
    const skip_none = struct {
        fn skip(_: void, _: usize) bool {
            return false;
        }
    }.skip;
    const at = mobs.middle(0);
    try t.expectEqual(entity_mob.Hit.none, mobs.hit(0, mobs.feet(1), 200, 9));
    try t.expectEqual(row.hp, mobs.hp[0]);
    try t.expect(!mobs.stagger(0, at) and !mobs.hurl(0, .{ fixed.one, 0 }));
    try t.expectEqual(null, mobs.nearest(at, fixed.sub(200), {}, skip_none));
    mobs.state[0] = .recover;
    mobs.timer[0] = 40;
    try t.expectEqual(0, mobs.nearest(at, fixed.sub(200), {}, skip_none));
    try t.expect(mobs.hit(0, mobs.feet(1), 200, 0) != .none);
    try t.expect(mobs.alive(0) and mobs.shield[0].cracks == 0);
}

test "each that pulls up cracks the whole pack, three times; then any blow on the ground ends one" {
    var mobs = pack();
    for (1..4) |cracks| {
        tears(&mobs, 1, .{ fixed.one, 0 });
        while (mobs.state[1] == .windup) _ = turns(&mobs, 1, mobs.feet(0));
        passes(&mobs, 1);
        for (mobs.shield[0..3]) |shield| try t.expectEqual(cracks, shield.cracks);
        for (0..lift_ticks + 1) |_| _ = turns(&mobs, 1, mobs.feet(0));
        try t.expect(does(&mobs, 1, .rounds) and mobs.aloft(1));
    }
    lands(&mobs, 1, mobs.feet(2));
    try t.expectEqual(entity_mob.Hit.none, mobs.hit(1, mobs.feet(0), 1, 0));
    for (0..land_ticks) |_| _ = turns(&mobs, 1, mobs.feet(2) + fixed.from_px(.{ 90, 0 }));
    try t.expect(does(&mobs, 1, .walks) and !mobs.aloft(1));
    try t.expectEqual(entity_mob.Hit.down, mobs.hit(1, mobs.feet(0), 1, 0));
}

test "it walks up to one who lies there and pecks; what it can not reach it leaves" {
    var mobs = pack();
    mobs.own.at(0).phase = @backingInt(Phase.walks);
    mobs.timer[0] = walk_ticks;
    const at = mobs.feet(0) + fixed.from_px(.{ 60, 0 });
    for (0..walk_ticks) |_| {
        if (turns(&mobs, 0, at) == .windup) break;
    } else return error.NeverPecks;
    try t.expect(!mobs.aloft(0) and !stoops(&mobs, 0));

    mobs = pack();
    mobs.own.at(0).phase = @backingInt(Phase.walks);
    mobs.timer[0] = walk_ticks;
    const far = mobs.feet(0) + fixed.from_px(.{ 400, 0 });
    for (0..walk_ticks + lift_ticks + 2) |_| _ = turns(&mobs, 0, far);
    try t.expect(does(&mobs, 0, .rounds));
}
