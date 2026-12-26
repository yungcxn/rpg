//! the gunslinger's rules: six shots, then he throws his coat open to load; only then he is hurt

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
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
    .wreck_sound = .gunslinger_death,
    .clink_sound = .gunslinger_clinks,
    .misfire_sound = .gunslinger_misfire,
    .hp = 120,
    .poise = 6,
    .senses = .{ .spot = fixed.sub(160), .give_up = fixed.sub(200) },
    .size = 32,
    .body = .{ 6, 0, 20, 30 },
    .base = .{ 8, 24, 16, 6 },
    .feet_dy = 13,
    .attacks = &[_]mob_kind.Attack{pair},
    .death = 170,
    .run = fixed.sub(1),
    .own = true,
});

/// a shot out of each gun: to where you stand, then to where you go
pub const pair: mob_kind.Attack = .{
    .reach = fixed.sub(140),
    .windup = 30,
    .lock = 30,
    .active = 4,
    .gap = 12,
    .again = 4,
    .recover = 22,
    .speed = fixed.sub(0.1),
    .harm = 18,
    .parry = false,
    .thrown = true,
};

pub const rounds = 6;
/// a shot of his own that comes home puts so many out at once
const jam_rounds = 3;

/// what his row's phase says: he comes on, has shot and paces next, paces round you, his hammers
/// fall on nothing, his own shot came home, the coat open he loads, reels from a cut into it
pub const Phase = enum(u8) { stalks, fired, paces, dry, jolted, loads, reels };

const pace_ticks = 30;
const sooner = 5;
const pace_speed = fixed.sub(1.3);
const paces_from = fixed.sub(90);
const paces_to = fixed.sub(120);
/// the last shot's kick is the first part of it
pub const kick_ticks = 10;
pub const dry_ticks = kick_ticks + 18;
const jolt_ticks = 24;
const jolt_push = fixed.sub(1.6);
/// the coat flies open, then a pipe lights every so often by the cracks, then it falls shut
pub const opens_ticks = 10;
const pipe_ticks = [_]u16{ 14, 12, 10, 10 };
const shuts_ticks = 8;
pub const reel_ticks = 30;
const reel_push = fixed.sub(2.4);
/// the longest he waits in a move of his own
pub const longest = reel_ticks;

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @fromBackingInt(mobs.own.of(i).phase);
}

/// he is in his move of `phase`
pub fn does(mobs: *const Mobs, i: usize, phase: Phase) bool {
    return mobs.state[i] == .own and phase_of(mobs, i) == phase;
}

/// pipes still lit, a shot each
pub fn lit(mobs: *const Mobs, i: usize) u8 {
    return @intCast(rounds - mobs.own.of(i).count);
}

/// whether pipe `which` is lit: the first goes out first, and is the first to come back
pub fn is_lit(mobs: *const Mobs, i: usize, which: usize) bool {
    const fills = does(mobs, i, .loads) or does(mobs, i, .reels);
    return if (fills) which < lit(mobs, i) else which + lit(mobs, i) >= rounds;
}

/// a pipe lit this very tick
pub fn just_lit(mobs: *const Mobs, i: usize) bool {
    const next = if (mobs.own.of(i).count == 0) shuts_ticks else pipe_ticks[mobs.shield[i].cracks];
    return does(mobs, i, .loads) and mobs.timer[i] == next;
}

/// the gun he shoots with: the bare arm's first, the sleeve's second
pub fn gun_of(mobs: *const Mobs, i: usize) usize {
    if (mobs.state[i] == .own) return mobs.own.of(i).clock;
    return @intFromBool(mobs.state[i] == .gap or mobs.state[i] == .again);
}

/// a blow goes in: his coat hangs open, or it will never shut again
pub fn is_open(mobs: *const Mobs, i: usize) bool {
    return does(mobs, i, .loads) or mobs.shield[i].hot();
}

fn go(mobs: *Mobs, i: usize, phase: Phase, ticks: u16) void {
    const own = mobs.own.at(i);
    own.phase = @backingInt(phase);
    own.clock = 0;
    mobs.state[i] = .own;
    mobs.timer[i] = ticks;
    mobs.aim[i] = .{ 0, 0 };
}

/// he keeps turning to `target` between his two shots
pub fn turns_to(mobs: *Mobs, i: usize, target: @Vector(2, i32)) void {
    mobs.face[i] = fixed.unit_or(target - mobs.feet(i), mobs.face[i]);
}

/// steel rings on him while his coat is shut
pub fn turns_aside(mobs: *Mobs, i: usize, _: bool) bool {
    if (is_open(mobs, i)) return false;
    if (mobs.state[i] == .patrol) mobs.state[i] = .chase;
    return true;
}

/// a cut into the open coat
pub fn struck(mobs: *Mobs, i: usize, from: @Vector(2, i32)) void {
    mobs.shield[i].crack();
    go(mobs, i, .reels, reel_ticks);
    mobs.aim[i] = away(mobs, i, from, reel_push);
}

fn away(mobs: *const Mobs, i: usize, from: @Vector(2, i32), push: i32) @Vector(2, i32) {
    return fixed.scale(fixed.unit_or(mobs.middle(i) - from, .{ 0, 0 }), push);
}

/// his own shot came home into a gun: half of what he had is gone
pub fn jams(mobs: *Mobs, i: usize, from: @Vector(2, i32)) void {
    if (does(mobs, i, .reels) or does(mobs, i, .dry)) return;
    const own = mobs.own.at(i);
    own.count = @min(rounds, own.count + jam_rounds);
    go(mobs, i, .jolted, jolt_ticks);
    mobs.aim[i] = away(mobs, i, from, jolt_push);
}

/// after his turn: each shot is one less, after two he paces, after six he is dry
pub fn acted(mobs: *Mobs, i: usize, event: ?entity_mob.Event) void {
    if (!mobs.alive(i)) return;
    const own = mobs.own.at(i);
    if (event == .lunge) {
        const gun: u16 = if (mobs.state[i] == .again) 1 else 0;
        own.phase = @backingInt(Phase.fired);
        own.count += 1;
        if (own.count < rounds) return;
        go(mobs, i, .dry, dry_ticks);
        own.clock = gun;
        return;
    }
    if (mobs.state[i] == .patrol) {
        own.count = 0;
        own.phase = @backingInt(Phase.stalks);
    }
    if (mobs.state[i] != .chase) return;
    if (own.count == rounds) return go(mobs, i, .dry, dry_ticks - kick_ticks);
    if (phase_of(mobs, i) == .fired and !mobs.shield[i].hot()) paces(mobs, i);
}

fn paces(mobs: *Mobs, i: usize) void {
    go(mobs, i, .paces, round_ticks(mobs, i));
}

fn comes_on(mobs: *Mobs, i: usize, phase: Phase) void {
    mobs.own.at(i).phase = @backingInt(phase);
    mobs.own.at(i).clock = 0;
    mobs.state[i] = .chase;
}

/// his own state's tick
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const own = mobs.own.at(i);
    const done = mobs.timer[i] == 0;
    switch (phase_of(mobs, i)) {
        .stalks, .fired => comes_on(mobs, i, .stalks),
        .paces => {
            mobs.face[i] = fixed.unit_or(turn.to, mobs.face[i]);
            if (done) comes_on(mobs, i, .stalks) else pace(turn);
        },
        .dry => {
            if (mobs.timer[i] < dry_ticks - kick_ticks)
                mobs.face[i] = fixed.unit_or(turn.to, mobs.face[i]);
            if (done) go(mobs, i, .loads, opens_ticks);
        },
        .loads => if (done) {
            if (own.count == 0) {
                comes_on(mobs, i, .stalks);
                return null;
            }
            own.count -= 1;
            const next = pipe_ticks[mobs.shield[i].cracks];
            mobs.timer[i] = if (own.count == 0) shuts_ticks else next;
        },
        .jolted => {
            slides(turn);
            if (done) comes_on(mobs, i, .fired);
        },
        .reels => {
            slides(turn);
            // the coat falls shut over pipes that light one after the other
            own.count = @min(own.count, @as(i8, @intCast((mobs.timer[i] + 1) / 2)));
            if (done) paces(mobs, i);
        },
    }
    return null;
}

/// the first tick of going round you
pub fn starts_round(mobs: *const Mobs, i: usize) bool {
    return does(mobs, i, .paces) and mobs.timer[i] == round_ticks(mobs, i);
}

fn round_ticks(mobs: *const Mobs, i: usize) u16 {
    return pace_ticks - sooner * @as(u16, mobs.shield[i].cracks);
}

/// a pipe lit this very tick under the coat that falls shut
pub fn just_filled(mobs: *const Mobs, i: usize) bool {
    const count = mobs.own.of(i).count;
    return does(mobs, i, .reels) and count > 0 and mobs.timer[i] == 2 * @as(u16, @intCast(count));
}

fn slides(turn: act.Turn) void {
    const mobs = turn.mobs;
    mobs.move(turn.i, mobs.aim[turn.i], turn.solid);
    mobs.aim[turn.i] = fixed.hundredths(mobs.aim[turn.i], entity_mob_special.push_keep);
}

// round you, one way or the other, the other one from a wall on; nearer and farther to his range
fn pace(turn: act.Turn) void {
    const mobs = turn.mobs;
    const i = turn.i;
    const own = mobs.own.at(i);
    if (own.clock == 0) own.clock = @intCast(1 + Rng.mix(turn.tick, @intCast(i)) % 2);
    const on = fixed.unit(turn.to);
    const side: @Vector(2, i32) = if (own.clock == 1) .{ -on[1], on[0] } else .{ on[1], -on[0] };
    const near = turn.dist < paces_from;
    const far = turn.dist > paces_to;
    const apart = @as(i32, @intFromBool(far)) - @intFromBool(near);
    const way = side + on * @as(@Vector(2, i32), @splat(apart));
    mobs.move(i, fixed.scale(fixed.unit(way), pace_speed), turn.solid);
    if (!mobs.walked[i]) own.clock = 3 - own.clock;
}

pub const sound = cue.voiced;

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;
const t = std.testing;

fn angry() Mobs {
    var mobs = Mobs.init(&.{home}, &.{.gunslinger});
    mobs.state[0] = .chase;
    return mobs;
}

fn turn_of(mobs: *Mobs, tick: usize) ?entity_mob.Event {
    const at = mobs.home_middle(0) + fixed.from_px(.{ 100, 0 });
    return mobs.update(0, at, @intCast(tick), &open_ground, &open_ground);
}

// turns until he is in `phase`; the shots he fired on the way
fn until(mobs: *Mobs, phase: Phase) !u32 {
    var shots: u32 = 0;
    for (0..900) |tick| {
        if (turn_of(mobs, tick) == .lunge) shots += 1;
        if (does(mobs, 0, phase)) return shots;
    }
    return error.NeverThere;
}

fn cut(mobs: *Mobs) entity_mob.Hit {
    return mobs.hit(0, mobs.middle(0) + fixed.from_px(.{ 20, 0 }), 30, 3);
}

test "six shots, one pipe less each, then the coat is open; pipe by pipe he has six again" {
    var mobs = angry();
    var shots: u8 = 0;
    for (0..900) |tick| {
        if (turn_of(&mobs, tick) == .lunge) shots += 1;
        try t.expectEqual(rounds - shots, lit(&mobs, 0));
        for (0..rounds) |which| try t.expectEqual(which >= shots, is_lit(&mobs, 0, which));
        if (does(&mobs, 0, .loads)) break;
    }
    try t.expectEqual(rounds, shots);
    var ticks: u32 = 0;
    while (does(&mobs, 0, .loads)) : (ticks += 1) _ = turn_of(&mobs, ticks);
    try t.expectEqual(rounds, lit(&mobs, 0));
    try t.expectEqual(opens_ticks + (rounds - 1) * pipe_ticks[0] + shuts_ticks, ticks);
}

test "steel rings on him but in the open coat, a crack each time he loads, three and he is hot" {
    var mobs = angry();
    for (1..4) |cracks| {
        try t.expectEqual(entity_mob.Hit.clink, cut(&mobs));
        try t.expectEqual(rounds, try until(&mobs, .loads));
        try t.expect(cut(&mobs) != .clink);
        try t.expectEqual(cracks, mobs.shield[0].cracks);
        if (cracks < 3) try t.expectEqual(entity_mob.Hit.clink, cut(&mobs));
        while (does(&mobs, 0, .reels)) _ = turn_of(&mobs, 0);
        try t.expectEqual(rounds, lit(&mobs, 0));
    }
    try t.expectEqual(entity_mob.Hit.down, cut(&mobs));
}

test "his own shot come home costs him three; what is left he still shoots" {
    var mobs = angry();
    while (turn_of(&mobs, 0) != .lunge) {}
    jams(&mobs, 0, mobs.feet(0) + fixed.from_px(.{ 50, 0 }));
    try t.expectEqual(rounds - 1 - jam_rounds, lit(&mobs, 0));
    try t.expectEqual(rounds - 1 - jam_rounds, try until(&mobs, .loads));
}

test "between two pairs he goes round you and stays in his range" {
    var mobs = angry();
    const from = mobs.feet(0);
    _ = try until(&mobs, .paces);
    while (does(&mobs, 0, .paces)) _ = turn_of(&mobs, 0);
    try t.expect(@abs(mobs.feet(0)[1] - from[1]) > fixed.sub(20));
}
