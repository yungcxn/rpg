//! line of sight over a tile grid and a bounded search for a tile to see from

const std = @import("std");
const shader_layout = @import("engine:shader/layout.zig");
const fixed = @import("engine:fixed.zig");

// a tile in half px
const span_half = 2 * shader_layout.tile_px;

/// the sight over grid G (engine grid.Grid): cast, clear and seek read its cover and walls
pub fn Sight(comptime G: type) type {
    return struct {
        pub const Grid = G.Solid;
        pub const reach = search_reach;
        pub const nodes = search_nodes;
        pub const Pick = Found;
        pub const Scores = Rated;
        pub const enters = segment_enters;

        // where the segment from `a` to `b` (world px) first touches a tile of `cover`, as a
        // share of its length (0: it starts in one); null: it sees through. outside the map blocks
        // the ray walks the tiles it touches in integers (amanatides and woo): points in half px
        // are odd, so none lies on a tile border and the walk is exact and symmetric; a ray
        // through a tile corner is blocked by either side tile (no sight between two trunks)
        pub fn cast(cover: *const Grid, a: [2]f32, b: [2]f32) ?f32 {
            const from = half(a);
            const to = half(b);
            var tile = tile_of(from);
            const end = tile_of(to);
            if (G.is_solid_in(cover, tile[0], tile[1])) return 0;

            const delta = [2]i64{ to[0] - from[0], to[1] - from[1] };
            const length = [2]i64{ @intCast(@abs(delta[0])), @intCast(@abs(delta[1])) };
            const sign = [2]i32{
                @intCast(std.math.sign(delta[0])),
                @intCast(std.math.sign(delta[1])),
            };
            // half px along each axis from the start to the next tile border the ray crosses
            var next: [2]i64 = undefined;
            inline for (0..2) |k| {
                const tile_edge: i64 = tile[k];
                next[k] = if (sign[k] > 0)
                    (tile_edge + 1) * span_half - from[k]
                else
                    from[k] - tile_edge * span_half;
            }

            const most = @abs(end[0] - tile[0]) + @abs(end[1] - tile[1]);
            var steps: u32 = 0;
            while (tile[0] != end[0] or tile[1] != end[1]) {
                steps += 1;
                std.debug.assert(steps <= most);
                // the border met first: next x / length x against next y / length y, cross
                // multiplied
                const order: std.math.Order = order: {
                    if (length[0] == 0) break :order .gt;
                    if (length[1] == 0) break :order .lt;
                    break :order std.math.order(next[0] * length[1], next[1] * length[0]);
                };
                // the border crossed, made a share only where the ray stops
                const axis: usize = if (order == .gt) 1 else 0;
                const crossed = next[axis];
                switch (order) {
                    .lt => tile[0] += sign[0],
                    .gt => tile[1] += sign[1],
                    .eq => {
                        // an exact corner: both tiles beside it touch the ray
                        const side_blocks = G.is_solid_in(cover, tile[0] + sign[0], tile[1]) or
                            G.is_solid_in(cover, tile[0], tile[1] + sign[1]);
                        if (side_blocks) return share(crossed, length[axis]);
                        tile = .{ tile[0] + sign[0], tile[1] + sign[1] };
                    },
                }
                if (order != .gt) next[0] += span_half;
                if (order != .lt) next[1] += span_half;
                if (G.is_solid_in(cover, tile[0], tile[1])) return share(crossed, length[axis]);
            }
            return null;
        }

        pub fn clear(cover: *const Grid, a: [2]f32, b: [2]f32) bool {
            return cast(cover, a, b) == null;
        }

        /// `score.cell(tile, steps, beat)` rates a reached tile, null for none; `beat` is the best
        /// so far when no Scores list is kept: a tile that cannot top it may return any value at
        /// or under it, so a costly term is skipped (the pick stays the same)
        pub fn seek(walk: *const Grid, from: [2]i32, score: anytype, out: ?*Scores) ?Pick {
            var steps: [nodes]u8 = @splat(unseen);
            var first: [nodes]u16 = undefined;
            var queue: [nodes]u16 = undefined;
            const origin = [2]i32{ from[0] - reach, from[1] - reach };
            const start = reach * side + reach;
            steps[start] = 0;
            first[start] = start;
            queue[0] = start;
            var queued: usize = 1;
            var best: ?Pick = null;
            if (out) |scores| scores.n = 0;

            for (0..nodes) |head| {
                if (head == queued) break;
                const at = queue[head];
                const tile = [2]i32{ origin[0] + at % side, origin[1] + at / side };
                const beat = if (out == null and best != null) best.?.score else null;
                if (score.cell(tile, steps[at], beat)) |value| {
                    if (out) |scores| {
                        scores.tile[scores.n] = tile;
                        scores.score[scores.n] = value;
                        scores.n += 1;
                    }
                    if (best == null or value > best.?.score) {
                        const first_node = first[at];
                        const step = [2]i32{
                            origin[0] + first_node % side,
                            origin[1] + first_node / side,
                        };
                        best = .{ .goal = tile, .first = step, .score = value };
                    }
                }
                if (steps[at] == reach) continue;

                for (dirs) |dir| {
                    const x = tile[0] + dir[0];
                    const y = tile[1] + dir[1];
                    const local_x = x - origin[0];
                    const local_y = y - origin[1];
                    const outside = local_x < 0 or local_y < 0 or local_x >= side or
                        local_y >= side;
                    if (outside) continue;

                    const node: u16 = @intCast(local_y * side + local_x);
                    if (steps[node] != unseen or G.is_solid_in(walk, x, y)) continue;

                    const diagonal = dir[0] != 0 and dir[1] != 0;
                    const corner_cut = diagonal and (G.is_solid_in(walk, x, tile[1]) or
                        G.is_solid_in(walk, tile[0], y));
                    if (corner_cut) continue;

                    steps[node] = steps[at] + 1;
                    first[node] = if (at == start) node else first[at];
                    queue[queued] = node;
                    queued += 1;
                }
            }
            return best;
        }
    };
}

fn share(part: i64, whole: i64) f32 {
    return @as(f32, @floatFromInt(part)) / @as(f32, @floatFromInt(whole));
}

// a world px point in half px: the middle of its px, an odd number
fn half(point: [2]f32) [2]i64 {
    const x: i64 = @intFromFloat(@floor(point[0]));
    const y: i64 = @intFromFloat(@floor(point[1]));
    return .{ 2 * x + 1, 2 * y + 1 };
}

fn tile_of(point: [2]i64) [2]i32 {
    return .{ @intCast(@divFloor(point[0], span_half)), @intCast(@divFloor(point[1], span_half)) };
}

// where the segment from `a` to `b` enters a box of whole px (x, y, w, h, closed), as a share
// of its length; null: it misses
fn segment_enters(a: [2]f32, b: [2]f32, whole: [4]i32) ?f32 {
    const box = fixed.box_to_float(whole);
    var lo: f32 = 0;
    var hi: f32 = 1;
    inline for (0..2) |k| {
        const delta = b[k] - a[k];
        const min = box[k];
        const max = box[k] + box[k + 2];
        if (delta == 0) {
            if (a[k] < min or a[k] > max) return null;
        } else {
            const at_min = (min - a[k]) / delta;
            const at_max = (max - a[k]) / delta;
            lo = @max(lo, @min(at_min, at_max));
            hi = @min(hi, @max(at_min, at_max));
        }
    }
    return if (lo <= hi) lo else null;
}

// the search: tiles a walker reaches in `reach` steps (8 neighbours, no corner cut past a
// wall), in a fixed order (N E S W, then the diagonals), each rated by `score.cell(tile,
// steps)` (null: not a candidate); the best wins, a tie goes to the one found first
const search_reach = 8;
const side = 2 * search_reach + 1;
const search_nodes = side * side;
const dirs = [8][2]i32{
    .{ 0, -1 }, .{ 1, 0 }, .{ 0, 1 }, .{ -1, 0 }, .{ 1, -1 }, .{ 1, 1 }, .{ -1, 1 }, .{ -1, -1 },
};
const unseen = std.math.maxInt(u8);

// the best tile, and the first step toward it (the walker's tile when it is the best)
const Found = struct { goal: [2]i32, first: [2]i32, score: i32 };

// every rated tile of one search, in search order (the debug view draws them)
const Rated = struct {
    n: usize = 0,
    tile: [search_nodes][2]i32 = undefined,
    score: [search_nodes]i32 = undefined,
};

const testing = std.testing;
const test_grid = @import("engine:tile/grid.zig").Grid(96, 64);
const tested = Sight(test_grid);

fn open_grid() tested.Grid {
    return @splat(false);
}

fn block(grid: *tested.Grid, x: usize, y: usize) void {
    grid[y * test_grid.w + x] = true;
}

fn mid(tile_x: f32, tile_y: f32) [2]f32 {
    return .{ tile_x * shader_layout.tile_px + 8, tile_y * shader_layout.tile_px + 8 };
}

test "sight: open ground sees, a tile on the line blocks, one beside it does not" {
    var g = open_grid();
    try testing.expect(tested.clear(&g, mid(10, 10), mid(20, 14)));
    block(&g, 15, 10);
    try testing.expect(!tested.clear(&g, mid(10, 10), mid(20, 10)));
    try testing.expect(tested.clear(&g, mid(10, 11), mid(20, 11)));
    try testing.expectEqual(@as(?f32, 0), tested.cast(&g, mid(15, 10), mid(20, 10)));
    try testing.expect(!tested.clear(&g, mid(20, 10), mid(15, 10)));
    // where it touches: the near border of tile 15, 4.5 tiles of 10 along
    const at = tested.cast(&g, mid(10, 10), mid(20, 10)).?;
    try testing.expectApproxEqAbs(@as(f32, 72.5 / 160.0), at, 0.01);
    // outside the map blocks
    try testing.expect(!tested.clear(&g, mid(1, 1), .{ -20, 8 }));
}

test "sight: an exact corner pass is blocked by either side tile, open with neither" {
    var g = open_grid();
    // tile middles on a diagonal pass exactly through the tile corners
    try testing.expect(tested.clear(&g, mid(10, 10), mid(13, 13)));
    block(&g, 11, 10);
    try testing.expect(!tested.clear(&g, mid(10, 10), mid(13, 13)));
    try testing.expect(!tested.clear(&g, mid(13, 13), mid(10, 10)));
    var h = open_grid();
    block(&h, 10, 11);
    try testing.expect(!tested.clear(&h, mid(10, 10), mid(13, 13)));
}

test "sight: symmetric for every pair of points on a lattice over a seeded pattern" {
    var g = open_grid();
    var rng = std.Random.DefaultPrng.init(17);
    for (8..14) |y| for (8..14) |x| if (rng.random().uintLessThan(u8, 4) == 0) block(&g, x, y);
    var x0: f32 = 128;
    while (x0 < 224) : (x0 += 11) {
        var y0: f32 = 128;
        while (y0 < 224) : (y0 += 11) {
            var x1: f32 = 128;
            while (x1 < 224) : (x1 += 13) {
                var y1: f32 = 128;
                while (y1 < 224) : (y1 += 13) {
                    const a = [2]f32{ x0, y0 };
                    const b = [2]f32{ x1, y1 };
                    try testing.expectEqual(tested.clear(&g, a, b), tested.clear(&g, b, a));
                }
            }
        }
    }
}

// the twin: the segment meets a cover tile's closed square, every tile tried, in exact integers
fn brute(cover: *const tested.Grid, a: [2]f32, b: [2]f32) bool {
    const p = half(a);
    const q = half(b);
    const lo = tile_of(.{ @min(p[0], q[0]), @min(p[1], q[1]) });
    const hi = tile_of(.{ @max(p[0], q[0]), @max(p[1], q[1]) });
    var y = lo[1];
    while (y <= hi[1]) : (y += 1) {
        var x = lo[0];
        while (x <= hi[0]) : (x += 1) {
            if (test_grid.is_solid_in(cover, x, y) and meets(p, q, .{ x, y })) return true;
        }
    }
    return false;
}

// the segment's share inside the tile's closed square per axis, as fractions over a positive
// denominator, intersected: not empty
fn meets(p: [2]i64, q: [2]i64, t: [2]i32) bool {
    var lo = [2]i64{ 0, 1 };
    var hi = [2]i64{ 1, 1 };
    for (0..2) |k| {
        const min = @as(i64, t[k]) * span_half;
        const d = q[k] - p[k];
        if (d == 0) {
            if (p[k] < min or p[k] > min + span_half) return false;
            continue;
        }
        const sign: i64 = if (d < 0) -1 else 1;
        const n0 = (min - p[k]) * sign;
        const n1 = (min + span_half - p[k]) * sign;
        const den = d * sign;
        if (@min(n0, n1) * lo[1] > lo[0] * den) lo = .{ @min(n0, n1), den };
        if (@max(n0, n1) * hi[1] < hi[0] * den) hi = .{ @max(n0, n1), den };
    }
    return lo[0] * hi[1] <= hi[0] * lo[1];
}

test "sight: the walk blocks exactly where a cover tile's closed square meets the segment" {
    var g = open_grid();
    var rng = std.Random.DefaultPrng.init(29);
    for (8..15) |y| for (8..15) |x| if (rng.random().uintLessThan(u8, 3) == 0) block(&g, x, y);
    // tile middles (exact corner passes on the diagonals) and an odd lattice between them
    var points: [64][2]f32 = undefined;
    var n: usize = 0;
    for (0..4) |j| for (0..4) |i| {
        const k: f32 = @floatFromInt(i);
        const l: f32 = @floatFromInt(j);
        points[n] = mid(8 + 2 * k, 8 + 2 * l);
        points[n + 1] = .{ 130 + 23 * k, 131 + 19 * l };
        points[n + 2] = .{ 128 + 16 * k, 136 + 32 * l };
        points[n + 3] = .{ 141 + 29 * k, 129 + 7 * l };
        n += 4;
    };
    for (points) |a| for (points) |b| {
        try testing.expectEqual(!brute(&g, a, b), tested.clear(&g, a, b));
    };
}

test "enters: a segment's share where it meets a box, null past it" {
    const box = [4]i32{ 40, 0, 10, 10 };
    const part = tested.enters(.{ 0, 5 }, .{ 100, 5 }, box).?;
    try testing.expectApproxEqAbs(@as(f32, 0.4), part, 1e-5);
    try testing.expectEqual(@as(?f32, null), tested.enters(.{ 0, 15 }, .{ 100, 15 }, box));
    try testing.expectEqual(@as(?f32, null), tested.enters(.{ 0, 5 }, .{ 30, 5 }, box));
    try testing.expectEqual(@as(?f32, 0), tested.enters(.{ 45, 5 }, .{ 100, 5 }, box));
}

// rates a tile by how near it is to `to`, only tiles that see it
const Near = struct {
    cover: *const tested.Grid,
    to: [2]f32,
    goal: ?[2]i32 = null,
    fn cell(self: Near, tile: [2]i32, steps: u8, _: ?i32) ?i32 {
        const at = mid(@floatFromInt(tile[0]), @floatFromInt(tile[1]));
        if (!tested.clear(self.cover, at, self.to)) return null;
        const kept = if (self.goal) |goal| std.meta.eql(goal, tile) else false;
        return 10 * @as(i32, @intFromBool(kept)) - steps;
    }
};

test "seek: bounded, deterministic, a seeing tile within reach wins, walls are walked round" {
    var walk = open_grid();
    var cover = open_grid();
    // a wall between the walker and the target, open to the south
    for (5..15) |y| {
        block(&walk, 20, y);
        block(&cover, 20, y);
    }
    const target = mid(24, 10);
    var out: tested.Scores = .{};
    const p = tested.seek(&walk, .{ 17, 10 }, Near{ .cover = &cover, .to = target }, &out).?;
    try testing.expect(out.n > 0 and out.n <= search_nodes);
    for (out.tile[0..out.n]) |tl| {
        try testing.expect(@abs(tl[0] - 17) <= search_reach and @abs(tl[1] - 10) <= search_reach);
    }
    // the nearest tiles that see past the wall's end, the first step toward them
    const goal_mid = mid(@floatFromInt(p.goal[0]), @floatFromInt(p.goal[1]));
    try testing.expect(tested.clear(&cover, goal_mid, target));
    try testing.expectEqual(1, @max(@abs(p.first[0] - 17), @abs(p.first[1] - 10)));
    for (out.tile[0..out.n], out.score[0..out.n]) |tl, v| {
        if (v > p.score) return error.TestUnexpectedResult;
        if (v == p.score and !std.meta.eql(tl, p.goal)) {
            // a tie: the pick was found first
            for (out.tile[0..out.n]) |u| {
                if (std.meta.eql(u, p.goal)) break;
                if (std.meta.eql(u, tl)) return error.TestUnexpectedResult;
            }
        }
    }
    const q = tested.seek(&walk, .{ 17, 10 }, Near{ .cover = &cover, .to = target }, null).?;
    try testing.expectEqual(p, q);
    // the current goal wins its tie: the last one found of the best
    var last = p.goal;
    for (out.tile[0..out.n], out.score[0..out.n]) |tl, v| if (v == p.score) {
        last = tl;
    };
    const keep: Near = .{ .cover = &cover, .to = target, .goal = last };
    try testing.expectEqual(last, tested.seek(&walk, .{ 17, 10 }, keep, null).?.goal);
    // walled in: only its own tile
    var cell_walls = open_grid();
    for (dirs) |d| block(&cell_walls, @intCast(30 + d[0]), @intCast(30 + d[1]));
    const near: Near = .{ .cover = &cover, .to = mid(30, 33) };
    const s = tested.seek(&cell_walls, .{ 30, 30 }, near, &out).?;
    try testing.expect(out.n == 1 and s.goal[0] == 30 and s.first[1] == 30);
}
