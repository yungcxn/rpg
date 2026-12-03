// raster: sprite frames from posed triangles (agent/blender/export.py writes them). each
// frame renders at `ss` x `ss` samples per art pixel with a depth buffer, then every pixel
// takes the material most of its samples show (detail materials like pupils win with
// fewer), its averaged normal shades it from the material's ramp (the user's colors, light
// from the upper left front), the shade band holds from the previous frame unless the
// light really moved (against flickering pixels), parts in front of others get a dark
// line on the part behind, a 4-neighbour ink outline wraps the figure outside, orphan
// pixels join their neighbours. `flash` paints the figure snow inside its outline (hit flash).
const std = @import("std");

pub const ss = 4;
const ink = 1;
const snow = 15;
const none = 255;
// share of a pixel's samples a material needs to show (detail materials: `detail_share`)
const cover_share = 6;
const detail_share = 3;
// a band only changes from the previous frame past this much of a step beyond the middle
const hold = 0.2;
// depth gaps (art px) that draw a line on the farther of two neighbours: ink between the
// big masses (`inked` pairs: head against body, cape against tunic, as in the user's art),
// else the farther material's darkest step
const line_depth = 2.0;
const ink_depth = 0.6;
const seam_depth = 0.15;
const inked = [_][2][]const u8{
    .{ "skin", "cape" },  .{ "skin", "tunic" }, .{ "hair", "cape" },     .{ "hair", "tunic" },
    .{ "cape", "tunic" }, .{ "cape", "strap" }, .{ "cape", "trousers" }, .{ "tunic", "boots" },
    .{ "plate", "cape" }, .{ "plate", "skin" }, .{ "plate", "tunic" },   .{ "plate", "trousers" },
};

fn is_inked(a: u8, b: u8) bool {
    const x = materials[a].name;
    const y = materials[b].name;
    for (inked) |pr| {
        const fwd = std.mem.eql(u8, pr[0], x) and std.mem.eql(u8, pr[1], y);
        const back = std.mem.eql(u8, pr[0], y) and std.mem.eql(u8, pr[1], x);
        if (fwd or back) return true;
    }
    return false;
}
// light from the upper left, toward the viewer (x right, y away, z up)
const light = [3]f32{ -0.5, -0.6, 0.75 };

pub const Material = struct {
    name: []const u8,
    // palette indices dark to light
    ramp: []const u8,
    // where flat light sits on the ramp, 0..1
    base: f32 = 0.55,
    // shows with few samples, never lined or merged
    detail: bool = false,
};

pub const materials = [_]Material{
    .{ .name = "skin", .ramp = &.{ 2, 5, 7, 7 }, .base = 0.5 },
    .{ .name = "hair", .ramp = &.{ 1, 2, 5, 7 }, .base = 0.4 },
    .{ .name = "cape", .ramp = &.{ 2, 4, 4, 4, 12 }, .base = 0.38 },
    .{ .name = "tunic", .ramp = &.{ 2, 5, 5 }, .base = 0.55 },
    .{ .name = "trousers", .ramp = &.{ 1, 2, 5 }, .base = 0.5 },
    .{ .name = "boots", .ramp = &.{ 1, 2, 5 }, .base = 0.45 },
    .{ .name = "strap", .ramp = &.{ 1, 2, 5 }, .base = 0.45 },
    .{ .name = "eye_white", .ramp = &.{15}, .detail = true },
    .{ .name = "pupil", .ramp = &.{1}, .detail = true },
    .{ .name = "metal", .ramp = &.{ 1, 3, 11, 13, 15 }, .base = 0.55 },
    // the werewolf: the shared parts (claws, sand eyes that glow, fangs) and its colors
    // before umber (fur, mane, snout: WOLF_PALETTE=current)
    .{ .name = "fur", .ramp = &.{ 2, 10, 4, 4, 4, 12 }, .base = 0.42 },
    .{ .name = "mane", .ramp = &.{ 2, 10, 10, 10, 12 }, .base = 0.4 },
    .{ .name = "snout", .ramp = &.{ 2, 5, 7 }, .base = 0.45 },
    .{ .name = "claw", .ramp = &.{ 12, 14, 15 }, .base = 0.55 },
    .{ .name = "wolf_eye", .ramp = &.{ 7, 9 }, .base = 0.8, .detail = true },
    .{ .name = "fang", .ramp = &.{15}, .detail = true },
    // umber, the wolf's palette (wolf.py PALETTES; the user 2026-12-02: the colors stay
    // accents): wine fur, a navy ruff, purple and pink tips
    .{ .name = "wolf_fur_umber", .ramp = &.{ 1, 2, 2, 5 }, .base = 0.4 },
    .{ .name = "wolf_ruff_umber", .ramp = &.{ 1, 3, 3 }, .base = 0.45 },
    .{ .name = "wolf_tip_umber", .ramp = &.{ 10, 12 }, .base = 0.5 },
    .{ .name = "wolf_paw_umber", .ramp = &.{ 1, 3 }, .base = 0.4 },
    .{ .name = "wolf_brown_umber", .ramp = &.{ 1, 2, 5 }, .base = 0.45 },
    // machines (direction c: machines gone wild, moss and rust on old shells)
    .{ .name = "shell", .ramp = &.{ 3, 11, 11, 13 }, .base = 0.5 },
    .{ .name = "moss", .ramp = &.{ 3, 6, 8 }, .base = 0.5 },
    .{ .name = "rust", .ramp = &.{ 2, 5, 7 }, .base = 0.3 },
    .{ .name = "joint", .ramp = &.{ 1, 3, 11 }, .base = 0.4 },
    // the cyborg's machine arm: orange metal, sand on the lit planes (never the robots' blue)
    .{ .name = "plate", .ramp = &.{ 2, 5, 7, 9 }, .base = 0.45 },
    // lamp eyes: warm, hot (about to strike), off; sand, orange and snow glow at night
    .{ .name = "lamp", .ramp = &.{ 7, 9, 15 }, .base = 0.7, .detail = true },
    .{ .name = "lamp_hot", .ramp = &.{ 4, 7, 9 }, .base = 0.6, .detail = true },
    .{ .name = "lamp_off", .ramp = &.{ 1, 3 }, .base = 0.5, .detail = true },
    // the cyborg's armor schemes (lane cyborg2, cyborg.py CYBORG_SCHEME): a dark base, the
    // top planes one light step up, the far sides ink; snow only in the drawn stamps
    .{ .name = "armor_night", .ramp = &.{ 1, 3, 10 }, .base = 0.45 },
    .{ .name = "armor_plum", .ramp = &.{ 1, 2, 10 }, .base = 0.45 },
    .{ .name = "armor_orchid", .ramp = &.{ 1, 10, 12 }, .base = 0.45 },
};

pub fn material_index(name: []const u8) ?u8 {
    for (materials, 0..) |m, i| if (std.mem.eql(u8, m.name, name)) return @intCast(i);
    return null;
}

pub const Vertex = struct { x: f32, y: f32, d: f32, n: [3]f32 };
pub const Tri = struct { part: u16, mat: u8, v: [3]Vertex };
pub const Mark = struct { key: []const u8, x: f32, y: f32, ang: f32 };

pub const Shot = struct {
    w: usize,
    h: usize,
    // per frame: its triangles and marks
    tris: [][]Tri,
    marks: [][]Mark,
};

fn floats(it: *std.mem.TokenIterator(u8, .scalar), out: []f32) !void {
    for (out) |*f| f.* = try std.fmt.parseFloat(f32, it.next() orelse return error.Short);
}

// the frames of one shot from an export
pub fn parse(gpa: std.mem.Allocator, text: []const u8, shot: []const u8) !Shot {
    var w: usize = 16;
    var h: usize = 32;
    var tris: std.ArrayList([]Tri) = .empty;
    var marks: std.ArrayList([]Mark) = .empty;
    var cur_tris: std.ArrayList(Tri) = .empty;
    var cur_marks: std.ArrayList(Mark) = .empty;
    var in_shot = false;
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |line| {
        var it = std.mem.tokenizeScalar(u8, line, ' ');
        const kind = it.next() orelse continue;
        if (std.mem.eql(u8, kind, "cell")) {
            w = try std.fmt.parseInt(usize, it.next() orelse "", 10);
            h = try std.fmt.parseInt(usize, it.next() orelse "", 10);
        } else if (std.mem.eql(u8, kind, "frame")) {
            if (in_shot) {
                try tris.append(gpa, try cur_tris.toOwnedSlice(gpa));
                try marks.append(gpa, try cur_marks.toOwnedSlice(gpa));
            }
            in_shot = std.mem.eql(u8, it.next() orelse "", shot);
        } else if (!in_shot) {
            continue;
        } else if (std.mem.eql(u8, kind, "mark")) {
            var v: [3]f32 = undefined;
            const key = it.next() orelse return error.Short;
            try floats(&it, &v);
            try cur_marks.append(gpa, .{ .key = key, .x = v[0], .y = v[1], .ang = v[2] });
        } else if (std.mem.eql(u8, kind, "tri")) {
            const part = try std.fmt.parseInt(u16, it.next() orelse "", 10);
            const mat = material_index(it.next() orelse "") orelse return error.NoMaterial;
            var t: Tri = .{ .part = part, .mat = mat, .v = undefined };
            for (&t.v) |*vx| {
                var f: [6]f32 = undefined;
                try floats(&it, &f);
                vx.* = .{ .x = f[0], .y = f[1], .d = f[2], .n = .{ f[3], f[4], f[5] } };
            }
            try cur_tris.append(gpa, t);
        }
    }
    if (in_shot) {
        try tris.append(gpa, try cur_tris.toOwnedSlice(gpa));
        try marks.append(gpa, try cur_marks.toOwnedSlice(gpa));
    }
    if (tris.items.len == 0) return error.NoSuchShot;
    return .{ .w = w, .h = h, .tris = tris.items, .marks = marks.items };
}

const Samples = struct {
    w: usize,
    h: usize,
    depth: []f32,
    mat: []u8,
    part: []u16,
    normal: [][3]f32,

    fn init(gpa: std.mem.Allocator, w: usize, h: usize) !Samples {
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

fn edge(a: Vertex, b: Vertex, x: f32, y: f32) f32 {
    return (b.x - a.x) * (y - a.y) - (b.y - a.y) * (x - a.x);
}

fn fill(s: *Samples, t: Tri) void {
    const v = t.v;
    const area = edge(v[0], v[1], v[2].x, v[2].y);
    if (@abs(area) < 1e-6) return;
    const fss: f32 = ss;
    const lo_x = @min(v[0].x, @min(v[1].x, v[2].x)) * fss;
    const hi_x = @max(v[0].x, @max(v[1].x, v[2].x)) * fss;
    const lo_y = @min(v[0].y, @min(v[1].y, v[2].y)) * fss;
    const hi_y = @max(v[0].y, @max(v[1].y, v[2].y)) * fss;
    const x0: usize = @intFromFloat(std.math.clamp(@floor(lo_x), 0, @as(f32, @floatFromInt(s.w))));
    const x1: usize = @intFromFloat(std.math.clamp(@ceil(hi_x), 0, @as(f32, @floatFromInt(s.w))));
    const y0: usize = @intFromFloat(std.math.clamp(@floor(lo_y), 0, @as(f32, @floatFromInt(s.h))));
    const y1: usize = @intFromFloat(std.math.clamp(@ceil(hi_y), 0, @as(f32, @floatFromInt(s.h))));
    for (y0..y1) |sy| for (x0..x1) |sx| {
        const px = (@as(f32, @floatFromInt(sx)) + 0.5) / fss;
        const py = (@as(f32, @floatFromInt(sy)) + 0.5) / fss;
        const w0 = edge(v[1], v[2], px, py) / area;
        const w1 = edge(v[2], v[0], px, py) / area;
        const w2 = 1 - w0 - w1;
        if (w0 < 0 or w1 < 0 or w2 < 0) continue;
        const d = w0 * v[0].d + w1 * v[1].d + w2 * v[2].d;
        const i = sy * s.w + sx;
        if (d <= s.depth[i]) continue;
        s.depth[i] = d;
        s.mat[i] = t.mat;
        s.part[i] = t.part;
        for (0..3) |k| s.normal[i][k] = w0 * v[0].n[k] + w1 * v[1].n[k] + w2 * v[2].n[k];
    };
}

// one art pixel after resolving its samples
const Pixel = struct { mat: u8 = none, part: u16 = 0, depth: f32 = 0, level: f32 = 0 };

fn resolve(s: *const Samples, x: usize, y: usize) Pixel {
    var count: [materials.len]u8 = @splat(0);
    for (0..ss) |j| for (0..ss) |i| {
        const m = s.mat[(y * ss + j) * s.w + x * ss + i];
        if (m != none) count[m] += 1;
    };
    var pick: u8 = none;
    for (materials, 0..) |m, i| if (m.detail and count[i] >= detail_share) {
        pick = @intCast(i);
        break;
    };
    if (pick == none) {
        var total: u32 = 0;
        var best: u8 = 0;
        for (count, 0..) |c, i| {
            total += c;
            if (c > best) {
                best = c;
                pick = @intCast(i);
            }
        }
        if (total < cover_share) return .{};
    }
    var n: [3]f32 = .{ 0, 0, 0 };
    var out: Pixel = .{ .mat = pick, .depth = -std.math.inf(f32) };
    for (0..ss) |j| for (0..ss) |i| {
        const at = (y * ss + j) * s.w + x * ss + i;
        if (s.mat[at] != pick) continue;
        for (0..3) |k| n[k] += s.normal[at][k];
        if (s.depth[at] > out.depth) {
            out.depth = s.depth[at];
            out.part = s.part[at];
        }
    };
    const len = @sqrt(n[0] * n[0] + n[1] * n[1] + n[2] * n[2]);
    const ll = @sqrt(light[0] * light[0] + light[1] * light[1] + light[2] * light[2]);
    const lit = n[0] * light[0] + n[1] * light[1] + n[2] * light[2];
    const b = if (len > 0) lit / (len * ll) else 0;
    out.level = std.math.clamp(materials[pick].base + b * 0.5, 0, 1);
    return out;
}

// the ramp step for a light level, held at the previous frame's step when close
fn band(m: Material, level: f32, prev: ?u8) u8 {
    const steps: f32 = @floatFromInt(m.ramp.len - 1);
    const at = level * steps;
    if (prev) |p| {
        if (@abs(at - @as(f32, @floatFromInt(p))) < 0.5 + hold) return p;
    }
    return @intFromFloat(@round(at));
}

// pad: clear px added on both sides of the cell, the figure stays where it was in it (a
// pose leaving the cell keeps its full silhouette and outline)
pub const Options = struct { flash: bool = false, lines: bool = true, pad: usize = 0 };

// renders every frame of a shot side by side into `out` ((w + 2 pad) * frames x h palette
// indices)
pub fn render(gpa: std.mem.Allocator, shot: Shot, opt: Options) ![]u8 {
    const w = shot.w + 2 * opt.pad;
    const h = shot.h;
    const pad: f32 = @floatFromInt(opt.pad);
    const nf = shot.tris.len;
    const out = try gpa.alloc(u8, w * nf * h);
    @memset(out, 0);
    var prev_mat = try gpa.alloc(u8, w * h);
    var prev_band = try gpa.alloc(u8, w * h);
    @memset(prev_mat, none);
    const pix = try gpa.alloc(Pixel, w * h);
    const color = try gpa.alloc(u8, w * h);
    for (shot.tris, 0..) |tris, f| {
        var s = try Samples.init(gpa, w, h);
        for (tris) |t| {
            var moved = t;
            for (&moved.v) |*v| v.x += pad;
            fill(&s, moved);
        }
        for (0..h) |y| for (0..w) |x| {
            pix[y * w + x] = resolve(&s, x, y);
        };
        for (pix, 0..) |p, i| {
            if (p.mat == none) {
                color[i] = 0;
                prev_mat[i] = none;
                continue;
            }
            const m = materials[p.mat];
            const keep: ?u8 = if (prev_mat[i] == p.mat) prev_band[i] else null;
            const b = band(m, p.level, keep);
            prev_mat[i] = p.mat;
            prev_band[i] = b;
            color[i] = m.ramp[b];
        }
        if (opt.lines) contour(pix, color, w, h);
        merge_lone(pix, color, w, h);
        if (opt.flash) {
            for (color) |*c| if (c.* != 0) {
                c.* = snow;
            };
        }
        outline(color, w, h);
        for (0..h) |y| @memcpy(out[y * w * nf + f * w ..][0..w], color[y * w ..][0..w]);
    }
    return out;
}

// the farther of two neighbours gets a line: ink where materials meet with a gap (the
// masses of the figure read apart, like the outline), else the material's darkest step;
// never on the silhouette's edge (no double lines with the outline)
fn contour(pix: []const Pixel, color: []u8, w: usize, h: usize) void {
    for (0..h) |y| for (0..w) |x| {
        const p = pix[y * w + x];
        if (p.mat == none or materials[p.mat].detail) continue;
        const near = [_][2]isize{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 } };
        // the silhouette's own pixels keep their color: the outline lines them already
        if (at_edge(pix, w, h, x, y)) continue;
        for (near) |o| {
            const nx = @as(isize, @intCast(x)) + o[0];
            const ny = @as(isize, @intCast(y)) + o[1];
            if (nx < 0 or ny < 0 or nx >= w or ny >= h) continue;
            const q = pix[@as(usize, @intCast(ny)) * w + @as(usize, @intCast(nx))];
            if (q.mat == none or q.part == p.part) continue;
            const gap = q.depth - p.depth;
            const other = q.mat != p.mat and !materials[q.mat].detail;
            if (other and gap > ink_depth and is_inked(p.mat, q.mat)) {
                color[y * w + x] = ink;
                break;
            }
            if ((other and gap > seam_depth) or gap > line_depth) {
                color[y * w + x] = materials[p.mat].ramp[0];
                break;
            }
        }
    };
}

fn at_edge(pix: []const Pixel, w: usize, h: usize, x: usize, y: usize) bool {
    if (x == 0 or y == 0 or x + 1 == w or y + 1 == h) return true;
    const i = y * w + x;
    return pix[i - 1].mat == none or pix[i + 1].mat == none or pix[i - w].mat == none or
        pix[i + w].mat == none;
}

// a pixel with no neighbour of its color (an orphan, 8 neighbours, as `px grade` counts
// them) takes the color most of its figure neighbours share; details stay
fn merge_lone(pix: []const Pixel, color: []u8, w: usize, h: usize) void {
    var buf: [64 * 64]u8 = undefined;
    const copy = buf[0 .. w * h];
    @memcpy(copy, color);
    for (0..h) |y| for (0..w) |x| {
        const i = y * w + x;
        const p = pix[i];
        if (p.mat == none or materials[p.mat].detail) continue;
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
        const best = std.mem.indexOfMax(u8, &count);
        if (count[best] > 0) color[i] = @intCast(best);
    };
}

// clear pixels touching the figure on a side become ink
fn outline(color: []u8, w: usize, h: usize) void {
    var buf: [64 * 64]u8 = undefined;
    const copy = buf[0 .. w * h];
    @memcpy(copy, color);
    for (0..h) |y| for (0..w) |x| {
        const i = y * w + x;
        if (copy[i] != 0) continue;
        const touches = (x > 0 and copy[i - 1] != 0) or (x + 1 < w and copy[i + 1] != 0) or
            (y > 0 and copy[i - w] != 0) or (y + 1 < h and copy[i + w] != 0);
        if (touches) color[i] = ink;
    };
}

fn square(part: u16, mat: u8, x0: f32, y0: f32, x1: f32, y1: f32, d: f32) [2]Tri {
    const n: [3]f32 = .{ 0, -1, 0 };
    const a: Vertex = .{ .x = x0, .y = y0, .d = d, .n = n };
    const b: Vertex = .{ .x = x1, .y = y0, .d = d, .n = n };
    const c: Vertex = .{ .x = x1, .y = y1, .d = d, .n = n };
    const e: Vertex = .{ .x = x0, .y = y1, .d = d, .n = n };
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
    const skin = material_index("skin").?;
    var tris = square(0, skin, 2, 2, 6, 6, 0);
    var frames = [_][]Tri{&tris};
    var marks = [_][]Mark{&.{}};
    const shot: Shot = .{ .w = 8, .h = 8, .tris = &frames, .marks = &marks };
    const px = try render(gpa, shot, .{});
    for (0..8) |y| for (0..8) |x| {
        const inside = x >= 2 and x < 6 and y >= 2 and y < 6;
        const ring = !inside and x >= 1 and x < 7 and y >= 1 and y < 7 and
            !((x == 1 or x == 6) and (y == 1 or y == 6));
        const c = px[y * 8 + x];
        if (inside) try t.expect(std.mem.indexOfScalar(u8, materials[skin].ramp, c) != null);
        if (ring) try t.expectEqual(@as(u8, ink), c);
        if (!inside and !ring) try t.expectEqual(@as(u8, 0), c);
    };
}

test "a pupil shows with a quarter of a pixel, nearer parts win, flash is snow" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const skin = material_index("skin").?;
    const pupil = material_index("pupil").?;
    var tris: [6]Tri = undefined;
    tris[0..2].* = square(0, skin, 1, 1, 7, 7, 0);
    tris[2..4].* = square(1, pupil, 3, 3, 3.5, 3.5, 1);
    tris[4..6].* = square(2, skin, 5, 1, 7, 7, -1);
    var frames = [_][]Tri{&tris};
    var marks = [_][]Mark{&.{}};
    const shot: Shot = .{ .w = 8, .h = 8, .tris = &frames, .marks = &marks };
    const px = try render(gpa, shot, .{});
    try t.expectEqual(@as(u8, 1), px[3 * 8 + 3]);
    const flash = try render(gpa, shot, .{ .flash = true });
    try t.expectEqual(@as(u8, snow), flash[4 * 8 + 4]);
    try t.expectEqual(@as(u8, ink), flash[0 * 8 + 4]);
}

test "pad: a figure past the cell's edge stays whole and outlined, nothing else moves" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const skin = material_index("skin").?;
    var tris = square(0, skin, -2, 2, 3, 6, 0);
    var frames = [_][]Tri{&tris};
    var marks = [_][]Mark{&.{}};
    const shot: Shot = .{ .w = 8, .h = 8, .tris = &frames, .marks = &marks };
    const cut = try render(gpa, shot, .{});
    const pad = 4;
    const whole = try render(gpa, shot, .{ .pad = pad });
    try t.expect(cut[3 * 8] != ink and cut[3 * 8] != 0);
    try t.expectEqual(@as(u8, ink), whole[3 * 16 + pad - 3]);
    for (0..8) |y| for (1..8) |x| {
        try t.expectEqual(cut[y * 8 + x], whole[y * 16 + pad + x]);
    };
}

test "the armor schemes sit after every older material: older exports render the same" {
    // lamp_off was the last entry before them; a material counts only where a triangle uses it
    try std.testing.expectEqual(@as(?u8, 28), material_index("lamp_off"));
    try std.testing.expectEqual(@as(?u8, 29), material_index("armor_night"));
    try std.testing.expectEqual(@as(usize, 32), materials.len);
}

test "a band holds from the previous frame near a step, moves past it" {
    const m: Material = .{ .name = "x", .ramp = &.{ 1, 2, 3, 4 } };
    try std.testing.expectEqual(@as(u8, 1), band(m, 0.5, 1));
    try std.testing.expectEqual(@as(u8, 2), band(m, 0.5, null));
    try std.testing.expectEqual(@as(u8, 3), band(m, 0.95, 1));
}

test "parse picks one shot's frames and marks" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const text =
        \\cell 8 8
        \\frame a 0
        \\mark hand 1 2 30
        \\tri 0 skin 0 0 0 0 0 1 4 0 0 0 0 1 0 4 0 0 0 1
        \\frame b 0
        \\tri 0 skin 0 0 0 0 0 1 4 0 0 0 0 1 0 4 0 0 0 1
        \\frame a 1
        \\tri 0 hair 0 0 0 0 0 1 4 0 0 0 0 1 0 4 0 0 0 1
    ;
    const s = try parse(arena.allocator(), text, "a");
    try t.expectEqual(@as(usize, 2), s.tris.len);
    try t.expectEqual(@as(f32, 30), s.marks[0][0].ang);
    try t.expectEqual(material_index("hair").?, s.tris[1][0].mat);
}

test "materials added later leave the older ones' output byte equal (base 19f2071)" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const names = [_][]const u8{
        "skin", "plate", "lamp",  "lamp_hot", "lamp_off", "joint",
        "rust", "shell", "metal", "pupil",    "moss",     "claw",
    };
    var tris: [names.len]Tri = undefined;
    for (names, &tris, 0..) |n, *tri, i| {
        const x: f32 = @floatFromInt(1 + (i % 6) * 3);
        const y: f32 = @floatFromInt(1 + (i / 6) * 4);
        const nz: f32 = @as(f32, @floatFromInt(i)) / 12.0;
        const a: Vertex = .{ .x = x, .y = y, .d = nz, .n = .{ -0.5 + nz, -0.6, 0.4 + nz } };
        const b: Vertex = .{ .x = x + 3.5, .y = y + 0.25, .d = nz, .n = .{ 0.3, -0.2, 0.9 } };
        const c: Vertex = .{ .x = x + 0.5, .y = y + 3.5, .d = nz, .n = .{ -0.9, 0.1, 0.2 } };
        tri.* = .{ .part = @intCast(i), .mat = material_index(n).?, .v = .{ a, b, c } };
    }
    var frames = [_][]Tri{&tris};
    var marks = [_][]Mark{&.{}};
    const shot: Shot = .{ .w = 22, .h = 10, .tris = &frames, .marks = &marks };
    const px = try render(arena.allocator(), shot, .{});
    const want = "0111111111111111111000" ++ "1777999fff999333bbb100" ++
        "1777999fff999333bbb100" ++ "1771791ff1991331bb1000" ++ "0111111111111111111000" ++
        "1755dddfff111888fff100" ++ "1775dddfff111888fff100" ++ "1551dd1ff1111881ff1000" ++
        "0110110110110110110000" ++ "0000000000000000000000";
    for (px, want) |p, w| try t.expectEqual(try std.fmt.charToDigit(w, 16), p);
}
