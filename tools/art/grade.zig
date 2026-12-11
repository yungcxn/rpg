//! pixel grades of an art strip: numbers, issues and a score
// FIXME: no bake uses the grader (only agent/tools/px and tests/grades.zig): a dev tool inside
// the build's art lib (tools FIXME.txt)

const std = @import("std");
const palette = @import("palette");

pub const Grid = @import("Grid.zig");

fn solid(grid: Grid, x: isize, y: isize) bool {
    if (x < 0 or y < 0 or x >= grid.w or y >= grid.h) return false;
    const cell = grid.px[@as(usize, @intCast(y)) * grid.w + @as(usize, @intCast(x))];
    return cell != 0 and cell < palette.rgb.len;
}

pub const luma: [palette.rgb.len]f32 = blk: {
    var out: [palette.rgb.len]f32 = undefined;
    for (&out, palette.rgb) |*entry, rgb| {
        const red: f32 = @floatFromInt(rgb >> 16 & 0xff);
        const green: f32 = @floatFromInt(rgb >> 8 & 0xff);
        const blue: f32 = @floatFromInt(rgb & 0xff);
        entry.* = (0.2126 * red + 0.7152 * green + 0.0722 * blue) / 255;
    }
    break :blk out;
};

const dark_luma = 0.3;
const max_depth = 4;

pub const Still = struct {
    pixels: usize = 0,
    colors: usize = 0,
    orphans: usize = 0,
    specks: usize = 0,
    edge: usize = 0,
    edge_dark: usize = 0,
    pillow: f32 = 0,
    lit: f32 = 0,
    contrast: f32 = 0,
    clusters: usize = 0,
    solidity: f32 = 1,
    jaggies: usize = 0,
};

pub fn still(gpa: std.mem.Allocator, grid: Grid, ground: u8) !Still {
    var result: Still = .{};
    var used: [palette.rgb.len]bool = @splat(false);
    const depth = try gpa.alloc(u8, grid.px.len);
    defer gpa.free(depth);
    depth_map(grid, depth);
    var count: f32 = 0;
    var sum_luma: f32 = 0;
    var sum_depth: f32 = 0;
    var sum_slope: f32 = 0;
    var sum_luma_sq: f32 = 0;
    var sum_depth_sq: f32 = 0;
    var sum_slope_sq: f32 = 0;
    var sum_luma_depth: f32 = 0;
    var sum_luma_slope: f32 = 0;
    var gap: f32 = 0;
    for (0..grid.h) |y| for (0..grid.w) |x| {
        const color = grid.at(x, y);
        if (color == 0 or color >= palette.rgb.len) continue;
        result.pixels += 1;
        used[color] = true;
        const light = luma[color];
        const cell_x: isize = @intCast(x);
        const cell_y: isize = @intCast(y);
        const open = !solid(grid, cell_x - 1, cell_y) or !solid(grid, cell_x + 1, cell_y) or
            !solid(grid, cell_x, cell_y - 1) or !solid(grid, cell_x, cell_y + 1);
        if (open) {
            result.edge += 1;
            if (light < dark_luma) result.edge_dark += 1;
            gap += @abs(light - luma[ground]);
            continue;
        }
        const depth_value: f32 = @floatFromInt(depth[y * grid.w + x]);
        const x_f: f32 = @floatFromInt(x);
        const y_f: f32 = @floatFromInt(y);
        const slope = -(x_f * 0.6 + y_f * 0.8);
        count += 1;
        sum_luma += light;
        sum_depth += depth_value;
        sum_slope += slope;
        sum_luma_sq += light * light;
        sum_depth_sq += depth_value * depth_value;
        sum_slope_sq += slope * slope;
        sum_luma_depth += light * depth_value;
        sum_luma_slope += light * slope;
    };
    for (used[1..]) |in_use| result.colors += @intFromBool(in_use);
    result.orphans = orphans(grid);
    const cluster_info = try clusters(gpa, grid);
    result.specks = cluster_info.specks;
    result.clusters = cluster_info.count;
    result.solidity = try solidity(gpa, grid, result.pixels);
    result.jaggies = try jaggies(gpa, grid);
    if (result.edge > 0) result.contrast = gap / @as(f32, @floatFromInt(result.edge));
    result.pillow = corr(count, sum_luma, sum_depth, sum_luma_sq, sum_depth_sq, sum_luma_depth);
    result.lit = corr(count, sum_luma, sum_slope, sum_luma_sq, sum_slope_sq, sum_luma_slope);
    return result;
}

fn corr(count: f32, sum_a: f32, sum_b: f32, sum_aa: f32, sum_bb: f32, sum_ab: f32) f32 {
    if (count < 4) return 0;
    const covariance = sum_ab - sum_a * sum_b / count;
    const variance_a = sum_aa - sum_a * sum_a / count;
    const variance_b = sum_bb - sum_b * sum_b / count;
    if (variance_a <= 1e-6 or variance_b <= 1e-6) return 0;
    return covariance / @sqrt(variance_a * variance_b);
}

// FIXME: a brute force square search per pixel for the chebyshev distance tools/sheet.zig
// tile_material computes in two passes: one distance transform both use
fn depth_map(grid: Grid, depth: []u8) void {
    for (0..grid.h) |y| for (0..grid.w) |x| {
        if (!solid(grid, @intCast(x), @intCast(y))) {
            depth[y * grid.w + x] = 0;
            continue;
        }
        var reach: u8 = 1;
        search: while (reach < max_depth) : (reach += 1) {
            const radius: isize = reach;
            var dy: isize = -radius;
            while (dy <= radius) : (dy += 1) {
                var dx: isize = -radius;
                while (dx <= radius) : (dx += 1) {
                    const cell_x: isize = @as(isize, @intCast(x)) + dx;
                    const cell_y: isize = @as(isize, @intCast(y)) + dy;
                    if (!solid(grid, cell_x, cell_y)) break :search;
                }
            }
        }
        depth[y * grid.w + x] = reach;
    };
}

// FIXME: Grid.zig orphans (positions, 8 neighbours) and this count are two orphan checks: one
pub fn orphans(grid: Grid) usize {
    var count: usize = 0;
    for (0..grid.h) |y| for (0..grid.w) |x| {
        const color = grid.at(x, y);
        if (color == 0 or color >= palette.rgb.len) continue;
        if (same_neighbors(grid, x, y, color) == 0) count += 1;
    };
    return count;
}

fn same_neighbors(grid: Grid, x: usize, y: usize, color: u8) usize {
    var count: usize = 0;
    for (0..3) |dy| for (0..3) |dx| {
        if (dx == 1 and dy == 1) continue;
        if (x + dx < 1 or y + dy < 1 or x + dx > grid.w or y + dy > grid.h) continue;
        if (grid.at(x + dx - 1, y + dy - 1) == color) count += 1;
    };
    return count;
}

const Clusters = struct { count: usize = 0, specks: usize = 0 };

fn clusters(gpa: std.mem.Allocator, grid: Grid) !Clusters {
    const seen = try gpa.alloc(bool, grid.px.len);
    defer gpa.free(seen);
    @memset(seen, false);
    const stack = try gpa.alloc(usize, grid.px.len);
    defer gpa.free(stack);
    var out: Clusters = .{};
    for (0..grid.px.len) |start| {
        const color = grid.px[start];
        if (seen[start] or color == 0 or color >= palette.rgb.len) continue;
        var members: usize = 0;
        var top: usize = 1;
        stack[0] = start;
        seen[start] = true;
        while (top > 0) {
            top -= 1;
            const index = stack[top];
            members += 1;
            const x = index % grid.w;
            const y = index / grid.w;
            for (0..3) |dy| for (0..3) |dx| {
                if (x + dx < 1 or y + dy < 1 or x + dx > grid.w or y + dy > grid.h) continue;
                const neighbor = (y + dy - 1) * grid.w + x + dx - 1;
                if (grid.px[neighbor] != color or seen[neighbor]) continue;
                seen[neighbor] = true;
                stack[top] = neighbor;
                top += 1;
            };
        }
        out.count += 1;
        if (members <= 2) out.specks += members;
    }
    return out;
}

fn solidity(gpa: std.mem.Allocator, grid: Grid, area: usize) !f32 {
    var points: std.ArrayList([2]i32) = .empty;
    defer points.deinit(gpa);
    for (0..grid.h) |y| for (0..grid.w) |x| {
        if (!solid(grid, @intCast(x), @intCast(y))) continue;
        const cell_x: i32 = @intCast(x);
        const cell_y: i32 = @intCast(y);
        if (solid(grid, cell_x - 1, cell_y) and solid(grid, cell_x + 1, cell_y) and
            solid(grid, cell_x, cell_y - 1) and solid(grid, cell_x, cell_y + 1)) continue;
        for ([_][2]i32{ .{ 0, 0 }, .{ 1, 0 }, .{ 0, 1 }, .{ 1, 1 } }) |offset| {
            try points.append(gpa, .{ cell_x + offset[0], cell_y + offset[1] });
        }
    };
    if (points.items.len < 3) return 1;
    std.mem.sort([2]i32, points.items, {}, less);
    const hull = try gpa.alloc([2]i32, points.items.len * 2);
    defer gpa.free(hull);
    var hull_len: usize = 0;
    for (points.items) |point| {
        while (hull_len >= 2 and cross(hull[hull_len - 2], hull[hull_len - 1], point) <= 0) {
            hull_len -= 1;
        }
        hull[hull_len] = point;
        hull_len += 1;
    }
    const lower = hull_len + 1;
    var index = points.items.len - 1;
    while (index > 0) {
        index -= 1;
        const point = points.items[index];
        while (hull_len >= lower and cross(hull[hull_len - 2], hull[hull_len - 1], point) <= 0) {
            hull_len -= 1;
        }
        hull[hull_len] = point;
        hull_len += 1;
    }
    var twice: i64 = 0;
    for (0..hull_len - 1) |edge| {
        const from = hull[edge];
        const to = hull[edge + 1];
        twice += @as(i64, from[0]) * to[1] - @as(i64, to[0]) * from[1];
    }
    const hull_area = @as(f32, @floatFromInt(@abs(twice))) / 2;
    if (hull_area <= 0) return 1;
    return @as(f32, @floatFromInt(area)) / hull_area;
}

fn less(_: void, left: [2]i32, right: [2]i32) bool {
    return left[0] < right[0] or (left[0] == right[0] and left[1] < right[1]);
}

fn cross(origin: [2]i32, first: [2]i32, second: [2]i32) i64 {
    const along_first = @as(i64, first[0] - origin[0]) * (second[1] - origin[1]);
    const along_second = @as(i64, first[1] - origin[1]) * (second[0] - origin[0]);
    return along_first - along_second;
}

fn jaggies(gpa: std.mem.Allocator, grid: Grid) !usize {
    const longest = @max(grid.w, grid.h);
    const profile = try gpa.alloc(i32, longest);
    defer gpa.free(profile);
    var total: usize = 0;
    for (0..4) |side| {
        const len = if (side < 2) grid.w else grid.h;
        for (0..len) |index| {
            profile[index] = -1;
            const other = if (side < 2) grid.h else grid.w;
            for (0..other) |step| {
                const depth = if (side % 2 == 0) step else other - 1 - step;
                const x = if (side < 2) index else depth;
                const y = if (side < 2) depth else index;
                if (solid(grid, @intCast(x), @intCast(y))) {
                    profile[index] = @intCast(depth);
                    break;
                }
            }
        }
        total += lumps(profile[0..len]);
    }
    return total;
}

const max_runs = 64;

fn lumps(profile: []const i32) usize {
    var runs: [max_runs]i32 = undefined;
    var dirs: [max_runs]i32 = undefined;
    var run_count: usize = 0;
    var count: usize = 0;
    var index: usize = 0;
    while (index < profile.len) {
        if (profile[index] < 0) {
            run_count = 0;
            index += 1;
            continue;
        }
        var run_end = index;
        while (run_end + 1 < profile.len and profile[run_end + 1] == profile[index]) run_end += 1;
        const next = if (run_end + 1 < profile.len) profile[run_end + 1] else -1;
        const step = if (next < 0) 0 else next - profile[index];
        if (@abs(step) != 1) {
            if (run_count < max_runs) {
                runs[run_count] = @intCast(run_end - index + 1);
                dirs[run_count] = 0;
                run_count += 1;
            }
            count += scan(runs[0..run_count], dirs[0..run_count]);
            run_count = 0;
        } else if (run_count < max_runs) {
            runs[run_count] = @intCast(run_end - index + 1);
            dirs[run_count] = step;
            run_count += 1;
        }
        index = run_end + 1;
    }
    count += scan(runs[0..run_count], dirs[0..run_count]);
    return count;
}

fn scan(runs: []const i32, dirs: []const i32) usize {
    var count: usize = 0;
    if (runs.len < 4) return 0;
    for (2..runs.len - 2) |index| {
        if (dirs[index - 1] != dirs[index] or dirs[index] == 0) continue;
        const before = runs[index - 1];
        const at = runs[index];
        const after = runs[index + 1];
        const earlier = runs[index - 2];
        const extreme = (at < before and at < after) or (at > before and at > after);
        const trend = (earlier > before and before > at) or (earlier < before and before < at);
        if (extreme and (trend or @abs(before - at) >= 2 or @abs(after - at) >= 2)) count += 1;
    }
    return count;
}

pub const Frame = struct {
    area: usize = 0,
    top: usize = 0,
    foot: usize = 0,
    left: usize = 0,
    right: usize = 0,
    cx: f32 = 0,
    cy: f32 = 0,
};

pub fn frame(grid: Grid) Frame {
    var result: Frame = .{ .top = grid.h, .left = grid.w };
    var sum_x: f32 = 0;
    var sum_y: f32 = 0;
    for (0..grid.h) |y| for (0..grid.w) |x| {
        if (!solid(grid, @intCast(x), @intCast(y))) continue;
        result.area += 1;
        result.top = @min(result.top, y);
        result.foot = @max(result.foot, y);
        result.left = @min(result.left, x);
        result.right = @max(result.right, x);
        sum_x += @floatFromInt(x);
        sum_y += @floatFromInt(y);
    };
    if (result.area > 0) {
        result.cx = sum_x / @as(f32, @floatFromInt(result.area));
        result.cy = sum_y / @as(f32, @floatFromInt(result.area));
    }
    return result;
}

// FIXME: change (a changed px ratio between frames) measures what agent/tools/px/churn.zig
// measures per cycle step: one changed px measure
pub const Change = struct { ratio: f32 = 0, thirds: [3]f32 = @splat(0) };

pub fn change(previous: Grid, current: Grid) Change {
    var top: usize = previous.h;
    var bottom: usize = 0;
    for (0..previous.h) |y| for (0..previous.w) |x| {
        if (previous.at(x, y) == 0 and current.at(x, y) == 0) continue;
        top = @min(top, y);
        bottom = @max(bottom, y);
    };
    if (top > bottom) return .{};
    const span = bottom - top + 1;
    var union_px: usize = 0;
    var changed: usize = 0;
    var per_third: [3]usize = @splat(0);
    for (0..previous.h) |y| for (0..previous.w) |x| {
        const old_px = previous.at(x, y);
        const new_px = current.at(x, y);
        if (old_px == 0 and new_px == 0) continue;
        union_px += 1;
        if (old_px == new_px) continue;
        changed += 1;
        per_third[@min(2, (y - top) * 3 / span)] += 1;
    };
    var result: Change = .{ .ratio = ratio(changed, union_px) };
    for (&result.thirds, per_third) |*third, moved| third.* = ratio(moved, changed);
    return result;
}

fn ratio(part: usize, whole: usize) f32 {
    if (whole == 0) return 0;
    return @as(f32, @floatFromInt(part)) / @as(f32, @floatFromInt(whole));
}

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
    measured: Still,
    limits: Limits,
    frame_index: usize,
    out: *std.ArrayList(Issue),
) !void {
    const add: Issues = .{ .gpa = gpa, .list = out };
    const pixels: f32 = @floatFromInt(@max(1, measured.pixels));
    const speck_share = @as(f32, @floatFromInt(measured.specks)) / pixels;
    if (speck_share > limits.specks_share) {
        try add.add(10, "specks (noisy clusters)", frame_index, speck_share);
    }
    const orphan_rate = @as(f32, @floatFromInt(measured.orphans)) * 100 / pixels;
    if (orphan_rate > limits.orphans_per_100) {
        try add.add(8, "orphan pixels per 100", frame_index, orphan_rate);
    }
    const dark = ratio(measured.edge_dark, measured.edge);
    if (dark < limits.edge_dark_share) try add.add(8, "edge not dark (outline)", frame_index, dark);
    const pillow = measured.pillow - measured.lit;
    if (pillow > limits.pillow_margin) try add.add(10, "pillow shading", frame_index, pillow);
    if (measured.contrast < limits.contrast) {
        try add.add(6, "low contrast to ground", frame_index, measured.contrast);
    }
    if (measured.colors > limits.max_colors) {
        try add.add(4, "too many colors", frame_index, @floatFromInt(measured.colors));
    }
    if (measured.jaggies > limits.jaggies) {
        try add.add(4, "lumpy outline", frame_index, @floatFromInt(measured.jaggies));
    }
}

pub fn issues_motion(
    gpa: std.mem.Allocator,
    frames: []const Frame,
    changes: []const Change,
    limits: Limits,
    out: *std.ArrayList(Issue),
) !void {
    const add: Issues = .{ .gpa = gpa, .list = out };
    if (frames.len < 2) return;
    var smallest: usize = std.math.maxInt(usize);
    var largest: usize = 0;
    for (frames) |frame_item| {
        smallest = @min(smallest, frame_item.area);
        largest = @max(largest, frame_item.area);
    }
    const drift = ratio(largest - smallest, largest);
    if (drift > limits.area_drift) try add.add(6, "volume drift", 0, drift);
    for (changes, 1..) |change_item, index| {
        if (change_item.ratio < limits.min_change) {
            try add.add(6, "frame barely changes", index, change_item.ratio);
        } else if (change_item.ratio > limits.max_change) {
            try add.add(4, "frame pops", index, change_item.ratio);
        }
        const thirds = change_item.thirds;
        const most = @max(thirds[0], @max(thirds[1], thirds[2]));
        if (change_item.ratio >= limits.min_change and most > limits.one_third) {
            try add.add(6, "only one third moves (stiff pose)", index, most);
        }
    }
}

pub fn score(list: []const Issue) u8 {
    var points: i32 = 100;
    for (list) |issue| points -= issue.cost;
    return @intCast(@max(0, points));
}

test "still: an outlined lit ball beats a pillow shaded one" {
    const gpa = std.testing.allocator;
    var lit_px = [_]u8{
        0, 1,  1,  1,  1,  0,
        1, 13, 13, 11, 11, 1,
        1, 13, 11, 11, 3,  1,
        1, 11, 11, 3,  3,  1,
        1, 11, 3,  3,  3,  1,
        0, 1,  1,  1,  1,  0,
    };
    var pillow_px = [_]u8{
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
    var px = [_]u8{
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
    var sq = [_]u8{ 1, 1, 1, 1 };
    const full = try solidity(gpa, .{ .w = 2, .h = 2, .px = &sq }, 4);
    try std.testing.expectApproxEqAbs(@as(f32, 1), full, 1e-4);
    var l = [_]u8{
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
    var a = [_]u8{
        1, 1, 0,
        5, 5, 0,
        5, 5, 0,
        7, 7, 0,
        7, 7, 0,
        9, 9, 0,
    };
    var b = [_]u8{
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
