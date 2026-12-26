//! the wolves' rules: the scarred one calls, the one behind you leaps, who hits him cracks him

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
const world_grid = @import("../../world/grid.zig");
const Mobs = @import("../Mobs.zig");
const Shield = @import("Shield.zig");
const act = @import("act.zig");
const cue = @import("cue.zig");
const recipe = @import("recipe");
const mob_kind = @import("kind.zig");
const entity_mob = @import("../mob.zig");
const entity_mob_special = @import("special.zig");

pub const row = mob_kind.kind_row(.{
    .shies_light = false,
    .sound_falls_off = true,
    .bleeds = .blood,
    .wreck_sound = .wolves_death,
    .hp = 70,
    .poise = 3,
    .senses = .{ .spot = fixed.sub(136), .give_up = fixed.sub(210) },
    .size = 32,
    .body = .{ 7, 10, 18, 18 },
    .base = .{ 9, 22, 14, 6 },
    .feet_dy = 9,
    .steep = 2,
    .attacks = &[_]mob_kind.Attack{ snap, leap },
    .death = 30,
    .run = fixed.sub(1.5),
    .own = true,
});

/// the scarred one's own, for who comes near him
pub const snap: mob_kind.Attack = .{
    .reach = fixed.sub(34),
    .windup = 22,
    .lock = 14,
    .active = 6,
    .recover = 44,
    .speed = fixed.sub(2.2),
    .harm = 16,
    .claw = fixed.sub(8),
};

/// far past where the player stood: into whoever is behind him
pub const leap: mob_kind.Attack = .{
    .reach = fixed.sub(124),
    .from = fixed.sub(36),
    .windup = 20,
    .lock = 11,
    .active = 18,
    .recover = 46,
    .speed = fixed.sub(6.5),
    .harm = 24,
    .claw = fixed.sub(4),
    .leaves = .poison,
};

const Picked = enum(u8) { snap, leap };

/// what a wolf's row's phase says: it goes to its place, he calls, he stands till the leap he
/// called for is over, it is thrown back off him, he reels and bites it off, it runs for good
pub const Phase = enum(u8) { prowls, calls, watches, tumbles, reels, flees };

pub const call_ticks = 20;
const watch_ticks = leap.windup + leap.active + 8;
pub const tumble_ticks = 44;
pub const reel_ticks = 50;
/// so long after he was struck by one of his own he bites it off him
pub const bites_after = 20;
pub const flee_ticks = 240;
/// the longest a wolf waits in a move of its own
pub const longest = flee_ticks;

// ticks between two calls, a crack takes some off; over the last of them he stands
const rest_ticks = 130;
const rest_less = 20;
const settle_ticks = 60;
const snap_apart = 50;
// a wolf stays after one so long once that one is out of reach
const calm_ticks = 60;
const slow_run = fixed.sub(0.9);
const slow_more = fixed.sub(0.15);
const flee_run = fixed.sub(2.8);
const crash_push = fixed.sub(1.6);
// it has got there within so much
const there = fixed.sub(3);
/// a fleeing one is out of any view past this
const gone_past = fixed.sub(250);

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @fromBackingInt(mobs.own.of(i).phase);
}

/// it is in its move of `phase`
pub fn does(mobs: *const Mobs, i: usize, phase: Phase) bool {
    return mobs.state[i] == .own and phase_of(mobs, i) == phase;
}

/// the scarred one of the pack of wolf `i`: the first of them, for good
pub fn leader_of(mobs: *const Mobs, i: usize) usize {
    for (0..i) |j| if (mobs.same_pack(i, j)) return j;
    return i;
}

pub fn leads(mobs: *const Mobs, i: usize) bool {
    return leader_of(mobs, i) == i;
}

/// it is in the leap, or crouched for it
pub fn leaps(mobs: *const Mobs, i: usize) bool {
    return mobs.pick[i] == @backingInt(Picked.leap) and
        (mobs.state[i] == .windup or mobs.state[i] == .lunge);
}

/// it came down out of its leap, a bite or none, the tick before
pub fn just_down(mobs: *const Mobs, i: usize) bool {
    return mobs.state[i] == .recover and mobs.pick[i] == @backingInt(Picked.leap) and
        mobs.timer[i] == leap.recover - 1;
}

/// 0 the young one, 1 the old one: every other of those under him
pub fn age_of(mobs: *const Mobs, i: usize) usize {
    return (mobs.rank(i) + 1) % 2;
}

/// he still walks round to another side
pub fn walks_round(mobs: *const Mobs, i: usize) bool {
    return mobs.own.of(i).rest > settle_ticks;
}

/// he stands and nothing holds his next call back
pub fn may_call(mobs: *const Mobs, i: usize) bool {
    return does(mobs, i, .prowls) and mobs.own.of(i).rest == 0 and !mobs.shield[i].hot();
}

fn go(mobs: *Mobs, i: usize, phase: Phase, ticks: u16) void {
    mobs.own.at(i).phase = @backingInt(phase);
    mobs.state[i] = .own;
    mobs.timer[i] = ticks;
    mobs.aim[i] = .{ 0, 0 };
}

pub fn calls(mobs: *Mobs, i: usize) void {
    go(mobs, i, .calls, call_ticks);
}

/// wolf `i` crouches to leap at what is `to` off
pub fn crouches(mobs: *Mobs, i: usize, to: @Vector(2, i32)) void {
    _ = mobs.wind_up(row, i, @backingInt(Picked.leap), to);
}

/// wolf `i` flew into the scarred one
pub fn crashes(mobs: *Mobs, i: usize, leader: usize) void {
    struck_by_own(mobs, leader, mobs.aim[i]);
    thrown(mobs, i);
}

/// the scarred one, by a leap that came `way`
pub fn struck_by_own(mobs: *Mobs, leader: usize, way: @Vector(2, i32)) void {
    mobs.shield[leader].crack();
    go(mobs, leader, .reels, reel_ticks);
    mobs.aim[leader] = fixed.scale(way, crash_push);
    mobs.face[leader] = -way;
}

/// thrown back out of its leap
pub fn thrown(mobs: *Mobs, i: usize) void {
    const way = mobs.aim[i];
    go(mobs, i, .tumbles, tumble_ticks);
    mobs.aim[i] = fixed.scale(way, -crash_push);
    turn_aside(mobs, i);
}

/// it is drawn from the side alone, thrown or dead
pub fn turn_aside(mobs: *Mobs, i: usize) void {
    mobs.face[i] = .{ if (mobs.face[i][0] < 0) -fixed.one else fixed.one, 0 };
}

/// without him it runs, and any blow ends it
pub fn flees(mobs: *Mobs, i: usize) void {
    mobs.shield[i] = .{ .cracks = Shield.hot_at };
    go(mobs, i, .flees, flee_ticks);
}

/// nobody it is after any more: it goes home
pub fn calms(mobs: *Mobs, i: usize) void {
    mobs.own.at(i).clock = 0;
    const hunts = switch (phase_of(mobs, i)) {
        .prowls, .calls, .watches => true,
        .tumbles, .reels, .flees => false,
    };
    const state = mobs.state[i];
    const told = state == .alert or state == .chase or state == .windup;
    if (told or (state == .own and hunts)) mobs.state[i] = .patrol;
}

/// the shield is the scarred one's: the others show none
pub fn struck(mobs: *Mobs, i: usize, _: @Vector(2, i32)) void {
    if (leads(mobs, i) or mobs.shield[i].hot()) return;
    mobs.shield[i] = .{};
    mobs.own.at(i).level = stung;
}

const stung = 1;

/// a blow went into one that shows no shield, since it was last asked
pub fn was_stung(mobs: *Mobs, i: usize) bool {
    const own = mobs.own.at(i);
    defer own.level = 0;
    return own.level == stung;
}

/// after its turn: the plain chase is its own moves
pub fn acted(mobs: *Mobs, i: usize, _: ?entity_mob.Event) void {
    if (mobs.state[i] != .chase) return;
    mobs.own.at(i).clock = calm_ticks;
    go(mobs, i, .prowls, 0);
}

/// its own state's tick; its row's place is where it goes to
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const own = mobs.own.at(i);
    own.clock = if (turn.dist < row.senses.give_up) calm_ticks else own.clock -| 1;
    switch (phase_of(mobs, i)) {
        .prowls => return prowl(turn),
        .calls => {
            mobs.face[i] = fixed.unit_or(turn.to, mobs.face[i]);
            if (mobs.timer[i] == 0) go(mobs, i, .watches, watch_ticks);
        },
        .watches => if (mobs.timer[i] == 0) rests(turn),
        .tumbles, .reels => {
            mobs.move(i, mobs.aim[i], turn.solid);
            mobs.aim[i] = fixed.hundredths(mobs.aim[i], entity_mob_special.push_keep);
            if (mobs.timer[i] == 0) rests(turn);
        },
        .flees => flee(turn),
    }
    return null;
}

// on to the next round, the other way round or the same
fn rests(turn: act.Turn) void {
    const mobs = turn.mobs;
    const i = turn.i;
    const own = mobs.own.at(i);
    own.rest = rest_ticks - rest_less * @as(u16, mobs.shield[i].cracks);
    own.count = @intCast(Rng.mix(turn.tick, @intCast(i)) % 2);
    go(mobs, i, .prowls, 0);
}

fn prowl(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const own = mobs.own.at(i);
    if (own.clock == 0) {
        mobs.state[i] = .patrol;
        return null;
    }
    own.rest -|= 1;
    if (!leads(mobs, i)) {
        goes(turn, row.run);
        return null;
    }
    // after a snap he walks off first: no second one on the spot
    if (turn.dist < snap.reach and !walks_round(mobs, i)) {
        own.rest = @max(own.rest, settle_ticks + snap_apart);
        return mobs.wind_up(row, i, @backingInt(Picked.snap), turn.to);
    }
    const cracks: u16 = mobs.shield[i].cracks;
    // nobody leaps for him any more
    const comes = mobs.shield[i].hot() and own.rest == 0;
    if (comes and turn.dist >= leap.from and turn.dist < leap.reach) {
        own.rest = rest_ticks - rest_less * cracks;
        return mobs.wind_up(row, i, @backingInt(Picked.leap), turn.to);
    }
    goes(turn, slow_run + cracks * slow_more);
    return null;
}

/// px it keeps off whom it is after
pub const keeps_off = fixed.sub(72);

// round whom it is after, never through: the eyes on him where it stands or backs off
fn goes(turn: act.Turn, speed: i32) void {
    const mobs = turn.mobs;
    const i = turn.i;
    const place = mobs.own.of(i).place;
    const was = mobs.pos[i];
    if (!fixed.within(place, mobs.feet(i), there)) {
        const up = mobs.middle(i) - mobs.feet(i);
        act.circle(mobs, i, turn.target + up, place + up, keeps_off, speed, turn.solid);
    }
    const went = mobs.pos[i] - was;
    const looks = if (fixed.dot(went, turn.to) > 0) went else turn.to;
    mobs.face[i] = fixed.unit_or(looks, mobs.face[i]);
}

fn flee(turn: act.Turn) void {
    const mobs = turn.mobs;
    const i = turn.i;
    if (mobs.timer[i] == 0 or turn.dist > gone_past) {
        mobs.state[i] = .down;
        mobs.hp[i] = 0;
        mobs.timer[i] = 0;
        // off the land: nothing of it lies about
        mobs.pos[i] = .{ 0, 0 };
        return;
    }
    const way = fixed.unit_or(-turn.to, mobs.face[i]);
    mobs.face[i] = way;
    mobs.go_round(i, fixed.scale(way, flee_run), fixed.scale(way, gone_past), turn.solid);
}

pub const sound = cue.voiced;

pub fn last_word(mobs: *const Mobs, i: usize) ?recipe.Id {
    if (leads(mobs, i)) return .wolves_death;
    return if (age_of(mobs, i) == 0) .wolves_dies_young else .wolves_dies_old;
}

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;
const t = std.testing;

fn pack() Mobs {
    var mobs = Mobs.init(
        &.{ home, .{ home[0] - 40, home[1] }, .{ home[0], home[1] + 40 } },
        &.{ .wolves, .wolves, .wolves },
    );
    for (0..mobs.n) |i| {
        mobs.state[i] = .chase;
        mobs.own.at(i).place = mobs.feet(i);
        acted(&mobs, i, null);
    }
    return mobs;
}

fn turns(mobs: *Mobs, i: usize, off: [2]i32) ?entity_mob.Event {
    const at = mobs.feet(i) + fixed.from_px(off);
    return mobs.update(i, at, 0, &open_ground, &open_ground);
}

test "the first of a pack leads it; another pack or kind has its own" {
    const far = [2]i32{ home[0] + 400, home[1] };
    const mobs = Mobs.init(
        &.{ home, home, far, home, far },
        &.{ .imp, .wolves, .wolves, .wolves, .wolves },
    );
    try t.expect(leads(&mobs, 1) and leads(&mobs, 2));
    try t.expectEqual(1, leader_of(&mobs, 3));
    try t.expectEqual(2, leader_of(&mobs, 4));
}

test "blows never crack him; only one of his own that flies into him does, three times" {
    var mobs = pack();
    for (0..4) |_| {
        _ = mobs.hit(0, mobs.feet(1), 50, 9);
        _ = mobs.hit(1, mobs.feet(0), 50, 9);
    }
    try t.expectEqual(0, mobs.shield[0].cracks);
    // what is not cracked by anything shows no shield
    try t.expectEqual(Shield{}, mobs.shield[1]);
    for (1..4) |cracks| {
        crouches(&mobs, 1, .{ fixed.one, 0 });
        crashes(&mobs, 1, 0);
        try t.expectEqual(cracks, mobs.shield[0].cracks);
        try t.expect(does(&mobs, 0, .reels) and does(&mobs, 1, .tumbles));
        for (0..reel_ticks) |_| for (0..2) |i| {
            _ = turns(&mobs, i, .{ 80, 0 });
        };
        try t.expect(does(&mobs, 0, .prowls) and does(&mobs, 1, .prowls));
    }
    try t.expect(mobs.shield[0].hot());
}

test "cold he only snaps at who comes near, hot he leaps himself; the others never bite" {
    var mobs = pack();
    for (0..400) |_| for (0..3) |i| try t.expectEqual(null, turns(&mobs, i, .{ 80, 0 }));
    for (0..400) |_| try t.expectEqual(null, turns(&mobs, 1, .{ 10, 0 }));
    try t.expectEqual(.windup, turns(&mobs, 0, .{ 10, 0 }));
    try t.expect(!leaps(&mobs, 0));
    // one, then he walks off
    for (0..snap.windup + snap.active + snap.recover + snap_apart - 1) |_|
        try t.expect(turns(&mobs, 0, .{ 10, 0 }) != .windup);

    mobs = pack();
    mobs.shield[0].heat();
    try t.expectEqual(.windup, turns(&mobs, 0, .{ 80, 0 }));
    try t.expect(leaps(&mobs, 0));
}

test "a fleeing one is gone once far, any blow ends it before; at home again it is whole" {
    var mobs = pack();
    flees(&mobs, 1);
    flees(&mobs, 2);
    try t.expectEqual(entity_mob.Hit.down, mobs.hit(2, mobs.feet(0), 1, 0));
    const at = mobs.feet(1) + fixed.from_px(.{ 30, 0 });
    for (0..flee_ticks) |tick| {
        if (!mobs.alive(1)) break;
        _ = mobs.update(1, at, @intCast(tick), &open_ground, &open_ground);
    } else return error.NeverGone;
    try t.expect(fixed.distance(mobs.feet(1), at) > gone_past);
    mobs.rest(1);
    try t.expect(mobs.alive(1) and phase_of(&mobs, 1) == .prowls);
    try t.expectEqual(mobs.home[1], mobs.pos[1]);
}
