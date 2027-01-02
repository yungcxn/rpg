//! any picture as the Shard's metal: plates climb it from its feet up, rise, slide off it as one

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../base/number.zig");
const AlienShape = @import("Shape.zig");
const scales = @import("scales.zig");

/// px across and down a picture is
pub const Frame = struct {
    left: i32 = std.math.maxInt(i32),
    right: i32 = std.math.minInt(i32),
    top: i32 = std.math.maxInt(i32),
    foot: i32 = std.math.minInt(i32),
    px: usize = 0,
    /// its tones: a quarter of its px are darker than `low`, three fifths than `high`
    low: f64 = 0,
    high: f64 = 0,

    fn of(own: *const AlienShape) Frame {
        var out: Frame = .{};
        var tones: [palette.rgb.len]usize = @splat(0);
        var toned: usize = 0;
        var each = own.drawn();
        while (each.next()) |dot| {
            out.left = @min(out.left, dot.x);
            out.right = @max(out.right, dot.x);
            out.top = @min(out.top, dot.y);
            out.foot = @max(out.foot, dot.y);
            out.px += 1;
            if (dot.color == .ink) continue;
            tones[@backingInt(dot.color)] += 1;
            toned += 1;
        }
        if (toned == 0) return out;
        out.low = tone_at(&tones, toned / 4);
        out.high = tone_at(&tones, toned * 3 / 5);
        return out;
    }

    fn high_px(own: *const Frame) f64 {
        return @floatFromInt(@max(1, own.foot - own.top));
    }
};

fn tone_at(tones: *const [palette.rgb.len]usize, nth: usize) f64 {
    var left = nth;
    for (by_tone) |color| {
        if (left < tones[color]) return tone[color];
        left -= tones[color];
    }
    unreachable;
}

const tone = blk: {
    var out: [palette.rgb.len]f64 = undefined;
    for (&out, palette.rgb) |*own, rgb| {
        const red: f64 = @floatFromInt(rgb >> 16 & 255);
        const green: f64 = @floatFromInt(rgb >> 8 & 255);
        const blue: f64 = @floatFromInt(rgb & 255);
        own.* = 0.3 * red + 0.59 * green + 0.11 * blue;
    }
    break :blk out;
};
/// the colors, dark to light
const by_tone = blk: {
    var out: [palette.rgb.len]u4 = std.simd.iota(u4, palette.rgb.len);
    std.sort.insertion(u4, &out, {}, struct {
        fn darker(_: void, a: u4, b: u4) bool {
            return tone[a] < tone[b];
        }
    }.darker);
    break :blk out;
};

/// of a big one the plates are larger
const big_from = 420;

/// its own lines, eyes and teeth stay drawn, every plane of it is rows of plates, lit by what it
/// was and by the light that climbs it
pub const Cast = struct {
    px: *const AlienShape,
    frame: Frame,
    clock: f64,

    pub fn of(px: *const AlienShape, clock: f64) Cast {
        return .{ .px = px, .frame = .of(px), .clock = clock };
    }

    /// the color of a px of it
    fn color(own: *const Cast, x: i32, y: i32, was: palette.Color) palette.Color {
        const px = own.px;
        if (is_mark(was) and own.around(x, y, is_mark) < 7) return .snow;
        if (was == .ink) {
            const line = own.around(x, y, is_ink) < 7;
            return if (line or own.at_rim(x, y)) .ink else .navy;
        }
        const big = own.frame.px > big_from;
        const plate: i32 = if (big) 4 else 3;
        const up = own.frame.foot - y;
        const row = if (big) up >> 2 else @divFloor(up, 3);
        const in_row = up - row * plate;
        const along = x + (row & 1) * plate;
        const column = if (big) along & 7 else @mod(along, 6);
        const light = tone[@backingInt(was)];
        const climbs = number.past(own.clock * 0.8, 44) * if (big) @as(f64, 0.25) else 1.0 / 3.0;
        const lit_row = @as(i32, @intFromFloat(@floor(climbs))) - row;
        const top = is_dark(px.at(x, y - 1)) or is_dark(px.at(x - 1, y));
        const bright = light >= own.frame.high and light > own.frame.low;
        const last = in_row == plate - 1;
        const seam = column == 0 and !last;
        const foot = in_row == 0 and column != 0 and column != 2 * plate - 1;
        var step: usize = 0;
        if (!seam and !foot) {
            const shines = top or last and light > own.frame.low;
            step = 1 + @as(usize, @intFromBool(bright)) + @intFromBool(shines);
        }
        if (lit_row == 0) step += 2;
        if (lit_row == 1) step += 1;
        if ((lit_row == 1 or lit_row == 2) and step == 2 and !top) return .green;
        const least: usize = @intFromBool(big or bright);
        return plates[@max(least, @min(plates.len - 1, step))];
    }

    fn around(
        own: *const Cast,
        x: i32,
        y: i32,
        comptime is: fn (palette.Color) bool,
    ) usize {
        var count: usize = 0;
        for (0..3) |i| for (0..3) |j| {
            const there = own.px.at(x + @as(i32, @intCast(i)) - 1, y + @as(i32, @intCast(j)) - 1);
            count += @intFromBool(is(there));
        };
        return count;
    }

    fn at_rim(own: *const Cast, x: i32, y: i32) bool {
        return own.px.is_free(x + 1, y) or own.px.is_free(x - 1, y) or
            own.px.is_free(x, y + 1) or own.px.is_free(x, y - 1);
    }
};
const plates = [_]palette.Color{ .ink, .navy, .blue, .sky, .snow };

fn is_mark(color: palette.Color) bool {
    return color == .snow or color == .peach;
}
fn is_ink(color: palette.Color) bool {
    return color == .ink;
}
fn is_dark(color: palette.Color) bool {
    return color == .ink or color == .clear;
}

/// the plates have climbed the share `covered` of it, 0 to 1, a bright rim ahead of them
pub fn settled(out: *AlienShape, cast: *const Cast, covered: f64) void {
    const climbed = covered * (cast.frame.high_px() + 5);
    var each = cast.px.drawn();
    while (each.next()) |dot| {
        const row = @divFloor(cast.frame.foot - dot.y, 3);
        const ragged = number.noise(@divFloor(dot.x + (row & 1), 3), row, 0);
        const since = climbed - @as(f64, @floatFromInt(row * 3)) - 2.4 * ragged;
        if (since <= 0) continue;
        const own = cast.color(dot.x, dot.y, dot.color);
        const rim: palette.Color = if (since < 2.5) .snow else .sky;
        const shown = if (own == .ink or since >= 5) own else rim;
        out.put(dot.x, dot.y, shown);
    }
}

const most_edge = 640;
const Edge = struct { x: i32, y: i32, angle: f64 };

/// every plate along its outline stands up at once; clean before it
pub fn raised(out: *AlienShape, cast: *const Cast, level: u2, far: f64) void {
    var edges: [most_edge]Edge = undefined;
    const frame = &cast.frame;
    const middle = [2]f64{ half(frame.left + frame.right), half(frame.top + frame.foot) };
    var n: usize = 0;
    var each = cast.px.drawn();
    while (each.next()) |dot| {
        if (!cast.at_rim(dot.x, dot.y)) continue;
        // a picture with more of an edge has the rest of it lie
        if (n == edges.len) break;
        const off = [2]f64{ whole(dot.x) - middle[0], whole(dot.y) - middle[1] };
        edges[n] = .{ .x = dot.x, .y = dot.y, .angle = trig.atan2(off[1], off[0]) };
        n += 1;
    }
    std.sort.pdq(Edge, edges[0..n], {}, struct {
        fn before(_: void, a: Edge, b: Edge) bool {
            return a.angle < b.angle;
        }
    }.before);
    const long = (2.2 + 0.6 * @as(f64, level)) * far;
    var was: ?Edge = null;
    for (edges[0..n]) |own| {
        if (was) |last| {
            const apart = trig.hypot(whole(own.x - last.x), whole(own.y - last.y));
            if (apart < 3.6) continue;
        }
        if (own.y > frame.foot - 2) continue;
        was = own;
        stands(out, cast.px, own, long);
    }
    out.outline(.ink);
}

fn stands(out: *AlienShape, px: *const AlienShape, own: Edge, long: f64) void {
    var goes = [2]f64{ 0, -4 };
    for (0..5) |i| for (0..5) |j| {
        const a = @as(i32, @intCast(i)) - 2;
        const b = @as(i32, @intCast(j)) - 2;
        if (!px.is_free(own.x + a, own.y + b)) continue;
        goes[0] += whole(a);
        goes[1] += whole(b);
    };
    const by = 1 / @max(1e-9, trig.hypot(goes[0], goes[1]));
    const u = goes[0] * by;
    const v = goes[1] * by;
    const steps = number.count_of(long * 2);
    const narrows = 1 / (long + 0.4);
    for (0..steps + 1) |nth| {
        const at = @as(f64, @floatFromInt(nth)) / 2;
        const wide = 1.3 * (1 - at * narrows);
        for ([_]f64{ -wide, 0, wide }) |aside| {
            const side: palette.Color = if (aside > 0) .blue else .sky;
            const color = if (at > long * 0.6) .snow else side;
            out.put_at(
                whole(own.x) + u * at - v * aside,
                whole(own.y) + v * at + u * aside,
                color,
            );
        }
    }
}

/// where the skin is as it comes off: px to the side it is for, the hand it goes to, from the feet
/// of whom it lay on; `gone` 0 to 1
pub const Slide = struct { side: f64, hand: [2]f64, gone: f64, big: bool };

const across = 4;
const down = 3;

/// it slips off as one, head first, then goes to pieces that swim to the hand; both clean before it
pub fn slides(out: *AlienShape, loose: *AlienShape, cast: *const Cast, own: Slide) void {
    const off: f64 = if (own.big) 20 else 15;
    const breaks = @max(0, (own.gone - 0.46) * (1.0 / 0.54));
    const frame = &cast.frame;
    const top = @min(-1, whole(frame.top));
    const share_of_top = 1 / top;
    if (breaks == 0) {
        var each = cast.px.drawn();
        while (each.next()) |dot| {
            const late = 0.55 * (1 - whole(dot.y) * share_of_top);
            const left = 1 - std.math.clamp(own.gone * 3 - late, 0, 1);
            const far = off * (1 - left * left * left);
            out.put_at(
                whole(dot.x) + own.side * far,
                whole(dot.y),
                cast.color(dot.x, dot.y, dot.color),
            );
        }
        return;
    }
    // the cell nearest the hand leaves first, the top before the foot
    const first = order_of(frame.left, frame.top, own.side);
    const second = order_of(frame.right, frame.top, own.side);
    const lasts = order_of(if (own.side < 0) frame.right else frame.left, frame.foot, own.side);
    const from = @min(first, second);
    const span = 1 / @max(1, lasts - from);
    var row = @divFloor(frame.top, down);
    while (row <= @divFloor(frame.foot, down)) : (row += 1) {
        var column = @divFloor(frame.left, across);
        while (column <= @divFloor(frame.right, across)) : (column += 1) {
            const order = order_of(column * across, row * down, own.side) - from;
            const late = std.math.clamp(order * span, 0, 1);
            const flies = (breaks * 1.75 - late * 0.85) * (1.0 / 0.8);
            const at = [2]i32{ column * across, row * down };
            if (flies <= 0) keeps(out, cast, at, own.side * off) else if (flies < 1) {
                leaves(loose, cast, at, own, off, flies);
            }
        }
    }
    loose.outline(.ink);
    out.lay(loose);
}

fn order_of(x: i32, y: i32, side: f64) f64 {
    return -whole(x) * side + whole(y) * 0.5;
}

fn keeps(out: *AlienShape, cast: *const Cast, at: [2]i32, off: f64) void {
    for (0..across) |i| for (0..down) |j| {
        const x = at[0] + @as(i32, @intCast(i));
        const y = at[1] + @as(i32, @intCast(j));
        if (cast.px.is_free(x, y)) continue;
        out.put_at(whole(x) + off, whole(y), cast.color(x, y, cast.px.at(x, y)));
    };
}

// one cell of it as a scale on its way to the hand
fn leaves(
    loose: *AlienShape,
    cast: *const Cast,
    at: [2]i32,
    own: Slide,
    off: f64,
    flies: f64,
) void {
    var drawn: usize = 0;
    for (0..across) |i| for (0..down) |j| {
        const x = at[0] + @as(i32, @intCast(i));
        drawn += @intFromBool(!cast.px.is_free(x, at[1] + @as(i32, @intCast(j))));
    };
    if (drawn < 4) return;
    const third = @mod(@divFloor(at[0], across) + @divFloor(at[1], down), 3) == 0;
    const bow: f64 = if (third) -0.35 else 1;
    const way: Way = .{
        .from = .{ whole(at[0]) + own.side * off + 2, whole(at[1]) + 1 },
        .to = own.hand,
        .bow = bow,
    };
    const share = number.power(1.35, flies);
    const now = way.spot(share);
    const next = way.spot(share + 0.05);
    scales.scale(loose, .{
        .at = now,
        .angle = trig.atan2(next[1] - now[1], next[0] - now[0]) * (180.0 / std.math.pi),
        .long = 5.4,
        .turn = whole(at[0] + at[1]) + cast.clock * 0.4,
        .wide = 1.6,
    });
}

const Way = struct {
    from: [2]f64,
    to: [2]f64,
    bow: f64,

    fn spot(own: *const Way, share: f64) [2]f64 {
        const high = 11 * trig.sin(std.math.pi * share) * own.bow;
        return .{
            number.mix(own.from[0], own.to[0], share),
            number.mix(own.from[1], own.to[1], share) - high,
        };
    }
};

fn whole(value: i32) f64 {
    return @floatFromInt(value);
}
fn half(value: i32) f64 {
    return whole(value) / 2;
}

test {
    _ = @import("test_plating.zig");
}
