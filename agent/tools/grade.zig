// art grading for px: numbers about a sprite or an animation strip that catch amateur
// work before anyone looks at it. calibrated on the user's own art (agent/kb/art-grading.txt)
const std = @import("std");
const palette = @import("palette");

// a sprite: palette indices row major, 0 clear (px grids pass straight in)
pub const Image = struct {
    w: usize,
    h: usize,
    px: []const u8,

    fn at(g: Image, x: usize, y: usize) u8 {
        return g.px[y * g.w + x];
    }

    fn solid(g: Image, x: isize, y: isize) bool {
        if (x < 0 or y < 0 or x >= g.w or y >= g.h) return false;
        const i = g.px[@as(usize, @intCast(y)) * g.w + @as(usize, @intCast(x))];
        return i != 0 and i < palette.rgb.len;
    }
};

pub const luma: [palette.rgb.len]f32 = blk: {
    var out: [palette.rgb.len]f32 = undefined;
    for (&out, palette.rgb) |*o, c| {
        const r: f32 = @floatFromInt(c >> 16 & 0xff);
        const g: f32 = @floatFromInt(c >> 8 & 0xff);
        const b: f32 = @floatFromInt(c & 0xff);
        o.* = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255;
    }
    break :blk out;
};

// outline colors: ink, wine, navy, purple
const dark_luma = 0.3;
const max_depth = 4;

pub const Still = struct {
    pixels: usize = 0,
    colors: usize = 0,
    orphans: usize = 0,
    // pixels in same color 8 connected clusters of 1 or 2 px (noise, pixel soup)
    specks: usize = 0,
    edge: usize = 0,
    edge_dark: usize = 0,
    // correlation of brightness with depth into the silhouette (pillow shading when high)
    pillow: f32 = 0,
    // correlation of brightness with the upper left light axis (lit form when high)
    lit: f32 = 0,
    // mean brightness gap between the silhouette edge and the ground color
    contrast: f32 = 0,
    // same color clusters: shapes and features the eye can find
    clusters: usize = 0,
    solidity: f32 = 1,
    // lumps in the silhouette's outer lines: a step run between two that differ by 2+ the
    // wrong way (5,2,1,2,1), lospec's curve rule
    jaggies: usize = 0,
};

pub fn still(gpa: std.mem.Allocator, g: Image, ground: u8) !Still {
    var s: Still = .{};
    var used: [palette.rgb.len]bool = @splat(false);
    const depth = try gpa.alloc(u8, g.px.len);
    defer gpa.free(depth);
    depth_map(g, depth);
    var n: f32 = 0;
    var sum_l: f32 = 0;
    var sum_d: f32 = 0;
    var sum_t: f32 = 0;
    var sum_ll: f32 = 0;
    var sum_dd: f32 = 0;
    var sum_tt: f32 = 0;
    var sum_ld: f32 = 0;
    var sum_lt: f32 = 0;
    var gap: f32 = 0;
    for (0..g.h) |y| for (0..g.w) |x| {
        const c = g.at(x, y);
        if (c == 0 or c >= palette.rgb.len) continue;
        s.pixels += 1;
        used[c] = true;
        const l = luma[c];
        const ix: isize = @intCast(x);
        const iy: isize = @intCast(y);
        const open = !g.solid(ix - 1, iy) or !g.solid(ix + 1, iy) or !g.solid(ix, iy - 1) or
            !g.solid(ix, iy + 1);
        if (open) {
            s.edge += 1;
            if (l < dark_luma) s.edge_dark += 1;
            gap += @abs(l - luma[ground]);
            continue;
        }
        const d: f32 = @floatFromInt(depth[y * g.w + x]);
        const fx: f32 = @floatFromInt(x);
        const fy: f32 = @floatFromInt(y);
        const t = -(fx * 0.6 + fy * 0.8);
        n += 1;
        sum_l += l;
        sum_d += d;
        sum_t += t;
        sum_ll += l * l;
        sum_dd += d * d;
        sum_tt += t * t;
        sum_ld += l * d;
        sum_lt += l * t;
    };
    for (used[1..]) |u| s.colors += @intFromBool(u);
    s.orphans = orphans(g);
    const cl = try clusters(gpa, g);
    s.specks = cl.specks;
    s.clusters = cl.count;
    s.solidity = try solidity(gpa, g, s.pixels);
    s.jaggies = try jaggies(gpa, g);
    if (s.edge > 0) s.contrast = gap / @as(f32, @floatFromInt(s.edge));
    s.pillow = corr(n, sum_l, sum_d, sum_ll, sum_dd, sum_ld);
    s.lit = corr(n, sum_l, sum_t, sum_ll, sum_tt, sum_lt);
    return s;
}

fn corr(n: f32, sa: f32, sb: f32, saa: f32, sbb: f32, sab: f32) f32 {
    if (n < 4) return 0;
    const cov = sab - sa * sb / n;
    const va = saa - sa * sa / n;
    const vb = sbb - sb * sb / n;
    if (va <= 1e-6 or vb <= 1e-6) return 0;
    return cov / @sqrt(va * vb);
}

// chebyshev steps to the nearest clear pixel (outside counts clear), capped
fn depth_map(g: Image, depth: []u8) void {
    for (0..g.h) |y| for (0..g.w) |x| {
        if (!g.solid(@intCast(x), @intCast(y))) {
            depth[y * g.w + x] = 0;
            continue;
        }
        var d: u8 = 1;
        search: while (d < max_depth) : (d += 1) {
            const r: isize = d;
            var dy: isize = -r;
            while (dy <= r) : (dy += 1) {
                var dx: isize = -r;
                while (dx <= r) : (dx += 1) {
                    const ix: isize = @as(isize, @intCast(x)) + dx;
                    const iy: isize = @as(isize, @intCast(y)) + dy;
                    if (!g.solid(ix, iy)) break :search;
                }
            }
        }
        depth[y * g.w + x] = d;
    };
}

pub fn orphans(g: Image) usize {
    var n: usize = 0;
    for (0..g.h) |y| for (0..g.w) |x| {
        const c = g.at(x, y);
        if (c == 0 or c >= palette.rgb.len) continue;
        if (same_neighbors(g, x, y, c) == 0) n += 1;
    };
    return n;
}

fn same_neighbors(g: Image, x: usize, y: usize, c: u8) usize {
    var n: usize = 0;
    for (0..3) |dy| for (0..3) |dx| {
        if (dx == 1 and dy == 1) continue;
        if (x + dx < 1 or y + dy < 1 or x + dx > g.w or y + dy > g.h) continue;
        if (g.at(x + dx - 1, y + dy - 1) == c) n += 1;
    };
    return n;
}

const Clusters = struct { count: usize = 0, specks: usize = 0 };

// 8 connected same color clusters, and the pixels in clusters of at most 2 px
fn clusters(gpa: std.mem.Allocator, g: Image) !Clusters {
    const seen = try gpa.alloc(bool, g.px.len);
    defer gpa.free(seen);
    @memset(seen, false);
    const stack = try gpa.alloc(usize, g.px.len);
    defer gpa.free(stack);
    var out: Clusters = .{};
    for (0..g.px.len) |start| {
        const c = g.px[start];
        if (seen[start] or c == 0 or c >= palette.rgb.len) continue;
        var members: usize = 0;
        var top: usize = 1;
        stack[0] = start;
        seen[start] = true;
        while (top > 0) {
            top -= 1;
            const i = stack[top];
            members += 1;
            const x = i % g.w;
            const y = i / g.w;
            for (0..3) |dy| for (0..3) |dx| {
                if (x + dx < 1 or y + dy < 1 or x + dx > g.w or y + dy > g.h) continue;
                const q = (y + dy - 1) * g.w + x + dx - 1;
                if (g.px[q] != c or seen[q]) continue;
                seen[q] = true;
                stack[top] = q;
                top += 1;
            };
        }
        out.count += 1;
        if (members <= 2) out.specks += members;
    }
    return out;
}

// opaque pixels over the area of their convex hull: 1 for a plain blob, lower for a shape
// with limbs, notches and overhangs
fn solidity(gpa: std.mem.Allocator, g: Image, area: usize) !f32 {
    var pts: std.ArrayList([2]i32) = .empty;
    defer pts.deinit(gpa);
    for (0..g.h) |y| for (0..g.w) |x| {
        if (!g.solid(@intCast(x), @intCast(y))) continue;
        const ix: i32 = @intCast(x);
        const iy: i32 = @intCast(y);
        // corners of pixels on the silhouette edge are enough for the hull
        if (g.solid(ix - 1, iy) and g.solid(ix + 1, iy) and g.solid(ix, iy - 1) and
            g.solid(ix, iy + 1)) continue;
        for ([_][2]i32{ .{ 0, 0 }, .{ 1, 0 }, .{ 0, 1 }, .{ 1, 1 } }) |d| {
            try pts.append(gpa, .{ ix + d[0], iy + d[1] });
        }
    };
    if (pts.items.len < 3) return 1;
    std.mem.sort([2]i32, pts.items, {}, less);
    const hull = try gpa.alloc([2]i32, pts.items.len * 2);
    defer gpa.free(hull);
    var k: usize = 0;
    for (pts.items) |p| {
        while (k >= 2 and cross(hull[k - 2], hull[k - 1], p) <= 0) k -= 1;
        hull[k] = p;
        k += 1;
    }
    const lower = k + 1;
    var i = pts.items.len - 1;
    while (i > 0) {
        i -= 1;
        const p = pts.items[i];
        while (k >= lower and cross(hull[k - 2], hull[k - 1], p) <= 0) k -= 1;
        hull[k] = p;
        k += 1;
    }
    var twice: i64 = 0;
    for (0..k - 1) |j| {
        const a = hull[j];
        const b = hull[j + 1];
        twice += @as(i64, a[0]) * b[1] - @as(i64, b[0]) * a[1];
    }
    const hull_area = @as(f32, @floatFromInt(@abs(twice))) / 2;
    if (hull_area <= 0) return 1;
    return @as(f32, @floatFromInt(area)) / hull_area;
}

fn less(_: void, a: [2]i32, b: [2]i32) bool {
    return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]);
}

fn cross(o: [2]i32, a: [2]i32, b: [2]i32) i64 {
    return @as(i64, a[0] - o[0]) * (b[1] - o[1]) - @as(i64, a[1] - o[1]) * (b[0] - o[0]);
}

// the silhouette seen from each side: per column the top and bottom row, per row the left
// and right column (-1 where empty); the steps of each profile split into runs of equal
// value, and in a stretch going one way a run that is a local extreme next to a run
// differing by 2 or more is a lump
fn jaggies(gpa: std.mem.Allocator, g: Image) !usize {
    const n = @max(g.w, g.h);
    const prof = try gpa.alloc(i32, n);
    defer gpa.free(prof);
    var total: usize = 0;
    for (0..4) |side| {
        const len = if (side < 2) g.w else g.h;
        for (0..len) |i| {
            prof[i] = -1;
            const other = if (side < 2) g.h else g.w;
            for (0..other) |k| {
                const j = if (side % 2 == 0) k else other - 1 - k;
                const x = if (side < 2) i else j;
                const y = if (side < 2) j else i;
                if (g.solid(@intCast(x), @intCast(y))) {
                    prof[i] = @intCast(j);
                    break;
                }
            }
        }
        total += lumps(prof[0..len]);
    }
    return total;
}

const max_runs = 64;

fn lumps(prof: []const i32) usize {
    // runs of equal profile value, with the direction of the step that ends each run
    var runs: [max_runs]i32 = undefined;
    var dirs: [max_runs]i32 = undefined;
    var n: usize = 0;
    var count: usize = 0;
    var i: usize = 0;
    while (i < prof.len) {
        if (prof[i] < 0) {
            n = 0;
            i += 1;
            continue;
        }
        var j = i;
        while (j + 1 < prof.len and prof[j + 1] == prof[i]) j += 1;
        const next = if (j + 1 < prof.len) prof[j + 1] else -1;
        const step = if (next < 0) 0 else next - prof[i];
        // only single px steps make a line; bigger jumps are corners and start over
        if (@abs(step) != 1) {
            if (n < max_runs) {
                runs[n] = @intCast(j - i + 1);
                dirs[n] = 0;
                n += 1;
            }
            count += scan(runs[0..n], dirs[0..n]);
            n = 0;
        } else if (n < max_runs) {
            runs[n] = @intCast(j - i + 1);
            dirs[n] = step;
            n += 1;
        }
        i = j + 1;
    }
    count += scan(runs[0..n], dirs[0..n]);
    return count;
}

fn scan(runs: []const i32, dirs: []const i32) usize {
    // the first and last run of a line are clipped by corners; judge the inner ones in
    // stretches of one direction
    var count: usize = 0;
    if (runs.len < 4) return 0;
    for (2..runs.len - 2) |k| {
        if (dirs[k - 1] != dirs[k] or dirs[k] == 0) continue;
        const a = runs[k - 1];
        const b = runs[k];
        const c = runs[k + 1];
        const z = runs[k - 2];
        const extreme = (b < a and b < c) or (b > a and b > c);
        const trend = (z > a and a > b) or (z < a and a < b);
        if (extreme and (trend or @abs(a - b) >= 2 or @abs(c - b) >= 2)) count += 1;
    }
    return count;
}

// one frame of a strip, as numbers for motion checks
pub const Frame = struct {
    area: usize = 0,
    // lowest and highest opaque rows, leftmost and rightmost columns
    top: usize = 0,
    foot: usize = 0,
    left: usize = 0,
    right: usize = 0,
    cx: f32 = 0,
    cy: f32 = 0,
};

pub fn frame(g: Image) Frame {
    var f: Frame = .{ .top = g.h, .left = g.w };
    var sx: f32 = 0;
    var sy: f32 = 0;
    for (0..g.h) |y| for (0..g.w) |x| {
        if (!g.solid(@intCast(x), @intCast(y))) continue;
        f.area += 1;
        f.top = @min(f.top, y);
        f.foot = @max(f.foot, y);
        f.left = @min(f.left, x);
        f.right = @max(f.right, x);
        sx += @floatFromInt(x);
        sy += @floatFromInt(y);
    };
    if (f.area > 0) {
        f.cx = sx / @as(f32, @floatFromInt(f.area));
        f.cy = sy / @as(f32, @floatFromInt(f.area));
    }
    return f;
}

// how two frames differ: changed pixels over the union of both silhouettes, and the share of
// that change in the top, middle and bottom third of the union's rows
pub const Change = struct { ratio: f32 = 0, thirds: [3]f32 = @splat(0) };

pub fn change(a: Image, b: Image) Change {
    var top: usize = a.h;
    var bottom: usize = 0;
    for (0..a.h) |y| for (0..a.w) |x| {
        if (a.at(x, y) == 0 and b.at(x, y) == 0) continue;
        top = @min(top, y);
        bottom = @max(bottom, y);
    };
    if (top > bottom) return .{};
    const span = bottom - top + 1;
    var union_px: usize = 0;
    var changed: usize = 0;
    var per: [3]usize = @splat(0);
    for (0..a.h) |y| for (0..a.w) |x| {
        const p = a.at(x, y);
        const q = b.at(x, y);
        if (p == 0 and q == 0) continue;
        union_px += 1;
        if (p == q) continue;
        changed += 1;
        per[@min(2, (y - top) * 3 / span)] += 1;
    };
    var c: Change = .{ .ratio = ratio(changed, union_px) };
    for (&c.thirds, per) |*t, v| t.* = ratio(v, changed);
    return c;
}

fn ratio(a: usize, b: usize) f32 {
    if (b == 0) return 0;
    return @as(f32, @floatFromInt(a)) / @as(f32, @floatFromInt(b));
}

// limits from the user's art (agent/kb/art-grading.txt); a sprite past one loses points
pub const Limits = struct {
    specks_share: f32 = 0.13,
    orphans_per_100: f32 = 4.0,
    edge_dark_share: f32 = 0.9,
    pillow_margin: f32 = 0.15,
    contrast: f32 = 0.4,
    max_colors: usize = 9,
    area_drift: f32 = 0.2,
    min_change: f32 = 0.04,
    max_change: f32 = 0.92,
    one_third: f32 = 0.85,
    jaggies: usize = 5,
};

// effects (smears, sparks, blades): bright and unoutlined by design, but still no strays
pub const fx_limits: Limits = .{
    .specks_share = 0.08,
    .orphans_per_100 = 2.5,
    .edge_dark_share = 0,
    .pillow_margin = 1,
    .contrast = 0,
    .jaggies = 99,
};

pub const Issue = struct { cost: u8, what: []const u8, frame: usize = 0, value: f32 = 0 };

const Issues = struct {
    gpa: std.mem.Allocator,
    list: *std.ArrayList(Issue),

    fn add(self: Issues, cost: u8, what: []const u8, frame_index: usize, value: f32) !void {
        try self.list.append(self.gpa, .{
            .cost = cost,
            .what = what,
            .frame = frame_index,
            .value = value,
        });
    }
};

pub fn issues_still(
    gpa: std.mem.Allocator,
    s: Still,
    lim: Limits,
    i: usize,
    out: *std.ArrayList(Issue),
) !void {
    const add: Issues = .{ .gpa = gpa, .list = out };
    const px: f32 = @floatFromInt(@max(1, s.pixels));
    const speck_share = @as(f32, @floatFromInt(s.specks)) / px;
    if (speck_share > lim.specks_share) try add.add(10, "specks (noisy clusters)", i, speck_share);
    const orph = @as(f32, @floatFromInt(s.orphans)) * 100 / px;
    if (orph > lim.orphans_per_100) try add.add(8, "orphan pixels per 100", i, orph);
    const dark = ratio(s.edge_dark, s.edge);
    if (dark < lim.edge_dark_share) try add.add(8, "edge not dark (outline)", i, dark);
    const pillow = s.pillow - s.lit;
    if (pillow > lim.pillow_margin) try add.add(10, "pillow shading", i, pillow);
    if (s.contrast < lim.contrast) try add.add(6, "low contrast to ground", i, s.contrast);
    if (s.colors > lim.max_colors) try add.add(4, "too many colors", i, @floatFromInt(s.colors));
    if (s.jaggies > lim.jaggies) try add.add(4, "lumpy outline", i, @floatFromInt(s.jaggies));
}

pub fn issues_motion(
    gpa: std.mem.Allocator,
    frames: []const Frame,
    changes: []const Change,
    lim: Limits,
    out: *std.ArrayList(Issue),
) !void {
    const add: Issues = .{ .gpa = gpa, .list = out };
    if (frames.len < 2) return;
    var lo: usize = std.math.maxInt(usize);
    var hi: usize = 0;
    for (frames) |f| {
        lo = @min(lo, f.area);
        hi = @max(hi, f.area);
    }
    const drift = ratio(hi - lo, hi);
    if (drift > lim.area_drift) try add.add(6, "volume drift", 0, drift);
    for (changes, 1..) |c, i| {
        if (c.ratio < lim.min_change) {
            try add.add(6, "frame barely changes", i, c.ratio);
        } else if (c.ratio > lim.max_change) {
            try add.add(4, "frame pops", i, c.ratio);
        }
        const most = @max(c.thirds[0], @max(c.thirds[1], c.thirds[2]));
        if (c.ratio >= lim.min_change and most > lim.one_third) {
            try add.add(6, "only one third moves (stiff pose)", i, most);
        }
    }
}

pub fn score(list: []const Issue) u8 {
    var s: i32 = 100;
    for (list) |i| s -= i.cost;
    return @intCast(@max(0, s));
}

test "still: an outlined lit ball beats a pillow shaded one" {
    const gpa = std.testing.allocator;
    // 1 ink, 11 blue, 13 sky, 3 navy; lit: light upper left, dark lower right
    const lit_px = [_]u8{
        0, 1,  1,  1,  1,  0,
        1, 13, 13, 11, 11, 1,
        1, 13, 11, 11, 3,  1,
        1, 11, 11, 3,  3,  1,
        1, 11, 3,  3,  3,  1,
        0, 1,  1,  1,  1,  0,
    };
    const pillow_px = [_]u8{
        0, 1, 1,  1,  1, 0,
        1, 3, 3,  3,  3, 1,
        1, 3, 13, 13, 3, 1,
        1, 3, 13, 13, 3, 1,
        1, 3, 3,  3,  3, 1,
        0, 1, 1,  1,  1, 0,
    };
    const a = try still(gpa, .{ .w = 6, .h = 6, .px = &lit_px }, 6);
    const b = try still(gpa, .{ .w = 6, .h = 6, .px = &pillow_px }, 6);
    try std.testing.expect(a.lit > 0.5);
    try std.testing.expect(b.pillow > 0.25);
    try std.testing.expect(b.pillow - b.lit > a.pillow - a.lit);
    try std.testing.expectEqual(a.edge, a.edge_dark);
    try std.testing.expectEqual(@as(usize, 0), a.orphans);
}

test "specks count pixels in clusters of one or two" {
    const gpa = std.testing.allocator;
    const px = [_]u8{
        5, 0, 7, 7,
        0, 0, 7, 0,
        9, 9, 0, 4,
        0, 0, 0, 0,
    };
    const c = try clusters(gpa, .{ .w = 4, .h = 4, .px = &px });
    try std.testing.expectEqual(@as(usize, 4), c.specks);
    try std.testing.expectEqual(@as(usize, 4), c.count);
}

test "solidity: a square is solid, an L is not" {
    const gpa = std.testing.allocator;
    const sq = [_]u8{ 1, 1, 1, 1 };
    const full = try solidity(gpa, .{ .w = 2, .h = 2, .px = &sq }, 4);
    try std.testing.expectApproxEqAbs(@as(f32, 1), full, 1e-4);
    const l = [_]u8{
        1, 0, 0,
        1, 0, 0,
        1, 1, 1,
    };
    const v = try solidity(gpa, .{ .w = 3, .h = 3, .px = &l }, 5);
    try std.testing.expect(v < 0.8);
}

test "jaggies: a steady curve passes, a lump is found" {
    const smooth = [_]i32{ 0, 0, 0, 0, 0, 1, 1, 1, 2, 2, 3, 4, 5, 6, 7 };
    try std.testing.expectEqual(@as(usize, 0), lumps(&smooth));
    const steady = [_]i32{ 0, 0, 1, 2, 2, 3, 4, 4, 5, 6, 6, 7 };
    try std.testing.expectEqual(@as(usize, 0), lumps(&steady));
    try std.testing.expectEqual(@as(usize, 0), lumps(&smooth));
    const lump = [_]i32{ 0, 0, 0, 0, 0, 1, 1, 2, 3, 3, 4, 5, 6, 7, 8 };
    try std.testing.expectEqual(@as(usize, 1), lumps(&lump));
}

test "change: a moved head only changes the top third" {
    const a = [_]u8{
        1, 1, 0,
        5, 5, 0,
        5, 5, 0,
        7, 7, 0,
        7, 7, 0,
        9, 9, 0,
    };
    const b = [_]u8{
        0, 1, 1,
        5, 5, 0,
        5, 5, 0,
        7, 7, 0,
        7, 7, 0,
        9, 9, 0,
    };
    const c = change(.{ .w = 3, .h = 6, .px = &a }, .{ .w = 3, .h = 6, .px = &b });
    try std.testing.expect(c.ratio > 0 and c.ratio < 0.2);
    try std.testing.expectEqual(@as(f32, 1), c.thirds[0]);
}
