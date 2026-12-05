// the botany checks of a tree on a class map (playbooks/art.txt step 4, botany, not only
// topology): holes (sky or leaves enclosed by wood: a branch that rejoins), poles (a bare
// stick over open sky running into a leaf mass) and tips (a blunt branch end in open sky, or in
// front of foliage when the wood hidden behind the leaves is known). Used by raster's
// structure check (classes from the visible parts) and px structure (classes from colors)
const std = @import("std");

pub const Class = enum(u8) { sky, wood, leaf, edge, other };

pub const Kind = enum { hole, pole, tip };

pub const Found = struct { kind: Kind, box: [4]usize, px: usize };

pub const Options = struct {
    max_stick: usize,
    min_hole: usize = 4,
    min_pole: usize = 6,
    max_tip: usize = 3,
    tip_back: usize = 3,
    hidden_wood: ?[]const bool = null,
};

const Map = struct {
    classes: []const Class,
    w: usize,
    h: usize,

    fn at(map: Map, x: isize, y: isize) ?Class {
        if (x < 0 or y < 0 or x >= map.w or y >= map.h) return null;
        return map.classes[@as(usize, @intCast(y)) * map.w + @as(usize, @intCast(x))];
    }
};

const ring = [8][2]isize{
    .{ 0, -1 }, .{ 1, -1 }, .{ 1, 0 }, .{ 1, 1 }, .{ 0, 1 }, .{ -1, 1 }, .{ -1, 0 }, .{ -1, -1 },
};
const steps_4 = [_][2]isize{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 } };

fn grow_box(box: *[4]usize, x: usize, y: usize) void {
    box.* = .{ @min(box[0], x), @min(box[1], y), @max(box[2], x), @max(box[3], y) };
}

pub fn check(
    gpa: std.mem.Allocator,
    classes: []const Class,
    w: usize,
    h: usize,
    options: Options,
    found: *std.ArrayList(Found),
) !void {
    const map: Map = .{ .classes = classes, .w = w, .h = h };
    try holes(gpa, map, options, found);
    try poles(gpa, map, options, found);
    try tips(gpa, map, options, found);
}

fn holes(gpa: std.mem.Allocator, map: Map, options: Options, found: *std.ArrayList(Found)) !void {
    const w = map.w;
    const h = map.h;
    const reached = try gpa.alloc(bool, w * h);
    defer gpa.free(reached);
    @memset(reached, false);
    var queue: std.ArrayList(usize) = .empty;
    defer queue.deinit(gpa);

    for (0..h) |y| for (0..w) |x| {
        if (x != 0 and y != 0 and x + 1 != w and y + 1 != h) continue;
        const at = y * w + x;
        if (map.classes[at] == .wood or reached[at]) continue;
        reached[at] = true;
        try queue.append(gpa, at);
    };
    _ = try flood(gpa, map, reached, &queue, null);

    for (0..w * h) |start| {
        if (reached[start] or map.classes[start] == .wood) continue;
        reached[start] = true;
        queue.clearRetainingCapacity();
        try queue.append(gpa, start);
        var box: [4]usize = .{ w, h, 0, 0 };
        const see_through = try flood(gpa, map, reached, &queue, &box);
        if (see_through >= options.min_hole) {
            try found.append(gpa, .{ .kind = .hole, .box = box, .px = see_through });
        }
    }
}

fn flood(
    gpa: std.mem.Allocator,
    map: Map,
    reached: []bool,
    queue: *std.ArrayList(usize),
    box: ?*[4]usize,
) !usize {
    var see_through: usize = 0;
    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const at = queue.items[head];
        const x = at % map.w;
        const y = at / map.w;
        if (box) |b| grow_box(b, x, y);
        if (map.classes[at] == .sky or map.classes[at] == .leaf) see_through += 1;
        for (steps_4) |step| {
            const nx = @as(isize, @intCast(x)) + step[0];
            const ny = @as(isize, @intCast(y)) + step[1];
            const class = map.at(nx, ny) orelse continue;
            const near = @as(usize, @intCast(ny)) * map.w + @as(usize, @intCast(nx));
            if (class == .wood or reached[near]) continue;
            reached[near] = true;
            try queue.append(gpa, near);
        }
    }
    return see_through;
}

fn bare_thin(map: Map, x: usize, y: usize, max_stick: usize) bool {
    const across = [_][2]isize{ .{ 1, 0 }, .{ 0, 1 }, .{ 1, 1 }, .{ 1, -1 } };
    for (across) |dir| {
        const limit = if (dir[0] != 0 and dir[1] != 0) (max_stick * 100 + 70) / 141 else max_stick;
        var span: usize = 1;
        var open_sides: usize = 0;
        for ([_]isize{ 1, -1 }) |sign| {
            var cx = @as(isize, @intCast(x));
            var cy = @as(isize, @intCast(y));
            while (true) {
                cx += dir[0] * sign;
                cy += dir[1] * sign;
                const class = map.at(cx, cy) orelse break;
                if (class == .wood or class == .edge) {
                    span += 1;
                    if (span > limit) break;
                    continue;
                }
                if (class == .sky) open_sides += 1;
                break;
            }
        }
        if (span <= limit and open_sides == 2) return true;
    }
    return false;
}

fn poles(gpa: std.mem.Allocator, map: Map, options: Options, found: *std.ArrayList(Found)) !void {
    const w = map.w;
    const h = map.h;
    const thin = try gpa.alloc(bool, w * h);
    defer gpa.free(thin);
    for (thin, 0..) |*t, at| {
        t.* = map.classes[at] == .wood and bare_thin(map, at % w, at / w, options.max_stick);
    }
    var queue: std.ArrayList(usize) = .empty;
    defer queue.deinit(gpa);

    for (0..w * h) |start| {
        if (!thin[start]) continue;
        thin[start] = false;
        queue.clearRetainingCapacity();
        try queue.append(gpa, start);
        var box: [4]usize = .{ w, h, 0, 0 };
        var meets_leaves = false;
        var head: usize = 0;
        while (head < queue.items.len) : (head += 1) {
            const at = queue.items[head];
            const x = at % w;
            const y = at / w;
            grow_box(&box, x, y);
            for (0..5) |dy| for (0..5) |dx| {
                const nx = @as(isize, @intCast(x + dx)) - 2;
                const ny = @as(isize, @intCast(y + dy)) - 2;
                const class = map.at(nx, ny) orelse continue;
                if (class == .leaf) meets_leaves = true;
                const near = @as(usize, @intCast(ny)) * w + @as(usize, @intCast(nx));
                if (dx < 1 or dx > 3 or dy < 1 or dy > 3 or !thin[near]) continue;
                thin[near] = false;
                try queue.append(gpa, near);
            };
        }
        if (meets_leaves and queue.items.len >= options.min_pole) {
            try found.append(gpa, .{ .kind = .pole, .box = box, .px = queue.items.len });
        }
    }
}

fn skeleton_neighbours(skeleton: []const bool, w: usize, h: usize, at: usize) [8]bool {
    const x: isize = @intCast(at % w);
    const y: isize = @intCast(at / w);
    var out: [8]bool = @splat(false);
    for (ring, 0..) |step, i| {
        const nx = x + step[0];
        const ny = y + step[1];
        if (nx < 0 or ny < 0 or nx >= w or ny >= h) continue;
        out[i] = skeleton[@as(usize, @intCast(ny)) * w + @as(usize, @intCast(nx))];
    }
    return out;
}

fn neighbour_at(w: usize, at: usize, i: usize) usize {
    const x = @as(isize, @intCast(at % w)) + ring[i][0];
    const y = @as(isize, @intCast(at / w)) + ring[i][1];
    return @as(usize, @intCast(y)) * w + @as(usize, @intCast(x));
}

fn thin_to_skeleton(gpa: std.mem.Allocator, skeleton: []bool, w: usize, h: usize) !void {
    var doomed: std.ArrayList(usize) = .empty;
    defer doomed.deinit(gpa);
    var changed = true;
    while (changed) {
        changed = false;
        for (0..2) |pass| {
            doomed.clearRetainingCapacity();
            for (skeleton, 0..) |on, at| {
                if (!on) continue;
                const n = skeleton_neighbours(skeleton, w, h, at);
                var count: usize = 0;
                var rises: usize = 0;
                for (0..8) |i| {
                    if (n[i]) count += 1;
                    if (!n[i] and n[(i + 1) % 8]) rises += 1;
                }
                if (count < 2 or count > 6 or rises != 1) continue;
                const keep = if (pass == 0)
                    (n[0] and n[2] and n[4]) or (n[2] and n[4] and n[6])
                else
                    (n[0] and n[2] and n[6]) or (n[0] and n[4] and n[6]);
                if (!keep) try doomed.append(gpa, at);
            }
            for (doomed.items) |at| skeleton[at] = false;
            if (doomed.items.len > 0) changed = true;
        }
    }
    for (skeleton, 0..) |*on, at| {
        if (!on.*) continue;
        const n = skeleton_neighbours(skeleton, w, h, at);
        for (0..4) |quarter| {
            const first = 2 * quarter;
            const second = (first + 2) % 8;
            if (!n[first] or !n[second]) continue;
            const spared = [_]usize{ (first + 7) % 8, first, first + 1, second, (second + 1) % 8 };
            const lone = for (0..8) |i| {
                if (n[i] and std.mem.indexOfScalar(usize, &spared, i) == null) break false;
            } else true;
            if (lone) {
                on.* = false;
                break;
            }
        }
    }
}

fn distance_to_open(gpa: std.mem.Allocator, map: Map) ![]u16 {
    const w = map.w;
    const h = map.h;
    const far = std.math.maxInt(u16) - 1;
    const dist = try gpa.alloc(u16, w * h);
    for (dist, 0..) |*d, at| d.* = if (map.classes[at] == .wood) far else 0;
    for (0..h) |y| for (0..w) |x| {
        const at = y * w + x;
        if (dist[at] == 0) continue;
        var best: u16 = if (x == 0 or y == 0) 1 else far;
        if (x > 0) best = @min(best, dist[at - 1] + 1);
        if (y > 0) best = @min(best, dist[at - w] + 1, dist[at - w - @intFromBool(x > 0)] + 1);
        if (y > 0 and x + 1 < w) best = @min(best, dist[at - w + 1] + 1);
        dist[at] = best;
    };
    var y = h;
    while (y > 0) {
        y -= 1;
        var x = w;
        while (x > 0) {
            x -= 1;
            const at = y * w + x;
            if (dist[at] == 0) continue;
            var best = dist[at];
            if (x + 1 == w or y + 1 == h) best = @min(best, 1);
            if (x + 1 < w) best = @min(best, dist[at + 1] + 1);
            if (y + 1 < h) best = @min(best, dist[at + w] + 1);
            if (y + 1 < h and x > 0) best = @min(best, dist[at + w - 1] + 1);
            if (y + 1 < h and x + 1 < w) best = @min(best, dist[at + w + 1] + 1);
            dist[at] = best;
        }
    }
    return dist;
}

fn tips(gpa: std.mem.Allocator, map: Map, options: Options, found: *std.ArrayList(Found)) !void {
    const w = map.w;
    const h = map.h;
    const dist = try distance_to_open(gpa, map);
    defer gpa.free(dist);
    const skeleton = try gpa.alloc(bool, w * h);
    defer gpa.free(skeleton);
    for (skeleton, 0..) |*s, at| s.* = map.classes[at] == .wood;
    try thin_to_skeleton(gpa, skeleton, w, h);
    var path: std.ArrayList(usize) = .empty;
    defer path.deinit(gpa);

    var pruned = true;
    var rounds: usize = 0;
    while (pruned and rounds < max_prune_rounds) : (rounds += 1) {
        pruned = false;
        for (0..w * h) |end| {
            if (!skeleton[end]) continue;
            const junction = try walk(gpa, skeleton, w, h, end, &path) orelse continue;
            if (path.items.len > dist[junction] + 2) continue;
            for (path.items) |at| skeleton[at] = false;
            pruned = true;
        }
    }

    for (0..w * h) |end| {
        if (!skeleton[end]) continue;
        _ = try walk(gpa, skeleton, w, h, end, &path);
        if (path.items.len <= options.tip_back) continue;
        var thickest: usize = 0;
        for (path.items) |at| thickest = @max(thickest, dist[at]);
        if (path.items.len <= thickest + 2) continue;

        const back = path.items[options.tip_back];
        const width = 2 * @as(usize, dist[back]) - 1;
        if (width <= options.max_tip) continue;
        if (blunt_end_shows(map, options, end, back, dist[end] + 6)) {
            const x = end % w;
            const y = end / w;
            try found.append(gpa, .{
                .kind = .tip,
                .box = .{ x -| 2, y -| 2, @min(w - 1, x + 2), @min(h - 1, y + 2) },
                .px = width,
            });
        }
    }
}

const max_prune_rounds = 8;
const max_walk = 64;

fn walk(
    gpa: std.mem.Allocator,
    skeleton: []const bool,
    w: usize,
    h: usize,
    end: usize,
    path: *std.ArrayList(usize),
) !?usize {
    path.clearRetainingCapacity();
    var count: usize = 0;
    for (skeleton_neighbours(skeleton, w, h, end)) |n| count += @intFromBool(n);
    if (count != 1) return null;
    try path.append(gpa, end);
    while (path.items.len < max_walk) {
        const at = path.items[path.items.len - 1];
        const n = skeleton_neighbours(skeleton, w, h, at);
        var next: ?usize = null;
        var ways: usize = 0;
        for (0..8) |i| {
            if (!n[i]) continue;
            const near = neighbour_at(w, at, i);
            const start = path.items.len -| 3;
            if (std.mem.indexOfScalar(usize, path.items[start..], near) != null) continue;
            ways += 1;
            next = near;
        }
        if (ways > 1) {
            _ = path.pop();
            return at;
        }
        if (ways == 0) return null;
        try path.append(gpa, next.?);
    }
    return null;
}

fn blunt_end_shows(map: Map, options: Options, end: usize, back: usize, reach: usize) bool {
    const ex: f32 = @floatFromInt(end % map.w);
    const ey: f32 = @floatFromInt(end / map.w);
    var dx = ex - @as(f32, @floatFromInt(back % map.w));
    var dy = ey - @as(f32, @floatFromInt(back / map.w));
    const len = @sqrt(dx * dx + dy * dy);
    if (len == 0) return false;
    dx /= len;
    dy /= len;
    const near: isize = @intCast(reach);
    const cx: isize = @intCast(end % map.w);
    const cy: isize = @intCast(end / map.w);
    const beyond_cap = near - 3;
    var hidden_near: usize = 0;
    var oy = -near;
    while (oy <= near) : (oy += 1) {
        var ox = -near;
        while (ox <= near) : (ox += 1) {
            if (ox * ox + oy * oy > near * near) continue;
            const class = map.at(cx + ox, cy + oy) orelse continue;
            if (class == .other) return false;
            const hidden = options.hidden_wood orelse {
                if (class == .leaf) return false;
                continue;
            };
            if (ox * ox + oy * oy < beyond_cap * beyond_cap) continue;
            const at = @as(usize, @intCast(cy + oy)) * map.w + @as(usize, @intCast(cx + ox));
            if (hidden[at] and class != .wood) hidden_near += 1;
        }
    }
    if (hidden_near >= min_hidden_near) return false;

    var met_leaves = false;
    var hidden_run: usize = 0;
    for (1..reach) |step| {
        const t: f32 = @floatFromInt(step);
        const x: isize = @intFromFloat(@round(ex + dx * t));
        const y: isize = @intFromFloat(@round(ey + dy * t));
        const class = map.at(x, y) orelse return false;
        if (options.hidden_wood) |hidden| {
            const at = @as(usize, @intCast(y)) * map.w + @as(usize, @intCast(x));
            hidden_run = if (hidden[at]) hidden_run + 1 else 0;
            if (hidden_run >= min_hidden_run) return false;
        }
        switch (class) {
            .wood, .edge => {},
            .other => return false,
            .sky => return true,
            .leaf => {
                if (options.hidden_wood == null) return false;
                met_leaves = true;
            },
        }
    }
    return met_leaves;
}

const min_hidden_run = 3;
const min_hidden_near = 6;

fn paint(classes: []Class, w: usize, x0: usize, y0: usize, x1: usize, y1: usize, c: Class) void {
    for (y0..y1) |y| for (x0..x1) |x| {
        classes[y * w + x] = c;
    };
}

fn kinds_found(classes: []const Class, w: usize, h: usize, options: Options) ![3]usize {
    const gpa = std.testing.allocator;
    var found: std.ArrayList(Found) = .empty;
    defer found.deinit(gpa);
    try check(gpa, classes, w, h, options, &found);
    var count: [3]usize = @splat(0);
    for (found.items) |f| count[@backingInt(f.kind)] += 1;
    return count;
}

test "botany: a rejoined branch is a hole, a fork that never meets is not" {
    const w = 24;
    const h = 16;
    var classes: [w * h]Class = @splat(.sky);
    paint(&classes, w, 2, 4, 22, 7, .wood);
    paint(&classes, w, 2, 10, 22, 13, .wood);
    paint(&classes, w, 2, 4, 5, 13, .wood);
    try std.testing.expectEqual([3]usize{ 0, 0, 0 }, try kinds_found(&classes, w, h, .{
        .max_stick = 1,
    }));
    paint(&classes, w, 19, 4, 22, 13, .wood);
    try std.testing.expectEqual(@as(usize, 1), (try kinds_found(&classes, w, h, .{
        .max_stick = 1,
    }))[0]);
}

test "botany: a bare thin stick into leaves is a pole, a thick limb is not" {
    const w = 30;
    const h = 20;
    var classes: [w * h]Class = @splat(.sky);
    paint(&classes, w, 18, 2, 28, 18, .leaf);
    paint(&classes, w, 2, 9, 18, 11, .wood);
    try std.testing.expectEqual(@as(usize, 1), (try kinds_found(&classes, w, h, .{
        .max_stick = 3,
    }))[1]);
    paint(&classes, w, 2, 6, 18, 14, .wood);
    try std.testing.expectEqual(@as(usize, 0), (try kinds_found(&classes, w, h, .{
        .max_stick = 3,
    }))[1]);
}

test "botany: a blunt end in sky or before leaves is a tip; tapered or hidden is not" {
    const w = 40;
    const h = 20;
    var classes: [w * h]Class = @splat(.sky);
    paint(&classes, w, 0, 7, 24, 13, .wood);
    try std.testing.expectEqual(@as(usize, 1), (try kinds_found(&classes, w, h, .{
        .max_stick = 3,
    }))[2]);
    paint(&classes, w, 24, 0, 40, 20, .leaf);
    try std.testing.expectEqual(@as(usize, 0), (try kinds_found(&classes, w, h, .{
        .max_stick = 3,
    }))[2]);
    var hidden: [w * h]bool = @splat(false);
    try std.testing.expectEqual(@as(usize, 1), (try kinds_found(&classes, w, h, .{
        .max_stick = 3,
        .hidden_wood = &hidden,
    }))[2]);
    for (7..13) |y| for (24..34) |x| {
        hidden[y * w + x] = true;
    };
    try std.testing.expectEqual(@as(usize, 0), (try kinds_found(&classes, w, h, .{
        .max_stick = 3,
        .hidden_wood = &hidden,
    }))[2]);
    @memset(&classes, .sky);
    paint(&classes, w, 0, 7, 20, 13, .wood);
    paint(&classes, w, 20, 8, 24, 12, .wood);
    paint(&classes, w, 24, 9, 30, 11, .wood);
    paint(&classes, w, 30, 10, 34, 11, .wood);
    try std.testing.expectEqual(@as(usize, 0), (try kinds_found(&classes, w, h, .{
        .max_stick = 1,
    }))[2]);
}

test "botany: a blunt end against an attachment (a band, a girder) is not a tip" {
    const w = 40;
    const h = 20;
    var classes: [w * h]Class = @splat(.sky);
    paint(&classes, w, 0, 7, 24, 13, .wood);
    paint(&classes, w, 24, 6, 27, 14, .other);
    try std.testing.expectEqual(@as(usize, 0), (try kinds_found(&classes, w, h, .{
        .max_stick = 3,
    }))[2]);
}
