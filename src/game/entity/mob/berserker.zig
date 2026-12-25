//! the berserker's rules: who is through under the axe has him hack off his own arms, then he falls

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
    .wreck_sound = .berserker_death,
    .hp = 130,
    .poise = 6,
    .senses = .{ .spot = fixed.sub(128), .give_up = fixed.sub(180) },
    .size = 32,
    .body = .{ 6, 2, 20, 28 },
    .base = .{ 6, 22, 20, 8 },
    .feet_dy = 13,
    .steep = 3,
    .attacks = &[_]mob_kind.Attack{chop},
    .death = 30,
    .run = fixed.sub(0.75),
    .own = true,
});

pub const chop: mob_kind.Attack = .{
    .reach = fixed.sub(42),
    .windup = 32,
    .lock = 14,
    .active = 6,
    .recover = 40,
    .speed = fixed.sub(1.2),
    .harm = 30,
    .claw = fixed.sub(36),
    .parry = false,
};

/// ticks a foot of his takes
pub const step_ticks = 12;

/// what his row's phase says: he strikes, he stands over the arm he took off himself, the axe he
/// can not hold any more goes up, he lies on his back
pub const Phase = enum(u8) { strikes, hacked, lifts, lies };

/// the arms he takes off himself, the one that holds the axe is left
pub const arms_most = Shield.hot_at;
/// from where behind him he still hacks after one
const behind_reach = fixed.sub(52);
pub const hacked_ticks = 56;
pub const lift_ticks = 52;
pub const lies_ticks = 200;
/// he comes down over the first of them
const falling_ticks = 14;
/// ticks a blow keeps him mad: blows ring off him so long
const mad_ticks = 240;
/// the longest he waits in a move of his own
pub const longest = lies_ticks;

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @fromBackingInt(mobs.own.of(i).phase);
}

pub fn arms_off(mobs: *const Mobs, i: usize) u8 {
    return @intCast(mobs.own.of(i).count);
}

pub fn mad(mobs: *const Mobs, i: usize) bool {
    return mobs.own.of(i).clock > 0;
}

/// a blow makes him mad, or longer mad: then the next ones do not go in
pub fn struck(mobs: *Mobs, i: usize, _: @Vector(2, i32)) void {
    if (mad(mobs, i)) mobs.shield[i].glint();
    mobs.own.at(i).clock = mad_ticks;
}

/// after his turn: with one arm left no blow of his comes any more, the axe pulls him over
pub fn acted(mobs: *Mobs, i: usize, event: ?entity_mob.Event) void {
    mobs.own.at(i).clock -|= 1;
    if (event != .windup or arms_off(mobs, i) < arms_most) return;
    go(mobs, i, .lifts, lift_ticks);
}

/// the axe comes down and `at` is behind him already: he hacks after it and finds an arm of his
/// own, madder for it until the one with the axe is all he has
pub fn hacks(mobs: *Mobs, i: usize, at: @Vector(2, i32)) bool {
    const way = at - mobs.feet(i);
    if (fixed.dot(way, mobs.aim[i]) >= 0 or !fixed.within(way, .{ 0, 0 }, behind_reach))
        return false;
    mobs.own.at(i).count = @min(mobs.own.of(i).count + 1, arms_most);
    mobs.shield[i].crack();
    mobs.own.at(i).clock = if (arms_off(mobs, i) < arms_most) mad_ticks else 0;
    go(mobs, i, .hacked, hacked_ticks);
    return true;
}

fn go(mobs: *Mobs, i: usize, phase: Phase, ticks: u16) void {
    mobs.own.at(i).phase = @backingInt(phase);
    mobs.state[i] = .own;
    mobs.timer[i] = ticks;
    mobs.aim[i] = .{ 0, 0 };
}

/// his own state's tick; .slam: he is down on his back
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    if (phase_of(mobs, i) == .lies and mobs.timer[i] == lies_ticks - falling_ticks) return .slam;
    if (mobs.timer[i] > 0) return null;
    if (phase_of(mobs, i) == .lifts) {
        go(mobs, i, .lies, lies_ticks);
        return null;
    }
    mobs.own.at(i).phase = @backingInt(Phase.strikes);
    mobs.state[i] = .chase;
    return null;
}

pub const sound = cue.voiced;

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;
const t = std.testing;

fn angry() Mobs {
    var mobs = Mobs.init(&.{home}, &.{.berserker});
    mobs.state[0] = .chase;
    return mobs;
}

// his turns against feet at `off` px from his, passed to `then` as his blow comes down
fn blow(mobs: *Mobs, off: [2]i32, then: [2]i32) !bool {
    const from = mobs.feet(0);
    for (0..400) |tick| {
        const at = from + fixed.from_px(off);
        const event = mobs.update(0, at, @intCast(tick), &open_ground, &open_ground);
        if (event == .lunge) return hacks(mobs, 0, mobs.feet(0) + fixed.from_px(then));
    }
    return error.NeverStruck;
}

fn until_strikes(mobs: *Mobs) !void {
    for (0..longest * 2) |tick| {
        if (mobs.state[0] == .chase) return;
        _ = mobs.update(0, mobs.feet(0), @intCast(tick), &open_ground, &open_ground);
    }
    return error.StuckInHisMove;
}

test "through under the axe, from every side, he takes an arm and a crack each; before it none" {
    for ([_][2]i32{ .{ 30, 0 }, .{ -30, 0 }, .{ 0, 12 }, .{ 0, -12 } }) |side| {
        var mobs = angry();
        const through = [2]i32{ -side[0], -side[1] };
        for (1..arms_most + 1) |arms| {
            try t.expect(!try blow(&mobs, side, side));
            try t.expectEqual(arms - 1, arms_off(&mobs, 0));
            mobs.state[0] = .chase;
            try t.expect(try blow(&mobs, side, through));
            try t.expectEqual(arms, arms_off(&mobs, 0));
            try t.expectEqual(arms, mobs.shield[0].cracks);
            try until_strikes(&mobs);
        }
        try t.expect(mobs.shield[0].hot());
    }
}

test "far behind him he finds nothing to hack after" {
    var mobs = angry();
    try t.expect(!try blow(&mobs, .{ 30, 0 }, .{ -60, 0 }));
    try t.expectEqual(0, mobs.shield[0].cracks);
}

test "with one arm he never strikes again: the axe goes up, he lies, stands up, goes over again" {
    var mobs = angry();
    mobs.own.at(0).count = arms_most;
    for (0..3) |_| mobs.shield[0].crack();
    var falls: usize = 0;
    var ups: usize = 0;
    var before: Phase = .strikes;
    for (0..1200) |tick| {
        const at = mobs.feet(0) + fixed.from_px(.{ 30, 0 });
        const event = mobs.update(0, at, @intCast(tick), &open_ground, &open_ground);
        try t.expect(!mobs.lunging(0));
        if (event == .slam) falls += 1;
        const phase = phase_of(&mobs, 0);
        if (before == .lies and phase == .strikes) ups += 1;
        before = phase;
    }
    try t.expect(falls >= 3 and ups >= 3);
}

test "blows make him mad and never crack him: the first goes in, the next ring off until he calms" {
    var mobs = angry();
    _ = mobs.hit(0, mobs.feet(0), 10, 0);
    try t.expect(mad(&mobs, 0) and mobs.shield[0].fresh(.struck));
    mobs.shield[0].tick();
    _ = mobs.hit(0, mobs.feet(0), 10, 0);
    try t.expect(mobs.shield[0].fresh(.glint));
    for (0..mad_ticks) |tick| {
        const far = mobs.feet(0) + fixed.from_px(.{ 170, 0 });
        _ = mobs.update(0, far, @intCast(tick), &open_ground, &open_ground);
    }
    try t.expect(!mad(&mobs, 0));
    for (0..40) |_| _ = mobs.hit(0, mobs.feet(0), 100, 1);
    try t.expect(mobs.alive(0));
    try t.expectEqual(0, mobs.shield[0].cracks);
}

test "on his back any blow ends him, one of no harm leaves him there" {
    var mobs = angry();
    mobs.own.at(0).* = .{ .phase = @backingInt(Phase.lies), .count = arms_most };
    mobs.shield[0].heat();
    mobs.state[0] = .own;
    mobs.timer[0] = lies_ticks;
    _ = mobs.hit(0, mobs.feet(0), 0, row.poise);
    try t.expect(mobs.state[0] == .own);
    try t.expectEqual(entity_mob.Hit.down, mobs.hit(0, mobs.feet(0), 1, 0));
}
