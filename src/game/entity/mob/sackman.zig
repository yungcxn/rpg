//! the sack man's rules: his spin bites into what does not give way, three bites undo his seams

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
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
    .wreck_sound = .sackman_death,
    .hp = 150,
    .poise = 6,
    .senses = .{ .spot = fixed.sub(128), .give_up = fixed.sub(180) },
    .size = 32,
    .body = .{ 6, 2, 20, 28 },
    .base = .{ 6, 22, 20, 8 },
    .feet_dy = 13,
    .steep = 2,
    .attacks = &[_]mob_kind.Attack{ spin, sprint },
    .death = 78,
    .run = fixed.sub(0.6),
    .own = true,
});

/// three whole turns that travel; its blows are the play's (system/fight/mob/sackman.zig)
pub const spin: mob_kind.Attack = .{
    .reach = fixed.sub(58),
    .windup = 28,
    .lock = 20,
    .active = 58,
    .recover = 48,
    .speed = fixed.sub(0.9),
    .harm = 24,
    .parry = false,
    .thrown = true,
    .leaves = .poison,
};

/// he comes running, the cleaver in the turf behind him, and winds up where he gets to
pub const sprint: mob_kind.Attack = .{
    .reach = fixed.sub(124),
    .from = fixed.sub(74),
    .rest = 200,
    .windup = 22,
    .lock = 22,
    .active = 70,
    .recover = 20,
    .speed = fixed.sub(2.4),
    .harm = 10,
    .parry = false,
    .thrown = true,
};

/// what his row's phase says: he runs or spins as he lunges, hangs in a move of his own on the
/// cleaver that bit, reels as he recovers, his head still turning
pub const Phase = enum(u8) { stalks, runs, spins, stuck, reels };

const turns = 3;
const eighths = 8;
// the way he faces each eighth of a turn, by the clock from the right; between two sides he is
// drawn from the side
pub const ways = [eighths]@Vector(2, i32){
    .{ fixed.one, 0 },  lean(1, 1),   .{ 0, fixed.one },  lean(-1, 1),
    .{ -fixed.one, 0 }, lean(-1, -1), .{ 0, -fixed.one }, lean(1, -1),
};
/// the blade's way round him, half across and half down, px
pub const blade_round = [2]i32{ 33, 21 };

/// he pulls so long, then the blade gives
pub const stuck_ticks = 36;
/// the last of them carry him back from it
pub const free_ticks = 10;
const back_step = fixed.sub(0.9);
/// undone he only reels
const reels_undone = 200;
/// the longest he waits in a move of his own, or after it
pub const longest = reels_undone;
// he comes running no nearer than this
const stops_at = fixed.sub(50);

fn lean(x: i32, y: i32) @Vector(2, i32) {
    return .{ x * fixed.sub(0.8), y * fixed.sub(0.6) };
}

pub fn phase_of(mobs: *const Mobs, i: usize) Phase {
    return @fromBackingInt(mobs.own.of(i).phase);
}

/// the ticks gone of the spin under way
pub fn spun(mobs: *const Mobs, i: usize) u16 {
    return spin.active - mobs.timer[i];
}

/// the angle of the blade that many ticks into a spin that starts and ends the way `from` does
pub fn turned_by(from: usize, gone: u16) f32 {
    const share = @as(f32, @floatFromInt(gone)) / spin.active;
    const whole: f32 = turns * eighths;
    return (@as(f32, @floatFromInt(from)) + whole * eased(share)) * std.math.tau / eighths;
}

// slow off the mark, then faster
fn eased(share: f32) f32 {
    return share * (0.55 + 0.45 * share);
}

/// the eighth a spin of his starts from and ends at: the side he strikes to
pub fn eighth_of(aim: @Vector(2, i32)) usize {
    if (@abs(aim[0]) > @abs(aim[1])) return if (aim[0] > 0) 0 else 4;
    return if (aim[1] > 0) 2 else 6;
}

/// once a spin: it met the player already
pub fn has_struck(mobs: *const Mobs, i: usize) bool {
    return mobs.own.of(i).count > 0;
}

pub fn strikes(mobs: *Mobs, i: usize) void {
    mobs.own.at(i).count = 1;
}

/// after his turn: which of his moves he is in, the way he faces as he goes round
pub fn acted(mobs: *Mobs, i: usize, event: ?entity_mob.Event) void {
    const own = mobs.own.at(i);
    const spins = mobs.pick[i] == 0;
    const phase: Phase = switch (mobs.state[i]) {
        .own => .stuck,
        .lunge => if (spins) .spins else .runs,
        .recover => if (spins) .reels else .stalks,
        .patrol, .alert, .chase, .windup, .stagger, .open, .down => .stalks,
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
    own.phase = @backingInt(phase);
    if (event == .lunge) own.count = 0;
    if (phase == .spins)
        mobs.face[i] = ways[drawn_eighth(eighth_of(mobs.aim[i]), spun(mobs, i) + 1)];
}

/// on the run after whoever stands at `at`: there, or held up, he winds up for the spin
pub fn runs_after(mobs: *Mobs, i: usize, at: @Vector(2, i32)) void {
    const to = at - mobs.feet(i);
    const there = fixed.len(to * @Vector(2, i32){ 1, row.steep }) < stops_at;
    const held_up = !mobs.walked[i] and mobs.timer[i] < sprint.active;
    if (there or held_up) {
        _ = mobs.wind_up(row, i, 0, to);
        return;
    }
    mobs.aim[i] = fixed.unit(to);
    mobs.face[i] = mobs.aim[i];
}

/// the blade is in what does not give way: a crack, and he hangs on it
pub fn bites(mobs: *Mobs, i: usize, side: usize) void {
    mobs.shield[i].crack();
    mobs.face[i] = ways[side];
    mobs.own.at(i).phase = @backingInt(Phase.stuck);
    mobs.state[i] = .own;
    mobs.timer[i] = stuck_ticks;
}

/// his own state's tick: he hangs on it, then is free of it
pub fn step(turn: act.Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    if (mobs.timer[i] < free_ticks)
        mobs.move(i, fixed.scale(mobs.face[i], -back_step), turn.solid);
    if (mobs.timer[i] > 0) return null;
    mobs.aim[i] = .{ 0, 0 };
    const undone = mobs.shield[i].hot();
    mobs.state[i] = if (undone) .recover else .chase;
    if (undone) mobs.timer[i] = reels_undone;
    return null;
}

fn drawn_eighth(from: usize, gone: u16) usize {
    const eighth = turned_by(from, gone) * eighths / std.math.tau;
    return @as(usize, @intFromFloat(@round(eighth))) % eighths;
}

/// the side his blade is stuck in, how far that is from where he should stand for it
const Bite = struct { side: usize, fit: @Vector(2, i32) };

// px about his feet the cleaver goes in at, by the side he strikes to: a box, left, top, w, h
const mouths = [_]struct { eighth: usize, box: [4]i32 }{
    .{ .eighth = 0, .box = .{ 12, -7, 16, 14 } },
    .{ .eighth = 4, .box = .{ -28, -7, 16, 14 } },
    .{ .eighth = 2, .box = .{ -8, 4, 16, 9 } },
    .{ .eighth = 6, .box = .{ -8, -15, 38, 8 } },
};
// a side counts from this much of his aim on: a sixteenth of a turn past the diagonal
const side_share = fixed.sub(0.38);
// where the thing's tile should be off his feet for the blade to be drawn in it, px; how far
// he is carried there
const edge_x = 25;
const edge_down = 8;
const edge_up = -13;
const up_right = 14;
const fit_most = 8;

/// the wall, tree or stone that stops the spin under way
pub fn bitten(
    mobs: *const Mobs,
    i: usize,
    solid: *const world_grid.Tiles.Solid,
) ?Bite {
    const feet = fixed.px(mobs.feet(i));
    var best: ?Bite = null;
    var most: i32 = side_share;
    for (mouths) |mouth| {
        const way = ways[mouth.eighth];
        const share: i32 = @intCast(@divTrunc(fixed.dot(mobs.aim[i], way), fixed.one));
        if (share < most) continue;
        const corner = feet + @Vector(2, i32){ mouth.box[0], mouth.box[1] };
        const box = [4]i32{ corner[0], corner[1], mouth.box[2], mouth.box[3] };
        const tile = world_grid.Tiles.first_solid_in(solid, box) orelse continue;
        most = share;
        best = .{ .side = mouth.eighth, .fit = fit(feet, tile, mouth.eighth) };
    }
    return best;
}

fn fit(feet: @Vector(2, i32), tile: [2]i32, side: usize) @Vector(2, i32) {
    const left = tile[0] * layout.tile_px - feet[0];
    const top = tile[1] * layout.tile_px - feet[1];
    const off: [2]i32 = switch (side) {
        0 => .{ left - edge_x, 0 },
        4 => .{ left + layout.tile_px + edge_x, 0 },
        2 => .{ 0, top - edge_down },
        6 => .{ left - up_right, top + layout.tile_px - edge_up },
        else => unreachable,
    };
    const most: @Vector(2, i32) = @splat(fit_most);
    return fixed.from_px(@max(-most, @min(most, @as(@Vector(2, i32), off))));
}

pub const sound = cue.voiced;

const home = [2]i32{ 640, 480 };
const open_ground: world_grid.Tiles.Solid = .empty;
const t = std.testing;

fn angry() Mobs {
    var mobs = Mobs.init(&.{home}, &.{.sackman});
    mobs.state[0] = .chase;
    return mobs;
}

// he after feet at `off` px from his, as the play turns him, until his phase is `phase`
fn until(mobs: *Mobs, off: [2]i32, solid: *const world_grid.Tiles.Solid, phase: Phase) !void {
    const at = mobs.feet(0) + fixed.from_px(off);
    for (0..500) |tick| {
        _ = mobs.update(0, at, @intCast(tick), solid, &open_ground);
        switch (phase_of(mobs, 0)) {
            .runs => runs_after(mobs, 0, at),
            .spins => if (bitten(mobs, 0, solid)) |bite| bites(mobs, 0, bite.side),
            .stalks, .stuck, .reels => {},
        }
        if (phase_of(mobs, 0) == phase) return;
    }
    return error.NeverCame;
}

fn wall_at(mobs: *const Mobs, off: [2]i32) world_grid.Tiles.Solid {
    const at = fixed.px(mobs.feet(0)) + @as(@Vector(2, i32), off);
    var solid: world_grid.Tiles.Solid = .empty;
    solid.set(Mobs.tile_index(.{
        @divFloor(at[0], layout.tile_px), @divFloor(at[1], layout.tile_px),
    }));
    return solid;
}

const sides = [_][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };

test "in the open he spins three turns on, reels, no crack; the spin ends as it began" {
    for (sides) |side| {
        var mobs = angry();
        const off = [2]i32{ side[0] * 40, side[1] * 24 };
        try until(&mobs, off, &open_ground, .spins);
        const eighth = eighth_of(mobs.aim[0]);
        var seen: std.StaticBitSet(eighths) = .empty;
        const from = mobs.feet(0);
        while (phase_of(&mobs, 0) == .spins) {
            seen.set(drawn_eighth(eighth, spun(&mobs, 0)));
            _ = mobs.update(0, from, 0, &open_ground, &open_ground);
        }
        try t.expectEqual(eighths, seen.count());
        try t.expect(phase_of(&mobs, 0) == .reels and mobs.shield[0].cracks == 0);
        try t.expectEqual(ways[eighth], mobs.face[0]);
        try t.expect(fixed.distance(from, mobs.feet(0)) > fixed.sub(44));
        try until(&mobs, off, &open_ground, .stalks);
    }
}

test "something solid in his way from any side holds the blade: a crack each, three undo him" {
    for (sides) |side| {
        var mobs = angry();
        for (1..4) |cracks| {
            const off = [2]i32{ side[0] * 40, side[1] * 24 };
            const solid = wall_at(&mobs, .{ side[0] * 60, side[1] * 40 });
            try until(&mobs, off, &solid, .stuck);
            try t.expectEqual(cracks, mobs.shield[0].cracks);
            try t.expectEqual(@as(entity_mob.State, .own), mobs.state[0]);
            try until(&mobs, off, &solid, if (cracks == 3) .reels else .stalks);
        }
        try t.expect(mobs.shield[0].hot());
        try t.expectEqual(entity_mob.Hit.down, mobs.hit(0, mobs.middle(0), 1, 0));
    }
}

test "from afar he runs up and winds up before who stands, blows alone never crack him" {
    var mobs = angry();
    const at = mobs.feet(0) + fixed.from_px(.{ 110, 0 });
    try until(&mobs, .{ 110, 0 }, &open_ground, .runs);
    var ran: usize = 0;
    while (phase_of(&mobs, 0) == .runs and mobs.state[0] == .lunge) : (ran += 1) {
        _ = mobs.update(0, at, 0, &open_ground, &open_ground);
        runs_after(&mobs, 0, at);
    }
    try t.expect(ran > 15 and mobs.state[0] == .windup and mobs.pick[0] == 0);
    try t.expect(fixed.distance(mobs.feet(0), at) < spin.reach);
    for (0..60) |_| _ = mobs.hit(0, at, 50, 1);
    try t.expect(mobs.alive(0) and mobs.shield[0].cracks == 0);
}
