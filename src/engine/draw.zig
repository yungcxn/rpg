//! what the game hands the renderer: sprites, lights, the frame, the start config, the view fit

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const body_runs = @import("engine:sheet/body_runs.zig");

pub const Image = struct {
    w: u32,
    h: u32,
    texels: []const u32,
    // content_hash, made by the bake: dev captures and reloads tell art changes apart by it
    hash: u64,
};

pub fn content_hash(w: u32, h: u32, texels: []const u32) u64 {
    var hasher = std.hash.Wyhash.init(0);
    hasher.update(std.mem.asBytes(&[2]u32{ w, h }));
    hasher.update(std.mem.sliceAsBytes(texels));
    return hasher.final();
}

// the images the renderer samples, uploaded once; capture hashes them in this order
pub const Atlas = enum { sheet, material, map, floor, menu };
pub const Atlases = std.EnumArray(Atlas, Image);

pub const Config = struct {
    atlases: Atlases,
    // the bodies a sprite names by number (layout.body_of)
    bodies: body_runs.Kept = .{},
    // each palette index's counterpart under each status tint (Cell.tint): the game's maps
    tints: [layout.tints_max][16]u4 = @splat(std.simd.iota(u4, 16)),
    // each index in the second look a still sprite may mix in (Cell.ticks)
    mix: [16]u4 = std.simd.iota(u4, 16),
    // each index in the look of a stiff sprite (sheet/cell.zig stiff)
    stiff: [16]u4 = std.simd.iota(u4, 16),
};

pub const Frame = struct {
    cam: [2]f32,
    time: u32,
    palette: *const [16]u32,
    ramps: *const [16]layout.Ramp,
    glow: u16 = 0,
    warm: *const [16]u4,
    clear_color: u4,
    sprites: []const layout.Sprite,
    ambient: [3]f32 = .{ 1, 1, 1 },
    sun: [3]f32 = .{ 0, 0, 0 },
    sun_shadow: [2]f32 = .{ 0, 0 },
    lights: []const layout.Light = &.{},
    shadows: bool = true,
    normals: bool = true,
    clouds: bool = true,
    wind: bool = true,
    impact: bool = false,
    fog: f32 = 0,
    gust: f32 = 1,
    veil: layout.Veil = .{},
    gloom: layout.Gloom = .{},
    // how high the sea stands (layout.Floor)
    tide: f32 = 0,
};

pub const Pixels = struct { bgra: []const u8, w: u32, h: u32 };

pub const Fit = struct {
    scale: f32,
    view: [2]f32,
    viewport: [4]f32,
};

pub const base_view = [2]u32{ 320, 180 };
pub const min_view_h = 160;

pub fn fit(extent: [2]u32) Fit {
    const width = extent[0];
    const height = @max(extent[1], 1);

    const scale_to_fill = (height + base_view[1] - 1) / base_view[1];
    var scale = if (height / scale_to_fill >= min_view_h)
        scale_to_fill
    else
        @max(height / base_view[1], 1);
    var rows_max = base_view[1];
    if (width / scale < base_view[0]) {
        scale = @max(width / base_view[0], 1);
        rows_max = layout.max_view[1];
    }

    const view_w = std.math.clamp(width / scale, base_view[0], layout.max_view[0]);
    const view_h = std.math.clamp(height / scale, min_view_h, rows_max);
    const bar_x = @divFloor(@as(i64, width) - view_w * scale, 2);
    const bar_y = @divFloor(@as(i64, height) - view_h * scale, 2);
    return .{
        .scale = @floatFromInt(scale),
        .view = .{ @floatFromInt(view_w), @floatFromInt(view_h) },
        .viewport = .{
            @floatFromInt(bar_x),
            @floatFromInt(bar_y),
            @floatFromInt(view_w * scale),
            @floatFromInt(view_h * scale),
        },
    };
}

test "fit: whole pixel scale, 320 wide at least, taller on narrow screens, bars around" {
    const t = std.testing;
    const a = fit(.{ 1920, 1080 });
    try t.expectEqual(@as(f32, 6), a.scale);
    try t.expectEqual([2]f32{ 320, 180 }, a.view);
    try t.expectEqual([4]f32{ 0, 0, 1920, 1080 }, a.viewport);
    const b = fit(.{ 1366, 768 });
    try t.expectEqual(@as(f32, 4), b.scale);
    try t.expectEqual([2]f32{ 341, 180 }, b.view);
    try t.expectEqual(@as(f32, 24), b.viewport[1]);
    const ultra = fit(.{ 5120, 1440 });
    try t.expectEqual([2]f32{ 420, 180 }, ultra.view);
    try t.expectEqual(@as(f32, (5120 - 3360) / 2), ultra.viewport[0]);
    const four_three = fit(.{ 1600, 1200 });
    try t.expectEqual(@as(f32, 5), four_three.scale);
    try t.expectEqual([2]f32{ 320, 240 }, four_three.view);
    const sixteen_ten = fit(.{ 1920, 1200 });
    try t.expectEqual(@as(f32, 6), sixteen_ten.scale);
    try t.expectEqual([2]f32{ 320, 200 }, sixteen_ten.view);
    const small_four_three = fit(.{ 1024, 768 });
    try t.expectEqual(@as(f32, 3), small_four_three.scale);
    try t.expectEqual([2]f32{ 341, 240 }, small_four_three.view);
    try t.expectEqual(@as(f32, 24), small_four_three.viewport[1]);
    const titled = fit(.{ 1276, 698 });
    try t.expectEqual(@as(f32, 3), titled.scale);
    try t.expectEqual([2]f32{ 420, 232 }, titled.view);
    const tall = fit(.{ 1280, 1440 });
    try t.expectEqual(@as(f32, 4), tall.scale);
    try t.expectEqual([2]f32{ 320, 240 }, tall.view);
    try t.expectEqual(@as(f32, (1440 - 960) / 2), tall.viewport[1]);
    const tiny = fit(.{ 300, 100 });
    try t.expectEqual([2]f32{ 320, 160 }, tiny.view);
    try t.expectEqual([2]f32{ -10, -30 }, .{ tiny.viewport[0], tiny.viewport[1] });
}

test "content_hash: other texels or another size is another hash" {
    const one: [2]u32 = .{ 1, 2 };
    const other: [2]u32 = .{ 1, 3 };
    try std.testing.expect(content_hash(2, 1, &one) != content_hash(2, 1, &other));
    try std.testing.expect(content_hash(2, 1, &one) != content_hash(1, 2, &one));
}
