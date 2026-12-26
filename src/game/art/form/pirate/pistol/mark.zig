//! the x on a foe: one red stroke, then the whole gold x, and what each moment does to it

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Apart = @import("Apart.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const fire_glow = @import("../gun/piece/fire_glow.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const brush = @import("brush.zig");
const stamp = @import("stamp.zig");
const Color = palette.Color;

/// strip frames from the blow to the first px of its part, and to its sparks
pub const lands_after = 4;
pub const bites_after = 6;
/// how long a part takes to lie still, how long the kept x burns back to gold
pub const lands_life = 7;
pub const kept_life = 9;
const beat_life = 3;

pub const Brand = struct {
    /// the middle of the foe as it is seen, its lift with it: 9 px over its feet, a big one's 12
    at: [2]f64,
    big: bool = false,
    /// 1 or 2
    parts: u2,
    /// strip frames since the last part showed
    since: u32,
    /// since he was chosen: about to be shot
    hot: ?u32 = null,
    /// since a last ball he lived through
    kept: ?u32 = null,
    /// since a blow on the whole x
    beat: ?u32 = null,
    /// he burns: it flickers
    burns: bool = false,
    /// strip frames, any count: it glints
    t: u32 = 0,
};

const white = [3]Color{ .snow, .snow, .snow };
const bright = [3]Color{ .snow, .snow, .sand };
const pale = [3]Color{ .snow, .sand, .sand };
const gold = [3]Color{ .snow, .sand, .red };

// half an arm of the x and how thick it is: on a small one, on a big one
const arms = [2][2]f64{ .{ 10.5, 2.4 }, .{ 11.5, 2.5 } };
// it lies still on most who wear it, or waits for its ball full grown: those are not brushed anew
const still = brushed(1, 1);
const hottest = brushed(hot_grown(hot_grows)[0], hot_grown(hot_grows)[1]);

fn brushed(comptime longer: f64, comptime thicker: f64) [2]Cross {
    @setEvalBranchQuota(1_000_000);
    return .{
        .of(arms[0][0] * longer, arms[0][1] * thicker),
        .of(arms[1][0] * longer, arms[1][1] * thicker),
    };
}

// strip frames it grows as he is chosen, and how much longer and thicker it is then
const hot_grows = 5;
fn hot_grown(since: u32) [2]f64 {
    const grown = cyborg_ink.float(@min(hot_grows, since));
    return .{ 1.1 + 0.09 * grown, 1.15 + 0.06 * grown };
}

/// over the foe; it shines by itself
pub fn draw(pen: anytype, mark: Brand) void {
    if (mark.parts == 0) return;
    const half, const thick = arms[@intFromBool(mark.big)];
    const at: [2]f64 = .{ mark.at[0], mark.at[1] - 1 };
    const spot = scraps_shape.spot(pen, at);
    const k = mark.since;
    if (mark.kept != null and mark.kept.? < kept_life) {
        cooled(spot, half, thick, mark.kept.?);
    } else if (mark.hot) |since| {
        const longer, const thicker = hot_grown(since);
        const tones = if (since < 4) bright else white;
        if (since < hot_grows) return brushes(spot, half * longer, thick * thicker, tones);
        gilt(spot, &hottest[@intFromBool(mark.big)], tones);
    } else if (mark.parts == 1) {
        first(spot, half, k);
    } else if (k < 2) {
        second(spot, half, k);
    } else if (k < lands_life) {
        const longer = ([5]f64{ 1.4, 1.4, 1.25, 1.14, 1.05 })[k - 2];
        const thicker = ([5]f64{ 1.35, 1.3, 1.2, 1.1, 1 })[k - 2];
        const tones = ([5][3]Color{ white, bright, pale, pale, gold })[k - 2];
        brushes(spot, half * longer, thick * thicker, tones);
    } else if (mark.beat != null and mark.beat.? < beat_life) {
        const longer = ([beat_life]f64{ 1.22, 1.16, 1.08 })[mark.beat.?];
        brushes(spot, half * longer, thick, bright);
    } else {
        const lit = (mark.burns and mark.t % 8 < 4) or mark.t % 26 > 22;
        gilt(spot, &still[@intFromBool(mark.big)], if (lit) pale else gold);
    }
}

// px of the widest x to each side of its middle, and the ink; of an arm as it falls in
const reach = 17;
const falls_from = 32;

fn first(spot: anytype, half: f64, since: u32) void {
    var apart: Apart = undefined;
    const pen = apart.begin(spot.at, falls_from);
    const step = @min(4, since);
    const drops = ([5]f64{ 10, 4, 0, 0, 0 })[step];
    const over: scraps_shape.Spot(@TypeOf(pen)) = .{ .pen = pen, .at = .{ 0, -drops } };
    brush.stroke(over, .{
        .slope = 1,
        .half = half * ([5]f64{ 1.8, 1.45, 1.1, 1.05, 1 })[step],
        .thick = ([5]f64{ 3.6, 3.1, 2.6, 2.2, 1.9 })[step],
        .tones = ([5][2]Color{
            .{ .snow, .snow },   .{ .snow, .snow }, .{ .snow, .sand },
            .{ .sand, .orange }, .{ .red, .red },
        })[step],
    });
    apart.lay(spot.pen);
}

fn second(spot: anytype, half: f64, since: u32) void {
    var apart: Apart = undefined;
    const pen = apart.begin(spot.at, falls_from);
    brush.stroke(pen, .{ .slope = 1, .half = half, .thick = 1.9, .tones = @splat(.red) });
    const drops = ([2]f64{ 12, 5 })[since];
    const over: scraps_shape.Spot(@TypeOf(pen)) = .{ .pen = pen, .at = .{ 0, -drops } };
    brush.stroke(over, .{
        .slope = -1,
        .half = half * ([2]f64{ 1.9, 1.5 })[since],
        .thick = ([2]f64{ 3.8, 3.3 })[since],
        .tones = @splat(.snow),
        .seed = 2,
    });
    apart.lay(spot.pen);
}

// shot through its crossing: white, a dark hole in it, gold runs out from there
fn cooled(spot: anytype, half: f64, thick: f64, since: u32) void {
    var apart: Apart = undefined;
    const pen = apart.begin(spot.at, reach + 1);
    const wide = ([kept_life]f64{ 1.36, 1.34, 1.3, 1.24, 1.18, 1.12, 1.07, 1.03, 1 })[since];
    const cold = ([kept_life]f64{ 0, 0, 0, 3, 5, 7.5, 10, 13, 99 })[since];
    var cross: Cross = undefined;
    cross.begin(half * wide, thick * wide);
    var y: i32 = -reach;
    while (y <= reach) : (y += 1) {
        var x: i32 = -reach;
        while (x <= reach) : (x += 1) {
            const own = cross.tone(x, y, gold) orelse continue;
            const far = trig.hypot(cyborg_ink.float(x), cyborg_ink.float(y));
            const hot: Color = if (far < cold + 1.6) .sand else .snow;
            pen.put(cyborg_ink.float(x), cyborg_ink.float(y), if (far < cold) own else hot);
        }
    }
    if (since <= 2) hole(pen);
    apart.lay(spot.pen);
}

fn hole(pen: Apart.Pen) void {
    var y: i32 = -2;
    while (y <= 2) : (y += 1) {
        var x: i32 = -2;
        while (x <= 2) : (x += 1) {
            const off = @abs(x) + @abs(y);
            if (off > 2) continue;
            pen.put(cyborg_ink.float(x), cyborg_ink.float(y), if (off < 2) .ink else .orange);
        }
    }
}

fn brushes(spot: anytype, half: f64, thick: f64, tones: [3]Color) void {
    var cross: Cross = undefined;
    cross.begin(half, thick);
    gilt(spot, &cross, tones);
}

// the gold x: lit from the upper left, `tones`: its lit edge, its body, its dark edge and ends; a
// row of it at a time, a px of ink round it
fn gilt(spot: anytype, cross: *const Cross, tones: [3]Color) void {
    const left = Weave.px_of(spot.at[0]) - Cross.middle;
    const top = Weave.px_of(spot.at[1]);
    const ink: @Vector(Weave.word, u8) = @splat(@backingInt(Color.ink));
    var y: i32 = -reach - 1;
    while (y <= reach + 1) : (y += 1) {
        const at = row_of(y);
        const own = cross.rows[at];
        const near = own << 1 | own >> 1 | cross.rows[at - 1] | cross.rows[at + 1];
        if (own | near == 0) continue;
        const dark = cross.darkened(y);
        const lit = cross.lit(y) & ~dark;
        var row = ink;
        for (tones, [3]u64{ lit, own & ~dark & ~lit, dark }) |tone, where| {
            const is: @Vector(Weave.word, bool) = @bitCast(where);
            row = @select(u8, is, @as(@Vector(Weave.word, u8), @splat(@backingInt(tone))), row);
        }
        Weave.put_row(spot.pen, .{ left, top + y }, own | near, &@as([Weave.word]u8, row));
    }
}

fn row_of(y: i32) usize {
    return @intCast(y + reach + 2);
}

// both arms in one piece, a bit a px, two empty rows over and under
const Cross = struct {
    rows: [2 * reach + 5]u64,
    // px from its middle, across and down together, to its dark ends
    ends: i32,

    // the bit of its middle column
    const middle = 32;

    fn of(comptime half: f64, comptime thick: f64) Cross {
        var cross: Cross = undefined;
        cross.begin(half, thick);
        return cross;
    }

    fn begin(cross: *Cross, half: f64, thick: f64) void {
        cross.rows = @splat(0);
        cross.ends = @intFromFloat(half * 1.2);
        for ([2]f64{ 1, -1 }, [2]i32{ 3, 4 }) |slope, seed| brush.stroke(cross, .{
            .slope = slope,
            .half = half,
            .thick = thick,
            .tones = @splat(.snow),
            .seed = seed,
        });
    }

    pub fn put(cross: *Cross, x: f64, y: f64, _: Color) void {
        const row: i32 = @intFromFloat(number.half_even(y));
        cross.rows[row_of(row)] |= bit(@intFromFloat(number.half_even(x)));
    }

    fn bit(x: i32) u64 {
        return @as(u64, 1) << @intCast(x + middle);
    }

    fn darkened(cross: *const Cross, y: i32) u64 {
        const row = row_of(y);
        const out = cross.ends - @as(i32, @intCast(@abs(y)));
        // the px at most `out` from the middle column
        const inside = if (out < 0) 0 else ~@as(u64, 0) >> @intCast(63 - 2 * out) <<
            @intCast(middle - out);
        return cross.rows[row] & ~(cross.rows[row + 1] & inside);
    }

    fn lit(cross: *const Cross, y: i32) u64 {
        if (y > 0) return 0;
        const row = row_of(y);
        const upper_left = ~@as(u64, 0) >> 63 - middle;
        return cross.rows[row] & ~cross.rows[row - 1] & upper_left;
    }

    fn tone(cross: *const Cross, x: i32, y: i32, tones: [3]Color) ?Color {
        if (cross.rows[row_of(y)] & bit(x) == 0) return null;
        if (cross.darkened(y) & bit(x) != 0) return tones[2];
        return tones[if (cross.lit(y) & bit(x) != 0) 0 else 1];
    }
};

/// strip frames of a part's sparks and splinters
pub const sparks_life = 30;

/// off the foe as part `part` bites into it, `up` its middle over its feet `at`
pub fn sparks(
    pen: anytype,
    at: [2]f64,
    up: f64,
    part: u2,
    which: crumbs.Which,
    age: u32,
    seed: u32,
) void {
    if (age >= sparks_life) return;
    const place: [2]f64 = .{ at[0], at[1] + 1 };
    const count = cyborg_ink.float(part);
    const burst: crumbs.Throw = .{
        .kind = if (part < 2) .ember else .goo,
        .count = 4 + 5 * @as(u32, part),
        .power = 1.6 + 0.5 * count,
        .up = up + 1,
        .lift = 1.1,
        .life = 12,
    };
    const own = crumbs.part_seed(seed, 0);
    crumbs.draw(pen, place, burst, which, age + 1, own);
    crumbs.draw(pen, place, .{
        .kind = .steel,
        .count = part,
        .power = 1.8,
        .look = .{ 0, -1 },
        .fan = 200,
        .up = up,
        .lift = 2.6,
        .life = 18,
        .rest = 8,
    }, which, age + 1, crumbs.part_seed(seed, 1));
}

/// one part over the foe's head, as the game piles its statuses: 7 x 5 px, its ink with it
pub const pip = stamp.inked(&.{ "Ws...ss", ".Ws.so.", "..sso..", ".rr.rr.", "rr...rr" });

pub const kept_glow_life = 4;

/// he lived through his last ball: the x lights the ground under him, flat, under all
pub fn kept_glow(pen: anytype, at: [2]f64, age: u32) void {
    fire_glow.draw(pen, .{ .at = at, .radius = 24, .color = .sand, .life = kept_glow_life }, age);
}

const test_mark: Brand = .{ .at = .{ 0, -9 }, .parts = 2, .since = 40 };

test "mark: every moment keeps the px compared with the picked strips' own drawing" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for ([_]bool{ false, true }) |big| for (0..30) |n| {
        const i: u32 = @intCast(n);
        var mark = test_mark;
        mark.big = big;
        mark.t = i;
        draw(pen, mark);
        mark.burns = true;
        draw(pen, mark);
        mark.beat = i;
        draw(pen, mark);
        mark.hot = i;
        draw(pen, mark);
        mark.kept = i;
        draw(pen, mark);
        for ([_]u2{ 1, 2 }) |parts| {
            draw(pen, .{ .at = .{ 0, -9 }, .big = big, .parts = parts, .since = i });
            sparks(pen, .{ 40, 60 }, 9, parts, .flying, i, i);
        }
    };
    for (0..kept_glow_life) |age| kept_glow(pen, .{ 60.4, 70.6 }, @intCast(age));
    for (pip, 0..) |row, y| for (row, 0..) |color, x| {
        pen.put(cyborg_ink.float(x), cyborg_ink.float(y), color);
    };
    try std.testing.expectEqual(@as(u64, 8779725683278129548), sum);
}
