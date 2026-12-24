//! the demon's rules: every cut lights a flame on him, he throws them away and goes cold

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_fight_status = @import("../../fight/status.zig");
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
    .resist = game_fight_status.resist(.{ .burn = .armed }),
    .bleeds = .blood,
    .wreck_sound = .slam,
    .hp = 100,
    .poise = 6,
    .senses = .{ .spot = fixed.sub(128), .give_up = fixed.sub(180) },
    .size = 32,
    .body = .{ 6, 4, 20, 26 },
    .base = .{ 6, 22, 20, 8 },
    .feet_dy = 13,
    .attacks = &[_]mob_kind.Attack{ claw, throw },
    .death = 90,
    .run = fixed.sub(0.5),
    .own = true,
});

const claw: mob_kind.Attack = .{
    .reach = fixed.sub(36),
    .windup = 30,
    .lock = 16,
    .active = 8,
    .recover = 36,
    .speed = fixed.sub(1),
    .harm = 20,
    .claw = fixed.sub(18),
};

/// a flame off his own wing, to where the player stands as it leaves his hand
pub const throw: mob_kind.Attack = .{
    .reach = fixed.sub(120),
    .rest = 100,
    .windup = 28,
    .lock = 24,
    .active = 6,
    .recover = 32,
    .speed = fixed.sub(0.6),
    .harm = 20,
    .parry = false,
    .thrown = true,
    .spends = true,
};

/// what his row's phase says: he fights, five burn and he bursts, he squats cold, he fights on
/// with nothing left to burn
pub const Phase = enum(u8) { fights, bursts, spent, cold };

/// his row's count is the flames on him, never more
pub const flames_most = 5;
/// he shakes so long before they all go, then stands so long
pub const burst_told = 40;
pub const burst_after = 30;
pub const spent_ticks = 240;
/// the longest he waits in a move of his own
pub const longest = spent_ticks;

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @fromBackingInt(mobs.own.of(i).phase);
}

/// he is in his move of `phase`
pub fn does(mobs: *const Mobs, i: usize, phase: Phase) bool {
    return mobs.state[i] == .own and phase_of(mobs, i) == phase;
}

/// the turn all five leave him
pub fn lets_go(mobs: *const Mobs, i: usize) bool {
    return does(mobs, i, .bursts) and mobs.timer[i] == burst_after;
}

/// a blow with harm lights one more
pub fn struck(mobs: *Mobs, i: usize, _: @Vector(2, i32)) void {
    const own = mobs.own.at(i);
    own.count = @min(own.count + 1, flames_most);
}

/// after his turn: a thrown flame is gone from him, five are too many, a hot shield puts him out
pub fn acted(mobs: *Mobs, i: usize, event: ?entity_mob.Event) void {
    if (!mobs.alive(i)) return;
    const own = mobs.own.at(i);
    if (mobs.shield[i].hot()) {
        own.count = 0;
        if (phase_of(mobs, i) == .fights or phase_of(mobs, i) == .bursts) {
            go(mobs, i, .spent, spent_ticks);
            // spent he is drawn from the side alone
            mobs.face[i] = .{ if (mobs.face[i][0] < 0) -fixed.one else fixed.one, 0 };
        }
    } else if (event == .lunge and mobs.strike(i).thrown) {
        own.count = @max(own.count - 1, 0);
    } else if (own.count == flames_most and mobs.state[i] != .own) {
        go(mobs, i, .bursts, burst_told + burst_after);
    }
}

fn go(mobs: *Mobs, i: usize, phase: Phase, ticks: u16) void {
    mobs.own.at(i).phase = @backingInt(phase);
    mobs.state[i] = .own;
    mobs.timer[i] = ticks;
    mobs.aim[i] = .{ 0, 0 };
}

/// his own state's tick: five let go at once, or he squats cold until it is over
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const phase = phase_of(mobs, i);
    if (lets_go(mobs, i)) mobs.own.at(i).count = 0;
    if (mobs.timer[i] > 0) return null;
    mobs.state[i] = .chase;
    mobs.own.at(i).phase = @backingInt(switch (phase) {
        .fights, .bursts => Phase.fights,
        .spent, .cold => Phase.cold,
    });
    return null;
}

/// his claw and the five going off; the rest of him waits for its sounds (mobs-sounds)
pub fn sound(mobs: *const Mobs, i: usize, event: ?entity_mob.Event, _: u32) ?cue.Heard {
    if (lets_go(mobs, i)) return .{ .sound = .slam };
    return if (event == .lunge) .{ .sound = cue.mob_sounds.get(.lunge) } else null;
}

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;

fn lone(cuts: usize) Mobs {
    var mobs = Mobs.init(&.{home}, &.{.demon});
    // as a blow of no harm wakes him, before any turn of his
    mobs.state[0] = .chase;
    for (0..cuts) |_| _ = mobs.hit(0, mobs.feet(0), 1, 0);
    return mobs;
}

// his turns against a player `off` px from his feet until he is in `state`
fn until(mobs: *Mobs, off: [2]i32, state: entity_mob.State) !void {
    for (0..1000) |tick| {
        const at = mobs.feet(0) + fixed.from_px(off);
        _ = mobs.update(0, at, @intCast(tick), &open_ground, &open_ground);
        if (mobs.state[0] == state) return;
    }
    return error.NeverCame;
}

test "every blow with harm lights one, up to five, one of no harm none; blows never crack him" {
    const t = std.testing;
    var mobs = lone(0);
    _ = mobs.hit(0, mobs.feet(0), 0, 1);
    try t.expectEqual(0, mobs.own.of(0).count);
    for (0..40) |cut| {
        try t.expect(mobs.hit(0, mobs.feet(0), 30, 0) != .down);
        try t.expectEqual(@min(cut + 1, flames_most), @as(usize, @intCast(mobs.own.of(0).count)));
    }
    try t.expectEqual(0, mobs.shield[0].cracks);
}

test "without a flame he comes on and claws, with some he throws one at a time until none burns" {
    const t = std.testing;
    var mobs = lone(0);
    const far = [2]i32{ 90, 0 };
    for (0..400) |tick| {
        const at = mobs.feet(0) + fixed.from_px(far);
        _ = mobs.update(0, at, @intCast(tick), &open_ground, &open_ground);
        try t.expectEqual(.chase, mobs.state[0]);
    }
    for (0..3) |_| _ = mobs.hit(0, mobs.feet(0), 1, 0);
    for ([_]i8{ 2, 1, 0 }) |left| {
        try until(&mobs, far, .lunge);
        try t.expect(mobs.strike(0).thrown);
        try t.expectEqual(left, mobs.own.of(0).count);
        try until(&mobs, far, .chase);
    }
    try t.expectError(error.NeverCame, until(&mobs, far, .windup));
    try until(&mobs, .{ 20, 0 }, .windup);
    try t.expect(!mobs.strike(0).thrown and mobs.strike(0).parry);
}

test "right beside him he claws, whatever burns on him" {
    var mobs = lone(3);
    try until(&mobs, .{ 24, 0 }, .lunge);
    try std.testing.expect(!mobs.strike(0).thrown);
    try std.testing.expectEqual(3, mobs.own.of(0).count);
}

test "five burning: he shakes, lets all go at once and fights on, no crack for it" {
    const t = std.testing;
    var mobs = lone(flames_most);
    try until(&mobs, .{ 24, 0 }, .own);
    try t.expect(does(&mobs, 0, .bursts));
    var told: u32 = 0;
    while (!lets_go(&mobs, 0)) : (told += 1) {
        try t.expectEqual(flames_most, mobs.own.of(0).count);
        const at = mobs.feet(0);
        // cut again he goes on shaking
        _ = mobs.hit(0, at, 1, row.poise);
        _ = mobs.update(0, at, told, &open_ground, &open_ground);
    }
    try t.expectEqual(burst_told, told);
    try t.expectEqual(0, mobs.own.of(0).count);
    try until(&mobs, .{ 24, 0 }, .chase);
    try t.expectEqual(Phase.fights, phase_of(&mobs, 0));
    try t.expectEqual(0, mobs.shield[0].cracks);
}

test "three cracks: out at once, he squats cold, then claws only; any blow ends him" {
    const t = std.testing;
    for ([_]usize{ 0, 2, flames_most }) |cuts| {
        var mobs = lone(cuts);
        if (cuts == flames_most) try until(&mobs, .{ 24, 0 }, .own);
        mobs.shield[0].heat();
        var ticks: u32 = 0;
        for (0..2 * spent_ticks) |tick| {
            const at = mobs.feet(0) + fixed.from_px(.{ 90, 0 });
            _ = mobs.update(0, at, @intCast(tick), &open_ground, &open_ground);
            ticks += @intFromBool(does(&mobs, 0, .spent));
            try t.expectEqual(0, mobs.own.of(0).count);
            try t.expect(mobs.state[0] == .own or mobs.state[0] == .chase);
        }
        try t.expectEqual(spent_ticks, ticks);
        try t.expectEqual(Phase.cold, phase_of(&mobs, 0));
        try until(&mobs, .{ 20, 0 }, .windup);
        try t.expect(!mobs.strike(0).thrown);
        try t.expectEqual(entity_mob.Hit.down, mobs.hit(0, mobs.feet(0), 1, 0));
    }
}
