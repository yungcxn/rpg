//! what the gun has torn, lit and thrown up lately, for the drawing: where, which, since when

const std = @import("std");
const muzzle = @import("../../../art/form/pirate/gun/muzzle.zig");
const outburst = @import("../../../art/form/pirate/gun/outburst.zig");
const gun_crown = @import("../../../art/form/pirate/gun/crown.zig");
const furrow = @import("../../../art/form/pirate/gun/furrow.zig");
const leap_fire = @import("../../../art/form/pirate/gun/leap_fire.zig");
const Scar = @import("../../../art/form/pirate/gun/Scar.zig");
const loads_out = @import("../../../art/form/pirate/gun/loads_out.zig");
const struck_foe = @import("../../../art/form/pirate/gun/struck_foe.zig");
const swing = @import("../../../art/form/pirate/gun/swing.zig");

const Marks = @This();

/// the third level's whole volley into a crowd of eight, on the stamp's own marks
const most = 64;
// two ticks a strip frame
const frame_ticks = 2;

pub const Kind = enum {
    /// the muzzle's fire; the leap's up or down the field, under his body
    blast,
    leap_fire,
    /// the shove's wedge of air
    rush,
    /// on a struck body
    strike,
    /// a load slides home in the barrel
    seat,
    /// the leap's rags of air
    wake,
    /// earth thrown up, the hole it leaves
    crown,
    /// what lies torn after a shot, his heels, the leap; burnt where the leap began
    scar,
    plough,
    furrow,
    scorch,
    /// the grass a chain mows on its way, the earth where a shard ends
    turf,
    dirt,
    /// the ground goes off under him, its own crown in it
    burst,
    /// a tuft on fire
    burning,
};

/// `look`: the way it goes, `one` long
pub const Mark = struct {
    live: bool = false,
    kind: Kind,
    // the tick it begins, `leave` sets it
    tick: u32 = 0,
    at: [2]f32,
    up: f32 = 0,
    look: [2]f32 = .{ 1, 0 },
    /// 1 to 3
    level: u2 = 1,
    /// the burst's, from 1
    stage: u2 = 1,
    /// a scorch's: px to each side
    size: f32 = 1,
    /// px it is long
    far: f32 = 0,
    /// a tuft's fire: px high
    high: f32 = 0,
    /// strip frames a tuft burns, a chain flies, a furrow opens
    life: u16 = 0,
    /// a plough's: dug in behind the gun, not thrown
    braced: bool = false,
    /// a blast's
    smokes: bool = false,
    seed: u32 = 0,

    /// strip frames it is old, null: not yet or no more
    pub fn age(mark: *const Mark, tick: u32) ?u32 {
        if (!mark.live or tick < mark.tick) return null;
        const passed = (tick - mark.tick) / frame_ticks;
        return if (passed < mark.lasts()) passed else null;
    }

    fn over(mark: *const Mark, tick: u32) bool {
        return !mark.live or tick >= mark.tick + mark.lasts() * frame_ticks;
    }

    // strip frames until the last px of its drawing is gone
    fn lasts(mark: *const Mark) u32 {
        const level = mark.level - 1;
        return switch (mark.kind) {
            .blast => if (mark.smokes) muzzle.smoke_life[level] else muzzle.embers_life[level],
            .leap_fire => leap_fire.smoke_life,
            .rush => swing.rush_life,
            .strike => struck_foe.sparks_life,
            .seat => gun_crown.seat_life,
            .wake => leap_fire.wake_life,
            .crown => gun_crown.lies_life,
            .scar => if (mark.level == 3) Scar.fires_life else Scar.life,
            .plough => furrow.plough_life,
            .furrow => furrow.torn_life,
            .scorch => outburst.scorch_life,
            .turf => mark.life + loads_out.turf_life,
            .dirt => loads_out.dirt_life,
            .burst => @max(outburst.lies_life, outburst.stands_life),
            .burning => mark.life + struck_foe.ash_life,
        };
    }
};

list: [most]Mark = @splat(.{ .kind = .blast, .at = .{ 0, 0 } }),
// how many were left so far: no two of them are torn alike
count: u32 = 0,

/// `mark` begins `wait` ticks from `now`; full: the one that began first goes. its seed
pub fn leave(marks: *Marks, now: u32, wait: u32, mark: Mark) u32 {
    var slot = &marks.list[0];
    for (&marks.list) |*one| {
        if (one.over(now)) {
            slot = one;
            break;
        }
        if (one.tick < slot.tick) slot = one;
    }
    const seed = marks.count;
    slot.* = mark;
    slot.live = true;
    slot.tick = now + wait;
    slot.seed = seed;
    marks.count +%= 1;
    return seed;
}

/// the chain of `seed` ends here: it mows no further
pub fn mown(marks: *Marks, seed: u32, now: u32) void {
    for (&marks.list) |*mark| {
        if (!mark.live or mark.kind != .turf or mark.seed != seed) continue;
        mark.life = @min(mark.life, @as(u16, @intCast((now - mark.tick) / frame_ticks)));
    }
}

/// the leap ends here: its furrow opens no further, no tuft ahead of him catches fire
pub fn halts(marks: *Marks, now: u32) void {
    for (&marks.list) |*mark| {
        if (!mark.live) continue;
        if (mark.kind == .furrow) {
            const passed: u16 = @intCast(@min(furrow.opened, (now - mark.tick) / frame_ticks));
            mark.life = @min(mark.life, passed);
        }
        if (mark.kind == .burning and mark.tick > now) mark.live = false;
    }
}

pub fn clear(marks: *Marks) void {
    for (&marks.list) |*mark| mark.live = false;
}

test "marks: each lives as long as its drawing, a full list gives up the oldest" {
    const t = std.testing;
    var marks: Marks = .{};
    for (std.enums.values(Kind)) |kind| for (1..4) |level| {
        marks.clear();
        _ = marks.leave(100, 6, .{ .kind = kind, .at = .{ 0, 0 }, .level = @intCast(level) });
        const mark = &marks.list[0];
        try t.expectEqual(null, mark.age(105));
        try t.expectEqual(0, mark.age(106));
        const ends = 106 + mark.lasts() * frame_ticks;
        try t.expectEqual(mark.lasts() - 1, mark.age(ends - 1));
        try t.expectEqual(null, mark.age(ends));
        try t.expect(!mark.over(ends - 1) and mark.over(ends));
    };
    marks.clear();
    for (0..most + 1) |k| {
        const at = [2]f32{ @floatFromInt(k), 0 };
        _ = marks.leave(@intCast(k), 0, .{ .kind = .crown, .at = at });
    }
    try t.expectEqual(most, marks.list[0].at[0]);
    try t.expectEqual(1, marks.list[1].at[0]);
}

test "marks: the leap's furrow is laid at the shot, a wall ends it and the fires ahead" {
    const t = std.testing;
    const test_gun = @import("../test_gun.zig");
    const game_overworld = @import("../../../overworld.zig");
    const fixed = @import("engine:fixed.zig");
    var fires: [2]usize = .{ 0, 0 };
    for (&fires, [_]bool{ false, true }) |*burn, walled| {
        var game = test_gun.gunner(3);
        const by = fixed.px(game.player.feet_middle()) + @Vector(2, i32){ 40, 0 };
        if (walled) game.solid.set(game_overworld.tile_index(by));
        test_gun.ticks(&game, test_gun.heavy, 1);
        test_gun.ticks(&game, .empty, 28);
        const marks = &game.runs.gun.marks;
        const torn = for (&marks.list) |*mark| {
            if (mark.live and mark.kind == .furrow) break mark;
        } else return error.NoFurrow;
        try t.expectEqual(furrow.opened, torn.life);
        test_gun.ticks(&game, .empty, 50);
        try t.expectEqual(walled, torn.life < furrow.opened);
        for (&marks.list) |*mark| burn.* += @intFromBool(mark.live and mark.kind == .burning);
    }
    try t.expectEqual(6, fires[0]);
    try t.expect(fires[1] < 6);
}
