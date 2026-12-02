// drawing helpers for px on palette index grids (0 clear): rotsprite rotation, outlines,
// slash smears, blades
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
    // set: a band instead, this share of `thick` at the trailing end, full from 1 - tail on
    tail: ?f32 = null,
    // colors from the outer rim inward, the last fills the rest
    bands: []const u8 = &.{ 15, 13, 11 },
};

// a slash smear: a crescent along the blade tip's path, tapering to a point behind the
// blade, banded from the bright rim inward
pub fn smear(gpa: std.mem.Allocator, s: Smear) !Grid {
    const out = try gpa.alloc(u8, s.w * s.h);
    @memset(out, 0);
    // f64: pixels on the rim must land where the first (python) drawings put them
    const from: f64 = s.from;
    const to: f64 = s.to;
    const span = to - from;
    for (0..s.h) |y| for (0..s.w) |x| {
        const dx = @as(f64, @floatFromInt(x)) + 0.5 - s.cx;
        const dy = @as(f64, @floatFromInt(y)) + 0.5 - s.cy;
        const r = @sqrt(dx * dx + dy * dy);
        if (r > s.radius or r < 1) continue;
        var ang = std.math.atan2(dy, dx) * 180 / std.math.pi;
        // the angle's turn nearest the arc
        while (ang < @min(from, to) - 180) ang += 360;
        while (ang > @max(from, to) + 180) ang -= 360;
        const t = (ang - from) / span;
        if (t < 0 or t > 1) continue;
        const peak: f64 = s.peak;
        const shape = if (s.tail) |tail|
            @min(1.0, tail + t)
        else if (t < peak)
            @sqrt(t / peak)
        else
            1 - (1 - s.lead) * (t - peak) / (1 - peak);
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

// a claw rake: three parallel marks on the claws' path, an arc around (cx, cy), the outer
// mark's rim at `radius`, from the tail (`from` deg, clockwise from the right when to >
// from) to the head at the paw (`to`); `gap` px between the marks' rims, all as long as the
// outer one (no fan of shrinking arcs), each inner mark `stagger` px further back
pub const Rake = struct {
    cx: f64,
    cy: f64,
    radius: f64,
    from: f64,
    to: f64,
    thick: f64,
    gap: f64,
    stagger: f64 = 0,
    // colors from a mark's rim inward; the thin ends (under 2 px) take the rim's
    bands: []const u8,
    // fading: this share of every mark is gone from its tail, the rest tapers anew
    erode: f64 = 0,
};

const claws = 3;
// a mark is widest this far along, its head keeps this share: a tear, pointed at both ends
const rake_peak = 0.6;
const rake_head = 0.3;
const full_mark = 2;

// marks go on clear pixels only, the outer mark first
pub fn rake(g: Grid, r: Rake) void {
    const deg = 180.0 / std.math.pi;
    const mid = (r.from + r.to) / 2;
    const back = std.math.sign(r.to - r.from) * r.stagger;
    for (0..claws) |k| {
        const kf: f64 = @floatFromInt(k);
        const rim = r.radius - r.gap * kf;
        const span = (r.to - r.from) * r.radius / rim;
        const from = mid - back * kf / rim * deg - span / 2;
        for (0..g.h) |y| for (0..g.w) |x| {
            const dx = @as(f64, @floatFromInt(x)) + 0.5 - r.cx;
            const dy = @as(f64, @floatFromInt(y)) + 0.5 - r.cy;
            const depth = rim - @sqrt(dx * dx + dy * dy);
            if (depth < 0 or depth >= r.thick) continue;
            var ang = std.math.atan2(dy, dx) * deg;
            while (ang < @min(from, from + span) - 180) ang += 360;
            while (ang > @max(from, from + span) + 180) ang -= 360;
            const t = (ang - from) / span;
            if (t < r.erode or t > 1) continue;
            const u = (t - r.erode) / (1 - r.erode);
            const shape = if (u < rake_peak)
                @sqrt(u / rake_peak)
            else
                1 - (1 - rake_head) * (u - rake_peak) / (1 - rake_peak);
            const th = r.thick * shape;
            if (depth >= th) continue;
            const last = r.bands.len - 1;
            const band: usize = @intFromFloat(@floor(depth));
            const c = r.bands[if (th < full_mark) 0 else @min(band, last)];
            const p = [2]i32{ @intCast(x), @intCast(y) };
            if (pixel(g, p) == 0) put(g, p, c);
        };
    }
}

test "rake: three parallel marks, a white core in the middle, thin ends in the rim color" {
    var px: [40 * 40]u8 = @splat(0);
    const g: Grid = .{ .w = 40, .h = 40, .px = &px };
    const W = @backingInt(C.snow);
    const P = @backingInt(C.pink);
    const bands = [_]u8{ P, W, P };
    rake(g, .{
        .cx = 4,
        .cy = 4,
        .radius = 30,
        .from = 0,
        .to = 90,
        .thick = 2.5,
        .gap = 4,
        .bands = &bands,
    });
    // down the diagonal: three marks, rim outside, each two px, clear between
    var marks: usize = 0;
    var was: u8 = 0;
    var i: usize = 39;
    while (i > 4) : (i -= 1) {
        const v = px[i * 40 + i];
        if (v != 0 and was == 0) marks += 1;
        was = v;
    }
    try std.testing.expectEqual(@as(usize, claws), marks);
    try std.testing.expect(std.mem.indexOfScalar(u8, &px, W) != null);
    // the tail end at the right edge is thin: the rim color only
    var tail: [16]usize = @splat(0);
    for (0..40) |y| tail[px[y * 40 + 33]] += 1;
    try std.testing.expectEqual(@as(usize, 0), tail[W]);
    try std.testing.expect(tail[P] > 0);
    // eroded: the tail half is gone, the head end stays where it was
    var faded: [40 * 40]u8 = @splat(0);
    rake(.{ .w = 40, .h = 40, .px = &faded }, .{
        .cx = 4,
        .cy = 4,
        .radius = 30,
        .from = 0,
        .to = 90,
        .thick = 2.5,
        .gap = 4,
        .bands = &bands,
        .erode = 0.5,
    });
    for (0..40) |y| try std.testing.expectEqual(@as(u8, 0), faded[y * 40 + 33]);
    try std.testing.expect(faded[33 * 40 + 4] != 0 and px[33 * 40 + 4] != 0);
}

// a hit glint where claws bite, the game's spark in the claw colors: a snow core, a pink
// pixel each side, over what is there
pub fn glint(g: Grid, at: [2]f64) void {
    const c = [2]i32{ @intFromFloat(@floor(at[0])), @intFromFloat(@floor(at[1])) };
    put(g, c, @backingInt(C.snow));
    for ([4][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |d| {
        put(g, .{ c[0] + d[0], c[1] + d[1] }, @backingInt(C.pink));
    }
}

test "glint: a snow core with four pink arms" {
    var px: [5 * 5]u8 = @splat(0);
    glint(.{ .w = 5, .h = 5, .px = &px }, .{ 2.5, 2.5 });
    try std.testing.expectEqual(@as(u8, @backingInt(C.snow)), px[12]);
    for ([_]usize{ 7, 11, 13, 17 }) |i| try std.testing.expectEqual(@backingInt(C.pink), px[i]);
    var lit: usize = 0;
    for (px) |p| lit += @intFromBool(p != 0);
    try std.testing.expectEqual(@as(usize, 5), lit);
}

pub const Blade = struct {
    // the hand (grip end) in grid px, the blade's angle clockwise from the right, its length
    hand: [2]f64,
    deg: f64,
    len: usize = 11,
    style: Style = .rusty,
};

pub const Style = enum { rusty, great, saber };

const C = palette.Color;

// rows beside the core: which side (1: lower right, the shade; -1: upper left), color,
// and the blade px (from the grip end) that are rust instead
const Row = struct { side: i32, color: C, flecks: []const usize = &.{} };

const Look = struct {
    grip: usize,
    grip_color: C,
    // the px where the guard crosses (rusty, great) or the emitter (saber)
    hub: C,
    core: C,
    rows: []const Row,
    // the guard bar: px out from the core on each side (upper left orange, lower right rust)
    guard: []const f64,
    // around the clear side of everything: ink, or a glow rim
    outline: C = .ink,
};

const looks = std.enums.EnumArray(Style, Look).init(.{
    .rusty = .{
        .grip = 2,
        .grip_color = .wine,
        .hub = .rust,
        .core = .snow,
        .rows = &.{.{ .side = 1, .color = .sky, .flecks = &.{4} }},
        .guard = &.{ 1.5, 1 },
    },
    .great = .{
        .grip = 3,
        .grip_color = .wine,
        .hub = .rust,
        .core = .snow,
        .rows = &.{
            .{ .side = -1, .color = .snow },
            .{ .side = 1, .color = .sky, .flecks = &.{ 6, 11 } },
        },
        .guard = &.{ 2.5, 2, 1.5, 1 },
    },
    // the relic: a dark hilt, a beam glowing sky on both sides of a white core
    .saber = .{
        .grip = 3,
        .grip_color = .navy,
        .hub = .snow,
        .core = .snow,
        .rows = &.{ .{ .side = -1, .color = .sky }, .{ .side = 1, .color = .sky } },
        .guard = &.{},
        .outline = .blue,
    },
});

// a sword from the hand out: grip, the guard bar across it, the blade (core and its rows,
// rust flecks), the tip; outlined where clear
pub fn blade(g: Grid, b: Blade) void {
    const look = looks.get(b.style);
    const a = b.deg * std.math.pi / 180;
    const u = [2]f64{ @cos(a), @sin(a) };
    const side = [2]f64{ -u[1], u[0] };
    var shade = [2]i32{ half_even(side[0]), half_even(side[1]) };
    if (shade[0] + shade[1] < 0) shade = .{ -shade[0], -shade[1] };
    var body: Body = .{};
    const first_blade = look.grip + 1;
    for (0..b.len + first_blade + 1) |i| {
        const fi: f64 = @floatFromInt(i);
        const p = [2]i32{ half_even(b.hand[0] + u[0] * fi), half_even(b.hand[1] + u[1] * fi) };
        const core: C = if (i < look.grip)
            look.grip_color
        else if (i == look.grip) look.hub else look.core;
        body.first(p, core);
        if (i < first_blade or i >= b.len + first_blade) continue;
        for (look.rows) |r| {
            const fleck = std.mem.indexOfScalar(usize, r.flecks, i) != null;
            const q = [2]i32{ p[0] + shade[0] * r.side, p[1] + shade[1] * r.side };
            body.first(q, if (fleck) .rust else r.color);
        }
    }
    const at: f64 = @floatFromInt(look.grip);
    const guard = [2]f64{ b.hand[0] + u[0] * at, b.hand[1] + u[1] * at };
    const gc = [2]f64{ @floatFromInt(half_even(guard[0])), @floatFromInt(half_even(guard[1])) };
    for ([2]f64{ -1, 1 }) |s| {
        const c: C = if (s < 0) .orange else .rust;
        for (look.guard) |k| {
            const p = [2]f64{ gc[0] + side[0] * s * k, gc[1] + side[1] * s * k };
            body.set(.{ half_even(p[0]), half_even(p[1]) }, c);
        }
    }
    for (body.at[0..body.n], body.color[0..body.n]) |p, c| put(g, p, @backingInt(c));
    const sides = [4][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };
    for (body.at[0..body.n]) |p| for (sides) |d| {
        const q = [2]i32{ p[0] + d[0], p[1] + d[1] };
        if (body.find(q) == null and pixel(g, q) == 0) put(g, q, @backingInt(look.outline));
    };
}

// a stab's motion: the blade's afterimage `behind` px back from the hand (a sky core, blue
// edges on its nearer half) and two speed lines beside the blade's front, the lit one
// (snow) longer; stepped like the blade so they run parallel to its pixels, drawn after it
// on clear pixels only, so its outline stays
const Line = struct { across: f64, from: f64, short: f64, color: C };
const stab_lines = [_]Line{
    .{ .across = -4, .from = 3, .short = 2, .color = .snow },
    .{ .across = 4, .from = 6, .short = 4, .color = .sky },
};

// px from the hand to the blade's last pixel along its axis, and the grip's length
pub fn tip(b: Blade) f64 {
    return @floatFromInt(looks.get(b.style).grip + 1 + b.len);
}

pub fn grip(style: Style) f64 {
    return @floatFromInt(looks.get(style).grip);
}

pub fn streak(g: Grid, b: Blade, behind: f64) void {
    const a = b.deg * std.math.pi / 180;
    const u = [2]f64{ @cos(a), @sin(a) };
    const n = [2]f64{ -u[1], u[0] };
    const steps: i32 = @intFromFloat(@round(behind));
    var i: i32 = -steps;
    while (i < 0) : (i += 1) {
        const fi: f64 = @floatFromInt(i);
        mark(g, b.hand, u, n, fi, 0, .sky);
        if (2 * i < -steps) continue;
        mark(g, b.hand, u, n, fi, -1, .blue);
        mark(g, b.hand, u, n, fi, 1, .blue);
    }
    for (stab_lines) |l| {
        var at = l.from;
        while (at < tip(b) - l.short) : (at += 1) mark(g, b.hand, u, n, at, l.across, l.color);
    }
}

// a clear pixel `along` the blade from the hand and `across` it gets `c`
fn mark(g: Grid, hand: [2]f64, u: [2]f64, n: [2]f64, along: f64, across: f64, c: C) void {
    const p = [2]i32{
        half_even(hand[0] + u[0] * along + n[0] * across),
        half_even(hand[1] + u[1] * along + n[1] * across),
    };
    if (pixel(g, p) == 0) put(g, p, @backingInt(c));
}

test "streak: an afterimage behind the hand, speed lines beside the blade, its outline kept" {
    var px: [32 * 16]u8 = @splat(0);
    const g: Grid = .{ .w = 32, .h = 16, .px = &px };
    const b: Blade = .{ .hand = .{ 8, 8 }, .deg = 0 };
    blade(g, b);
    streak(g, b, 6);
    try std.testing.expectEqual(@backingInt(C.sky), px[8 * 32 + 5]);
    try std.testing.expectEqual(@backingInt(C.blue), px[7 * 32 + 5]);
    try std.testing.expectEqual(@as(u8, 0), px[7 * 32 + 2]);
    try std.testing.expectEqual(@as(u8, 0), px[8 * 32 + 1]);
    try std.testing.expectEqual(@backingInt(C.snow), px[4 * 32 + 12]);
    try std.testing.expectEqual(@backingInt(C.sky), px[12 * 32 + 15]);
    try std.testing.expectEqual(@backingInt(C.ink), px[7 * 32 + 12]);
    try std.testing.expectEqual(@as(u8, 0), px[4 * 32 + 10]);
    try std.testing.expectEqual(@as(u8, 0), px[4 * 32 + 21]);
}

const max_body = 128;

// the blade's pixels in the order they were laid down; the first color at a spot stays,
// the guard overwrites
const Body = struct {
    at: [max_body][2]i32 = undefined,
    color: [max_body]C = undefined,
    n: usize = 0,

    fn find(b: *const Body, p: [2]i32) ?usize {
        for (b.at[0..b.n], 0..) |q, i| if (q[0] == p[0] and q[1] == p[1]) return i;
        return null;
    }

    fn first(b: *Body, p: [2]i32, c: C) void {
        if (b.find(p) == null) b.add(p, c);
    }

    fn set(b: *Body, p: [2]i32, c: C) void {
        if (b.find(p)) |i| b.color[i] = c else b.add(p, c);
    }

    fn add(b: *Body, p: [2]i32, c: C) void {
        b.at[b.n] = p;
        b.color[b.n] = c;
        b.n += 1;
    }
};

fn in_grid(g: Grid, p: [2]i32) bool {
    return p[0] >= 0 and p[1] >= 0 and p[0] < g.w and p[1] < g.h;
}

fn put(g: Grid, p: [2]i32, v: u8) void {
    if (in_grid(g, p)) g.px[@as(usize, @intCast(p[1])) * g.w + @as(usize, @intCast(p[0]))] = v;
}

fn pixel(g: Grid, p: [2]i32) u8 {
    if (!in_grid(g, p)) return std.math.maxInt(u8);
    return g.px[@as(usize, @intCast(p[1])) * g.w + @as(usize, @intCast(p[0]))];
}

// halves to the even neighbour (ieee, and how the first drawings rounded)
fn half_even(v: f64) i32 {
    const r = @round(v);
    const even = if (@abs(v - @trunc(v)) == 0.5) 2 * @round(v / 2) else r;
    return @intFromFloat(even);
}

test "half_even: halves go to the even neighbour, the rest to the nearest" {
    const want = [_][2]f64{ .{ 2.5, 2 }, .{ 3.5, 4 }, .{ -1.5, -2 }, .{ -2.5, -2 }, .{ 2.4, 2 } };
    for (want) |w| try std.testing.expectEqual(@as(i32, @intFromFloat(w[1])), half_even(w[0]));
}

test "blade: grip, guard across, a lit core with a shadow row and a fleck, outlined" {
    var px: [24 * 24]u8 = @splat(0);
    const g: Grid = .{ .w = 24, .h = 24, .px = &px };
    blade(g, .{ .hand = .{ 4, 12 }, .deg = 0, .len = 11 });
    const row = px[12 * 24 ..][0..24];
    try std.testing.expectEqual(@backingInt(C.wine), row[4]);
    try std.testing.expectEqual(@backingInt(C.rust), row[6]);
    for (7..18) |x| try std.testing.expectEqual(@backingInt(C.snow), row[x]);
    try std.testing.expectEqual(@backingInt(C.ink), row[3]);
    try std.testing.expectEqual(@backingInt(C.ink), row[19]);
    // the shadow row below the core (lower right side), the fleck in it
    try std.testing.expectEqual(@backingInt(C.sky), px[13 * 24 + 7]);
    try std.testing.expectEqual(@backingInt(C.rust), px[13 * 24 + 8]);
    // the guard crosses at the third pixel: orange above, rust below
    try std.testing.expectEqual(@backingInt(C.orange), px[11 * 24 + 6]);
    try std.testing.expectEqual(@backingInt(C.rust), px[13 * 24 + 6]);
}
