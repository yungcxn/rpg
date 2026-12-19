//! line of sight over a tile grid and a bounded search for a tile to see from

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const Bresenham = @import("engine:Bresenham.zig");

// a tile in half px
const span_half = 2 * layout.tile_px;

/// the sight over grid G (engine grid.Grid): cast, clear and seek read its cover and walls
pub fn Of(comptime G: type) type {
    return struct {
        pub const Grid = G.Solid;
        pub const reach = search_reach;
        pub const nodes = search_nodes;
        pub const Pick = Found;
        pub const Scores = Rated;

        // whether the segment from `a` to `b` (whole px) touches no tile of `cover`; outside the
        // map blocks. the ray walks the tiles it touches in integers (amanatides and woo): points
        // in half px are odd, so none lies on a tile border and the walk is exact and symmetric;
        // a ray through a tile corner is blocked by either side tile (no sight between two trunks)
        pub fn clear(cover: *const Grid, a: [2]i32, b: [2]i32) bool {
            const from = half(a);
            const to = half(b);
            var tile = tile_of(from);
            const end = tile_of(to);
            if (G.is_solid_in(cover, tile[0], tile[1])) return false;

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
                switch (order) {
                    .lt => tile[0] += sign[0],
                    .gt => tile[1] += sign[1],
                    .eq => {
                        // an exact corner: both tiles beside it touch the ray
                        const side_blocks = G.is_solid_in(cover, tile[0] + sign[0], tile[1]) or
                            G.is_solid_in(cover, tile[0], tile[1] + sign[1]);
                        if (side_blocks) return false;
                        tile = .{ tile[0] + sign[0], tile[1] + sign[1] };
                    },
                }
                if (order != .gt) next[0] += span_half;
                if (order != .lt) next[1] += span_half;
                if (G.is_solid_in(cover, tile[0], tile[1])) return false;
            }
            return true;
        }

        /// `b` when the segment from `a` (whole px) sees it (the tile walk of clear), else the
        /// last px of the line (engine Bresenham) before a tile of `cover`, `a` when in one; a
        /// diagonal step past a tile corner stops by clear's corner rule
        pub fn last_clear(cover: *const Grid, a: [2]i32, b: [2]i32) [2]i32 {
            if (clear(cover, a, b)) return b;
            var line: Bresenham = .init(a, b);
            var last = line.next().?;
            var last_tile = tile_of(half(last));
            if (G.is_solid_in(cover, last_tile[0], last_tile[1])) return last;
            while (line.next()) |point| {
                const tile = tile_of(half(point));
                if (G.is_solid_in(cover, tile[0], tile[1])) return last;
                // a step across both tile borders passes the corner: either side tile blocks
                const corner = tile[0] != last_tile[0] and tile[1] != last_tile[1];
                if (corner) {
                    const side_blocks = G.is_solid_in(cover, tile[0], last_tile[1]) or
                        G.is_solid_in(cover, last_tile[0], tile[1]);
                    if (side_blocks) return last;
                }
                last = point;
                last_tile = tile;
            }
            return last;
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

// a whole px in half px: the middle of its px, an odd number
fn half(point: [2]i32) [2]i64 {
    return .{ 2 * @as(i64, point[0]) + 1, 2 * @as(i64, point[1]) + 1 };
}

fn tile_of(point: [2]i64) [2]i32 {
    return .{ @intCast(@divFloor(point[0], span_half)), @intCast(@divFloor(point[1], span_half)) };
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
const test_grid = @import("engine:tile/grid.zig").Of(96, 64);
const tested = Of(test_grid);

fn open_grid() tested.Grid {
    return @splat(false);
}

fn block(grid: *tested.Grid, x: usize, y: usize) void {
    grid[y * test_grid.w + x] = true;
}

fn mid(tile_x: i32, tile_y: i32) [2]i32 {
    return .{ tile_x * layout.tile_px + 8, tile_y * layout.tile_px + 8 };
}

test "sight: open ground sees, a tile on the line blocks, one beside it does not" {
    var g = open_grid();
    try testing.expect(tested.clear(&g, mid(10, 10), mid(20, 14)));
    block(&g, 15, 10);
    try testing.expect(!tested.clear(&g, mid(10, 10), mid(20, 10)));
    try testing.expect(tested.clear(&g, mid(10, 11), mid(20, 11)));
    try testing.expect(!tested.clear(&g, mid(20, 10), mid(15, 10)));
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
    var x0: i32 = 128;
    while (x0 < 224) : (x0 += 11) {
        var y0: i32 = 128;
        while (y0 < 224) : (y0 += 11) {
            var x1: i32 = 128;
            while (x1 < 224) : (x1 += 13) {
                var y1: i32 = 128;
                while (y1 < 224) : (y1 += 13) {
                    const a = [2]i32{ x0, y0 };
                    const b = [2]i32{ x1, y1 };
                    try testing.expectEqual(tested.clear(&g, a, b), tested.clear(&g, b, a));
                }
            }
        }
    }
}

// the twin: the segment meets a cover tile's closed square, every tile tried, in exact integers
fn brute(cover: *const tested.Grid, a: [2]i32, b: [2]i32) bool {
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
    var points: [64][2]i32 = undefined;
    var n: usize = 0;
    for (0..4) |j| for (0..4) |i| {
        const k: i32 = @intCast(i);
        const l: i32 = @intCast(j);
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

test "last_clear: the last px before a cover tile, the start in one, the end when clear" {
    var g = open_grid();
    try testing.expectEqual(mid(20, 10), tested.last_clear(&g, mid(10, 10), mid(20, 10)));
    block(&g, 15, 10);
    const before_tile = [2]i32{ 15 * layout.tile_px - 1, mid(0, 10)[1] };
    try testing.expectEqual(before_tile, tested.last_clear(&g, mid(10, 10), mid(20, 10)));
    try testing.expectEqual(mid(15, 10), tested.last_clear(&g, mid(15, 10), mid(20, 10)));
    try testing.expectEqual([2]i32{ 0, 8 }, tested.last_clear(&g, mid(1, 0), .{ -20, 8 }));
}

test "last_clear: a diagonal stops at a tile corner clear blocks (it ran on through the wall)" {
    var g = open_grid();
    block(&g, 11, 10);
    const corner = 11 * layout.tile_px;
    const before_corner = [2]i32{ corner - 1, corner - 1 };
    try testing.expectEqual(before_corner, tested.last_clear(&g, mid(10, 10), mid(13, 13)));
}

// rates a tile by how near it is to `to`, only tiles that see it
const Near = struct {
    cover: *const tested.Grid,
    to: [2]i32,
    goal: ?[2]i32 = null,
    fn cell(self: Near, tile: [2]i32, steps: u8, _: ?i32) ?i32 {
        const at = mid(tile[0], tile[1]);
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
    const goal_mid = mid(p.goal[0], p.goal[1]);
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
