//! he lived through the skull: he burns, tongues off his back and his flanks, no two frames alike

const std = @import("std");
const palette = @import("palette");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Apart = @import("Apart.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const soft = @import("../gun/piece/soft.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const Drifting = @import("Drifting.zig");
const Color = palette.Color;

const Blaze = @This();

/// where he is, his lift with it
at: [2]f64,
body: *const Body,
big: bool = false,
/// he is seen the other way round than his body was measured
left: bool = false,
/// how high he is squashed, 1: he is not
squashed: f64 = 1,

pub const widest = 13;

/// the outline of a foe's own walking picture, px from his feet, as it is now: whole, or broken
pub const Body = struct {
    /// its highest px of each column from -13 to 13; null: none there
    tops: [2 * widest + 1]?i8,
    /// its outer px of the rows `flanks_of` names
    flanks: [flank_rows]?[2]i8,

    fn crown(body: *const Body) f64 {
        var top: i8 = 0;
        for (body.tops) |own| top = @min(top, own orelse 0);
        return -cyborg_ink.float(top);
    }
};

const flank_rows = 3;

/// the rows his flanks burn at
pub fn flanks_of(big: bool) [flank_rows]?i8 {
    return if (big) .{ -18, -13, -8 } else .{ -14, -8, null };
}

// px round the middle of him his fire takes, its ink with it
fn room(blaze: *const Blaze, highest: f64) usize {
    var most = @max(blaze.body.crown() * 0.5 + highest + 6, widest + 2);
    for (blaze.body.flanks) |sides| for (sides orelse continue) |px| {
        most = @max(most, @abs(cyborg_ink.float(px)) + 4);
    };
    return @min(Apart.widest, number.count_of(most));
}

// drawn from his feet on a sheet round his middle
const Raised = struct {
    pen: Apart.Pen,
    by: f64,

    fn put(raised: Raised, x: f64, y: f64, color: Color) void {
        raised.pen.put(x, y - raised.by, color);
    }
};

/// over him, the x lies over it. `age`: since he caught fire; `t`: any count
pub fn draw(blaze: *const Blaze, pen: anytype, age: u32, t: u32) void {
    const grown = @min(1, cyborg_ink.float(age) * 0.2);
    const time = cyborg_ink.float(t);
    const spot = scraps_shape.spot(pen, blaze.at);
    var apart: Apart = undefined;
    const highest: f64 = if (blaze.big) 12 else 8;
    // even: a half goes to the same px as from his feet
    const middle = -2 * @ceil(blaze.body.crown() * 0.25);
    const shape: Raised = .{
        .pen = apart.begin(.{ spot.at[0], spot.at[1] + middle }, blaze.room(highest)),
        .by = middle,
    };
    const per_highest = 1 / highest;
    const mirror: f64 = if (blaze.left) -1 else 1;
    // never up into the sign over his head
    const sign = blaze.body.crown() + 1;
    var back: soft.Row = .init(time * 1.1, 7);
    const reach: i32 = if (blaze.big) widest else 9;
    var column = -reach;
    while (column <= reach) : (column += 1) {
        const x = cyborg_ink.float(column);
        const own: usize = @intCast(widest + if (blaze.left) -column else column);
        const top = number.half_even(cyborg_ink.float(blaze.body.tops[own] orelse continue) *
            blaze.squashed);
        const off = x * (1.0 / 15.0);
        var high = grown * highest * @max(0, back.at(x * 1.5 + 40) * 1.7 - 0.45) * (1 - off * off);
        if (@abs(x) < 7) high *= @min(1, @max(0, top + sign) * per_highest);
        const per = 1 / (high + 2.1);
        for (0..number.count_of(high) + 3) |i| {
            const lit = cyborg_ink.float(i) * per;
            shape.put(x, top + 2 - cyborg_ink.float(i), heat(lit));
        }
    }
    for (flanks_of(blaze.big), blaze.body.flanks) |row, sides| {
        const y = cyborg_ink.float(row orelse continue);
        const outer = sides orelse continue;
        for ([2]f64{ 1, -1 }) |side| {
            const lick = soft.at(y * 2 + 9 * side, time * 0.8, 5) * 9 - 3;
            const px = outer[@intFromBool(side * mirror > 0)];
            const x = cyborg_ink.float(px) * mirror;
            for (0..number.count_of(grown * @max(0, lick))) |i| {
                const out = x + side * cyborg_ink.float(@min(2, i / 2));
                const down = number.half_even(y * blaze.squashed) - cyborg_ink.float(i);
                shape.put(out, down, switch (i) {
                    0 => .snow,
                    1 => .sand,
                    2, 3 => .orange,
                    else => .red,
                });
                shape.put(out - side, down, if (i < 2) .sand else .orange);
            }
        }
    }
    apart.lay(spot.pen);
}

fn heat(share: f64) Color {
    if (share < 0.22) return .snow;
    if (share < 0.5) return .sand;
    return if (share < 0.8) .orange else .red;
}

/// one ember up off him, a new one every `every` frames
pub const every = 3;
pub const ember_life = 21;

/// `at` where he stood, `up` 8 px over his middle as it came off
pub fn ember(pen: anytype, at: [2]f64, up: f64, which: crumbs.Which, age: u32, seed: u32) void {
    if (age >= ember_life) return;
    var rolls: number.Rolls = .init(seed);
    const mote: Drifting = .{
        .at = .{ at[0] + rolls.between(-9, 9), at[1] + 1 + rolls.between(-1, 1) },
        .up = up + rolls.between(-3, 3),
        .drift = .{ rolls.between(-0.2, 0.2) - 0.1, 0 },
        .rise = 0.8 * rolls.between(0.6, 1.3),
        .life = @intCast(number.count_of(18 * rolls.between(0.6, 1.2))),
        .phase = rolls.unit() * 6,
        .keeps = 0.985,
        .sways = 0.35,
        .colors = &.{ .snow, .sand, .sand, .orange, .orange, .orange, .red },
        .shape = .flake,
    };
    mote.draw(pen, which, age + 1);
}

const test_body: Body = .{
    .tops = .{
        null, null, null, null, -6,  -9,  -12, -13, -14, -14,  -14,  -14,  -14,  -14,
        -14,  -14,  -14,  -14,  -14, -13, -12, -9,  -6,  null, null, null, null,
    },
    .flanks = .{ .{ -4, 5 }, .{ -8, 9 }, null },
};

test "blaze: fire and embers keep the px compared with the picked strips' own drawing" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (0..30) |n| for ([_]bool{ false, true }) |left| {
        const age: u32 = @intCast(n);
        const blaze: Blaze = .{ .at = .{ 60.4, 70.6 }, .body = &test_body, .left = left };
        blaze.draw(pen, age, age);
        ember(pen, blaze.at, 17, .flying, age, 5);
    };
    try std.testing.expectEqual(@as(u64, 7801243704703901360), sum);
}

test "blaze: on a foe 90 px tall it burns to its crown and stays under the sign over it" {
    const Rows = struct {
        count: *[128]u32,
        pub fn put(rows: @This(), _: f64, y: f64, _: Color) void {
            rows.count[@intFromFloat(-y)] += 1;
        }
    };
    var body = test_body;
    for (&body.tops) |*top| if (top.*) |*own| {
        own.* = -90;
    };
    const blaze: Blaze = .{ .at = .{ 0, 0 }, .body = &body, .big = true };
    var count: [128]u32 = @splat(0);
    for (0..20) |t| blaze.draw(Rows{ .count = &count }, 9, @intCast(t));
    try std.testing.expect(count[88] > 100);
}
