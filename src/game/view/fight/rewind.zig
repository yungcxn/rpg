//! Homesick's rewind line: the trail traced home in bright pixels on the ground, then fading

const std = @import("std");
const palette = @import("palette");
const fx_particles = @import("../../fx/particles.zig");
const fx_particles_kinds = @import("../../fx/particles/kinds.zig");
const CardsHomesickRewind = @import("../../cards/Homesick/Rewind.zig");
const CardsHomesick = @import("../../cards/Homesick.zig");
const Sorted = @import("../Sorted.zig");
const art_base_sheet = @import("../../art/base/sheet.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");

const Px = [2]i32;

// the line keeps this many px nearest its head; a longer trail loses its far end
pub const max_px = 128;
const max_pairs = max_px / 2 + 1;
// a 2 px shape a pair (a dot for an odd last one) for the core and its glow, the head's star
pub const max_sprites = 2 * max_pairs + 1;
// px behind the head drawn white hot, cooler after
const hot_px = 40;

pub fn add(sorted: *Sorted, rewind: *const CardsHomesickRewind, draw_t: f32) void {
    var out: [max_sprites]engine_shaders_layout.Sprite = undefined;
    for (sprites(rewind, draw_t, &out)) |sprite| sorted.add_ground(sprite);
}

const Tone = struct { core: palette.Color, glow: ?palette.Color };

// the core one px wide, its glow beside it (under a flat run, right of a steep one), drawn
// first so the core lies over it
fn sprites(
    rewind: *const CardsHomesickRewind,
    draw_t: f32,
    out: *[max_sprites]engine_shaders_layout.Sprite,
) []const engine_shaders_layout.Sprite {
    var points: CardsHomesickRewind.Line = undefined;
    const line = rewind.line(&points, draw_t);
    if (line.len == 0) return out[0..0];
    var px: [max_px]Px = undefined;
    const trail = raster(line, rewind.feet, &px);
    const fade = rewind.faded();
    var n: usize = 0;
    for ([_]bool{ true, false }) |glow| {
        var i: usize = 0;
        while (i < trail.len) : (i += 2) {
            const covered = cover(trail[i..@min(i + 2, trail.len)]);
            const colors = tone(i, fade);
            const color = if (glow) colors.glow orelse continue else colors.core;
            const beside: Px = if (covered.shape == .tall) .{ 1, 0 } else .{ 0, 1 };
            const side: Px = if (glow) beside else .{ 0, 0 };
            const origin_px = Px{ covered.origin[0] + side[0], covered.origin[1] + side[1] };
            out[n] = at(origin_px, fx_particles.shape_cell(covered.shape, color, true));
            n += 1;
        }
    }
    if (fade == 0) {
        out[n] = at(trail[0], fx_particles.shape_cell(.plus, .snow, true));
        n += 1;
    }
    return out[0..n];
}

// the colors `i` px behind the head, stepping down the cool ramp in thirds of the fade
fn tone(i: usize, fade: u8) Tone {
    return switch (@as(usize, fade) * 3 / (CardsHomesickRewind.fade_ticks + 1)) {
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
    var point = line.len - 1;
    while (point > 0 and n < max_px) {
        point -= 1;
        n = bresenham(out, n, to_px(line[point], feet));
    }
    return out[0..n];
}

fn to_px(point: [2]f32, feet: [2]f32) Px {
    return .{
        @intFromFloat(@floor(point[0] + feet[0])),
        @intFromFloat(@floor(point[1] + feet[1])),
    };
}

// appends the px from the last one in `out` to `to`, the last one not again
fn bresenham(out: *[max_px]Px, start: usize, to: Px) usize {
    var n = start;
    var pen = out[n - 1];
    const dx: i32 = @intCast(@abs(to[0] - pen[0]));
    const dy: i32 = -@as(i32, @intCast(@abs(to[1] - pen[1])));
    const sx: i32 = if (pen[0] < to[0]) 1 else -1;
    const sy: i32 = if (pen[1] < to[1]) 1 else -1;
    var err = dx + dy;
    while (pen[0] != to[0] or pen[1] != to[1]) {
        if (n == max_px) return n;
        const doubled_err = 2 * err;
        if (doubled_err >= dy) {
            err += dy;
            pen[0] += sx;
        }
        if (doubled_err <= dx) {
            err += dx;
            pen[1] += sy;
        }
        out[n] = pen;
        n += 1;
    }
    return n;
}

const Cover = struct { shape: fx_particles_kinds.Shape, origin: Px };

// the particle shape over one px or two neighbors; each 2 px shape has its origin on the
// pair's left column and lower row (the sheet, `covers`)
fn cover(pair: []const Px) Cover {
    const first = pair[0];
    if (pair.len == 1) return .{ .shape = .dot, .origin = first };
    const second = pair[1];
    const shape: fx_particles_kinds.Shape = shape: {
        if (first[1] == second[1]) break :shape .wide;
        if (first[0] == second[0]) break :shape .tall;
        if ((second[0] - first[0]) * (second[1] - first[1]) > 0) break :shape .slash;
        break :shape .lash;
    };
    return .{ .shape = shape, .origin = .{ @min(first[0], second[0]), @max(first[1], second[1]) } };
}

fn at(px: Px, cell: u32) engine_shaders_layout.Sprite {
    const origin = fx_particles.origin;
    const x = @as(f32, @floatFromInt(px[0])) - origin[0];
    const y = @as(f32, @floatFromInt(px[1])) - origin[1];
    return engine_sheet_cell.flat(engine_sheet_cell.sprite(x, y, cell, 1, 1));
}

// the px each 2 px shape draws, off its origin px
const covers = [_]struct { fx_particles_kinds.Shape, [2]Px }{
    .{ .wide, .{ .{ 0, 0 }, .{ 1, 0 } } },
    .{ .tall, .{ .{ 0, -1 }, .{ 0, 0 } } },
    .{ .slash, .{ .{ 0, -1 }, .{ 1, 0 } } },
    .{ .lash, .{ .{ 1, -1 }, .{ 0, 0 } } },
};

fn begun(trail: []const [2]f32) CardsHomesickRewind {
    var homesick: CardsHomesick = .{};
    for (trail) |point| homesick.step(point, false);
    var rewind: CardsHomesickRewind = .{};
    rewind.begin(&homesick, .{ 0, 0 });
    return rewind;
}

fn whole_line(rewind: *CardsHomesickRewind, px: *[max_px]Px) []const Px {
    while (rewind.beat() != .fade) rewind.step();
    var points: CardsHomesickRewind.Line = undefined;
    return raster(rewind.line(&points, 1), rewind.feet, px);
}

test "the line's px: each next to the one before, from the head back to where it began" {
    const t = std.testing;
    var rewind = begun(&.{ .{ 10, 10 }, .{ 13, 10 }, .{ 13, 14 }, .{ 40, 30 }, .{ 41, 31 } });
    var px: [max_px]Px = undefined;
    const trail = whole_line(&rewind, &px);
    try t.expectEqual(Px{ 10, 10 }, trail[0]);
    try t.expectEqual(Px{ 41, 31 }, trail[trail.len - 1]);
    for (trail[0 .. trail.len - 1], trail[1..]) |before, after| {
        try t.expect(@abs(before[0] - after[0]) <= 1 and @abs(before[1] - after[1]) <= 1);
        try t.expect(before[0] != after[0] or before[1] != after[1]);
    }
}

test "a trail longer than the budget keeps the px nearest the head" {
    const t = std.testing;
    var rewind = begun(&.{ .{ 0, 0 }, .{ 300, 0 } });
    var px: [max_px]Px = undefined;
    const trail = whole_line(&rewind, &px);
    try t.expectEqual(@as(usize, max_px), trail.len);
    try t.expectEqual(Px{ 0, 0 }, trail[0]);
    try t.expectEqual(Px{ max_px - 1, 0 }, trail[max_px - 1]);
}

test "the sheet draws each 2 px shape's px where covers says, nothing else" {
    const t = std.testing;
    for (covers) |entry| {
        const cell: engine_shaders_layout.Cell =
            @bitCast(fx_particles.shape_cell(entry[0], .snow, false));
        const tile_x = @as(usize, cell.tx) * engine_shaders_layout.tile_px;
        const tile_y = @as(usize, cell.ty) * engine_shaders_layout.tile_px;
        var lit: usize = 0;
        for (0..engine_shaders_layout.tile_px) |y| for (0..engine_shaders_layout.tile_px) |x| {
            if (art_base_sheet.pixel(tile_x + x, tile_y + y) == 0) continue;
            lit += 1;
            const origin_x: i32 = @intFromFloat(fx_particles.origin[0]);
            const origin_y: i32 = @intFromFloat(fx_particles.origin[1]);
            const off = Px{ @as(i32, @intCast(x)) - origin_x, @as(i32, @intCast(y)) - origin_y };
            try t.expect(std.meta.eql(off, entry[1][0]) or std.meta.eql(off, entry[1][1]));
        };
        try t.expectEqual(@as(usize, 2), lit);
    }
}

test "every neighbor pair gets the shape that draws exactly those two px" {
    const t = std.testing;
    const center = Px{ 50, 50 };
    for ([_]i32{ -1, 0, 1 }) |dx| for ([_]i32{ -1, 0, 1 }) |dy| {
        if (dx == 0 and dy == 0) continue;
        const neighbor = Px{ center[0] + dx, center[1] + dy };
        const covered = cover(&.{ center, neighbor });
        const offs = for (covers) |entry| {
            if (entry[0] == covered.shape) break entry[1];
        } else return error.NoCover;
        var got: [2]Px = undefined;
        for (offs, &got) |off, *slot| {
            slot.* = .{ covered.origin[0] + off[0], covered.origin[1] + off[1] };
        }
        const forward = std.meta.eql(got, [2]Px{ center, neighbor });
        try t.expect(forward or std.meta.eql(got, [2]Px{ neighbor, center }));
    };
}

test "the sprites: a shape a pair and its glow, the head's star while tracing, gone once faded" {
    const t = std.testing;
    var rewind = begun(&.{ .{ 0, 0 }, .{ 40, 0 } });
    var out: [max_sprites]engine_shaders_layout.Sprite = undefined;
    try t.expectEqual(@as(usize, 0), sprites(&rewind, 1, &out).len);
    // 41 px from 40 back to 0
    const pairs = (41 + 1) / 2;
    while (!rewind.landed()) rewind.step();
    try t.expectEqual(@as(usize, 2 * pairs + 1), sprites(&rewind, 1, &out).len);
    var was: usize = 2 * pairs;
    rewind.step();
    while (rewind.beat() == .fade) : (rewind.step()) {
        const count = sprites(&rewind, 1, &out).len;
        try t.expect((count == 2 * pairs or count == pairs) and count <= was);
        was = count;
    }
    try t.expectEqual(@as(usize, pairs), was);
    try t.expectEqual(@as(usize, 0), sprites(&rewind, 1, &out).len);
}

test "the most px make no more sprites than the budget" {
    const t = std.testing;
    var rewind = begun(&.{ .{ 0, 0 }, .{ 37, 300 } });
    while (!rewind.landed()) rewind.step();
    var out: [max_sprites]engine_shaders_layout.Sprite = undefined;
    try t.expectEqual(@as(usize, max_sprites), sprites(&rewind, 1, &out).len + 2);
}
