//! the light a load throws round the buster and him: wind, bolts, an aura, his colours turned

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

/// the frame each stage's light begins at, on a clock of its own
pub const reach = [5]usize{ 0, 14, 34, 60, 92 };
pub const ramps = [5][]const Color{
    &.{ .rust, .sand, .peach, .snow },
    &.{ .navy, .blue, .sky, .snow },
    &.{ .red, .orange, .sand, .snow },
    &.{ .purple, .blue, .sky, .snow },
    &.{ .purple, .red, .pink, .snow },
};

// a level's look on the cyborg: its color swaps, from to
const swaps = [5][]const [2]Color{
    &.{.{ .sky, .sand }},
    &.{},
    &.{},
    &.{ .{ .peach, .sky }, .{ .pink, .blue } },
    &.{
        .{ .sky, .red },    .{ .navy, .wine },  .{ .blue, .purple },
        .{ .peach, .pink }, .{ .sand, .peach }, .{ .lime, .purple },
    },
};

pub const maps = blk: {
    var out: [5][16]Color = undefined;
    for (&out, swaps) |*map, level_swaps| {
        for (map, 0..) |*color, i| color.* = @fromBackingInt(i);
        for (level_swaps) |swap| map[@backingInt(swap[0])] = swap[1];
    }
    break :blk out;
};

pub const prism = [_]Color{ .sky, .snow, .peach, .sand, .sky, .lime };

// a body px's brightness step on a tint ramp (the strips' tints were judged on these steps)
pub fn rank(color: Color) usize {
    return switch (color) {
        .ink => 0,
        .wine, .navy, .purple => 1,
        .rust, .red, .blue, .green => 2,
        .pink, .orange, .sky, .lime => 3,
        .clear, .sand, .peach, .snow => 4,
    };
}

pub const Tint = struct {
    ramp: []const Color = &.{ .navy, .blue, .sky, .snow },
    shift: usize = 0,
    x: f64 = 0,
    y: f64 = 0,
    radius: f64 = 999,
    solid: ?Color = null,

    /// a px of his own at `x`, `y` on its ramp by how bright it is, null: edge, or out of its reach
    pub fn of(tint: Tint, x: f64, y: f64, color: Color) ?Color {
        const dx = x - tint.x;
        const dy = y - tint.y;
        if (color == .ink or dx * dx + dy * dy > tint.radius * tint.radius) return null;
        return tint.solid orelse tint.ramp[@min(3, rank(color) -| 1 + tint.shift)];
    }
};

/// the light round the muzzle at `x`, `y`; he stands at `bx`, `gy`
pub fn frame(
    pen: anytype,
    t: usize,
    c: usize,
    stage: usize,
    x: f64,
    y: f64,
    bx: f64,
    gy: f64,
) void {
    const cs = float(c - reach[stage]);
    switch (stage) {
        0 => {
            if (c >= 3) {
                if (t % 2 == 0) pen.put(x, y, .snow);
                cyborg_ink.converge(pen, t, 3, 6, 9, x, y, 0, &.{.sky}, 1);
            }
        },
        1 => {
            cyborg_ink.converge(pen, t, 8, 7, 18, x, y, 3, &.{ .sky, .snow, .sky }, 2);
            cyborg_ink.disc(pen, x, y, 1.3, .sky, 1.0);
            pen.put(x, y, .snow);
        },
        2 => {
            cyborg_ink.converge(pen, t, 5, 8, 22, x, y, 1, &.{ .orange, .sand }, 3);
            cyborg_ink.converge(pen, t + 3, 5, 8, 18, x, y, 0, &.{ .sand, .snow }, 4);
            for (0..9) |e| {
                const climb = cyborg_ink.wrap(
                    float(t) * (1.2 + noise(e, 21)) + noise(e, 22) * 26,
                    26,
                );
                const ex = bx - 9 + noise(e, 23) * 18 + trig.sin(
                    float(t) * 0.5 + float(e),
                ) * 1.2;
                pen.put(
                    ex,
                    gy - 2 - climb,
                    color: {
                        if (climb < 8) break :color .sand;
                        if (climb < 17) break :color .orange;
                        break :color .red;
                    },
                );
            }
            const pulse = float(t % 6) / 6.0;
            cyborg_ink.loop(pen, bx, gy, 8 + pulse * 4, 2.2 + pulse, .orange, 0, 0);
            if (t % 3 == 0) cyborg_ink.ray(
                pen,
                x,
                y,
                -std.math.pi / 2.0 + (noise(t, 31) - 0.5) * 2,
                6,
                &.{ .sand, .orange },
            );
            const grow = @min(1.4, cs * 0.06);
            const r: f64 = (if (t % 4 < 2) @as(f64, 3.4) else 2.8) + grow;
            cyborg_ink.ragged(pen, x, y, r + 1.2, 0.8, .red, t, 1.0);
            cyborg_ink.orb(pen, x, y, r, &.{ .orange, .sand, .snow }, 0.6);
        },
        3 => {
            wind(
                pen,
                t,
                x,
                y,
                6 + @as(usize, @intFromFloat(@min(8.0, cs * 0.25))),
                40,
                &.{ .peach, .pink, .purple },
                11,
            );
            for (0..5) |p| {
                const lift = cyborg_ink.wrap(float(t) * 0.7 + noise(p, 13) * 8, 8);
                const color: Color = if (p % 2 == 0) .rust else .wine;
                pen.put(bx - 12 + noise(p, 14) * 26, gy - lift, color);
            }
            for (0..2) |o| {
                for (0..4) |j| {
                    const a = float(
                        t,
                    ) * 0.75 - float(j) * 0.32 + float(o) * std.math.pi;
                    const ox = x - 2 + trig.cos(a) * 10;
                    const oy = y + trig.sin(a) * 4.5;
                    if (j == 0) {
                        cyborg_ink.orb(pen, ox, oy, 1.8, &.{ .pink, .peach, .snow }, 0);
                    } else pen.put(ox, oy, switch (j) {
                        1 => .peach,
                        2 => .pink,
                        else => .purple,
                    });
                }
            }
            cyborg_ink.converge(pen, t, 6, 9, 27, x, y, 1, &.{ .pink, .peach }, 5);
            cyborg_ink.converge(pen, t + 4, 6, 9, 22, x, y, 0, &.{ .peach, .snow }, 6);
            if (t % 2 == 0) arc(
                pen,
                x,
                y,
                x + (noise(t, 1) - 0.5) * 30,
                y + 4 + noise(t, 2) * 10,
                t,
                &.{ .peach, .snow },
            );
            if (t % 4 == 1) arc(
                pen,
                x,
                y,
                bx + (noise(t, 8) - 0.5) * 24,
                gy,
                t + 5,
                &.{ .pink, .snow },
            );
            const pulse = float(t % 6) / 6.0;
            cyborg_ink.loop(pen, bx, gy, 10 + pulse * 5, 2.8 + pulse, .pink, 0, 0);
            cyborg_ink.loop(
                pen,
                bx,
                gy,
                7 + pulse * 3,
                2 + pulse * 0.6,
                .purple,
                6,
                float(t) * 0.2,
            );
            const grow = @min(3.0, cs * 0.1);
            const r = (if (t % 4 < 2) @as(f64, 4.6) else 4.0) + grow;
            cyborg_ink.ragged(pen, x, y, r + 1.4, 1.0, .purple, t, 1.0);
            cyborg_ink.orb(pen, x, y, r, &.{ .purple, .pink, .peach, .snow }, 0.6);
        },
        else => {
            cyborg_ink.loop(pen, bx, gy - 12, 22, 17, .sky, 9, float(t) * 0.12);
            cyborg_ink.loop(pen, bx, gy - 12, 26, 20, .navy, 13, -float(t) * 0.08);
            for (0..14) |s| {
                const sx = bx - 18 + float(s) * 2.8 + (noise(s, 9) - 0.5) * 2;
                const len = 3 + noise(s, 2) * 6;
                const climb = cyborg_ink.wrap(
                    float(t) * (2.4 + noise(s, 4)) + noise(s, 7) * 40,
                    40,
                );
                const sy = gy - climb;
                const g = prism[(s + t / 2) % prism.len];
                var d: f64 = 0;
                while (d < len) : (d += 1) pen.put(sx, sy - d, if (d == 0) .snow else g);
            }
            wind(pen, t, x, y, 12, 56, &.{ .snow, .sky, .blue }, 17);
            for (0..8) |r| {
                const a = float(r) * std.math.tau / 8 + float(t) * 0.18;
                const len: f64 = if (r % 2 == 0) @as(f64, 11) else 6;
                cyborg_ink.ray(
                    pen,
                    x + trig.cos(a) * 4,
                    y + trig.sin(a) * 4,
                    a,
                    len,
                    if (r % 2 == 0) &.{ .snow, .sky, .blue } else &.{ .peach, .clear },
                );
            }
            cyborg_ink.converge(pen, t, 12, 8, 34, x, y, 2, &.{ .sky, .peach, .sand, .lime }, 7);
            if (t % 2 == 0) {
                const side: f64 = if (t % 4 == 0) -1 else 1;
                arc(
                    pen,
                    bx + side * (10 + noise(t, 5) * 8),
                    gy,
                    x,
                    y,
                    t,
                    &.{ .sky, .snow },
                );
            }
            const pulse = float(t % 4) / 4.0;
            cyborg_ink.loop(pen, bx, gy, 13 + pulse * 6, 3.4 + pulse, .snow, 0, 0);
            cyborg_ink.loop(
                pen,
                bx,
                gy,
                9 + pulse * 3,
                2.4,
                prism[t % prism.len],
                5,
                float(t) * 0.3,
            );
            const grow = @min(4.0, cs * 0.16);
            const r = (if (t % 2 == 0) @as(f64, 6.2) else 5.4) + grow;
            cyborg_ink.ragged(pen, x, y, r + 1.6, 1.0, .navy, t, 1.0);
            cyborg_ink.orb(pen, x, y, r, &.{ .blue, .sky, .snow, .snow }, 0.8);
            pen.put(x + 2, y - 1, .snow);
        },
    }
    for (reach[1..], 1..) |r, s| {
        if (s > stage or c < r or c - r > 6) continue;
        const k = float(c - r);
        const ramp = ramps[s];
        const big = 2.5 + float(s) * (if (s >= 2) @as(f64, 2.4) else 1.6);
        cyborg_ink.loop(
            pen,
            x,
            y,
            3 + k * big,
            2 + k * big * 0.75,
            if (k < 1) .snow else ramp[2],
            if (k >= 3) 5 else 0,
            0,
        );
        if (k < 3) cyborg_ink.loop(
            pen,
            x,
            y,
            2 + k * big * 0.7,
            1.5 + k * big * 0.5,
            ramp[3],
            0,
            0,
        );
        if (k < 2) {
            const w = 5 + float(s) * 4 - k * 3;
            cyborg_ink.star(pen, x, y, w, w * 0.7, &.{ .snow, .snow, ramp[2] });
        }
        if (s >= 3 and k >= 1) {
            cyborg_ink.loop(
                pen,
                bx,
                gy,
                6 + k * float(s) * 3,
                2 + k * float(s) * 0.7,
                if (k < 3) .snow else ramp[2],
                if (k > 3) 7 else 0,
                0,
            );
        }
    }
}

/// strokes of air drawn in from all sides
pub fn wind(
    pen: anytype,
    t: usize,
    x: f64,
    y: f64,
    n: usize,
    r0: f64,
    comptime colors: []const Color,
    seed: usize,
) void {
    const life: usize = 7;
    // stroke p is p * life / n frames ahead of the first
    var part: usize = 0;
    var shifted = t;
    for (0..n) |p| {
        defer {
            part += life;
            while (part >= n) : (part -= n) shifted += 1;
        }
        const age = shifted % life;
        const round = shifted / life;
        const a = noise(p + seed * 31, round) * std.math.tau;
        const r = r0 * (1 - float(age) / float(life)) + 3;
        const len = 3 + r * 0.12;
        const ax = x + trig.cos(a) * r;
        const ay = y + trig.sin(a) * r * 0.75;
        const bx = x + trig.cos(a) * (r + len);
        const by = y + trig.sin(a) * (r + len) * 0.75;
        const pick = (p + round) % colors.len;
        cyborg_ink.line(pen, ax, ay, bx, by, colors[pick .. pick + 1]);
    }
}

fn arc(
    pen: anytype,
    ax: f64,
    ay: f64,
    bx: f64,
    by: f64,
    t: usize,
    colors: []const Color,
) void {
    const n: usize = 5;
    var px = ax;
    var py = ay;
    for (1..n + 1) |i| {
        const u = float(i) / float(n);
        const jitter = if (i == n) 0 else (noise(i, t) - 0.5) * 6;
        const qx = ax + (bx - ax) * u + jitter;
        const qy = ay + (by - ay) * u + (noise(t, i) - 0.5) * 3;
        cyborg_ink.line(pen, px, py, qx, qy, colors[i % colors.len .. i % colors.len + 1]);
        px = qx;
        py = qy;
    }
}

/// how his own colours turn under it, null: not at all
pub fn flash_of(stage: usize, t: usize, c: usize, x: f64, y: f64) ?Tint {
    if (stage > 0 and c - reach[stage] < 2) return .{ .solid = .snow, .x = x, .y = y };
    return switch (stage) {
        0 => null,
        1 => if (t % 4 < 2) .{
            .ramp = &.{ .navy, .blue, .sky, .snow },
            .shift = 1,
            .x = x,
            .y = y,
            .radius = 4.5,
        } else null,
        2 => if (t % 2 == 0) .{
            .ramp = &.{ .red, .orange, .sand, .snow },
            .x = x,
            .y = y,
            .radius = 99,
        } else .{
            .ramp = &.{ .red, .orange, .sand, .snow },
            .shift = 1,
            .x = x,
            .y = y,
            .radius = 5,
        },
        3 => if (t % 2 == 0) .{
            .ramp = &.{ .purple, .pink, .peach, .snow },
            .shift = 1,
            .x = x,
            .y = y,
            .radius = 99,
        } else .{
            .ramp = &.{ .purple, .pink, .peach, .snow },
            .shift = 2,
            .x = x,
            .y = y,
            .radius = 7,
        },
        else => switch (t % 3) {
            0 => .{ .solid = .snow, .x = x, .y = y },
            1 => .{
                .ramp = &.{ .navy, .blue, .sky, .snow },
                .shift = 1,
                .x = x,
                .y = y,
                .radius = 99,
            },
            else => .{
                .ramp = &.{ .navy, .blue, .sky, .snow },
                .shift = 2,
                .x = x,
                .y = y,
                .radius = 9,
            },
        },
    };
}

/// a body's solid px as he is drawn, a row a mask, its bit 0 the left column; `feet` in the cell
pub const Shape = struct { rows: []const u128, columns: usize, feet: [2]f64 };

const Aura = struct { colors: [3]Color, rings: usize, flame: f64, keep: f64 };

pub fn aura_of(stage: usize, t: usize) ?Aura {
    return switch (stage) {
        2 => .{ .colors = .{ .orange, .orange, .sand }, .rings = 1, .flame = 3, .keep = 0.55 },
        3 => .{ .colors = .{ .blue, .purple, .sky }, .rings = 2, .flame = 5, .keep = 0.8 },
        4 => .{
            .colors = if (t % 2 == 0) .{ .red, .purple, .pink } else .{ .purple, .red, .snow },
            .rings = 2,
            .flame = 8,
            .keep = 0.95,
        },
        else => null,
    };
}

/// light round his outline, tongues of it off his upper edge
pub fn aura(pen: anytype, shape: Shape, at: [2]f64, t: usize, how: Aura) void {
    const left = @round(at[0] - shape.feet[0]);
    const top = @round(at[1] - shape.feet[1]);
    const high = shape.rows.len;
    // two px more to each side
    for (0..high + 4) |j| {
        const y = top + float(j) - 2;
        if (y > at[1]) break;
        const own = row_of(shape, j, 0);
        const beside = row_of(shape, j, -1) | own | row_of(shape, j, 1);
        const close = beside | beside << 1 | beside >> 1;
        const far = own << 2 | own >> 2 | row_of(shape, j, -2) | row_of(shape, j, 2);
        for (0..shape.columns + 4) |i| {
            const bit = @as(u128, 1) << @intCast(i);
            if (own & bit != 0) continue;
            const inner = close & bit != 0;
            if (!inner and (how.rings < 2 or far & bit == 0)) continue;
            if (noise(i * 7 + j, t / 2) >= how.keep) continue;
            pen.put(left + float(i) - 2, y, how.colors[@intFromBool(!inner)]);
        }
    }
    for (0..shape.columns) |i| {
        if ((i + t) % 2 == 1) continue;
        const highest = for (shape.rows, 0..) |row, j| {
            if (row >> @intCast(i) & 1 != 0) break j;
        } else continue;
        const long = @round(how.flame * (0.35 + 0.65 * noise(i + 3, t / 2 + i)));
        const wave = float(t) * 0.7 + float(i);
        var d: f64 = 1;
        while (d <= long) : (d += 1) pen.put(
            left + float(i) + @round(trig.sin(wave + d * 0.5) * d * 0.15),
            top + float(highest) - d - 1,
            how.colors[if (d > long * 0.6) 2 else 1],
        );
    }
}

// the mask of row j of the wider field, `off` rows from it
fn row_of(shape: Shape, j: usize, off: i64) u128 {
    const row = @as(i64, @intCast(j)) - 2 + off;
    if (row < 0 or row >= shape.rows.len) return 0;
    return shape.rows[@intCast(row)] << 2;
}
