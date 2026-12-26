//! a ship's ribs, her mast and a rag of her sail: up out of the black, a while, down again

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const splash = @import("splash.zig");
const Color = palette.Color;

const rises = 5;
const stands = 15;
const sinks = 14;
/// strip frames, the last splashes with them
pub const life = rises + stands + sinks + 16;

/// back to front: the foam lies on the ground, her far ribs, mast and sail behind who stands
/// there, her near ribs before him
pub const Part = enum { foam, behind, before };

pub const Hull = struct {
    at: [2]f64,
    /// strip frames since she broke out, and any count
    age: u32,
    t: u32,
    seed: u32,
};

/// lit by the hour
pub fn draw(on: anytype, wreck: Hull, part: Part) void {
    const pen = cyborg_ink.in_light(on, &.{});
    if (wreck.age <= rises + stands + sinks) hull(pen, wreck, part);
    if (part == .before) splashes(pen, wreck);
}

fn hull(pen: anytype, wreck: Hull, part: Part) void {
    const sunk = (cyborg_ink.float(wreck.age) - rises - stands) * (1.0 / @as(f64, sinks));
    const out = if (wreck.age < rises)
        ([rises]f64{ 0.42, 0.8, 1.03, 1.06, 1.02 })[wreck.age]
    else
        1 - number.power(1.8, sunk);
    const x = number.half_even(wreck.at[0]);
    const y = number.half_even(wreck.at[1]);
    var weave: Weave = undefined;
    var sheet: Sheet = .{
        .weave = &weave,
        .at = .{ x, number.half_even(wreck.at[1] - 3) },
        .deep = number.half_even((1 - out) * 64),
        .lean = @max(0, cyborg_ink.float(wreck.age) - rises - stands) * 0.012,
    };
    switch (part) {
        .foam => foam(pen, .{ x, y + 6 }, wreck.t),
        .behind => {
            sheet.begin(-34, 40, .{ -36, 7 });
            far_ribs(&sheet);
            sheet.lay(pen);
            sheet.at[1] = y;
            sheet.begin(-20, 32, .{ -63, 7 });
            sheet.beam(62, mast, 0, 2.3, 0.35, .{ .orange, .rust, .wine });
            for (0..36) |i| {
                const a = cyborg_ink.float(i) - 19;
                const place = [2]f64{ 8.85 + a, -46 - a * 0.22 };
                sheet.put(place[0], place[1], .orange);
                sheet.put(place[0], number.half_even(place[1] + 1), .rust);
            }
            sheet.lay(pen);
            sheet.begin(-20, 32, .{ -50, -13 });
            rag(&sheet, wreck);
            sheet.lay(pen);
        },
        .before => {
            sheet.at[1] = y + 4;
            sheet.begin(-52, 44, .{ -28, 7 });
            near_ribs(&sheet);
            sheet.lay(pen);
            if (wreck.age < rises + stands) runs_off(pen, .{ x, y + 5 }, sheet.deep, wreck.t);
        },
    }
}

const Sheet = struct {
    weave: *Weave,
    at: [2]f64,
    // px she is under, and how far she leans as she sinks
    deep: f64,
    lean: f64,

    // `rows`: its highest and its lowest while she stands
    fn begin(sheet: *Sheet, left: f64, right: f64, rows: [2]f64) void {
        const low = @min(7, rows[1] + sheet.deep);
        sheet.weave.begin(
            .{ sheet.at[0] + left, sheet.at[1] + @min(low, rows[0] + sheet.deep) },
            .{ sheet.at[0] + right, sheet.at[1] + low },
        );
    }

    fn put(sheet: *const Sheet, x: f64, y: f64, color: Color) void {
        const row = number.half_even(y);
        const column = number.half_even(x) + number.half_even(-row * sheet.lean);
        sheet.weave.put(sheet.at[0] + column, sheet.at[1] + row + sheet.deep, color, false);
    }

    fn lay(sheet: *const Sheet, pen: anytype) void {
        sheet.weave.lay(pen, pen, .ink, sheet.at[1] + 5);
    }

    fn beam(
        sheet: *const Sheet,
        count: usize,
        place: fn (f64, usize) [2]f64,
        which: usize,
        wide: f64,
        taper: f64,
        tones: [3]Color,
    ) void {
        const per = 1 / cyborg_ink.float(count - 1);
        for (0..count) |i| {
            const at = place(cyborg_ink.float(i), which);
            const half = wide * (1 - taper * cyborg_ink.float(i) * per);
            const out = @floor(half);
            var j = -out;
            while (j <= out) : (j += 1) {
                const lit = @as(usize, @intFromBool(j >= -half * 0.4)) +
                    @intFromBool(j >= half * 0.3);
                sheet.put(at[0] + j, at[1], tones[lit]);
            }
        }
    }
};

fn mast(j: f64, _: usize) [2]f64 {
    return .{ 3 + j * 0.13, -j };
}

const rib_highs = [6]usize{ 17, 25, 30, 31, 27, 19 };
const per_rib = highs: {
    var out: [6]f64 = undefined;
    for (&out, rib_highs) |*per, high| per.* = 1.0 / @as(f64, high);
    break :highs out;
};

fn far_rib(j: f64, i: usize) [2]f64 {
    const x = -26 + 10.5 * cyborg_ink.float(i);
    const bent = (x + 2) * (1.0 / 26.0);
    return .{ x + 5 + bent * 7 * trig.sin(j * per_rib[i] * 2.6) - bent * 2, -4 - j };
}

fn near_rib(j: f64, i: usize) [2]f64 {
    const x = -26 + 10.5 * cyborg_ink.float(i);
    const bent = (x + 2) * (1.0 / 26.0);
    return .{ x + bent * 11 * trig.sin(j * per_rib[i] * 2.3), 4 - j };
}

fn spar(j: f64, _: usize) [2]f64 {
    return .{ -29 - j * 0.9, -8 - j * 0.45 };
}

fn far_ribs(sheet: *const Sheet) void {
    for (rib_highs, 0..) |high, i|
        sheet.beam(high, far_rib, i, 1.9, 0.5, .{ .blue, .navy, .ink });
}

fn near_ribs(sheet: *const Sheet) void {
    const wood = [3]Color{ .orange, .rust, .wine };
    for (rib_highs, 0..) |high, i| {
        sheet.beam(if (i == 2) high - 5 else high, near_rib, i, 2.6, 0.5, wood);
        // its nails
        var j: usize = 3;
        while (j < high - 4) : (j += 7) {
            const at = near_rib(cyborg_ink.float(j), i);
            sheet.put(number.half_even(at[0]) - 1, at[1], .sky);
        }
    }
    // two planks along them, holes in both
    for ([2]i32{ 32, 23 }, [2]i32{ -30, -28 }, [2]f64{ 1, -5 }, 0..) |to, from, y, row| {
        var a = from;
        while (a < to) : (a += 1) {
            if (number.noise(@divFloor(a, 7), @intCast(row), 3) <= 0.22) continue;
            const x = cyborg_ink.float(a);
            const bow = number.half_even(x * x * (5.0 / 900.0));
            for (wood, 0..) |color, b| sheet.put(x, y + cyborg_ink.float(b) - bow, color);
        }
    }
    sheet.beam(17, spar, 0, 1.7, 0.5, wood);
}

fn rag(sheet: *const Sheet, wreck: Hull) void {
    const now = cyborg_ink.float(wreck.t);
    const open = @min(1, cyborg_ink.float(wreck.age) * (1.0 / 5.0));
    var a: i32 = -16;
    while (a < 14) : (a += 1) {
        const x = cyborg_ink.float(a);
        const long = number.count_of((19 + 5 * number.noise(@divFloor(a, 3), 2, 0)) * open);
        for (0..long) |i| {
            const j: i32 = @intCast(i);
            if (j > 9 and number.noise(@divFloor(a, 2), @divFloor(j, 5), 8) > 0.72) continue;
            const down = cyborg_ink.float(j);
            const blows = trig.sin(now * 0.2 + down * 0.25) * down * 0.09;
            const fold: Color = if (@mod(a + 20, 6) > 1) .navy else .blue;
            const seam = @mod(a + @divFloor(j, 3), 7) == 0;
            sheet.put(8.85 + x + blows, -44 - x * 0.22 + down, if (seam) .ink else fold);
        }
    }
}

fn foam(pen: anytype, at: [2]f64, t: u32) void {
    const drift: i32 = @intCast(t / 3);
    var a: i32 = -36;
    while (a < 38) : (a += 1) {
        const out = @abs(cyborg_ink.float(a)) * (1.0 / 38.0);
        const high = 2.6 * (1 - out * out * out);
        var b: i32 = -2;
        while (b <= 2) : (b += 1) {
            if (cyborg_ink.float(@abs(b)) >= high) continue;
            if (number.noise(@divFloor(a + drift, 2), b, 5) <= 0.55) continue;
            const crest = @mod(a * 3 + b + @as(i32, @intCast(t)), 7) < 3;
            const color: Color = if (crest) .snow else .sky;
            pen.put(at[0] + cyborg_ink.float(a), at[1] + cyborg_ink.float(b), color);
        }
    }
}

// the sea runs off her
fn runs_off(pen: anytype, at: [2]f64, deep: f64, t: u32) void {
    for (0..9) |i| for (0..24) |j| {
        if ((j + t * 2 + i * 4) % 13 >= 5) continue;
        const y = 2 - cyborg_ink.float(j);
        if (y + deep > 4) continue;
        const color: Color = if ((j + t * 2) % 9 < 2) .snow else .sky;
        pen.put(at[0] - 27 + 7 * cyborg_ink.float(i), at[1] + y, color);
    };
}

// as she goes down
fn splashes(pen: anytype, wreck: Hull) void {
    var rolls: number.Rolls = .init(wreck.seed);
    var from: u32 = rises + stands + 1;
    while (from <= rises + stands + sinks) : (from += 3) {
        const x = wreck.at[0] + rolls.between(-26, 26);
        if (wreck.age < from) return;
        const seed = crumbs.part_seed(wreck.seed, from);
        splash.draw(pen, .{ x, wreck.at[1] + 4 }, small, wreck.age - from, seed);
    }
}
const small: splash.Tongues = .{ .size = 0.5, .tongues = 4, .wide = 0.9 };

test "wreck: it keeps the px compared with the picked strips' own drawing, gone at its end" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    var wreck: Hull = .{ .at = .{ 80, 70 }, .age = 0, .t = 9, .seed = 4 };
    while (wreck.age < life) : (wreck.age += 1) {
        for (std.enums.values(Part)) |part| draw(pen, wreck, part);
        wreck.t += 1;
    }
    const so_far = sum;
    for (std.enums.values(Part)) |part| draw(pen, wreck, part);
    try t.expectEqual(so_far, sum);
    try t.expectEqual(@as(u64, 2310382803201085178), sum);
}
