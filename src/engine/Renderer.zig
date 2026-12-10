//! the renderer front: shared sprite, light, frame, config and input key types

const std = @import("std");
const layout = @import("renderers/vk/spirv/layout.zig");
const frame_stats = @import("frame_stats.zig");
const env = @import("util/env.zig");

pub const Stats = frame_stats.Stats;

// FIXME: a front over one backend: 12 one line forwarders (poll, render, view, key_down, pad,
// seconds ...) and a Backend alias with no second backend in sight. Keep this file as the
// shared types (Sprite, Frame, Config, Fit) and let the vulkan file be the Renderer itself
const Backend = @import("renderers/VkRenderer.zig");
const BackendError = Backend.Error;

pub const tile_px = layout.tile_px;
pub const max_sprites = layout.max_sprites;
pub const Cell = layout.Cell;
pub const Size = layout.Size;
pub const Block = layout.Block;
pub const Sprite = layout.Sprite;
pub const Light = layout.Light;
pub const Ramp = layout.Ramp;
pub const max_lights = layout.max_lights;
pub const cast_reach = layout.cast_reach;
pub const max_lift = layout.max_lift;
pub const max_sprite_tiles = layout.max_sprite_tiles;
pub const max_sun_shadow = layout.max_sun_shadow;

pub const Image = struct {
    w: u32,
    h: u32,
    texels: []const u32,
};

pub const Config = struct {
    title: [:0]const u8,
    sheet: Image,
    material: Image,
    map: Image,
    menu: Image,
    window: [2]u32 = .{ 1280, 720 },
    headless: bool = false,
    offscreen: bool = false,
    quiet_window: bool = false,
    // each palette index's counterpart under each status tint (Cell.tint): the game's maps
    tints: [layout.tints_max][16]u4 = @splat(std.simd.iota(u4, 16)),
};

pub const Frame = struct {
    cam: [2]f32,
    time: u32,
    palette: *const [16]u32,
    ramps: *const [16]Ramp,
    glow: u16 = 0,
    warm: *const [16]u4,
    clear_color: u4,
    sprites: []const Sprite,
    ambient: [3]f32 = .{ 1, 1, 1 },
    sun: [3]f32 = .{ 0, 0, 0 },
    sun_shadow: [2]f32 = .{ 0, 0 },
    lights: []const Light = &.{},
    shadows: bool = true,
    normals: bool = true,
    clouds: bool = true,
    wind: bool = true,
    impact: bool = false,
    fog: f32 = 0,
    gust: f32 = 1,
};

// FIXME: keys, the pad, poll and the clock are the window's, not the renderer's: a platform
// file (glfw window, input, seconds) beside the renderer, which then only draws; main and
// player/input.zig ask the platform for keys
pub const Key = enum {
    w,
    a,
    s,
    d,
    up,
    down,
    left,
    right,
    left_control,
    right_control,
    left_shift,
    right_shift,
    f3,
    space,
    escape,
    e,
    enter,
    q,
    i,
    tab,
    f,
    j,
    r,
    k,
    c,
    l,
    g,
    h,
    v,
    n,
    t,
    u,
    b,
};

pub const PadButton = enum {
    cross,
    circle,
    square,
    triangle,
    l1,
    r1,
    share,
    options,
    ps,
    l3,
    r3,
    dpad_up,
    dpad_right,
    dpad_down,
    dpad_left,
};
pub const PadAxis = enum { lx, ly, rx, ry, l2, r2 };
pub const Pad = struct {
    buttons: std.EnumSet(PadButton) = .empty,
    axes: std.EnumArray(PadAxis, f32) = .initFill(0),
};

backend: Backend,

// FIXME: ShouldClose is never returned and GenericError swallows the vulkan error (device lost
// arrives as GenericError, so main's crash log cannot name it): render returns Error!void
pub const RenderReturn = error{
    GenericError,
}!enum {
    Success,
    ShouldClose,
};

pub const offscreen_env = "RPG_OFFSCREEN";

pub fn init(config: Config) !@This() {
    var chosen = config;
    chosen.offscreen = config.offscreen or env.get(offscreen_env) != null;
    return @This(){ .backend = try Backend.init(chosen) };
}

pub fn deinit(self: *@This()) BackendError!void {
    try self.backend.deinit();
}

pub fn poll(self: *@This()) bool {
    return self.backend.poll();
}

pub fn render(self: *@This(), frame: Frame) RenderReturn {
    return self.backend.render(frame);
}

pub fn view(self: *const @This()) [2]f32 {
    return self.backend.view();
}

pub fn key_down(self: *const @This(), key: Key) bool {
    return self.backend.key_down(key);
}

pub fn pad(self: *const @This()) ?Pad {
    return self.backend.pad();
}

pub fn windowless(self: *const @This()) bool {
    return self.backend.windowless();
}

pub fn seconds(self: *const @This()) f64 {
    return self.backend.seconds();
}

pub fn request_probe(self: *@This()) void {
    self.backend.request_probe();
}

pub fn take_probe(self: *@This()) ?Stats {
    return self.backend.take_probe();
}

pub const FramePixels = struct { bgra: []const u8, w: u32, h: u32 };

pub fn last_frame(self: *const @This()) FramePixels {
    return self.backend.last_frame();
}

pub fn gpu_frame_ms(self: *const @This()) f32 {
    return self.backend.gpu_frame_ms();
}

pub const Fit = struct {
    scale: f32,
    view: [2]f32,
    viewport: [4]f32,
};

pub const base_view = [2]u32{ 320, 180 };
pub const max_view = [2]u32{ 420, 240 };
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
        rows_max = max_view[1];
    }

    const view_w = std.math.clamp(width / scale, base_view[0], max_view[0]);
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
