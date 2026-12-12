//! px shape: art drawn from a shape spec with shaded material ramps

const std = @import("std");
const Ctx = @import("Ctx.zig");
const args = @import("args.zig");
const art = @import("art");

// FIXME: a second material system beside raster/materials.zig (ramps as bare palette indices
// here, named ramps there), a second light ({-0.55,-0.65,0.53} vs render.zig {-0.5,-0.6,0.75})
// and one more hash (cell_hash): the 2d shape tool and the 3d raster shade from one table and
// one light; is px shape still used beside the blender raster? if not, cut it
pub const Material = enum { plaster, roof, wood, stone, leaf, metal, glass, earth, brass, ink };

// FIXME: args is imported and never used
const ramps = std.enums.EnumArray(Material, []const u8).init(.{
    .plaster = &.{ 5, 7, 14, 15 },
    .roof = &.{ 2, 4, 12, 14 },
    .wood = &.{ 3, 2, 5, 7 },
    .stone = &.{ 3, 11, 11, 13 },
    .leaf = &.{ 3, 6, 8, 9 },
    .metal = &.{ 1, 3, 11, 13 },
    .glass = &.{ 3, 11, 13, 15 },
    .earth = &.{ 3, 2, 5, 7 },
    .brass = &.{ 5, 7, 9, 15 },
    .ink = &.{1},
});

const bias = std.enums.EnumArray(Material, i32).init(.{
    .plaster = 1,
    .roof = -1,
    .wood = 0,
    .stone = 0,
    .leaf = 0,
    .metal = 0,
    .glass = 0,
    .earth = 0,
    .brass = 0,
    .ink = 0,
});

pub const Pattern = enum { none, shingles, planks_v, planks_h, bricks, stones, leaves, noise };

pub const Facing = enum { front, top, left, right, slope_left, slope_right, dome };

const light = [3]f32{ -0.55, -0.65, 0.53 };

fn facing_normal(facing: Facing) [3]f32 {
    return switch (facing) {
        .front => .{ 0, 0.25, 1 },
        .top => .{ 0, -0.8, 0.6 },
        .left => .{ -0.85, 0, 0.5 },
        .right => .{ 0.85, 0, 0.5 },
        .slope_left => .{ -0.6, -0.5, 0.6 },
        .slope_right => .{ 0.6, -0.5, 0.6 },
        .dome => .{ 0, 0, 1 },
    };
}

fn dot(a: [3]f32, b: [3]f32) f32 {
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
}

fn cell_hash(x: usize, y: usize, salt: u32) u32 {
    const ux: u32 = @intCast(x);
    const uy: u32 = @intCast(y);
    var hash = ux *% 0x8da6b343 ^ uy *% 0xd8163841 ^ salt *% 0xcb1ab31f;
    hash = (hash ^ hash >> 13) *% 0x5bd1e995;
    return hash ^ hash >> 15;
}

fn pattern_offset(pattern: Pattern, lx: usize, ly: usize) i32 {
    return switch (pattern) {
        .none => 0,
        .shingles => blk: {
            const row = ly % 4;
            const course = ly / 4;
            const sx = (lx + course % 2 * 3) % 6;
            if (row == 3) break :blk -1;
            if (sx == 0 and row >= 1) break :blk -1;
            if (row == 0 and sx >= 2 and sx <= 3) break :blk 1;
            break :blk 0;
        },
        .planks_v => if (lx % 4 == 3) -1 else if (cell_hash(lx / 4, ly / 3, 3) % 9 == 0) -1 else 0,
        .planks_h => if (ly % 4 == 3) -1 else if (cell_hash(lx / 5, ly / 4, 4) % 9 == 0) -1 else 0,
        .bricks => blk: {
            if (ly % 4 == 3) break :blk -1;
            const joint = (lx + ly / 4 % 2 * 3) % 6 == 0;
            break :blk if (joint) -1 else 0;
        },
        .stones => blk: {
            const cx = lx / 5;
            const cy = ly / 4;
            const jx = (lx + cell_hash(0, cy, 5) % 3) % 5;
            const jy = ly % 4;
            _ = cx;
            if (jx == 0 or jy == 3) break :blk -1;
            if (jx == 1 and jy == 0) break :blk 1;
            break :blk 0;
        },
        .leaves => blk: {
            const v = cell_hash(lx / 2, ly / 2, 6) % 7;
            break :blk if (v == 0) -1 else if (v == 1) 1 else 0;
        },
        .noise => blk: {
            const v = cell_hash(lx / 2, ly / 2, 7) % 17;
            break :blk if (v == 0) -1 else if (v == 1) 1 else 0;
        },
    };
}

const max_poly_points = 16;

const Ellipse = struct { cx: f32, cy: f32, rx: f32, ry: f32 };

const Part = struct {
    material: Material,
    pattern: Pattern,
    facing: Facing,
    x0: i32,
    y0: i32,
    x1: i32,
    y1: i32,
    shape: union(enum) { rect, ellipse: Ellipse, poly: []const [2]f32 },
};

fn inside(part: *const Part, sample_x: f32, sample_y: f32) bool {
    switch (part.shape) {
        .rect => {
            const x0: f32 = @floatFromInt(part.x0);
            const x1: f32 = @floatFromInt(part.x1);
            const y0: f32 = @floatFromInt(part.y0);
            const y1: f32 = @floatFromInt(part.y1);
            return sample_x >= x0 and sample_x < x1 and sample_y >= y0 and sample_y < y1;
        },
        .ellipse => |ellipse| {
            const dx = (sample_x - ellipse.cx) / ellipse.rx;
            const dy = (sample_y - ellipse.cy) / ellipse.ry;
            return dx * dx + dy * dy <= 1;
        },
        .poly => |pts| {
            var in = false;
            var j = pts.len - 1;
            for (pts, 0..) |a, i| {
                const b = pts[j];
                const crosses = (a[1] > sample_y) != (b[1] > sample_y);
                const cross_x = (b[0] - a[0]) * (sample_y - a[1]) / (b[1] - a[1]) + a[0];
                if (crosses and sample_x < cross_x) in = !in;
                j = i;
            }
            return in;
        },
    }
}

fn normal_at(part: *const Part, sample_x: f32, sample_y: f32) [3]f32 {
    if (part.facing != .dome) return facing_normal(part.facing);
    const cx = (@as(f32, @floatFromInt(part.x0)) + @as(f32, @floatFromInt(part.x1))) / 2;
    const cy = (@as(f32, @floatFromInt(part.y0)) + @as(f32, @floatFromInt(part.y1))) / 2;
    const rx = @max(@as(f32, @floatFromInt(part.x1 - part.x0)) / 2, 1);
    const ry = @max(@as(f32, @floatFromInt(part.y1 - part.y0)) / 2, 1);
    const nx = std.math.clamp((sample_x - cx) / rx, -1, 1);
    const ny = std.math.clamp((sample_y - cy) / ry, -1, 1);
    const nz = @sqrt(@max(1 - nx * nx - ny * ny, 0.05));
    return .{ nx, ny, nz };
}

fn parse_spec(
    arena: std.mem.Allocator,
    text: []const u8,
    parts: []Part,
    n_parts: *usize,
    size: *[2]usize,
) !void {
    var lines = std.mem.splitScalar(u8, text, '\n');
    n_parts.* = 0;
    while (lines.next()) |raw| {
        const line = std.mem.trim(u8, raw, " \t\r");
        if (line.len == 0 or line[0] == '#') continue;
        var it = std.mem.tokenizeScalar(u8, line, ' ');
        const first = it.next().?;
        if (std.mem.eql(u8, first, "size")) {
            size[0] = try std.fmt.parseInt(usize, it.next() orelse return error.BadSpec, 10);
            size[1] = try std.fmt.parseInt(usize, it.next() orelse return error.BadSpec, 10);
            continue;
        }
        if (n_parts.* == parts.len) return error.TooManyParts;
        var part: Part = .{
            .material = std.meta.stringToEnum(Material, first) orelse return error.BadMaterial,
            .pattern = std.meta.stringToEnum(Pattern, it.next() orelse "") orelse
                return error.BadPattern,
            .facing = std.meta.stringToEnum(Facing, it.next() orelse "") orelse
                return error.BadFacing,
            .x0 = 0,
            .y0 = 0,
            .x1 = 0,
            .y1 = 0,
            .shape = .rect,
        };
        const kind = it.next() orelse return error.BadSpec;
        var nums: [32]f32 = undefined;
        var n: usize = 0;
        while (it.next()) |tok| {
            var pair = std.mem.splitScalar(u8, tok, ',');
            while (pair.next()) |v| {
                if (n == nums.len) return error.BadSpec;
                nums[n] = try std.fmt.parseFloat(f32, v);
                n += 1;
            }
        }
        if (std.mem.eql(u8, kind, "rect")) {
            if (n != 4) return error.BadSpec;
            part.x0 = @intFromFloat(nums[0]);
            part.y0 = @intFromFloat(nums[1]);
            part.x1 = part.x0 + @as(i32, @intFromFloat(nums[2]));
            part.y1 = part.y0 + @as(i32, @intFromFloat(nums[3]));
        } else if (std.mem.eql(u8, kind, "ellipse")) {
            if (n != 4) return error.BadSpec;
            const radii: Ellipse = .{ .cx = nums[0], .cy = nums[1], .rx = nums[2], .ry = nums[3] };
            part.shape = .{ .ellipse = radii };
            part.x0 = @intFromFloat(@floor(nums[0] - nums[2]));
            part.y0 = @intFromFloat(@floor(nums[1] - nums[3]));
            part.x1 = @intFromFloat(@ceil(nums[0] + nums[2]));
            part.y1 = @intFromFloat(@ceil(nums[1] + nums[3]));
        } else if (std.mem.eql(u8, kind, "poly")) {
            if (n < 6 or n % 2 != 0 or n / 2 > max_poly_points) return error.BadSpec;
            const pts = try arena.alloc([2]f32, n / 2);
            part.shape = .{ .poly = pts };
            var minx: f32 = 1e9;
            var miny: f32 = 1e9;
            var maxx: f32 = -1e9;
            var maxy: f32 = -1e9;
            for (pts, 0..) |*pt, i| {
                pt.* = .{ nums[2 * i], nums[2 * i + 1] };
                minx = @min(minx, nums[2 * i]);
                maxx = @max(maxx, nums[2 * i]);
                miny = @min(miny, nums[2 * i + 1]);
                maxy = @max(maxy, nums[2 * i + 1]);
            }
            part.x0 = @intFromFloat(@floor(minx));
            part.y0 = @intFromFloat(@floor(miny));
            part.x1 = @intFromFloat(@ceil(maxx));
            part.y1 = @intFromFloat(@ceil(maxy));
        } else return error.BadShape;
        parts[n_parts.*] = part;
        n_parts.* += 1;
    }
}

pub fn render_shapes(gpa: std.mem.Allocator, text: []const u8) !art.Grid {
    var parts: [64]Part = undefined;
    var n_parts: usize = 0;
    var size: [2]usize = .{ 16, 16 };
    var spec_arena: std.heap.ArenaAllocator = .init(gpa);
    defer spec_arena.deinit();
    try parse_spec(spec_arena.allocator(), text, &parts, &n_parts, &size);
    const w = size[0];
    const h = size[1];
    const px = try gpa.alloc(u8, w * h);
    @memset(px, 0);
    const owner = try gpa.alloc(u8, w * h);
    defer gpa.free(owner);
    @memset(owner, 255);
    const light_len = @sqrt(dot(light, light));
    for (parts[0..n_parts], 0..) |*part, part_index| {
        const ramp = ramps.get(part.material);
        for (0..h) |y| for (0..w) |x| {
            const fx = @as(f32, @floatFromInt(x)) + 0.5;
            const fy = @as(f32, @floatFromInt(y)) + 0.5;
            if (!inside(part, fx, fy)) continue;
            const normal = normal_at(part, fx, fy);
            const normal_len = @sqrt(dot(normal, normal));
            const brightness = dot(normal, light) / (normal_len * light_len);
            const steps: f32 = @floatFromInt(ramp.len - 1);
            const level = std.math.clamp(brightness * 0.45 + 0.3, 0, 1);
            var step: i32 = @intFromFloat(@round(level * steps));
            const lx: usize = x -| @as(usize, @intCast(@max(part.x0, 0)));
            const ly: usize = y -| @as(usize, @intCast(@max(part.y0, 0)));
            step += pattern_offset(part.pattern, lx, ly) + bias.get(part.material);
            step = std.math.clamp(step, 0, @as(i32, @intCast(ramp.len - 1)));
            px[y * w + x] = ramp[@intCast(step)];
            owner[y * w + x] = @intCast(part_index);
        };
    }
    var out = try gpa.dupe(u8, px);
    for (0..h) |y| for (0..w) |x| {
        const i = y * w + x;
        if (owner[i] == 255) continue;
        const mine = parts[owner[i]].material;
        const above = if (y > 0) owner[i - w] else 255;
        const left = if (x > 0) owner[i - 1] else 255;
        const differs = (above != 255 and parts[above].material != mine) or
            (left != 255 and parts[left].material != mine);
        if (differs and mine != .ink) out[i] = ramps.get(mine)[0];
    };
    for (0..h) |y| for (0..w) |x| {
        const i = y * w + x;
        if (owner[i] == 255) continue;
        const edge = x == 0 or y == 0 or x + 1 == w or y + 1 == h or owner[i - 1] == 255 or
            owner[i + 1] == 255 or owner[i - w] == 255 or owner[i + w] == 255;
        if (edge) out[i] = 1;
    };
    gpa.free(px);
    return .{ .w = w, .h = h, .px = out };
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    const cwd = std.Io.Dir.cwd();
    if (words.len != 1) return error.Usage;
    const text = try cwd.readFileAlloc(io, words[0], arena, .unlimited);
    try art.Grid.print(out, try render_shapes(arena, text));
}

test "a part is a box plus a small tagged shape" {
    try std.testing.expect(@sizeOf(Part) <= 48);
}

test "poly and ellipse parts render inside their shapes only" {
    const text = "stone none front poly 1,1 7,1 4,7\nwood none front ellipse 12,4,2,2\nsize 16 8\n";
    const g = try render_shapes(std.testing.allocator, text);
    defer std.testing.allocator.free(g.px);
    try std.testing.expect(g.at(4, 3) != 0);
    try std.testing.expectEqual(@as(u8, 0), g.at(0, 7));
    try std.testing.expect(g.at(12, 4) != 0);
    try std.testing.expectEqual(@as(u8, 0), g.at(15, 0));
}
