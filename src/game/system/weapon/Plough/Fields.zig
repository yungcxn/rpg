//! the furrows his plough opened: bare till the wheat shoots up, and one day it is only straw

all: [most]Field = @splat(.{}),

const std = @import("std");
const Mobs = @import("../../../entity/Mobs.zig");
const number = @import("../../../art/base/number.zig");
const ploughshare = @import("../../../art/form/zombie/ploughshare.zig");
const plough_furrow = @import("../../../art/form/zombie/plough_furrow.zig");
const fight_form_zombie_plough = @import("../../../fight/form/zombie/plough.zig");

// the rule: Row of agent/workfiles/art/zombie/plough.py, Field of ploughwheat.py, a frame of
// theirs is two ticks; a field is seen from its own side: along it and across it, px of the
// ground along, up and down the view as well
const Fields = @This();
pub const most = 8;
const cols_most = 320;
const clods_most = 56;
const slant = ploughshare.slant;
/// parts of a px its middle is kept in
const parts = 16;

/// ticks the grass takes to close over it, and those it waits past its time
pub const closes = 60;
const late = 52;
/// ticks from the wheat's coming to where it holds who walks in
const grown_after = 20;
/// px of the ground a tick the wave of it runs, a stage of the held one more
const runs = 3.5;

pub const Clod = struct { from: i16 = 0, kind: u2 = 0, tick: u32 = 0 };
pub const Row = struct {
    seed: u8 = 0,
    /// px cut since the last clod
    run: u8 = 0,
    count: u8 = 0,
    clods: [clods_most]Clod = undefined,
};

/// it came out of him from there on, `held`: the stage let go at, 0: a tap
const Wheat = struct { tick: u32, from: f64, near: f64, held: u2 };

pub const Field = struct {
    live: bool = false,
    /// it runs up and down the view
    upright: bool = false,
    level: u2 = 1,
    /// the column kept first
    base: i32 = 0,
    from: i32 = 0,
    to: i32 = 0,
    /// px across: where it was begun, and off that a column each
    line: f64 = 0,
    middle: [cols_most]i16 = undefined,
    /// wood and water do not tear
    whole: Whole = .empty,
    rows: [plough_furrow.rows_most]Row = @splat(.{}),
    torn: u32 = 0,
    wheat: ?Wheat = null,
    /// since then the grass closes over it
    dies: ?u32 = null,
    /// stages of the held heavy its ears press up by, till the wave is there
    press: f32 = 0,
    /// whom its wheat met, and whom it held once
    met: Mobs.Set = .empty,
    met_dummy: bool = false,

    const Whole = std.StaticBitSet(cols_most);

    /// px of the world as seen into its own: along, across
    pub fn inside(field: *const Field, at: [2]f64) [2]f64 {
        return along_across(field.upright, at);
    }

    pub fn world(field: *const Field, along: f64, across: f64) [2]f64 {
        if (field.upright) return .{ across / slant, along * slant };
        return .{ along, across };
    }

    fn index(field: *const Field, col: i32) usize {
        return @intCast(col - field.base);
    }

    /// the column there, its ends past them
    pub fn nearest(field: *const Field, along: f64) i32 {
        return std.math.clamp(whole_px(along), field.from, field.to);
    }

    /// where its middle runs there
    pub fn across_at(field: *const Field, along: f64) f64 {
        const own = field.middle[field.index(field.nearest(along))];
        return field.line + @as(f64, @floatFromInt(own)) / parts;
    }

    pub fn is_whole(field: *const Field, col: i32) bool {
        return field.whole.isSet(field.index(col));
    }

    /// no wheat came out of it yet
    pub fn bare(field: *const Field) bool {
        return field.live and field.wheat == null and field.dies == null;
    }

    /// the way off the nearest of its furrows, across it
    fn beside(field: *const Field, at: [2]f64) f64 {
        const off = at[1] - field.across_at(at[0]);
        var least: f64 = std.math.inf(f64);
        for (0..plough_furrow.rows[field.level - 1]) |nth| {
            const own = off - plough_furrow.row_off(field.level, nth);
            if (@abs(own) < @abs(least)) least = own;
        }
        return least;
    }

    fn put(field: *Field, col: i32, across: f64, whole: bool) void {
        const at = field.index(col);
        field.middle[at] = @intFromFloat(@round((across - field.line) * parts));
        field.whole.setValue(at, whole);
    }

    /// on along it to there; `tears`: whether the ground at a place of the world does; false: no
    /// room is left in it
    pub fn cut(
        field: *Field,
        tick: u32,
        to: [2]f64,
        by: anytype,
        comptime tears: fn (@TypeOf(by), [2]f64) bool,
    ) bool {
        const goal = whole_px(to[0]);
        if (goal < field.base or goal >= field.base + cols_most) return false;
        field.torn = tick;
        while (goal < field.from or goal > field.to) {
            const ahead = goal > field.to;
            const end = if (ahead) field.to else field.from;
            const col = if (ahead) end + 1 else end - 1;
            const was = field.across_at(@floatFromInt(end));
            const left: f64 = @floatFromInt(@abs(goal - end));
            const across = was + (to[1] - was) / left;
            const spot = field.world(@floatFromInt(col), across);
            field.put(col, across, !tears(by, spot));
            if (ahead) field.to = col else field.from = col;
            for (field.rows[0..plough_furrow.rows[field.level - 1]]) |*row| {
                turns_out(row, field.level, col, ahead, tick);
            }
        }
        return true;
    }

    // a clod falls over beside it as soon as it is cut as long as that one is
    fn turns_out(row: *Row, level: u2, col: i32, ahead: bool, tick: u32) void {
        row.run += 1;
        const kind: u2 = if (row.count == 0)
            1
        else
            @intFromFloat(number.noise(row.count, row.seed, 4) * 3.99);
        const wide = plough_furrow.clods[level - 1][kind];
        if (row.run < wide) return;
        row.run = 0;
        if (row.count == clods_most) return;
        const from = if (ahead) col - wide + 1 else col;
        row.clods[row.count] = .{ .from = @intCast(from), .kind = kind, .tick = tick };
        row.count += 1;
    }

    /// ticks since the wheat came there, below 0: it has not yet
    pub fn age(field: *const Field, along: f64, tick: u32) f64 {
        const wheat = field.wheat orelse return -1;
        const since: f64 = @floatFromInt(tick -| wheat.tick);
        return since - (@abs(along - wheat.from) - wheat.near) / speed_of(wheat.held);
    }

    /// px off where it began the wave has come to, and had a tick before; null: it is through
    pub fn wave(field: *const Field, tick: u32) ?[2]f64 {
        const wheat = field.wheat orelse return null;
        const speed = speed_of(wheat.held);
        const now = wheat.near + @as(f64, @floatFromInt(tick -| wheat.tick)) * speed;
        if (now - speed > field.far_end(&wheat) + speed) return null;
        return .{ now - speed, now };
    }

    // px off where it began the farther end lies
    fn far_end(field: *const Field, wheat: *const Wheat) f64 {
        const ends = [2]f64{ @floatFromInt(field.from), @floatFromInt(field.to) };
        return @max(@abs(ends[0] - wheat.from), @abs(ends[1] - wheat.from));
    }

    // the tick its last ear comes up: a long one withers from the near end on, and closes once
    fn last_ear(field: *const Field, wheat: *const Wheat) u32 {
        const runs_px = field.far_end(wheat) - wheat.near;
        return wheat.tick + @as(u32, @intFromFloat(@ceil(runs_px / speed_of(wheat.held))));
    }

    /// the wave is under `at` on this tick; `reach`: px it takes along, and across it
    pub fn shoots_under(field: *const Field, tick: u32, at: [2]f64, reach: [2]f64) bool {
        const wave_now = field.wave(tick) orelse return false;
        const own = field.inside(at);
        if (own[0] < @as(f64, @floatFromInt(field.from)) - reach[0]) return false;
        if (own[0] > @as(f64, @floatFromInt(field.to)) + reach[0]) return false;
        const far = @abs(own[0] - field.wheat.?.from);
        if (far <= wave_now[0] - reach[0] or far > wave_now[1] + reach[0]) return false;
        return @abs(field.beside(own)) < reach[1] and !field.is_whole(field.nearest(own[0]));
    }

    /// px off the nearest furrow, which wheat stands in there; null: `at` is not in it
    pub fn holds(field: *const Field, tick: u32, at: [2]f64) bool {
        if (!field.live or field.dies != null) return false;
        const own = field.inside(at);
        const rim = 3;
        const in = own[0] > @as(f64, @floatFromInt(field.from + rim)) and
            own[0] < @as(f64, @floatFromInt(field.to - rim));
        if (!in or field.age(own[0], tick) <= grown_after) return false;
        return @abs(field.beside(own)) < 5 and !field.is_whole(field.nearest(own[0]));
    }

    /// the way off the nearest of its furrows, px of the world as seen
    pub fn way_in(field: *const Field, at: [2]f64) [2]f64 {
        const own = field.inside(at);
        const to = field.world(own[0], own[1] - field.beside(own));
        return .{ to[0] - at[0], to[1] - at[1] };
    }

    fn step(field: *Field, tick: u32) void {
        if (field.dies) |since| {
            if (tick -| since >= closes) field.live = false;
            return;
        }
        const wheat_at = if (field.wheat) |*wheat| field.last_ear(wheat) else field.torn;
        const until = fight_form_zombie_plough.stands[field.level - 1] + late;
        // no hold keeps it open past its press
        if (tick -| @max(wheat_at, field.torn) > until) field.dies = tick;
    }
};

fn whole_px(value: f64) i32 {
    return @intFromFloat(number.half_even(value));
}

fn speed_of(held: u2) f64 {
    return runs + @as(f64, @floatFromInt(held));
}

pub fn along_across(upright: bool, at: [2]f64) [2]f64 {
    return if (upright) .{ at[1] / slant, at[0] * slant } else at;
}

pub fn step(self: *Fields, tick: u32) void {
    for (&self.all) |*field| if (field.live) field.step(tick);
}

const Opens = struct {
    tick: u32,
    level: u2,
    upright: bool,
    /// along it, across it
    at: [2]f64,
    /// 1 or -1: the way the plough goes
    way: f64,
};

/// a furrow is torn open there: a new one, or on in a bare one that lies there already
pub fn opens(self: *Fields, how: Opens) u8 {
    const same_line = 4;
    for (&self.all, 0..) |*field, nth| {
        const other = field.upright != how.upright or field.level != how.level;
        if (!field.bare() or other) continue;
        const near = how.at[0] > @as(f64, @floatFromInt(field.from - 10)) and
            how.at[0] < @as(f64, @floatFromInt(field.to + 10));
        const has_room = room_in(field, how.way) > cols_most / 4;
        if (!near or !has_room) continue;
        if (@abs(how.at[1] - field.across_at(how.at[0])) < same_line) return @intCast(nth);
    }
    const nth = self.oldest();
    const field = &self.all[nth];
    const col = whole_px(how.at[0]);
    const before = cols_most / 4;
    // a field each: what no count reaches stays stale, else it is a kilobyte to clear
    field.live = true;
    field.upright = how.upright;
    field.level = how.level;
    field.base = if (how.way > 0) col - before else col - cols_most + before;
    field.from = col;
    field.to = col;
    field.line = how.at[1];
    field.torn = how.tick;
    field.wheat = null;
    field.dies = null;
    field.press = 0;
    field.met = .empty;
    field.met_dummy = false;
    field.put(col, how.at[1], true);
    for (&field.rows, 0..) |*row, i| {
        const salt: u32 = @truncate(i * 37);
        row.seed = @truncate((how.tick *% 31 +% salt +% nth) % 99);
        row.run = 0;
        row.count = 0;
    }
    return nth;
}

fn room_in(field: *const Field, way: f64) i32 {
    if (way > 0) return field.base + cols_most - 1 - field.to;
    return field.from - field.base;
}

// a free one, else the one that is over the soonest
fn oldest(self: *const Fields) u8 {
    var best: u8 = 0;
    var least: u32 = std.math.maxInt(u32);
    for (&self.all, 0..) |*field, nth| {
        if (!field.live) return @intCast(nth);
        const since = if (field.wheat) |wheat| @max(wheat.tick, field.torn) else field.torn;
        if (since >= least) continue;
        least = since;
        best = @intCast(nth);
    }
    return best;
}

/// the wheat comes out of every bare one, from `him` on away from him; false: there is none
pub fn sprouts(self: *Fields, tick: u32, him: [2]f64, held: u2) bool {
    var any = false;
    for (&self.all) |*field| {
        if (!field.bare()) continue;
        const from = field.inside(him)[0];
        const near = @abs(from - @as(f64, @floatFromInt(field.nearest(from))));
        field.wheat = .{ .tick = tick, .from = from, .near = near, .held = held };
        any = true;
    }
    return any;
}

pub fn any_bare(self: *const Fields) bool {
    return for (&self.all) |*field| {
        if (field.bare()) break true;
    } else false;
}

/// held: the ears of every bare one press up, `stages` far, and it does not close meanwhile
pub fn presses(self: *Fields, tick: u32, stages: f32) void {
    for (&self.all) |*field| if (field.bare()) {
        field.press = stages;
        field.torn = tick;
    };
}

pub fn lets_be(self: *Fields) void {
    for (&self.all) |*field| field.press = 0;
}

const always = struct {
    fn tears(_: void, _: [2]f64) bool {
        return true;
    }
}.tears;

fn torn_open(fields: *Fields, upright: bool, way: f64, level: u2) *Field {
    const nth = fields.opens(.{
        .tick = 10,
        .level = level,
        .upright = upright,
        .at = .{ 100, 60 },
        .way = way,
    });
    const field = &fields.all[nth];
    _ = field.cut(12, .{ 100 + 60 * way, 63 }, {}, always);
    return field;
}

test "fields: cut either way it is as long, its middle drifts over, clods lie beside all of it" {
    const t = std.testing;
    for ([_]bool{ false, true }) |upright| for ([_]f64{ 1, -1 }) |way| for (1..4) |level| {
        var fields: Fields = .{};
        const field = torn_open(&fields, upright, way, @intCast(level));
        try t.expectEqual(60, field.to - field.from);
        try t.expectApproxEqAbs(63, field.across_at(100 + 60 * way), 0.1);
        try t.expectApproxEqAbs(60, field.across_at(100), 0.1);
        for (field.rows[0..plough_furrow.rows[level - 1]]) |*row| {
            var covered: i32 = 0;
            for (row.clods[0..row.count]) |*clod| {
                const wide = plough_furrow.clods[level - 1][clod.kind];
                try t.expect(clod.from >= field.from and clod.from + wide <= field.to + 1);
                covered += wide;
            }
            try t.expect(covered > 60 - 14 and covered <= 60);
        }
        // the same line again goes on in it, a line beside it is a new one
        const again: Opens = .{
            .tick = 20,
            .level = @intCast(level),
            .upright = upright,
            .at = .{ 100 + 50 * way, 62 },
            .way = way,
        };
        try t.expectEqual(0, fields.opens(again));
        var other = again;
        other.at[1] = 80;
        try t.expectEqual(1, fields.opens(other));
    };
}

test "fields: the wave runs away from him, meets each place once and takes who walks in later" {
    const t = std.testing;
    var fields: Fields = .{};
    const field = torn_open(&fields, false, 1, 1);
    try t.expect(fields.sprouts(100, .{ 170, 60 }, 0));
    try t.expect(!fields.sprouts(101, .{ 170, 60 }, 0));
    var met = [_]u32{ 0, 0 };
    var ticks = [_]u32{ 0, 0 };
    for (100..160) |tick| for ([_]f64{ 150, 110 }, &met, &ticks) |x, *own, *at| {
        if (!field.shoots_under(@intCast(tick), .{ x, 62 }, .{ 0, 6 })) continue;
        own.* += 1;
        at.* = @intCast(tick);
    };
    try t.expectEqual([2]u32{ 1, 1 }, met);
    try t.expect(ticks[0] < ticks[1]);
    try t.expect(!field.holds(ticks[1], .{ 110, 61 }));
    try t.expect(field.holds(ticks[1] + 30, .{ 110, 61 }));
    try t.expect(!field.holds(ticks[1] + 30, .{ 110, 75 }));
}

test "fields: bare or grown it is over in its time, the grass closes over it, the ninth takes one" {
    const t = std.testing;
    const stands = fight_form_zombie_plough.stands;
    for (1..4) |level| for ([_]bool{ false, true }) |grown| {
        var fields: Fields = .{};
        const field = torn_open(&fields, false, 1, @intCast(level));
        if (grown) _ = fields.sprouts(20, .{ 170, 60 }, 1);
        // the wave has run through all 60 px of it by then
        const from: u32 = if (grown) 20 + @as(u32, @ceil(60 / speed_of(1))) else 12;
        fields.step(from + stands[level - 1]);
        try t.expectEqual(null, field.dies);
        const over = from + stands[level - 1] + late + 1;
        fields.step(over);
        try t.expect(field.dies != null and field.live);
        fields.step(over + closes);
        try t.expect(!field.live);
    };
    var fields: Fields = .{};
    for (0..most + 1) |nth| {
        const i: f64 = @floatFromInt(nth);
        const at = [2]f64{ 100, 40 * i };
        const own = fields.opens(.{
            .tick = @intCast(nth),
            .level = 1,
            .upright = false,
            .at = at,
            .way = 1,
        });
        try t.expectEqual(nth % most, own);
    }
}
