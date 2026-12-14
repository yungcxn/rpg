//! the cyborg's beam sabers: a lit core, its side row, grip, hub and guard, outlined

const std = @import("std");
const Grid = @import("../Grid.zig");
const palette = @import("palette");

// the cyborg's beam sabers drawn row by row; the weapons' level looks: looks.zig
pub const Blade = struct {
    hand: [2]f64,
    deg: f64,
    len: usize,
    style: Style,
};

pub const Style = enum { beam1, beam2, beam3 };

const Row = struct { side: i32, color: palette.Color, stop: usize = 0 };

const Look = struct {
    grip: usize,
    grip_color: palette.Color,
    hub: palette.Color,
    core: palette.Color,
    rows: []const Row,
    guard: []const f64,
    guard_colors: [2]palette.Color = .{ .orange, .rust },
    outline: palette.Color = .ink,
};

const looks = std.enums.EnumArray(Style, Look).init(.{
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
    var shade = [2]i32{ Grid.half_even(side[0]), Grid.half_even(side[1]) };
    if (shade[0] + shade[1] < 0) shade = .{ -shade[0], -shade[1] };
    var body: Body = .{};
    const first_blade = look.grip + 1;
    for (0..spec.len + first_blade + 1) |step| {
        const step_f: f64 = @floatFromInt(step);
        const point = [2]i32{
            Grid.half_even(spec.hand[0] + dir[0] * step_f),
            Grid.half_even(spec.hand[1] + dir[1] * step_f),
        };
        const core: palette.Color = core: {
            if (step < look.grip) break :core look.grip_color;
            if (step == look.grip) break :core look.hub;
            break :core look.core;
        };
        body.first(point, core);
        if (step < first_blade or step >= spec.len + first_blade) continue;
        for (look.rows) |row| {
            if (step + row.stop >= spec.len + first_blade) continue;
            const neighbor = [2]i32{
                point[0] + shade[0] * row.side,
                point[1] + shade[1] * row.side,
            };
            body.first(neighbor, row.color);
        }
    }
    const grip_at: f64 = @floatFromInt(look.grip);
    const guard = [2]f64{ spec.hand[0] + dir[0] * grip_at, spec.hand[1] + dir[1] * grip_at };
    const guard_center = [2]f64{
        @floatFromInt(Grid.half_even(guard[0])),
        @floatFromInt(Grid.half_even(guard[1])),
    };
    for ([2]f64{ -1, 1 }) |sign| {
        const color = look.guard_colors[if (sign < 0) 0 else 1];
        for (look.guard) |offset| {
            const point = [2]f64{
                guard_center[0] + side[0] * sign * offset,
                guard_center[1] + side[1] * sign * offset,
            };
            body.set(.{ Grid.half_even(point[0]), Grid.half_even(point[1]) }, color);
        }
    }
    for (body.at[0..body.count], body.color[0..body.count]) |point, color| {
        grid.put(point[0], point[1], color);
    }
    const sides = [4][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };
    for (body.at[0..body.count]) |point| for (sides) |offset| {
        const neighbor = [2]i32{ point[0] + offset[0], point[1] + offset[1] };
        if (body.find(neighbor) == null and grid.get(neighbor[0], neighbor[1]) == 0) {
            grid.put(neighbor[0], neighbor[1], look.outline);
        }
    };
}

pub fn tip(spec: Blade) f64 {
    return @floatFromInt(looks.get(spec.style).grip + 1 + spec.len);
}

const max_body = 128;

const Body = struct {
    at: [max_body][2]i32 = undefined,
    color: [max_body]palette.Color = undefined,
    count: usize = 0,

    fn find(self: *const Body, point: [2]i32) ?usize {
        for (self.at[0..self.count], 0..) |other, index| {
            if (other[0] == point[0] and other[1] == point[1]) return index;
        }
        return null;
    }

    fn first(self: *Body, point: [2]i32, color: palette.Color) void {
        if (self.find(point) == null) self.add(point, color);
    }

    fn set(self: *Body, point: [2]i32, color: palette.Color) void {
        if (self.find(point)) |index| self.color[index] = color else self.add(point, color);
    }

    fn add(self: *Body, point: [2]i32, color: palette.Color) void {
        self.at[self.count] = point;
        self.color[self.count] = color;
        self.count += 1;
    }
};

test "blade: grip, hub, guard across, a lit core with its side row, outlined" {
    var px: [24 * 24]u8 = @splat(0);
    const grid: Grid = .{ .w = 24, .h = 24, .px = &px };
    blade(grid, .{ .hand = .{ 4, 12 }, .deg = 0, .len = 11, .style = .beam1 });
    const row = px[12 * 24 ..][0..24];
    try std.testing.expectEqual(@backingInt(palette.Color.navy), row[4]);
    try std.testing.expectEqual(@backingInt(palette.Color.sky), row[7]);
    for (8..20) |x| try std.testing.expectEqual(@backingInt(palette.Color.snow), row[x]);
    try std.testing.expectEqual(@backingInt(palette.Color.blue), row[3]);
    try std.testing.expectEqual(@backingInt(palette.Color.blue), row[20]);
    try std.testing.expectEqual(@backingInt(palette.Color.sky), px[13 * 24 + 8]);
    try std.testing.expectEqual(@backingInt(palette.Color.blue), px[11 * 24 + 7]);
}
