//! the skeleton's rules: cut down he is a heap until his bones are home; a bone trodden is a crack

const std = @import("std");
const fixed = @import("engine:fixed.zig");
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
    .bleeds = .bone,
    .wreck_sound = .skeleton_death,
    .clink_sound = .skeleton_clatters,
    .hp = 50,
    .poise = 6,
    .senses = .{ .spot = fixed.sub(132), .give_up = fixed.sub(200) },
    .size = 32,
    .body = .{ 6, 0, 20, 30 },
    .base = .{ 6, 22, 20, 8 },
    .feet_dy = 14,
    .steep = 2,
    .attacks = &[_]mob_kind.Attack{ bite, cut },
    .death = 120,
    .run = fixed.sub(0.8),
    .own = true,
});

/// all he has left without his sword arm
pub const bite: mob_kind.Attack = .{
    .reach = fixed.sub(24),
    .windup = 22,
    .lock = 14,
    .active = 6,
    .recover = 34,
    .speed = fixed.sub(1.6),
    .harm = 12,
    .claw = fixed.sub(4),
};

/// the falchion, down over the shoulder
pub const cut: mob_kind.Attack = .{
    .reach = fixed.sub(46),
    .rest = 1,
    .windup = 24,
    .lock = 17,
    .active = 6,
    .recover = 34,
    .speed = fixed.sub(1.3),
    .harm = 20,
    .claw = fixed.sub(20),
};
const cut_pick = 1;

pub const Phase = enum(u8) { stands, felled, heap, rises };
pub const Part = enum(u2) { arm, board, leg };
pub const parts = std.enums.values(Part).len;
const Set = std.EnumSet(Part);

/// the longest he lies: what is not home by then is
pub const heap_ticks = 360;
/// he lies so long at least
const lies_least = 40;
pub const rise_ticks = 16;
/// the longest he waits in a move of his own
pub const longest = heap_ticks;
const fall_push = fixed.sub(1.2);

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @fromBackingInt(mobs.own.of(i).phase);
}

fn set_of(mobs: *const Mobs, i: usize, shift: u3) Set {
    const bits: u8 = @intCast(mobs.own.of(i).count);
    return .{ .bits = .{ .mask = @truncate(bits >> shift) } };
}

fn keep(mobs: *Mobs, i: usize, gone: Set, out: Set) void {
    mobs.own.at(i).count = @as(i8, gone.bits.mask) | @as(i8, out.bits.mask) << parts;
}

/// the parts trodden to dust
pub fn dust(mobs: *const Mobs, i: usize) Set {
    return set_of(mobs, i, 0);
}

/// the parts lying out in the field
pub fn away(mobs: *const Mobs, i: usize) Set {
    return set_of(mobs, i, parts);
}

pub fn has(mobs: *const Mobs, i: usize, part: Part) bool {
    return !dust(mobs, i).contains(part);
}

/// a heap, or on its way up: no blow goes in
pub fn covered(mobs: *Mobs, i: usize) bool {
    return mobs.state[i] == .own;
}

/// a blow that left him the last sliver puts him down
pub fn struck(mobs: *Mobs, i: usize, from: @Vector(2, i32)) void {
    if (spent(mobs, i)) falls(mobs, i, from);
}

fn spent(mobs: *const Mobs, i: usize) bool {
    return mobs.hp[i] <= 1 and !mobs.shield[i].hot() and mobs.state[i] != .own;
}

fn falls(mobs: *Mobs, i: usize, from: @Vector(2, i32)) void {
    const push = fixed.unit_or(mobs.middle(i) - from, .{ 0, 0 });
    mobs.state[i] = .own;
    mobs.timer[i] = heap_ticks;
    mobs.aim[i] = fixed.scale(push, fall_push);
    mobs.own.at(i).phase = @backingInt(Phase.felled);
    mobs.own.at(i).place = from;
    keep(mobs, i, dust(mobs, i), .empty);
}

/// his parts are out in the field
pub fn flung(mobs: *Mobs, i: usize, out: Set) void {
    keep(mobs, i, dust(mobs, i), out);
    mobs.own.at(i).phase = @backingInt(Phase.heap);
}

pub fn comes_home(mobs: *Mobs, i: usize, part: Part) void {
    var out = away(mobs, i);
    out.remove(part);
    keep(mobs, i, dust(mobs, i), out);
}

/// a foot on one of them: dust, a crack; the third leaves him nothing but the next blow
pub fn trodden(mobs: *Mobs, i: usize, part: Part) void {
    comes_home(mobs, i, part);
    var gone = dust(mobs, i);
    gone.insert(part);
    keep(mobs, i, gone, away(mobs, i));
    mobs.shield[i].crack();
    if (mobs.shield[i].hot()) mobs.hp[i] = row.hp;
}

/// a blow at the heap shoves it along `push`
pub fn shoved(mobs: *Mobs, i: usize, push: @Vector(2, i32)) void {
    if (phase_of(mobs, i) == .heap) mobs.aim[i] = push;
}

/// after his turn: what drained him to the sliver fells him too; which of his blows is left him
pub fn acted(mobs: *Mobs, i: usize, event: ?entity_mob.Event) void {
    if (!mobs.alive(i)) return;
    // no blow to fly from: backwards
    if (spent(mobs, i)) return falls(mobs, i, mobs.middle(i) + mobs.face[i]);
    const own = mobs.own.at(i);
    if (!has(mobs, i, .arm)) {
        // the cut rests for good
        own.rest = cut.rest + 1;
        return;
    }
    if (event != .windup) return;
    mobs.pick[i] = cut_pick;
    mobs.timer[i] = cut.windup;
}

/// his own state's tick: the heap slides out, waits for its bones and gets up
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    mobs.poise[i] = row.poise;
    mobs.poise_rest[i] = 0;
    mobs.move(i, mobs.aim[i], turn.solid);
    mobs.walked[i] = false;
    mobs.aim[i] = fixed.hundredths(mobs.aim[i], entity_mob_special.push_keep);
    const own = mobs.own.at(i);
    const done = mobs.timer[i] == 0;
    switch (phase_of(mobs, i)) {
        .felled, .heap => {
            if (done) keep(mobs, i, dust(mobs, i), .empty);
            const lain = heap_ticks - mobs.timer[i] >= lies_least;
            if (!lain or away(mobs, i).count() > 0) return null;
            own.phase = @backingInt(Phase.rises);
            mobs.timer[i] = rise_ticks;
            mobs.aim[i] = .{ 0, 0 };
        },
        .rises => if (done) stands(mobs, i),
        .stands => stands(mobs, i),
    }
    return null;
}

fn stands(mobs: *Mobs, i: usize) void {
    mobs.own.at(i).phase = @backingInt(Phase.stands);
    mobs.hp[i] = row.hp;
    mobs.state[i] = .chase;
}

pub const sound = cue.voiced;

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;
const t = std.testing;

fn turn_of(mobs: *Mobs, off: [2]i32) ?entity_mob.Event {
    const at = mobs.feet(0) + fixed.from_px(off);
    return mobs.update(0, at, 0, &open_ground, &open_ground);
}

fn fell(mobs: *Mobs) void {
    const from = mobs.middle(0) + fixed.from_px(.{ 20, 0 });
    _ = mobs.hit(0, from, row.hp, 0);
    flung(mobs, 0, dust(mobs, 0).complement());
}

test "cut down he lies until every bone is home, no blow goes in; then he stands whole" {
    var mobs = Mobs.init(&.{home}, &.{.skeleton});
    fell(&mobs);
    try t.expectEqual(3, away(&mobs, 0).count());
    for (0..lies_least + 20) |_| _ = turn_of(&mobs, .{ 60, 0 });
    try t.expectEqual(Phase.heap, phase_of(&mobs, 0));
    try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, mobs.feet(0), 200, 9));
    for (std.enums.values(Part)) |part| comes_home(&mobs, 0, part);
    for (0..rise_ticks + 1) |_| _ = turn_of(&mobs, .{ 60, 0 });
    try t.expect(phase_of(&mobs, 0) == .stands and mobs.state[0] == .chase);
    try t.expect(mobs.hp[0] == row.hp and mobs.shield[0].cracks == 0);
}

test "a bone trodden is a crack and gone for good; after three the next blow ends him" {
    var mobs = Mobs.init(&.{home}, &.{.skeleton});
    for (std.enums.values(Part), 1..) |part, cracks| {
        fell(&mobs);
        try t.expectEqual(parts + 1 - cracks, away(&mobs, 0).count());
        trodden(&mobs, 0, part);
        try t.expectEqual(cracks, mobs.shield[0].cracks);
        for (std.enums.values(Part)) |each| comes_home(&mobs, 0, each);
        // hot too the heap takes no blow: he gets up once more
        try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, mobs.feet(0), 200, 9));
        for (0..lies_least + rise_ticks + 1) |_| _ = turn_of(&mobs, .{ 90, 0 });
        try t.expectEqual(Phase.stands, phase_of(&mobs, 0));
    }
    try t.expectEqual(entity_mob.Hit.down, mobs.hit(0, mobs.feet(0), 1, 0));
}

test "with his arm he cuts from near and far, without it he comes close and bites" {
    for ([_]bool{ true, false }) |armed| for ([_]i32{ 16, 40 }) |off| {
        var mobs = Mobs.init(&.{home}, &.{.skeleton});
        if (!armed) trodden(&mobs, 0, .arm);
        _ = turn_of(&mobs, .{ 190, 0 });
        mobs.state[0] = .chase;
        const at = mobs.feet(0) + fixed.from_px(.{ off, 0 });
        for (0..100) |_| {
            if (mobs.update(0, at, 0, &open_ground, &open_ground) == .windup) break;
        } else return error.NeverWinds;
        try t.expectEqual(armed, mobs.pick[0] == cut_pick);
        try t.expectEqual(mobs.strike(0).windup, mobs.timer[0]);
        const near = fixed.distance(mobs.feet(0), at) < bite.reach;
        try t.expect(near or armed);
    };
}

test "poison to the sliver fells him too; bones that never come are home in the end" {
    var mobs = Mobs.init(&.{home}, &.{.skeleton});
    mobs.state[0] = .chase;
    try t.expect(!mobs.drain(0, 500));
    _ = turn_of(&mobs, .{ 90, 0 });
    try t.expectEqual(Phase.felled, phase_of(&mobs, 0));
    flung(&mobs, 0, .full);
    for (0..heap_ticks + rise_ticks + 1) |_| _ = turn_of(&mobs, .{ 90, 0 });
    try t.expectEqual(Phase.stands, phase_of(&mobs, 0));
}
