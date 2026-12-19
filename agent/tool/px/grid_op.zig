//! px turn, rot and outline: grid turns, rotsprite and outline commands

const std = @import("std");
const palette = @import("palette");
const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const art = @import("art");

pub fn turn_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len != 2) return error.Usage;
    const t = try art.cli.choice(art.Grid.Turn, words[1]);
    try art.Grid.print(out, try art.Grid.turned(ctx.arena, try ctx.grid_file(words[0]), t));
}

pub fn rot_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len != 2 and words.len != 4) return error.Usage;
    const grid = try ctx.grid_file(words[0]);
    const deg = try art.cli.float(f32, words[1]);
    const center_x: f32 = @as(f32, @floatFromInt(grid.w)) / 2;
    const center_y: f32 = @as(f32, @floatFromInt(grid.h)) / 2;
    const pivot_x = if (words.len == 4) try art.cli.float(f32, words[2]) else center_x;
    const pivot_y = if (words.len == 4) try art.cli.float(f32, words[3]) else center_y;
    try art.Grid.print(out, try rotate(ctx.arena, grid, deg, pivot_x, pivot_y));
}

pub fn outline_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len < 1) return error.Usage;
    const grid = try ctx.grid_file(words[0]);
    const selective = words.len > 1 and std.mem.eql(u8, words[1], "selective");
    try art.Grid.print(out, try outline(ctx.arena, grid, .ink, selective));
}

fn scale2x(gpa: std.mem.Allocator, grid: art.Grid) !art.Grid {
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

pub fn rotate(
    gpa: std.mem.Allocator,
    grid: art.Grid,
    deg: f32,
    pivot_x: f32,
    pivot_y: f32,
) !art.Grid {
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

/// a 4 way rim around every drawn px in `rim`; selective: the lit side (right, below) in its
/// colour's darker step instead
pub fn outline(
    gpa: std.mem.Allocator,
    grid: art.Grid,
    rim: palette.Color,
    selective: bool,
) !art.Grid {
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
            @backingInt(rim);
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
    const g: art.Grid = .{ .w = 4, .h = 4, .px = &px };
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
    const g: art.Grid = .{ .w = 3, .h = 3, .px = &px };
    const hard = try outline(gpa, g, .ink, false);
    defer gpa.free(hard.px);
    try std.testing.expectEqualSlices(u8, &.{ 0, 1, 0, 1, 9, 1, 0, 1, 0 }, hard.px);
    const soft = try outline(gpa, g, .ink, true);
    defer gpa.free(soft.px);
    try std.testing.expectEqual(@backingInt(palette.ramps[9].down), soft.px[1]);
    try std.testing.expectEqual(@as(u8, 1), soft.px[5]);
}

pub const commands = [_]PxCommand{
    .{
        .name = "turn",
        .args = "<grid> <r90|r180|r270|flip>",
        .help = "print the grid turned clockwise or mirrored",
        .run = turn_command,
    },
    .{
        .name = "rot",
        .args = "<grid> <deg> [px py]",
        .help = "rotsprite turn clockwise around a pivot (center)",
        .run = rot_command,
    },
    .{
        .name = "outline",
        .args = "<grid> [selective]",
        .help = "1 px outline on the clear pixels around the art",
        .run = outline_command,
    },
};
