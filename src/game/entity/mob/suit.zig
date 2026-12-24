//! the suit's rules: out of his own cloud he chokes, the open case can be struck shut

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const world_grid = @import("../../world/grid.zig");
const Mobs = @import("../Mobs.zig");
const Shield = @import("Shield.zig");
const act = @import("act.zig");
const mob_kind = @import("kind.zig");
const cue = @import("cue.zig");
const entity_mob = @import("../mob.zig");

pub const row = mob_kind.kind_row(.{
    .heft = .big,
    .shies_light = false,
    .sound_falls_off = true,
    .bleeds = .blood,
    .wreck_sound = .suit_death,
    .hp = 100,
    .poise = 5,
    // he opens the case at first sight: from farther off nobody stands in his cloud
    .senses = .{ .spot = fixed.sub(88), .give_up = fixed.sub(180) },
    .size = 32,
    .body = .{ 8, 2, 16, 28 },
    .base = .{ 8, 22, 16, 8 },
    .feet_dy = 13,
    .steep = 2,
    .attacks = &[_]mob_kind.Attack{bite},
    .death = End.ticks,
    .run = fixed.sub(0.65),
    .own = true,
});

// it rests so that he goes for the case with someone right before him
const bite: mob_kind.Attack = .{
    .reach = fixed.sub(36),
    .rest = 90,
    .windup = 28,
    .lock = 18,
    .active = 8,
    .recover = 34,
    .speed = fixed.sub(1.6),
    .harm = 20,
    .claw = fixed.sub(20),
};

/// what his row's phase says: he has no air and goes for the case, he has it open, he lives on
/// what came out, he has no breath left, he springs back from who shut the case on him before
pub const Phase = enum(u8) { wants, opens, breathes, chokes, springs };

// his row's count: from the first time the case was shut on him he makes room before he opens it
const shut_before = 1;
const shut_now = 2;

/// ticks the case is open before the cloud is out, then he stands over it
const told_ticks = 36;
const stands_ticks = 20;
/// ticks he walks on out of his cloud
pub const breath = 150;
const choke_ticks = 100;
/// he crouches, then is in the air: run after at once and he is reached before the cloud is out
const crouch_ticks = 8;
pub const spring_ticks = 20;
const spring_speed = fixed.sub(3.2);
// with this much between them he opens the case where he stands
const far_enough = fixed.sub(72);
/// the choke that has his shield hot, and each after it
const last_choke_ticks = 240;
/// the longest he waits in a move of his own
pub const longest = last_choke_ticks;

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @fromBackingInt(mobs.own.of(i).phase);
}

/// his cloud was round him on his last turn (system/fight/mob/suit.zig fills his breath there)
pub fn breathing(mobs: *const Mobs, i: usize) bool {
    return phase_of(mobs, i) == .breathes and mobs.own.of(i).clock == breath;
}

/// he chokes since the case was struck shut on him
pub fn shut(mobs: *const Mobs, i: usize) bool {
    return phase_of(mobs, i) == .chokes and mobs.own.of(i).count == shut_now;
}

/// the case came open on this turn
pub fn opening(mobs: *const Mobs, i: usize) bool {
    return phase_of(mobs, i) == .opens and mobs.timer[i] == told_ticks + stands_ticks;
}

/// ticks he chokes by now
pub fn choked(mobs: *const Mobs, i: usize) u16 {
    return choke_length(mobs, i) -| mobs.timer[i];
}

fn choke_length(mobs: *const Mobs, i: usize) u16 {
    return if (mobs.shield[i].hot()) last_choke_ticks else choke_ticks;
}

/// after his turn: the case comes open as soon as he wants air, his breath runs down
pub fn acted(mobs: *Mobs, i: usize, _: ?entity_mob.Event) void {
    const own = mobs.own.at(i);
    const state = mobs.state[i];
    if (state == .patrol) own.phase = @backingInt(Phase.wants);
    switch (phase_of(mobs, i)) {
        .wants => if (state == .chase) {
            mobs.state[i] = .own;
            if (own.count > 0) {
                own.phase = @backingInt(Phase.springs);
                own.count = shut_before;
                mobs.timer[i] = crouch_ticks + spring_ticks;
            } else open(mobs, i);
        },
        .breathes => {
            own.clock -|= 1;
            // a bite under way is ended first
            const biting = state == .windup or state == .lunge;
            const free = !biting and state != .own and state != .down;
            if (own.clock == 0 and free) choke(mobs, i, false);
        },
        .opens, .chokes, .springs => if (state != .own) {
            own.phase = @backingInt(Phase.wants);
        },
    }
}

fn open(mobs: *Mobs, i: usize) void {
    mobs.own.at(i).phase = @backingInt(Phase.opens);
    mobs.timer[i] = told_ticks + stands_ticks;
}

/// a blow while the case is open slams it shut on him, in his cloud one only glints
pub fn struck(mobs: *Mobs, i: usize, _: @Vector(2, i32)) void {
    if (phase_of(mobs, i) == .opens) return choke(mobs, i, true);
    if (breathing(mobs, i)) mobs.shield[i].glint();
}

fn choke(mobs: *Mobs, i: usize, by_the_case: bool) void {
    mobs.shield[i].crack();
    const own = mobs.own.at(i);
    own.phase = @backingInt(Phase.chokes);
    own.clock = 0;
    if (by_the_case) own.count = shut_now;
    mobs.state[i] = .own;
    mobs.timer[i] = choke_length(mobs, i);
    mobs.aim[i] = .{ 0, 0 };
}

/// his own state's tick; .vent: the cloud is out
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const own = mobs.own.at(i);
    if (phase_of(mobs, i) == .opens and mobs.timer[i] == stands_ticks) {
        own.phase = @backingInt(Phase.breathes);
        own.clock = breath;
        return .vent;
    }
    if (phase_of(mobs, i) == .springs) {
        spring(turn);
        return null;
    }
    if (mobs.timer[i] > 0) return null;
    // someone near is bitten on his next turn, before he wants the case (acted)
    mobs.state[i] = .chase;
    return null;
}

fn spring(turn: act.Turn) void {
    const mobs = turn.mobs;
    const i = turn.i;
    const left = mobs.timer[i];
    mobs.face[i] = fixed.unit_or(turn.to, mobs.face[i]);
    if (left == 0 or (left > spring_ticks and turn.dist > far_enough)) return open(mobs, i);
    if (left == spring_ticks) mobs.aim[i] = way_back(turn);
    if (left <= spring_ticks) mobs.move(i, fixed.scale(mobs.aim[i], spring_speed), turn.solid);
}

// straight away from who he fights, aside where that ends sooner at a wall
fn way_back(turn: act.Turn) @Vector(2, i32) {
    const away = fixed.unit_or(-turn.to, .{ fixed.one, 0 });
    var best = away;
    var most: i64 = -1;
    for ([_]f32{ 0, 1, -1, 2, -2 }) |turns| {
        const way = fixed.rotate(away, fixed.turn_of(turns * std.math.pi / 4.0));
        const whole = fixed.scale(way, spring_speed * spring_ticks);
        const at = turn.mobs.pos[turn.i];
        const slid = world_grid.Tiles.slide(turn.solid, at, whole, row.base);
        const gone = fixed.squared(slid.pos - at);
        if (gone <= most + even_px) continue;
        most = gone;
        best = way;
    }
    return best;
}

// a way aside has to be longer by more than its rounding
const even_px = 4 * fixed.one * fixed.one;

/// how far he is into his spring, 0 to 1; null: he is on the ground
pub fn in_air(mobs: *const Mobs, i: usize) ?f32 {
    const up = mobs.state[i] == .own and phase_of(mobs, i) == .springs;
    if (!up or mobs.timer[i] >= spring_ticks) return null;
    return 1 - @as(f32, @floatFromInt(mobs.timer[i])) / spring_ticks;
}

pub const sound = cue.voiced;

/// his end: he falls on his back and throws himself after the case, lower each time; then the
/// lamp goes out
pub const End = struct {
    move: Move,
    /// px over the ground, and px he came from where he fell
    high: f32 = 0,
    along: f32 = 0,
    /// this tick he comes down, from so many px
    lands: u8 = 0,

    pub const Move = enum { stands, falls, lies, curls, leaps, dark };

    const Leap = struct { curl: u16, air: u16, lie: u16, high: u8, along: f32 };
    const leaps = [_]Leap{
        .{ .curl = 6, .air = 22, .lie = 4, .high = 18, .along = 8 },
        .{ .curl = 6, .air = 20, .lie = 4, .high = 14, .along = 6 },
        .{ .curl = 6, .air = 16, .lie = 6, .high = 9, .along = 4 },
        .{ .curl = 10, .air = 14, .lie = 10, .high = 5, .along = 2 },
        .{ .curl = 10, .air = 12, .lie = 10, .high = 2, .along = 1 },
    };
    // the lamp's last: lit and dark in turn
    const flickers = [_]u16{ 14, 10, 10, 12, 6 };

    pub const falls_at = 14;
    const down_at = 24;
    const first_leap = 42;
    /// px on from where he stood his back lies
    const back_at = 27;
    const fall_high = 24;
    /// px he comes down from: his fall, then each leap
    pub const lands_from = highs: {
        var out: [1 + leaps.len]u8 = undefined;
        out[0] = fall_high;
        for (out[1..], leaps) |*high, leap| high.* = leap.high;
        break :highs out;
    };
    /// ticks left once the lamp has gone dark for the last time but one
    pub const last_flicker = flickers[3] + flickers[4] + 1;

    pub const ticks = total: {
        var sum: u16 = first_leap + 1;
        for (leaps) |leap| sum += leap.curl + leap.air + leap.lie;
        for (flickers) |flicker| sum += flicker;
        break :total sum;
    };

    /// what he does `gone` ticks after the blow that ended him
    pub fn at(gone: u16) End {
        if (gone < falls_at) return .{ .move = .stands };
        if (gone < down_at) return .{ .move = .falls, .along = back_at - 8 };
        if (gone < first_leap) return .{
            .move = .lies,
            .along = back_at,
            .lands = if (gone == down_at) fall_high else 0,
        };
        var left = gone - first_leap;
        var along: f32 = back_at;
        for (leaps) |leap| {
            if (left < leap.curl) return .{ .move = .curls, .along = along };
            left -= leap.curl;
            if (left < leap.air) {
                const share = @as(f32, @floatFromInt(left + 1)) / @as(f32, @floatFromInt(leap.air));
                return .{
                    .move = .leaps,
                    .high = @as(f32, @floatFromInt(leap.high)) * 4 * share * (1 - share),
                    .along = along + leap.along * share,
                };
            }
            left -= leap.air;
            along += leap.along;
            if (left < leap.lie) return .{
                .move = .lies,
                .along = along,
                .lands = if (left == 0) leap.high else 0,
            };
            left -= leap.lie;
        }
        for (flickers, 0..) |flicker, k| {
            const move: Move = if (k % 2 == 0) .lies else .dark;
            if (left < flicker) return .{ .move = move, .along = along };
            left -= flicker;
        }
        return .{ .move = .dark, .along = along };
    }
};

/// ticks since he ended
pub fn ended(mobs: *const Mobs, i: usize) u16 {
    return row.death -| mobs.timer[i];
}

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;

fn standing() Mobs {
    var mobs = Mobs.init(&.{home}, &.{.suit});
    mobs.state[0] = .chase;
    return mobs;
}

// his turns against a player whose feet stay `off` px from his, until the state and phase come;
// the ticks it took
fn until(mobs: *Mobs, off: [2]i32, state: entity_mob.State, phase: Phase) !u32 {
    for (0..2000) |tick| {
        const at = mobs.feet(0) + fixed.from_px(off);
        _ = mobs.update(0, at, @intCast(tick), &open_ground, &open_ground);
        if (mobs.state[0] == state and phase_of(mobs, 0) == phase) return @intCast(tick + 1);
    }
    return error.NeverCame;
}

const far = [2]i32{ 80, 0 };
const near = [2]i32{ 24, 0 };

test "he opens the case at sight, long told; out of the cloud he chokes once a breath, a crack" {
    const t = std.testing;
    var mobs = standing();
    try t.expectEqual(1, try until(&mobs, far, .own, .opens));
    for (1..Shield.hot_at + 1) |cracks| {
        try t.expectEqual(told_ticks, try until(&mobs, far, .own, .breathes));
        try t.expectEqual(cracks - 1, mobs.shield[0].cracks);
        try t.expectEqual(breath - 1, try until(&mobs, far, .own, .chokes));
        try t.expectEqual(cracks, mobs.shield[0].cracks);
        const open_for: u32 = if (cracks == Shield.hot_at) last_choke_ticks else choke_ticks;
        try t.expectEqual(open_for + 1, try until(&mobs, far, .own, .opens));
        try t.expectEqual(cracks, mobs.shield[0].cracks);
    }
}

test "his breath kept full he never chokes, he follows and bites; a blow in the cloud glints" {
    const t = std.testing;
    var mobs = standing();
    _ = try until(&mobs, near, .chase, .breathes);
    var bites: u32 = 0;
    for (0..6 * breath) |tick| {
        mobs.own.at(0).clock = breath;
        const at = mobs.feet(0) + fixed.from_px(near);
        const event = mobs.update(0, at, @intCast(tick), &open_ground, &open_ground);
        bites += @intFromBool(event == .lunge);
        try t.expect(phase_of(&mobs, 0) == .breathes);
    }
    try t.expect(bites > 5);
    try t.expectEqual(0, mobs.shield[0].cracks);
    mobs.own.at(0).clock = breath;
    _ = mobs.hit(0, mobs.feet(0), 5, 0);
    try t.expect(mobs.shield[0].fresh(.glint));
    mobs.shield[0] = .{};
    mobs.own.at(0).clock = breath - 1;
    _ = mobs.hit(0, mobs.feet(0), 5, 0);
    try t.expect(mobs.shield[0].fresh(.struck));
}

test "struck before the cloud is out the case slams shut: a crack, he chokes, no cloud comes" {
    const t = std.testing;
    for ([_]bool{ true, false }) |in_time| {
        var mobs = standing();
        _ = try until(&mobs, far, .own, .opens);
        for (0..told_ticks - @as(usize, @intFromBool(in_time))) |tick| {
            _ = mobs.update(0, mobs.feet(0), @intCast(tick), &open_ground, &open_ground);
        }
        _ = mobs.hit(0, mobs.feet(0), 5, row.poise);
        try t.expectEqual(in_time, shut(&mobs, 0));
        try t.expectEqual(@intFromBool(in_time), mobs.shield[0].cracks);
        // more blows on him as he chokes: no second crack, he stays in it
        if (!in_time) continue;
        for (0..5) |_| _ = mobs.hit(0, mobs.feet(0), 5, row.poise);
        try t.expectEqual(1, mobs.shield[0].cracks);
        // his spring sees there is room
        try t.expectEqual(choke_ticks + 2, try until(&mobs, far, .own, .opens));
    }
}

test "once shut on him he springs back from someone near, facing them; far off he just opens" {
    const t = std.testing;
    for ([_][2]i32{ near, far }) |off| {
        var mobs = standing();
        mobs.own.at(0).count = shut_now;
        // no bite first
        mobs.own.at(0).rest = 200;
        const player = mobs.feet(0) + fixed.from_px(off);
        const from = mobs.feet(0);
        var ticks: u32 = 0;
        while (phase_of(&mobs, 0) != .opens) : (ticks += 1) {
            try t.expect(ticks <= crouch_ticks + spring_ticks + 2);
            _ = mobs.update(0, player, ticks, &open_ground, &open_ground);
        }
        const gone = fixed.px(from - mobs.feet(0))[0];
        try t.expect(if (off[0] == near[0]) gone > 50 else gone < 2);
        try t.expect(mobs.face[0][0] > 0);
        try t.expectEqual(told_ticks + stands_ticks, mobs.timer[0]);
        try t.expectEqual(told_ticks, try until(&mobs, far, .own, .breathes));
    }
}

test "a wall behind him: he springs aside, along it" {
    const t = std.testing;
    var mobs = standing();
    mobs.own.at(0).* = .{ .count = shut_now, .rest = 200 };
    var walled = open_ground;
    const wall_x = @divFloor(mobs.base_of(0)[0], Mobs.tile_px) - 1;
    for (20..40) |y| walled.set(Mobs.tile_index(.{ wall_x, @intCast(y) }));
    const player = mobs.feet(0) + fixed.from_px(near);
    const from = mobs.feet(0);
    for (0..crouch_ticks + spring_ticks + 2) |tick| {
        _ = mobs.update(0, player, @intCast(tick), &walled, &walled);
    }
    try t.expectEqual(Phase.opens, phase_of(&mobs, 0));
    try t.expect(@abs(fixed.px(mobs.feet(0) - from)[1]) > 40);
}

test "hitting alone never cracks him: struck all through but for the open case, no breath lost" {
    const t = std.testing;
    var mobs = standing();
    for (0..4000) |tick| {
        if (phase_of(&mobs, 0) == .breathes) mobs.own.at(0).clock = breath;
        const at = mobs.feet(0) + fixed.from_px(near);
        _ = mobs.update(0, at, @intCast(tick), &open_ground, &open_ground);
        if (phase_of(&mobs, 0) != .opens) _ = mobs.hit(0, at, 9, 2);
    }
    try t.expectEqual(0, mobs.shield[0].cracks);
    try t.expect(mobs.alive(0));
}

test "out of breath in a bite he ends it first; held down by blows he chokes all the same" {
    const t = std.testing;
    var mobs = standing();
    _ = try until(&mobs, near, .windup, .breathes);
    mobs.own.at(0).clock = 1;
    _ = try until(&mobs, near, .lunge, .breathes);
    _ = try until(&mobs, near, .own, .chokes);
    mobs = standing();
    _ = try until(&mobs, far, .chase, .breathes);
    for (0..breath) |tick| {
        _ = mobs.hit(0, mobs.feet(0) - fixed.from_px(far), 1, row.poise);
        _ = mobs.update(0, mobs.feet(0), @intCast(tick), &open_ground, &open_ground);
    }
    try t.expect(phase_of(&mobs, 0) == .chokes);
}

test "someone near after a choke is bitten before the case comes open" {
    const t = std.testing;
    var mobs = standing();
    mobs.own.at(0).phase = @backingInt(Phase.breathes);
    mobs.own.at(0).clock = 1;
    mobs.own.at(0).rest = 20;
    _ = try until(&mobs, near, .own, .chokes);
    try t.expectEqual(choke_ticks + 1, try until(&mobs, near, .windup, .wants));
    try t.expectEqual(
        bite.windup + bite.active + bite.recover,
        try until(&mobs, near, .own, .opens),
    );
}

test "hot any blow ends him, in his cloud too; held by a wall he chokes and opens as ever" {
    const t = std.testing;
    var mobs = standing();
    mobs.shield[0].heat();
    mobs.own.at(0).* = .{ .phase = @backingInt(Phase.breathes), .clock = breath };
    try t.expectEqual(entity_mob.Hit.down, mobs.hit(0, mobs.feet(0), 1, 0));
    mobs = standing();
    var walled = open_ground;
    const wall_x = 43;
    for (20..40) |y| walled.set(Mobs.tile_index(.{ wall_x, @intCast(y) }));
    for (0..2 * (told_ticks + breath + choke_ticks)) |tick| {
        const player = mobs.feet(0) + fixed.from_px(far);
        _ = mobs.update(0, player, @intCast(tick), &walled, &walled);
    }
    try t.expectEqual(2, mobs.shield[0].cracks);
    const right = mobs.base_of(0)[0] + mobs.base_of(0)[2];
    try t.expectEqual(wall_x * Mobs.tile_px, right);
}

test "his end: five leaps, each lower, never back, down between them, dark at the last" {
    const t = std.testing;
    var along: f32 = 0;
    var top: f32 = 0;
    var last: u8 = 255;
    var landings: u32 = 0;
    for (0..End.ticks) |gone| {
        const now = End.at(@intCast(gone));
        try t.expect(now.along >= along and now.high >= 0);
        along = now.along;
        top = @max(top, now.high);
        if (now.lands == 0) continue;
        landings += 1;
        try t.expect(now.lands < last and top <= @as(f32, @floatFromInt(now.lands)) + 0.1);
        last = now.lands;
        top = 0;
    }
    try t.expectEqual(1 + End.leaps.len, landings);
    try t.expectEqual(End.Move.dark, End.at(End.ticks).move);
}
