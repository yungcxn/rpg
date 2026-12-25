//! the butcher's rules: his skull turns every blow, the hook hauls you in, his belly gapes a moment

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const world_grid = @import("../../world/grid.zig");
const Mobs = @import("../Mobs.zig");
const act = @import("act.zig");
const cue = @import("cue.zig");
const entity_mob_special = @import("special.zig");
const mob_kind = @import("kind.zig");
const entity_mob = @import("../mob.zig");

pub const row = mob_kind.kind_row(.{
    .heft = .big,
    .shies_light = false,
    .sound_falls_off = true,
    .bleeds = .blood,
    .wreck_sound = .butcher_death,
    .hp = 140,
    .poise = 6,
    .senses = .{ .spot = fixed.sub(128), .give_up = fixed.sub(180) },
    .size = 32,
    .body = .{ 6, 2, 20, 28 },
    .base = .{ 6, 22, 20, 8 },
    .feet_dy = 13,
    .attacks = &[_]mob_kind.Attack{ butt, hook },
    .death = 80,
    .run = fixed.sub(0.6),
    .own = true,
});

/// the horns: whoever stands at him is tossed out to where the hook reaches
pub const butt: mob_kind.Attack = .{
    .reach = fixed.sub(36),
    .windup = 30,
    .lock = 18,
    .active = 6,
    .recover = 38,
    .speed = fixed.sub(2.2),
    .harm = 20,
    .claw = fixed.sub(14),
};

/// it goes round over his head, then flies straight at where the player stood `lock` ticks in
pub const hook: mob_kind.Attack = .{
    .reach = fixed.sub(112),
    .from = fixed.sub(40),
    .rest = 60,
    .windup = 36,
    .lock = 27,
    .active = flies_ticks,
    .recover = 30,
    .speed = fixed.sub(0.2),
    .harm = 10,
    .parry = false,
    .thrown = true,
};

/// what his row's phase says: the hook is in his hand, it flies out as he lunges, it flies home as
/// he recovers; in a move of his own it sits in the player and he hauls, he rears over whom he
/// hauled in, he staggers back from the cut in his belly
pub const Phase = enum(u8) { stalks, throws, returns, hauls, rears, reels };

const hook_speed = fixed.sub(7);
const home_speed = fixed.sub(9);
// px before his middle, where he aims from, the hook starts and ends at
const hand_out = fixed.sub(12);
pub const flies_ticks = 16;

const pulls = 3;
const pull_ticks = 8;
const slack_ticks = 4;
const beat = pull_ticks + slack_ticks;
const haul_ticks = pulls * beat;
// px before him he hauls one to: aside, below him, above him where his body stands so far up
const before_aside = 30;
const before_below = 24;
const before_above = 40;

/// he gathers himself first, a blow then is too early; then the belly is open
pub const gather_ticks = 8;
pub const gapes_ticks = 28;
const rear_ticks = gather_ticks + gapes_ticks;
pub const reel_ticks = 34;
const reel_push = fixed.sub(1.5);
/// the longest he waits in a move of his own
pub const longest = haul_ticks;

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @fromBackingInt(mobs.own.of(i).phase);
}

/// his belly lies open: a blow into it is what he can not take
pub fn gapes(mobs: *const Mobs, i: usize) bool {
    return phase_of(mobs, i) == .rears and mobs.timer[i] <= gapes_ticks;
}

/// skull and horns turn a blow from before him; one before the belly is open has him gore at once
pub fn turns_aside(mobs: *Mobs, i: usize, behind: bool) bool {
    if (behind or gapes(mobs, i)) return false;
    switch (mobs.state[i]) {
        .open, .stagger => return false,
        .patrol => mobs.state[i] = .chase,
        .alert, .chase, .windup, .lunge, .recover, .down, .own => {},
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    }
    if (phase_of(mobs, i) == .rears) mobs.timer[i] = 1;
    return true;
}

/// a blow into the open belly cracks his shield and has him stagger back
pub fn struck(mobs: *Mobs, i: usize, from: @Vector(2, i32)) void {
    const away = fixed.unit_or(mobs.middle(i) - from, .{ 0, 0 });
    if (!gapes(mobs, i) or fixed.dot(away, mobs.face[i]) > 0) return;
    mobs.shield[i].crack();
    go(mobs, i, .reels, reel_ticks);
    mobs.aim[i] = fixed.scale(away, reel_push);
}

/// after his turn: the hook leaves his hand and flies as he lunges, home again as he recovers;
/// whatever else he does it is in his hand
pub fn acted(mobs: *Mobs, i: usize, event: ?entity_mob.Event) void {
    const own = mobs.own.at(i);
    const hand = mobs.middle(i) + fixed.scale(mobs.face[i], hand_out);
    switch (mobs.state[i]) {
        .own => {},
        .lunge => if (mobs.strike(i).thrown) {
            own.phase = @backingInt(Phase.throws);
            const flown = own.place + fixed.scale(mobs.aim[i], hook_speed);
            own.place = if (event == .lunge) hand else flown;
        },
        .recover => {
            if (phase_of(mobs, i) == .stalks) return;
            own.phase = @backingInt(Phase.returns);
            own.place = fixed.toward(own.place, hand, home_speed);
            if (@reduce(.And, own.place == hand)) own.phase = @backingInt(Phase.stalks);
        },
        .patrol, .alert, .chase, .windup, .stagger, .open, .down => {
            own.phase = @backingInt(Phase.stalks);
        },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    }
}

/// the hook sits in who stands at `at`
pub fn catches(mobs: *Mobs, i: usize, at: @Vector(2, i32)) void {
    mobs.own.at(i).place = at;
    go(mobs, i, .hauls, haul_ticks);
}

/// it met what it does not hold, or lost whom it held: home it goes
pub fn misses(mobs: *Mobs, i: usize) void {
    mobs.own.at(i).phase = @backingInt(Phase.returns);
    mobs.state[i] = .recover;
    mobs.timer[i] = hook.recover;
    mobs.aim[i] = .{ 0, 0 };
}

/// where this tick of the haul has whom the hook holds at `at`: a jerk a pull, never past him
pub fn hauled(mobs: *const Mobs, i: usize, at: @Vector(2, i32)) @Vector(2, i32) {
    const share = shares[haul_ticks - mobs.timer[i]];
    return at + fixed.scale(hauled_to(mobs, i) - at, share);
}

fn hauled_to(mobs: *const Mobs, i: usize) @Vector(2, i32) {
    const face = mobs.face[i];
    const up_or_down: i32 = if (face[1] < 0) before_above else before_below;
    return mobs.feet(i) + face * @Vector(2, i32){ before_aside, up_or_down };
}

// the share of the way that is left each tick of a haul goes, times `one`, by the ticks gone
const shares = blk: {
    const jerk = [pull_ticks]i32{ 5, 4, 3, 3, 2, 1, 1, 1 };
    var left: i32 = 0;
    for (jerk) |part| left += part * pulls;
    var out: [haul_ticks + 1]i32 = @splat(0);
    for (out[1..], 0..) |*share, gone| {
        const part = if (gone % beat < pull_ticks) jerk[gone % beat] else 0;
        if (left > 0) share.* = @divTrunc(part * fixed.one, left);
        left -= part;
    }
    break :blk out;
};

/// the ticks into the pull under way, its slack last
pub fn jerk_tick(mobs: *const Mobs, i: usize) usize {
    return (haul_ticks - mobs.timer[i] -| 1) % beat;
}

pub fn jerks(mobs: *const Mobs, i: usize) bool {
    return jerk_tick(mobs, i) < pull_ticks;
}

/// the pull under way, 0 the first
pub fn pull_of(mobs: *const Mobs, i: usize) usize {
    return @min((haul_ticks - mobs.timer[i]) / beat, pulls - 1);
}

fn go(mobs: *Mobs, i: usize, phase: Phase, ticks: u16) void {
    mobs.own.at(i).phase = @backingInt(phase);
    mobs.state[i] = .own;
    mobs.timer[i] = ticks;
}

/// his own state's tick; .lunge: he gores whom he reared over
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const over = mobs.timer[i] == 0;
    switch (phase_of(mobs, i)) {
        .stalks, .throws, .returns => mobs.state[i] = .chase,
        .hauls => if (over) go(mobs, i, .rears, rear_ticks),
        .rears => if (over) {
            mobs.own.at(i).phase = @backingInt(Phase.stalks);
            mobs.pick[i] = 0;
            mobs.state[i] = .lunge;
            mobs.timer[i] = butt.active;
            mobs.aim[i] = fixed.unit_or(turn.to, mobs.face[i]);
            mobs.face[i] = mobs.aim[i];
            return .lunge;
        },
        .reels => {
            mobs.move(i, mobs.aim[i], turn.solid);
            mobs.aim[i] = fixed.hundredths(mobs.aim[i], entity_mob_special.push_keep);
            if (over) mobs.state[i] = .chase;
        },
    }
    return null;
}

pub const sound = cue.voiced;

const home_at = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;
const t = std.testing;

fn reared(gone: u16) Mobs {
    var mobs = Mobs.init(&.{home_at}, &.{.butcher});
    mobs.face[0] = .{ fixed.one, 0 };
    go(&mobs, 0, .rears, rear_ticks - gone);
    return mobs;
}

fn before(mobs: *const Mobs) @Vector(2, i32) {
    return mobs.middle(0) + fixed.from_px(.{ 30, 0 });
}

test "a blow from before him rings off in every stance, one from behind goes in, no crack" {
    for ([_]entity_mob.State{ .patrol, .alert, .chase, .windup, .recover }) |state| {
        var mobs = Mobs.init(&.{home_at}, &.{.butcher});
        mobs.face[0] = .{ fixed.one, 0 };
        mobs.state[0] = state;
        try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, before(&mobs), 30, 1));
        try t.expectEqual(row.hp, mobs.hp[0]);
        try t.expect(mobs.shield[0].fresh(.glint) and mobs.state[0] != .patrol);
        const back = mobs.middle(0) - fixed.from_px(.{ 30, 0 });
        _ = mobs.hit(0, back, 30, 1);
        try t.expectEqual(row.hp - 30, mobs.hp[0]);
        try t.expectEqual(0, mobs.shield[0].cracks);
    }
}

test "into the open belly a blow is a crack and he staggers back; too early he gores at once" {
    for (0..rear_ticks) |gone| {
        var mobs = reared(@intCast(gone));
        const open = gone >= gather_ticks;
        const stood = mobs.pos[0];
        const target = before(&mobs);
        const hit = mobs.hit(0, target, 5, 1);
        try t.expectEqual(!open, hit == .clink);
        try t.expectEqual(@as(u2, @intFromBool(open)), mobs.shield[0].cracks);
        const event = mobs.update(0, target, 0, &open_ground, &open_ground);
        try t.expectEqual(!open, event == .lunge);
        for (0..reel_ticks) |tick| {
            _ = mobs.update(0, target, @intCast(tick), &open_ground, &open_ground);
        }
        if (open) try t.expect(mobs.pos[0][0] < stood[0] - fixed.sub(4));
    }
}

test "one rearing over nobody who strikes gores; hot, any blow from any side ends him" {
    var mobs = reared(0);
    for (0..rear_ticks) |tick| {
        const event = mobs.update(0, before(&mobs), @intCast(tick), &open_ground, &open_ground);
        try t.expectEqual(tick + 1 == rear_ticks, event == .lunge);
    }
    mobs.shield[0].heat();
    try t.expectEqual(entity_mob.Hit.down, mobs.hit(0, before(&mobs), 1, 0));
}

test "a haul brings whom it holds before him from every side in jerks, never farther off" {
    const ways = [_][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 }, .{ 1, 1 }, .{ -1, 1 } };
    for (ways) |way| for ([_]i32{ 45, 80, 120 }) |far| {
        var mobs = Mobs.init(&.{home_at}, &.{.butcher});
        mobs.face[0] = fixed.unit(way);
        var at = mobs.feet(0) + fixed.scale(mobs.face[0], fixed.from_px(.{ far, 0 })[0]);
        catches(&mobs, 0, at);
        const to = hauled_to(&mobs, 0);
        var still: usize = 0;
        for (1..haul_ticks) |_| {
            _ = mobs.update(0, at, 0, &open_ground, &open_ground);
            const now = hauled(&mobs, 0, at);
            try t.expect(fixed.distance(now, to) <= fixed.distance(at, to));
            if (@reduce(.And, now == at)) still += 1;
            at = now;
        }
        try t.expect(fixed.within(at, to, 2 * fixed.one));
        try t.expect(still >= (pulls - 1) * slack_ticks);
        _ = mobs.update(0, at, 0, &open_ground, &open_ground);
        try t.expect(phase_of(&mobs, 0) == .rears);
    };
}
