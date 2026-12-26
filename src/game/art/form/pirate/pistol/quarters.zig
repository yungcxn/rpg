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

    fn holds(quarter: *const Quarter, x: i32, y: i32) bool {
        const across = x - quarter.cross[0];
        const down = y - quarter.cross[1];
        const upright = 5 * @abs(down) >= 4 * @abs(across);
        return switch (quarter.which) {
            0 => upright and down < 0,
            1 => upright and down >= 0,
            2 => !upright and across < 0,
            3 => !upright and across >= 0,
        };
    }
};

/// of one that is never cut
pub const uncut: [4]Quarter = @splat(.{ .which = 0, .cross = @splat(0) });

/// for a picture with its feet on 0, 0, the middle of the x `middle` px over them; at comptime
pub fn cut_up(comptime body: layout.Sprite, comptime middle: f64) [4]Quarter {
    @setEvalBranchQuota(1_000_000);
    const px: BodyPx = .of(body);
    const cross = [2]i16{ @intFromFloat(-px.corner[0]), @intFromFloat(-middle - px.corner[1]) };
    var out: [4]Quarter = undefined;
    for (&out, 0..) |*quarter, which| {
        quarter.* = .{ .which = @intCast(which), .cross = cross };
        var sums = [2]f64{ 0, 0 };
        for (0..px.h) |y| for (0..px.w) |x| {
            if (!quarter.holds(@intCast(x), @intCast(y)) or px.at(x, y) == .clear) continue;
            quarter.count += 1;
            for (&quarter.from, &quarter.to, &sums, [2]usize{ x, y }) |*from, *to, *sum, own| {
                from.* = @intCast(@min(from.*, own));
                to.* = @intCast(@max(to.*, own));
                sum.* += @floatFromInt(own);
            }
        };
        for (&quarter.middle, sums) |*own, sum|
            own.* = @intFromFloat(number.half_even(sum / @max(1, cyborg_ink.float(quarter.count))));
        quarter.turns = piece(&px, quarter);
    }
    return out;
}

// a quarter in the picture's own px, red where it was cut, a line of ink past the cut
fn piece(comptime px: *const BodyPx, comptime quarter: *const Quarter) Turns {
    var cells: [px.h + 2][px.w + 2]palette.Color = @splat(@splat(.clear));
    if (quarter.count == 0) return .of(&cells, .{ 0, 0 });
    for (quarter.from[1]..quarter.to[1] + 1) |row| {
        for (quarter.from[0]..quarter.to[0] + 1) |column| {
            if (!quarter.holds(column, row)) continue;
            const color = px.at(column, row);
            if (color == .clear) continue;
            var cut = false;
            for ([4][2]i32{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 } }) |step| {
                const beside = [2]i32{ @as(i32, column) + step[0], @as(i32, row) + step[1] };
                if (quarter.holds(beside[0], beside[1]) or !shows(px, beside)) continue;
                cut = true;
                cells[beside[1] + 1][beside[0] + 1] = .ink;
            }
            cells[row + 1][column + 1] = if (cut) .red else color;
        }
    }
    return .of(&cells, .{ quarter.middle[0] + 1, quarter.middle[1] + 1 });
}

fn shows(px: *const BodyPx, at: [2]i32) bool {
    if (at[0] < 0 or at[1] < 0 or at[0] >= px.w or at[1] >= px.h) return false;
    return px.at(@intCast(at[0]), @intCast(at[1])) != .clear;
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
