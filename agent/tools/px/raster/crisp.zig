//! crisp downscale: a shot rendered at a higher factor and reduced to pixel art by rule
// FIXME: 528 lines no command reaches: nothing sets render Options.crisp outside this file's
// tests and no kb or playbook names it (the leopard round 9 try): drop it, or wire it to a
// command and say where; merge_orphans and count_orphans are the orphan check again

// why: a 3d render shrunk to ~33 px broke into loose ink px (coat spots, eye and muzzle
// fragments, wedges at necks); these rules make the 1x result pixel art (leopard round 9)

const std = @import("std");
const raster_render = @import("render.zig");
const materials = @import("materials.zig");
const structure = @import("structure.zig");
const Shot = @import("Shot.zig");

pub const Crisp = struct {
    // render at factor x, one 1x px per factor x factor block (majority, half covered)
    factor: u8 = 3,
    // at most this many tones per material (dark, mid, light), the ramp's own colors
    tones: u8 = 3,
    // materials drawn only as placed clusters (spots, eyes); empty: the detail materials
    marks: []const u8 = &.{},
    // a mark's cluster size in px from its area, clamped; a mark under drop_area is dropped
    mark_min: u8 = 2,
    mark_max: u8 = 6,
    drop_area: f32 = 0.3,
    // a px none of whose 8 neighbours shares its color takes the neighbours' majority
    orphans: bool = true,
};

fn is_mark(rules: Crisp, mat: u8) bool {
    if (mat == raster_render.none) return false;
    if (rules.marks.len == 0) return materials.table[mat].detail;
    for (rules.marks) |m| if (materials.renders_as[m] == mat) return true;
    return false;
}

pub fn render(
    gpa: std.mem.Allocator,
    shot: Shot,
    options: raster_render.Options,
    rules: Crisp,
) ![]u8 {
    if (options.relief != null or options.tex.len > 0) return error.CrispOptions;
    if (rules.factor == 0 or rules.tones == 0) return error.CrispOptions;
    const k: usize = rules.factor;
    const w = shot.w + 2 * options.pad;
    const h = shot.h;
    const pad: f32 = @floatFromInt(options.pad);
    const fk: f32 = @floatFromInt(k);
    const frame_count = shot.tris.len;
    const out = try gpa.alloc(u8, w * frame_count * h);
    @memset(out, 0);
    const prev_mat = try gpa.alloc(u8, w * h);
    const prev_band = try gpa.alloc(u8, w * h);
    @memset(prev_mat, raster_render.none);
    const big = try gpa.alloc(raster_render.Pixel, w * k * h * k);
    const pix = try gpa.alloc(raster_render.Pixel, w * h);
    const color = try gpa.alloc(u8, w * h);
    const spare = try gpa.alloc(u8, w * h);
    const visible = try gpa.alloc(u16, w * h);
    const visible_depth = try gpa.alloc(f32, w * h);
    var problems: std.ArrayList(structure.Problem) = .empty;
    var seams: std.ArrayList(structure.SeamPixel) = .empty;
    const lines: raster_render.Lines = .{
        .gpa = gpa,
        .parts = shot.parts,
        .seams = if (options.check == .off) null else &seams,
    };
    for (shot.tris, 0..) |tris, frame| {
        var samples = try raster_render.Samples.init(gpa, w * k, h * k);
        defer free_samples(gpa, samples);
        for (tris) |tri| {
            var moved = tri;
            for (&moved.v) |*vertex| {
                vertex.x = (vertex.x + pad) * fk;
                vertex.y *= fk;
            }
            raster_render.fill(&samples, moved);
        }
        for (0..h * k) |y| for (0..w * k) |x| {
            big[y * w * k + x] = raster_render.resolve(&samples, x, y);
        };
        downscale(big, pix, w, h, k, rules);
        try place_marks(gpa, big, pix, w, h, k, rules);
        for (pix, 0..) |pixel, i| {
            if (pixel.mat == raster_render.none) {
                color[i] = 0;
                prev_mat[i] = raster_render.none;
                continue;
            }
            const material = materials.table[pixel.mat];
            const keep: ?u8 = if (prev_mat[i] == pixel.mat) prev_band[i] else null;
            const step = raster_render.band(material, pixel.level, keep);
            prev_mat[i] = pixel.mat;
            prev_band[i] = step;
            color[i] = tone(material.ramp, step, rules.tones);
        }
        seams.clearRetainingCapacity();
        if (options.lines) try raster_render.contour(pix, color, w, h, lines);
        for (pix) |pixel| if (pixel.tint != raster_render.none) {
            raster_render.recolor(pix, color, w, h);
            break;
        };
        if (rules.orphans) merge_orphans(color, spare, w, h);
        if (options.flash) {
            for (color) |*cell| if (cell.* != 0) {
                cell.* = materials.snow;
            };
        }
        raster_render.outline(color, pix, spare, w, h);
        if (options.check != .off) {
            for (pix, visible, visible_depth) |pixel, *part, *depth| {
                part.* = if (pixel.mat == raster_render.none) structure.no_part else pixel.part;
                depth.* = pixel.depth;
            }
            const seen: structure.Seen = .{ .part = visible, .depth = visible_depth, .w = w };
            try structure.islands(gpa, tris, pad, h, seen, frame, &problems);
            try structure.seams(gpa, seams.items, w, frame, &problems);
            try structure.botany(gpa, tris, pad, h, seen, frame, &problems);
        }
        for (0..h) |y| {
            @memcpy(out[y * w * frame_count + frame * w ..][0..w], color[y * w ..][0..w]);
        }
    }
    switch (options.check) {
        .off => {},
        .into => |list| try list.appendSlice(gpa, problems.items),
        .fail => if (problems.items.len > 0) {
            structure.print(problems.items, shot.parts);
            return error.Structure;
        },
    }
    return out;
}

fn free_samples(gpa: std.mem.Allocator, samples: raster_render.Samples) void {
    gpa.free(samples.depth);
    gpa.free(samples.mat);
    gpa.free(samples.part);
    gpa.free(samples.normal);
}

// the ramp's distinct colors (dark to light) cut to `tones` evenly spaced ones
pub fn tone(ramp: []const u8, step: u8, tones: u8) u8 {
    var distinct: [16]u8 = undefined;
    var n: usize = 0;
    var at: usize = 0;
    for (ramp, 0..) |c, i| {
        if (n == 0 or distinct[n - 1] != c) {
            distinct[n] = c;
            n += 1;
        }
        if (i == step) at = n - 1;
    }
    if (n <= tones) return ramp[step];
    const top: f32 = @floatFromInt(n - 1);
    const levels: f32 = @floatFromInt(tones - 1);
    if (tones == 1) return distinct[n / 2];
    const q = @round(@as(f32, @floatFromInt(at)) * levels / top);
    return distinct[@intFromFloat(@round(q * top / levels))];
}

// one 1x px per block: drawn when half its cells are covered, the most cells' material
// (marks left out unless nothing else is there), shade and normal averaged over it
pub fn downscale(
    big: []const raster_render.Pixel,
    pix: []raster_render.Pixel,
    w: usize,
    h: usize,
    k: usize,
    rules: Crisp,
) void {
    const bw = w * k;
    var count: [materials.table.len]u16 = undefined;
    for (0..h) |y| for (0..w) |x| {
        @memset(&count, 0);
        var covered: usize = 0;
        var body: usize = 0;
        for (0..k) |j| for (0..k) |i| {
            const cell = big[(y * k + j) * bw + x * k + i];
            if (cell.mat == raster_render.none) continue;
            covered += 1;
            if (is_mark(rules, cell.mat)) continue;
            body += 1;
            count[cell.mat] += 1;
        };
        if (covered * 2 < k * k) {
            pix[y * w + x] = .{};
            continue;
        }
        if (body == 0) for (0..k) |j| for (0..k) |i| {
            const cell = big[(y * k + j) * bw + x * k + i];
            if (cell.mat != raster_render.none) count[cell.mat] += 1;
        };
        const pick: u8 = @intCast(std.mem.indexOfMax(u16, &count));
        var out: raster_render.Pixel = .{ .mat = pick, .depth = -std.math.inf(f32) };
        var level: f32 = 0;
        var normal: [3]f32 = .{ 0, 0, 0 };
        var tints: [materials.table.len]u8 = @splat(0);
        var tinted: u8 = 0;
        for (0..k) |j| for (0..k) |i| {
            const cell = big[(y * k + j) * bw + x * k + i];
            if (cell.mat != pick) continue;
            level += cell.level;
            for (&normal, cell.n) |*a, b| a.* += b;
            if (cell.tint != raster_render.none) {
                tints[cell.tint] += 1;
                tinted += 1;
            }
            if (cell.depth > out.depth) {
                out.depth = cell.depth;
                out.part = cell.part;
                out.sy = cell.sy / @as(f32, @floatFromInt(k));
            }
        };
        const votes: f32 = @floatFromInt(count[pick]);
        out.level = level / votes;
        const len = @sqrt(normal[0] * normal[0] + normal[1] * normal[1] + normal[2] * normal[2]);
        if (len > 0) for (&out.n, normal) |*a, b| {
            a.* = b / len;
        };
        if (tinted * 2 >= count[pick]) out.tint = @intCast(std.mem.indexOfMax(u8, &tints));
        pix[y * w + x] = out;
    };
}

const Mark = struct {
    mat: u8,
    part: u16 = 0,
    depth: f32 = -std.math.inf(f32),
    level: f32 = 0,
    area: usize = 0,
    sx: f32 = 0,
    sy: f32 = 0,
};

// every connected run of a mark material at the high factor becomes one cluster of whole
// px at 1x: its size from its area, grown from the px it covers most (never aliasing)
pub fn place_marks(
    gpa: std.mem.Allocator,
    big: []const raster_render.Pixel,
    pix: []raster_render.Pixel,
    w: usize,
    h: usize,
    k: usize,
    rules: Crisp,
) !void {
    const bw = w * k;
    const bh = h * k;
    const seen = try gpa.alloc(bool, bw * bh);
    defer gpa.free(seen);
    @memset(seen, false);
    var stack: std.ArrayList(usize) = .empty;
    defer stack.deinit(gpa);
    var cover: std.AutoArrayHashMapUnmanaged(usize, u32) = .empty;
    defer cover.deinit(gpa);
    var order: [materials.table.len]u8 = undefined;
    var n_order: usize = 0;
    if (rules.marks.len == 0) {
        for (materials.table, 0..) |m, i| if (m.detail) {
            order[n_order] = @intCast(i);
            n_order += 1;
        };
    } else for (rules.marks) |m| {
        order[n_order] = materials.renders_as[m];
        n_order += 1;
    }
    const kk: f32 = @floatFromInt(k * k);
    for (order[0..n_order]) |mat| for (0..bh * bw) |start| {
        if (seen[start] or big[start].mat != mat) continue;
        var mark: Mark = .{ .mat = mat };
        cover.clearRetainingCapacity();
        stack.clearRetainingCapacity();
        try stack.append(gpa, start);
        seen[start] = true;
        while (stack.pop()) |at| {
            const cell = big[at];
            const x = at % bw;
            const y = at / bw;
            mark.area += 1;
            mark.sx += @floatFromInt(x);
            mark.sy += @floatFromInt(y);
            mark.level += cell.level;
            if (cell.depth > mark.depth) {
                mark.depth = cell.depth;
                mark.part = cell.part;
            }
            const slot = try cover.getOrPut(gpa, (y / k) * w + x / k);
            if (!slot.found_existing) slot.value_ptr.* = 0;
            slot.value_ptr.* += 1;
            for (0..3) |dy| for (0..3) |dx| {
                if (x + dx < 1 or y + dy < 1 or x + dx > bw or y + dy > bh) continue;
                const next = (y + dy - 1) * bw + x + dx - 1;
                if (seen[next] or big[next].mat != mat) continue;
                seen[next] = true;
                try stack.append(gpa, next);
            };
        }
        const area: f32 = @floatFromInt(mark.area);
        const px_area = area / kk;
        if (px_area < rules.drop_area) continue;
        const fk: f32 = @floatFromInt(k);
        const cx = (mark.sx / area + 0.5) / fk;
        const cy = (mark.sy / area + 0.5) / fk;
        const size = std.math.clamp(@round(px_area), @as(f32, @floatFromInt(rules.mark_min)), @as(
            f32,
            @floatFromInt(rules.mark_max),
        ));
        try grow(gpa, pix, w, h, &cover, cx, cy, @intFromFloat(size), .{
            .mat = mat,
            .part = mark.part,
            .depth = mark.depth,
            .level = mark.level / area,
        });
    };
}

fn grow(
    gpa: std.mem.Allocator,
    pix: []raster_render.Pixel,
    w: usize,
    h: usize,
    cover: *std.AutoArrayHashMapUnmanaged(usize, u32),
    cx: f32,
    cy: f32,
    size: usize,
    stamp: raster_render.Pixel,
) !void {
    var set: std.ArrayList(usize) = .empty;
    defer set.deinit(gpa);
    var best: ?usize = null;
    var best_score: f32 = -1;
    for (cover.keys(), cover.values()) |at, n| {
        const s = score(at, w, n, cx, cy);
        if (s > best_score) {
            best_score = s;
            best = at;
        }
    }
    try set.append(gpa, best orelse return);
    while (set.items.len < size) {
        var pick: ?usize = null;
        var pick_score: f32 = -1;
        for (set.items) |at| {
            const x = at % w;
            const y = at / w;
            const near = [_][2]isize{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 } };
            for (near) |o| {
                const nx = @as(isize, @intCast(x)) + o[0];
                const ny = @as(isize, @intCast(y)) + o[1];
                if (nx < 0 or ny < 0 or nx >= w or ny >= h) continue;
                const next: usize = @intCast(ny * @as(isize, @intCast(w)) + nx);
                if (std.mem.indexOfScalar(usize, set.items, next) != null) continue;
                const n = cover.get(next) orelse 0;
                if (n == 0 and pix[next].mat == raster_render.none) continue;
                const s = score(next, w, n, cx, cy);
                if (s > pick_score) {
                    pick_score = s;
                    pick = next;
                }
            }
        }
        try set.append(gpa, pick orelse break);
    }
    for (set.items) |at| {
        const under = pix[at];
        pix[at] = stamp;
        pix[at].sy = under.sy;
        pix[at].n = under.n;
        if (under.mat != raster_render.none) pix[at].depth = @max(stamp.depth, under.depth);
    }
}

// cells covered first, then nearness to the mark's center
fn score(at: usize, w: usize, n: u32, cx: f32, cy: f32) f32 {
    const dx = @as(f32, @floatFromInt(at % w)) + 0.5 - cx;
    const dy = @as(f32, @floatFromInt(at / w)) + 0.5 - cy;
    return @as(f32, @floatFromInt(n)) * 4 + 1 / (1 + dx * dx + dy * dy);
}

// orphan px: none of its 8 neighbours has its color; it takes the drawn neighbours'
// majority (alone in the open, it is cleared); repeated until none is left
pub fn merge_orphans(color: []u8, copy: []u8, w: usize, h: usize) void {
    for (0..8) |_| {
        @memcpy(copy, color);
        var changed = false;
        for (0..h) |y| for (0..w) |x| {
            const i = y * w + x;
            if (copy[i] == 0) continue;
            var count: [16]u8 = @splat(0);
            var alone = true;
            for (0..3) |dy| for (0..3) |dx| {
                if (dx == 1 and dy == 1) continue;
                if (x + dx < 1 or y + dy < 1 or x + dx > w or y + dy > h) continue;
                const c = copy[(y + dy - 1) * w + x + dx - 1];
                if (c == copy[i]) alone = false;
                if (c != 0) count[c] += 1;
            };
            if (!alone) continue;
            color[i] = @intCast(std.mem.indexOfMax(u8, &count));
            if (count[color[i]] == 0) color[i] = 0;
            changed = true;
        };
        if (!changed) return;
    }
}

pub fn count_orphans(color: []const u8, w: usize, h: usize) usize {
    var n: usize = 0;
    for (0..h) |y| for (0..w) |x| {
        const i = y * w + x;
        if (color[i] == 0) continue;
        var alone = true;
        for (0..3) |dy| for (0..3) |dx| {
            if (dx == 1 and dy == 1) continue;
            if (x + dx < 1 or y + dy < 1 or x + dx > w or y + dy > h) continue;
            if (color[(y + dy - 1) * w + x + dx - 1] == color[i]) alone = false;
        };
        if (alone) n += 1;
    };
    return n;
}

test "tones: a ramp of 4 colors cuts to dark, mid, light; 3 or fewer stay as they are" {
    const t = std.testing;
    const hair = [_]u8{ 1, 2, 5, 7 };
    var seen: [16]bool = @splat(false);
    for (0..4) |s| seen[tone(&hair, @intCast(s), 3)] = true;
    var n: usize = 0;
    for (seen) |b| n += @intFromBool(b);
    try t.expectEqual(@as(usize, 3), n);
    try t.expectEqual(@as(u8, 1), tone(&hair, 0, 3));
    try t.expectEqual(@as(u8, 7), tone(&hair, 3, 3));
    const brass = [_]u8{ 5, 7, 9, 9 };
    for (0..4) |s| try t.expectEqual(brass[s], tone(&brass, @intCast(s), 3));
}

test "downscale: a block is drawn at half cover, by its most cells; marks do not vote" {
    const t = std.testing;
    const skin = materials.material_index("skin").?;
    const pupil = materials.material_index("pupil").?;
    var big: [4 * 2]raster_render.Pixel = @splat(.{});
    // block 0: 2 skin, 2 pupil -> skin; block 1: 1 skin -> clear
    big[0] = .{ .mat = skin, .level = 0.2 };
    big[1] = .{ .mat = pupil };
    big[4] = .{ .mat = pupil };
    big[5] = .{ .mat = skin, .level = 0.6 };
    big[2] = .{ .mat = skin };
    var pix: [2]raster_render.Pixel = undefined;
    downscale(&big, &pix, 2, 1, 2, .{});
    try t.expectEqual(skin, pix[0].mat);
    try t.expectApproxEqAbs(@as(f32, 0.4), pix[0].level, 1e-5);
    try t.expectEqual(@as(u8, raster_render.none), pix[1].mat);
}

test "marks: a run becomes one cluster of whole px; a sliver under drop_area is dropped" {
    const t = std.testing;
    const gpa = t.allocator;
    const skin = materials.material_index("skin").?;
    const pupil = materials.material_index("pupil").?;
    const k = 4;
    const w = 6;
    const h = 6;
    var big: [w * k * h * k]raster_render.Pixel = @splat(.{ .mat = skin });
    // a spot of 10 cells (0.6 px) across 4 px corners, and a lone cell far off (0.06 px)
    const spot = [_][2]usize{
        .{ 7, 7 }, .{ 8, 7 }, .{ 7, 8 }, .{ 8, 8 }, .{ 9, 8 },
        .{ 6, 8 }, .{ 7, 9 }, .{ 8, 9 }, .{ 7, 6 }, .{ 8, 6 },
    };
    for (spot) |c|
        big[c[1] * w * k + c[0]] = .{ .mat = pupil };
    big[20 * w * k + 20] = .{ .mat = pupil };
    var pix: [w * h]raster_render.Pixel = undefined;
    downscale(&big, &pix, w, h, k, .{});
    for (pix) |p| try t.expectEqual(skin, p.mat);
    try place_marks(gpa, &big, &pix, w, h, k, .{});
    var placed: usize = 0;
    for (pix, 0..) |p, i| if (p.mat == pupil) {
        placed += 1;
        try t.expect(i / w < 3 and i % w < 3);
    };
    try t.expectEqual(@as(usize, 2), placed);
}

test "orphans: a lone px takes its neighbours' majority, alone in the open it clears" {
    const t = std.testing;
    var color = [_]u8{
        0, 0, 0, 0, 0, 0,
        0, 5, 5, 5, 0, 0,
        0, 5, 1, 7, 0, 0,
        0, 5, 5, 7, 0, 0,
        0, 0, 0, 0, 0, 9,
    };
    var copy: [30]u8 = undefined;
    try t.expectEqual(@as(usize, 2), count_orphans(&color, 6, 5));
    merge_orphans(&color, &copy, 6, 5);
    try t.expectEqual(@as(u8, 5), color[14]);
    try t.expectEqual(@as(u8, 7), color[15]);
    try t.expectEqual(@as(u8, 0), color[29]);
    try t.expectEqual(@as(usize, 0), count_orphans(&color, 6, 5));
}

test "crisp render: a square keeps a closed one px outline, a spot on it is a cluster" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const skin = materials.material_index("skin").?;
    const pupil = materials.material_index("pupil").?;
    var tris: [4]Shot.Tri = undefined;
    tris[0..2].* = raster_render.square(0, skin, 2, 2, 10, 10, 0);
    tris[2..4].* = raster_render.square(1, pupil, 5.1, 5.2, 5.9, 5.9, 0.05);
    var frames = [_][]Shot.Tri{&tris};
    var marks = [_][]Shot.Mark{&.{}};
    const shot: Shot = .{ .w = 12, .h = 12, .tris = &frames, .marks = &marks };
    const px = try raster_render.render(gpa, shot, .{ .crisp = .{}, .check = .off });
    var spot: usize = 0;
    for (0..12) |y| for (0..12) |x| {
        const inside = x >= 2 and x < 10 and y >= 2 and y < 10;
        const ring = !inside and x >= 1 and x < 11 and y >= 1 and y < 11 and
            !((x == 1 or x == 10) and (y == 1 or y == 10));
        const c = px[y * 12 + x];
        if (ring) try t.expectEqual(@as(u8, materials.ink), c);
        if (!inside and !ring) try t.expectEqual(@as(u8, 0), c);
        if (inside and c == materials.table[pupil].ramp[0]) spot += 1;
    };
    try t.expectEqual(@as(usize, 2), spot);
    try t.expectEqual(@as(usize, 0), count_orphans(px, 12, 12));
}
