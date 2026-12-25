//! the flag's pole in his fist, the smear its head draws through the air, the thorn of a thrust

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Cloth = @import("Cloth.zig");
const cloth_px = @import("Cloth/cloth_px.zig");
const Weave = @import("Cloth/Weave.zig");
const number = @import("../../../base/number.zig");
const Color = palette.Color;

/// px of the shaft behind his fist
const butt = [3]f64{ 9, 12, 14 };
/// px of the head past the pole's length, and half its width
const head = 13;
const head_half = 7;
/// how long it shows: under the first its head shortens too, at the second it points at the eye
const whole_head = 0.42;
const end_on = 0.30;

const ends = [3][]const []const u8{
    &.{ ".uuu.", "uWWyu", "uWyyu", ".uuu." },
    &.{ "..sss..", ".sWWWs.", "yyWWyyy", ".sWyys.", "..sss.." },
    &.{ "s..sss..s", ".ssWWWss.", "..sWWso..", ".ooWsooo.", "o..ooo..o" },
};

/// how he holds it: `soles` is the world y under his feet, his height over the ground taken off
pub const Grip = struct {
    level: u2,
    fist: [2]f64,
    degrees: f64,
    long: f64 = 1,
    look: [2]f64,
    soles: f64,
};

/// the pole, lit by the hour; before him, or behind where his marks say so
pub fn draw(pen: anytype, grip: Grip) void {
    var weave: Weave = undefined;
    const light = cyborg_ink.in_light(pen, &.{});
    const fist: [2]f64 = .{ number.half_even(grip.fist[0]), number.half_even(grip.fist[1]) };
    const sideways = @abs(grip.look[0]) >= @abs(grip.look[1]);
    const mirror: f64 = if (sideways and grip.look[0] < 0) -1 else 1;
    const degrees = if (mirror < 0) 180 - grip.degrees else grip.degrees;
    const aim = std.math.degreesToRadians(degrees);
    const along: [2]f64 = .{ trig.cos(aim), trig.sin(aim) };
    if (!sideways and grip.long <= end_on)
        return pointed(&weave, light, grip.level, fist, along[1]);
    const length = Cloth.reach[grip.level] * grip.long;
    // pointed at us it goes under his arm, never over his face; it never goes into the ground
    var behind = butt[grip.level];
    if (!sideways) {
        if (along[1] > 0.5) behind = 5 else if (grip.long < 1)
            behind = if (along[1] < -0.1) @max(3, behind * grip.long) else 6;
    }
    if (along[1] < -0.2)
        behind = @min(behind, @max(2.5, (0.6 - fist[1] + grip.soles) / -along[1]));
    const shrunk = if (sideways) 1 else @min(1, 0.45 + 0.55 * (grip.long - end_on) /
        (whole_head - end_on));
    const far: f64 = Cloth.reach[2] + head + head_half + 1;
    weave.begin(.{ fist[0] - far, fist[1] - far }, .{ fist[0] + far, fist[1] + far });
    const low = [2]f64{
        @floor(@min(-behind * along[0], (length + head) * along[0]) - head_half),
        @floor(@min(-behind * along[1], (length + head) * along[1]) - head_half),
    };
    const high = [2]f64{
        @max(-behind * along[0], (length + head) * along[0]) + head_half,
        @max(-behind * along[1], (length + head) * along[1]) + head_half,
    };
    var y = low[1];
    while (y <= high[1]) : (y += 1) {
        var x = low[0];
        while (x <= high[0]) : (x += 1) {
            const v = -x * along[1] + y * along[0];
            if (@abs(v) > head_half) continue;
            const u = x * along[0] + y * along[1];
            if (u < -behind) continue;
            const past = if (u <= length) u - length else (u - length) / shrunk;
            const own = part(grip.level, u, past, v) orelse continue;
            weave.put(fist[0] + x * mirror, fist[1] + y, own, false);
        }
    }
    weave.lay(light, light, .ink, std.math.inf(f64));
}

fn pointed(weave: *Weave, light: anytype, level: u2, fist: [2]f64, down: f64) void {
    const rows = ends[level];
    const left = fist[0] - cyborg_ink.float(rows[0].len / 2);
    const top = fist[1] + number.half_even(4 * down) - cyborg_ink.float(rows.len / 2);
    weave.begin(.{ left, top }, .{ left + 9, top + 5 });
    for (rows, 0..) |row, y| for (row, 0..) |own, x| if (own != '.') weave.put(
        left + cyborg_ink.float(x),
        top + cyborg_ink.float(y),
        cloth_px.color_of(own),
        false,
    );
    weave.lay(light, light, .ink, std.math.inf(f64));
}

// a px of it: `u` px along from his fist, `past` px over the shaft's end, `v` across, the light
// side under 0
fn part(level: u2, u: f64, past: f64, v: f64) ?Color {
    const on_shaft = past <= 0;
    switch (level) {
        // a small spike
        0 => {
            if (on_shaft) {
                if (@abs(v) <= 0.5) return if (over(@trunc(u + 40), 9) == 0) .orange else .rust;
                return if (past > -3 and @abs(v) < 1.2) .sand else null;
            }
            const q = past / 7;
            if (q >= 1) return null;
            const wide = 2.1 * trig.sin(@min(1, q * 1.5 + 0.12) * std.math.pi * 0.5) *
                spike_taper.of(1 - q);
            return blade(v, wide, 0.3, .sky);
        },
        // a broad blade over its collar and hooks
        1 => {
            if (on_shaft) {
                if (v <= -1 or v > 0.6) return null;
                const band = over(u + 40, 11);
                if (band > 1.5 and band < 3.6) return .red;
                return if (v < 0) .orange else .rust;
            }
            if (past < 2 and @abs(v) < 2) return .sand;
            if (@abs(@abs(v) - 3 + (past - 2) * 0.7) < 0.95 and past < 4.5 and @abs(v) < 4.4)
                return .sky;
            return blade(v, if (past < 11) 1.9 * (1 - past / 11) else 0, 0.25, .sky);
        },
        // gold: two horns, the blade between them
        else => {
            if (on_shaft) {
                if (v <= -1.1 or v > 1) return null;
                if (over(u + 40, 13) < 2) return .sand;
                return if (v < 0) .red else .wine;
            }
            if (past < 2.6) {
                if (@abs(v) > 2.6) return null;
                const under: Color = if (v < 1) .sand else .orange;
                return if (v < -1) .snow else under;
            }
            if (past >= 2 and past < 9) {
                const horn = 1.4 + 3.6 * trig.sin(@min(1, (past - 2) / 7) * 2.4);
                if (@abs(-v - horn) < 1.05) return .sand;
                if (@abs(v - horn) < 1.05) return .orange;
            }
            if (past >= 12.6) return null;
            const wide = 1.7 * trig.sin(@min(1, (past - 1.5) / 6) * 1.6) *
                @min(1, (12.6 - past) / 5);
            return blade(v, wide, 0.3, .sand);
        },
    }
}

fn blade(v: f64, wide: f64, least: f64, shade: Color) ?Color {
    if (wide <= least or @abs(v) > wide) return null;
    return if (v < 0) .snow else shade;
}

// the rest of `x` over whole `n`s, x never under 0
fn over(x: f64, comptime n: f64) f64 {
    return x - n * @floor(x / n);
}

/// the pole head's own way through the air, broader by level
pub fn draw_smear(pen: anytype, cloth: *const Cloth) void {
    const l = cloth.level;
    var total: f64 = 0;
    var low: [2]f64 = @splat(std.math.inf(f64));
    var high: [2]f64 = @splat(-std.math.inf(f64));
    for (cloth.ways) |way| if (way.smear) {
        total += pieces(way);
        for (&low, &high, way.from.fist, way.to.fist) |*least, *most, a, b| {
            least.* = @min(least.*, a, b);
            most.* = @max(most.*, a, b);
        }
    };
    if (total == 0) return;
    const wide = ([3]f64{ 3, 5, 8 })[l];
    const top = Cloth.reach[l] + ([3]f64{ 6, 9, 11 })[l];
    var weave: Weave = undefined;
    weave.begin(.{ low[0] - top, low[1] - top }, .{ high[0] + top, high[1] + top });
    const tones: [3]Color = .{ .snow, .sand, if (l == 2) .red else .orange };
    var i: f64 = 0;
    for (cloth.ways) |way| if (way.smear) {
        const count = pieces(way);
        const turn = Cloth.wrap(way.to.degrees - way.from.degrees);
        var piece: f64 = 0;
        while (piece < count) : (piece += 1) {
            defer i += 1;
            const k = (i + 1) / total;
            const share = piece / count;
            const fist = cyborg_ink.mix(way.from.fist, way.to.fist, share);
            const long = way.from.long + (way.to.long - way.from.long) * share;
            const aim = std.math.degreesToRadians(way.from.degrees + turn * share);
            const along: [2]f64 = .{ trig.cos(aim), trig.sin(aim) };
            const rows = number.half_even(wide * swells.of(k) * 2);
            var row: f64 = 0;
            while (row <= rows) : (row += 1) {
                const q = row / 2 / wide;
                const roll_x: i32 = @intFromFloat(@floor(i / 5));
                const roll_y: i32 = @intFromFloat(@floor(row / 2));
                if (l > 0 and k < 0.5 and number.noise(roll_x, roll_y, 2) > k * 2) continue;
                const inner = if (q < 0.7 and k > 0.25) tones[1] else tones[2];
                const tone = if (q < 0.3 and k > 0.45) tones[0] else inner;
                const r = top - row / 2;
                weave.put(fist[0] + along[0] * r * long, fist[1] + along[1] * r * long, tone, true);
            }
        }
    };
    weave.lay(pen, pen, .ink, number.half_even(cloth.ground) + cloth.deep);
}

fn pieces(way: Cloth.Way) f64 {
    return @max(4, number.half_even(@abs(Cloth.wrap(way.to.degrees - way.from.degrees)) * 0.8));
}

pub const thorn_frames = 4;

/// a thrust's own smear: a long thorn up to `tip`, where the shaft ended as the blow landed
/// (Cloth.pole_end(0)), thinning from behind; `age` in strip frames
pub fn draw_thorn(pen: anytype, level: u2, tip: [2]f64, look: [2]f64, age: u32) void {
    if (age >= thorn_frames) return;
    const sideways = @abs(look[0]) >= @abs(look[1]);
    const way: f64 = if ((if (sideways) look[0] else look[1]) < 0) -1 else 1;
    const long = Cloth.reach[level] + 8;
    const now: f64 = @floatFromInt(age);
    const half = 1.6 + 0.7 * cyborg_ink.float(@as(usize, level) + 1);
    var weave: Weave = undefined;
    weave.begin(.{ tip[0] - long, tip[1] - long }, .{ tip[0] + long, tip[1] + long });
    const at: [2]f64 = .{ number.half_even(tip[0]), number.half_even(tip[1] + 1) };
    var i = number.half_even(now * long * 0.26);
    while (i < long) : (i += 1) {
        const wide = half * swells.of(i / long) * (1 - now * 0.22);
        var j: f64 = -3;
        while (j <= 3) : (j += 1) {
            if (@abs(j) > wide or i >= long - @abs(j) * 2) continue;
            const tail: Color = if (level == 2) .red else .orange;
            const body: Color = if (i > long * 0.35) .sand else tail;
            const color: Color = if (@abs(j) < 1 and i > long * 0.5) .snow else body;
            const u = (i - long) * way;
            const off: [2]f64 = if (sideways) .{ u, j } else .{ j, u };
            weave.put(at[0] + off[0], at[1] + off[1], color, true);
        }
    }
    weave.lay(pen, pen, .ink, std.math.inf(f64));
}

// x to a power for x in 0..1, read between 1024 points: a power costs a call
fn Power(comptime exponent: f64) type {
    return struct {
        const count = 1024;
        const points: [count + 2]f64 = blk: {
            @setEvalBranchQuota(400_000);
            var out: [count + 2]f64 = undefined;
            for (&out, 0..) |*point, i|
                point.* = std.math.pow(f64, cyborg_ink.float(i) / count, exponent);
            break :blk out;
        };

        fn of(x: f64) f64 {
            const place = std.math.clamp(x, 0, 1) * count;
            const below: usize = @intFromFloat(place);
            const share = place - cyborg_ink.float(below);
            return points[below] + (points[below + 1] - points[below]) * share;
        }
    };
}
const swells = Power(1.3);
const spike_taper = Power(0.6);

const Px = struct {
    n: *usize,
    low: *[2]f64,
    high: *[2]f64,

    pub fn put(px: Px, x: f64, y: f64, _: Color) void {
        px.n.* += 1;
        px.low.* = .{ @min(px.low[0], x), @min(px.low[1], y) };
        px.high.* = .{ @max(px.high[0], x), @max(px.high[1], y) };
    }
};

fn drawn_px(n: *usize, low: *[2]f64, high: *[2]f64) Px {
    n.* = 0;
    low.* = @splat(1000);
    high.* = @splat(-1000);
    return .{ .n = n, .low = low, .high = high };
}

test "pole: never in the ground, whole along the field, at the eye only its end" {
    const t = std.testing;
    var n: usize = 0;
    var low: [2]f64 = undefined;
    var high: [2]f64 = undefined;
    var grip: Grip = .{
        .level = 2,
        .fist = .{ 0, 95 },
        .degrees = -90,
        .look = .{ 1, 0 },
        .soles = 100,
    };
    draw(drawn_px(&n, &low, &high), grip);
    try t.expect(high[1] <= 101);
    try t.expectEqual(95 - 45 - 12, low[1]);
    const long = n;
    grip.look = .{ 0, 1 };
    grip.long = 0.5;
    draw(drawn_px(&n, &low, &high), grip);
    try t.expect(n < long and n > long / 2);
    grip.long = 0.3;
    grip.degrees = 90;
    draw(drawn_px(&n, &low, &high), grip);
    try t.expect(high[1] - low[1] < 8 and low[1] > 95);
}

test "pole: a thrust's thorn is the same all four ways, up to its tip, gone after four frames" {
    const t = std.testing;
    var n: usize = 0;
    var low: [2]f64 = undefined;
    var high: [2]f64 = undefined;
    draw_thorn(drawn_px(&n, &low, &high), 2, .{ 0, 0 }, .{ 1, 0 }, 1);
    const right = n;
    try t.expect(right > 60 and high[0] == 0);
    for ([_][2]f64{ .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |look| {
        draw_thorn(drawn_px(&n, &low, &high), 2, .{ 0, 0 }, look, 1);
        try t.expectEqual(right, n);
        const upright = if (look[1] > 0) high[1] else low[1];
        const tip = if (look[1] == 0) low[0] else upright;
        try t.expect(@abs(tip) <= 2);
    }
    draw_thorn(drawn_px(&n, &low, &high), 2, .{ 0, 0 }, .{ 1, 0 }, thorn_frames);
    try t.expectEqual(0, n);
}

test "pole: only a smear draws an arc, off the pole's head" {
    var n: usize = 0;
    var low: [2]f64 = undefined;
    var high: [2]f64 = undefined;
    var cloth: Cloth = .{ .level = 1 };
    for ([_]f64{ -90, -45, 0, 0, 0, 0 }, 0..) |degrees, i| {
        cloth.step(.{
            .fist = .{ 0, 80 },
            .degrees = degrees,
            .look = .{ 1, 0 },
            .ground = 100,
            .smear = i == 1 or i == 2,
        });
        draw_smear(drawn_px(&n, &low, &high), &cloth);
        try std.testing.expectEqual(i > 0 and i < 5, n > 0);
        if (i == 2) try std.testing.expect(high[0] >= 50 and high[0] <= 52);
    }
}
