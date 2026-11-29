// drawing helpers for px on palette index grids (0 clear): rotsprite rotation, outlines
const std = @import("std");
const palette = @import("palette");

pub const Grid = struct { w: usize, h: usize, px: []u8 };

// scale2x (epx): doubles a grid, keeping edges crisp instead of blocky
fn scale2x(gpa: std.mem.Allocator, g: Grid) !Grid {
    const w = g.w * 2;
    const h = g.h * 2;
    const out = try gpa.alloc(u8, w * h);
    for (0..g.h) |y| for (0..g.w) |x| {
        const p = g.px[y * g.w + x];
        const a = if (y > 0) g.px[(y - 1) * g.w + x] else p;
        const b = if (x + 1 < g.w) g.px[y * g.w + x + 1] else p;
        const c = if (x > 0) g.px[y * g.w + x - 1] else p;
        const d = if (y + 1 < g.h) g.px[(y + 1) * g.w + x] else p;
        var e = [4]u8{ p, p, p, p };
        if (c == a and c != d and a != b) e[0] = a;
        if (a == b and a != c and b != d) e[1] = b;
        if (d == c and d != b and c != a) e[2] = c;
        if (b == d and b != a and d != c) e[3] = d;
        out[(2 * y) * w + 2 * x] = e[0];
        out[(2 * y) * w + 2 * x + 1] = e[1];
        out[(2 * y + 1) * w + 2 * x] = e[2];
        out[(2 * y + 1) * w + 2 * x + 1] = e[3];
    };
    return .{ .w = w, .h = h, .px = out };
}

const up_steps = 3;

// rotsprite: scale2x three times, then sample the 8x image at each output pixel's rotated
// center. `deg` clockwise around (px, py) in grid pixels; the output keeps the grid size
pub fn rotate(gpa: std.mem.Allocator, g: Grid, deg: f32, px: f32, py: f32) !Grid {
    var big = g;
    var owned: ?[]u8 = null;
    for (0..up_steps) |_| {
        const next = try scale2x(gpa, big);
        if (owned) |o| gpa.free(o);
        owned = next.px;
        big = next;
    }
    defer if (owned) |o| gpa.free(o);
    const k: f32 = 1 << up_steps;
    const out = try gpa.alloc(u8, g.w * g.h);
    const r = deg * std.math.pi / 180;
    const cs = @cos(r);
    const sn = @sin(r);
    for (0..g.h) |y| for (0..g.w) |x| {
        const dx = @as(f32, @floatFromInt(x)) + 0.5 - px;
        const dy = @as(f32, @floatFromInt(y)) + 0.5 - py;
        // inverse rotation: where this pixel came from
        const sx = (dx * cs + dy * sn + px) * k;
        const sy = (-dx * sn + dy * cs + py) * k;
        const ix: isize = @intFromFloat(@floor(sx));
        const iy: isize = @intFromFloat(@floor(sy));
        const inside = ix >= 0 and iy >= 0 and ix < big.w and iy < big.h;
        const at = iy * @as(isize, @intCast(big.w)) + ix;
        out[y * g.w + x] = if (inside) big.px[@intCast(at)] else 0;
    };
    return .{ .w = g.w, .h = g.h, .px = out };
}

const ink = 1;

// a 1 px outline on the clear pixels around the art. selective: where the art faces the
// upper left light the outline takes the touching color's darker ramp step instead of ink
pub fn outline(gpa: std.mem.Allocator, g: Grid, selective: bool) !Grid {
    const out = try gpa.dupe(u8, g.px);
    for (0..g.h) |y| for (0..g.w) |x| {
        if (g.px[y * g.w + x] != 0) continue;
        const right = if (x + 1 < g.w) g.px[y * g.w + x + 1] else 0;
        const below = if (y + 1 < g.h) g.px[(y + 1) * g.w + x] else 0;
        const left = if (x > 0) g.px[y * g.w + x - 1] else 0;
        const above = if (y > 0) g.px[(y - 1) * g.w + x] else 0;
        if (right == 0 and below == 0 and left == 0 and above == 0) continue;
        // art to the right or below: this pixel sits on the art's lit side
        const lit = if (right != 0) right else below;
        const on_lit_side = left == 0 and above == 0 and lit != 0 and lit != ink;
        out[y * g.w + x] = if (selective and on_lit_side)
            @backingInt(palette.ramps[lit].down)
        else
            ink;
    };
    return .{ .w = g.w, .h = g.h, .px = out };
}

test "scale2x: epx on a checker diagonal" {
    const gpa = std.testing.allocator;
    var px = [_]u8{ 1, 0, 0, 1 };
    const s = try scale2x(gpa, .{ .w = 2, .h = 2, .px = &px });
    defer gpa.free(s.px);
    const want = [_]u8{ 1, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 1 };
    try std.testing.expectEqualSlices(u8, &want, s.px);
}

test "rotate by 0 is the identity, by 90 a quarter turn" {
    const gpa = std.testing.allocator;
    var px = [_]u8{
        0, 5, 0, 0,
        0, 5, 0, 0,
        0, 5, 5, 0,
        0, 0, 0, 0,
    };
    const g: Grid = .{ .w = 4, .h = 4, .px = &px };
    const same = try rotate(gpa, g, 0, 2, 2);
    defer gpa.free(same.px);
    try std.testing.expectEqualSlices(u8, &px, same.px);
    const q = try rotate(gpa, g, 90, 2, 2);
    defer gpa.free(q.px);
    // the vertical bar lies horizontal now, the foot points down
    for ([_]usize{ 1 * 4 + 1, 1 * 4 + 2, 1 * 4 + 3, 2 * 4 + 1 }) |i| {
        try std.testing.expectEqual(@as(u8, 5), q.px[i]);
    }
}

test "outline wraps the art, selective lightens the lit side" {
    const gpa = std.testing.allocator;
    var px = [_]u8{
        0, 0, 0,
        0, 9, 0,
        0, 0, 0,
    };
    const g: Grid = .{ .w = 3, .h = 3, .px = &px };
    const hard = try outline(gpa, g, false);
    defer gpa.free(hard.px);
    try std.testing.expectEqualSlices(u8, &.{ 0, 1, 0, 1, 9, 1, 0, 1, 0 }, hard.px);
    const soft = try outline(gpa, g, true);
    defer gpa.free(soft.px);
    try std.testing.expectEqual(@backingInt(palette.ramps[9].down), soft.px[1]);
    try std.testing.expectEqual(@as(u8, 1), soft.px[5]);
}

pub const Smear = struct {
    w: usize,
    h: usize,
    // arc center (the shoulder or hand), outer radius (the blade tip's path)
    cx: f32,
    cy: f32,
    radius: f32,
    // the swing runs from `from` to `to` degrees, clockwise from the right when to > from
    from: f32,
    to: f32,
    // thickness at the widest point, where along the arc it is (0 trailing end, 1 the
    // blade), and the share of it left at the blade
    thick: f32,
    peak: f32 = 0.7,
    lead: f32 = 0.6,
    // colors from the outer rim inward, the last fills the rest
    bands: []const u8 = &.{ 15, 13, 11 },
};

// a slash smear: a crescent along the blade tip's path, tapering to a point behind the
// blade, banded from the bright rim inward
pub fn smear(gpa: std.mem.Allocator, s: Smear) !Grid {
    const out = try gpa.alloc(u8, s.w * s.h);
    @memset(out, 0);
    const span = s.to - s.from;
    for (0..s.h) |y| for (0..s.w) |x| {
        const dx = @as(f32, @floatFromInt(x)) + 0.5 - s.cx;
        const dy = @as(f32, @floatFromInt(y)) + 0.5 - s.cy;
        const r = @sqrt(dx * dx + dy * dy);
        if (r > s.radius or r < 0.5) continue;
        var ang = std.math.atan2(dy, dx) * 180 / std.math.pi;
        // the angle's turn nearest the arc
        while (ang < @min(s.from, s.to) - 180) ang += 360;
        while (ang > @max(s.from, s.to) + 180) ang -= 360;
        const t = (ang - s.from) / span;
        if (t < 0 or t > 1) continue;
        const shape = if (t < s.peak)
            @sqrt(t / s.peak)
        else
            1 - (1 - s.lead) * (t - s.peak) / (1 - s.peak);
        const depth = s.radius - r;
        const th = s.thick * shape;
        if (depth >= th) continue;
        const band: usize = @intFromFloat(@floor(depth));
        out[y * s.w + x] = s.bands[@min(band, s.bands.len - 1)];
    };
    return .{ .w = s.w, .h = s.h, .px = out };
}

test "smear: thick in the middle, thin at the trailing end, rim bright" {
    const gpa = std.testing.allocator;
    const g = try smear(gpa, .{
        .w = 32,
        .h = 32,
        .cx = 16,
        .cy = 16,
        .radius = 15,
        .from = -90,
        .to = 90,
        .thick = 5,
    });
    defer gpa.free(g.px);
    var mid: usize = 0;
    var tail: usize = 0;
    for (16..32) |x| mid += @intFromBool(g.px[16 * 32 + x] != 0);
    for (0..32) |y| tail += @intFromBool(g.px[y * 32 + 17] != 0 and y < 8);
    try std.testing.expect(mid >= 4);
    try std.testing.expect(tail <= 2);
    try std.testing.expectEqual(@as(u8, 15), g.px[16 * 32 + 30]);
}
