//! the lumberjack's rules: steel rings on him, a tree holds his saw, a stump fells him

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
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
    .bleeds = .oil,
    .wreck_sound = .lumberjack_death,
    .hp = 150,
    .poise = 6,
    .senses = .{ .spot = fixed.sub(128), .give_up = fixed.sub(200) },
    .size = 32,
    .body = .{ 6, 2, 20, 28 },
    .base = .{ 6, 22, 20, 8 },
    .feet_dy = 13,
    .attacks = &[_]mob_kind.Attack{run},
    .death = 110,
    .run = fixed.sub(0.55),
    .own = true,
});

/// he pulls the cord, then he is off; its blow is the play's (system/fight/mob/lumberjack.zig)
pub const run: mob_kind.Attack = .{
    .reach = fixed.sub(120),
    .windup = 38,
    .lock = 14,
    .active = 64,
    .recover = 44,
    .speed = fixed.sub(3.2),
    .harm = 24,
    .parry = false,
    .thrown = true,
    .leaves = .poison,
};

/// what his row's phase says: he runs as he lunges; in a move of his own he is stuck in a tree,
/// saws on through it, trips over a stump and lies there
pub const Phase = enum(u8) { stalks, runs, stuck, saws, trips, lies };

/// so long the trunk holds the saw if nobody strikes
pub const stuck_ticks = 64;
const saws_ticks = 12;
pub const trips_ticks = 10;
const lies_ticks = 90;
/// undone he does not get up so soon
const lies_undone = 200;
/// a crack on the ground has him up again
const up_ticks = 16;
/// the longest he waits in a move of his own
pub const longest = lies_undone;
const sinks_in = fixed.sub(0.5);

/// px of ground from a trunk to his feet as his saw is in it, by the way he faces: the saw is in
/// his right hand
pub const bite_from = std.EnumArray(SheetStrip.Dir, [2]i32).init(.{
    .right = .{ -43, 0 },
    .left = .{ 43, 0 },
    .down = .{ 16, -20 },
    .up = .{ -16, 26 },
});
/// px under the middle of his base he is drawn standing
pub const drawn_under = 4;

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @fromBackingInt(mobs.own.of(i).phase);
}

/// the tree his saw is in
pub fn tree_of(mobs: *const Mobs, i: usize) usize {
    return @intCast(mobs.own.of(i).count);
}

/// once a run, once a fall: he met the player already, he was struck lying there
pub fn is_spent(mobs: *const Mobs, i: usize) bool {
    return mobs.own.of(i).count > 0;
}

pub fn spend(mobs: *Mobs, i: usize) void {
    mobs.own.at(i).count = 1;
}

/// steel rings on him unless a tree holds him or he lies there
pub fn turns_aside(mobs: *Mobs, i: usize, _: bool) bool {
    switch (mobs.state[i]) {
        .open, .stagger => return false,
        .patrol => mobs.state[i] = .chase,
        .alert, .chase, .windup, .lunge, .recover, .down, .own => {},
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    }
    return switch (phase_of(mobs, i)) {
        .stalks, .runs, .saws, .trips => true,
        .stuck => false,
        .lies => is_spent(mobs, i),
    };
}

/// held fast like this he feels it: a crack, and he tears on
pub fn struck(mobs: *Mobs, i: usize, _: @Vector(2, i32)) void {
    if (mobs.state[i] != .own) return;
    switch (phase_of(mobs, i)) {
        .stuck => {
            mobs.shield[i].crack();
            saws(mobs, i);
        },
        .lies => {
            if (is_spent(mobs, i) or mobs.shield[i].hot()) return;
            mobs.shield[i].crack();
            spend(mobs, i);
            mobs.timer[i] = if (mobs.shield[i].hot()) lies_undone else up_ticks;
        },
        .stalks, .runs, .saws, .trips => {},
    }
}

pub fn acted(mobs: *Mobs, i: usize, event: ?entity_mob.Event) void {
    const own = mobs.own.at(i);
    const phase: Phase = switch (mobs.state[i]) {
        .own => return,
        .lunge => .runs,
        .patrol, .alert, .chase, .windup, .recover, .stagger, .open, .down => .stalks,
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
    own.phase = @backingInt(phase);
    if (event != .lunge) return;
    own.count = 0;
    stood(mobs, i);
}

/// he stands on open ground: here he comes back to out of a stump
pub fn stood(mobs: *Mobs, i: usize) void {
    mobs.own.at(i).place = mobs.pos[i];
}

const backs_out = fixed.sub(1.5);

/// a tick on his way back out of what he ended up in, before he does anything else; false: he is
/// where he stood last, there is no way back
pub fn steps_out(mobs: *Mobs, i: usize) bool {
    const left = mobs.own.of(i).place - mobs.pos[i];
    const far = fixed.len(left);
    if (far == 0) return false;
    mobs.pos[i] += if (far > backs_out) fixed.scale(fixed.unit(left), backs_out) else left;
    mobs.walked[i] = true;
    mobs.state[i] = .recover;
    mobs.timer[i] = @max(1, mobs.timer[i]);
    return true;
}

/// the trunk takes the saw and does not give it back
pub fn bites(mobs: *Mobs, i: usize, tree: usize) void {
    go(mobs, i, .stuck, stuck_ticks);
    mobs.own.at(i).count = @intCast(tree);
}

fn saws(mobs: *Mobs, i: usize) void {
    mobs.own.at(i).phase = @backingInt(Phase.saws);
    mobs.timer[i] = saws_ticks;
}

/// a stump he did not see: over it he goes, along his run
pub fn trips(mobs: *Mobs, i: usize) void {
    const own = mobs.own.at(i);
    own.count = 0;
    go(mobs, i, .trips, trips_ticks);
    // he is drawn falling from the side alone
    mobs.face[i] = .{ if (mobs.aim[i][0] < 0) -fixed.one else fixed.one, 0 };
}

/// something that is no tree has stopped him
pub fn stops(mobs: *Mobs, i: usize) void {
    mobs.state[i] = .recover;
    mobs.timer[i] = run.recover;
    mobs.aim[i] = .{ 0, 0 };
}

fn go(mobs: *Mobs, i: usize, phase: Phase, ticks: u16) void {
    mobs.own.at(i).phase = @backingInt(phase);
    mobs.state[i] = .own;
    mobs.timer[i] = ticks;
}

/// his own state's tick; .slam: he is through the trunk
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const over = mobs.timer[i] == 0;
    switch (phase_of(mobs, i)) {
        .stalks, .runs => mobs.state[i] = .chase,
        .stuck => if (over) saws(mobs, i),
        .saws => {
            mobs.move(i, fixed.scale(fixed.unit(mobs.face[i]), sinks_in), turn.solid);
            if (!over) return null;
            mobs.state[i] = .chase;
            return .slam;
        },
        .trips => if (over) {
            const undone = mobs.shield[i].hot();
            go(mobs, i, .lies, if (undone) lies_undone else lies_ticks);
        },
        .lies => if (over) {
            // where he can not stand he stands where he fell from
            if (world_grid.Tiles.first_solid_in(turn.solid, mobs.base_of(i)) != null)
                mobs.pos[i] = mobs.own.of(i).place;
            mobs.state[i] = .chase;
        },
    }
    return null;
}

pub const sound = cue.voiced;

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;
const t = std.testing;

fn in_phase(phase: Phase) Mobs {
    var mobs = Mobs.init(&.{home}, &.{.lumberjack});
    mobs.face[0] = .{ fixed.one, 0 };
    switch (phase) {
        .stalks => mobs.state[0] = .chase,
        .runs => {
            mobs.state[0] = .lunge;
            mobs.timer[0] = run.active;
            mobs.own.at(0).phase = @backingInt(Phase.runs);
        },
        .stuck => bites(&mobs, 0, 2),
        .saws => {
            bites(&mobs, 0, 2);
            saws(&mobs, 0);
        },
        .trips => {
            stood(&mobs, 0);
            trips(&mobs, 0);
        },
        .lies => go(&mobs, 0, .lies, lies_ticks),
    }
    return mobs;
}

test "steel rings on him from every side in every stance, but stuck or lying a blow is a crack" {
    for (std.enums.values(Phase)) |phase| for ([_]i32{ -30, 30 }) |side| {
        var mobs = in_phase(phase);
        const from = mobs.middle(0) + fixed.from_px(.{ side, 0 });
        const open = phase == .stuck or phase == .lies;
        try t.expectEqual(!open, mobs.hit(0, from, 20, 1) == .clink);
        try t.expectEqual(@as(u2, @intFromBool(open)), mobs.shield[0].cracks);
        // the next one is too late
        try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, from, 20, 1));
        try t.expectEqual(@as(u2, @intFromBool(open)), mobs.shield[0].cracks);
    };
}

test "stuck he saws on by himself, no crack; through he is after you again" {
    var mobs = in_phase(.stuck);
    const at = mobs.middle(0);
    var ticks: usize = 0;
    while (mobs.update(0, at, 0, &open_ground, &open_ground) != .slam) ticks += 1;
    try t.expectEqual(stuck_ticks + saws_ticks - 1, ticks);
    try t.expect(mobs.state[0] == .chase and mobs.shield[0].cracks == 0);
    try t.expectEqual(2, tree_of(&mobs, 0));
}

test "undone he lies longer, any blow ends him; he never stands up inside a wall" {
    var mobs = in_phase(.trips);
    mobs.shield[0].heat();
    const fell_from = mobs.pos[0];
    mobs.pos[0] += fixed.from_px(.{ 40, 0 });
    const in = fixed.px(mobs.feet(0));
    var solid: world_grid.Tiles.Solid = .empty;
    solid.set(Mobs.tile_index(.{ @divFloor(in[0], 16), @divFloor(in[1], 16) }));
    for (0..trips_ticks + lies_undone - 1) |_| {
        _ = mobs.update(0, .{ 0, 0 }, 0, &solid, &open_ground);
        try t.expect(mobs.state[0] == .own);
    }
    var struck_down = mobs;
    try t.expectEqual(entity_mob.Hit.down, struck_down.hit(0, mobs.middle(0), 1, 0));
    _ = mobs.update(0, .{ 0, 0 }, 0, &solid, &open_ground);
    try t.expectEqual(fell_from, mobs.pos[0]);
}
