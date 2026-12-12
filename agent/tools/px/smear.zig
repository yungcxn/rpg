//! px smear: a slash smear crescent along the blade tip's path

const std = @import("std");
const Ctx = @import("Ctx.zig");
const art = @import("art");

const default_peak = 0.7;
const default_lead = 0.6;
const default_bands = "Wyb";
const number_args = 10;

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len < 8) return error.Usage;
    var f: [number_args]f32 = undefined;
    for (words[0..@min(words.len, number_args)], 0..) |s, i| f[i] = try art.cli.float(f32, s);
    var bands: std.ArrayList(u8) = .empty;
    for (if (words.len > number_args) words[number_args] else default_bands) |ch| {
        try bands.append(ctx.arena, art.Grid.glyph_index(ch) orelse return error.Usage);
    }
    const grid = try smear(ctx.arena, .{
        .w = @intFromFloat(f[0]),
        .h = @intFromFloat(f[1]),
        .cx = f[2],
        .cy = f[3],
        .radius = f[4],
        .from = f[5],
        .to = f[6],
        .thick = f[7],
        .peak = if (words.len > 8) f[8] else default_peak,
        .lead = if (words.len > 9) f[9] else default_lead,
        .bands = bands.items,
    });
    try art.Grid.print(out, grid);
}

// FIXME: smear and rake are one sweep twice (atan2, the two angle wrap loops, along, the peak
// and lead shape, depth bands), and the crescent previewed here is not the one the bake draws
// (tools/art/blade/paint.zig smear, its arc_share wrap): preview the bake's smear; paint.zig's
// rake keeps its own wrap (another pick of the angle past 180 degrees moves baked px)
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

pub fn smear(gpa: std.mem.Allocator, spec: Smear) !art.Grid {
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
