//! drawing operations on pixel grids: scale, rotate, outline, smear and rake

const std = @import("std");
const palette = @import("palette");

const Grid = @import("Grid.zig");

fn scale2x(gpa: std.mem.Allocator, grid: Grid) !Grid {
    const width = grid.w * 2;
    const height = grid.h * 2;
    const out = try gpa.alloc(u8, width * height);
    for (0..grid.h) |y| for (0..grid.w) |x| {
        const center = grid.px[y * grid.w + x];
        const up = if (y > 0) grid.px[(y - 1) * grid.w + x] else center;
        const right = if (x + 1 < grid.w) grid.px[y * grid.w + x + 1] else center;
        const left = if (x > 0) grid.px[y * grid.w + x - 1] else center;
        const down = if (y + 1 < grid.h) grid.px[(y + 1) * grid.w + x] else center;
        var corner = [4]u8{ center, center, center, center };
        if (left == up and left != down and up != right) corner[0] = up;
        if (up == right and up != left and right != down) corner[1] = right;
        if (down == left and down != right and left != up) corner[2] = left;
        if (right == down and right != up and down != left) corner[3] = down;
        out[(2 * y) * width + 2 * x] = corner[0];
        out[(2 * y) * width + 2 * x + 1] = corner[1];
        out[(2 * y + 1) * width + 2 * x] = corner[2];
        out[(2 * y + 1) * width + 2 * x + 1] = corner[3];
    };
    return .{ .w = width, .h = height, .px = out };
}

const up_steps = 3;

pub fn rotate(gpa: std.mem.Allocator, grid: Grid, deg: f32, pivot_x: f32, pivot_y: f32) !Grid {
    var big = grid;
    var owned: ?[]u8 = null;
    for (0..up_steps) |_| {
        const next = try scale2x(gpa, big);
        if (owned) |old| gpa.free(old);
        owned = next.px;
        big = next;
    }
    defer if (owned) |old| gpa.free(old);
    const scale: f32 = 1 << up_steps;
    const out = try gpa.alloc(u8, grid.w * grid.h);
    const radians = deg * std.math.pi / 180;
    const cosine = @cos(radians);
    const sine = @sin(radians);
    for (0..grid.h) |y| for (0..grid.w) |x| {
        const dx = @as(f32, @floatFromInt(x)) + 0.5 - pivot_x;
        const dy = @as(f32, @floatFromInt(y)) + 0.5 - pivot_y;
        const source_x = (dx * cosine + dy * sine + pivot_x) * scale;
        const source_y = (-dx * sine + dy * cosine + pivot_y) * scale;
        const cell_x: isize = @intFromFloat(@floor(source_x));
        const cell_y: isize = @intFromFloat(@floor(source_y));
        const inside = cell_x >= 0 and cell_y >= 0 and cell_x < big.w and cell_y < big.h;
        const at = cell_y * @as(isize, @intCast(big.w)) + cell_x;
        out[y * grid.w + x] = if (inside) big.px[@intCast(at)] else 0;
    };
    return .{ .w = grid.w, .h = grid.h, .px = out };
}

const ink = 1;

pub fn outline(gpa: std.mem.Allocator, grid: Grid, selective: bool) !Grid {
    const out = try gpa.dupe(u8, grid.px);
    for (0..grid.h) |y| for (0..grid.w) |x| {
        if (grid.px[y * grid.w + x] != 0) continue;
        const right = if (x + 1 < grid.w) grid.px[y * grid.w + x + 1] else 0;
        const below = if (y + 1 < grid.h) grid.px[(y + 1) * grid.w + x] else 0;
        const left = if (x > 0) grid.px[y * grid.w + x - 1] else 0;
        const above = if (y > 0) grid.px[(y - 1) * grid.w + x] else 0;
        if (right == 0 and below == 0 and left == 0 and above == 0) continue;
        const lit = if (right != 0) right else below;
        const on_lit_side = left == 0 and above == 0 and lit != 0 and lit != ink;
        out[y * grid.w + x] = if (selective and on_lit_side)
            @backingInt(palette.ramps[lit].down)
        else
            ink;
    };
    return .{ .w = grid.w, .h = grid.h, .px = out };
}

test "scale2x: epx on a checker diagonal" {
    const gpa = std.testing.allocator;
    var px = [_]u8{ 1, 0, 0, 1 };
    const s = try scale2x(gpa, .{ .w = 2, .h = 2, .px = &px });
    defer gpa.free(s.px);
    const want = [_]u8{ 1, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 1 };
    try std.testing.expectEqualSlices(u8, &want, s.px);
}

test "rotate by 0 is the identity, by 90 a quarter turn" {
    const gpa = std.testing.allocator;
    var px = [_]u8{
        0, 5, 0, 0,
        0, 5, 0, 0,
        0, 5, 5, 0,
        0, 0, 0, 0,
    };
    const g: Grid = .{ .w = 4, .h = 4, .px = &px };
    const same = try rotate(gpa, g, 0, 2, 2);
    defer gpa.free(same.px);
    try std.testing.expectEqualSlices(u8, &px, same.px);
    const q = try rotate(gpa, g, 90, 2, 2);
    defer gpa.free(q.px);
    for ([_]usize{ 1 * 4 + 1, 1 * 4 + 2, 1 * 4 + 3, 2 * 4 + 1 }) |i| {
        try std.testing.expectEqual(@as(u8, 5), q.px[i]);
    }
}

test "outline wraps the art, selective lightens the lit side" {
    const gpa = std.testing.allocator;
    var px = [_]u8{
        0, 0, 0,
        0, 9, 0,
        0, 0, 0,
    };
    const g: Grid = .{ .w = 3, .h = 3, .px = &px };
    const hard = try outline(gpa, g, false);
    defer gpa.free(hard.px);
    try std.testing.expectEqualSlices(u8, &.{ 0, 1, 0, 1, 9, 1, 0, 1, 0 }, hard.px);
    const soft = try outline(gpa, g, true);
    defer gpa.free(soft.px);
    try std.testing.expectEqual(@backingInt(palette.ramps[9].down), soft.px[1]);
    try std.testing.expectEqual(@as(u8, 1), soft.px[5]);
}

pub const Smear = struct {
    w: usize,
    h: usize,
    cx: f32,
    cy: f32,
    radius: f32,
    from: f32,
    to: f32,
    thick: f32,
    peak: f32 = 0.7,
    lead: f32 = 0.6,
    tail: ?f32 = null,
    bands: []const u8 = &.{ 15, 13, 11 },
};

pub fn smear(gpa: std.mem.Allocator, spec: Smear) !Grid {
    const out = try gpa.alloc(u8, spec.w * spec.h);
    @memset(out, 0);
    const from: f64 = spec.from;
    const to: f64 = spec.to;
    const span = to - from;
    for (0..spec.h) |y| for (0..spec.w) |x| {
        const dx = @as(f64, @floatFromInt(x)) + 0.5 - spec.cx;
        const dy = @as(f64, @floatFromInt(y)) + 0.5 - spec.cy;
        const dist = @sqrt(dx * dx + dy * dy);
        if (dist > spec.radius or dist < 1) continue;
        var angle = std.math.atan2(dy, dx) * 180 / std.math.pi;
        while (angle < @min(from, to) - 180) angle += 360;
        while (angle > @max(from, to) + 180) angle -= 360;
        const along = (angle - from) / span;
        if (along < 0 or along > 1) continue;
        const peak: f64 = spec.peak;
        const shape = if (spec.tail) |tail|
            @min(1.0, tail + along)
        else if (along < peak)
            @sqrt(along / peak)
        else
            1 - (1 - spec.lead) * (along - peak) / (1 - peak);
        const depth = spec.radius - dist;
        const thickness = spec.thick * shape;
        if (depth >= thickness) continue;
        const band: usize = @intFromFloat(@floor(depth));
        out[y * spec.w + x] = spec.bands[@min(band, spec.bands.len - 1)];
    };
    return .{ .w = spec.w, .h = spec.h, .px = out };
}

test "smear: thick in the middle, thin at the trailing end, rim bright" {
    const gpa = std.testing.allocator;
    const grid = try smear(gpa, .{
        .w = 32,
        .h = 32,
        .cx = 16,
        .cy = 16,
        .radius = 15,
        .from = -90,
        .to = 90,
        .thick = 5,
    });
    defer gpa.free(grid.px);
    var middle: usize = 0;
    var tail: usize = 0;
    for (16..32) |x| middle += @intFromBool(grid.px[16 * 32 + x] != 0);
    for (0..32) |y| tail += @intFromBool(grid.px[y * 32 + 17] != 0 and y < 8);
    try std.testing.expect(middle >= 4);
    try std.testing.expect(tail <= 2);
    try std.testing.expectEqual(@as(u8, 15), grid.px[16 * 32 + 30]);
}

pub const Rake = struct {
    cx: f64,
    cy: f64,
    radius: f64,
    from: f64,
    to: f64,
    thick: f64,
    gap: f64,
    stagger: f64 = 0,
    bands: []const u8,
    erode: f64 = 0,
};

const claws = 3;
const rake_peak = 0.6;
const rake_head = 0.3;
const full_mark = 2;

pub fn rake(grid: Grid, spec: Rake) void {
    const rad_to_deg = 180.0 / std.math.pi;
    const mid = (spec.from + spec.to) / 2;
    const back = std.math.sign(spec.to - spec.from) * spec.stagger;
    for (0..claws) |claw| {
        const claw_f: f64 = @floatFromInt(claw);
        const rim = spec.radius - spec.gap * claw_f;
        const span = (spec.to - spec.from) * spec.radius / rim;
        const from = mid - back * claw_f / rim * rad_to_deg - span / 2;
        for (0..grid.h) |y| for (0..grid.w) |x| {
            const dx = @as(f64, @floatFromInt(x)) + 0.5 - spec.cx;
            const dy = @as(f64, @floatFromInt(y)) + 0.5 - spec.cy;
            const depth = rim - @sqrt(dx * dx + dy * dy);
            if (depth < 0 or depth >= spec.thick) continue;
            var angle = std.math.atan2(dy, dx) * rad_to_deg;
            while (angle < @min(from, from + span) - 180) angle += 360;
            while (angle > @max(from, from + span) + 180) angle -= 360;
            const along = (angle - from) / span;
            if (along < spec.erode or along > 1) continue;
            const eroded = (along - spec.erode) / (1 - spec.erode);
            const shape = if (eroded < rake_peak)
                @sqrt(eroded / rake_peak)
            else
                1 - (1 - rake_head) * (eroded - rake_peak) / (1 - rake_peak);
            const thickness = spec.thick * shape;
            if (depth >= thickness) continue;
            const last = spec.bands.len - 1;
            const band: usize = @intFromFloat(@floor(depth));
            const band_color = spec.bands[if (thickness < full_mark) 0 else @min(band, last)];
            const at = [2]i32{ @intCast(x), @intCast(y) };
            if (pixel(grid, at) == 0) put(grid, at, band_color);
        };
    }
}

test "rake: three parallel marks, a white core in the middle, thin ends in the rim color" {
    var px: [40 * 40]u8 = @splat(0);
    const grid: Grid = .{ .w = 40, .h = 40, .px = &px };
    const snow = @backingInt(Color.snow);
    const pink = @backingInt(Color.pink);
    const bands = [_]u8{ pink, snow, pink };
    rake(grid, .{
        .cx = 4,
        .cy = 4,
        .radius = 30,
        .from = 0,
        .to = 90,
        .thick = 2.5,
        .gap = 4,
        .bands = &bands,
    });
    var marks: usize = 0;
    var was: u8 = 0;
    var step: usize = 39;
    while (step > 4) : (step -= 1) {
        const value = px[step * 40 + step];
        if (value != 0 and was == 0) marks += 1;
        was = value;
    }
    try std.testing.expectEqual(@as(usize, claws), marks);
    try std.testing.expect(std.mem.indexOfScalar(u8, &px, snow) != null);
    var tail: [16]usize = @splat(0);
    for (0..40) |y| tail[px[y * 40 + 33]] += 1;
    try std.testing.expectEqual(@as(usize, 0), tail[snow]);
    try std.testing.expect(tail[pink] > 0);
    var faded: [40 * 40]u8 = @splat(0);
    rake(.{ .w = 40, .h = 40, .px = &faded }, .{
        .cx = 4,
        .cy = 4,
        .radius = 30,
        .from = 0,
        .to = 90,
        .thick = 2.5,
        .gap = 4,
        .bands = &bands,
        .erode = 0.5,
    });
    for (0..40) |y| try std.testing.expectEqual(@as(u8, 0), faded[y * 40 + 33]);
    try std.testing.expect(faded[33 * 40 + 4] != 0 and px[33 * 40 + 4] != 0);
}

pub fn glint(grid: Grid, at: [2]f64) void {
    const center = [2]i32{ @intFromFloat(@floor(at[0])), @intFromFloat(@floor(at[1])) };
    put(grid, center, @backingInt(Color.snow));
    for ([4][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |offset| {
        put(grid, .{ center[0] + offset[0], center[1] + offset[1] }, @backingInt(Color.pink));
    }
}

test "glint: a snow core with four pink arms" {
    var px: [5 * 5]u8 = @splat(0);
    glint(.{ .w = 5, .h = 5, .px = &px }, .{ 2.5, 2.5 });
    try std.testing.expectEqual(@as(u8, @backingInt(Color.snow)), px[12]);
    for ([_]usize{ 7, 11, 13, 17 }) |index| {
        try std.testing.expectEqual(@backingInt(Color.pink), px[index]);
    }
    var lit: usize = 0;
    for (px) |value| lit += @intFromBool(value != 0);
    try std.testing.expectEqual(@as(usize, 5), lit);
}

pub const Blade = struct {
    hand: [2]f64,
    deg: f64,
    len: usize = 11,
    style: Style = .rusty,
};

pub const Style = enum { rusty, great, saber, beam1, beam2, beam3 };

const Color = palette.Color;

const Row = struct { side: i32, color: Color, flecks: []const usize = &.{}, stop: usize = 0 };

const Look = struct {
    grip: usize,
    grip_color: Color,
    hub: Color,
    core: Color,
    rows: []const Row,
    guard: []const f64,
    guard_colors: [2]Color = .{ .orange, .rust },
    outline: Color = .ink,
};

const looks = std.enums.EnumArray(Style, Look).init(.{
    .rusty = .{
        .grip = 2,
        .grip_color = .wine,
        .hub = .rust,
        .core = .snow,
        .rows = &.{.{ .side = 1, .color = .sky, .flecks = &.{4} }},
        .guard = &.{ 1.5, 1 },
    },
    .great = .{
        .grip = 3,
        .grip_color = .wine,
        .hub = .rust,
        .core = .snow,
        .rows = &.{
            .{ .side = -1, .color = .snow },
            .{ .side = 1, .color = .sky, .flecks = &.{ 6, 11 } },
        },
        .guard = &.{ 2.5, 2, 1.5, 1 },
    },
    .saber = .{
        .grip = 3,
        .grip_color = .navy,
        .hub = .snow,
        .core = .snow,
        .rows = &.{ .{ .side = -1, .color = .sky }, .{ .side = 1, .color = .sky } },
        .guard = &.{},
        .outline = .blue,
    },
    .beam1 = .{
        .grip = 3,
        .grip_color = .navy,
        .hub = .sky,
        .core = .snow,
        .rows = &.{.{ .side = 1, .color = .sky, .stop = 1 }},
        .guard = &.{1},
        .guard_colors = .{ .blue, .blue },
        .outline = .blue,
    },
    .beam2 = .{
        .grip = 3,
        .grip_color = .wine,
        .hub = .snow,
        .core = .snow,
        .rows = &.{
            .{ .side = -1, .color = .pink, .stop = 1 },
            .{ .side = 1, .color = .red },
            .{ .side = 2, .color = .red, .stop = 5 },
        },
        .guard = &.{ 1.5, 1 },
        .guard_colors = .{ .pink, .red },
        .outline = .wine,
    },
    .beam3 = .{
        .grip = 4,
        .grip_color = .navy,
        .hub = .snow,
        .core = .snow,
        .rows = &.{
            .{ .side = -1, .color = .lime },
            .{ .side = 1, .color = .lime },
            .{ .side = -2, .color = .lime, .stop = 6 },
            .{ .side = 2, .color = .green, .stop = 3 },
        },
        .guard = &.{ 2.5, 2, 1.5, 1 },
        .guard_colors = .{ .lime, .snow },
        .outline = .navy,
    },
});

pub fn blade(grid: Grid, spec: Blade) void {
    const look = looks.get(spec.style);
    const angle = spec.deg * std.math.pi / 180;
    const dir = [2]f64{ @cos(angle), @sin(angle) };
    const side = [2]f64{ -dir[1], dir[0] };
    var shade = [2]i32{ half_even(side[0]), half_even(side[1]) };
    if (shade[0] + shade[1] < 0) shade = .{ -shade[0], -shade[1] };
    var body: Body = .{};
    const first_blade = look.grip + 1;
    for (0..spec.len + first_blade + 1) |step| {
        const step_f: f64 = @floatFromInt(step);
        const point = [2]i32{
            half_even(spec.hand[0] + dir[0] * step_f),
            half_even(spec.hand[1] + dir[1] * step_f),
        };
        const core: Color = if (step < look.grip)
            look.grip_color
        else if (step == look.grip) look.hub else look.core;
        body.first(point, core);
        if (step < first_blade or step >= spec.len + first_blade) continue;
        for (look.rows) |row| {
            if (step + row.stop >= spec.len + first_blade) continue;
            const fleck = std.mem.indexOfScalar(usize, row.flecks, step) != null;
            const neighbor = [2]i32{
                point[0] + shade[0] * row.side,
                point[1] + shade[1] * row.side,
            };
            body.first(neighbor, if (fleck) .rust else row.color);
        }
    }
    const grip_at: f64 = @floatFromInt(look.grip);
    const guard = [2]f64{ spec.hand[0] + dir[0] * grip_at, spec.hand[1] + dir[1] * grip_at };
    const guard_center = [2]f64{
        @floatFromInt(half_even(guard[0])),
        @floatFromInt(half_even(guard[1])),
    };
    for ([2]f64{ -1, 1 }) |sign| {
        const color = look.guard_colors[if (sign < 0) 0 else 1];
        for (look.guard) |offset| {
            const point = [2]f64{
                guard_center[0] + side[0] * sign * offset,
                guard_center[1] + side[1] * sign * offset,
            };
            body.set(.{ half_even(point[0]), half_even(point[1]) }, color);
        }
    }
    for (body.at[0..body.count], body.color[0..body.count]) |point, color| {
        put(grid, point, @backingInt(color));
    }
    const sides = [4][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };
    for (body.at[0..body.count]) |point| for (sides) |offset| {
        const neighbor = [2]i32{ point[0] + offset[0], point[1] + offset[1] };
        if (body.find(neighbor) == null and pixel(grid, neighbor) == 0) {
            put(grid, neighbor, @backingInt(look.outline));
        }
    };
}

pub fn tip(spec: Blade) f64 {
    return @floatFromInt(looks.get(spec.style).grip + 1 + spec.len);
}

pub fn grip(style: Style) f64 {
    return @floatFromInt(looks.get(style).grip);
}

pub fn streak(grid: Grid, spec: Blade, behind: f64) void {
    const angle = spec.deg * std.math.pi / 180;
    const dir = [2]f64{ @cos(angle), @sin(angle) };
    const normal = [2]f64{ -dir[1], dir[0] };
    const steps: i32 = @intFromFloat(@round(behind));
    var step: i32 = -steps;
    while (step < 0) : (step += 1) {
        const step_f: f64 = @floatFromInt(step);
        mark(grid, spec.hand, dir, normal, step_f, 0, .sky);
        if (2 * step < -steps) continue;
        mark(grid, spec.hand, dir, normal, step_f, -1, .blue);
        mark(grid, spec.hand, dir, normal, step_f, 1, .blue);
    }
}

fn mark(
    grid: Grid,
    hand: [2]f64,
    dir: [2]f64,
    normal: [2]f64,
    along: f64,
    across: f64,
    color: Color,
) void {
    const point = [2]i32{
        half_even(hand[0] + dir[0] * along + normal[0] * across),
        half_even(hand[1] + dir[1] * along + normal[1] * across),
    };
    if (pixel(grid, point) == 0) put(grid, point, @backingInt(color));
}

test "streak: an afterimage behind the hand, no speed lines, the blade outline kept" {
    var px: [32 * 16]u8 = @splat(0);
    const grid: Grid = .{ .w = 32, .h = 16, .px = &px };
    const spec: Blade = .{ .hand = .{ 8, 8 }, .deg = 0 };
    blade(grid, spec);
    streak(grid, spec, 6);
    try std.testing.expectEqual(@backingInt(Color.sky), px[8 * 32 + 5]);
    try std.testing.expectEqual(@backingInt(Color.blue), px[7 * 32 + 5]);
    try std.testing.expectEqual(@as(u8, 0), px[7 * 32 + 2]);
    try std.testing.expectEqual(@as(u8, 0), px[8 * 32 + 1]);
    try std.testing.expectEqual(@as(u8, 0), px[4 * 32 + 12]);
    try std.testing.expectEqual(@as(u8, 0), px[12 * 32 + 15]);
    try std.testing.expectEqual(@backingInt(Color.ink), px[7 * 32 + 12]);
    try std.testing.expectEqual(@as(u8, 0), px[4 * 32 + 10]);
    try std.testing.expectEqual(@as(u8, 0), px[4 * 32 + 21]);
}

const max_body = 128;

const Body = struct {
    at: [max_body][2]i32 = undefined,
    color: [max_body]Color = undefined,
    count: usize = 0,

    fn find(self: *const Body, point: [2]i32) ?usize {
        for (self.at[0..self.count], 0..) |other, index| {
            if (other[0] == point[0] and other[1] == point[1]) return index;
        }
        return null;
    }

    fn first(self: *Body, point: [2]i32, color: Color) void {
        if (self.find(point) == null) self.add(point, color);
    }

    fn set(self: *Body, point: [2]i32, color: Color) void {
        if (self.find(point)) |index| self.color[index] = color else self.add(point, color);
    }

    fn add(self: *Body, point: [2]i32, color: Color) void {
        self.at[self.count] = point;
        self.color[self.count] = color;
        self.count += 1;
    }
};

fn in_grid(grid: Grid, point: [2]i32) bool {
    return point[0] >= 0 and point[1] >= 0 and point[0] < grid.w and point[1] < grid.h;
}

fn put(grid: Grid, point: [2]i32, value: u8) void {
    if (!in_grid(grid, point)) return;
    const row: usize = @intCast(point[1]);
    const column: usize = @intCast(point[0]);
    grid.px[row * grid.w + column] = value;
}

fn pixel(grid: Grid, point: [2]i32) u8 {
    if (!in_grid(grid, point)) return std.math.maxInt(u8);
    return grid.px[@as(usize, @intCast(point[1])) * grid.w + @as(usize, @intCast(point[0]))];
}

pub fn half_even(value: f64) i32 {
    const rounded = @round(value);
    const even = if (@abs(value - @trunc(value)) == 0.5) 2 * @round(value / 2) else rounded;
    return @intFromFloat(even);
}

test "half_even: halves go to the even neighbour, the rest to the nearest" {
    const want = [_][2]f64{ .{ 2.5, 2 }, .{ 3.5, 4 }, .{ -1.5, -2 }, .{ -2.5, -2 }, .{ 2.4, 2 } };
    for (want) |case| {
        try std.testing.expectEqual(@as(i32, @intFromFloat(case[1])), half_even(case[0]));
    }
}

test "blade: grip, guard across, a lit core with a shadow row and a fleck, outlined" {
    var px: [24 * 24]u8 = @splat(0);
    const grid: Grid = .{ .w = 24, .h = 24, .px = &px };
    blade(grid, .{ .hand = .{ 4, 12 }, .deg = 0, .len = 11 });
    const row = px[12 * 24 ..][0..24];
    try std.testing.expectEqual(@backingInt(Color.wine), row[4]);
    try std.testing.expectEqual(@backingInt(Color.rust), row[6]);
    for (7..18) |x| try std.testing.expectEqual(@backingInt(Color.snow), row[x]);
    try std.testing.expectEqual(@backingInt(Color.ink), row[3]);
    try std.testing.expectEqual(@backingInt(Color.ink), row[19]);
    try std.testing.expectEqual(@backingInt(Color.sky), px[13 * 24 + 7]);
    try std.testing.expectEqual(@backingInt(Color.rust), px[13 * 24 + 8]);
    try std.testing.expectEqual(@backingInt(Color.orange), px[11 * 24 + 6]);
    try std.testing.expectEqual(@backingInt(Color.rust), px[13 * 24 + 6]);
}
