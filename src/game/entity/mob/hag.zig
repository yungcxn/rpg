//! the hag's rules: looked at she is stone, unseen she comes a step at each flicker of her candle

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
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
    .wreck_sound = .shatter,
    .clink_sound = .boulderhead_clink,
    .hp = 120,
    .poise = 6,
    .senses = .{ .spot = fixed.sub(150), .give_up = fixed.sub(200) },
    .size = 32,
    .body = .{ 5, 2, 22, 28 },
    .base = .{ 6, 22, 20, 8 },
    .feet_dy = 13,
    .steep = 2,
    .attacks = &[_]mob_kind.Attack{ claw, leap },
    .death = 100,
    .run = fixed.sub(0.8),
    .own = true,
});

pub const claw: mob_kind.Attack = .{
    .reach = fixed.sub(46),
    .windup = 32,
    .lock = 32,
    .active = 9,
    .recover = 36,
    .speed = fixed.sub(4.4),
    .harm = 28,
    .claw = fixed.sub(22),
    .parry = false,
    // never by the plain chase: a flicker comes first (creeps)
    .spends = true,
    .leaves = .slow,
};

/// hot she can not wait any more
pub const leap: mob_kind.Attack = .{
    .reach = fixed.sub(130),
    .windup = 30,
    .lock = 30,
    .active = 26,
    .recover = 44,
    .speed = fixed.sub(3.6),
    .harm = 32,
    .claw = fixed.sub(22),
    .parry = false,
    .spends = true,
    .leaves = .slow,
};
const leap_pick = 1;

/// what she does in her own state: a statue at home, the candle burns, it is out and she comes,
/// her claw up in stone, caught in her leap
const Does = enum(u3) { sleeps, waits, creeps, raised, caught };

// her row's phase
pub const Phase = packed struct(u8) {
    // how far the stone has climbed, `whole_stone` all of her
    stone: u4 = 0,
    does: Does = .sleeps,
    _: u1 = 0,
};
pub const whole_stone = 12;
const climbs = 4;
const falls = 3;

pub const creep_ticks = 10;
/// she is nearer in the last ticks of it, each half of what is left
pub const hop_ticks = 4;
const first_wait = 24;
const least_wait = 12;
const more_wait = 28;
const least_hurry = 6;
const more_hurry = 6;
const far = fixed.sub(64);
const least_hop = fixed.sub(14);
const most_hop = fixed.sub(48);
// no nearer to his feet than this
const beside = fixed.sub(26);
// hot she comes no nearer: from there she leaps
const leaps_from = fixed.sub(80);
// who walks off she is ahead of by his steps of so many ticks
const leads_ticks = 22;
// a px up or down is so much of one across to her claw
const steep_percent = 135;
pub const slide_ticks = 7;
const slide_speed = fixed.sub(1.1);
/// the longest she waits in a move of her own
pub const longest = least_wait + more_wait;

fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @bitCast(mobs.own.of(i).phase);
}

fn set_does(mobs: *Mobs, i: usize, now: Does, ticks: u16) void {
    var phase = phase_of(mobs, i);
    phase.does = now;
    mobs.own.at(i).phase = @bitCast(phase);
    mobs.state[i] = .own;
    mobs.timer[i] = ticks;
    mobs.aim[i] = .{ 0, 0 };
}

pub fn does(mobs: *const Mobs, i: usize, what: Does) bool {
    return mobs.state[i] == .own and phase_of(mobs, i).does == what;
}

/// how far the stone has climbed from her hem, up to `whole_stone`
pub fn stone(mobs: *const Mobs, i: usize) u4 {
    return if (mobs.state[i] == .own) phase_of(mobs, i).stone else 0;
}

/// caught in her leap: this stone breaks
pub fn brittle(mobs: *const Mobs, i: usize) bool {
    return does(mobs, i, .caught) and stone(mobs, i) > 0;
}

/// the way she holds in stone is the one she was caught in, so a turn of his is told by it
pub fn covered(mobs: *Mobs, i: usize) bool {
    return stone(mobs, i) > 0 and !brittle(mobs, i);
}

/// before her turn: whether the player's eyes are on her; round while her claw is up is a crack
pub fn looked_at(mobs: *Mobs, i: usize, seen: bool) void {
    if (seen) switch (mobs.state[i]) {
        .windup => if (claw_up(mobs, i)) {
            mobs.shield[i].crack();
            turns_to_stone(mobs, i, .raised);
        } else {
            // too soon: he did not wait for it
            mobs.shield[i].glint();
            turns_to_stone(mobs, i, .waits);
        },
        .lunge => if (mobs.pick[i] == leap_pick) {
            const way = mobs.aim[i];
            turns_to_stone(mobs, i, .caught);
            mobs.timer[i] = slide_ticks;
            mobs.aim[i] = fixed.scale(way, slide_speed);
        },
        .recover => turns_to_stone(mobs, i, .waits),
        .own, .down, .patrol, .alert, .chase, .stagger, .open => {},
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
    acted(mobs, i, null);
    if (mobs.state[i] != .own) return;
    var phase = phase_of(mobs, i);
    const higher = @as(u8, phase.stone) + climbs;
    phase.stone = if (seen) @intCast(@min(whole_stone, higher)) else phase.stone -| falls;
    mobs.own.at(i).phase = @bitCast(phase);
}

// how long her claw hangs over him before it falls, less with each crack
const hangs_ticks = 18;
const hangs_less = 2;

pub fn hangs_for(cracks: u8) u16 {
    return hangs_ticks - hangs_less * @as(u16, cracks);
}

/// she drew breath, now her claw is up: the time to turn round
pub fn claw_up(mobs: *const Mobs, i: usize) bool {
    return mobs.state[i] == .windup and mobs.timer[i] <= hangs_for(mobs.shield[i].cracks);
}

fn turns_to_stone(mobs: *Mobs, i: usize, how: Does) void {
    set_does(mobs, i, how, least_wait);
}

/// her claw met him: all he had won is lost; a leap leaves her as she is
pub fn landed(mobs: *Mobs, i: usize) void {
    if (!mobs.shield[i].hot()) mobs.shield[i] = .{};
}

/// a blow wakes her
pub fn struck(mobs: *Mobs, i: usize, _: @Vector(2, i32)) void {
    if (does(mobs, i, .sleeps)) set_does(mobs, i, .waits, first_wait);
}

/// after her turn: she never wanders and never walks up
pub fn acted(mobs: *Mobs, i: usize, _: ?entity_mob.Event) void {
    switch (mobs.state[i]) {
        .patrol => {
            mobs.pos[i] = mobs.home[i];
            mobs.walked[i] = false;
            set_does(mobs, i, .sleeps, 0);
        },
        .alert, .chase => set_does(mobs, i, .waits, least_wait),
        .own, .windup, .lunge, .recover, .stagger, .open, .down => {},
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    }
}

/// her own state's tick; in stone nothing of it goes on but the slide out of a leap
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    if (stone(mobs, i) > 0) {
        if (!does(mobs, i, .caught)) {
            mobs.timer[i] += 1;
        } else if (mobs.timer[i] > 0 and turn.dist > beside) {
            mobs.move(i, mobs.aim[i], turn.solid);
        }
        return null;
    }
    switch (phase_of(mobs, i).does) {
        .sleeps => {
            mobs.timer[i] = 0;
            if (turn.dist >= mobs.spot_reach(i)) return null;
            set_does(mobs, i, .waits, first_wait);
            return .alert;
        },
        .raised, .caught => set_does(mobs, i, .waits, waits_for(turn)),
        .waits => {
            mobs.face[i] = fixed.unit_or(turn.to, mobs.face[i]);
            if (turn.dist > row.senses.give_up) set_does(mobs, i, .sleeps, 0);
            if (mobs.timer[i] == 0 and does(mobs, i, .waits)) {
                mobs.own.at(i).place = nearer(turn);
                set_does(mobs, i, .creeps, creep_ticks);
            }
        },
        .creeps => return creeps(turn),
    }
    return null;
}

fn creeps(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    if (mobs.timer[i] < hop_ticks) {
        const left = mobs.own.of(i).place - turn.mid;
        const half = @divTrunc(left, @as(@Vector(2, i32), @splat(2)));
        mobs.move(i, if (mobs.timer[i] == 0) left else half, turn.solid);
    }
    if (mobs.timer[i] > 0) return null;
    mobs.own.at(i).place = .{ 0, 0 };
    const to = turn.target - mobs.feet(i);
    const hot = mobs.shield[i].hot();
    const attack: *const mob_kind.Attack = if (hot) &leap else &claw;
    const steep = @Vector(2, i32){ to[0], fixed.hundredths(to, steep_percent)[1] };
    if (fixed.len(steep) < attack.reach) {
        return mobs.wind_up(row, i, @intFromBool(hot), to);
    }
    set_does(mobs, i, .waits, waits_for(turn));
    return null;
}

// one who walks off, or is far, she is after without a rest
fn hurries(turn: act.Turn) bool {
    return turn.dist > far or fixed.dot(turn.mobs.target_drift, turn.to) > 0;
}

fn waits_for(turn: act.Turn) u16 {
    const by_chance = Rng.mix(turn.tick, @intCast(turn.i));
    if (hurries(turn)) return @intCast(least_hurry + by_chance % more_hurry);
    return @intCast(least_wait + by_chance % more_wait);
}

// where the next flicker finds her
fn nearer(turn: act.Turn) @Vector(2, i32) {
    const drift = turn.mobs.target_drift;
    const hot = turn.mobs.shield[turn.i].hot();
    const leaves = !hot and fixed.dot(drift, turn.to) > 0;
    const lead: @Vector(2, i32) = @splat(if (leaves) leads_ticks else 0);
    const to = turn.to + drift * lead;
    const room = @max(0, fixed.len(to) - if (hot) leaps_from else beside);
    const long = if (hurries(turn)) most_hop else least_hop;
    return turn.mid + fixed.scale(fixed.unit(to), @min(room, long));
}

pub const sound = cue.voiced;

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;
const t = std.testing;

fn awake() Mobs {
    var mobs = Mobs.init(&.{home}, &.{.hag});
    mobs.state[0] = .chase;
    return mobs;
}

fn turn_of(mobs: *Mobs, off: [2]i32, seen: bool, tick: usize) ?entity_mob.Event {
    looked_at(mobs, 0, seen);
    const at = fixed.from_px(home) + fixed.from_px(off);
    return mobs.update(0, at, @intCast(tick), &open_ground, &open_ground);
}

fn until(mobs: *Mobs, off: [2]i32, event: entity_mob.Event) !usize {
    for (0..900) |tick| if (turn_of(mobs, off, false, tick) == event) return tick;
    return error.Never;
}

test "looked at she is stone: no step, no claw, every blow glints, however long" {
    var mobs = awake();
    _ = turn_of(&mobs, .{ 60, 20 }, true, 0);
    const stood = mobs.pos[0];
    for (0..900) |tick| try t.expect(turn_of(&mobs, .{ 60, 20 }, true, tick) == null);
    try t.expectEqual(stood, mobs.pos[0]);
    try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, mobs.feet(0), 200, 9));
    try t.expectEqual(row.hp, mobs.hp[0]);
    try t.expectEqual(0, mobs.shield[0].cracks);
}

test "round while the claw is up is a crack, before it is none; each takes a flicker first" {
    var mobs = awake();
    for (1..4) |cracks| {
        try t.expect(try until(&mobs, .{ 60, 0 }, .windup) >= creep_ticks);
        while (!claw_up(&mobs, 0)) _ = turn_of(&mobs, .{ 60, 0 }, false, 0);
        for (0..4) |tick| _ = turn_of(&mobs, .{ 60, 0 }, true, tick);
        try t.expectEqual(cracks, mobs.shield[0].cracks);
        try t.expectEqual(@as(u4, whole_stone), stone(&mobs, 0));
        for (0..20) |tick| _ = turn_of(&mobs, .{ 60, 0 }, tick > 12, tick);
        try t.expectEqual(cracks, mobs.shield[0].cracks);
    }
}

test "round before the claw is up is none and she begins anew" {
    var mobs = awake();
    for (0..4) |_| {
        _ = try until(&mobs, .{ 60, 0 }, .windup);
        for (0..4) |tick| _ = turn_of(&mobs, .{ 60, 0 }, true, tick);
        try t.expect(mobs.state[0] == .own and !does(&mobs, 0, .raised));
        try t.expectEqual(0, mobs.shield[0].cracks);
    }
}

test "a look now here now there keeps her in stone and wins nothing" {
    var mobs = awake();
    for (0..900) |tick| _ = turn_of(&mobs, .{ 40, 0 }, tick % 2 == 0, tick);
    try t.expectEqual(0, mobs.shield[0].cracks);
    try t.expect(stone(&mobs, 0) > 0);
}

test "hot she leaps; turned into it she slides in stone that breaks, too soon it holds" {
    for ([_]bool{ false, true }) |in_leap| {
        var mobs = awake();
        mobs.shield[0].heat();
        _ = try until(&mobs, .{ 100, 0 }, .windup);
        if (in_leap) _ = try until(&mobs, .{ 160, 0 }, .lunge);
        for (0..12) |tick| _ = turn_of(&mobs, .{ 160, 0 }, true, tick);
        try t.expectEqual(in_leap, brittle(&mobs, 0));
        const met = mobs.hit(0, mobs.feet(0), 1, 0);
        try t.expectEqual(if (in_leap) entity_mob.Hit.down else .clink, met);
    }
}

test "looked away from again what was brittle comes to life, cold blows go in to the sliver" {
    var mobs = awake();
    mobs.shield[0].heat();
    _ = try until(&mobs, .{ 100, 0 }, .lunge);
    for (0..12) |tick| _ = turn_of(&mobs, .{ 160, 0 }, true, tick);
    for (0..8) |tick| _ = turn_of(&mobs, .{ 160, 0 }, false, tick);
    try t.expect(!brittle(&mobs, 0) and stone(&mobs, 0) == 0);
    mobs.shield[0] = .{};
    _ = mobs.hit(0, mobs.feet(0), 200, 0);
    try t.expectEqual(1, mobs.hp[0]);
}
