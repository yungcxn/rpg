//! the cobra's rules: her own poison eats her, a pool a skin, bare any blow ends her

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
    .wreck_sound = .slam,
    .hp = 90,
    .poise = 4,
    .senses = .{ .spot = fixed.sub(128), .give_up = fixed.sub(180) },
    .size = 32,
    .body = .{ 6, 6, 20, 24 },
    .base = .{ 5, 22, 22, 8 },
    .feet_dy = 13,
    .attacks = &[_]mob_kind.Attack{ strike, spit },
    .death = 92,
    .run = fixed.sub(0.85),
    .own = true,
});

const strike: mob_kind.Attack = .{
    .reach = fixed.sub(52),
    .windup = 28,
    .lock = 18,
    .active = 12,
    .recover = 30,
    .speed = fixed.sub(2.3),
    .harm = 20,
    .claw = fixed.sub(16),
    .parry = false,
    .leaves = .poison,
};

/// from afar a glob to where the player stands
pub const spit: mob_kind.Attack = .{
    .reach = fixed.sub(120),
    .from = fixed.sub(72),
    .rest = 240,
    .windup = 28,
    .lock = 22,
    .active = 8,
    .recover = 26,
    .speed = fixed.sub(0.2),
    .harm = 10,
    .parry = false,
    .thrown = true,
};

/// what her row's phase says: she hunts, a pool climbs her, the skin is off and she only shakes
pub const Phase = enum(u8) { hunts, eaten, bare };

/// ticks a pool holds her; it has climbed her with the last `writhe_ticks` of them left
pub const eaten_ticks = 40;
pub const writhe_ticks = 22;
/// bare she stands so long, then she hunts on
const bare_ticks = 240;
/// the longest she waits in a move of her own
pub const longest = bare_ticks;

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @fromBackingInt(mobs.own.of(i).phase);
}

/// a pool has her: true when it holds her from now on
pub fn eat(mobs: *Mobs, i: usize) bool {
    const free = mobs.alive(i) and mobs.state[i] != .own and !mobs.shield[i].hot();
    if (!free) return false;
    mobs.own.at(i).phase = @backingInt(Phase.eaten);
    mobs.state[i] = .own;
    mobs.timer[i] = eaten_ticks;
    return true;
}

/// the turn the skin gives
pub fn sheds(mobs: *const Mobs, i: usize) bool {
    const held = mobs.state[i] == .own and phase_of(mobs, i) == .eaten;
    return held and mobs.timer[i] == writhe_ticks;
}

/// her own state's tick: the poison climbs her and the skin gives, bare she shakes
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    if (sheds(mobs, i)) mobs.shield[i].crack();
    if (mobs.timer[i] > 0) return null;
    const own = mobs.own.at(i);
    if (phase_of(mobs, i) == .eaten and mobs.shield[i].hot()) {
        own.phase = @backingInt(Phase.bare);
        mobs.timer[i] = bare_ticks;
    } else {
        own.phase = @backingInt(Phase.hunts);
        mobs.state[i] = .chase;
    }
    return null;
}

/// fallen she lies on her side: her bones are drawn no other way
pub fn acted(mobs: *Mobs, i: usize, _: ?entity_mob.Event) void {
    if (mobs.state[i] != .down) return;
    mobs.face[i] = .{ if (mobs.face[i][0] < 0) -fixed.one else fixed.one, 0 };
}

/// her strike on the ground; the rest of her waits for its sounds (mobs-sounds)
pub fn sound(mobs: *const Mobs, i: usize, event: ?entity_mob.Event, _: u32) ?cue.Heard {
    return if (event == .lunge and !mobs.strike(i).thrown) .{ .sound = .slam } else null;
}

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;

fn run(mobs: *Mobs, at: @Vector(2, i32), ticks: usize) void {
    for (0..ticks) |tick| {
        _ = mobs.update(0, at, @intCast(tick), &open_ground, &open_ground);
    }
}

test "far she spits once, then comes on foot while that rests; near she strikes" {
    const t = std.testing;
    for ([_]i32{ 100, 40 }) |away| {
        var mobs = Mobs.init(&.{home}, &.{.cobra});
        const at = mobs.middle(0) + fixed.from_px(.{ away, 0 });
        mobs.state[0] = .chase;
        run(&mobs, at, 1);
        try t.expect(mobs.state[0] == .windup);
        try t.expectEqual(away == 100, mobs.strike(0).thrown);
        if (away != 100) continue;
        run(&mobs, at, spit.windup + spit.active + spit.recover + 2);
        const from = mobs.pos[0][0];
        run(&mobs, at, 20);
        try t.expect(mobs.state[0] == .chase and mobs.pos[0][0] > from);
    }
}

test "a pool holds her its ticks out: one crack, no step, no blow tears her out of it" {
    const t = std.testing;
    var mobs = Mobs.init(&.{home}, &.{.cobra});
    const at = mobs.middle(0) + fixed.from_px(.{ 100, 0 });
    try t.expect(eat(&mobs, 0) and !eat(&mobs, 0));
    const held_at = mobs.pos[0];
    for (1..eaten_ticks) |gone| {
        _ = mobs.hit(0, at, 1, row.poise);
        run(&mobs, at, 1);
        try t.expect(mobs.state[0] == .own and @reduce(.And, held_at == mobs.pos[0]));
        const given = gone >= eaten_ticks - writhe_ticks;
        try t.expectEqual(@intFromBool(given), mobs.shield[0].cracks);
    }
    run(&mobs, at, 1);
    try t.expect(mobs.state[0] == .chase and phase_of(&mobs, 0) == .hunts);
}

test "three pools and she is bare: any blow ends her, left alone she hunts on, still bare" {
    const t = std.testing;
    for ([_]bool{ true, false }) |struck| {
        var mobs = Mobs.init(&.{home}, &.{.cobra});
        const at = mobs.middle(0) + fixed.from_px(.{ 100, 0 });
        for (0..3) |_| {
            try t.expect(eat(&mobs, 0));
            run(&mobs, at, eaten_ticks);
        }
        try t.expect(phase_of(&mobs, 0) == .bare and mobs.state[0] == .own);
        try t.expect(!eat(&mobs, 0));
        if (struck) {
            try t.expectEqual(entity_mob.Hit.down, mobs.hit(0, at, 1, 0));
            continue;
        }
        run(&mobs, at, bare_ticks);
        try t.expect(mobs.state[0] == .chase and mobs.shield[0].hot());
        try t.expect(!eat(&mobs, 0));
    }
}

test "hitting alone never cracks her" {
    var mobs = Mobs.init(&.{home}, &.{.cobra});
    for (0..200) |_| _ = mobs.hit(0, mobs.middle(0) + fixed.from_px(.{ 9, 0 }), 20, 1);
    try std.testing.expect(mobs.alive(0));
    try std.testing.expectEqual(0, mobs.shield[0].cracks);
}
