//! the mecha's rules: blades raised fall last first, each answered heats him, white his back opens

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
    .bleeds = .oil,
    .wreck_sound = .mecha_death,
    .clink_sound = .mecha_clinks,
    .hp = 160,
    .poise = 4,
    .senses = .{ .spot = fixed.sub(140), .give_up = fixed.sub(200) },
    .size = 32,
    .body = .{ 5, 2, 22, 28 },
    .base = .{ 6, 22, 20, 8 },
    .feet_dy = 14,
    .steep = 2,
    .attacks = &[_]mob_kind.Attack{ cut, dash },
    .death = 170,
    .run = fixed.sub(0.9),
    .own = true,
});

/// one blade of a string; how long it waits is `falls_after`
pub const cut: mob_kind.Attack = .{
    .reach = fixed.sub(58),
    .windup = quick.fall,
    .lock = quick.fall - sure_ticks,
    .active = 6,
    .recover = 36,
    .speed = fixed.sub(2.4),
    .harm = 26,
    .claw = fixed.sub(46),
};
/// low, then through you
pub const dash: mob_kind.Attack = .{
    .reach = fixed.sub(120),
    .from = fixed.sub(70),
    .rest = 240,
    .windup = 24,
    .lock = 18,
    .active = 12,
    .recover = 30,
    .speed = fixed.sub(11),
    .harm = 30,
    .claw = fixed.sub(8),
    .parry = false,
};
pub const dash_pick = 1;

// ticks a blade takes to rise and, its turn come, to fall: slow up is late down
const Pace = struct { rise: u16, fall: u16 };
const quick: Pace = .{ .rise = 9, .fall = 14 };
const late: Pace = .{ .rise = 18, .fall = 26 };
// the aim is on whom he is after until so many ticks before a cut
const sure_ticks = 5;
// an answered cut throws him back a little: the next falls so much later; one that went through
// thin air carries him further, a roll is longer than a parry
const thrown_ticks = 6;
const slipped_ticks = 14;
const follows = fixed.sub(1.1);
const follows_from = fixed.sub(34);

pub const most_blades = 4;
/// a string: its blades as they rise, true the late ones
const strings = [_][]const bool{
    &.{false},
    &.{ false, true },
    &.{ false, true, false },
    &.{ true, false },
    // from half his health on
    &.{ false, false, true, false },
    &.{ true, false, false, true },
    &.{ false, true, false, false },
    &.{ true, true, false, false },
};
const turns = strings.len / 2;

pub const Phase = enum(u8) { stalks, raises, falls, answers, crossed, vents, dashes };

const crossed_ticks = 45;
pub const vent_ticks = 110;
const shut_ticks = 24;
/// the longest he waits in a move of his own
pub const longest = vent_ticks;

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @fromBackingInt(mobs.own.of(i).phase);
}

/// blades in the air
pub fn up(mobs: *const Mobs, i: usize) u8 {
    return @intCast(@mod(mobs.own.of(i).count, most_blades + 1));
}

/// which of the strings is under way or comes next
fn string_of(mobs: *const Mobs, i: usize) u8 {
    return @intCast(@divFloor(mobs.own.of(i).count, most_blades + 1));
}

fn set(mobs: *Mobs, i: usize, string: usize, blades: usize) void {
    mobs.own.at(i).count = @intCast(string * (most_blades + 1) + blades);
}

/// steps of heat on him: tail and knees red, orange, white
pub fn heat(mobs: *const Mobs, i: usize) u2 {
    return mobs.shield[i].cracks;
}

fn pace(mobs: *const Mobs, i: usize) Pace {
    return if (is_late(mobs, i)) late else quick;
}

/// the blade that rose last falls late, as slow as it rose
pub fn is_late(mobs: *const Mobs, i: usize) bool {
    return late_at(mobs, i, up(mobs, i));
}

/// blade `blade` of those that are up (1 the first) is a late one
pub fn late_at(mobs: *const Mobs, i: usize, blade: usize) bool {
    const string = strings[string_of(mobs, i)];
    return blade > 0 and blade <= string.len and phase_of(mobs, i) != .answers and
        string[blade - 1];
}

/// ticks since the blade under way began to rise or to wait
pub fn since(mobs: *const Mobs, i: usize) u16 {
    const whole = switch (phase_of(mobs, i)) {
        .raises => pace(mobs, i).rise,
        .falls => pace(mobs, i).fall,
        .answers => quick.fall,
        .crossed => crossed_ticks,
        .vents => vent_ticks,
        .stalks, .dashes => 0,
    };
    return whole -| mobs.timer[i];
}

/// ticks an answered cut still throws him back, before the next blade's own wait begins
pub fn thrown(mobs: *const Mobs, i: usize) u16 {
    return if (phase_of(mobs, i) == .falls) mobs.timer[i] -| pace(mobs, i).fall else 0;
}

fn go(mobs: *Mobs, i: usize, phase: Phase, ticks: u16) void {
    mobs.own.at(i).phase = @backingInt(phase);
    mobs.state[i] = .own;
    mobs.timer[i] = ticks;
    mobs.aim[i] = .{ 0, 0 };
}

fn raise(mobs: *Mobs, i: usize) entity_mob.Event {
    const low = mobs.hp[i] * 2 <= row.hp;
    const string = string_of(mobs, i) % turns + if (low) @as(usize, turns) else 0;
    set(mobs, i, string, 1);
    go(mobs, i, .raises, 0);
    mobs.timer[i] = pace(mobs, i).rise;
    return .windup;
}

/// the blow is steel on steel: he has blades up, is on his way, or shows his plates; into the
/// crossed blades it is answered
pub fn plated(mobs: *Mobs, i: usize, behind: bool) bool {
    switch (phase_of(mobs, i)) {
        // white hot he is steel but for his back
        .stalks => return mobs.shield[i].hot(),
        .vents => return !behind,
        .raises, .falls, .answers, .dashes => return true,
        .crossed => {
            set(mobs, i, string_of(mobs, i), 2);
            go(mobs, i, .answers, quick.fall);
            return true;
        },
    }
}

/// it went in: he will not have the next, his blades are crossed at once
pub fn struck(mobs: *Mobs, i: usize, _: @Vector(2, i32)) void {
    if (phase_of(mobs, i) != .stalks) return;
    const state = mobs.state[i];
    const walks = state == .patrol or state == .alert or state == .chase;
    const free = walks or state == .windup or state == .recover;
    if (free) go(mobs, i, .crossed, crossed_ticks);
}

/// a cut of his met steel: a step hotter, thrown back
pub fn met_parry(mobs: *Mobs, i: usize, _: @Vector(2, i32)) void {
    hotter(mobs, i);
    fell(mobs, i, thrown_ticks);
}

/// it went through somebody who was not there any more: as good as a parry
pub fn met_air(mobs: *Mobs, i: usize) void {
    hotter(mobs, i);
    fell(mobs, i, slipped_ticks);
}

fn hotter(mobs: *Mobs, i: usize) void {
    mobs.shield[i].crack();
    mobs.own.at(i).level = mobs.shield[i].cracks;
}

/// how hot the last met cut had him, 1 to 3: after the last of a string he is a step off it at once
pub fn met_heat(mobs: *const Mobs, i: usize) usize {
    return @max(1, mobs.own.of(i).level);
}

fn cools(mobs: *Mobs, i: usize) void {
    mobs.shield[i].cracks -|= 1;
}

// one blade is down: the next, or the string is over
fn fell(mobs: *Mobs, i: usize, more: u16) void {
    const answers = phase_of(mobs, i) == .answers;
    const blades = up(mobs, i) -| 1;
    const string = string_of(mobs, i);
    if (blades > 0 and !answers) {
        set(mobs, i, string, blades);
        go(mobs, i, .falls, 0);
        mobs.timer[i] = pace(mobs, i).fall + more;
        return;
    }
    over(mobs, i, if (answers) string else (string + 1) % turns);
    if (mobs.shield[i].hot()) return go(mobs, i, .vents, vent_ticks);
    cools(mobs, i);
    mobs.state[i] = .recover;
    mobs.timer[i] = cut.recover;
}

fn over(mobs: *Mobs, i: usize, string: usize) void {
    set(mobs, i, string, 0);
    mobs.own.at(i).phase = @backingInt(Phase.stalks);
}

/// his string is over since the tick before, its last cut met or not: he cools
pub fn just_over(mobs: *const Mobs, i: usize) bool {
    return mobs.state[i] == .recover and mobs.pick[i] != dash_pick and
        phase_of(mobs, i) == .stalks and mobs.timer[i] == cut.recover - 1;
}

/// his foot came down out of the dash the tick before
pub fn just_stood(mobs: *const Mobs, i: usize) bool {
    return mobs.state[i] == .recover and mobs.pick[i] == dash_pick and
        phase_of(mobs, i) == .stalks and mobs.timer[i] == dash.recover - 1;
}

/// after his turn: the string begins, what its cut met, the dash goes on through whom it struck
pub fn acted(mobs: *Mobs, i: usize, event: ?entity_mob.Event) void {
    if (!mobs.alive(i)) return;
    const own = mobs.own.at(i);
    if (mobs.state[i] == .patrol and heat(mobs, i) > 0) mobs.shield[i].cracks = 0;
    if (event == .windup and mobs.state[i] == .windup and mobs.pick[i] == 0) {
        const crosses = string_of(mobs, i) % 2 == 1;
        if (crosses) go(mobs, i, .crossed, crossed_ticks) else _ = raise(mobs, i);
        return;
    }
    if (event == .lunge and mobs.pick[i] == dash_pick) {
        own.phase = @backingInt(Phase.dashes);
        own.clock = dash.active;
        return;
    }
    switch (phase_of(mobs, i)) {
        .raises, .crossed, .vents => {},
        // white hot and torn out of his string: he opens all the same
        .stalks => if (mobs.shield[i].hot()) {
            const free = mobs.state[i] == .chase or mobs.state[i] == .recover;
            if (free) go(mobs, i, .vents, vent_ticks);
        },
        .dashes => {
            own.clock -|= 1;
            if (mobs.lunging(i)) return;
            const through = mobs.state[i] == .recover and own.clock > 0 and
                mobs.timer[i] == dash.recover - 1;
            if (through) {
                mobs.state[i] = .lunge;
                mobs.timer[i] = own.clock;
                mobs.aim[i] = mobs.face[i];
                return;
            }
            own.clock = 0;
            own.phase = @backingInt(Phase.stalks);
        },
        .falls, .answers => {
            if (mobs.state[i] == .own or mobs.lunging(i)) return;
            // jammed or knocked out of it: the string is gone
            const whole = mobs.state[i] == .recover and mobs.timer[i] <= cut.recover;
            if (!whole) return over(mobs, i, string_of(mobs, i));
            // one that struck home ended before its own last tick (Mobs.landed)
            if (mobs.timer[i] < cut.recover) cools(mobs, i);
            fell(mobs, i, 0);
        },
    }
}

/// his own state's tick; .windup: a blade rises, .lunge: one falls, .vent: he shuts again
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const left = mobs.timer[i];
    const phase = phase_of(mobs, i);
    if (phase != .vents and left > sure_ticks) mobs.face[i] = fixed.unit_or(turn.to, mobs.face[i]);
    switch (phase) {
        // knocked out of nothing: he goes on
        .stalks, .dashes => mobs.state[i] = .chase,
        .raises => if (left == 0) {
            const blades = up(mobs, i);
            const string = string_of(mobs, i);
            if (blades < strings[string].len) {
                set(mobs, i, string, blades + 1);
                mobs.timer[i] = pace(mobs, i).rise;
                return .windup;
            }
            go(mobs, i, .falls, pace(mobs, i).fall);
        },
        .falls, .answers => {
            if (left > 0) {
                const far = turn.dist > follows_from and left > sure_ticks;
                if (far) mobs.move(i, fixed.scale(mobs.face[i], follows), turn.solid);
                return null;
            }
            mobs.pick[i] = 0;
            mobs.state[i] = .lunge;
            mobs.timer[i] = cut.active;
            mobs.aim[i] = mobs.face[i];
            return .lunge;
        },
        .crossed => if (left == 0) {
            if (turn.dist < cut.reach) return raise(mobs, i);
            mobs.own.at(i).phase = @backingInt(Phase.stalks);
            mobs.state[i] = .chase;
        },
        .vents => if (left == 0) {
            mobs.shield[i].cracks = 1;
            mobs.own.at(i).phase = @backingInt(Phase.stalks);
            mobs.state[i] = .recover;
            mobs.timer[i] = shut_ticks;
            return .vent;
        },
    }
    return null;
}

/// his back open now, however hot he was
pub fn opens(mobs: *Mobs, i: usize) void {
    over(mobs, i, string_of(mobs, i));
    mobs.shield[i].heat();
    mobs.own.at(i).level = mobs.shield[i].cracks;
    go(mobs, i, .vents, vent_ticks);
}

pub const sound = cue.voiced;

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;
const t = std.testing;

fn drawn() Mobs {
    var mobs = Mobs.init(&.{home}, &.{.mecha});
    mobs.state[0] = .chase;
    return mobs;
}

fn turn_of(mobs: *Mobs, off: [2]i32) ?entity_mob.Event {
    const at = mobs.feet(0) + fixed.from_px(off);
    return mobs.update(0, at, 0, &open_ground, &open_ground);
}

// his turns until the next blade comes down, how many ticks it took
fn next_cut(mobs: *Mobs) !u16 {
    for (1..400) |ticks| if (turn_of(mobs, .{ 30, 0 }) == .lunge) return @intCast(ticks);
    return error.NeverCuts;
}

test "a string falls last blade first, one that rose slow falls late, all told to parry on" {
    for (strings, 0..) |string, k| {
        var mobs = drawn();
        if (k >= turns) mobs.hp[0] = row.hp / 2;
        set(&mobs, 0, k % turns, 0);
        while (phase_of(&mobs, 0) != .raises) _ = turn_of(&mobs, .{ 30, 0 });
        for (string, 1..) |slow, blades| {
            try t.expectEqual(blades, up(&mobs, 0));
            try t.expectEqual(slow, is_late(&mobs, 0));
            const rises = mobs.timer[0];
            try t.expectEqual(if (slow) late.rise else quick.rise, rises);
            for (0..rises) |_| _ = turn_of(&mobs, .{ 30, 0 });
        }
        var blades = string.len;
        while (blades > 0) : (blades -= 1) {
            try t.expectEqual(blades, up(&mobs, 0));
            const told = try next_cut(&mobs);
            const wait = if (string[blades - 1]) late.fall else quick.fall;
            try t.expect(told >= 14 and told >= wait);
            for (0..cut.active) |_| _ = turn_of(&mobs, .{ 30, 0 });
        }
        try t.expectEqual(entity_mob.State.recover, mobs.state[0]);
        try t.expectEqual((k + 1) % turns, string_of(&mobs, 0));
    }
}

test "each cut answered heats him; at three the string still ends, then his back alone is open" {
    var mobs = drawn();
    mobs.hp[0] = 1;
    set(&mobs, 0, 0, 0);
    for (1..most_blades + 1) |cuts| {
        try t.expect(phase_of(&mobs, 0) != .vents);
        _ = try next_cut(&mobs);
        mobs.parried(0, mobs.feet(0));
        try t.expectEqual(@min(cuts, Shield.hot_at), heat(&mobs, 0));
    }
    try t.expectEqual(Phase.vents, phase_of(&mobs, 0));
    const ahead = mobs.middle(0) + fixed.from_px(.{ 20, 0 });
    const behind = mobs.middle(0) - fixed.from_px(.{ 20, 0 });
    try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, ahead, 50, 9));
    try t.expectEqual(entity_mob.Hit.down, mobs.hit(0, behind, 1, 0));
}

test "a cut that lands cools him, so does a string that leaves him short of white" {
    var mobs = drawn();
    mobs.hp[0] = 1;
    for (0..2) |_| {
        _ = try next_cut(&mobs);
        mobs.parried(0, mobs.feet(0));
    }
    _ = try next_cut(&mobs);
    mobs.landed(0);
    _ = turn_of(&mobs, .{ 30, 0 });
    try t.expectEqual(1, heat(&mobs, 0));
    _ = try next_cut(&mobs);
    while (mobs.state[0] != .recover) _ = turn_of(&mobs, .{ 30, 0 });
    try t.expectEqual(0, heat(&mobs, 0));
}

test "struck he crosses his blades, a blow into them is answered; under his blades all is steel" {
    var mobs = drawn();
    const from = mobs.middle(0) + fixed.from_px(.{ 20, 0 });
    try t.expectEqual(entity_mob.Hit.chip, mobs.hit(0, from, 5, 1));
    try t.expectEqual(Phase.crossed, phase_of(&mobs, 0));
    const hp = mobs.hp[0];
    try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, from, 5, 9));
    try t.expectEqual(Phase.answers, phase_of(&mobs, 0));
    for (0..2) |_| try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, from, 5, 9));
    try t.expectEqual(quick.fall, try next_cut(&mobs));
    while (mobs.lunging(0)) _ = turn_of(&mobs, .{ 30, 0 });
    try t.expectEqual(Phase.stalks, phase_of(&mobs, 0));
    try t.expectEqual(hp, mobs.hp[0]);
}

test "his dash goes on through whom it struck" {
    var mobs = drawn();
    const from = mobs.pos[0];
    while (turn_of(&mobs, .{ 90, 0 }) != .lunge) {}
    const began = mobs.pos[0];
    _ = turn_of(&mobs, .{ 60, 0 });
    mobs.landed(0);
    _ = turn_of(&mobs, .{ 0, 9 });
    try t.expect(mobs.lunging(0));
    while (mobs.lunging(0)) _ = turn_of(&mobs, .{ 0, 9 });
    try t.expect(mobs.pos[0][0] - began[0] > fixed.sub(70) and from[0] <= began[0]);
}

test "his open back unused shuts, a step is left on him" {
    var mobs = drawn();
    opens(&mobs, 0);
    for (0..vent_ticks) |_| _ = turn_of(&mobs, .{ 30, 0 });
    try t.expectEqual(1, heat(&mobs, 0));
    try t.expectEqual(Phase.stalks, phase_of(&mobs, 0));
}
