//! the beekeeper's rules: his swarm on him swallows every blow, out after you he stands bare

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
    .wreck_sound = .beekeeper_death,
    .clink_sound = .beekeeper_into,
    .hp = 120,
    .poise = 6,
    .senses = .{ .spot = fixed.sub(140), .give_up = fixed.sub(200) },
    .size = 32,
    .body = .{ 6, 0, 20, 30 },
    .base = .{ 6, 22, 20, 8 },
    .feet_dy = 14,
    .steep = 2,
    .attacks = &[_]mob_kind.Attack{throw},
    .death = 110,
    .run = fixed.sub(0.5),
    .own = true,
});

/// he digs in the comb and throws the swarm at you
pub const throw: mob_kind.Attack = .{
    .reach = fixed.sub(88),
    .rest = 60,
    .windup = 28,
    .lock = 28,
    .active = 6,
    .recover = 20,
    .speed = fixed.sub(0.6),
    .harm = 14,
    .parry = false,
    .thrown = true,
};

/// ticks the struck swarm swells before it is off him
pub const roused_ticks = 10;
/// so long he stands bare at most: a swarm not home by then is on him again
const bare_ticks = 470;
/// the longest he waits in a move of his own
pub const longest = bare_ticks;

const Swarm = enum(i8) { seated, out };

/// his swarm is after somebody: a blow goes in
pub fn bare(mobs: *const Mobs, i: usize) bool {
    return mobs.own.of(i).count == @backingInt(Swarm.out);
}

/// ticks until the struck swarm is off him, 0: nobody struck it
pub fn roused(mobs: *const Mobs, i: usize) u16 {
    return mobs.own.of(i).clock;
}

/// the swarm on him takes a blow, also under a hot shield, and comes for who struck
pub fn covered(mobs: *Mobs, i: usize) bool {
    if (bare(mobs, i)) return false;
    const own = mobs.own.at(i);
    if (own.clock == 0) own.clock = roused_ticks;
    if (mobs.state[i] == .patrol) mobs.state[i] = .chase;
    return true;
}

/// the swarm is off him; one he was about to throw is gone before he does
pub fn leaves(mobs: *Mobs, i: usize) void {
    mobs.own.at(i).count = @backingInt(Swarm.out);
    mobs.own.at(i).clock = 0;
    if (walks(mobs.state[i]) or mobs.state[i] == .windup) stands(mobs, i);
}

fn walks(state: entity_mob.State) bool {
    return state == .patrol or state == .alert or state == .chase;
}

fn stands(mobs: *Mobs, i: usize) void {
    mobs.state[i] = .own;
    mobs.timer[i] = bare_ticks;
    mobs.aim[i] = .{ 0, 0 };
}

/// it is on him again; he keeps it a while before he throws it
pub fn comes_home(mobs: *Mobs, i: usize) void {
    const own = mobs.own.at(i);
    own.count = @backingInt(Swarm.seated);
    own.rest = throw.rest;
}

/// after his turn: no step without his bees
pub fn acted(mobs: *Mobs, i: usize, _: ?entity_mob.Event) void {
    if (!mobs.alive(i)) return;
    // the last tick of it is the play's, that sends them off
    if (mobs.own.of(i).clock > 1) mobs.own.at(i).clock -= 1;
    if (walks(mobs.state[i]) and bare(mobs, i)) stands(mobs, i);
}

/// his own state's tick: he stands and looks after them until they are home
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    mobs.face[i] = fixed.unit_or(turn.to, mobs.face[i]);
    if (mobs.timer[i] == 0 and bare(mobs, i)) comes_home(mobs, i);
    if (!bare(mobs, i)) mobs.state[i] = .chase;
    return null;
}

pub const sound = cue.voiced;

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;
const t = std.testing;

fn turn_of(mobs: *Mobs, off: [2]i32) ?entity_mob.Event {
    const at = mobs.feet(0) + fixed.from_px(off);
    return mobs.update(0, at, 0, &open_ground, &open_ground);
}

test "his swarm swallows any blow, hot too, and swells; bare one goes in, hot it ends him" {
    for ([_]bool{ false, true }) |hot| {
        var mobs = Mobs.init(&.{home}, &.{.beekeeper});
        if (hot) mobs.shield[0].heat();
        const from = mobs.feet(0) + fixed.from_px(.{ 0, 20 });
        try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, from, 200, 9));
        try t.expectEqual(row.hp, mobs.hp[0]);
        try t.expectEqual(row.poise, mobs.poise[0]);
        try t.expectEqual(roused_ticks, roused(&mobs, 0));
        leaves(&mobs, 0);
        const met = mobs.hit(0, from, 200, 0);
        try t.expectEqual(hot, met == .down);
        try t.expect(hot or mobs.hp[0] == 1);
    }
}

test "without them he stands where he is and throws nothing, home he takes them up again" {
    var mobs = Mobs.init(&.{home}, &.{.beekeeper});
    mobs.state[0] = .chase;
    leaves(&mobs, 0);
    _ = turn_of(&mobs, .{ 60, 0 });
    const stood = mobs.pos[0];
    for (0..100) |_| try t.expect(turn_of(&mobs, .{ 60, 0 }) != .windup);
    try t.expectEqual(stood, mobs.pos[0]);
    comes_home(&mobs, 0);
    var ticks: usize = 0;
    while (turn_of(&mobs, .{ 60, 0 }) != .windup) ticks += 1;
    try t.expect(ticks >= throw.rest - 1 and ticks < throw.rest + 4);
}

test "a swarm that never comes home is on him again in the end" {
    var mobs = Mobs.init(&.{home}, &.{.beekeeper});
    mobs.state[0] = .chase;
    leaves(&mobs, 0);
    for (0..bare_ticks + 2) |_| _ = turn_of(&mobs, .{ 160, 0 });
    try t.expect(!bare(&mobs, 0) and mobs.state[0] != .own);
}
