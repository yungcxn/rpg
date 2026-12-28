//! a small foe its ball killed: apart along the x in four, red where it was cut, or into the grave

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const layout = @import("engine:shader/layout.zig");
const number = @import("../../../base/number.zig");
const BodyPx = @import("../../../base/BodyPx.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const Tumble = @import("Tumble.zig");
const Turns = @import("Turns.zig");
const underfoot = @import("underfoot.zig");

pub const Foe = struct {
    /// his own picture, the middle of his feet on 0, 0
    body: layout.Sprite,
    /// of that picture: `cut_up`
    cuts: *const [4]Quarter,
    /// the ground under him, how high he is over it
    at: [2]f64,
    up: f64 = 0,
    /// the way of the shot
    look: [2]f64,
};

/// what of a picture lies over, under, left and right of the x, known before anybody is shot
pub const Quarter = struct {
    which: u2,
    count: u16 = 0,
    // the px it is in, from the picture's upper left
    from: [2]u8 = @splat(std.math.maxInt(u8)),
    to: [2]u8 = @splat(0),
    // its own middle, and the middle of the x
    middle: [2]i16 = @splat(0),
    cross: [2]i16,
    /// as it flies, round its own middle
    turns: Turns = .none,
};

/// of one that is never cut
pub const uncut: [4]Quarter = @splat(.{ .which = 0, .cross = @splat(0) });

/// for a picture with its feet on 0, 0, the middle of the x `middle` px over them; at comptime
pub fn cut_up(comptime body: layout.Sprite, comptime middle: f64) [4]Quarter {
    @setEvalBranchQuota(1_000_000);
    const px: BodyPx = .of(body);
    const picture = px.picture();
    const cross = [2]i16{ @intFromFloat(-px.corner[0]), @intFromFloat(-middle - px.corner[1]) };
    var out: [4]Quarter = undefined;
    for (&out, 0..) |*quarter, which| {
        quarter.* = .{ .which = which, .cross = cross };
        // a bit a px: his own, the other quarters'
        var own: [px.h]@Int(.unsigned, px.w) = undefined;
        var others = own;
        var sums = [2]u32{ 0, 0 };
        for (picture, &own, &others, 0..) |colors, *bits, *rest, y| {
            const seen = BodyPx.shown(colors);
            bits.* = seen & held(px.w, which, cross, y);
            rest.* = seen & ~bits.*;
            if (bits.* == 0) continue;
            const n = @popCount(bits.*);
            quarter.count += n;
            quarter.from = .{ @min(quarter.from[0], @ctz(bits.*)), @min(quarter.from[1], y) };
            quarter.to = .{ @max(quarter.to[0], px.w - 1 - @clz(bits.*)), y };
            sums[1] += y * n;
            var left = bits.*;
            while (left != 0) : (left &= left - 1) sums[0] += @ctz(left);
        }
        for (&quarter.middle, sums) |*of_him, sum| {
            const all: f64 = @floatFromInt(sum);
            of_him.* =
                @intFromFloat(number.half_even(all / @max(1, cyborg_ink.float(quarter.count))));
        }
        quarter.turns = piece(picture, own, others, quarter.*);
    }
    return out;
}

// the px of row y that are in quarter `which`, a bit each: over it and under it where the way from
// the x is steep, left and right of it where it is flat
fn held(comptime wide: usize, which: u2, cross: [2]i16, y: i32) @Int(.unsigned, wide) {
    const across = std.simd.iota(i32, wide) - @as(@Vector(wide, i32), @splat(cross[0]));
    const down = y - cross[1];
    const four: @Vector(wide, u32) = @splat(4);
    const steep: @Int(.unsigned, wide) =
        @bitCast(@abs(across) * four <= @as(@Vector(wide, u32), @splat(5 * @abs(down))));
    const left: @Int(.unsigned, wide) = @bitCast(across < @as(@Vector(wide, i32), @splat(0)));
    return switch (which) {
        0 => if (down < 0) steep else 0,
        1 => if (down < 0) 0 else steep,
        2 => ~steep & left,
        3 => ~steep & ~left,
    };
}

// a quarter in the picture's own px, red where it was cut, a line of ink past the cut
fn piece(
    comptime picture: anytype,
    comptime own: anytype,
    comptime others: anytype,
    comptime quarter: Quarter,
) Turns {
    if (quarter.count == 0) return .none;
    const high = quarter.to[1] - quarter.from[1] + 3;
    const wide = quarter.to[0] - quarter.from[0] + 3;
    const left = @as(i32, quarter.from[0]) - 1;
    const top = @as(i32, quarter.from[1]) - 1;
    var cells: [high][wide]palette.Color = @splat(@splat(.clear));
    for (&cells, 0..) |*row, j| {
        const y = top + @as(i32, j);
        const cut = row_at(own, y) & beside(others, y);
        const line = row_at(others, y) & beside(own, y);
        for (row, 0..) |*cell, i| {
            const x = left + @as(i32, i);
            if (x < 0 or x >= @bitSizeOf(@TypeOf(cut))) continue;
            const bit = 1 << x;
            if (line & bit != 0) cell.* = .ink;
            if (row_at(own, y) & bit == 0) continue;
            cell.* = if (cut & bit != 0) .red else @fromBackingInt(picture[y][x]);
        }
    }
    return .of(&cells, .{ quarter.middle[0] - left, quarter.middle[1] - top });
}

// the px with one of `rows` over, under, left or right of them
fn beside(rows: anytype, y: i32) @TypeOf(rows[0]) {
    const own = row_at(rows, y);
    return own << 1 | own >> 1 | row_at(rows, y - 1) | row_at(rows, y + 1);
}

fn row_at(rows: anytype, y: i32) @TypeOf(rows[0]) {
    return if (y < 0 or y >= rows.len) 0 else rows[y];
}

// fewer px are no piece of him
const least = 4;
/// strip frames until the last of it is gone, shot out of the air as high as a ball lifts him
pub const life = 63;
/// strip frames he still stands whole after the ball, before a grave takes him longer
pub const whole_for = 3;
pub const sinks_after = 4;

/// shot dead, still in one piece: from the second frame on dark all over but his outline
pub fn stands_dark(on: anytype, foe: *const Foe, age: u32) void {
    const pen = cyborg_ink.in_light(on, &.{});
    var body: BodyPx = .of(foe.body);
    while (body.next()) |px| {
        const keeps = age == 0 or px.color == .ink;
        pen.put(foe.at[0] + px.x, foe.at[1] + px.y - foe.up, if (keeps) px.color else .wine);
    }
}

/// lit by the hour
pub fn draw(on: anytype, foe: *const Foe, which: crumbs.Which, age: u32, seed: u32) void {
    if (age >= life) return;
    const pen = cyborg_ink.in_light(on, &.{});
    const body: BodyPx = .of(foe.body);
    for (foe.cuts) |*quarter| {
        if (quarter.count < least) continue;
        const place = thrown(foe, &body, quarter, seed).after(which, age + 1) orelse continue;
        place.lay(pen, &quarter.turns);
    }
}

/// under what flies of him, flat
pub fn shade(pen: anytype, foe: *const Foe, age: u32, seed: u32) void {
    if (age >= life) return;
    const body: BodyPx = .of(foe.body);
    for (foe.cuts) |*quarter| {
        if (quarter.count < least) continue;
        const place = thrown(foe, &body, quarter, seed).flight.after(age + 1);
        if (place.lain != null or place.up >= underfoot.highest) continue;
        const wide = cyborg_ink.float(quarter.to[0] - quarter.from[0]);
        underfoot.oval(pen, place.at, @floor(wide * 0.5));
    }
}

// none is thrown back at him who shot
fn thrown(foe: *const Foe, body: *const BodyPx, quarter: *const Quarter, seed: u32) Tumble {
    var rolls: number.Rolls = .init(seed);
    const along, const aside, const rise, const spin = @as([4]f64, switch (quarter.which) {
        0 => .{
            rolls.between(0.6, 1.5),
            0,
            rolls.between(1.4, 2.1),
            if (seed % 2 == 0) 0.3 else -0.24,
        },
        1 => .{ 0.5, 0, 1.2, 0 },
        2 => .{ 1.05, -1.55, 1.8, -0.16 },
        3 => .{ 1.05, 1.55, 1.9, 0.2 },
    });
    const back = foe.look[0] + foe.look[1] < 0;
    const from = [2]f64{
        cyborg_ink.float(quarter.middle[0]) + body.corner[0],
        cyborg_ink.float(quarter.middle[1]) + body.corner[1],
    };
    return .{
        .flight = .{
            .at = .{
                foe.at[0] + from[0],
                foe.at[1] + @as(f64, if (quarter.which == 1) 1 else 0),
            },
            .up = foe.up - from[1],
            .drift = .{ aside + foe.look[0] * along, foe.look[1] * along * 0.55 },
            .rise = rise,
            .falls = 0.3,
            .bounce = .{ .from = Tumble.bounce.from, .back = 0.25, .on = Tumble.bounce.on },
        },
        .spin = if (back and quarter.which == 0) -spin else spin,
        .rest = 18,
    };
}

pub const sink_life = 11;

/// down into the pit, over it: it closes round him; lit by the hour
pub fn sink(on: anytype, foe: *const Foe, age: u32) void {
    if (age >= sink_life) return;
    const pen = cyborg_ink.in_light(on, &.{});
    const k = cyborg_ink.float(age);
    const under = @max(0, k - 2);
    const sunk = under * under * 0.55 - foe.up * (1 - @min(1, k / 3));
    const shakes = if (age > 2) number.half_even(trig.sin(k * 1.9)) else 0;
    var body: BodyPx = .of(foe.body);
    while (body.next()) |px| {
        if (px.y + sunk > 3 - @abs(px.x) * 0.12) continue;
        pen.put(foe.at[0] + px.x + shakes, foe.at[1] + 1 + number.half_even(px.y + sunk), px.color);
    }
}

const here: [2]f64 = .{ 60, 70 };

// a block of the sheet's crab, its feet on 0, 0
fn test_foe(cuts: *[4]Quarter, look: [2]f64) Foe {
    const art_mob_crab = @import("../../../mob/crab.zig");
    const cell = @import("engine:sheet/cell.zig");
    const strip = comptime art_mob_crab.walk.get(.right);
    const body = comptime cell.sprite(-16, -32, strip.cell(0), strip.w, strip.h);
    cuts.* = comptime cut_up(body, 9);
    return .{ .body = body, .cuts = cuts, .at = here, .look = look };
}

const Counted = struct {
    n: *[2]usize,
    pub fn put(on: Counted, _: f64, y: f64, color: palette.Color) void {
        on.n[@intFromBool(color == .red)] += 1;
        std.debug.assert(y <= here[1] + 3);
    }
};

test "quarters: whole px of him in four, cut red, gone at their time, no px under the ground" {
    const t = std.testing;
    for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |look| {
        var cuts: [4]Quarter = undefined;
        const foe = test_foe(&cuts, look);
        var whole: usize = 0;
        var body: BodyPx = .of(foe.body);
        while (body.next()) |_| whole += 1;
        var parts: usize = 0;
        for (&cuts) |*quarter| parts += quarter.count;
        try t.expectEqual(whole, parts);

        var n = [2]usize{ 0, 0 };
        draw(Counted{ .n = &n }, &foe, .flying, 0, 3);
        try t.expect(n[1] > 12 and n[0] + n[1] >= whole);
        n = .{ 0, 0 };
        for ([_]crumbs.Which{ .flying, .lying }) |which|
            draw(Counted{ .n = &n }, &foe, which, life, 3);
        shade(Counted{ .n = &n }, &foe, life, 3);
        try t.expectEqual(0, n[0] + n[1]);
        // none is still there a frame before: `life` cuts nothing off
        draw(Counted{ .n = &n }, &foe, .flying, life - 1, 3);
        draw(Counted{ .n = &n }, &foe, .lying, life - 1, 3);
        try t.expectEqual(0, n[0] + n[1]);
    }
}

test "quarters: the grave takes him whole, a frame at a time less of him" {
    const t = std.testing;
    var cuts: [4]Quarter = undefined;
    const foe = test_foe(&cuts, .{ 1, 0 });
    var before: usize = std.math.maxInt(usize);
    for (3..sink_life + 1) |age| {
        var n = [2]usize{ 0, 0 };
        sink(Counted{ .n = &n }, &foe, @intCast(age));
        // his feet are still over the rim at first
        try t.expect(n[0] + n[1] <= before);
        before = n[0] + n[1];
    }
    try t.expectEqual(0, before);
}
