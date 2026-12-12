//! renders posed triangles to px frames with the material ramps

const std = @import("std");
const materials = @import("materials.zig");
const Shot = @import("Shot.zig");
const structure = @import("structure.zig");
const crisp = @import("crisp.zig");

pub const ss = 4;
pub const none = 255;
const cover_share = 6;
const detail_share = 3;
const shade_swing = 0.5;
const min_area = 1e-6;
const enclosed = 6;
const hold = 0.2;
const line_depth = 2.0;
const ink_depth = 0.6;
const seam_depth = 0.15;
const weld_depth = 5.0;
// FIXME: 872 lines, 370 of them tests, and four of those test the material table ("house
// materials sit after...", kite and sorter, "added later leave the older output byte equal")
// and three the structure checks: move them beside materials.zig and structure.zig; dot,
// length and outline below are the vector helpers and px/grid_ops.zig outline again
const light = [3]f32{ -0.5, -0.6, 0.75 };

pub const Samples = struct {
    w: usize,
    h: usize,
    depth: []f32,
    mat: []u8,
    part: []u16,
    normal: [][3]f32,

    pub fn init(gpa: std.mem.Allocator, w: usize, h: usize) !Samples {
        const n = w * ss * h * ss;
        const s: Samples = .{
            .w = w * ss,
            .h = h * ss,
            .depth = try gpa.alloc(f32, n),
            .mat = try gpa.alloc(u8, n),
            .part = try gpa.alloc(u16, n),
            .normal = try gpa.alloc([3]f32, n),
        };
        @memset(s.depth, -std.math.inf(f32));
        @memset(s.mat, none);
        return s;
    }
};

fn dot(a: [3]f32, b: [3]f32) f32 {
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
}

fn length(v: [3]f32) f32 {
    return @sqrt(dot(v, v));
}

fn edge(from: Shot.Vertex, to: Shot.Vertex, x: f32, y: f32) f32 {
    return (to.x - from.x) * (y - from.y) - (to.y - from.y) * (x - from.x);
}

pub fn fill(samples: *Samples, tri: Shot.Tri) void {
    const verts = tri.v;
    const area = edge(verts[0], verts[1], verts[2].x, verts[2].y);
    if (@abs(area) < min_area) return;
    const fss: f32 = ss;
    const lo_x = @min(verts[0].x, @min(verts[1].x, verts[2].x)) * fss;
    const hi_x = @max(verts[0].x, @max(verts[1].x, verts[2].x)) * fss;
    const lo_y = @min(verts[0].y, @min(verts[1].y, verts[2].y)) * fss;
    const hi_y = @max(verts[0].y, @max(verts[1].y, verts[2].y)) * fss;
    const max_x: f32 = @floatFromInt(samples.w);
    const max_y: f32 = @floatFromInt(samples.h);
    const x0: usize = @intFromFloat(std.math.clamp(@floor(lo_x), 0, max_x));
    const x1: usize = @intFromFloat(std.math.clamp(@ceil(hi_x), 0, max_x));
    const y0: usize = @intFromFloat(std.math.clamp(@floor(lo_y), 0, max_y));
    const y1: usize = @intFromFloat(std.math.clamp(@ceil(hi_y), 0, max_y));
    for (y0..y1) |sy| for (x0..x1) |sx| {
        const cx = (@as(f32, @floatFromInt(sx)) + 0.5) / fss;
        const cy = (@as(f32, @floatFromInt(sy)) + 0.5) / fss;
        const w0 = edge(verts[1], verts[2], cx, cy) / area;
        const w1 = edge(verts[2], verts[0], cx, cy) / area;
        const w2 = 1 - w0 - w1;
        if (w0 < 0 or w1 < 0 or w2 < 0) continue;
        const depth = w0 * verts[0].d + w1 * verts[1].d + w2 * verts[2].d;
        const i = sy * samples.w + sx;
        if (depth <= samples.depth[i]) continue;
        samples.depth[i] = depth;
        samples.mat[i] = tri.mat;
        samples.part[i] = tri.part;
        for (0..3) |k| {
            samples.normal[i][k] = w0 * verts[0].n[k] + w1 * verts[1].n[k] + w2 * verts[2].n[k];
        }
    };
}

pub const Pixel = struct {
    mat: u8 = none,
    part: u16 = 0,
    depth: f32 = 0,
    level: f32 = 0,
    tint: u8 = none,
    sy: f32 = 0,
    n: [3]f32 = .{ 0, 0, 0 },
};

pub fn resolve(samples: *const Samples, x: usize, y: usize) Pixel {
    var count: [materials.table.len]u8 = @splat(0);
    for (0..ss) |j| for (0..ss) |i| {
        const sample_mat = samples.mat[(y * ss + j) * samples.w + x * ss + i];
        if (sample_mat != none) count[materials.renders_as[sample_mat]] += 1;
    };
    var pick: u8 = none;
    for (materials.table, 0..) |material, i| if (material.detail and count[i] >= detail_share) {
        pick = @intCast(i);
        break;
    };
    if (pick == none) {
        var total: u32 = 0;
        var best: u8 = 0;
        for (count, 0..) |votes, i| {
            total += votes;
            if (votes > best) {
                best = votes;
                pick = @intCast(i);
            }
        }
        if (total < cover_share) return .{};
    }
    var normal_sum: [3]f32 = .{ 0, 0, 0 };
    var out: Pixel = .{ .mat = pick, .depth = -std.math.inf(f32) };
    for (0..ss) |j| for (0..ss) |i| {
        const at = (y * ss + j) * samples.w + x * ss + i;
        const sample_mat = samples.mat[at];
        if (sample_mat == none or materials.renders_as[sample_mat] != pick) continue;
        if (sample_mat != pick) out.tint = sample_mat;
        for (0..3) |k| normal_sum[k] += samples.normal[at][k];
        if (samples.depth[at] > out.depth) {
            out.depth = samples.depth[at];
            out.part = samples.part[at];
            out.sy = (@as(f32, @floatFromInt(y * ss + j)) + 0.5) / ss;
        }
    };
    const normal_len = length(normal_sum);
    if (normal_len > 0) {
        for (&out.n, normal_sum) |*axis, sum| axis.* = sum / normal_len;
    }
    const light_len = length(light);
    const lit_sum = dot(normal_sum, light);
    const shade = if (normal_len > 0) lit_sum / (normal_len * light_len) else 0;
    out.level = std.math.clamp(materials.table[pick].base + shade * shade_swing, 0, 1);
    return out;
}

pub fn band(material: materials.Material, level: f32, prev: ?u8) u8 {
    const steps: f32 = @floatFromInt(material.ramp.len - 1);
    const position = level * steps;
    if (prev) |held| {
        if (@abs(position - @as(f32, @floatFromInt(held))) < 0.5 + hold) return held;
    }
    return @intFromFloat(@round(position));
}

pub const Texture = struct { mat: u8, w: usize, h: usize, step: []const i8 };

pub const Options = struct {
    flash: bool = false,
    lines: bool = true,
    pad: usize = 0,
    tex: []const Texture = &.{},
    relief: ?[]Relief = null,
    check: structure.Check = .fail,
    // null: the plain 1x render (every older output byte equal); set: crisp.zig's rules
    crisp: ?crisp.Crisp = null,
};

pub const Relief = struct { drawn: bool = false, lift: u8 = 0, normal: [3]f32 = .{ 0, 0, 1 } };
const max_lift = 127;
const relief_tilt = 0.5;

pub fn render(gpa: std.mem.Allocator, shot: Shot, options: Options) ![]u8 {
    if (options.crisp) |rules| return crisp.render(gpa, shot, options, rules);
    const w = shot.w + 2 * options.pad;
    const h = shot.h;
    const pad: f32 = @floatFromInt(options.pad);
    const frame_count = shot.tris.len;
    const out = try gpa.alloc(u8, w * frame_count * h);
    @memset(out, 0);
    var prev_mat = try gpa.alloc(u8, w * h);
    var prev_band = try gpa.alloc(u8, w * h);
    @memset(prev_mat, none);
    const pix = try gpa.alloc(Pixel, w * h);
    const color = try gpa.alloc(u8, w * h);
    const before = try gpa.alloc(u8, w * h);
    const spare = try gpa.alloc(u8, w * h);
    const visible = try gpa.alloc(u16, w * h);
    var problems: std.ArrayList(structure.Problem) = .empty;
    var seams: std.ArrayList(structure.SeamPixel) = .empty;
    const visible_depth = try gpa.alloc(f32, w * h);
    const lines: Lines = .{
        .gpa = gpa,
        .parts = shot.parts,
        .seams = if (options.check == .off) null else &seams,
    };
    for (shot.tris, 0..) |tris, frame| {
        var samples = try Samples.init(gpa, w, h);
        for (tris) |tri| {
            var moved = tri;
            for (&moved.v) |*vertex| vertex.x += pad;
            fill(&samples, moved);
        }
        for (0..h) |y| for (0..w) |x| {
            pix[y * w + x] = resolve(&samples, x, y);
        };
        for (pix, 0..) |pixel, i| {
            if (pixel.mat == none) {
                color[i] = 0;
                prev_mat[i] = none;
                continue;
            }
            const material = materials.table[pixel.mat];
            const keep: ?u8 = if (prev_mat[i] == pixel.mat) prev_band[i] else null;
            const step = band(material, pixel.level, keep);
            prev_mat[i] = pixel.mat;
            prev_band[i] = step;
            color[i] = material.ramp[step];
        }
        seams.clearRetainingCapacity();
        if (options.lines) try contour(pix, color, w, h, lines);
        merge_lone(pix, color, spare, w, h, null);
        for (options.tex) |tex| texture(pix, color, prev_band, h, tex);
        for (pix) |pixel| {
            if (pixel.tint == none) continue;
            @memcpy(before, color);
            recolor(pix, color, w, h);
            merge_lone(pix, color, spare, w, h, before);
            break;
        }
        if (options.flash) {
            for (color) |*cell| if (cell.* != 0) {
                cell.* = materials.snow;
            };
        }
        outline(color, pix, spare, w, h);
        if (options.check != .off) {
            for (pix, visible, visible_depth) |pixel, *part, *depth| {
                part.* = if (pixel.mat == none) structure.no_part else pixel.part;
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
        if (options.relief) |relief_out| {
            const ground = shot.ground orelse return error.NoGround;
            relief(pix, color, w, h, ground, relief_out[frame * w ..], w * frame_count);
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

fn relief(
    pix: []const Pixel,
    color: []const u8,
    w: usize,
    h: usize,
    ground: [3]f32,
    out: []Relief,
    stride: usize,
) void {
    const tilt = ground[2];
    const tilt_norm = @sqrt(1 + tilt * tilt);
    const near = [_][2]isize{ .{ 0, 1 }, .{ 0, -1 }, .{ -1, 0 }, .{ 1, 0 } };
    for (0..h) |y| for (0..w) |x| {
        const i = y * w + x;
        var pixel = pix[i];
        if (color[i] != 0 and pixel.mat == none) for (near) |offset| {
            const nx = @as(isize, @intCast(x)) + offset[0];
            const ny = @as(isize, @intCast(y)) + offset[1];
            if (nx < 0 or ny < 0 or nx >= w or ny >= h) continue;
            const neighbor = pix[@as(usize, @intCast(ny)) * w + @as(usize, @intCast(nx))];
            if (neighbor.mat == none) continue;
            pixel = neighbor;
            break;
        };
        if (color[i] == 0 or pixel.mat == none) {
            out[y * stride + x] = .{};
            continue;
        }
        const height = (ground[1] - pixel.sy + tilt * pixel.depth) / (1 + tilt * tilt);
        const normal = pixel.n;
        const tilted = [3]f32{
            normal[0] * relief_tilt,
            -(tilt * normal[1] + normal[2]) / tilt_norm * relief_tilt,
            (tilt * normal[2] - normal[1]) / tilt_norm,
        };
        const tilted_len = length(tilted);
        out[y * stride + x] = .{
            .drawn = true,
            .lift = @intFromFloat(std.math.clamp(@round(height), 0, max_lift)),
            .normal = .{ tilted[0] / tilted_len, tilted[1] / tilted_len, tilted[2] / tilted_len },
        };
    };
}

pub const Lines = struct {
    gpa: std.mem.Allocator,
    parts: []const Shot.Part,
    seams: ?*std.ArrayList(structure.SeamPixel),

    fn weld(lines: Lines, part: u16) u64 {
        return if (part < lines.parts.len) lines.parts[part].weld else 0;
    }
};

fn one_material(first: u8, second: u8) bool {
    const drawn_apart = materials.table[first].seam or materials.table[second].seam;
    if (drawn_apart or materials.table[first].clumps or
        materials.table[second].clumps) return false;
    if (materials.renders_as[first] == materials.renders_as[second]) return true;
    return std.mem.eql(
        u8,
        materials.table[first].ramp,
        materials.table[second].ramp,
    );
}

fn depth_on(pix: []const Pixel, w: usize, h: usize, x: isize, y: isize, part: u16) ?f32 {
    if (x < 0 or y < 0 or x >= w or y >= h) return null;
    const pixel = pix[@as(usize, @intCast(y)) * w + @as(usize, @intCast(x))];
    return if (pixel.mat != none and pixel.part == part) pixel.depth else null;
}

fn occludes(
    pix: []const Pixel,
    w: usize,
    h: usize,
    x: usize,
    y: usize,
    offset: [2]isize,
    apart: f32,
) bool {
    const far = pix[y * w + x];
    const fx: isize = @intCast(x);
    const fy: isize = @intCast(y);
    const near_at = (fy + offset[1]) * @as(isize, @intCast(w)) + fx + offset[0];
    const near = pix[@intCast(near_at)];
    const far_back = depth_on(pix, w, h, fx - offset[0], fy - offset[1], far.part) orelse far.depth;
    const near_on = depth_on(pix, w, h, fx + 2 * offset[0], fy + 2 * offset[1], near.part);
    const far_at_near = 2 * far.depth - far_back;
    const near_at_far = 2 * near.depth - (near_on orelse near.depth);
    return near.depth - far_at_near > apart and near_at_far - far.depth > apart;
}

pub fn contour(pix: []const Pixel, color: []u8, w: usize, h: usize, lines: Lines) !void {
    for (0..h) |y| for (0..w) |x| {
        const pixel = pix[y * w + x];
        if (pixel.mat == none or materials.table[pixel.mat].detail) continue;
        const near = [_][2]isize{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 } };
        if (at_edge(pix, w, h, x, y)) continue;
        for (near) |offset| {
            const nx = @as(isize, @intCast(x)) + offset[0];
            const ny = @as(isize, @intCast(y)) + offset[1];
            if (nx < 0 or ny < 0 or nx >= w or ny >= h) continue;
            const neighbor = pix[@as(usize, @intCast(ny)) * w + @as(usize, @intCast(nx))];
            if (neighbor.mat == none or neighbor.part == pixel.part) continue;
            const gap = neighbor.depth - pixel.depth;
            const apart = neighbor.mat != pixel.mat or materials.table[pixel.mat].seam;
            const other = apart and !materials.table[neighbor.mat].detail;
            const inked = other and gap > ink_depth and materials.is_inked(
                pixel.mat,
                neighbor.mat,
            );
            if (!inked and !((other and gap > seam_depth) or gap > line_depth)) continue;
            const welded = lines.weld(pixel.part) & lines.weld(neighbor.part) != 0;
            const kin = welded or one_material(pixel.mat, neighbor.mat);
            const needed: f32 = if (welded) weld_depth else line_depth;
            const meets = kin and !occludes(pix, w, h, x, y, offset, needed);
            if (welded and meets) continue;
            color[y * w + x] = if (inked) materials.ink else materials.table[pixel.mat].ramp[0];
            if (meets) if (lines.seams) |found| try found.append(lines.gpa, .{
                .at = @intCast(y * w + x),
                .first = @min(pixel.part, neighbor.part),
                .second = @max(pixel.part, neighbor.part),
            });
            break;
        }
    };
}

fn at_edge(pix: []const Pixel, w: usize, h: usize, x: usize, y: usize) bool {
    if (x == 0 or y == 0 or x + 1 == w or y + 1 == h) return true;
    const i = y * w + x;
    return pix[i - 1].mat == none or pix[i + 1].mat == none or pix[i - w].mat == none or
        pix[i + w].mat == none;
}

fn merge_lone(
    pix: []const Pixel,
    color: []u8,
    copy: []u8,
    w: usize,
    h: usize,
    before: ?[]const u8,
) void {
    @memcpy(copy, color);
    for (0..h) |y| for (0..w) |x| {
        const i = y * w + x;
        const pixel = pix[i];
        if (pixel.mat == none or materials.table[pixel.mat].detail) continue;
        var count: [16]u8 = @splat(0);
        var alone = true;
        var was_alone = true;
        for (0..3) |dy| for (0..3) |dx| {
            if (dx == 1 and dy == 1) continue;
            if (x + dx < 1 or y + dy < 1 or x + dx > w or y + dy > h) continue;
            const at = (y + dy - 1) * w + x + dx - 1;
            const neighbor_color = copy[at];
            if (neighbor_color == copy[i]) alone = false;
            if (neighbor_color != 0) count[neighbor_color] += 1;
            if (before) |b| was_alone = was_alone and b[at] != b[i];
        };
        if (!alone or (before != null and was_alone)) continue;
        const best = std.mem.indexOfMax(u8, &count);
        if (count[best] > 0) color[i] = @intCast(best);
    };
}

pub fn recolor(pix: []const Pixel, color: []u8, w: usize, h: usize) void {
    for (0..h) |y| for (0..w) |x| {
        const i = y * w + x;
        const pixel = pix[i];
        if (pixel.mat == none or (pixel.tint == none and
            materials.table[pixel.mat].detail)) continue;
        var tint: u8 = if (pixel.tint != none and shows(pixel.tint, color[i])) pixel.tint else none;
        var tinted_neighbors: u8 = 0;
        for (0..3) |dy| for (0..3) |dx| {
            if (dx == 1 and dy == 1) continue;
            if (x + dx < 1 or y + dy < 1 or x + dx > w or y + dy > h) continue;
            const neighbor_tint = pix[(y + dy - 1) * w + x + dx - 1].tint;
            if (neighbor_tint == none) continue;
            tinted_neighbors += 1;
            if (tint == none and shows(neighbor_tint, color[i])) tint = neighbor_tint;
        };
        if (tint == none or (pixel.tint == none and tinted_neighbors < enclosed)) continue;
        const shape = materials.table[materials.renders_as[tint]].ramp;
        color[i] = materials.table[tint].ramp[std.mem.indexOfScalar(u8, shape, color[i]).?];
    };
}

fn shows(tint: u8, color: u8) bool {
    return std.mem.indexOfScalar(
        u8,
        materials.table[materials.renders_as[tint]].ramp,
        color,
    ) != null;
}

fn texture(pix: []const Pixel, color: []u8, bands: []const u8, h: usize, tex: Texture) void {
    const w = pix.len / h;
    const material = materials.table[tex.mat];
    const top: isize = @intCast(material.ramp.len - 1);
    for (0..h) |y| for (0..w) |x| {
        const i = y * w + x;
        if (pix[i].mat != tex.mat or color[i] != material.ramp[bands[i]]) continue;
        const shifted = @as(isize, bands[i]) + tex.step[(y % tex.h) * tex.w + x % tex.w];
        color[i] = material.ramp[@intCast(std.math.clamp(shifted, 0, top))];
    };
}

pub fn outline(color: []u8, pix: []const Pixel, copy: []u8, w: usize, h: usize) void {
    for (copy, color, pix) |*dest, src, pixel| {
        dest.* = if (pixel.mat != none and materials.table[pixel.mat].bare) 0 else src;
    }
    for (0..h) |y| for (0..w) |x| {
        const i = y * w + x;
        if (color[i] != 0) continue;
        const touches = (x > 0 and copy[i - 1] != 0) or (x + 1 < w and copy[i + 1] != 0) or
            (y > 0 and copy[i - w] != 0) or (y + 1 < h and copy[i + w] != 0);
        if (touches) color[i] = materials.ink;
    };
}

pub fn square(part: u16, mat: u8, x0: f32, y0: f32, x1: f32, y1: f32, d: f32) [2]Shot.Tri {
    const n: [3]f32 = .{ 0, -1, 0 };
    const a: Shot.Vertex = .{ .x = x0, .y = y0, .d = d, .n = n };
    const b: Shot.Vertex = .{ .x = x1, .y = y0, .d = d, .n = n };
    const c: Shot.Vertex = .{ .x = x1, .y = y1, .d = d, .n = n };
    const e: Shot.Vertex = .{ .x = x0, .y = y1, .d = d, .n = n };
    return .{
        .{ .part = part, .mat = mat, .v = .{ a, b, c } },
        .{ .part = part, .mat = mat, .v = .{ a, c, e } },
    };
}

test "a square fills its pixels, gets an ink outline outside, nothing else" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const skin = materials.material_index("skin").?;
    var tris = square(0, skin, 2, 2, 6, 6, 0);
    var frames = [_][]Shot.Tri{&tris};
    var marks = [_][]Shot.Mark{&.{}};
    const shot: Shot = .{ .w = 8, .h = 8, .tris = &frames, .marks = &marks };
    const px = try render(gpa, shot, .{});
    for (0..8) |y| for (0..8) |x| {
        const inside = x >= 2 and x < 6 and y >= 2 and y < 6;
        const ring = !inside and x >= 1 and x < 7 and y >= 1 and y < 7 and
            !((x == 1 or x == 6) and (y == 1 or y == 6));
        const c = px[y * 8 + x];
        if (inside) try t.expect(
            std.mem.indexOfScalar(u8, materials.table[skin].ramp, c) != null,
        );
        if (ring) try t.expectEqual(@as(u8, materials.ink), c);
        if (!inside and !ring) try t.expectEqual(@as(u8, 0), c);
    };
}

test "a bare string grows no outline, the square under it keeps its own" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const skin = materials.material_index("skin").?;
    const string = materials.material_index("tripod_string").?;
    var tris: [4]Shot.Tri = undefined;
    tris[0..2].* = square(0, string, 3, 0, 4, 5, 0);
    tris[2..4].* = square(1, skin, 2, 5, 6, 7, 0);
    var frames = [_][]Shot.Tri{&tris};
    var marks = [_][]Shot.Mark{&.{}};
    const shot: Shot = .{ .w = 8, .h = 8, .tris = &frames, .marks = &marks };
    const px = try render(gpa, shot, .{});
    for (0..4) |y| {
        try t.expectEqual(@as(u8, materials.ink), px[y * 8 + 3]);
        try t.expectEqual(@as(u8, 0), px[y * 8 + 2]);
        try t.expectEqual(@as(u8, 0), px[y * 8 + 4]);
    }
    try t.expectEqual(@as(u8, materials.ink), px[4 * 8 + 2]);
    try t.expectEqual(@as(u8, materials.ink), px[5 * 8 + 1]);
}

test "a pupil shows with a quarter of a pixel, nearer parts win, flash is snow" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const skin = materials.material_index("skin").?;
    const pupil = materials.material_index("pupil").?;
    var tris: [6]Shot.Tri = undefined;
    tris[0..2].* = square(0, skin, 1, 1, 7, 7, 0);
    tris[2..4].* = square(1, pupil, 3, 3, 3.5, 3.5, 1);
    tris[4..6].* = square(2, skin, 5, 1, 7, 7, -1);
    var frames = [_][]Shot.Tri{&tris};
    var marks = [_][]Shot.Mark{&.{}};
    const shot: Shot = .{ .w = 8, .h = 8, .tris = &frames, .marks = &marks };
    const px = try render(gpa, shot, .{});
    try t.expectEqual(@as(u8, 1), px[3 * 8 + 3]);
    const flash = try render(gpa, shot, .{ .flash = true });
    try t.expectEqual(@as(u8, materials.snow), flash[4 * 8 + 4]);
    try t.expectEqual(@as(u8, materials.ink), flash[0 * 8 + 4]);
}

test "pad: a figure past the cell's edge stays whole and outlined, nothing else moves" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const skin = materials.material_index("skin").?;
    var tris = square(0, skin, -2, 2, 3, 6, 0);
    var frames = [_][]Shot.Tri{&tris};
    var marks = [_][]Shot.Mark{&.{}};
    const shot: Shot = .{ .w = 8, .h = 8, .tris = &frames, .marks = &marks };
    const cut = try render(gpa, shot, .{});
    const pad = 4;
    const whole = try render(gpa, shot, .{ .pad = pad });
    try t.expect(cut[3 * 8] != materials.ink and cut[3 * 8] != 0);
    try t.expectEqual(@as(u8, materials.ink), whole[3 * 16 + pad - 3]);
    for (0..8) |y| for (1..8) |x| {
        try t.expectEqual(cut[y * 8 + x], whole[y * 16 + pad + x]);
    };
}

test "house materials sit after the armor schemes; a texture steps only its material" {
    const t = std.testing;
    try t.expect(
        materials.material_index("thatch").? > materials.material_index("armor_orchid").?,
    );
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const stone = materials.material_index("stone").?;
    const skin = materials.material_index("skin").?;
    var tris: [4]Shot.Tri = undefined;
    tris[0..2].* = square(0, stone, 1, 1, 5, 7, 0);
    tris[2..4].* = square(1, skin, 5, 1, 9, 7, 0);
    var frames = [_][]Shot.Tri{&tris};
    var marks = [_][]Shot.Mark{&.{}};
    const shot: Shot = .{ .w = 10, .h = 8, .tris = &frames, .marks = &marks };
    const plain = try render(gpa, shot, .{});
    const step = [_]i8{ 1, -1 };
    const tex = [_]Texture{.{ .mat = stone, .w = 2, .h = 1, .step = &step }};
    const laid = try render(gpa, shot, .{ .tex = &tex });
    const ramp = materials.table[stone].ramp;
    const at = std.mem.indexOfScalar(u8, ramp, plain[3 * 10 + 2]).?;
    try t.expectEqual(ramp[at + 1], laid[3 * 10 + 2]);
    try t.expectEqual(ramp[at - 1], laid[3 * 10 + 3]);
    for (0..8) |y| for (5..10) |x| try t.expectEqual(plain[y * 10 + x], laid[y * 10 + x]);
}

test "relief: a front wall rises a px a row from its ground line and faces down" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const stone = materials.material_index("stone").?;
    const n: [3]f32 = .{ 0, -1, 0 };
    const v = [4]Shot.Vertex{
        .{ .x = 1, .y = 8, .d = 0, .n = n }, .{ .x = 5, .y = 8, .d = 0, .n = n },
        .{ .x = 5, .y = 2, .d = 6, .n = n }, .{ .x = 1, .y = 2, .d = 6, .n = n },
    };
    var tris = [_]Shot.Tri{
        .{ .part = 0, .mat = stone, .v = .{ v[0], v[1], v[2] } },
        .{ .part = 0, .mat = stone, .v = .{ v[0], v[2], v[3] } },
    };
    var frames = [_][]Shot.Tri{&tris};
    var marks = [_][]Shot.Mark{&.{}};
    const g: [3]f32 = .{ 0, 8, 1 };
    const shot: Shot = .{ .w = 6, .h = 8, .ground = g, .tris = &frames, .marks = &marks };
    const r = try gpa.alloc(Relief, 6 * 8);
    _ = try render(gpa, shot, .{ .relief = r });
    for (2..8) |y| try t.expectEqual(@as(u8, @intCast(8 - y)), r[y * 6 + 3].lift);
    try t.expect(r[4 * 6 + 3].normal[1] > 0.4 and r[4 * 6 + 3].normal[2] > 0.8);
    try t.expectEqual(r[2 * 6 + 3].lift, r[1 * 6 + 3].lift);
    try t.expectEqual(@as(u8, 0), r[0 * 6 + 3].lift);
}

test "a band holds from the previous frame near a step, moves past it" {
    const m: materials.Material = .{ .name = "x", .ramp = &.{ 1, 2, 3, 4 } };
    try std.testing.expectEqual(@as(u8, 1), band(m, 0.5, 1));
    try std.testing.expectEqual(@as(u8, 2), band(m, 0.5, null));
    try std.testing.expectEqual(@as(u8, 3), band(m, 0.95, 1));
}

test "the kite and sorter materials sit after the older ones and shade inside their ramps" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const names = [_][]const u8{
        "kite_canvas", "kite_strut",     "kite_ribbon", "reel_coil",
        "sorter_wood", "sorter_shutter", "sorter_hole", "sorter_lamp",
    };
    for (names) |n| {
        const m = materials.material_index(n).?;
        try t.expect(m > materials.material_index("armor_orchid").?);
        var tris = square(0, m, 1, 1, 7, 7, 0);
        for (&tris) |*tri| for (&tri.v, 0..) |*v, j| {
            v.n = .{ -0.9 + 0.6 * @as(f32, @floatFromInt(j)), -0.3, 0.4 };
        };
        var frames = [_][]Shot.Tri{&tris};
        var marks = [_][]Shot.Mark{&.{}};
        const shot: Shot = .{ .w = 8, .h = 8, .tris = &frames, .marks = &marks };
        const px = try render(arena.allocator(), shot, .{});
        for (px[2 * 8 + 2 .. 2 * 8 + 6]) |c| {
            try t.expect(std.mem.indexOfScalar(u8, materials.table[m].ramp, c) != null);
        }
    }
}

test "materials added later leave the older ones' output byte equal (base 19f2071)" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const names = [_][]const u8{
        "skin", "plate", "lamp",  "lamp_hot", "lamp_off", "joint",
        "rust", "shell", "metal", "pupil",    "moss",     "claw",
    };
    var tris: [names.len]Shot.Tri = undefined;
    for (names, &tris, 0..) |n, *tri, i| {
        const x: f32 = @floatFromInt(1 + (i % 6) * 3);
        const y: f32 = @floatFromInt(1 + (i / 6) * 4);
        const nz: f32 = @as(f32, @floatFromInt(i)) / 12.0;
        const a: Shot.Vertex = .{ .x = x, .y = y, .d = nz, .n = .{ -0.5 + nz, -0.6, 0.4 + nz } };
        const b: Shot.Vertex = .{ .x = x + 3.5, .y = y + 0.25, .d = nz, .n = .{ 0.3, -0.2, 0.9 } };
        const c: Shot.Vertex = .{ .x = x + 0.5, .y = y + 3.5, .d = nz, .n = .{ -0.9, 0.1, 0.2 } };
        tri.* = .{
            .part = @intCast(i),
            .mat = materials.material_index(n).?,
            .v = .{ a, b, c },
        };
    }
    var frames = [_][]Shot.Tri{&tris};
    var marks = [_][]Shot.Mark{&.{}};
    const shot: Shot = .{ .w = 22, .h = 10, .tris = &frames, .marks = &marks };
    const px = try render(arena.allocator(), shot, .{ .check = .off });
    const want = "0111111111111111111000" ++ "1777999fff999333bbb100" ++
        "1777999fff999333bbb100" ++ "1771791ff1991331bb1000" ++ "0111111111111111111000" ++
        "1755dddfff111888fff100" ++ "1775dddfff111888fff100" ++ "1551dd1ff1111881ff1000" ++
        "0110110110110110110000" ++ "0000000000000000000000";
    for (px, want) |p, w| try t.expectEqual(try std.fmt.charToDigit(w, 16), p);
}

fn arm_scene(gpa: std.mem.Allocator, plate: []const u8, joint: []const u8) ![]u8 {
    const names = [_][]const u8{ plate, "shell", joint, "moss", plate, "pupil", joint, plate };
    var frames: [2][]Shot.Tri = undefined;
    for (&frames, 0..) |*fr, f| {
        fr.* = try gpa.alloc(Shot.Tri, names.len * 2);
        const lean: f32 = @floatFromInt(f);
        for (names, 0..) |n, i| {
            const x: f32 = @floatFromInt(1 + i % 4 * 4);
            const y: f32 = @floatFromInt(1 + i / 4 * 5 + f);
            const d: f32 = @floatFromInt(i % 3);
            const k: f32 = @floatFromInt(i);
            const sq = square(
                @intCast(i),
                materials.material_index(n).?,
                x,
                y,
                x + 6,
                y + 6,
                d,
            );
            for (sq, fr.*[i * 2 ..][0..2]) |tri, *to| {
                to.* = tri;
                for (&to.v, 0..) |*v, j| {
                    const jf: f32 = @floatFromInt(j);
                    v.n = .{ -0.8 + 0.25 * k, -0.6 + 0.1 * jf, 0.3 + 0.1 * k * lean };
                }
            }
        }
    }
    var marks = [_][]Shot.Mark{ &.{}, &.{} };
    const shot: Shot = .{ .w = 24, .h = 16, .tris = &frames, .marks = &marks };
    return render(gpa, shot, .{});
}

test "a recolor renders its material's px and lines, its steps take the new ramp's colors" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const old = try arm_scene(arena.allocator(), "plate", "boots");
    const new = try arm_scene(arena.allocator(), "plate_violet", "joint_violet");
    var to: [16]u8 = undefined;
    for (&to, 0..) |*c, i| c.* = @intCast(i);
    to[5] = 10;
    to[7] = 12;
    to[9] = 15;
    var seen: [16]bool = @splat(false);
    for (old, new) |o, n| {
        try t.expectEqual(to[o], n);
        seen[o] = true;
    }
    for ([_]u8{ 2, 3, 5, 7, 9 }) |c| try t.expect(seen[c]);
}

test "px the recolored ones enclose or lend their color to go with them" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var px: [2][]u8 = undefined;
    const arms = [2][2][]const u8{ .{ "plate", "boots" }, .{ "plate_violet", "joint_violet" } };
    for (arms, &px) |arm, *out| {
        var tris: [6]Shot.Tri = undefined;
        tris[0..2].* = square(0, materials.material_index(arm[0]).?, 1, 1, 11, 9, 0);
        tris[2..4].* = square(1, materials.material_index("skin").?, 3, 3, 4, 5, 0.1);
        tris[4..6].* = square(2, materials.material_index(arm[1]).?, 7, 4, 8, 5, 0.1);
        var frames = [_][]Shot.Tri{&tris};
        var marks = [_][]Shot.Mark{&.{}};
        out.* = try render(gpa, .{ .w = 12, .h = 10, .tris = &frames, .marks = &marks }, .{});
    }
    for ([_]usize{ 3 * 12 + 3, 4 * 12 + 3, 4 * 12 + 7 }) |i| {
        try t.expectEqual(@as(u8, 7), px[0][i]);
        try t.expectEqual(@as(u8, 12), px[1][i]);
    }
}

fn slab(part: u16, mat: u8, x0: f32, x1: f32, near_left: f32, near_right: f32) [2]Shot.Tri {
    const n: [3]f32 = .{ 0, -1, 0 };
    const a: Shot.Vertex = .{ .x = x0, .y = 1, .d = near_left, .n = n };
    const b: Shot.Vertex = .{ .x = x1, .y = 1, .d = near_right, .n = n };
    const c: Shot.Vertex = .{ .x = x1, .y = 9, .d = near_right, .n = n };
    const e: Shot.Vertex = .{ .x = x0, .y = 9, .d = near_left, .n = n };
    return .{
        .{ .part = part, .mat = mat, .v = .{ a, b, c } },
        .{ .part = part, .mat = mat, .v = .{ a, c, e } },
    };
}

test "structure: a detached part is an island naming its part, unless it is a free effect" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const parts = [_]Shot.Part{ .{ .name = "body" }, .{ .name = "ball" } };
    for ([_][]const u8{ "skin", "puff" }) |ball| {
        var tris: [4]Shot.Tri = undefined;
        tris[0..2].* = square(0, materials.material_index("skin").?, 1, 1, 8, 9, 0);
        tris[2..4].* = square(1, materials.material_index(ball).?, 11, 3, 14, 6, 0);
        var frames = [_][]Shot.Tri{&tris};
        var marks = [_][]Shot.Mark{&.{}};
        const shot: Shot = .{ .w = 16, .h = 10, .tris = &frames, .marks = &marks, .parts = &parts };
        var problems: std.ArrayList(structure.Problem) = .empty;
        _ = try render(gpa, shot, .{ .check = .{ .into = &problems } });
        if (std.mem.eql(u8, ball, "puff")) {
            try t.expectEqual(@as(usize, 0), problems.items.len);
            continue;
        }
        try t.expectEqual(@as(usize, 1), problems.items.len);
        const island = problems.items[0];
        try t.expectEqual(structure.Kind.island, island.kind);
        try t.expectEqual([4]usize{ 11, 3, 13, 5 }, island.box);
        try t.expectEqualSlices(u16, &.{1}, island.parts);
        try t.expectError(error.Structure, render(gpa, shot, .{}));
    }
}

test "structure: two parts of one material crossing draw a seam; welded they grow together" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const bark = materials.material_index("bark").?;
    const loose = [_]Shot.Part{ .{ .name = "trunk" }, .{ .name = "bough" } };
    const welded = [_]Shot.Part{ .{ .name = "trunk", .weld = 1 }, .{ .name = "bough", .weld = 1 } };
    const ramp_dark = materials.table[bark].ramp[0];
    for ([_][]const Shot.Part{ &loose, &welded }) |parts| {
        var tris: [4]Shot.Tri = undefined;
        tris[0..2].* = slab(0, bark, 1, 11, -15, 15);
        tris[2..4].* = square(1, bark, 1, 1, 11, 9, 0);
        var frames = [_][]Shot.Tri{&tris};
        var marks = [_][]Shot.Mark{&.{}};
        const shot: Shot = .{ .w = 12, .h = 10, .tris = &frames, .marks = &marks, .parts = parts };
        var problems: std.ArrayList(structure.Problem) = .empty;
        const px = try render(gpa, shot, .{ .check = .{ .into = &problems } });
        var dark_at_join: usize = 0;
        for (2..8) |y| for (5..7) |x| {
            if (px[y * 12 + x] == ramp_dark) dark_at_join += 1;
        };
        if (parts[0].weld == 0) {
            try t.expect(dark_at_join >= 3);
            try t.expectEqual(@as(usize, 1), problems.items.len);
            try t.expectEqual(structure.Kind.seam, problems.items[0].kind);
            try t.expectEqualSlices(u16, &.{ 0, 1 }, problems.items[0].parts);
        } else {
            try t.expectEqual(@as(usize, 0), dark_at_join);
            try t.expectEqual(@as(usize, 0), problems.items.len);
        }
    }
}

test "structure: a welded part in front of another keeps its line, it is a real occlusion" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const bark = materials.material_index("bark").?;
    const welded = [_]Shot.Part{ .{ .name = "trunk", .weld = 1 }, .{ .name = "bough", .weld = 1 } };
    var tris: [4]Shot.Tri = undefined;
    tris[0..2].* = square(0, bark, 1, 1, 11, 9, 0);
    tris[2..4].* = slab(1, bark, 4, 8, -1, 12);
    var frames = [_][]Shot.Tri{&tris};
    var marks = [_][]Shot.Mark{&.{}};
    const shot: Shot = .{ .w = 12, .h = 10, .tris = &frames, .marks = &marks, .parts = &welded };
    var problems: std.ArrayList(structure.Problem) = .empty;
    const px = try render(gpa, shot, .{ .check = .{ .into = &problems } });
    const dark = materials.table[bark].ramp[0];
    for (2..8) |y| {
        try t.expectEqual(dark, px[y * 12 + 8]);
        try t.expect(px[y * 12 + 4] != dark);
    }
    try t.expectEqual(@as(usize, 0), problems.items.len);
}

test {
    _ = crisp;
}
