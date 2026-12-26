//! the zombie cowboy's rules: his rope cut while it is taut, then his bike reached before he is

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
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
    .bleeds = .bone,
    .wreck_sound = .cowboy_death,
    .clink_sound = .cowboy_clinks,
    .hp = 120,
    .poise = 6,
    .senses = .{ .spot = fixed.sub(150), .give_up = fixed.sub(220) },
    .size = 32,
    .body = .{ 4, 0, 24, 30 },
    .base = .{ 6, 22, 20, 8 },
    .feet_dy = 14,
    .steep = 2,
    .attacks = &[_]mob_kind.Attack{ ram, noose },
    .death = 150,
    .run = fixed.sub(2.6),
    .own = true,
});

/// he rides you down
pub const ram: mob_kind.Attack = .{
    .reach = fixed.sub(120),
    .windup = 30,
    .lock = 20,
    .active = 58,
    .recover = 26,
    .speed = fixed.sub(3.8),
    .harm = 20,
    .parry = false,
};

/// he passes beside you and throws; its harm is the jerk at the end of the rope
pub const noose: mob_kind.Attack = .{
    .reach = fixed.sub(140),
    .windup = 30,
    .lock = 20,
    .active = 70,
    .recover = 26,
    .speed = fixed.sub(3.2),
    .harm = 18,
    .parry = false,
    .leaves = .slow,
    .thrown = true,
};
const ram_pick = 0;
const noose_pick = 1;

pub const Phase = enum(u8) {
    // his wide rounds; across the lane, engine and beams; down it
    rides,
    revs,
    rams,
    // beside you with the rope whirling, the loop in the air, about you, at the rope's end
    swings,
    flies,
    slack,
    taut,
    // his rope cut under his weight; brakes and turns
    reels,
    skids,
    // out of the saddle: in the air, on a knee, hand over hand; his bike is on him
    thrown,
    calls,
    crawls,
    met,
};

const ring = fixed.sub(104);
const ring_steer = 3;
const steers = 7;
const ring_more = fixed.sub(0.2);
// a lane is that long at least, else he has no run up
const lane_least = fixed.sub(64);
const lane_most = fixed.sub(150);
const lane_half = 8;
const whirl_seen = fixed.sub(44);
const beams_seen = fixed.sub(90);
// rounds before he may stop, by chance so many more; after too long he stops wherever he is
const rounds_least = 44;
const rounds_more = 40;
const rounds_most = 260;
const beside = fixed.sub(30);
const throws_at = fixed.sub(66);
pub const fly_ticks = 12;
const homes_until = 4;
/// ticks the rope hangs at most before he winds it in
pub const slack_ticks = 60;
// and at least: nobody is cut loose by a blow begun before
const slack_least = 22;
const rope_least = 64;
const rope_more = 33;
// ticks it is taut, by his cracks
const tows = [Shield.hot_at]u16{ 46, 40, 35 };
pub const tow_most = tows[0];
pub const jerk_ticks = 6;
const tow_speed = fixed.sub(1.3);
pub const reel_ticks = 40;
pub const thrown_ticks = 20;
const thrown_step = fixed.sub(0.9);
pub const call_ticks = 34;
/// the longest he crawls: past it the bike comes to him
const crawl_ticks = 300;
pub const hand_ticks = 9;
const crawl_step = fixed.sub(0.95);
const lurch_step = fixed.sub(9);
const mounts_at = fixed.sub(18);
/// the longest he waits in a move of his own
pub const longest = crawl_ticks;
// from his home so far he is back at it
const at_home = fixed.sub(24);

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    if (mobs.state[i] != .own) return .rides;
    return @fromBackingInt(mobs.own.of(i).phase);
}

/// the loop is about the player
pub fn ties(phase: Phase) bool {
    return phase == .slack or phase == .taut;
}

/// off his bike
pub fn grounded(phase: Phase) bool {
    return switch (phase) {
        .thrown, .calls, .crawls, .met => true,
        .rides, .revs, .rams, .swings, .flies, .slack, .taut, .reels, .skids => false,
    };
}

/// a blade was on the slack rope: it is wound about you, no blow parts it
pub fn tangled(mobs: *const Mobs, i: usize) bool {
    return mobs.own.of(i).level == 1;
}

/// how long his rope is, px
pub fn rope_px(mobs: *const Mobs, i: usize) i32 {
    return mobs.own.of(i).clock;
}

fn enter(mobs: *Mobs, i: usize, phase: Phase, ticks: u16) void {
    mobs.state[i] = .own;
    mobs.own.at(i).phase = @backingInt(phase);
    mobs.timer[i] = ticks;
}

// he bends his way after you until he is on you: who steps aside too early is ridden down
fn leans_after(turn: act.Turn) void {
    const mobs = turn.mobs;
    const i = turn.i;
    const ahead = fixed.dot(mobs.aim[i], turn.to) > 0;
    if (!ahead or turn.dist < committed) return;
    const want = fixed.scale(fixed.unit_or(turn.to, mobs.face[i]), fixed.len(mobs.aim[i]));
    mobs.aim[i] += @divTrunc(want - mobs.aim[i], @as(@Vector(2, i32), @splat(leans)));
}

const committed = fixed.sub(46);
const leans = 5;

fn sets_off(mobs: *Mobs, i: usize) void {
    enter(mobs, i, .rides, 0);
    const own = mobs.own.at(i);
    own.clock = 0;
    own.level = 0;
    if (own.count == 0) own.count = 1;
    mobs.poise[i] = row.poise;
    mobs.poise_rest[i] = 0;
    // back in the saddle one crack is mended
    if (mobs.shield[i].hot()) mobs.shield[i].cracks -= 1;
}

/// steel and horns take every blow but as he reels; one at him down in the grass has him haul
/// himself on; one while the rope is taut parts it
pub fn covered(mobs: *Mobs, i: usize) bool {
    switch (phase_of(mobs, i)) {
        .met => return false,
        .reels => return mobs.shield[i].hot(),
        .taut => _ = cut(mobs, i),
        .crawls => lurches(mobs, i),
        .rides, .revs, .rams, .swings, .flies, .slack, .skids, .thrown, .calls => {},
    }
    if (mobs.state[i] == .patrol) mobs.state[i] = .chase;
    return true;
}

/// a blade on the slack rope
pub fn tangle(mobs: *Mobs, i: usize) void {
    if (phase_of(mobs, i) == .slack) mobs.own.at(i).level = 1;
}

// `level` past a tangle: a blow is on its way to the rope
const reaches_from = 2;
const reaches_ticks = 14;

/// who strikes at him has the rope apart a moment after, whatever his arm; true: it parts
pub fn frays(mobs: *Mobs, i: usize, strikes: bool) bool {
    const own = mobs.own.at(i);
    if (tangled(mobs, i) or own.level == 0 and !strikes) return false;
    own.level = @max(reaches_from, own.level + 1);
    return own.level >= reaches_from + reaches_ticks and cut(mobs, i);
}

/// a blow on the taut rope: it parts, a crack; the third has him out of the saddle
pub fn cut(mobs: *Mobs, i: usize) bool {
    if (phase_of(mobs, i) != .taut or tangled(mobs, i)) return false;
    mobs.shield[i].crack();
    if (mobs.shield[i].hot()) {
        // the bike goes on the way he pulled, he over its tail
        mobs.own.at(i).place = mobs.feet(i);
        mobs.own.at(i).level = 0;
        enter(mobs, i, .thrown, thrown_ticks);
    } else enter(mobs, i, .reels, reel_ticks);
    return true;
}

/// the loop came down: about the player, or on the turf
pub fn lands(mobs: *Mobs, i: usize, caught: bool, tick: u32) void {
    if (!caught) return enter(mobs, i, .skids, noose.recover);
    enter(mobs, i, .slack, slack_ticks);
    const own = mobs.own.at(i);
    own.clock = @intCast(rope_least + Rng.mix(tick, @intCast(i)) % rope_more);
    own.level = 0;
}

/// how long the taut rope is his to pull on
pub fn tow_ticks(mobs: *const Mobs, i: usize) u16 {
    return tows[@min(mobs.shield[i].cracks, tows.len - 1)];
}

/// his bike is gone from the field: he is on it again
pub fn remounts(mobs: *Mobs, i: usize) void {
    sets_off(mobs, i);
}

fn goes_taut(mobs: *Mobs, i: usize) void {
    enter(mobs, i, .taut, tow_ticks(mobs, i));
}

/// he let go of the rope or lost whom it held
pub fn lets_go(mobs: *Mobs, i: usize) void {
    enter(mobs, i, .skids, noose.recover);
}

/// his bike rode over him: the next blow goes in
pub fn is_met(mobs: *Mobs, i: usize) void {
    enter(mobs, i, .met, 1);
}

/// a blow turned his bike on him: he gets on it no more
pub fn is_sent(mobs: *Mobs, i: usize) void {
    mobs.own.at(i).level = 1;
}

fn lurches(mobs: *Mobs, i: usize) void {
    mobs.aim[i] = fixed.scale(bike_way(mobs, i), lurch_step);
}

fn bike_way(mobs: *const Mobs, i: usize) @Vector(2, i32) {
    return fixed.unit_or(mobs.own.of(i).place - mobs.feet(i), .{ 0, 0 });
}

/// after his turn: he does nothing the plain way, he rides
pub fn acted(mobs: *Mobs, i: usize, _: ?entity_mob.Event) void {
    if (mobs.state[i] == .chase) sets_off(mobs, i);
}

/// his own state's tick
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const own = mobs.own.at(i);
    const done = mobs.timer[i] == 0;
    const phase = phase_of(mobs, i);
    switch (phase) {
        .rides => return rides(turn),
        .revs => {
            brakes(turn);
            if (mobs.timer[i] >= locks_at) {
                own.place = turn.to;
                mobs.face[i] = fixed.unit_or(own.place, mobs.face[i]);
            }
            if (!done) return null;
            const nooses = mobs.pick[i] == noose_pick;
            const attack = mobs.strike(i);
            const more = if (nooses) 0 else ram_more * @as(i32, mobs.shield[i].cracks);
            enter(mobs, i, if (nooses) .swings else .rams, attack.active);
            const way = if (nooses) lane_beside(own.place, own.count) else own.place;
            mobs.aim[i] = fixed.scale(fixed.unit_or(way, mobs.face[i]), attack.speed + more);
            own.place = mobs.feet(i);
            return .lunge;
        },
        .rams => {
            leans_after(turn);
            const blocked = !rolls(turn);
            if (blocked or done) enter(mobs, i, .skids, ram.recover);
        },
        .swings => {
            const blocked = !rolls(turn);
            const near = turn.dist < throws_at;
            if (near or blocked or done) {
                enter(mobs, i, .flies, fly_ticks);
                own.place = turn.target;
            }
        },
        .flies => {
            _ = rolls(turn);
            if (mobs.timer[i] >= homes_until) own.place = turn.target;
            // the play says whom it caught (lands): nobody did
            if (done) lets_go(mobs, i);
        },
        .slack => {
            const blocked = !rolls(turn);
            const hung = mobs.timer[i] + slack_least <= slack_ticks;
            const out = turn.dist >= rope_px(mobs, i) * fixed.one;
            const held = blocked and turn.dist > lane_least;
            if (!done and (!hung or !out and !held)) return null;
            own.clock = @max(own.clock, @as(u16, @intCast(@divTrunc(turn.dist, fixed.one))));
            goes_taut(mobs, i);
        },
        .taut => {
            // by jerks, a pull and a breath
            const pulls = mobs.timer[i] % jerk_ticks >= jerk_ticks / 2;
            const way = fixed.unit_or(-turn.to, mobs.face[i]);
            if (pulls) mobs.move(i, fixed.scale(way, 2 * tow_speed), turn.solid);
            mobs.aim[i] = fixed.scale(way, tow_speed);
            mobs.face[i] = way;
            if (done) lets_go(mobs, i);
        },
        .reels, .skids => {
            brakes(turn);
            if (done) sets_off(mobs, i);
        },
        .thrown => {
            const back = fixed.scale(fixed.unit_or(turn.to, .{ 0, 0 }), thrown_step);
            if (mobs.timer[i] > thrown_ticks - 14) mobs.move(i, back, turn.solid);
            if (done) enter(mobs, i, .calls, call_ticks);
        },
        .calls => {
            mobs.face[i] = sideways(own.place - mobs.feet(i));
            if (done) enter(mobs, i, .crawls, crawl_ticks);
        },
        .crawls => {
            const to = own.place - mobs.feet(i);
            // it comes at him: he sees it and lies there
            if (own.level == 1 and !done) return null;
            if (fixed.within(to, .{ 0, 0 }, mounts_at) or done) {
                sets_off(mobs, i);
                return null;
            }
            mobs.face[i] = sideways(to);
            const drags = mobs.timer[i] % hand_ticks < 5;
            const way = fixed.scale(fixed.unit(to), if (drags) crawl_step else 0);
            mobs.go_round(i, way + mobs.aim[i], to, turn.solid);
            mobs.aim[i] = .{ 0, 0 };
        },
        .met => if (done) enter(mobs, i, .calls, call_ticks),
    }
    return null;
}

/// ticks he stands across the lane before he comes: a crack more, less of them
pub fn told(mobs: *const Mobs, i: usize) u16 {
    return ram.windup - told_less * @as(u16, @min(mobs.shield[i].cracks, tows.len - 1));
}

// the lane is set so many ticks before
const locks_at = ram.windup - ram.lock;
pub const told_less = 4;
const ram_more = fixed.sub(0.3);

// down in the grass he is drawn from the side alone
fn sideways(to: @Vector(2, i32)) @Vector(2, i32) {
    return .{ if (to[0] < 0) -fixed.one else fixed.one, 0 };
}

// down the lane `to` he passes beside whom it ends at
fn lane_beside(to: @Vector(2, i32), side: i8) @Vector(2, i32) {
    const way = fixed.unit_or(to, .{ fixed.one, 0 });
    return to + fixed.scale(.{ -way[1], way[0] }, beside * @as(i32, side));
}

// a tick on his way; false: something solid holds him
fn rolls(turn: act.Turn) bool {
    const mobs = turn.mobs;
    const i = turn.i;
    const was = mobs.pos[i];
    mobs.move(i, mobs.aim[i], turn.solid);
    mobs.face[i] = fixed.unit_or(mobs.aim[i], mobs.face[i]);
    const went = fixed.len(mobs.pos[i] - was);
    return 2 * went >= fixed.len(mobs.aim[i]);
}

const brake_keep = 88;

fn brakes(turn: act.Turn) void {
    const mobs = turn.mobs;
    const i = turn.i;
    mobs.move(i, mobs.aim[i], turn.solid);
    mobs.aim[i] = fixed.hundredths(mobs.aim[i], brake_keep);
}

// round whom he is after in a wide ring, the other way round where it is blocked
fn rides(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const own = mobs.own.at(i);
    const lost = turn.dist > row.senses.give_up;
    own.clock +|= 1;
    if (lost and fixed.within(mobs.pos[i], mobs.home[i], at_home)) {
        mobs.state[i] = .patrol;
        own.clock = 0;
        return null;
    }
    const least = rounds_least + Rng.mix(own.rest, @intCast(i)) % rounds_more;
    const runs_up = turn.dist > lane_least and turn.dist < lane_most;
    // first he rides you down, twice once a rope is cut, by chance once more; then the rope
    const by_chance = @intFromBool(Rng.mix(turn.tick >> 9, @intCast(i)) % 3 == 0);
    const cut_once: u16 = @intFromBool(mobs.shield[i].cracks > 0);
    const rams_first = 1 + cut_once + by_chance;
    const nooses = own.rest >= rams_first;
    // his feet over yours at most: farther up the rope over his head is out of the picture
    const most_up = if (nooses) whirl_seen else beams_seen;
    const seen = turn.to[1] <= most_up and turn.dist < lane_most;
    const ready = own.clock >= least and runs_up and lane_clear(turn);
    if (!lost and seen and (ready or own.clock >= rounds_most)) {
        own.rest = if (nooses) 0 else own.rest + 1;
        mobs.pick[i] = if (nooses) noose_pick else ram_pick;
        enter(mobs, i, .revs, told(mobs, i));
        own.place = turn.to;
        own.clock = 0;
        own.level = 0;
        return .windup;
    }
    const side: i32 = own.count;
    const heading = if (lost) fixed.unit_or(mobs.home[i] - mobs.pos[i], mobs.face[i]) else blk: {
        // wider across than up and down, as the picture is
        const away = fixed.unit_or(-tall(turn.to), .{ fixed.one, 0 });
        const off = @min(ring, @max(-ring, fixed.len(tall(turn.to)) - ring));
        const round = @Vector(2, i32){ -away[1], away[0] } * @as(@Vector(2, i32), @splat(side));
        const back = fixed.scale(away, -ring_steer * @divTrunc(off * fixed.one, ring));
        const way = round + back;
        break :blk fixed.unit_or(.{ way[0], fixed.hundredths(way, flat_percent)[1] }, round);
    };
    const speed = row.run + ring_more * @as(i32, mobs.shield[i].cracks);
    const want = fixed.scale(heading, speed);
    mobs.aim[i] += @divTrunc(want - mobs.aim[i], @as(@Vector(2, i32), @splat(steers)));
    if (!rolls(turn) and own.clock % 24 == 0) own.count = -own.count;
    return null;
}

const flat_percent = 60;

fn tall(to: @Vector(2, i32)) @Vector(2, i32) {
    return .{ to[0], fixed.hundredths(to, 10_000 / flat_percent)[1] };
}

// nothing solid stands from him to whom he is after, as wide as his wheels
fn lane_clear(turn: act.Turn) bool {
    const from = turn.mid;
    const way = fixed.unit_or(turn.to, .{ fixed.one, 0 });
    const across = fixed.scale(.{ -way[1], way[0] }, lane_half * fixed.one);
    const Sight = world_grid.Sight;
    for ([_]@Vector(2, i32){ across, -across }) |off| {
        const to = fixed.px(turn.target + off);
        if (!Sight.clear(turn.solid, fixed.px(from + off), to)) return false;
    }
    return true;
}

pub const sound = cue.voiced;

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;
const t = std.testing;

fn turn_of(mobs: *Mobs, off: [2]i32, tick: u32) ?entity_mob.Event {
    const at = fixed.from_px(.{ home[0] + 16 + off[0], home[1] + 26 + off[1] });
    return mobs.update(0, at, tick, &open_ground, &open_ground);
}

fn awake(cracks: usize) Mobs {
    var mobs = Mobs.init(&.{home}, &.{.cowboy});
    for (0..cracks) |_| mobs.shield[0].crack();
    mobs.state[0] = .chase;
    _ = turn_of(&mobs, .{ 100, 0 }, 0);
    return mobs;
}

fn until(mobs: *Mobs, phase: Phase, off: [2]i32) !void {
    for (0..4000) |tick| {
        if (phase_of(mobs, 0) == phase) return;
        _ = turn_of(mobs, off, @intCast(tick));
    }
    return error.NeverComes;
}

test "in the saddle no blow goes in; he rides you down first, then comes the rope" {
    var mobs = awake(0);
    for ([_]Phase{ .rides, .revs, .rams, .skids, .rides, .revs, .swings, .flies }) |phase| {
        try until(&mobs, phase, .{ 100, 0 });
        try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, mobs.feet(0), 200, 9));
        try t.expectEqual(phase, phase_of(&mobs, 0));
    }
    try t.expectEqual(0, mobs.shield[0].cracks);
}

test "he stops only where his rope is in the picture, told long enough to roll, on either side" {
    for ([_]usize{ 0, 1, 2 }) |cracks| {
        var mobs = awake(cracks);
        var passes: usize = 0;
        for (1..4000) |tick| {
            if (turn_of(&mobs, .{ 0, 0 }, @intCast(tick)) != .windup) continue;
            const off = fixed.px(mobs.feet(0)) - [2]i32{ home[0] + 16, home[1] + 26 };
            const most: i32 = if (mobs.strike(0).thrown) -44 else -90;
            try t.expect(off[1] >= most);
            try t.expect(mobs.timer[0] >= 20);
            passes += 1;
        }
        try t.expect(passes > 9);
    }
}

test "the rope: slack nothing cuts it, tangled neither; taut any blow parts it, a crack" {
    for ([_]bool{ false, true }) |tangles| {
        var mobs = awake(0);
        lands(&mobs, 0, true, 1);
        try t.expect(!cut(&mobs, 0));
        if (tangles) tangle(&mobs, 0);
        var hung: usize = 0;
        while (phase_of(&mobs, 0) == .slack) : (hung += 1) _ = turn_of(&mobs, .{ 100, 0 }, 1);
        try t.expect(hung >= slack_least and hung <= slack_ticks);
        try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, mobs.feet(0), 10, 0));
        try t.expectEqual(@as(u2, @intFromBool(!tangles)), mobs.shield[0].cracks);
        try t.expectEqual(if (tangles) Phase.taut else Phase.reels, phase_of(&mobs, 0));
        const went_in = mobs.hit(0, mobs.feet(0), 10, 0) != .clink;
        try t.expectEqual(!tangles, went_in);
    }
}

test "the third cut has him off: no blow ends him, his bike does; there first he rides again" {
    for ([_]bool{ false, true }) |bike_first| {
        var mobs = awake(2);
        lands(&mobs, 0, true, 1);
        goes_taut(&mobs, 0);
        try t.expect(cut(&mobs, 0) and mobs.shield[0].hot());
        mobs.own.at(0).place = mobs.feet(0) + fixed.from_px(.{ 60, 0 });
        try until(&mobs, .crawls, .{ -90, 0 });
        const far = fixed.distance(mobs.own.of(0).place, mobs.feet(0));
        try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, mobs.feet(0), 200, 9));
        _ = turn_of(&mobs, .{ -90, 0 }, 1);
        const left = fixed.distance(mobs.own.of(0).place, mobs.feet(0));
        try t.expect(far - left > lurch_step / 2);
        if (bike_first) {
            is_met(&mobs, 0);
            try t.expectEqual(entity_mob.Hit.down, mobs.hit(0, mobs.feet(0), 1, 0));
            continue;
        }
        try until(&mobs, .rides, .{ -90, 0 });
        try t.expectEqual(Shield.hot_at - 1, mobs.shield[0].cracks);
    }
}

test "walled in on all sides he neither leaves nor hangs for good in a phase" {
    var solid: world_grid.Tiles.Solid = .empty;
    const tile = [2]i32{ home[0] / Mobs.tile_px, home[1] / Mobs.tile_px };
    for (0..9) |k| {
        const d: i32 = @as(i32, @intCast(k)) - 4;
        for ([_][2]i32{ .{ d, -4 }, .{ d, 4 }, .{ -4, d }, .{ 4, d } }) |off|
            solid.set(Mobs.tile_index(.{ tile[0] + off[0], tile[1] + off[1] }));
    }
    var mobs = awake(0);
    var seen: std.EnumSet(Phase) = .empty;
    for (1..4000) |tick| {
        _ = mobs.update(0, fixed.from_px(.{ home[0], home[1] }), @intCast(tick), &solid, &solid);
        seen.insert(phase_of(&mobs, 0));
        try t.expect(fixed.within(mobs.pos[0], mobs.home[0], fixed.sub(90)));
    }
    try t.expect(seen.contains(.rams) and seen.contains(.swings));
}
