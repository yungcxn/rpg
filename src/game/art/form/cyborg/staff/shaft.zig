//! the staff: three steel pieces, collars, a leaf of light at each end; its thrust of light

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const Scratch = @import("../Scratch.zig");
const cyborg_ink = @import("../ink.zig");
const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

pub const rad = std.math.pi / 180.0;

pub const piece = 9;
pub const half = piece * 1.5;
pub const leaf_long = 10;
pub const reach = half + leaf_long;

/// what a level adds to the steel: its light, the light's rim, what it sheds
pub const Accent = struct {
    // a smear from its edge in, the same once it dies, a blow's rays
    bands: []const Color,
    dying: []const Color,
    rays: []const Color,
    // from the leaf's rim in
    leaf: []const Color,
    collar: [2]Color,
    // a piece full of light and the edge it wears then
    lit: [2]Color,
    lit_edge: Color,
    // a leaf of light out of the ground
    rim: Color,
    // round a blow's rays
    halo: Color,
    ghosts: [2]Color,
    // from its first frame to its last
    shed: []const Color,
};

pub const accents = [3]Accent{
    .{
        .bands = &.{ .snow, .snow, .sky, .sky, .blue, .navy },
        .dying = &.{ .sky, .blue, .navy },
        .rays = &.{ .snow, .sky, .sky, .blue },
        .leaf = &.{ .sky, .snow },
        .collar = .{ .snow, .purple },
        .lit = .{ .snow, .snow },
        .lit_edge = .snow,
        .rim = .sky,
        .halo = .blue,
        .ghosts = .{ .blue, .navy },
        .shed = &.{ .snow, .sky, .sky, .blue },
    },
    .{
        .bands = &.{ .snow, .sand, .sand, .orange, .blue, .navy },
        .dying = &.{ .sand, .orange, .rust },
        .rays = &.{ .snow, .sand, .orange, .rust },
        .leaf = &.{ .sand, .snow },
        .collar = .{ .sand, .rust },
        .lit = .{ .snow, .sand },
        .lit_edge = .orange,
        .rim = .orange,
        .halo = .rust,
        .ghosts = .{ .orange, .rust },
        .shed = &.{ .snow, .sand, .sand, .orange, .rust },
    },
    .{
        .bands = &.{ .snow, .pink, .red, .red, .purple, .navy },
        .dying = &.{ .red, .purple, .navy },
        .rays = &.{ .snow, .pink, .red, .purple },
        .leaf = &.{ .red, .pink, .snow },
        .collar = .{ .pink, .red },
        .lit = .{ .snow, .pink },
        .lit_edge = .red,
        .rim = .red,
        .halo = .red,
        .ghosts = .{ .red, .purple },
        .shed = &.{ .snow, .pink, .red, .purple },
    },
};

pub const Look = struct {
    level: usize = 0,
    // leaps summed in it: a piece a leap from the foot up, then the leaf at its top, then the other
    sum: usize = 0,
    hot: bool = false,
    floor: f64 = 63,
    // nothing of the trailing leaf: it is in the ground
    stuck: bool = false,
};

pub const leaves = [3][]const f64{
    &.{ 0.8, 2.4, 2.2, 1.4, 0.5 },
    &.{ 0.6, 3.4, 1.2, 2.5, 1.6, 0.5 },
    &.{ 4.4, 2.6, 1, 3.3, 2.3, 1.4, 0.5 },
};
const white = [_]Color{.snow};

/// what of the steel is light: a hot leaf and its collars
pub fn burns(look: Look) []const Color {
    return if (look.hot) &white else &.{};
}

const slopes = [_]f64{ 0, 14.036, 26.565, 45, 63.435, 75.964, 90 };

pub fn tip(from: [2]f64, deg: f64, len: f64) [2]f64 {
    return .{ from[0] + trig.cos(deg * rad) * len, from[1] + trig.sin(deg * rad) * len };
}

fn profile(points: []const f64, part: f64) f64 {
    const at = part * float(points.len - 1);
    const low: usize = @intFromFloat(@min(@trunc(at), float(points.len - 1)));
    const high = @min(low + 1, points.len - 1);
    return points[low] + (points[high] - points[low]) * (at - float(low));
}

pub const Blade = struct {
    len: f64,
    // half its width from hilt to tip
    half: []const f64,
    // from the rim in, a px each
    ramp: []const Color,
    // bends the middle off the line
    bow: f64 = 0,
    flat_end: bool = false,
};

pub fn blade(pen: anytype, from: [2]f64, deg: f64, b: Blade) void {
    if (b.len < 1) return;
    const cos = trig.cos(deg * rad);
    const sin = trig.sin(deg * rad);
    const point = tip(from, deg, b.len);
    const about = @max(0.5, std.mem.max(f64, b.half)) + @abs(b.bow) + 1;
    var y = @floor(@min(from[1], point[1]) - about);
    while (y <= @max(from[1], point[1]) + about) : (y += 1) {
        var x = @floor(@min(from[0], point[0]) - about);
        while (x <= @max(from[0], point[0]) + about) : (x += 1) {
            const u = (x - from[0]) * cos + (y - from[1]) * sin;
            if (u < -0.4 or u > b.len) continue;
            const part = std.math.clamp(u / b.len, 0, 1);
            const v = (y - from[1]) * cos - (x - from[0]) * sin - 4 * b.bow * part * (1 - part);
            const wide = @max(0.5, profile(b.half, part));
            if (@abs(v) > wide) continue;
            const side = wide - @abs(v);
            const depth = if (b.flat_end) @min(side, @min(u + 0.4, b.len - u)) else side;
            const index: usize = @intFromFloat(@max(0, @trunc(depth)));
            pen.put(x, y, b.ramp[@min(index, b.ramp.len - 1)]);
        }
    }
}

/// the nearest of the 24 angles whose px steps are even
pub fn snap(deg: f64) f64 {
    const turn = @floor(deg / 90);
    const rest = deg - turn * 90;
    var best: f64 = 0;
    for (slopes) |slope| if (@abs(slope - rest) < @abs(best - rest)) {
        best = slope;
    };
    return turn * 90 + best;
}

pub fn angle(a: [2]f64, b: [2]f64) f64 {
    return trig.atan2(b[1] - a[1], b[0] - a[0]) / rad;
}

pub fn round(p: [2]f64) [2]f64 {
    return .{ @round(p[0]), @round(p[1]) };
}

pub fn steel(pen: anytype, at: [2]f64, along: [2]f64, lanes: [2]Color) void {
    const p = round(at);
    const flat = @abs(along[0]) >= @abs(along[1]);
    pen.put(p[0], p[1], lanes[0]);
    pen.put(p[0] + @as(f64, if (flat) 0 else 1), p[1] + @as(f64, if (flat) 1 else 0), lanes[1]);
}

pub fn collar(pen: anytype, at: [2]f64, deg: f64, look: Look) void {
    const light, const dark = accents[look.level].collar;
    const cos = trig.cos(deg * rad);
    const sin = trig.sin(deg * rad);
    const p = round(at);
    for (0..2) |k| {
        const u = float(k) - 0.5;
        for ([_]f64{ -1, 0, 1, 2 }, 0..) |v, lane| {
            const cool = ([4]Color{ light, light, dark, dark })[lane];
            const tone: Color = if (look.hot) .snow else cool;
            const flat = @abs(cos) >= @abs(sin);
            if (flat) {
                const x = p[0] + @round(u);
                pen.put(x, p[1] + @round((x - p[0]) * sin / cos) + v, tone);
            } else {
                const y = p[1] + @round(u);
                pen.put(p[0] + @round((y - p[1]) * cos / sin) + v, y, tone);
            }
        }
    }
}

pub fn leaf(pen: anytype, at: [2]f64, deg: f64, look: Look, full: bool) void {
    blade(pen, round(at), deg, .{
        .len = if (full) leaf_long + 5 else leaf_long,
        .half = leaves[look.level],
        .ramp = if (look.hot) &white else accents[look.level].leaf,
    });
}

/// straight between two points, their angle kept as it is
pub fn rod(pen: anytype, a: [2]f64, b: [2]f64) void {
    const dx = b[0] - a[0];
    const dy = b[1] - a[1];
    const steps = @max(1, @round(@max(@abs(dx), @abs(dy))));
    var i: f64 = 0;
    while (i <= steps) : (i += 1) {
        steel(pen, cyborg_ink.mix(a, b, i / steps), .{ dx, dy }, .{ .sky, .blue });
    }
}

/// the pieces that hold a leap's light, their edge light too; from the foot up
fn filled(pen: anytype, scratch: *Scratch, ends: [2][2]f64, look: Look) void {
    const accent = accents[look.level];
    const long = 3 * piece;
    for (0..@min(3, look.sum)) |k| {
        const a = cyborg_ink.mix(ends[0], ends[1], (float(k * piece) + 2) / long);
        const b = cyborg_ink.mix(ends[0], ends[1], (float((k + 1) * piece) - 2) / long);
        const along: [2]f64 = .{ ends[1][0] - ends[0][0], ends[1][1] - ends[0][1] };
        const steps = @max(1, @round(@max(@abs(b[0] - a[0]), @abs(b[1] - a[1]))));
        var i: f64 = 0;
        while (i <= steps) : (i += 1) {
            steel(scratch, cyborg_ink.mix(a, b, i / steps), along, accent.lit);
        }
    }
    scratch.lay(pen, accent.lit_edge, look.floor);
}

/// locked: his hand on it `slide` px from its middle; its two leaf roots, the leading one last
pub fn locked(
    on: anytype,
    scratch: *Scratch,
    grip: [2]f64,
    deg: f64,
    slide: f64,
    look: Look,
) [2][2]f64 {
    const pen = cyborg_ink.in_light(on, burns(look));
    const at = snap(deg);
    const hand = round(grip);
    const a = tip(hand, at, -half - slide);
    const b = tip(hand, at, half - slide);
    if (!look.stuck) leaf(scratch, a, at + 180, look, look.sum > 4);
    leaf(scratch, b, at, look, look.sum > 3);
    rod(scratch, a, b);
    for ([_]f64{ -half, -piece * 0.5, piece * 0.5, half }) |u| {
        collar(scratch, tip(hand, at, u - slide), at, look);
    }
    scratch.lay(pen, .ink, look.floor);
    if (look.sum > 0) filled(on, scratch, .{ a, b }, look);
    return .{ a, b };
}

/// a thrust's light from `from` to `to` along the unit `along`, `thick` px to each side
pub fn lance(
    pen: anytype,
    from: [2]f64,
    along: [2]f64,
    long: f64,
    age: usize,
    thick: f64,
    level: usize,
) void {
    if (age > 5) return;
    const bands = accents[level].bands;
    const eaten = ([_]f64{ 0, 0, 0.3, 0.52, 0.72, 0.86 })[age];
    var row: f64 = -thick;
    while (row <= thick) : (row += 1) {
        const lane = @abs(row) / (thick + 0.5);
        const seed: usize = @intFromFloat(row + thick);
        const frayed = 0.22 * noise(seed, age / 2 + 3);
        const tail = long * @min(0.97, eaten + 0.3 * lane + frayed);
        var d = tail;
        while (d <= long - lane * lane * thick * 2.4) : (d += 1) {
            const cool = lane * 3 + float(age) * 0.7 + (1 - d / long) * 1.6;
            const tone = bands[@min(bands.len - 1, @as(usize, @intFromFloat(cool)))];
            pen.put(
                from[0] + along[0] * d + @abs(along[1]) * row,
                from[1] + along[1] * d + @abs(along[0]) * row,
                tone,
            );
        }
    }
}

test "shaft: snapped to an even slope, its roots three pieces apart, a leaf at each end" {
    const t = std.testing;
    try t.expectEqual(@as(f64, 0), snap(6));
    try t.expectEqual(@as(f64, -90), snap(-92));
    var on: Scratch = undefined;
    on.begin(.{ 0, 0 }, .{ 200, 100 });
    var apart: Scratch = undefined;
    apart.begin(.{ 0, 0 }, .{ 200, 100 });
    const roots = locked(&on, &apart, .{ 100, 50 }, 0, 0, .{ .sum = 5, .floor = 500 });
    try t.expectEqual(@as(f64, 27), roots[1][0] - roots[0][0]);
    const reached = @backingInt(Color.ink);
    var ends = [2]usize{ 200, 0 };
    for (on.px[50], 0..) |px, x| if (px == reached) {
        ends = .{ @min(ends[0], x), @max(ends[1], x) };
    };
    try t.expect(float(ends[0]) < 100 - half and float(ends[1]) > 100 + half);
}
