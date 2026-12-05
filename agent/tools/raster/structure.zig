// the structure checks of a render (playbooks/art.txt step 4 structure): islands, parts with no
// 3d contact to the main body (the depth spans of every part per px overlap or they float), and
// seams, contour lines where two parts of one material meet without an occlusion, and the
// botany checks of wood among leaves (botany.zig: holes, poles, tips)
const std = @import("std");
const botany_lib = @import("botany.zig");
const shot_lib = @import("shot.zig");
const materials_lib = @import("materials.zig");
const Tri = shot_lib.Tri;
const Part = shot_lib.Part;
const materials = materials_lib.materials;

pub const contact_depth = 2.5;
pub const min_seam = 3;
pub const no_part = std.math.maxInt(u16);

pub const Kind = enum { island, seam, hole, pole, tip };
pub const render_stick = 5;

pub const Problem = struct {
    kind: Kind,
    frame: usize,
    box: [4]usize,
    px: usize,
    parts: []const u16,
};

pub const Check = union(enum) { fail, off, into: *std.ArrayList(Problem) };

pub const SeamPixel = struct { at: u32, first: u16, second: u16 };

pub const Seen = struct { part: []const u16, depth: []const f32, w: usize };

const Fragment = struct { key: u64, depth: f32 };
const Span = struct { part: u16, low: f32, high: f32 };

fn root_of(parent: []u16, part: u16) u16 {
    var at = part;
    while (parent[at] != at) {
        parent[at] = parent[parent[at]];
        at = parent[at];
    }
    return at;
}

fn join(parent: []u16, a: u16, b: u16) void {
    const root_a = root_of(parent, a);
    const root_b = root_of(parent, b);
    if (root_a != root_b) parent[@max(root_a, root_b)] = @min(root_a, root_b);
}

fn fragments(gpa: std.mem.Allocator, tris: []const Tri, pad: f32, w: usize, h: usize) ![]Fragment {
    var out: std.ArrayList(Fragment) = .empty;
    const max_x: f32 = @floatFromInt(w);
    const max_y: f32 = @floatFromInt(h);
    for (tris) |tri| {
        const v = tri.v;
        const area = (v[1].x - v[0].x) * (v[2].y - v[0].y) - (v[1].y - v[0].y) * (v[2].x - v[0].x);
        const lo_x = @min(v[0].x, @min(v[1].x, v[2].x)) + pad;
        const hi_x = @max(v[0].x, @max(v[1].x, v[2].x)) + pad;
        const lo_y = @min(v[0].y, @min(v[1].y, v[2].y));
        const hi_y = @max(v[0].y, @max(v[1].y, v[2].y));
        const x0: usize = @intFromFloat(std.math.clamp(@floor(lo_x), 0, max_x));
        const x1: usize = @intFromFloat(std.math.clamp(@ceil(hi_x), 0, max_x));
        const y0: usize = @intFromFloat(std.math.clamp(@floor(lo_y), 0, max_y));
        const y1: usize = @intFromFloat(std.math.clamp(@ceil(hi_y), 0, max_y));
        var covered = false;
        if (@abs(area) > 1e-6) for (y0..y1) |y| for (x0..x1) |x| {
            const cx = @as(f32, @floatFromInt(x)) + 0.5 - pad;
            const cy = @as(f32, @floatFromInt(y)) + 0.5;
            const w0 = (v[2].x - v[1].x) * (cy - v[1].y) - (v[2].y - v[1].y) * (cx - v[1].x);
            const w1 = (v[0].x - v[2].x) * (cy - v[2].y) - (v[0].y - v[2].y) * (cx - v[2].x);
            const b0 = w0 / area;
            const b1 = w1 / area;
            const b2 = 1 - b0 - b1;
            if (b0 < 0 or b1 < 0 or b2 < 0) continue;
            covered = true;
            const key = @as(u64, y * w + x) << 16 | tri.part;
            try out.append(gpa, .{ .key = key, .depth = b0 * v[0].d + b1 * v[1].d + b2 * v[2].d });
        };
        if (covered) continue;
        for (v) |vertex| {
            const x = vertex.x + pad;
            if (x < 0 or vertex.y < 0 or x >= max_x or vertex.y >= max_y) continue;
            const at: u64 = @as(usize, @intFromFloat(vertex.y)) * w + @as(usize, @intFromFloat(x));
            try out.append(gpa, .{ .key = at << 16 | tri.part, .depth = vertex.d });
        }
    }
    std.mem.sort(Fragment, out.items, {}, struct {
        fn less(_: void, a: Fragment, b: Fragment) bool {
            return a.key < b.key;
        }
    }.less);
    return out.items;
}

pub fn islands(
    gpa: std.mem.Allocator,
    tris: []const Tri,
    pad: f32,
    h: usize,
    seen: Seen,
    frame: usize,
    problems: *std.ArrayList(Problem),
) !void {
    var part_count: usize = 0;
    for (tris) |tri| part_count = @max(part_count, @as(usize, tri.part) + 1);
    if (part_count == 0) return;
    const parent = try gpa.alloc(u16, part_count);
    defer gpa.free(parent);
    const free = try gpa.alloc(bool, part_count);
    defer gpa.free(free);
    for (parent, 0..) |*p, i| p.* = @intCast(i);
    for (tris) |tri| free[tri.part] = materials[tri.mat].free;

    const w = seen.w;
    const frags = try fragments(gpa, tris, pad, w, h);
    defer gpa.free(frags);
    var spans: std.ArrayList(Span) = .empty;
    defer spans.deinit(gpa);
    var i: usize = 0;
    while (i < frags.len) {
        const pixel = frags[i].key >> 16;
        spans.clearRetainingCapacity();
        while (i < frags.len and frags[i].key >> 16 == pixel) {
            const key = frags[i].key;
            const depth = frags[i].depth;
            var span: Span = .{ .part = @truncate(key), .low = depth, .high = depth };
            i += 1;
            while (i < frags.len and frags[i].key == key) : (i += 1) {
                span.low = @min(span.low, frags[i].depth);
                span.high = @max(span.high, frags[i].depth);
            }
            try spans.append(gpa, span);
        }
        if (spans.items.len < 2) continue;
        std.mem.sort(Span, spans.items, {}, struct {
            fn less(_: void, a: Span, b: Span) bool {
                return a.low < b.low;
            }
        }.less);
        var reach = spans.items[0].high;
        var holder = spans.items[0].part;
        for (spans.items[1..]) |span| {
            if (span.low <= reach + contact_depth) join(parent, span.part, holder);
            if (span.high > reach) {
                reach = span.high;
                holder = span.part;
            }
        }
    }

    for (seen.part, 0..) |part, at| {
        if (part == no_part or part >= part_count) continue;
        for ([_]usize{ at + 1, at + w }) |near| {
            if (near >= seen.part.len or (near == at + 1 and near % w == 0)) continue;
            const other = seen.part[near];
            if (other == no_part or other >= part_count or other == part) continue;
            if (@abs(seen.depth[near] - seen.depth[at]) <= contact_depth) join(parent, part, other);
        }
    }

    const count = try gpa.alloc(usize, part_count);
    defer gpa.free(count);
    const boxes = try gpa.alloc([4]usize, part_count);
    defer gpa.free(boxes);
    const all_free = try gpa.alloc(bool, part_count);
    defer gpa.free(all_free);
    @memset(count, 0);
    @memset(boxes, .{ w, h, 0, 0 });
    @memset(all_free, true);
    for (seen.part, 0..) |part, at| {
        if (part == no_part or part >= part_count) continue;
        const root = root_of(parent, part);
        const x = at % w;
        const y = at / w;
        count[root] += 1;
        all_free[root] = all_free[root] and free[part];
        const box = &boxes[root];
        box.* = .{ @min(box[0], x), @min(box[1], y), @max(box[2], x), @max(box[3], y) };
    }
    const main = std.mem.indexOfMax(usize, count);
    for (count, 0..) |px, root| {
        if (root == main or px == 0 or all_free[root]) continue;
        var members: std.ArrayList(u16) = .empty;
        for (0..part_count) |part| {
            if (root_of(parent, @intCast(part)) == root) try members.append(gpa, @intCast(part));
        }
        try problems.append(gpa, .{
            .kind = .island,
            .frame = frame,
            .box = boxes[root],
            .px = px,
            .parts = members.items,
        });
    }
}

pub fn botany(
    gpa: std.mem.Allocator,
    tris: []const Tri,
    pad: f32,
    h: usize,
    seen: Seen,
    frame: usize,
    problems: *std.ArrayList(Problem),
) !void {
    const w = seen.w;
    var part_count: usize = 0;
    for (tris) |tri| part_count = @max(part_count, @as(usize, tri.part) + 1);
    const class_of = try gpa.alloc(botany_lib.Class, part_count);
    defer gpa.free(class_of);
    @memset(class_of, .other);
    var wood_tris: std.ArrayList(Tri) = .empty;
    defer wood_tris.deinit(gpa);
    for (tris) |tri| {
        const material = materials[tri.mat];
        class_of[tri.part] = if (material.wood) .wood else if (material.clumps) .leaf else .other;
        if (material.wood) try wood_tris.append(gpa, tri);
    }
    if (wood_tris.items.len == 0) return;

    const classes = try gpa.alloc(botany_lib.Class, w * h);
    defer gpa.free(classes);
    for (classes, seen.part) |*class, part| {
        class.* = if (part == no_part or part >= part_count) .sky else class_of[part];
    }
    const hidden = try gpa.alloc(bool, w * h);
    defer gpa.free(hidden);
    @memset(hidden, false);
    const frags = try fragments(gpa, wood_tris.items, pad, w, h);
    defer gpa.free(frags);
    for (frags) |frag| {
        const at: usize = @intCast(frag.key >> 16);
        if (classes[at] != .wood) hidden[at] = true;
    }

    var found: std.ArrayList(botany_lib.Found) = .empty;
    defer found.deinit(gpa);
    const options: botany_lib.Options = .{ .max_stick = render_stick, .hidden_wood = hidden };
    try botany_lib.check(gpa, classes, w, h, options, &found);
    for (found.items) |problem| {
        const kind: Kind = switch (problem.kind) {
            .hole => .hole,
            .pole => .pole,
            .tip => .tip,
        };
        try problems.append(gpa, .{
            .kind = kind,
            .frame = frame,
            .box = problem.box,
            .px = problem.px,
            .parts = &.{},
        });
    }
}

pub fn seams(
    gpa: std.mem.Allocator,
    found: []SeamPixel,
    w: usize,
    frame: usize,
    problems: *std.ArrayList(Problem),
) !void {
    std.mem.sort(SeamPixel, found, {}, struct {
        fn less(_: void, a: SeamPixel, b: SeamPixel) bool {
            if (a.first != b.first) return a.first < b.first;
            if (a.second != b.second) return a.second < b.second;
            return a.at < b.at;
        }
    }.less);
    var left: std.AutoHashMapUnmanaged(u32, void) = .empty;
    defer left.deinit(gpa);
    var queue: std.ArrayList(u32) = .empty;
    defer queue.deinit(gpa);
    var start: usize = 0;
    while (start < found.len) {
        var end = start;
        while (end < found.len and found[end].first == found[start].first and
            found[end].second == found[start].second) end += 1;
        left.clearRetainingCapacity();
        for (found[start..end]) |pixel| try left.put(gpa, pixel.at, {});
        for (found[start..end]) |seed| {
            if (left.fetchRemove(seed.at) == null) continue;
            queue.clearRetainingCapacity();
            try queue.append(gpa, seed.at);
            var box: [4]usize = .{ seed.at % w, seed.at / w, seed.at % w, seed.at / w };
            var head: usize = 0;
            while (head < queue.items.len) : (head += 1) {
                const at = queue.items[head];
                const x = at % w;
                const y = at / w;
                box = .{ @min(box[0], x), @min(box[1], y), @max(box[2], x), @max(box[3], y) };
                for (0..3) |dy| for (0..3) |dx| {
                    if (x + dx < 1 or y + dy < 1) continue;
                    const near: u32 = @intCast((y + dy - 1) * w + x + dx - 1);
                    if (left.fetchRemove(near) != null) try queue.append(gpa, near);
                };
            }
            if (queue.items.len < min_seam) continue;
            const pair = try gpa.dupe(u16, &.{ seed.first, seed.second });
            try problems.append(gpa, .{
                .kind = .seam,
                .frame = frame,
                .box = box,
                .px = queue.items.len,
                .parts = pair,
            });
        }
        start = end;
    }
}

pub fn print(problems: []const Problem, parts: []const Part) void {
    for (problems) |problem| {
        std.debug.print("structure: {s} frame {d} at {d},{d} to {d},{d} ({d} px):", .{
            @tagName(problem.kind), problem.frame,  problem.box[0], problem.box[1],
            problem.box[2],         problem.box[3], problem.px,
        });
        const shown = @min(problem.parts.len, 8);
        for (problem.parts[0..shown]) |part| {
            if (part < parts.len) {
                std.debug.print(" {s}", .{parts[part].name});
            } else std.debug.print(" part{d}", .{part});
        }
        if (problem.parts.len > shown) std.debug.print(" +{d}", .{problem.parts.len - shown});
        std.debug.print("\n", .{});
    }
}
