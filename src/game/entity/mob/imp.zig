//! the imps' rules: one fire and one shield for a pack; only who holds the fire can be hurt

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
const game_fight_status = @import("../../fight/status.zig");
const world_grid = @import("../../world/grid.zig");
const Mobs = @import("../Mobs.zig");
const act = @import("act.zig");
const cue = @import("cue.zig");
const recipe = @import("recipe");
const mob_kind = @import("kind.zig");
const entity_mob = @import("../mob.zig");

pub const row = mob_kind.kind_row(.{
    .shies_light = false,
    .sound_falls_off = true,
    .resist = game_fight_status.resist(.{ .burn = .armed }),
    .bleeds = .blood,
    .wreck_sound = .imp_death,
    .clink_sound = .imp_slips,
    .hp = 60,
    .poise = 4,
    .senses = .{ .spot = fixed.sub(140), .give_up = fixed.sub(200) },
    .size = 32,
    .body = .{ 7, 8, 18, 22 },
    .base = .{ 9, 24, 14, 6 },
    .feet_dy = 10,
    .attacks = &[_]mob_kind.Attack{throw},
    .death = 90,
    .run = fixed.sub(0.8),
    .own = true,
});

/// the fire, to where the player stands as it leaves his hands
pub const throw: mob_kind.Attack = .{
    .reach = fixed.sub(130),
    .windup = 28,
    .lock = 28,
    .active = 6,
    .recover = 32,
    .speed = fixed.sub(0.3),
    .harm = 20,
    .parry = false,
    .thrown = true,
    .spends = true,
};

/// what his row's phase says: empty hands and hopping to his place, the fire over his head, about
/// to toss it, open hands for it, laughing at a blow, burnt and out, making a new one, batting
/// his own back
pub const Phase = enum(u8) { hops, holds, passes, waits, taunts, burnt, lights, bats };

pub const hold_ticks = 28;
const hot_hold_ticks = 20;
/// one nearer than shy_within makes him toss it on after so long
const hurried_ticks = 8;
/// he is told so long before the fire leaves his hands, then stands so long
const pass_told = 12;
pub const pass_after = 9;
/// longer than any flight: hands that stay empty go down again
const wait_ticks = 60;
const taunt_ticks = 44;
/// thrown on his seat, then he sits; the last one gets up again after the rest
pub const seat_ticks = 9;
pub const burnt_ticks = seat_ticks + 90;
pub const light_ticks = 40;
const bat_ticks = 10;
/// the longest he waits in a move of his own
pub const longest = burnt_ticks;

/// he stands so long, a crack takes some off, then he is in the air
const stand_ticks = 9;
const quicker = 2;
pub const leap_ticks = 8;
const leap_speed = fixed.sub(2);
// he has got there within so much
const there = fixed.sub(5);
const seat_speed = fixed.sub(1.8);
// with the fire one nearer than this hurries him, from the first crack on he keeps off too
const shy_within = fixed.sub(60);
const shy_speed = fixed.sub(0.8);
const shy_more = fixed.sub(0.3);
/// he stays after one so long once that one is out of reach
const calm_ticks = 60;

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @fromBackingInt(mobs.own.of(i).phase);
}

/// he is in his move of `phase`
pub fn does(mobs: *const Mobs, i: usize, phase: Phase) bool {
    return mobs.state[i] == .own and phase_of(mobs, i) == phase;
}

pub fn holds_fire(mobs: *const Mobs, i: usize) bool {
    return mobs.own.of(i).count > 0;
}

/// burnt he is out, whatever else is done to him
pub fn burnt(mobs: *const Mobs, i: usize) bool {
    return phase_of(mobs, i) == .burnt;
}

/// it went off in his hands since his last turn: its coal is still to fall
pub fn just_burnt(mobs: *const Mobs, i: usize) bool {
    return does(mobs, i, .burnt) and mobs.timer[i] == burnt_ticks;
}

pub fn stands(mobs: *const Mobs, i: usize) bool {
    return mobs.alive(i) and !mobs.asleep(i) and !burnt(mobs, i);
}

/// his hands are empty and he looks for the fire
pub fn can_catch(mobs: *const Mobs, i: usize) bool {
    if (!stands(mobs, i) or holds_fire(mobs, i)) return false;
    return mobs.state[i] == .patrol or does(mobs, i, .hops);
}

/// the tick the fire leaves his hands for a mate
pub fn lets_go(mobs: *const Mobs, i: usize) bool {
    return does(mobs, i, .passes) and mobs.timer[i] == pass_after;
}

/// he has just turned to a mate to toss it over
pub fn starts_pass(mobs: *const Mobs, i: usize) bool {
    return does(mobs, i, .passes) and mobs.timer[i] == pass_told + pass_after;
}

fn go(mobs: *Mobs, i: usize, phase: Phase, ticks: u16) void {
    mobs.own.at(i).phase = @backingInt(phase);
    mobs.state[i] = .own;
    mobs.timer[i] = ticks;
    mobs.aim[i] = .{ 0, 0 };
}

fn hold_of(mobs: *const Mobs, i: usize) u16 {
    return if (mobs.shield[i].hot()) hot_hold_ticks else hold_ticks;
}

fn holds(mobs: *Mobs, i: usize) void {
    go(mobs, i, .holds, hold_of(mobs, i));
}

/// he has a fire over his head, passed on `passes` times before it is thrown
pub fn takes(mobs: *Mobs, i: usize, passes: u16) void {
    mobs.own.at(i).count = 1;
    mobs.own.at(i).rest = passes;
    holds(mobs, i);
}

/// a new fire goes round once or twice
pub fn passes_for(tick: u32, i: usize) u16 {
    return @intCast(1 + Rng.mix(tick, @intCast(i)) % 2);
}

/// rooted, open hands: it comes to him
pub fn waits(mobs: *Mobs, i: usize) void {
    go(mobs, i, .waits, wait_ticks);
}

/// no fire is left anywhere: he makes one
pub fn lights(mobs: *Mobs, i: usize) void {
    go(mobs, i, .lights, light_ticks);
}

/// his own fire came back and he sends it off again
pub fn bats(mobs: *Mobs, i: usize) void {
    go(mobs, i, .bats, bat_ticks);
}

/// the fire goes off in his hands: he is out, and the crack runs to the whole pack
pub fn bursts(mobs: *Mobs, i: usize, from: @Vector(2, i32)) void {
    for (0..mobs.n) |j| {
        if (!mobs.same_pack(i, j) or !mobs.alive(j)) continue;
        mobs.shield[j].crack();
        // only the last one burnt gets up again
        if (burnt(mobs, j)) mobs.own.at(j).rest = 0;
    }
    go(mobs, i, .burnt, burnt_ticks);
    mobs.own.at(i).count = 0;
    mobs.own.at(i).rest = 1;
    mobs.aim[i] = fixed.scale(fixed.unit(mobs.feet(i) - from), seat_speed);
}

/// empty hands feel nothing: he laughs, and catches nothing meanwhile
pub fn turns_aside(mobs: *Mobs, i: usize, _: bool) bool {
    if (holds_fire(mobs, i)) return false;
    if (can_catch(mobs, i) or mobs.state[i] == .alert) {
        go(mobs, i, .taunts, taunt_ticks);
        mobs.own.at(i).clock = calm_ticks;
        hurries(mobs, i);
    }
    return true;
}

// a blow on the wrong one: whoever has the fire throws it now
fn hurries(mobs: *Mobs, i: usize) void {
    for (0..mobs.n) |j| {
        if (!mobs.same_pack(i, j) or !does(mobs, j, .holds)) continue;
        mobs.own.at(j).rest = 0;
        mobs.timer[j] = 0;
    }
}

/// a blow on the one with the fire
pub fn struck(mobs: *Mobs, i: usize, from: @Vector(2, i32)) void {
    bursts(mobs, i, from);
}

/// after his turn: a thrown fire is gone from him, the plain chase is his own moves
pub fn acted(mobs: *Mobs, i: usize, event: ?entity_mob.Event) void {
    if (event == .lunge) mobs.own.at(i).count = 0;
    if (mobs.state[i] != .chase) return;
    if (burnt(mobs, i)) return go(mobs, i, .burnt, burnt_ticks - seat_ticks);
    mobs.own.at(i).clock = calm_ticks;
    if (holds_fire(mobs, i)) holds(mobs, i) else go(mobs, i, .hops, 0);
}

/// his own state's tick; his row's place is where he hops to
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const own = mobs.own.at(i);
    own.clock = if (turn.dist < row.senses.give_up) calm_ticks else own.clock -| 1;
    const phase = phase_of(mobs, i);
    if (phase != .burnt) mobs.face[i] = fixed.unit_or(turn.to, mobs.face[i]);
    switch (phase) {
        .hops => hop(turn),
        .holds => return hold(turn),
        .passes => {
            if (mobs.timer[i] == pass_after) own.count = 0;
            if (mobs.timer[i] == 0) go(mobs, i, .hops, 0);
        },
        .waits, .taunts, .bats => if (mobs.timer[i] == 0) go(mobs, i, .hops, 0),
        .burnt => sit(turn),
        .lights => if (mobs.timer[i] == 0) takes(mobs, i, passes_for(turn.tick, i)),
    }
    return null;
}

/// a foot of his has just come down
pub fn landed(mobs: *const Mobs, i: usize) bool {
    return does(mobs, i, .hops) and mobs.timer[i] == hop_round(mobs, i);
}

fn hop_round(mobs: *const Mobs, i: usize) u16 {
    return leap_ticks + stand_ticks - quicker * @as(u16, mobs.shield[i].cracks);
}

fn hop(turn: act.Turn) void {
    const mobs = turn.mobs;
    const i = turn.i;
    if (mobs.timer[i] == 0) {
        if (mobs.own.of(i).clock == 0) {
            mobs.state[i] = .patrol;
            return;
        }
        mobs.timer[i] = hop_round(mobs, i);
        return;
    }
    if (mobs.timer[i] >= leap_ticks) return;
    const to = mobs.own.of(i).place - mobs.feet(i);
    if (fixed.within(to, .{ 0, 0 }, there)) return;
    mobs.go_round(i, fixed.scale(fixed.unit(to), leap_speed), to, turn.solid);
}

fn hold(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    if (mobs.own.of(i).clock == 0) {
        mobs.state[i] = .patrol;
        return null;
    }
    const cracks: i32 = mobs.shield[i].cracks;
    const back = fixed.unit(-turn.to);
    if (cracks > 0 and turn.dist < shy_within)
        mobs.move(i, fixed.scale(back, shy_speed + cracks * shy_more), turn.solid);
    const held_long = mobs.timer[i] + hurried_ticks <= hold_of(mobs, i);
    const hurried = turn.dist < shy_within and held_long;
    if (mobs.timer[i] > 0 and !(hurried and mobs.own.of(i).rest > 0)) return null;
    if (mobs.own.of(i).rest > 0) if (mate(mobs, i, turn.target)) |j| {
        passes_to(mobs, i, j);
        return null;
    };
    if (mobs.timer[i] > 0) return null;
    if (turn.dist < throw.reach) return mobs.wind_up(row, i, 0, turn.to);
    mobs.go_round(i, fixed.scale(fixed.unit(turn.to), row.run), turn.to, turn.solid);
    return null;
}

/// he turns to a mate and tosses it over
pub fn passes_to(mobs: *Mobs, i: usize, j: usize) void {
    go(mobs, i, .passes, pass_told + pass_after);
    waits(mobs, j);
}

/// the one of his pack to toss it to: who can catch, farthest from `from`
pub fn mate(mobs: *const Mobs, i: usize, from: @Vector(2, i32)) ?usize {
    var best: ?usize = null;
    var farthest: i64 = -1;
    for (0..mobs.n) |j| {
        if (j == i or !mobs.same_pack(i, j) or !can_catch(mobs, j)) continue;
        const squared = fixed.squared(mobs.feet(j) - from);
        if (squared <= farthest) continue;
        farthest = squared;
        best = j;
    }
    return best;
}

fn sit(turn: act.Turn) void {
    const mobs = turn.mobs;
    const i = turn.i;
    if (mobs.timer[i] >= burnt_ticks - seat_ticks) mobs.move(i, mobs.aim[i], turn.solid);
    if (mobs.timer[i] > 0 or mobs.own.of(i).rest == 0) return;
    for (0..mobs.n) |j| if (mobs.same_pack(i, j) and stands(mobs, j)) return;
    lights(mobs, i);
}

pub const sound = cue.voiced;

/// they end as one: the first to go says it for all; one the flood took has said nothing
pub fn last_word(mobs: *const Mobs, i: usize) ?recipe.Id {
    for (0..mobs.n) |j| {
        const burns = !mobs.alive(j) and mobs.timer[j] > 0;
        if (j != i and mobs.same_pack(i, j) and burns) return null;
    }
    return row.wreck_sound;
}

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;
const t = std.testing;

// three of them awake, the first with the fire
fn pack() Mobs {
    var mobs = Mobs.init(
        &.{ home, .{ home[0] + 60, home[1] }, .{ home[0] + 30, home[1] + 50 } },
        &.{ .imp, .imp, .imp },
    );
    for (0..mobs.n) |i| {
        mobs.state[i] = .chase;
        mobs.own.at(i).place = mobs.feet(i);
        acted(&mobs, i, null);
    }
    takes(&mobs, 0, 1);
    return mobs;
}

fn turns(mobs: *Mobs, i: usize, tick: usize) ?entity_mob.Event {
    const at = mobs.feet(0) + fixed.from_px(.{ -70, 0 });
    return mobs.update(i, at, @intCast(tick), &open_ground, &open_ground);
}

test "empty hands turn every blow aside and he laughs; the holder is burnt and all three crack" {
    var mobs = pack();
    for ([_]usize{ 1, 2 }) |i| {
        try t.expectEqual(entity_mob.Hit.clink, mobs.hit(i, mobs.feet(0), 50, 9));
        try t.expect(does(&mobs, i, .taunts));
    }
    for (mobs.shield[0..3]) |shield| try t.expectEqual(0, shield.cracks);
    try t.expect(mobs.hit(0, mobs.feet(1), 50, 9) != .clink);
    try t.expect(burnt(&mobs, 0) and !holds_fire(&mobs, 0));
    for (mobs.shield[0..3]) |shield| try t.expectEqual(1, shield.cracks);
    // out he is no more to be cracked than his mates
    try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, mobs.feet(1), 50, 9));
}

test "he tosses it to a mate who waits for it; with nobody to catch he throws it" {
    var mobs = pack();
    var tossed = false;
    for (0..hold_ticks + pass_told) |tick| {
        for (0..3) |i| try t.expect(turns(&mobs, i, tick) != .windup);
        tossed = tossed or lets_go(&mobs, 0);
    }
    try t.expect(tossed and !holds_fire(&mobs, 0));
    try t.expect(does(&mobs, 1, .waits) != does(&mobs, 2, .waits));

    mobs = pack();
    for (1..3) |i| _ = mobs.hit(i, mobs.feet(0), 1, 0);
    var event: ?entity_mob.Event = null;
    for (0..hold_ticks + throw.windup + 2) |tick| {
        event = turns(&mobs, 0, tick);
        if (event == .lunge) break;
    }
    try t.expectEqual(.lunge, event);
    try t.expect(!holds_fire(&mobs, 0));
}

test "one who comes near makes him toss it on; a blow on empty hands brings it at once" {
    var mobs = pack();
    const near = mobs.feet(0) + fixed.from_px(.{ -30, 0 });
    for (0..hurried_ticks + 1) |tick|
        _ = mobs.update(0, near, @intCast(tick), &open_ground, &open_ground);
    try t.expect(does(&mobs, 0, .passes));

    mobs = pack();
    _ = mobs.hit(1, mobs.feet(0), 1, 0);
    try t.expectEqual(.windup, turns(&mobs, 0, 0));
}

test "a lone one lights a fire, throws it, is burnt and gets up, until any blow ends him" {
    var mobs = Mobs.init(&.{home}, &.{.imp});
    mobs.state[0] = .chase;
    _ = turns(&mobs, 0, 0);
    for (1..4) |cracks| {
        lights(&mobs, 0);
        for (0..light_ticks) |tick| _ = turns(&mobs, 0, tick);
        try t.expect(does(&mobs, 0, .holds));
        try t.expect(mobs.hit(0, mobs.feet(0), 1, 0) != .down);
        try t.expectEqual(cracks, mobs.shield[0].cracks);
        for (0..burnt_ticks) |tick| {
            try t.expect(burnt(&mobs, 0));
            _ = turns(&mobs, 0, tick);
        }
        try t.expect(does(&mobs, 0, .lights));
    }
    try t.expectEqual(entity_mob.Hit.down, mobs.hit(0, mobs.feet(0), 1, 0));
}
