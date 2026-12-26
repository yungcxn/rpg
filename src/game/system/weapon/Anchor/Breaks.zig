//! what the anchor has broken, thrown up and struck lately, for the drawing: which, where, when

const std = @import("std");
const hole = @import("../../../art/form/pirate/anchor/hole.zig");
const splash = @import("../../../art/form/pirate/anchor/splash.zig");
const clods = @import("../../../art/form/pirate/anchor/clods.zig");
const slap = @import("../../../art/form/pirate/anchor/slap.zig");
const wreck = @import("../../../art/form/pirate/anchor/wreck.zig");
const chain = @import("../../../art/form/pirate/anchor/chain.zig");

const Breaks = @This();

const most = 64;
const frame_ticks = 2;

pub const Kind = enum {
    /// the ground broken open: cracks, sods on edge, what flies out; its size, its stage's look
    hole,
    /// a column out of the hole as it springs, its size, `tall`
    column,
    /// a throw of water, weed or earth: a new stage, the wave
    splash,
    /// a slab of turf on edge
    slab,
    /// bits a jerk or a landing throws
    dirt,
    dust,
    /// a ring through the grass
    shock,
    /// the iron on a struck body, and the scraps that fly off it
    strike,
    scrap,
    /// three more links light up by his hand
    links,
    /// the wreck of the third stage
    wreck,
};

pub const Mark = struct {
    live: bool = false,
    kind: Kind,
    // the tick it begins, `leave` sets it
    tick: u32 = 0,
    at: [2]f32,
    up: f32 = 0,
    /// the way it goes, `one` long
    look: [2]f32 = .{ 1, 0 },
    level: u2 = 1,
    /// 0: dry whatever the level (the sink); a splash: the wave that ends the whirl
    stage: u2 = 0,
    size: f32 = 1,
    tall: f32 = 1,
    /// bits, tongues or sods, by its kind
    count: u8 = 0,
    /// how hard a throw goes: scrap, dirt
    power: f32 = 1,
    /// strip frames a slab stands, 0: the kind's own
    life: u8 = 0,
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
        if (mark.life > 0) return mark.life;
        return switch (mark.kind) {
            .hole => hole.life,
            .column => splash.column_life + splash.drops_life,
            .splash => splash.drops_life,
            .slab => 32,
            .dirt => 24,
            .dust => clods.dust_life,
            .shock => clods.shock_life,
            .strike => slap.tongues_life,
            .scrap => slap.scrap_life,
            .links => chain.sparks_life,
            .wreck => wreck.life,
        };
    }
};

list: [most]Mark = @splat(.{ .kind = .hole, .at = .{ 0, 0 } }),
// how many were left so far: no two of them look alike
count: u32 = 0,

/// `mark` begins `wait` ticks from `now`; full: the one that began first goes
pub fn leave(marks: *Breaks, now: u32, wait: u32, mark: Mark) void {
    var slot = &marks.list[0];
    for (&marks.list) |*one| {
        if (one.over(now)) {
            slot = one;
            break;
        }
        if (one.tick < slot.tick) slot = one;
    }
    slot.* = mark;
    slot.live = true;
    slot.tick = now + wait;
    slot.seed = marks.count;
    marks.count +%= 1;
}

pub fn any(marks: *const Breaks, now: u32) bool {
    for (&marks.list) |*mark| if (!mark.over(now)) return true;
    return false;
}

pub fn clear(marks: *Breaks) void {
    for (&marks.list) |*mark| mark.live = false;
}

test "marks: each lives as long as its drawing, a full list gives up the oldest" {
    const t = std.testing;
    var marks: Breaks = .{};
    for (std.enums.values(Kind)) |kind| {
        marks.clear();
        marks.leave(100, 6, .{ .kind = kind, .at = .{ 0, 0 } });
        const mark = &marks.list[0];
        try t.expectEqual(null, mark.age(105));
        try t.expectEqual(0, mark.age(106));
        const ends = 106 + mark.lasts() * frame_ticks;
        try t.expectEqual(mark.lasts() - 1, mark.age(ends - 1));
        try t.expectEqual(null, mark.age(ends));
        try t.expect(!mark.over(ends - 1) and mark.over(ends));
    }
    marks.clear();
    marks.leave(0, 0, .{ .kind = .slab, .at = .{ 0, 0 }, .life = 13 });
    try t.expect(marks.any(12 * frame_ticks) and !marks.any(13 * frame_ticks));
    marks.clear();
    for (0..most + 1) |k| {
        marks.leave(@intCast(k), 0, .{ .kind = .hole, .at = .{ @floatFromInt(k), 0 } });
    }
    try t.expectEqual(most, marks.list[0].at[0]);
    try t.expectEqual(1, marks.list[1].at[0]);
}
