//! the cursed swordsman's rules: three cuts in a row into the air and his blade takes his own blood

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
    .wreck_sound = .cursed_death,
    .hp = 120,
    .poise = 6,
    .senses = .{ .spot = fixed.sub(128), .give_up = fixed.sub(200) },
    .size = 32,
    .body = .{ 6, 2, 20, 28 },
    .base = .{ 6, 22, 20, 8 },
    .feet_dy = 13,
    .steep = 2,
    .attacks = &cuts,
    .death = 230,
    .run = fixed.sub(0.8),
    .own = true,
});

/// killed often, the eaten arm, the paper seals
pub const levels = 3;
/// so many cuts into the air in a row
pub const thirst = 3;

const Cut = struct { windup: u16, active: u16, speed: f32, reach: i32, harm: u16 };
const plain_cuts = [thirst]Cut{
    .{ .windup = 32, .active = 6, .speed = 3, .reach = 56, .harm = 16 },
    .{ .windup = 32, .active = 6, .speed = 3, .reach = 64, .harm = 18 },
    // off his feet behind it
    .{ .windup = 38, .active = 8, .speed = 6, .reach = 74, .harm = 24 },
};
// what a level more takes off a wind up and adds to a reach (px) and its harm
const level_quicker = 2;
const level_longer = 3;
const level_harder = 2;
// the aim is on whom he is after until so many ticks before the blow
const sure_ticks = 7;
const starts_px = 52;
const half_body_px = 10;

const cuts = blk: {
    var out: [levels * thirst]mob_kind.Attack = undefined;
    for (&out, 0..) |*attack, k| {
        const cut = plain_cuts[k % thirst];
        const more = k / thirst;
        const windup = cut.windup - level_quicker * more;
        attack.* = .{
            // he draws back as near for each: which one comes is his hunger's (acted)
            .reach = fixed.sub(starts_px + @as(comptime_float, k) / 8.0),
            .windup = windup,
            .lock = windup - sure_ticks,
            .active = cut.active,
            .recover = 26,
            .speed = fixed.sub(cut.speed),
            .harm = cut.harm + level_harder * more,
            .claw = fixed.sub(cut.reach + level_longer * more - half_body_px),
            .leaves = .poison,
        };
    }
    break :blk out;
};

/// what his row's phase says: he goes after you, a cut is under way, the blade turns round in his
/// hands, he is on his knees with it in him
pub const Phase = enum(u8) { stalks, cuts, turns, knees };

pub const turn_ticks = 30;
pub const knees_ticks = 120;
/// the longest he waits in a move of his own
pub const longest = knees_ticks;
/// ticks a third of the red takes to run out of the fed blade
const drain_ticks = 5;

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @fromBackingInt(mobs.own.of(i).phase);
}

/// the cuts into the air since it last drank
pub fn hunger(mobs: *const Mobs, i: usize) u8 {
    return @intCast(mobs.own.of(i).count);
}

/// thirds of the blade that are red: the hunger, or what has not run out of it yet
pub fn red(mobs: *const Mobs, i: usize) u8 {
    const own = mobs.own.of(i);
    if (own.count > 0) return @intCast(own.count);
    for (0..thirst) |left| if (own.clock <= left * drain_ticks) return @intCast(left);
    return thirst;
}

pub fn level_of(mobs: *const Mobs, i: usize) u8 {
    return @max(1, mobs.own.of(i).level);
}

/// which of the three stands there: any number says one
pub fn comes_as(mobs: *Mobs, i: usize, roll: u32) void {
    mobs.own.at(i).level = @intCast(1 + roll % levels);
}

/// the cut that just ended met nobody (this one turn alone)
pub fn missed_now(mobs: *const Mobs, i: usize) bool {
    const own = mobs.own.of(i);
    return switch (phase_of(mobs, i)) {
        .stalks => own.count > 0 and mobs.state[i] == .recover and
            mobs.timer[i] == mobs.strike(i).recover,
        .turns => mobs.timer[i] == turn_ticks,
        .cuts, .knees => false,
    };
}

/// a blow on him is steel, as good as blood: the count is gone, unless the blade has his own
pub fn struck(mobs: *Mobs, i: usize, _: @Vector(2, i32)) void {
    if (phase_of(mobs, i) == .turns or phase_of(mobs, i) == .knees) return;
    if (hunger(mobs, i) > 0) mobs.shield[i].glint();
    drinks(mobs, i);
}

fn drinks(mobs: *Mobs, i: usize) void {
    const own = mobs.own.at(i);
    if (own.count == 0) return;
    own.clock = @as(u16, @intCast(own.count)) * drain_ticks;
    own.count = 0;
}

/// after his turn: which cut comes, and what the last one met
pub fn acted(mobs: *Mobs, i: usize, event: ?entity_mob.Event) void {
    if (!mobs.alive(i)) return;
    const own = mobs.own.at(i);
    own.clock -|= 1;
    if (mobs.state[i] == .patrol) drinks(mobs, i);
    if (event == .windup) {
        mobs.pick[i] = (level_of(mobs, i) - 1) * thirst + hunger(mobs, i);
        mobs.timer[i] = mobs.strike(i).windup;
    }
    if (event == .lunge) own.phase = @backingInt(Phase.cuts);
    if (phase_of(mobs, i) != .cuts or mobs.lunging(i)) return;
    own.phase = @backingInt(Phase.stalks);
    // one that met something ended before its own last tick (Mobs.landed, parried)
    const missed = mobs.state[i] == .recover and mobs.timer[i] == mobs.strike(i).recover;
    if (!missed) return drinks(mobs, i);
    own.clock = 0;
    own.count += 1;
    if (own.count == thirst) go(mobs, i, .turns, turn_ticks);
}

fn go(mobs: *Mobs, i: usize, phase: Phase, ticks: u16) void {
    mobs.own.at(i).phase = @backingInt(phase);
    mobs.state[i] = .own;
    mobs.timer[i] = ticks;
    mobs.aim[i] = .{ 0, 0 };
}

/// his own state's tick; .slam: it goes into him
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    if (mobs.timer[i] > 0) return null;
    if (phase_of(mobs, i) == .turns) {
        mobs.shield[i].crack();
        drinks(mobs, i);
        go(mobs, i, .knees, knees_ticks);
        return .slam;
    }
    mobs.own.at(i).phase = @backingInt(Phase.stalks);
    mobs.state[i] = .chase;
    return null;
}

pub const sound = cue.voiced;

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;
const t = std.testing;

fn drawn_as(level: u8) Mobs {
    var mobs = Mobs.init(&.{home}, &.{.cursed});
    comes_as(&mobs, 0, level - 1);
    mobs.state[0] = .chase;
    return mobs;
}

fn turn_of(mobs: *Mobs, off: [2]i32) ?entity_mob.Event {
    const at = mobs.feet(0) + fixed.from_px(off);
    return mobs.update(0, at, 0, &open_ground, &open_ground);
}

// his turns until the cut under way is over
fn cuts_once(mobs: *Mobs) !void {
    for (0..200) |_| {
        if (turn_of(mobs, .{ 40, 0 }) == .lunge) break;
    } else return error.NeverCut;
    while (mobs.lunging(0)) _ = turn_of(mobs, .{ 40, 0 });
}

test "three cuts into the air, each longer than the last, then it is in him: a crack" {
    for (1..levels + 1) |level| {
        var mobs = drawn_as(@intCast(level));
        for (1..Shield.hot_at + 1) |cracks| {
            var reach: i32 = 0;
            for (1..thirst + 1) |count| {
                try cuts_once(&mobs);
                try t.expect(missed_now(&mobs, 0));
                try t.expectEqual(count, hunger(&mobs, 0));
                try t.expect(mobs.strike(0).claw > reach);
                reach = mobs.strike(0).claw;
            }
            try t.expectEqual(cracks - 1, mobs.shield[0].cracks);
            for (0..turn_ticks) |_| _ = turn_of(&mobs, .{ 40, 0 });
            try t.expectEqual(Phase.knees, phase_of(&mobs, 0));
            try t.expectEqual(cracks, mobs.shield[0].cracks);
            for (0..knees_ticks) |_| {
                try t.expect(mobs.state[0] == .own);
                _ = turn_of(&mobs, .{ 40, 0 });
            }
            try t.expect(mobs.state[0] == .chase and red(&mobs, 0) == 0);
        }
    }
}

test "a cut that lands, one parried, a blow on him: each feeds it, the count is gone" {
    for (0..3) |how| {
        var mobs = drawn_as(1);
        for (0..2) |_| try cuts_once(&mobs);
        try t.expectEqual(2, hunger(&mobs, 0));
        while (turn_of(&mobs, .{ 40, 0 }) != .lunge) {}
        switch (how) {
            0 => mobs.landed(0),
            1 => mobs.parried(0, mobs.feet(0)),
            else => _ = mobs.hit(0, mobs.feet(0), 5, 0),
        }
        _ = turn_of(&mobs, .{ 40, 0 });
        const cut_on = mobs.lunging(0);
        try t.expectEqual(how == 2, cut_on);
        try t.expectEqual(0, hunger(&mobs, 0));
        try t.expectEqual(how == 2, mobs.shield[0].fresh(.glint));
        try t.expect(red(&mobs, 0) > 0);
        for (0..60) |_| _ = turn_of(&mobs, .{ 190, 0 });
        try t.expectEqual(0, mobs.shield[0].cracks);
    }
}

test "on his knees a blow goes in and he stays there, hot it ends him" {
    for ([_]bool{ false, true }) |hot| {
        var mobs = drawn_as(1);
        for (0..thirst) |_| try cuts_once(&mobs);
        for (0..turn_ticks) |_| _ = turn_of(&mobs, .{ 40, 0 });
        if (hot) mobs.shield[0].heat();
        const met = mobs.hit(0, mobs.feet(0), 5, row.poise);
        try t.expectEqual(hot, met == .down);
        try t.expect(hot or mobs.state[0] == .own);
    }
}

test "a level more tells less, reaches farther and hurts more; every wind up is told to roll on" {
    for (0..thirst) |cut| for (1..levels) |level| {
        const less = cuts[(level - 1) * thirst + cut];
        const more = cuts[level * thirst + cut];
        try t.expect(more.windup < less.windup and more.claw > less.claw);
        try t.expect(more.harm > less.harm);
    };
    // a stack of agility for each miss before it: so many quarters of a tick a turn
    for (cuts, 0..) |cut, k| try t.expect(cut.windup * 4 / (4 + k % thirst) >= 20);
}

test "out of sight the hunger is gone" {
    var mobs = drawn_as(1);
    try cuts_once(&mobs);
    mobs.state[0] = .patrol;
    for (0..drain_ticks + 1) |_| _ = turn_of(&mobs, .{ 400, 0 });
    try t.expectEqual(0, red(&mobs, 0));
}
