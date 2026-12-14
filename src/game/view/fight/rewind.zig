//! Homesick's rewind line: the trail traced home in bright pixels on the ground, then fading

const std = @import("std");
const palette = @import("palette");
const particles = @import("../../fx/particles.zig");
const Rewind = @import("../../cards/Homesick/Rewind.zig");
const Homesick = @import("../../cards/Homesick.zig");
const Sorted = @import("../Sorted.zig");
const kite = @import("../mobs/kite.zig");
const art_sheet = @import("../../art/base/sheet.zig");
const engine = @import("engine");

const Px = [2]i32;

// the line keeps this many px nearest its head; a longer trail loses its far end
pub const max_px = 128;
const max_pairs = max_px / 2 + 1;
// a 2 px shape a pair (a dot for an odd last one) for the core and its glow, the head's star
pub const max_sprites = 2 * max_pairs + 1;
// px behind the head drawn white hot, cooler after
const hot_px = 40;

comptime {
    std.debug.assert(kite.max_wire_dots + 1 + max_sprites <= Sorted.ground_max);
}

pub fn add(sorted: *Sorted, r: *const Rewind, draw_t: f32) void {
    var out: [max_sprites]engine.layout.Sprite = undefined;
    for (sprites(r, draw_t, &out)) |s| sorted.add_ground(s);
}

const Tone = struct { core: palette.Color, glow: ?palette.Color };

// the core one px wide, its glow beside it (under a flat run, right of a steep one), drawn
// first so the core lies over it
fn sprites(
    r: *const Rewind,
    draw_t: f32,
    out: *[max_sprites]engine.layout.Sprite,
) []const engine.layout.Sprite {
    var points: Rewind.Line = undefined;
    const line = r.line(&points, draw_t);
    if (line.len == 0) return out[0..0];
    var px: [max_px]Px = undefined;
    const trail = raster(line, r.feet, &px);
    const fade = r.faded();
    var n: usize = 0;
    for ([_]bool{ true, false }) |glow| {
        var i: usize = 0;
        while (i < trail.len) : (i += 2) {
            const c = cover(trail[i..@min(i + 2, trail.len)]);
            const t = tone(i, fade);
            const color = if (glow) t.glow orelse continue else t.core;
            const beside: Px = if (c.shape == .tall) .{ 1, 0 } else .{ 0, 1 };
            const side: Px = if (glow) beside else .{ 0, 0 };
            const o = Px{ c.origin[0] + side[0], c.origin[1] + side[1] };
            out[n] = at(o, particles.shape_cell(c.shape, color, true));
            n += 1;
        }
    }
    if (fade == 0) {
        out[n] = at(trail[0], particles.shape_cell(.plus, .snow, true));
        n += 1;
    }
    return out[0..n];
}

// the colors `i` px behind the head, stepping down the cool ramp in thirds of the fade
fn tone(i: usize, fade: u8) Tone {
    return switch (@as(usize, fade) * 3 / (Rewind.fade_ticks + 1)) {
        0 => if (i < hot_px) .{ .core = .snow, .glow = .sky } else .{ .core = .sky, .glow = .blue },
        1 => .{ .core = .sky, .glow = .blue },
        else => .{ .core = .blue, .glow = null },
    };
}

// the line's px from its head (the last point) back to where it began, each next to the one
// before, the feet added and at most max_px
fn raster(line: []const @Vector(2, f32), feet: [2]f32, out: *[max_px]Px) []const Px {
    out[0] = to_px(line[line.len - 1], feet);
    var n: usize = 1;
    var k = line.len - 1;
    while (k > 0 and n < max_px) {
        k -= 1;
        n = bresenham(out, n, to_px(line[k], feet));
    }
    return out[0..n];
}

fn to_px(p: [2]f32, feet: [2]f32) Px {
    return .{ @intFromFloat(@floor(p[0] + feet[0])), @intFromFloat(@floor(p[1] + feet[1])) };
}

// appends the px from the last one in `out` to `to`, the last one not again
fn bresenham(out: *[max_px]Px, n0: usize, to: Px) usize {
    var n = n0;
    var p = out[n - 1];
    const dx: i32 = @intCast(@abs(to[0] - p[0]));
    const dy: i32 = -@as(i32, @intCast(@abs(to[1] - p[1])));
    const sx: i32 = if (p[0] < to[0]) 1 else -1;
    const sy: i32 = if (p[1] < to[1]) 1 else -1;
    var err = dx + dy;
    while (p[0] != to[0] or p[1] != to[1]) {
        if (n == max_px) return n;
        const e2 = 2 * err;
        if (e2 >= dy) {
            err += dy;
            p[0] += sx;
        }
        if (e2 <= dx) {
            err += dx;
            p[1] += sy;
        }
        out[n] = p;
        n += 1;
    }
    return n;
}

const Cover = struct { shape: particles.Shape, origin: Px };

// the particle shape over one px or two neighbors; each 2 px shape has its origin on the
// pair's left column and lower row (the sheet, `covers`)
fn cover(pair: []const Px) Cover {
    const a = pair[0];
    if (pair.len == 1) return .{ .shape = .dot, .origin = a };
    const b = pair[1];
    const shape: particles.Shape = shape: {
        if (a[1] == b[1]) break :shape .wide;
        if (a[0] == b[0]) break :shape .tall;
        if ((b[0] - a[0]) * (b[1] - a[1]) > 0) break :shape .slash;
        break :shape .lash;
    };
    return .{ .shape = shape, .origin = .{ @min(a[0], b[0]), @max(a[1], b[1]) } };
}

fn at(p: Px, cell: u32) engine.layout.Sprite {
    const o = particles.origin;
    const x = @as(f32, @floatFromInt(p[0])) - o[0];
    const y = @as(f32, @floatFromInt(p[1])) - o[1];
    return engine.cell.flat(engine.cell.sprite(x, y, cell, 1, 1));
}

// the px each 2 px shape draws, off its origin px
const covers = [_]struct { particles.Shape, [2]Px }{
    .{ .wide, .{ .{ 0, 0 }, .{ 1, 0 } } },
    .{ .tall, .{ .{ 0, -1 }, .{ 0, 0 } } },
    .{ .slash, .{ .{ 0, -1 }, .{ 1, 0 } } },
    .{ .lash, .{ .{ 1, -1 }, .{ 0, 0 } } },
};

fn begun(trail: []const [2]f32) Rewind {
    var h: Homesick = .{};
    for (trail) |p| h.step(p, false);
    var r: Rewind = .{};
    r.begin(&h, .{ 0, 0 });
    return r;
}

fn whole_line(r: *Rewind, px: *[max_px]Px) []const Px {
    while (r.beat() != .fade) r.step();
    var points: Rewind.Line = undefined;
    return raster(r.line(&points, 1), r.feet, px);
}

test "the line's px: each next to the one before, from the head back to where it began" {
    const t = std.testing;
    var r = begun(&.{ .{ 10, 10 }, .{ 13, 10 }, .{ 13, 14 }, .{ 40, 30 }, .{ 41, 31 } });
    var px: [max_px]Px = undefined;
    const trail = whole_line(&r, &px);
    try t.expectEqual(Px{ 10, 10 }, trail[0]);
    try t.expectEqual(Px{ 41, 31 }, trail[trail.len - 1]);
    for (trail[0 .. trail.len - 1], trail[1..]) |a, b| {
        try t.expect(@abs(a[0] - b[0]) <= 1 and @abs(a[1] - b[1]) <= 1);
        try t.expect(a[0] != b[0] or a[1] != b[1]);
    }
}

test "a trail longer than the budget keeps the px nearest the head" {
    const t = std.testing;
    var r = begun(&.{ .{ 0, 0 }, .{ 300, 0 } });
    var px: [max_px]Px = undefined;
    const trail = whole_line(&r, &px);
    try t.expectEqual(@as(usize, max_px), trail.len);
    try t.expectEqual(Px{ 0, 0 }, trail[0]);
    try t.expectEqual(Px{ max_px - 1, 0 }, trail[max_px - 1]);
}

test "the sheet draws each 2 px shape's px where covers says, nothing else" {
    const t = std.testing;
    for (covers) |c| {
        const cell: engine.layout.Cell = @bitCast(particles.shape_cell(c[0], .snow, false));
        const x0 = @as(usize, cell.tx) * engine.layout.tile_px;
        const y0 = @as(usize, cell.ty) * engine.layout.tile_px;
        var lit: usize = 0;
        for (0..engine.layout.tile_px) |y| for (0..engine.layout.tile_px) |x| {
            if (art_sheet.pixel(x0 + x, y0 + y) == 0) continue;
            lit += 1;
            const ox: i32 = @intFromFloat(particles.origin[0]);
            const oy: i32 = @intFromFloat(particles.origin[1]);
            const off = Px{ @as(i32, @intCast(x)) - ox, @as(i32, @intCast(y)) - oy };
            try t.expect(std.meta.eql(off, c[1][0]) or std.meta.eql(off, c[1][1]));
        };
        try t.expectEqual(@as(usize, 2), lit);
    }
}

test "every neighbor pair gets the shape that draws exactly those two px" {
    const t = std.testing;
    const a = Px{ 50, 50 };
    for ([_]i32{ -1, 0, 1 }) |dx| for ([_]i32{ -1, 0, 1 }) |dy| {
        if (dx == 0 and dy == 0) continue;
        const b = Px{ a[0] + dx, a[1] + dy };
        const c = cover(&.{ a, b });
        const offs = for (covers) |k| {
            if (k[0] == c.shape) break k[1];
        } else return error.NoCover;
        var got: [2]Px = undefined;
        for (offs, &got) |off, *g| g.* = .{ c.origin[0] + off[0], c.origin[1] + off[1] };
        const same = std.meta.eql(got, [2]Px{ a, b }) or std.meta.eql(got, [2]Px{ b, a });
        try t.expect(same);
    };
}

test "the sprites: a shape a pair and its glow, the head's star while tracing, gone once faded" {
    const t = std.testing;
    var r = begun(&.{ .{ 0, 0 }, .{ 40, 0 } });
    var out: [max_sprites]engine.layout.Sprite = undefined;
    try t.expectEqual(@as(usize, 0), sprites(&r, 1, &out).len);
    // 41 px from 40 back to 0
    const pairs = (41 + 1) / 2;
    while (!r.landed()) r.step();
    try t.expectEqual(@as(usize, 2 * pairs + 1), sprites(&r, 1, &out).len);
    var was: usize = 2 * pairs;
    r.step();
    while (r.beat() == .fade) : (r.step()) {
        const n = sprites(&r, 1, &out).len;
        try t.expect((n == 2 * pairs or n == pairs) and n <= was);
        was = n;
    }
    try t.expectEqual(@as(usize, pairs), was);
    try t.expectEqual(@as(usize, 0), sprites(&r, 1, &out).len);
}

test "the most px make no more sprites than the budget" {
    const t = std.testing;
    var r = begun(&.{ .{ 0, 0 }, .{ 37, 300 } });
    while (!r.landed()) r.step();
    var out: [max_sprites]engine.layout.Sprite = undefined;
    try t.expectEqual(@as(usize, max_sprites), sprites(&r, 1, &out).len + 2);
}
