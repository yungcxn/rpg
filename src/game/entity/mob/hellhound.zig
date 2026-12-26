//! the hellhound's rules: a head he shoots leaves a glowing neck, a cut on the glow shuts it

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_fight_status = @import("../../fight/status.zig");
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
    .resist = game_fight_status.resist(.{ .burn = .immune }),
    .bleeds = .blood,
    .wreck_sound = .hellhound_death,
    .clink_sound = .hellhound_clinks,
    .hp = 120,
    .poise = 6,
    .senses = .{ .spot = fixed.sub(150), .give_up = fixed.sub(200) },
    .size = 48,
    .body = .{ 10, 14, 28, 28 },
    .base = .{ 12, 34, 24, 8 },
    .feet_dy = 17,
    .attacks = &[_]mob_kind.Attack{ leap, shoot },
    .death = 150,
    .run = fixed.sub(1.1),
    .own = true,
});

/// the whole of him, past where you stood
pub const leap: mob_kind.Attack = .{
    .reach = fixed.sub(60),
    .windup = 30,
    .lock = 16,
    .active = 22,
    .recover = 40,
    .speed = fixed.sub(4.2),
    .harm = 24,
    .leaves = .burn,
};

/// one of his heads, to where you stand as it leaves its neck
pub const shoot: mob_kind.Attack = .{
    .reach = fixed.sub(140),
    .from = fixed.sub(60),
    .rest = 80,
    .windup = 24,
    .lock = 24,
    .active = 6,
    .recover = 26,
    .speed = fixed.sub(0.2),
    .harm = 16,
    .parry = false,
    .thrown = true,
};
/// a crack takes so much off the rest between two heads
const sooner = 15;

/// what his row's phase says: he hunts, he hunts and leapt last: a head comes next however near
/// you are; thrown back from the cut on his neck, swelling with the fire that has no way out
pub const Phase = enum(u8) { hunts, leapt, seared, swells };

/// what a neck of his ends in: a head, a glowing stump, a new head no bigger than a bud, a scar
pub const Neck = enum(u2) { whole, glows, buds, shut };
pub const necks = 3;
// his row's count holds two bits a neck
const neck_bits = 2;
const neck_mask = 3;
pub const all_shut = (1 << (necks * neck_bits)) - 1;
// the lower one before you goes first
const order = [necks]usize{ 2, 0, 1 };

const seared_ticks = 26;
const seared_push = fixed.sub(2.4);
pub const swells_ticks = 60;
/// the longest he waits in a move of his own
pub const longest = swells_ticks;
/// he stands from his leap so long: they are still thrown about in him
const settles_ticks = 20;

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @fromBackingInt(mobs.own.of(i).phase);
}

/// he is in his move of `phase`
pub fn does(mobs: *const Mobs, i: usize, phase: Phase) bool {
    return mobs.state[i] == .own and phase_of(mobs, i) == phase;
}

pub fn neck(mobs: *const Mobs, i: usize, which: usize) Neck {
    const bits = mobs.own.of(i).count >> @intCast(which * neck_bits);
    return @fromBackingInt(@as(u2, @intCast(bits & neck_mask)));
}

/// neck `which` ends in `now` from here on
pub fn becomes(mobs: *Mobs, i: usize, which: usize, now: Neck) void {
    const at: u3 = @intCast(which * neck_bits);
    const own = mobs.own.at(i);
    own.count &= ~(@as(i8, neck_mask) << at);
    own.count |= @as(i8, @backingInt(now)) << at;
}

/// the first of his necks that ends in `what`
pub fn first(mobs: *const Mobs, i: usize, what: Neck) ?usize {
    for (order) |which| if (neck(mobs, i, which) == what) return which;
    return null;
}

pub fn glowing(mobs: *const Mobs, i: usize) u8 {
    var n: u8 = 0;
    for (0..necks) |which| n += @intFromBool(neck(mobs, i, which) == .glows);
    return n;
}

/// the neck whose head he is about to shoot
pub fn aims_with(mobs: *const Mobs, i: usize) ?usize {
    if (mobs.state[i] != .windup or !mobs.strike(i).thrown) return null;
    return first(mobs, i, .whole);
}

/// a head has left its neck: which one
pub fn shoots(mobs: *Mobs, i: usize) ?usize {
    const which = first(mobs, i, .whole) orelse return null;
    becomes(mobs, i, which, .glows);
    return which;
}

/// he waits for his next move: they bark in there; before each blow they are still
pub fn waits(mobs: *const Mobs, i: usize) bool {
    if (mobs.shield[i].hot()) return false;
    const stood = mobs.strike(i).recover -| settles_ticks;
    return mobs.state[i] == .chase or (mobs.state[i] == .recover and mobs.timer[i] < stood);
}

/// a blow from behind, or with no neck aglow, does nothing to him
pub fn turns_aside(mobs: *Mobs, i: usize, behind: bool) bool {
    if (!behind and glowing(mobs, i) > 0) return false;
    if (mobs.state[i] == .patrol) mobs.state[i] = .chase;
    return true;
}

/// a cut on a glowing neck burns it shut
pub fn struck(mobs: *Mobs, i: usize, from: @Vector(2, i32)) void {
    becomes(mobs, i, first(mobs, i, .glows) orelse return, .shut);
    mobs.shield[i].crack();
    if (mobs.shield[i].hot()) return swells(mobs, i);
    go(mobs, i, .seared, seared_ticks);
    mobs.aim[i] = fixed.scale(fixed.unit_or(mobs.middle(i) - from, .{ 0, 0 }), seared_push);
}

fn swells(mobs: *Mobs, i: usize) void {
    mobs.own.at(i).count = all_shut;
    go(mobs, i, .swells, swells_ticks);
}

fn go(mobs: *Mobs, i: usize, phase: Phase, ticks: u16) void {
    mobs.own.at(i).phase = @backingInt(phase);
    mobs.state[i] = .own;
    mobs.timer[i] = ticks;
    mobs.aim[i] = .{ 0, 0 };
}

/// after his turn: leap and head take turns on one who stays near, no head no shot
pub fn acted(mobs: *Mobs, i: usize, event: ?entity_mob.Event) void {
    if (!mobs.alive(i)) return;
    if (mobs.shield[i].hot() and !does(mobs, i, .swells)) return swells(mobs, i);
    const own = mobs.own.at(i);
    const armed = first(mobs, i, .whole) != null;
    if (!armed) own.rest = @max(own.rest, 2);
    const thrown = mobs.strike(i).thrown;
    if (event == .windup and !thrown and armed and phase_of(mobs, i) == .leapt) {
        mobs.pick[i] = 1;
        mobs.timer[i] = shoot.windup;
        return rests(mobs, i);
    }
    if (event == .windup and thrown) return rests(mobs, i);
    if (event == .lunge) own.phase = @backingInt(if (thrown) Phase.hunts else Phase.leapt);
}

fn rests(mobs: *Mobs, i: usize) void {
    const cracks: u16 = mobs.shield[i].cracks;
    mobs.own.at(i).rest = shoot.rest - sooner * cracks;
}

/// his own state's tick; who swells ends by it (system/fight/mob/hellhound.zig)
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    switch (phase_of(mobs, i)) {
        .hunts, .leapt => mobs.state[i] = .chase,
        .seared => {
            mobs.move(i, mobs.aim[i], turn.solid);
            mobs.aim[i] = fixed.hundredths(mobs.aim[i], entity_mob_special.push_keep);
            if (mobs.timer[i] > 0) return null;
            mobs.own.at(i).phase = @backingInt(Phase.hunts);
            mobs.state[i] = .chase;
        },
        .swells => {},
    }
    return null;
}

pub const sound = cue.voiced;

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;
const t = std.testing;

fn angry() Mobs {
    var mobs = Mobs.init(&.{home}, &.{.hellhound});
    mobs.state[0] = .chase;
    return mobs;
}

// turns with one standing `off` px from his feet until he strikes: with what
fn strikes_at(mobs: *Mobs, off: [2]i32) !*const mob_kind.Attack {
    for (0..400) |tick| {
        const at = mobs.feet(0) + fixed.from_px(off);
        const event = mobs.update(0, at, @intCast(tick), &open_ground, &open_ground);
        if (event == .lunge) return mobs.strike(0);
    }
    return error.NeverStruck;
}

fn before(mobs: *const Mobs) @Vector(2, i32) {
    return mobs.middle(0) + fixed.scale(mobs.face[0], fixed.sub(20));
}

test "from afar he shoots a head; one who stays near gets a leap, then a head, then a leap" {
    var mobs = angry();
    try t.expect((try strikes_at(&mobs, .{ 110, 0 })).thrown);
    mobs = angry();
    for ([_]bool{ false, true, false, true }) |thrown| {
        try t.expectEqual(thrown, (try strikes_at(&mobs, .{ 30, 0 })).thrown);
    }
}

test "without a head left on him he only leaps" {
    var mobs = angry();
    for (0..necks) |_| try t.expect(shoots(&mobs, 0) != null);
    try t.expectEqual(null, shoots(&mobs, 0));
    for (0..3) |_| try t.expect(!(try strikes_at(&mobs, .{ 30, 0 })).thrown);
    const at = mobs.feet(0) + fixed.from_px(.{ 110, 0 });
    for (0..400) |tick| {
        const event = mobs.update(0, at, @intCast(tick), &open_ground, &open_ground);
        try t.expect(!(event == .lunge and mobs.strike(0).thrown));
    }
    try t.expect(mobs.feet(0)[0] > at[0] - fixed.sub(60));
}

test "a cut from before him on a glowing neck shuts it for good, any other turns aside" {
    var mobs = angry();
    mobs.face[0] = .{ fixed.one, 0 };
    try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, before(&mobs), 50, 9));
    for (1..necks + 1) |cracks| {
        const which = shoots(&mobs, 0).?;
        const back = mobs.middle(0) - fixed.scale(mobs.face[0], fixed.sub(20));
        try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, back, 50, 9));
        try t.expect(mobs.hit(0, before(&mobs), 50, 9) != .clink);
        try t.expectEqual(Neck.shut, neck(&mobs, 0, which));
        try t.expectEqual(cracks, mobs.shield[0].cracks);
    }
    try t.expect(does(&mobs, 0, .swells));
    try t.expectEqual(entity_mob.Hit.down, mobs.hit(0, before(&mobs), 1, 0));
}

test "each neck is its own: what becomes of one leaves the other two" {
    var mobs = angry();
    for (std.enums.values(Neck)) |a| for (std.enums.values(Neck)) |b| {
        for (std.enums.values(Neck)) |c| {
            for ([_]Neck{ a, b, c }, 0..) |now, which| becomes(&mobs, 0, which, now);
            for ([_]Neck{ a, b, c }, 0..) |now, which|
                try t.expectEqual(now, neck(&mobs, 0, which));
        }
    };
}
