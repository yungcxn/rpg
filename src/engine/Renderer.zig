const std = @import("std");
const layout = @import("renderers/vk/spirv/layout.zig");
const frame_stats = @import("frame_stats.zig");
const env = @import("util/env.zig");

pub const Stats = frame_stats.Stats;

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
    view_h: u32 = 180,
    max_aspect: [2]u32 = .{ 21, 9 },
    min_aspect: [2]u32 = .{ 4, 3 },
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

pub const min_view_h = 160;

pub fn fit(extent: [2]u32, view_height_max: u32, min_aspect: [2]u32, max_aspect: [2]u32) Fit {
    const width = extent[0];
    const height = @max(extent[1], 1);
    const min_width = view_height_max * min_aspect[0] / min_aspect[1];
    const max_width = view_height_max * max_aspect[0] / max_aspect[1];

    const scale_to_fill = (height + view_height_max - 1) / view_height_max;
    var scale_int = if (scale_to_fill > 0 and height / scale_to_fill >= min_view_h)
        scale_to_fill
    else
        @max(height / view_height_max, 1);
    if (width / scale_int < min_width) scale_int = @max(width / min_width, 1);

    const view_w = @min(width / scale_int, max_width);
    const view_h = @min(height / scale_int, view_height_max);
    const scale: f32 = @floatFromInt(scale_int);
    return .{
        .scale = scale,
        .view = .{ @floatFromInt(view_w), @floatFromInt(view_h) },
        .viewport = .{
            @floatFromInt((width - view_w * scale_int) / 2),
            @floatFromInt((height - view_h * scale_int) / 2),
            @floatFromInt(view_w * scale_int),
            @floatFromInt(view_h * scale_int),
        },
    };
}

test "fit: whole pixel scale, height first, width between the aspects, bars around" {
    const t = std.testing;
    const wide = [2]u32{ 21, 9 };
    const narrow = [2]u32{ 4, 3 };
    const a = fit(.{ 1920, 1080 }, 180, narrow, wide);
    try t.expectEqual(@as(f32, 6), a.scale);
    try t.expectEqual([2]f32{ 320, 180 }, a.view);
    try t.expectEqual([4]f32{ 0, 0, 1920, 1080 }, a.viewport);
    const b = fit(.{ 1366, 768 }, 180, narrow, wide);
    try t.expectEqual(@as(f32, 4), b.scale);
    try t.expectEqual([2]f32{ 341, 180 }, b.view);
    try t.expectEqual(@as(f32, 24), b.viewport[1]);
    const ultra = fit(.{ 5120, 1440 }, 180, narrow, wide);
    try t.expectEqual([2]f32{ 420, 180 }, ultra.view);
    try t.expectEqual(@as(f32, (5120 - 3360) / 2), ultra.viewport[0]);
    const titled = fit(.{ 1276, 698 }, 180, narrow, wide);
    try t.expectEqual(@as(f32, 4), titled.scale);
    try t.expectEqual([2]f32{ 319, 174 }, titled.view);
    try t.expectEqual(@as(f32, 1), titled.viewport[1]);
    const tall = fit(.{ 1280, 1440 }, 180, narrow, wide);
    try t.expectEqual(@as(f32, 5), tall.scale);
    try t.expectEqual([2]f32{ 256, 180 }, tall.view);
    try t.expectEqual(@as(f32, (1440 - 900) / 2), tall.viewport[1]);
}
